-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW REVEAL (front-end round 1): RUI SEES A SHADOW POKeMON.
--
-- What start.dol does (0x8022E6F0, called by the battle intro's last phase
-- for every POKeMON out (0x8020C128 / 34 / 40) and by the switch-in
-- 0x8021F16C), read in front round 1 (docs/colosseum/FORMATS.md "The
-- Shadow reveal"):
--   * only for a SHADOW POKeMON (0x8011FC74), once a battle per POKeMON (its
--     field 0xD1 is the done flag, set at the end: 0x801254B4 (0xD1, 1));
--   * the PLAYER's Shadow POKeMON: heart action 0 only (round 20, Battle20);
--   * a FOE's Shadow POKeMON, when the battle has the partner (the player
--     trainer's partner handler, 0x801FB1C0 kind 0x4C, is not 0) and the
--     battle getter 0x801F54A4 kind 0x2B is 1:
--       1. a new battle handler from the battle-model table (0x801DE418 row
--          0x32 = pkx_hizuki_a1: RUI's battle model) takes the partner's
--          place (0x801C3F10) and plays the battle's own kind-4 sequence
--          0xA0 (table 0x803727C8: wzx_dark_pokemon_look) - its camera
--          shot - with the HUD hidden (0x801EF7C4 0 / 1), waiting while it
--          plays (0x801DA94C);
--       2. battle kind 0x11 (the first Shadow battle): lines 0x7729, 0x772A
--          with the camera's shots 4 / 1 and the trainer's motions 1 / 2,
--          and 0x772B when the player has no POKe BALLS (0x801F7B70 = 0);
--          other battles: line 0x7717 while story flag 0x9A0 is clear (the
--          first time: "...a POKeMON with a black aura!"), else 0x770A
--          ("There's a SHADOW POKeMON!"), camera shot 2;
--       3. the done flag, camera shot 3, the sequence removed.
--   * without the partner (Rui not with Wes) nothing of this runs: the foe's
--     Shadow POKeMON just comes out (its HUD is still the purple Shadow box).
-- The port: events in BattleApp's queue (inserted before the first command
-- and after a foe's Shadow switch-in), Rui's model from the battle-model
-- table placed at the player trainer's spot (the player trainer is hidden
-- while she is there: RECONSTRUCTED - the game stands her on the partner's
-- handle), the sequence's camera through Cam36Battle. The camera shot
-- numbers 1-4 of 0x80208404 are not ported (round 36's idle camera plays).

local M = {}
M.stats = { reveals = 0, firstLines = 0, laterLines = 0, tutorial = 0, noPartner = 0, switchIns = 0, seqMissing = 0 }

-- text ids (the code's immediates) and the code's constants
M.TEXT = { FIRST = 0x7717, LATER = 0x770A, TUT1 = 0x7729, TUT2 = 0x772A, NOBALLS = 0x772B }
M.FLAG_FIRST_DONE = 0x9A0
M.KIND_TUTORIAL = 0x11
M.RUI_ARCHIVE = "pkx_hizuki_a1"
M.SEQ_NAME = "wzx_dark_pokemon_look"
-- the shot on the Shadow POKeMON after Rui's look: the code turns the battle camera to it (0x80208404 shot 2 /
-- 4) while the line runs; the dark smoke there is the Shadow sequence wzx_dark_pokemon (its particle bank, the
-- darkening colour keys, its sound) - the port plays that sequence on the POKeMON (camera through Cam36Battle,
-- records through the FX agent's SeqPlayer1 when it is installed). Which sequence the shot uses is
-- RECONSTRUCTED (the shot numbers' camera table is not read); the smoke ends with its sequence (it does not
-- keep playing: the game's Shadow POKeMON show no lasting smoke in battle outside Hyper Mode).
M.AURA_NAME = "wzx_dark_pokemon"
-- the FX agent's record player for these two sequences: OFF for now - in front round 1's runs its particle
-- pictures drew as striped blocks (to be checked with the FX agent: their bank / image import vs the player)
M.USE_FX = true -- fx: on - the stripes were round 33's GPT1 image offsets (counted from the group, not the texture part), fixed in Wzx33Import with fx round 1's import; a cache without colosseum_fx1.lua plays nothing
M.MAX_AURA = 5
M.MAX_LOOK = 6 -- seconds: give-up cap for the look (logged)
M.OFF = false

-- pure: which reveal a foe's Shadow POKeMON gets. ctx = { shadow, foe, partner, kind, flagFirstDone, hasBalls, seen }
-- returns nil (none) or { lines = { ids }, look = true, tutorial = bool }
function M.plan(ctx)
  if not ctx or not ctx.shadow or ctx.seen then return nil end
  if not ctx.foe then return nil end -- the player's: heart action only (Battle20)
  if not ctx.partner then return nil end
  local p = { look = true, lines = {} }
  if ctx.kind == M.KIND_TUTORIAL then
    p.tutorial = true
    p.lines = { M.TEXT.TUT1, M.TEXT.TUT2 }
    if not ctx.hasBalls then p.lines[#p.lines + 1] = M.TEXT.NOBALLS end
  else
    p.lines = { ctx.flagFirstDone and M.TEXT.LATER or M.TEXT.FIRST }
  end
  return p
end

-- ---- run-time context ----------------------------------------------------------------------
local function fieldOf(self) return self and self.f end

local function flagSet(self, id)
  local f = fieldOf(self)
  local fl = f and f.flags
  if fl and type(fl.test) == "function" then local ok, v = pcall(fl.test, fl, id); return ok and v or false end
  return false
end

-- Rui is with Wes: the field's partnerOn (scenes turn her on / off), else the story milestone the
-- cutscene code shows her from (FieldCutscene.PARTNER_FROM); tests / harnesses: opts.partner, M.forcePartner
local function partnerPresent(self)
  if self.opts and self.opts.partner ~= nil then return self.opts.partner and true or false end
  if M.forcePartner ~= nil then return M.forcePartner end
  local f = fieldOf(self)
  if not f then return false end
  if f.partnerOn ~= nil then return f.partnerOn and true or false end
  if f.partner then return true end
  local okC, FC = pcall(require, "src.colosseum.field.FieldCutscene")
  return okC and FC and FC.PARTNER_FROM and flagSet(self, FC.PARTNER_FROM) or false
end

local function battleKind(self)
  if self.opts and self.opts.battleKind then return self.opts.battleKind end
  local f = fieldOf(self)
  if not (f and f.cache) then return nil end
  if f._sr25 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Box25Import").PATH)
    f._sr25 = ok and type(d) == "table" and d or false
  end
  local d = f._sr25
  return d and d.battleKind and d.battleKind[self.id] or nil
end

local function hasBalls(self)
  if self.opts and self.opts.hasBalls ~= nil then return self.opts.hasBalls end
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and B19 and type(B19.ballCount) == "function" then
    local ok, n = pcall(B19.ballCount, self); if ok and type(n) == "number" then return n > 0 end
  end
  -- the field's bag: any ball item (ColosseumItems pocket "balls")
  local f = fieldOf(self)
  local bag = f and (f.bag or (f.state and f.state.bag))
  if type(bag) == "table" then
    for _, it in pairs(bag.balls or bag[2] or {}) do if type(it) == "table" and (it.n or it.count or 0) > 0 then return true end end
  end
  return true
end

local function isShadow(m) return m and (m.shadowId ~= nil or m.shadow == true) end

-- the events for one foe POKeMON (or nil)
function M.events(self, m)
  if M.OFF or not isShadow(m) then return nil end
  self.srSeen = self.srSeen or {}
  local ctx = { shadow = true, foe = true, partner = partnerPresent(self), kind = M.ROW90_OFF and battleKind(self) or M.battleRow90(self), -- r90
    flagFirstDone = flagSet(self, M.FLAG_FIRST_DONE), hasBalls = hasBalls(self), seen = self.srSeen[m] }
  local p = M.plan(ctx)
  self.srSeen[m] = true -- the done flag (field 0xD1) is set either way: once a battle
  if not p then
    if not ctx.partner then M.stats.noPartner = M.stats.noPartner + 1 end
    return nil
  end
  local names = { player = "WES", partner = "RUI" }
  pcall(function() local N = require("src.colosseum.field.FieldNames").get(self.f); names.player, names.partner = N.player or names.player, N.partner or names.partner end)
  local ev = { { t = "shadowlook", mon = m, tutorial = p.tutorial }, { t = "shadowaura", mon = m } }
  if not M.AURA90_OFF then ev = M.events90(m, p, names) else -- r90: the aura runs UNDER its line(s) (0x8022E6F0 order)
  for _, id in ipairs(p.lines) do
    ev[#ev + 1] = { t = "msg", id = id, vars = { [0x16] = m, [0x0D] = m, [0x2B] = names.player, [0x2C] = names.partner }, sr = true }
  end
  ev[#ev + 1] = { t = "shadowlookend", mon = m }
  end -- r90
  if p.tutorial then M.stats.tutorial = M.stats.tutorial + 1
  elseif ctx.flagFirstDone then M.stats.laterLines = M.stats.laterLines + 1
  else M.stats.firstLines = M.stats.firstLines + 1 end
  return ev
end

local function insertFront(queue, list)
  for i = #list, 1, -1 do table.insert(queue, 1, list[i]) end
end

-- ---- the look --------------------------------------------------------------------------------
function M.startLook(self, e)
  M.stats.reveals = M.stats.reveals + 1
  self.srHud = false
  self.msg = nil -- the HUD and the last line leave with the look (0x801EF7C4 0)
  local tr = self.trainers and self.trainers[1]
  local x, z, facing = 0, 0, 180
  if tr then x, z = tr.x or 0, tr.z or 0 end
  if not self.srRui then
    local ok, a = pcall(self.actorFor, self, M.RUI_ARCHIVE, x, z, facing)
    self.srRui = ok and a or false
  end
  local rui = self.srRui or nil
  if rui then
    rui.hidden = false; rui.x, rui.z = x, z
    self.actors.srRui = rui
    if tr then e.trWasHidden = tr.hidden; tr.hidden = true end
  end
  e.rui = rui
  -- the sequence's camera (wzx_dark_pokemon_look) on Rui's handle
  local okC, C36 = pcall(require, "src.colosseum.battle.Cam36Battle")
  local Cam = okC and require("src.colosseum.battle.BattleCam36")
  local D = Cam and Cam.data(self.f)
  local id = D and D.names and D.names[M.SEQ_NAME]
  local seq = id and D.seqs and D.seqs[id]
  if seq and rui then
    pcall(C36.start, self, rui, 1, seq, "idle")
    e.seq = true
    M.fx(self, id, rui, self.actors[e.mon])
  else
    M.stats.seqMissing = M.stats.seqMissing + 1
  end
  -- the motion the sequence's head names (front import), else Rui's idle
  local mot = M.lookMotion(self)
  if rui and mot then pcall(self.play, self, rui, mot) end
  if e.tutorial and tr and M.AURA90_OFF then pcall(self.play, self, self.trainers[1], 1) end -- r90: WES's motions come between the lines (srwes)
end

-- the FX agent's sequence player (battle/fx/SeqPlayer1), when present: particles, colour keys, sounds
function M.fx(self, id, a, other)
  if not M.USE_FX then return false end
  local ok, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  if not (ok and SP and SP.new and id and a) then return false end
  local okN, s = pcall(SP.new, self, id, a, other)
  if okN and s then self.fx1seqs = self.fx1seqs or {}; self.fx1seqs[#self.fx1seqs + 1] = s; M.stats.fx = (M.stats.fx or 0) + 1; return true, s end -- legends32: (+ the sequence, for its STOP)
  return false
end

-- legends32: the aura's STOP. The game runs the reveal's sequence as load / START / the line / WAIT / STOP (0x80208404 phase 3,
-- as fx/Hyper3 reads it); wzx_dark_pokemon's generators have no life of their own (genLife 0: they loop), so without the STOP
-- the port kept the smoke going into the command windows, where the command camera sits in front of it (seen in round 31's
-- raid and in any + trainer Shadow battle - kit legends21 out/sheet_l32_aura_cmd2.png). The STOP ends the generators; the
-- particles already out fade on their own, and the sequence ends with them.
function M.stopAura(self, e)
  local s = e and e.fxSeq
  if not s or e.stopped then return false end
  e.stopped = true
  for _, x in ipairs(s.systems or {}) do if x.sys then x.sys.gens = {} end end
  s.len = math.min(s.len or 0, s.clock or 0)
  M.stats.stops = (M.stats.stops or 0) + 1
  return true
end
function M.startAura(self, e)
  self.msg = nil
  local a = self.actors[e.mon]
  local Cam = require("src.colosseum.battle.BattleCam36")
  local D = Cam.data(self.f)
  local id = D and D.names and D.names[M.AURA_NAME]
  if e.r90 and D and D.names then id = D.names[e.tutorial and M.AURA90.tutorial or M.AURA90.other] or id end -- r90: the code's sequence
  local seq = id and D.seqs and D.seqs[id]
  if a and seq then
    pcall(require("src.colosseum.battle.Cam36Battle").start, self, a, 2, seq, "idle")
    e.seq = true
  end
  e.fx, e.fxSeq = M.fx(self, id, a) -- legends32: (the sequence kept for its STOP)
  M.stats.auras = (M.stats.auras or 0) + 1
  if e.r90 then self.sr90aura = e; self.srHud = false end -- r90
  if e.fxSeq and not M.DEPTH91_OFF then e.fxSeq.depth91 = true end -- r91: drawn in the 3D pass, depth-tested (fx/AuraDepth91) (the HUD stays hidden under the lines: Dolphin r90a f860-f1020)
end

-- r90: THE AURA UNDER ITS LINE (story r90, Dolphin dolphin2 c56 -> c57 / c58, frames scratch colosseum/r90/dol90 r90a / r90b).
-- 0x8022E6F0 runs the Shadow POKeMON's sequence through 0x80208404 (kind r23, phase r6): START (1) and THEN the line
-- (0x802624CC) - the smoke plays while the line is up. Other battles: START, the line, WAIT (2: 0x801DA94C, the
-- sequence played out), the line closed (0x8026246C), the done flag, REMOVE (3: 0x801DA8C4 -> 0x801DBB10 + 0x801DBDDC).
-- The first Shadow battle (kind 0x11): START, 0x7729 closed, STOP (4: 0x801DA9B4 -> 0x801DBB10), WES's motions 1 / 2
-- (0x801FBA24), START, 0x772A (+ 0x772B), STOP, ..., REMOVE, WES's motion 3. In Dolphin the smoke is up under every
-- page of the two lines and gone AT ONCE when a line closes (r90a f892 -> f900, r90b f0 -> f6), and the command phase
-- has none. Legends32's port stopped the aura BEFORE the lines (its event ended with the sequence's camera), so the
-- lines ran over fading smoke. M.AURA90_OFF = the legends32 order.
M.AURA90_OFF = false
-- r90: WHICH battle is "the first Shadow battle": 0x8022E8C0 asks the battle accessor 0x801F54A4 for kind 0x0D = the
-- current BATTLE ROW (FORMATS "Battle data accessor"), compared with 0x11 = battle 17 (TRUDLY, M1_houseA_1F). The port
-- compared the battle row's KIND byte (Box25's battleKind: battle 17 has kind 2, battle 9 kind 0x11), so TRUDLY's
-- MAKUHITA got 0x7717 instead of 0x7729 / 0x772A. M.ROW90_OFF = the kind byte again.
M.ROW90_OFF = false
function M.battleRow90(self)
  if self.opts and self.opts.battleKind then return self.opts.battleKind end -- (tests / harnesses)
  return tonumber(self.id)
end
-- r90: the aura's sequence: 0x80208404's kind r23 = 0 (3 for battle 17, 0x8022E8DC) -> effect 0x3A / 0xD9
-- (Round45Import.HYPER_EFFECTS) = wzx_dark_pokemon_battle / wzx_dark_pokemon_battle02 (archives 1441 / 1876 on the
-- USA disc), not wzx_dark_pokemon (1168, the field's)
M.AURA90 = { other = "wzx_dark_pokemon_battle", tutorial = "wzx_dark_pokemon_battle02" }
-- r90: a switch-in's reveal comes AFTER the switch's send-out line ("TRUDLY sent out MAKUHITA!", Dolphin r90a f660-f750,
-- then the look f780): 0x8021F16C calls 0x8022E6F0 once the send-out has played; the port queued the reveal before
-- that line. M.ORDER90_OFF = before it again.
M.ORDER90_OFF = false
M.SENDOUT90 = { [0x7676] = true }
function M.insertSwitch90(queue, ev)
  local at = 1
  local q1 = queue[1]
  if not M.ORDER90_OFF and q1 and q1.t == "msg" and M.SENDOUT90[q1.id] then at = 2 end
  for i = #ev, 1, -1 do table.insert(queue, at, ev[i]) end
  return at
end
-- r91: BETWEEN battle 17's two lines the Shadow POKeMON threatens (Dolphin r90a f900-f950: MAKUHITA's attack motion,
-- the camera on it and its trainer): 0x8022EA0C..EA38 = 0x802085C4(mon, 1, 1, 0, -1) starts the kind-1 (attack)
-- sequence of MOVE 1 (loaded at 0x8022E8EC by 0x80208750: 0x8011BEB4(0, move 1, field 0x1F) -> 0x801DDD28) on the
-- Shadow POKeMON, 0x80208554(mon, 1, 1, 6) waits on it (0x801DA698 state 6), then WES's motions 1 / 2; 0x802086E8
-- removes it at the end. The port: the move's attack sequence (Wzx33's move row) as the shot + the attack motion.
M.MOVE91 = 1
M.MOVE91_OFF = false
M.MOVE91_MIN, M.MOVE91_MAX = 1.2, 2.5 -- seconds (Dolphin: about 50 frames at 30 a second)
function M.startMove91(self, e)
  local a = self.actors and self.actors[e.mon]
  if not a then return end
  local okW, W = pcall(require, "src.colosseum.battle.Wzx33")
  local wd = okW and W.data(self.f)
  local row = wd and wd.moves and wd.moves[e.move]
  local Cam = require("src.colosseum.battle.BattleCam36")
  local D = Cam.data(self.f)
  local seq = row and row.attack and D and D.seqs and D.seqs[row.attack[1]]
  pcall(require("src.colosseum.battle.Cam36Battle").start, self, a, 2, seq, "attack")
  pcall(self.play, self, a, "attack")
  e.len = math.max(M.MOVE91_MIN, math.min(M.MOVE91_MAX, (a.mark or a.len or 0) / 60))
  if row and row.attack then M.fx(self, row.attack[1], a) end
  M.stats.moves91 = (M.stats.moves91 or 0) + 1
end
M.WES_MOTION90 = 0.5 -- seconds a motion (Dolphin r90a f956-f970: WES's shot between the lines, about a second in all)
function M.events90(m, p, names)
  local vars = { [0x16] = m, [0x0D] = m, [0x2B] = names.player, [0x2C] = names.partner }
  local ev = { { t = "shadowlook", mon = m, tutorial = p.tutorial } }
  local function line(id) ev[#ev + 1] = { t = "msg", id = id, vars = vars, sr = true } end
  if p.tutorial then
    ev[#ev + 1] = { t = "shadowaura", mon = m, r90 = true, tutorial = p.tutorial }
    line(p.lines[1])
    ev[#ev + 1] = { t = "shadowaurastop", mon = m }
    if not M.MOVE91_OFF then ev[#ev + 1] = { t = "srmove", mon = m, move = M.MOVE91 } end -- r91: the Shadow POKeMON's threat
    ev[#ev + 1] = { t = "srwes", motions = { 1, 2 } }
    ev[#ev + 1] = { t = "shadowaura", mon = m, r90 = true, tutorial = p.tutorial }
    for i = 2, #p.lines do line(p.lines[i]) end
    ev[#ev + 1] = { t = "shadowaurastop", mon = m }
  else
    ev[#ev + 1] = { t = "shadowaura", mon = m, r90 = true, tutorial = p.tutorial }
    for _, id in ipairs(p.lines) do line(id) end
    ev[#ev + 1] = { t = "shadowaurastop", mon = m, wait = true }
  end
  ev[#ev + 1] = { t = "shadowlookend", mon = m, tutorial = p.tutorial }
  return ev
end

-- r90: the sequence gone at once (STOP / REMOVE): no more generators, the particles out and the colour keys cleared,
-- the sequence off the battle's list
function M.remove90(self, e)
  local s = e and e.fxSeq
  if not s or e.removed then return false end
  M.stopAura(self, e)
  e.removed = true
  for _, x in ipairs(s.systems or {}) do if x.sys then x.sys.particles = {} end end
  for _, c in ipairs(s.colours or {}) do c.live, c.last = false, nil end
  for i = #(self.fx1seqs or {}), 1, -1 do if self.fx1seqs[i] == s then table.remove(self.fx1seqs, i) end end
  M.stats.removes = (M.stats.removes or 0) + 1
  return true
end

-- r90: is the aura's sequence played out (phase 2's wait)? its own length, capped by MAX_AURA
function M.auraPlayed90(self, e)
  local s = e and e.fxSeq
  if not s then return true end
  if (self.t - (e.t0 or self.t)) >= M.MAX_AURA then return true end
  return (s.clock or 0) >= (s.len or 0)
end

function M.lookMotion(self)
  local f = fieldOf(self)
  local ok, F1 = pcall(require, "src.colosseum.front.Front1Import")
  local doc = ok and F1 and f and f.cache and F1.load(f.cache)
  return doc and doc.reveal and doc.reveal.motion or nil
end

function M.lookDone(self, e)
  local age = self.t - (e.t0 or self.t)
  if age >= M.MAX_LOOK then
    if not e.gaveUp then e.gaveUp = true; pcall(function() require("src.core.Logger").info("colosseum shadow reveal: look gave up after %.1f s", age) end) end
    return true
  end
  if e.seq then return age > 0.3 and not self.cam36active end
  return age >= 1.5
end

function M.endLook(self, e)
  self.srHud = nil
  local rui = self.actors.srRui
  if rui then rui.hidden = true; self.actors.srRui = nil end
  local tr = self.trainers and self.trainers[1]
  if tr then tr.hidden = false end
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._shadowReveal then return end
  BA._shadowReveal = true
  pcall(function() require("src.colosseum.battle.fx.AuraDepth91").install() end) -- r91
  pcall(function() require("src.colosseum.battle.FoeName91").install() end) -- r91: the foe's class + name (code 0x25)
  local oNext, oDone, oHp = BA.next, BA.eventDone, BA.hpBoxes
  BA.next = function(self, ...)
    local q = self.queue
    -- round 19's guessed "There's a SHADOW POKeMON!" after a Shadow send-out (Battle19) is replaced by
    -- the game's reveal below: the game says it only through 0x8022E6F0 (and not at all without Rui)
    if q and not M.OFF then
      for i = #q, 1, -1 do
        local x = q[i]
        if x.t == "msg" and x.id == M.TEXT.LATER and not x.sr then table.remove(q, i); M.stats.r19Removed = (M.stats.r19Removed or 0) + 1 end
      end
    end
    -- the intro's last phase: every POKeMON out, before the first command
    if not self.srIntro and q and q[1] and q[1].t == "command" then
      self.srIntro = true
      local all = {}
      for _, m in ipairs(self.b.sides[2].active or {}) do
        local ev = M.events(self, m)
        if ev then for _, x in ipairs(ev) do all[#all + 1] = x end end
      end
      if #all > 0 then insertFront(q, all) end
    end
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "switch" and e.side == 2 and e.mon then
      local ev = M.events(self, e.mon)
      if ev then M.stats.switchIns = M.stats.switchIns + 1; M.insertSwitch90(self.queue, ev) end -- r90: after its send-out line
    elseif e and e.t == "shadowlook" then
      M.startLook(self, e)
    elseif e and e.t == "shadowaura" then
      M.endLook(self, e)
      M.startAura(self, e)
    elseif e and e.t == "shadowlookend" then
      M.endLook(self, e)
      if self.sr90aura then M.remove90(self, self.sr90aura); self.sr90aura = nil end -- r90: REMOVE (phase 3)
      if e.tutorial and self.trainers and self.trainers[1] then pcall(self.play, self, self.trainers[1], 3) end -- r90: 0x8022EB68
    elseif e and e.t == "srmove" then -- r91
      self.msg = nil
      M.startMove91(self, e)
    elseif e and e.t == "srwes" then -- r90: WES's motions between the first battle's lines
      local tr = self.trainers and self.trainers[1]
      if tr then pcall(self.play, self, tr, e.motions[1]) end
      if tr and not M.MOVE91_OFF then pcall(require("src.colosseum.battle.Cam36Battle").start, self, tr, 1, nil, nil) end -- r91: the shot on WES (Dolphin r90a f956)
      e.k = 1
      self.msg = nil -- r90: the line has closed (Dolphin r90a f956: no box over WES's shot)
    end
    return r
  end
  BA.eventDone = function(self, e, dt)
    if e and e.t == "shadowaura" and e.r90 then return true end -- r90: START, then the line at once
    if e and e.t == "shadowaurastop" then -- r90: STOP (4) / WAIT (2) + REMOVE (3)
      local a = self.sr90aura
      if e.wait and a and not M.auraPlayed90(self, a) then return false end
      if a then M.remove90(self, a); self.sr90aura = nil end
      return true
    end
    if e and e.t == "srmove" then -- r91
      local age = self.t - (e.t0 or self.t)
      if age >= (e.len or M.MOVE91_MIN) then
        local a = self.actors and self.actors[e.mon]
        if a then pcall(self.play, self, a, "idle") end
        return true
      end
      return false
    end
    if e and e.t == "srwes" then -- r90: motion 1, then 2 (0x801FBA24 twice), about a second each
      local age = self.t - (e.t0 or self.t)
      if e.k == 1 and age >= M.WES_MOTION90 then
        e.k = 2
        local tr = self.trainers and self.trainers[1]
        if tr and e.motions[2] then pcall(self.play, self, tr, e.motions[2]) end
      end
      return age >= 2 * M.WES_MOTION90
    end
    if e and e.t == "shadowlook" then return M.lookDone(self, e) end
    if e and e.t == "shadowlookend" then return true end
    if e and e.t == "shadowaura" then
      local age = self.t - (e.t0 or self.t)
      local over = age >= M.MAX_AURA or (e.seq and (age > 0.3 and not self.cam36active)) or (not e.seq and age >= 2)
      if over then M.stopAura(self, e) end -- legends32: the STOP when the reveal's aura event ends
      return over and true or false
    end
    return oDone(self, e, dt)
  end
  BA.hpBoxes = function(self, ...)
    if self.srHud == false then return end
    return oHp(self, ...)
  end
end

return M
