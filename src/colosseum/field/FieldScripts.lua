-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROOM SCRIPT IN THE FIELD (round 6): ScriptVM + ScriptNatives on top
-- of field/Field and field/FieldEvents.
--
-- On room load the room's script (the user's cache: FieldImport writes
-- data/generated/colosseum_scripts/<room>.scd) gets a VM. Its standard
-- functions 0..3 run in order at load: 0 entry (music), 1 and 2 the setup
-- (which character rows show for the story state: natives 50 / 118 after
-- the story flags), 3 entry bookkeeping (flags by the way in; never a
-- message on the disc). Function 4 is NOT started: in 106 rooms it is a
-- loop polling native 31 (not identified), in 15 a story cutscene (camera,
-- moves, messages) the engine starts on a condition not found yet.
-- Character rows show by default when their flag word has bit 31; the
-- setup's natives switch rows (by index) and groups (by flag bit) on / off;
-- Field:placeNpcs places the shown ones.
--
-- TALK: A at an NPC runs the row's function (0x0100xxxx = room function
-- xxxx) as a thread with locals { 0 = the room, 1 = the NPC, 2 = Wes }:
-- messages (54 / 7) open FieldEvents' text box and wait for it to close,
-- YES / NO (11) opens the choice, flags change the story state. A room
-- interaction row naming a room function (signs, switches) runs the same
-- way.
--
-- STORY POINT (debug): F5 / F6 step the story point (StoryFlags: every
-- milestone up to it set), Shift for ten; the room's setup runs again so
-- the rows for that point show. The flags live in the Field (one store
-- for every room; a save keeps them later).

local VM = require("src.colosseum.ScriptVM")
local Natives = require("src.colosseum.ScriptNatives")
local StoryFlags = require("src.colosseum.StoryFlags")
local Cutscene = require("src.colosseum.field.FieldCutscene") -- round 7

local S = {}
S.__index = S

S.DIR = "data/generated/colosseum_scripts/"
S.HZ = 60                 -- script frames per second
S.ROOM, S.NPC, S.PLAYER = 0, 1, 2
-- round 7: the room's character scope (local 1 of the setup / main / talk
-- functions; FieldCutscene: (scope, row) names a room character)
S.SCOPE = S.NPC
S.MSG_SYSTEM = 7          -- a message with no speaker (items, notes)
S.MSG_MENU = 224          -- a message with a menu (shown; the first option)
S.LOG_MAX = 400

function S.path(archive) return S.DIR .. archive .. ".scd" end

function S.new(field)
  local self = setmetatable({ f = field, acc = 0, logLines = {}, vis = nil }, S)
  self.freshFlags = field.flags == nil -- round 7: a fresh field loads the saved state (FieldShop)
  field.flags = field.flags or StoryFlags.new()
  if field.flags:count() == 0 then field.flags:setStory(StoryFlags.START_POINT) end
  self.flags = field.flags
  self.cut = Cutscene.new(self) -- round 7: main loop, scenes
  self.shop = require("src.colosseum.field.FieldShop").new(self) -- round 7: items, heal, marts, PC
  return self
end

