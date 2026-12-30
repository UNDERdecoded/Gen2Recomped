-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A STORY / TRAINER BATTLE ON SCREEN (round 18), run over the field by
-- field/FieldBattle18 when native 102 / 152 starts one.
--
-- FROM THE DISC (the cache): the battle's row -> its battle field -> the
-- "_bf" stage model; the trainers' battle models (start.dol's trainer model
-- table) and the POKeMON models (the species -> model table) with their .pkx
-- MOTIONS (motion 0 idle, 2 a physical attack, 4 a special one, 8 a hit, 10
-- fainting - which motion row is which is RECONSTRUCTED from their shapes: row
-- 9 plays row 8's animation then row 10's, a hit followed by the fall); the
-- windows (start.dol's window table): 0x4B the command window (four entries:
-- common 316-320), 0x4C the moves (four names, PP / type box),
-- 0x45-0x48 the HP boxes, 0x50 the message line; the lines (fight_common's
-- "fight" table: BattleText); the rules' data (BattleRules).
-- RECONSTRUCTED: where the POKeMON and trainers stand, the camera (a fixed
-- view with a short sweep at the start: the battle camera code is not read),
-- which HP box is whose (left = the player's), the message box's backing,
-- the motions' timing (one motion at a time, waiting to its hit mark), the
-- target pointer, the AI (BattleRules.choose), the KO switch (the next
-- healthy POKeMON comes in), entries 2-4 (a note: not ported).

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")
local MM = require("src.colosseum.render.ModelMesh")
local R = require("src.colosseum.battle.BattleRules")
local T = require("src.colosseum.battle.BattleText")

local BA = {}
BA.__index = BA

BA.WIN = { CMD = 0x4B, MOVES = 0x4C, MSG = 0x50, HP = { [1] = { 0x47, 0x48 }, [2] = { 0x46, 0x45 } } }
-- HP box elements (offsets inside their windows): name, level, HP text, HP bar
BA.HP_EL = { [1] = { name = 174, level = 173, hptext = 172, bar = 1339 }, [2] = { name = 163, level = 162, hptext = 161, bar = 1331 } }
BA.CMD_EL = { prompt = 180 }
BA.MOVE_EL = { names = { 196, 197, 198, 199 }, pp = 194, type = 195 }
BA.MSG_EL = 103
BA.TEXT = { FIGHT = 316, ITEMS = 317, PKMN = 318, CALL = 320, WANTS = 30318, SENT2 = 30324, SENT1 = 30323, GO2 = 30329,
  GO1 = 30330, WHAT = 30402, WON = 30268, OUT = 30023, WHITED = 30024 }
-- motions (.pkx motion rows)
BA.MOTION = { idle = 0, attack = 2, special = 4, damage = 8, faint = 10, throw = 1 }
-- places (RECONSTRUCTED)
BA.MON_X, BA.MON_Z, BA.TRAINER_Z = 22, 36, 78
BA.CAM = { eye = { 62, 44, 128 }, at = { -4, 8, -14 }, fov = 40 }
BA.INTRO_CAM = { eye = { 0, 22, 10 }, at = { 0, 14, -70 } }
BA.TYPE_SPEED = 50  -- characters a second
BA.HOLD = 1.1       -- a line stays this long once printed (battle lines go on by themselves)
BA.MAX_WAIT = 2.2   -- any one motion waits at most this long
BA.stats = {}

local WHITE, GOLD, GREY, SHADOW = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.55, 0.55, 0.55, 1 }, { 0, 0, 0, 0.6 }
local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
local function lerp(a, b, t) return a + (b - a) * t end

local function load(f, path)
  local ok, v = pcall(f.cache.loadLua, f.cache, path)
  return ok and type(v) == "table" and v or nil
end

-- ---- data ----------------------------------------------------------------------------------
function BA.data(f)
  if f._battle18 ~= nil then return f._battle18 or nil end
  local d = {
    b18 = load(f, require("src.colosseum.BattleImport").PATH),
    battle = load(f, "data/generated/colosseum_battle.lua"),
    party = load(f, require("src.colosseum.ColosseumParty").PATH),
    summary = load(f, "data/generated/colosseum_summary.lua"),
    pkx = load(f, require("src.colosseum.PkxImport").PATH),
    common = load(f, "data/generated/colosseum_text/common.lua") or {},
    fight = load(f, "data/generated/colosseum_text/fight.lua"),
    tables = require("src.colosseum.field.FieldMenuFlow").tables(f),
  }
  if not (d.b18 and d.battle and d.battle.moves and d.party and d.tables and d.fight) then f._battle18 = false; return nil end
  f._battle18 = d
  return d
end

local function speciesName(d, sp)
  local row = d.party.species and d.party.species[sp]
  return row and clean(d.common[row.n]) or ("#" .. tostring(sp))
end

function BA.src(d, sp, level, moves, extra)
  local row = d.party.species and d.party.species[sp]
  local srow = d.summary and d.summary.species and d.summary.species[sp]
  local s = { name = speciesName(d, sp), species = sp, level = level, base = row and row.b, types = srow and srow.t or { 0, 0 }, moves = moves }
  s.abilities = srow and type(srow.a) == "table" and srow.a or nil -- cpfix1: the species' two abilities (BattleRules.abilityOf: LEVITATE)
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end

-- ---- making a battle -------------------------------------------------------------------------
-- opts: { party = the field's party list, seed, onDone = function(result) }
function BA.new(f, battleId, opts)
  opts = opts or {}
  local d = BA.data(f)
  if not d then return nil, "battle data missing (re-import the disc)" end
  local row = d.b18.battles and d.b18.battles[battleId]
  local CT = require("src.colosseum.ColosseumTables")
  local opp = CT.battle(d.tables, battleId)
  if not (row and opp and #opp > 0) then return nil, "battle " .. tostring(battleId) .. " has no opponents" end
  local self = setmetatable({ f = f, d = d, id = battleId, row = row, opts = opts, t = 0, queue = {}, actors = {},
    phase = "intro", log = {}, stats = { turns = 0, lines = 0, motions = 0, drawMs = 0, poseMs = 0 } }, BA)
  -- the foe side: every opposing trainer's POKeMON, in order
  local foeParty, names = {}, {}
  for _, o in ipairs(opp) do
    names[#names + 1] = clean(d.common[o.n]) or "?"
    for _, m in ipairs(o.mons) do
      foeParty[#foeParty + 1] = BA.src(d, m.sp, m.lv or 5, m.moves, { nature = m.nature })
    end
  end
  self.foeName = names[1]
  self.foeTrainer = opp[1].id
  -- the player's side: the field's party (HP carried)
  local mine = {}
  for _, m in ipairs(opts.party or {}) do
    if m.species then
      -- friendship: the member's, else the gift's field 0x99 for its species (ColosseumBattleData's
      -- gifts: 220 on the new game's two; the field's meaning is UNVERIFIED)
      local fr = m.friendship
      for _, gft in ipairs(d.battle.gifts or {}) do
        if not fr and gft.species == m.species and gft.sets then fr = gft.sets[153] end
      end
      mine[#mine + 1] = BA.src(d, m.species, m.level or 5, m.moves, { hp = m.hp, max = m.max, name = m.name, member = m, friendship = fr })
    end
  end
  if #mine == 0 then return nil, "no party" end
  self.b = R.new({ moves = d.battle.moves, types = d.b18.types }, {
    { name = "WES", party = mine },
    { name = self.foeName, party = foeParty, ai = true, trainer = self.foeTrainer },
  }, { seed = opts.seed, double = require("src.colosseum.battle.Battle23").isDouble(f and f.cache, battleId, row) }) -- round 23: the battle's style (byte +1), not byte +2
  pcall(function() require("src.colosseum.battle.Order13").attach(self.b) end) -- cbfx13: spread moves hit in battler-index order (Gen 3's loop; Dolphin m3)
  self.ctx = { fight = d.fight, common = d.common, moveName = function(id) return T.moveName(d.battle.moves, d.common, id) end }
  self:loadScene()
  -- the opening lines
  local foe, me = self.b.sides[2].active, self.b.sides[1].active
  self:push({ t = "msg", id = BA.TEXT.WANTS, vars = { [0x25] = self.foeName } })
  self:push({ t = "appear", side = 2 })
  self:push({ t = "msg", id = #foe > 1 and BA.TEXT.SENT2 or BA.TEXT.SENT1, vars = { [0x25] = self.foeName, [0x16] = foe[1], [0x17] = foe[2] } })
  self:push({ t = "appear", side = 1 })
  self:push({ t = "msg", id = #me > 1 and BA.TEXT.GO2 or BA.TEXT.GO1, vars = { [0x15] = me[1], [0x14] = me[2], [0x0D] = me[1] } })
  self:push({ t = "command" })
  BA.stats.last = self.stats
  return self
end

-- ---- the scene ------------------------------------------------------------------------------
local function findRec(f, archive)
  for _, list in ipairs({ f.index.pokemon or {}, f.index.trainers or {}, f.index.rooms or {} }) do
    for _, rec in ipairs(list) do if rec.archive == archive then return rec end end
  end
  return nil
end
BA.findRec = findRec

function BA:actorFor(archive, x, z, facing)
  local f = self.f
  local rec = archive and findRec(f, archive)
  if not rec then return nil end
  local FA = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(FA.model, f, rec)
  if not (ok and m and m.mesh) then return nil end
  local a = FA.new(m, nil, x, 0, z, facing)
  a.archive = archive
  a.info = self.d.pkx and self.d.pkx.models and self.d.pkx.models[archive]
  self:play(a, "idle")
  return a
end

-- the clip of a motion: the .pkx motion row's first animation (1-based clip); nil = none
function BA.motionClip(info, motion)
  local mr = info and info.mot and info.mot[motion]
  return mr and mr.a and mr.a[1] and mr.a[1] + 1 or nil, mr
end

function BA:play(a, name)
  local FA = require("src.colosseum.field.FieldActor")
  local idx, mr = BA.motionClip(a.info, BA.MOTION[name] or 0)
  if not idx and name ~= "idle" then idx, mr = BA.motionClip(a.info, 0) end
  local clip = idx and FA.clip(a.m, idx)
  if not clip and name == "idle" then idx = a.m and FA.roleClip(a.m, nil, "idle"); clip = idx and FA.clip(a.m, idx) or nil end -- round 44: a model with no clips (the EGG) stays still
  a.clip, a.clipIx, a.frame, a.motion = clip, idx, 0, name
  a.once = name ~= "idle"
  -- the hit mark: the motion row's second timing word (half frames), else half the clip
  local mark = mr and mr.t and (mr.t[2] or mr.t[1])
  a.mark = mark and mark / 2 or (clip and clip.frames / 2 or 20)
  a.len = clip and clip.frames or 30
  self.stats.motions = self.stats.motions + 1
end

function BA:loadScene()
  local f, d = self.f, self.d
  local fieldRow = d.b18.fields and d.b18.fields[self.row.field or -1]
  self.stageName = fieldRow and fieldRow.archive
  local rec = self.stageName and findRec(f, self.stageName)
  if rec then
    local CmdlMesh = require("src.colosseum.render.CmdlMesh")
    local ok, mesh = pcall(CmdlMesh.load, f.cache, rec.file, f.texCache)
    if ok and mesh then self.stage = mesh; self.stageRec = rec end
  end
  -- trainers
  local tr = d.b18.trainers or {}
  local function trainerModel(id)
    local t = tr[id]
    local m = t and d.b18.models and d.b18.models[t.model]
    return m and m.archive
  end
  self.trainers = {
    [1] = self:actorFor(trainerModel(1) or "pkx_ken_a1", 0, BA.TRAINER_Z, 180),
    [2] = self:actorFor(trainerModel(self.foeTrainer), 0, -BA.TRAINER_Z, 0),
  }
  self.trainerArchive = { trainerModel(1), trainerModel(self.foeTrainer) }
  for k = 1, 2 do
    for i, m in ipairs(self.b.sides[k].active) do self:monActor(m, k, i); self.actors[m].hidden = true end
  end
end

function BA:monActor(m, k, i)
  local Sum = require("src.colosseum.field.FieldSummary17")
  local archive = Sum.archiveFor(self.d.pkx, m.species, 0)
  local x = (i == 1 and -1 or 1) * BA.MON_X * (k == 1 and 1 or -1)
  local z = k == 1 and BA.MON_Z or -BA.MON_Z
  local a = self:actorFor(archive, x, z, k == 1 and 180 or 0)
  if a then a.mon = m end
  self.actors[m] = a or false
  return a
end

-- ---- the event queue ------------------------------------------------------------------------
function BA:push(e) self.queue[#self.queue + 1] = e end

function BA:line(id, vars)
  if not self.xd and type(vars) == "table" and vars[0x13] == "WES" then -- myname1: the lines call the player WES: his own name (XD: XdBattle)
    local s1 = self.b and self.b.sides and self.b.sides[1]
    local v = {}
    for k, x in pairs(vars) do v[k] = x end
    v[0x13] = s1 and type(s1.name) == "string" and s1.name ~= "WES" and s1.name or require("src.colosseum.PlayerName").get()
    vars = v
  end
  local s = T.format(self.ctx, id, vars, not self.xd) -- r90: page breaks (XD: its own line code)
  if not s then return "" end
  self.stats.lines = self.stats.lines + 1
  self.log[#self.log + 1] = s:gsub("\n", " ")
  return s
end

function BA:next()
  local e = table.remove(self.queue, 1)
  self.cur = e
  if not e then return end
  e.t0 = self.t
  if e.t == "msg" then
    local txt = e.text90 or self:line(e.id, e.vars) -- r90
    local p = txt:find("\f", 1, true) -- r90: one page a box, the rest queued next (BattleText.PAGE90)
    if p then table.insert(self.queue, 1, { t = "msg", id = e.id, vars = e.vars, sr = e.sr, text90 = txt:sub(p + 1), page90 = true }); txt = txt:sub(1, p - 1) end -- r90
    self.msg = { text = txt, t = 0 }
  elseif e.t == "motion" then
    local a = self.actors[e.mon]
    if a then self:play(a, e.motion) else e.done = true end
  elseif e.t == "hp" then
    e.mon.shown = e.from
  elseif e.t == "appear" then
    for _, m in ipairs(self.b.sides[e.side].active) do local a = self.actors[m]; if a then a.hidden = false; a.fade = 0 end end
  elseif e.t == "switch" then
    local old = self.actors[e.out]
    if old then old.hidden = true end
    local a = self.actors[e.mon] or self:monActor(e.mon, e.side, e.slot)
    if a then
      a.x = (e.slot == 1 and -1 or 1) * BA.MON_X * (e.side == 1 and 1 or -1)
      a.z = e.side == 1 and BA.MON_Z or -BA.MON_Z
      a.hidden, a.fade = false, 0
      self:play(a, "idle")
    end
  elseif e.t == "faint" then
    local a = self.actors[e.mon]
    if a then a.fading = 0 end
  elseif e.t == "command" then
    self:startCommand()
  elseif e.t == "end" then
    self.result = e.result
    if e.result == "won" then
      if not self.xdWild then self:push({ t = "msg", id = BA.TEXT.WON, vars = { [0x25] = self.foeName } }) end -- xd42s: no trainer win line in an XD wild (POKe SPOT) battle (port showed "Player defeated !")
    else
      self:push({ t = "msg", id = BA.TEXT.OUT, vars = { [0x13] = "WES" } })
      self:push({ t = "msg", id = BA.TEXT.WHITED, vars = { [0x13] = "WES" } })
    end
    self:push({ t = "finish" })
  elseif e.t == "finish" then
    self.phase = "done"
  end
end

-- is the current event over?
function BA:eventDone(e, dt)
  if e.done then return true end
  local age = self.t - e.t0
  if e.t == "msg" then
    local m = self.msg
    local n = #(m.text or "")
    m.t = m.t + dt
    local shown = math.floor(m.t * BA.TYPE_SPEED)
    if shown >= n then
      m.full = true
      m.hold = (m.hold or 0) + dt
      if m.hold >= BA.HOLD or m.skip then return true end
    end
    return false
  elseif e.t == "motion" then
    local a = self.actors[e.mon]
    if not a then return true end
    local wait = e.motion == "faint" and (a.len / 60) or (a.mark / 60)
    return age >= math.min(BA.MAX_WAIT, math.max(0.35, wait))
  elseif e.t == "hp" then
    local k = math.min(1, age / 0.6)
    e.mon.shown = lerp(e.from, e.to, k)
    if k >= 1 then e.mon.shown = nil; return true end
    return false
  elseif e.t == "faint" then
    local a = self.actors[e.mon]
    if a then a.fading = math.min(1, age / 0.6); if a.fading >= 1 then a.hidden = true end end
    return age >= 0.6
  elseif e.t == "appear" or e.t == "switch" then
    for _, a in pairs(self.actors) do if a and a.fade then a.fade = math.min(1, age / 0.4) end end
    return age >= 0.45
  elseif e.t == "command" then
    return self.phase ~= "command"
  elseif e.t == "finish" then
    return false
  end
  return true
end

-- ---- the command windows ----------------------------------------------------------------------
function BA:startCommand()
  self.phase = "command"
  self.choices = {}
  self.cmd = { k = 0, stage = "cmd", sel = 1 }
  self:nextChooser()
end

function BA:nextChooser()
  local side = self.b.sides[1]
  local c = self.cmd
  c.k = c.k + 1
  while side.active[c.k] and not R.alive(side.active[c.k]) do c.k = c.k + 1 end
  if not side.active[c.k] then return self:runTurn() end
  c.stage, c.sel, c.note = "cmd", 1, nil
  c.mon = side.active[c.k]
  c.prompt = self:line(BA.TEXT.WHAT, { [0x13] = c.mon })
  self.msg = { text = c.prompt, t = 99, full = true }
end

function BA:runTurn()
  local acts = {}
  for _, ch in ipairs(self.choices) do acts[#acts + 1] = ch end
  for _, m in ipairs(self.b.sides[2].active) do
    if R.alive(m) then
      local c = R.choose(self.b, m)
      acts[#acts + 1] = { mon = m, move = c.move, target = c.target }
    end
  end
  local ev = R.turn(self.b, acts)
  self.stats.turns = self.stats.turns + 1
  for _, e in ipairs(ev) do self:push(e) end
  if not self.b.over then self:push({ t = "command" }) end
  self.phase = "play"
  self.cmd = nil
  self.msg = nil
end

function BA:sound(id, what)
  local W = GameWindows.get(self.f)
  if W then pcall(require("src.colosseum.field.FieldPartyActions").sound, { f = self.f }, W, id, what) end
end

function BA:usableMoves(m)
  local n = 0
  for _, s in ipairs(m.moves) do if s.pp > 0 then n = n + 1 end end
  return n
end

function BA:keypressed(key)
  if self.phase ~= "command" then
    if A[key] and self.msg and self.msg.full then self.msg.skip = true end
    return true
  end
  local c = self.cmd
  if not c then return true end
  local up, down, left, right = key == "up" or key == "w", key == "down" or key == "s", key == "left" or key == "a", key == "right" or key == "d"
  if c.stage == "cmd" then
    -- a 2 x 2 grid (common 316 317 / 318 320)
    local s = c.sel
    if left or right then s = (s % 2 == 1) and s + 1 or s - 1 end
    if up or down then s = s <= 2 and s + 2 or s - 2 end
    if s ~= c.sel then c.sel = s; c.note = nil; self:sound(BA.WIN.CMD, "move") end
    if A[key] then
      self:sound(BA.WIN.CMD, "decide")
      if c.sel == 1 then
        if self:usableMoves(c.mon) == 0 then
          self.choices[#self.choices + 1] = { mon = c.mon, move = 0 }
          return self:nextChooser()
        end
        c.stage, c.sel = "move", 1
      else
        c.note = "Not ported yet: only the first entry works in round 18's battles."
      end
    elseif B[key] and c.k > 1 then
      -- back to the previous POKeMON's choice
      table.remove(self.choices)
      c.k = c.k - 2
      self:sound(BA.WIN.CMD, "cancel")
      return self:nextChooser()
    end
  elseif c.stage == "move" then
    local n = #c.mon.moves
    local s = c.sel
    if left or right then s = (s % 2 == 1) and s + 1 or s - 1 end
    if up or down then s = s <= 2 and s + 2 or s - 2 end
    if s >= 1 and s <= n and s ~= c.sel then c.sel = s; self:sound(BA.WIN.MOVES, "move") end
    if A[key] then
      local slot = c.mon.moves[c.sel]
      if not slot or slot.pp <= 0 then self:sound(BA.WIN.MOVES, "cancel"); return true end
      self:sound(BA.WIN.MOVES, "decide")
      local mv = self.d.battle.moves[slot.id]
      local foes = {}
      for _, m in ipairs(self.b.sides[2].active) do if R.alive(m) then foes[#foes + 1] = m end end
      if (mv.target or 0) == R.TARGET.ONE and #foes > 1 then
        c.stage, c.move, c.foes, c.sel = "target", c.sel, foes, 1
      else
        self.choices[#self.choices + 1] = { mon = c.mon, move = c.sel, target = foes[1] }
        return self:nextChooser()
      end
    elseif B[key] then
      c.stage, c.sel = "cmd", 1
      self:sound(BA.WIN.MOVES, "cancel")
    end
  elseif c.stage == "target" then
    if left or right or up or down then c.sel = c.sel % #c.foes + 1; self:sound(BA.WIN.MOVES, "move") end
    if A[key] then
      self:sound(BA.WIN.MOVES, "decide")
      self.choices[#self.choices + 1] = { mon = c.mon, move = c.move, target = c.foes[c.sel] }
      return self:nextChooser()
    elseif B[key] then
      c.stage, c.sel = "move", c.move
      self:sound(BA.WIN.MOVES, "cancel")
    end
  end
  return true
end

function BA:gamepadpressed(b)
  local map = { a = "return", b = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", start = "return" }
  if map[b] then return self:keypressed(map[b]) end
  return true
end

-- touch: a tap is A (the menus are played with the pad; phones get a confirm)
function BA:touchpressed() return self:keypressed("return") end

-- ---- update -----------------------------------------------------------------------------------
BA.DEFER_END60 = true -- story60
function BA:update(dt)
  dt = math.min(dt, 1 / 20)
  local wasDone = self.phase == "done" -- story60: the end is handled one update after "finish" (Trans7's 1.0 s fade to black, 0x801EFF4C, sees "done" first)
  self.t = self.t + dt
  for _, a in pairs(self.actors) do
    if a then self:stepActor(a, dt) end
  end
  for _, a in pairs(self.trainers) do if a then self:stepActor(a, dt) end end
  -- events
  for _ = 1, 8 do
    local e = self.cur
    if not e then
      if #self.queue == 0 then break end
      self:next()
    else
      if self:eventDone(e, dt) then self.cur = nil; dt = 0 else break end
    end
  end
  if self.phase == "done" and not self.finished and (wasDone or not BA.DEFER_END60) then
    self.finished = true
    self:writeBack()
    if self.opts.onDone then self.opts.onDone(self.result or "won", self) end
  end
end

function BA:stepActor(a, dt)
  if not a.clip then return end
  a.frame = a.frame + dt * 60
  if a.frame >= a.len then
    if a.once then
      if a.motion == "faint" then a.frame = a.len - 0.01
      else self:play(a, "idle") end
    else a.frame = a.frame % math.max(1, a.len) end
  end
end

-- HP back into the field's party
function BA:writeBack()
  for _, m in ipairs(self.b.sides[1].party) do
    local mem = m.src and m.src.member
    if mem then mem.hp = m.hp; mem.status = m.status end
  end
end

-- ---- drawing -----------------------------------------------------------------------------------
function BA:camera(vw, vh)
  local c, k = BA.CAM, 1
  local age = self.t
  if self.introT == nil then self.introT = 0 end
  local intro = math.max(0, 1 - age / 3.2)
  local e, at = c.eye, c.at
  if intro > 0 then
    local t = 1 - intro
    t = t * t * (3 - 2 * t)
    e = { lerp(BA.INTRO_CAM.eye[1], c.eye[1], t), lerp(BA.INTRO_CAM.eye[2], c.eye[2], t), lerp(BA.INTRO_CAM.eye[3], c.eye[3], t) }
    at = { lerp(BA.INTRO_CAM.at[1], c.at[1], t), lerp(BA.INTRO_CAM.at[2], c.at[2], t), lerp(BA.INTRO_CAM.at[3], c.at[3], t) }
  else
    -- a slow sway (RECONSTRUCTED: the game's battle camera moves; its code is not read)
    local s = math.sin(age * 0.25) * 6
    e = { c.eye[1] + s, c.eye[2], c.eye[3] }
  end
  local view = MM.lookAt(e[1], e[2], e[3], at[1], at[2], at[3])
  return MM.mul4(MM.perspective(math.rad(c.fov), vw / vh, 2, 4000), view), view
end

function BA:draw3d(L)
  local f = self.f
  local scale = (require("src.colosseum.field.Field").SCALES or { 1 })[f.scaleIx or 1] or 1
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  local t0 = love.timer.getTime()
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  require("src.colosseum.render.gfx.Gfx").bind(self, "battle") -- gfx: graphics settings target (MSAA / HDR / depth texture)
  do local r, gg, b = require("src.colosseum.models.ClearColour").get({ 0.05, 0.05, 0.08 }); g.clear(r, gg, b, 1, true, 1) end -- models r5: the game clears to black (models/ClearColour)
  local vp, view = self:camera(vw, vh)
  if self.stage then self.stage:draw(vp, { flipY = -1, texMatrix = true, view = view }) end
  pcall(require("src.colosseum.battle.fx.AuraDepth91").preActors, self, vp) -- cbfx1: the reveal smoke before the battlers (Colosseum only)
  local opts = { flipY = -1, texMatrix = true, lights19 = self.lights19 } -- xd39o19: lights19 = XD's stage light set per actor (src/xd/Xd39BLight; nil in Colosseum)
  local pose = 0
  local function drawActor(a)
    if not a or a.hidden then return end
    local alpha = 1
    if a.fade then alpha = alpha * a.fade end
    if a.fading then alpha = alpha * (1 - a.fading) end
    if alpha <= 0.02 then return end
    g.setColor(1, 1, 1, alpha)
    a:draw(vp, view, opts)
    pose = pose + (a.poseMs or 0)
  end
  -- xdsnag5: XD only - the move sequences' scene models (MoveFx1 lends them as trainers "fx1model<i>") draw AFTER the
  -- battlers and the snag thrower (actors.srRui), as the game draws every OPA part before the XLU pass (render/XluPass77):
  -- the snag burst's additive spheres (z compare, no z update) drawn first were painted over by the glove (Dolphin sn9
  -- D88..D117: the glove washed white inside the burst; port: dark glove in a pink halo). BA.FXLATE5 = false (or XDSNAG5=0) = before.
  if BA.FXLATE5 == nil then BA.FXLATE5 = not (os.getenv and os.getenv("XDSNAG5") == "0") end -- xdsnag5
  local late5 = (self.xd17 and BA.FXLATE5) and {} or nil -- xdsnag5
  for k, a in pairs(self.trainers) do
    if late5 and type(k) == "string" and k:find("^fx1model%d") then late5[#late5 + 1] = k else drawActor(a) end -- xdsnag5
  end
  for _, a in pairs(self.actors) do drawActor(a) end
  if late5 and #late5 > 0 then -- xdsnag5: in the records' order
    table.sort(late5, function(x, y) return tonumber(x:sub(9)) < tonumber(y:sub(9)) end)
    for _, k in ipairs(late5) do drawActor(self.trainers[k]) end
  end
  g.setColor(1, 1, 1, 1)
  require("src.colosseum.render.gfx.Gfx").finish(self, vp, view) -- gfx: shadows / post-processing
  g.setCanvas()
  g.pop()
  self.vp, self.vw, self.vh = vp, vw, vh
  self.canvas:setFilter("linear", "linear")
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
  self.stats.draw3dMs = (love.timer.getTime() - t0) * 1000
  self.stats.poseMs = pose
end

-- a 3D point -> the 640 x 480 menu space (for the target pointer)
function BA:project(ui, L, x, y, z)
  local m = self.vp
  if not m then return nil end
  local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
  local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
  local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
  if cw <= 0 then return nil end
  local sx = L.view.x + (cx / cw * 0.5 + 0.5) * L.view.w
  local sy = L.view.y + (0.5 - cy / cw * 0.5) * L.view.h
  return (sx - (ui.ox or 0)) / (ui.s or 1), (sy - (ui.oy or 0)) / (ui.s or 1)
end

local function hpColour(r)
  if r > 0.5 then return { 0.3, 0.9, 0.35, 1 } elseif r > 0.2 then return { 0.95, 0.8, 0.2, 1 } end
  return { 0.95, 0.25, 0.2, 1 }
end

function BA:hpBoxes(W, ui)
  local P = require("src.colosseum.field.FieldPdaScreen")
  for k = 1, 2 do
    for i, m in ipairs(self.b.sides[k].active) do
      local a = self.actors[m]
      local id = BA.WIN.HP[k][i]
      local w = W:window(id)
      if w and a and not a.hidden then
        -- the second frame layer (0x0B / 0x0A pieces) and the run-time face picture (sprite 421:
        -- the game draws the POKeMON's face there) are left out (RECONSTRUCTED choice)
        local o = P.windowOpts(W, ui, id, {})
        for _, x in ipairs(W:elements(id)) do
          local s = x.e.s
          if s == 10 or s == 11 or s == 421 or (s == 0 and x.e.w == 42) then o.skip[x.i] = true end
        end
        W:drawWindow(ui, id, o)
        local E = BA.HP_EL[k]
        local function el(n) return W.doc.elements[n] end
        local nm, lv, ht, bar = el(E.name), el(E.level), el(E.hptext), el(E.bar)
        local fs = 0.8
        if nm then ui:text(1, m.name, w.x + nm.x, w.y + nm.y - 4, { color = WHITE, shadow = SHADOW, scale = fs }) end
        if lv then ui:text(1, tostring(m.level), w.x + lv.x, w.y + lv.y - 4, { color = WHITE, shadow = SHADOW, scale = fs }) end
        local hp = m.shown or m.hp
        if bar then
          local r = math.max(0, math.min(1, hp / math.max(1, m.max)))
          local g = love.graphics
          g.setColor(0.08, 0.08, 0.1, 0.9)
          g.rectangle("fill", w.x + bar.x, w.y + bar.y, bar.w, bar.h)
          g.setColor(hpColour(r))
          g.rectangle("fill", w.x + bar.x, w.y + bar.y, math.floor(bar.w * r + 0.5), bar.h)
          g.setColor(1, 1, 1, 1)
        end
        if ht and k == 1 then
          ui:text(1, ("%d/%d"):format(math.floor(hp + 0.5), m.max), w.x + ht.x, w.y + ht.y - 4,
            { color = WHITE, shadow = SHADOW, scale = fs, align = "right", w = ht.w })
        end
        if m.status and nm then
          ui:text(1, m.status:upper(), w.x + nm.x + nm.w - 30, w.y + nm.y + 14, { color = GOLD, shadow = SHADOW, scale = 0.6 })
        end
      end
    end
  end
end

function BA:messageBox(W, ui)
  local m = self.msg
  if not m or not m.text or m.text == "" then return end
  local e = W.doc.elements[BA.MSG_EL]
  local x, y, w, h = 53, 378, 535, 64
  if e then x, y, w, h = e.x, e.y, e.w, e.h end
  local g = love.graphics
  g.setColor(0.02, 0.05, 0.12, 0.78)
  g.rectangle("fill", x - 10, y - 8, w + 20, h + 16, 10, 10)
  g.setColor(0.45, 0.75, 1, 0.8)
  g.rectangle("line", x - 10, y - 8, w + 20, h + 16, 10, 10)
  g.setColor(1, 1, 1, 1)
  local shown = m.full and #m.text or math.floor(m.t * BA.TYPE_SPEED)
  local lh = ui:lineHeight(1)
  local yy = y + 2
  local used = 0
  for ln in (m.text .. "\n"):gmatch("(.-)\n") do
    local left = shown - used
    if left <= 0 then break end
    ui:text(1, ln, x + 6, yy, { color = WHITE, shadow = SHADOW, max = left })
    used = used + #ln + 1
    yy = yy + lh + 2
  end
end

function BA:commandWindows(W, ui, L)
  local c = self.cmd
  if not c then return end
  local P = require("src.colosseum.field.FieldPdaScreen")
  local function txt(id, fb) return clean(self.d.common[id] or fb) end
  if c.stage == "cmd" then
    local id = BA.WIN.CMD
    W:drawWindow(ui, id, P.windowOpts(W, ui, id, { label = function(el, k)
      local e = el.e
      if e.m and e.m > 0 then
        local grey = (k ~= 1) -- only FIGHT is ported
        return txt(e.m, ""), k == c.sel and GOLD or (grey and GREY or WHITE), 1
      end
      if el.i == BA.CMD_EL.prompt then return nil end
      return nil
    end }))
    local pe = W.doc.elements[BA.CMD_EL.prompt]
    if pe then
      local s = (c.prompt or ""):gsub("\n", " ")
      ui:text(1, s, pe.x, pe.y - 8, { color = WHITE, shadow = SHADOW, scale = 0.9 })
    end
    if c.note then
      ui:text(1, c.note, 40, 296, { color = GOLD, shadow = SHADOW, scale = 0.75 })
    end
  else
    local id = BA.WIN.MOVES
    local names = {}
    for i = 1, 4 do
      local s = c.mon.moves[i]
      names[i] = s and self.ctx.moveName(s.id) or "-"
    end
    local cur = c.mon.moves[c.stage == "target" and c.move or c.sel]
    W:drawWindow(ui, id, P.windowOpts(W, ui, id, { label = function(el, k)
      for i, n in ipairs(BA.MOVE_EL.names) do
        if el.i == n then
          local s = c.mon.moves[i]
          local col = (i == (c.stage == "target" and c.move or c.sel)) and GOLD or ((s and s.pp > 0) and WHITE or GREY)
          return names[i], col, 1
        end
      end
      return nil
    end }))
    if cur then
      local mv = self.d.battle.moves[cur.id]
      local pe, te = W.doc.elements[BA.MOVE_EL.pp], W.doc.elements[BA.MOVE_EL.type]
      if pe then ui:text(1, ("%d/%d"):format(cur.pp, cur.max), pe.x, pe.y - 2, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "center", w = pe.w }) end
      if te and mv then
        local tn = self.d.b18.types and self.d.b18.types[mv.type] and self.d.common[self.d.b18.types[mv.type].name]
        ui:text(1, clean(tn or ""), te.x, te.y + 4, { color = WHITE, shadow = SHADOW, scale = 0.8, align = "center", w = te.w })
      end
    end
    if c.stage == "target" then
      local t = c.foes[c.sel]
      local a = t and self.actors[t]
      if a then
        local px, py = self:project(ui, L, a.x, (a.height or 12) + 4, a.z)
        if px then
          local g = love.graphics
          local bob = math.sin(self.t * 6) * 3
          g.setColor(1, 0.86, 0.35, 1)
          g.polygon("fill", px - 10, py - 18 + bob, px + 10, py - 18 + bob, px, py - 2 + bob)
          g.setColor(1, 1, 1, 1)
          ui:text(1, t.name, px - 60, py - 44 + bob, { color = GOLD, shadow = SHADOW, scale = 0.8, align = "center", w = 120 })
        end
      end
    end
  end
end

function BA:draw(L)
  local t0 = love.timer.getTime()
  self:draw3d(L)
  local W = GameWindows.get(self.f)
  local ui = GameUi.get(self.f)
  if W and ui then
    ui:begin(L)
    self:hpBoxes(W, ui)
    if self.phase == "command" then self:commandWindows(W, ui, L) else self:messageBox(W, ui) end
    if self.phase == "done" or (self.cur and self.cur.t == "finish") then
      love.graphics.setColor(0, 0, 0, 0.5); love.graphics.rectangle("fill", -200, -200, 1040, 880); love.graphics.setColor(1, 1, 1, 1)
    end
    ui:finish()
  end
  self.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

function BA:hudLine()
  local s = self.stats
  local e = self.cur
  return ("battle %d on %s (%s)  turn %d  lines %d  motions %d  3D %.2f ms  pose %.2f ms  ev %s %.1f q%d  %s"):format(self.id,
    tostring(self.stageName), self.phase, s.turns, s.lines, s.motions, s.draw3dMs or 0, s.poseMs or 0,
    e and tostring(e.t) .. (e.motion and ("/" .. e.motion) or "") or "-", e and e.t0 and (self.t - e.t0) or 0, #self.queue, tostring(self.result or ""))
end

function BA:release()
  if self.stage then pcall(self.stage.release, self.stage); self.stage = nil end
  if self.canvas then self.canvas:release(); self.canvas = nil end
end

-- round 19: the HP boxes as the game picks their pieces, PKMN / ITEMS / CALL, EXP, Snag (battle/Battle19)
require("src.colosseum.battle.Battle19").install(BA)
-- round 20: trainer IVs / EVs, Shadow moves, the heart gauge, Hyper Mode, the forget-a-move menu (battle/Battle20)
require("src.colosseum.battle.Battle20").install(BA)
-- round 24: the trainer AI's move action by the disc's points (battle/Battle24AI)
require("src.colosseum.battle.Battle24AI").install(BA)
pcall(function() require("src.colosseum.models.StageAnim").install(BA) end) -- models r4: the stage's moving parts (room loader rule, models/StageAnim)
pcall(function() require("src.battle.BattleStyle2D").install(BA) end) -- battlestyle2: OPTIONS BATTLE UI = a 2D game's battle screen (src/battle/BattleStyle2D)

return BA