function S:log(line)
  -- an unknown native is logged once per session, not once per room load
  local nat = line:match("native (%d+) %(%d+ args%) not handled")
  if nat then
    self.seenUnknown = self.seenUnknown or {}
    if self.seenUnknown[nat] then return end
    self.seenUnknown[nat] = true
  end
  if #self.logLines >= S.LOG_MAX then table.remove(self.logLines, 1) end
  self.logLines[#self.logLines + 1] = line
  if self.f.host and self.f.host.log then pcall(self.f.host.log, self.f.host, "[scd] " .. line) end
end

-- ---- natives' host ------------------------------------------------------------------
function S:hostTable()
  local selfRef = self
  local h = { flags = self.flags }
  h.message = function(th, speaker, listener, id) return selfRef:message(th, id, speaker) end
  h.choice = function(th) return selfRef:choice(th) end
  h.talkEnd = function() selfRef:talkEnd() end
  h.row = function(i, on) selfRef:setRow(i, on) end
  h.group = function(k, on) selfRef:setGroup(k, on) end
  h.entry = function() return math.max(0, (selfRef.f.entryIx or 1) - 1) end
  h.note = function(kind, v)
    if kind == "battle" then
      selfRef.battles = (selfRef.battles or 0) + 1
      local ev = selfRef.f.events
      -- round 12: the opponents and their POKeMON from common_rel's tables (FieldTrainers)
      local who = require("src.colosseum.field.FieldTrainers").line(selfRef.f, v)
      selfRef.lastBattle = { id = v, who = who }
      if ev then ev:say({ ("Trainer battle %d%s - battles are not ported yet (counted as won)."):format(v, who and (": " .. who) or "") }, 2.5) end
    elseif kind == "music" then selfRef.music = v end
  end
  return h
end

function S:natives()
  local t = Natives.table(self:hostTable())
  local selfRef = self
  -- 7 (message, ?, ?): a message with no speaker; 224 (message, ...): one with a menu
  t[S.MSG_SYSTEM] = function(_, th, a)
    if selfRef:message(th, a[2], nil) then return VM.block(th, "message") end
    return 0
  end
  t[S.MSG_MENU] = t[S.MSG_SYSTEM]
  self.cut:natives(t) -- round 7
  self.shop:natives(t)
  require("src.colosseum.field.FieldScene8").install(self, t) -- round 8: more scene natives, doors
  require("src.colosseum.field.FieldScene11").install(self, t) -- round 11: threads (3 / 6), 127, 211
  require("src.colosseum.field.FieldSound14").install(self, t) -- round 14: sound effects (95), music (104) logged
  pcall(function() require("src.colosseum.field.FieldScene17").install(self, t) end) -- round 17: 172 (a position into a vector)
  pcall(function() require("src.colosseum.field.FieldBattle18").install(self, t) end) -- round 18: 102 / 103 / 152 run battles
  pcall(function() require("src.colosseum.field.Field20").install(self) end) -- round 20: the heart gauge while walking
  pcall(function() require("src.colosseum.field.Field21").install(self, t) end) -- round 21: floor phases, 118 / 158 / 161 / 180 / 216
  pcall(function() require("src.colosseum.field.Field22").install(self, t) end) -- round 22: the lost battle's warp (161 / 246)
  pcall(function() require("src.colosseum.field.Door23").install(self, t) end) -- round 23: doors (96: collision, open flag, floor load)
  pcall(function() require("src.colosseum.field.Warp24").install(self, t) end) -- round 24: 95 = a room change; an entry past the list = the origin
  pcall(function() require("src.colosseum.field.Round25").install(self, t) end) -- round 25: treasure boxes, prize money (133 / 183 / 187 / 188)
  pcall(function() require("src.colosseum.field.Round26").install(self, t) end) -- round 26: item lookup from code, e-file lines, prize terms, AI item kinds
  pcall(function() require("src.colosseum.field.Round27").install(self, t) end) -- round 27: native 173 e-mails, the P*DA e-mail entry, the world map unlock rule
  pcall(function() require("src.colosseum.field.Round28").install(self, t) end) -- round 28: the e-mail page's own windows, the arrival notice, automatic mails
  pcall(function() require("src.colosseum.field.Round29").install(self, t) end) -- round 29: the e-mail picture viewer, the Relic Stone's purification
  pcall(function() require("src.colosseum.field.Round30").install(self, t) end) -- round 30: native 111 (the player steering)
  pcall(function() require("src.colosseum.field.Round31").install(self, t) end) -- round 31: the evolution scene's cries
  pcall(function() require("src.colosseum.field.Round32").install(self, t) end) -- round 32: native 195 (the arrival entry)
  pcall(function() require("src.colosseum.field.Round33").install(self, t) end) -- round 33: the step order, native 180, PC storage
  pcall(function() require("src.colosseum.field.Round34").install(self, t) end) -- round 34: event rooms (the train rides)
  pcall(function() require("src.colosseum.field.Round35").install(self, t) end) -- round 35: particles (moves, the bike's dust)
  pcall(function() require("src.colosseum.field.Round36").install(self, t) end) -- round 36: the battle camera
  pcall(function() require("src.colosseum.field.Round37").install(self, t) end) -- round 37: the lab (DNA samples, the DNA lock)
  pcall(function() require("src.colosseum.field.Round38").install(self, t) end) -- round 38: the intro's send-out order
  pcall(function() require("src.colosseum.field.Round39").install(self, t) end) -- round 39: posed battle box, catch formula
  pcall(function() require("src.colosseum.field.Round40").install(self, t) end) -- round 40: the thrown ball's own index (TIMER / NEST / NET)
  pcall(function() require("src.colosseum.field.Round41").install(self, t) end) -- round 41: Realgam's dome doors (common fn 12) as warps
  pcall(function() require("src.colosseum.field.Round42").install(self, t) end) -- round 42: come-near fn 12 doors, room-load pieces
  pcall(function() require("src.colosseum.field.Round43").install(self, t) end) -- round 43: autosave follows the game's save rules
  pcall(function() require("src.colosseum.field.Round44").install(self, t) end) -- round 44: scripted walk speed + clip from the game's code
  pcall(function() require("src.colosseum.field.Round45").install(self, t) end) -- round 45: Shadow summary page, scents, Hyper Mode / CALL from code, looks, colosseum rounds
  pcall(function() require("src.colosseum.field.Round46").install(self, t) end) -- round 46: trainer POKeMON personality / nature from the builder, relic scene
  pcall(function() require("src.colosseum.field.Round47").install(self, t) end) -- round 47: the player's REVIVEs / X items in battle
  pcall(function() require("src.colosseum.field.Round48").install(self, t) end) -- round 48: colosseum challenge presentation in battle, post-game start after the credits
  pcall(function() require("src.colosseum.field.Round49").install(self, t) end) -- round 49: EV gain (battle/Ev49)
  pcall(function() require("src.colosseum.field.Round51").install(self, t) end) -- r51: a shown row exists at once (Rui's rescue), talk turns / looks from native 54 / 55, head looks (Look51)
  pcall(function() require("src.colosseum.models.Drop13").install(self, t) end) -- models r13: native 178 (0x801821B8) - a character drops 40 units into place (fall clip kind 7, landing kind 8, sound 0x49E)
  pcall(function() require("src.colosseum.field.Face52").install(self, t) end) -- r52: 165 / 181 aim at a row not shown yet by its placement (D4_tower_2F fn 4)
  pcall(function() require("src.colosseum.field.Bits53").install(self, t) end) -- r53: 63 / 64 bits 0x100 / 0x200 / 0x400 = a scripted walk's walls / floor / characters; 151 = in the object list (not walls)
  pcall(function() require("src.colosseum.field.Heal54").install(self, t) end) -- r54: every heal restores PP (native 216 / whiteout 0x801D0AFC, PC box 0x80134E10 / 0x80134BC0)
  pcall(function() require("src.colosseum.field.Poison57").install(self, t) end) -- story57: poison while walking (0x8012AD50: 1 HP every 4th step, faint lines, whiteout)
  pcall(function() require("src.colosseum.front.FrontBattle").install(self, t) end) -- front: Shadow reveal (Rui sees it) + battle fixes from the game's code
  pcall(function() require("src.colosseum.battle.fx.Fx1").install() end) -- fx: move effects / battle camera round 1 (battle/fx)
  pcall(function() require("src.colosseum.battle.Weather1").install() end) -- weather: battle weather rules from the game's code (battle/Weather1)
  pcall(function() require("src.colosseum.battle.Held50").install() end) -- r50: held items in battle from the game's code (battle/Held50)
  pcall(function() require("src.colosseum.worldmap.WorldMapHook").install(self) end) -- wmap: the world map screen (window 0xBD) from the game's code
  pcall(function() require("src.colosseum.runmodes.ColoRun").install(self, t) end) -- nuz: Nuzlocke / randomizer run modes (src/colosseum/runmodes)
  pcall(function() require("src.colosseum.runmodes.Shiny1").install(self, t) end) -- shiny: SHINY ODDS (src/colosseum/runmodes/Shiny1)
  pcall(function() require("src.colosseum.field.Items51").install() end) -- items: every item's field use, TMs, give / take, PP kept between battles (field/Items51)
  pcall(function() require("src.colosseum.field.Name61").install(self, t) end) -- story61: native 22 = the name entry (0x80029760) from a script (Rui's name, M1_out fn 6)
  pcall(function() require("src.colosseum.field.FixCore1").install(self, t) end) -- fixcore1: the user's play reports (battle KO choice / snag / transform, TV news sound, ...; field/FixCore1)
  pcall(function() require("src.colosseum.field.Link78").install(self, t) end) -- story78: natives 199 (list menu), 198 (GBA trade), 201 / 202 (e-Reader), 212 without the hardware (field/Link78)
  pcall(function() require("src.colosseum.field.Cam99").install(self, t) end) -- r99: natives 127 / 147-150 = the field camera's B / A / yaw / fov (field/Cam99)
  return t
end

function S:message(th, id, speaker)
  local ev = self.f.events
  if not ev or type(id) ~= "number" then return false end
  local vm = self.vm
  local ok = ev:openText(id, th.data and th.data.npc, function() if vm == self.vm then vm:resume(th, 0) end end)
  if ok then self.messages = (self.messages or 0) + 1 end
  return ok
end

function S:choice(th)
  local ev = self.f.events
  if not ev then return false end
  local vm = self.vm
  ev:openChoice(function(pick) if vm == self.vm then vm:resume(th, pick) end end)
  self.choices = (self.choices or 0) + 1
  return true
end

function S:talkEnd()
  local n = self.talkNpc
  if n and n.homeFacing then n.facing = n.homeFacing end
end

-- ---- character rows -----------------------------------------------------------------
local function bit(v, k) return math.floor((v or 0) / 2 ^ k) % 2 == 1 end
S.bit = bit

-- default: bit 31 of the row's flag word
function S.defaultVisible(n)
  return bit(n.fl or 0, 31)
end

function S:setRow(i, on)
  local rows = self.rec and self.rec.field and self.rec.field.npcs or {}
  if i < 0 or i >= #rows then return end
  if self.vis[i + 1] ~= on then self.vis[i + 1] = on; self.visChanged = true end
  self.rowCalls = (self.rowCalls or 0) + 1
end

function S:setGroup(k, on)
  self.groupCalls = (self.groupCalls or 0) + 1
  if k > 31 then
    self.otherGroups = self.otherGroups or {}
    self.otherGroups[k] = on
    return
  end
  for i, n in ipairs(self.rec and self.rec.field and self.rec.field.npcs or {}) do
    if bit(n.fl, k) and self.vis[i] ~= on then self.vis[i] = on; self.visChanged = true end
  end
end

-- is row i (1-based) shown?
function S:visible(i)
  if not self.vis then return nil end
  -- round 8: a row whose flag bit 0x20 the scripts set shows too (FieldScene8)
  return self.vis[i] == true or require("src.colosseum.field.FieldScene8").shownByBits(self, i)
end

-- ---- rooms ------------------------------------------------------------------------
-- before Field:placeNpcs: run the setup functions
function S:loadRoom(rec)
  self.rec, self.vm, self.talk, self.visChanged = rec, nil, nil, false
  self.cut:reset() -- round 7
  self.rowBits = {} -- round 8: character flag bits by row (FieldScene8)
  self.vis = {}
  for i, n in ipairs(rec.field and rec.field.npcs or {}) do self.vis[i] = S.defaultVisible(n) end
  local path = rec.field and rec.field.script
  if not path then self.status = "no script in the cache"; return end
  local bytes = self.f.cache:read(path)
  if not bytes then self.status = "script missing: " .. path; return end
  local vm, err = VM.new(bytes, { natives = self:natives(), name = rec.archive, log = function(l) self:log(l) end })
  if not vm then self.status = "script: " .. tostring(err); return end
  self.vm = vm
  pcall(function() require("src.colosseum.field.SceneChain2").onRoomLoad(self, rec) end) -- cpcoopscene2: a room's scene chain kept whole (a missed entry scene / a blocked mid-scene continuation), before the setup reads the flags
  pcall(function() require("src.colosseum.field.SceneResume3").onRoomLoad(self, rec) end) -- pt_h2: a save between two scenes of one visit (Phenac's arrival / gate) resumes the disc's way
  self.status = ("script %d functions"):format(vm.h.count)
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  self.inSetup = true
  for fn = 0, math.min(S.SETUP_LAST or 3, vm.h.count - 1) do -- round 21: Field21 sets 2 (Post runs when the room is left)
    vm:call(fn, { [0] = S.ROOM, [1] = S.NPC, [2] = S.PLAYER }, { tag = "setup" })
  end
  self.inSetup = false
  self.setupMs = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  self.visChanged = false
end

-- after the player is placed (function 4 is not started: see the top)
function S:afterLoad()
  self.cut:afterLoad() -- round 7: the setup's placements, the partner, the main function
  self.shop:save()
end

-- run the setup again (the story point changed)
function S:reload()
  local f = self.f
  if not f.rec then return end
  f.npcs = {} -- round 7: a story jump places every row afresh
  self:loadRoom(f.rec)
  f:placeNpcs()
  self:afterLoad()
end

-- ---- talk / interactions --------------------------------------------------------------
function S:hasTalk(n)
  local sid = n and n.source and n.source.s or 0
  return self.vm ~= nil and math.floor(sid / 65536) == 0x0100 and (self.vm.h.funcs[sid % 65536] or 0) >= 0x18
end

function S:talkTo(n)
  local sid = n.source.s
  n.homeFacing = n.homeFacing or n.facing
  self.talkNpc = n
  -- round 7: local 2 is the NPC's row (0-based): the natives name it (scope, row)
  local th = self.vm:spawn(sid % 65536, { [0] = S.ROOM, [1] = S.SCOPE, [2] = (n.row or 1) - 1 }, { tag = "talk", data = { npc = n } })
  self.talk = th
  self.talks = (self.talks or 0) + 1
  self:step() -- show the first box this frame
  return th ~= nil
end

function S:runFunction(fn, tag, params)
  if not self.vm or (self.vm.h.funcs[fn] or 0) < 0x18 then return false end
  local locals = { [0] = S.ROOM, [1] = S.NPC, [2] = S.PLAYER }
  if params then locals = { [0] = S.ROOM, [1] = params[1], [2] = params[2], [3] = params[3], [4] = params[4] } end -- round 23: the link's parameters
  self.talk = self.vm:spawn(fn, locals, { tag = tag or "link" })
  self:step()
  return self.talk ~= nil
end

-- a talk / interaction thread is running: the player waits
function S:busy()
  if self.cut.locked then return true end -- round 7: a scene runs
  if self.shop.ui then return true end -- round 7: a mart / the PC / the heal is open
  if self.f.bag and self.f.bag.ui then return true end -- round 8: the field menu is open
  local th = self.talk
  if th and th.state ~= "done" then return true end
  if th then
    self.talk = nil
    self:talkEnd()
    self.talkNpc = nil
  end
  return false
end

-- ---- frames ---------------------------------------------------------------------------
function S:step()
  local vm = self.vm
  if not vm then return 0 end
  self.cut:step() -- round 7: blocked waits (moves, fades, clips) resume
  local used = vm:update()
  if self.visChanged then
    self.visChanged = false
    self.f:placeNpcs()
  end
  return used
end

function S:update(dt)
  if not self.vm then return end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  self.acc = math.min(self.acc + dt, 4 / S.HZ)
  local used = 0
  while self.acc >= 1 / S.HZ do
    self.acc = self.acc - 1 / S.HZ
    used = used + self:step()
  end
  self.lastSteps = used
  if self.cut then self.cut:update(dt) end -- round 7
  if self.shop then self.shop:update(dt) end
  self.vmMs = (self.vmMs or 0) * 0.9 + ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000 * 0.1
  pcall(function() require("src.colosseum.field.SceneWatch2").tick(self, dt) end) -- cpcoopscene2: a stalled scene-only watch is retried, then released
  self:busy()
end

-- ---- debug: the story point -------------------------------------------------------------
function S:storyStep(d)
  local p = self.flags:storyPoint() + d
  p = self.flags:setStory(p)
  self:reload()
  local ev = self.f.events
  if ev then ev:say({ ("Story point %d (milestones %d..%d set)"):format(p, StoryFlags.STORY_FIRST, p) }, 2) end
  return p
end

function S:keypressed(key)
  local shift = love and love.keyboard and (love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift"))
  if key == "f5" then self:storyStep(shift and -10 or -1); return true end
  if key == "f6" then self:storyStep(shift and 10 or 1); return true end
  return false
end

function S:hudLine()
  local vm = self.vm
  local shown = 0
  for _, v in ipairs(self.vis or {}) do if v then shown = shown + 1 end end
  local unknown = 0
  if vm then for _ in pairs(vm.stats.unknown) do unknown = unknown + 1 end end
  return ("story %d (F5/F6)  flags %d  %s  threads %d  steps/frame %d  vm %.3f ms  setup %.2f ms  rows shown %d  unknown natives %d%s"):format(
    self.flags:storyPoint(), self.flags:count(), self.status or "-", vm and #vm.threads or 0, self.lastSteps or 0,
    self.vmMs or 0, self.setupMs or 0, shown, unknown, vm and vm.stats.runaways > 0 and ("  RUNAWAYS " .. vm.stats.runaways) or "")
end

return S
