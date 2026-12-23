-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EVOLUTION AND THE FIELD'S FORGET-A-MOVE MENU (round 30).
--
-- FROM CODE (start.dol, USA addresses; the table: Round30Import):
--   * 0x80128A64 (mon, mode, item, out, out2) -> the species it becomes (0 none):
--     nothing for a held item whose hold effect is 0x26; mode 0 = level-up
--     (0x801286C8), 1 = an item (method 7 with that item), 2 = a trade
--     (methods 5 / 6). The five entries of the species row (+0x9C, 6 bytes:
--     method, parameter, target) are tried in order and the LAST that passes
--     is kept. Level-up methods: 1 friendship (+0xB0) >= 220; 2 / 3 (the
--     clock's day / night friendship) never pass on this disc's code; 4 level
--     >= parameter; 8 / 9 / 10 level and Attack > / = / < Defense
--     (0x8011F130 / 0x8011F104); 11 / 12 level and (personality >> 16) % 10
--     < 5 / >= 5; 14 level and a free party slot -> the SECOND output (a
--     new POKeMON, not this one's species); 15 beauty (0x8011ECC0) >= parameter.
--   * AFTER A BATTLE (0x8020B058): when the player won and the battle's
--     kind allows it (flag 0x24 = the kind row's byte +0x08), every party
--     POKeMON that is not a Shadow POKeMON and whose battle copy gained a
--     level in it is checked (mode 0) and evolves through 0x8012805C.
--   * 0x8012805C / 0x80128524: a copy with the new species (0x8011DFF0) and
--     its stats again (0x8012546C); its name becomes the new species' name
--     when it was the old species' name (0x800F9EE4 / 0x8011DEE4); the new
--     species' level-up moves of the current level are learned into free
--     slots (0x80123B5C) and the rest wait for the scene; method 6 drops the
--     held item.
--   * THE SCENE (0x80260910): line 17409 (the name, 0x32), 570 frames of the
--     two models' sequence; from frame 120, once its second sound (0x3D4)
--     plays, B (pad bit 0x200) STOPS it: sound 0x3D4 fades, line 17407, the
--     POKeMON stays. Otherwise the new model, line 17408 (0x32 the old name,
--     0x4E the new species, 0x5D the fanfare 0x3D2); sound 0x3D3 when the
--     first cry ends, 0x3D4 30 frames after 0x3D3 ends.
--   * The waiting moves (0x80260EBC -> 0x802600E4 each): 16963 + YES / NO;
--     YES: a move to forget (or cancel) -> 16968 + 16957; NO / cancel: 16962
--     + YES / NO: YES -> 16961, NO -> 16963 again.
-- RECONSTRUCTED: the scene's look (the field dims, the two models of the
-- port's summary picture alternate in white, faster toward the end - the
-- game's own scene models and animation table at 0x8027A488 are not
-- drawn); "gained a level in it" = the member's level after the battle is
-- above its level before (the game reads its battle copy's field 0xD0);
-- cries are not played (the species row's +0x0E cry id is imported); the
-- move picker is a plain list in the field's font (window 0x8001E074 not
-- read); a Shedinja (method 14's second output) is counted, not made.

local M = {}
M.DATA = "data/generated/colosseum_round30.lua"
M.EVERSTONE = 0x26
M.FRIEND = 220
M.FRAMES, M.CANCEL_FROM, M.GAP = 570, 120, 30
M.SND_A, M.SND_B, M.SND_FANFARE = 0x3D3, 0x3D4, 0x3D2
M.MSG = { EVOLVING = 17409, STOPPED = 17407, DONE = 17408,
  WANTS = 16963, STOP_TRY = 16962, NOT_LEARN = 16961, FORGOT = 16968, LEARNED = 16957 }
M.CODE = { NAME = 0x32, NEW = 0x4E, MOVE = 0x39, SOUND = 0x5D }
M.stats = { checked = 0, found = 0, evolved = 0, stopped = 0, learned = 0, forgot = 0, notLearned = 0,
  shedinja = 0, scenes = 0 }

-- ---- the rule (headless) -----------------------------------------------------------------
-- m: { level, friendship, stats = {hp, atk, def, ...}, pid, beauty, shadow }
-- evo: the species' entries { { m, p, t }, ... }; holdEffect: the held item's effect (0 none)
-- returns target (0 none), the method entry, and the method-14 second target
function M.levelTarget(m, evo, holdEffect, partyCount)
  if not m or (holdEffect or 0) == M.EVERSTONE then return 0 end
  local target, entry, second = 0, nil, 0
  local lv = m.level or 1
  local atk = m.stats and m.stats[2] or 0
  local def = m.stats and m.stats[3] or 0
  local pidHi = math.floor((m.pid or 0) / 65536) % 65536
  for _, e in ipairs(evo or {}) do
    local mt, p = e.m, e.p or 0
    local ok = false
    if mt == 1 then ok = (m.friendship or 0) >= M.FRIEND
    elseif mt == 4 then ok = lv >= p
    elseif mt == 8 then ok = lv >= p and atk > def
    elseif mt == 9 then ok = lv >= p and atk == def
    elseif mt == 10 then ok = lv >= p and atk < def
    elseif mt == 11 then ok = lv >= p and pidHi % 10 < 5
    elseif mt == 12 then ok = lv >= p and pidHi % 10 >= 5
    elseif mt == 14 then if lv >= p and (partyCount or 6) < 6 then second = e.t end
    elseif mt == 15 then ok = (m.beauty or 0) >= p end
    if ok then target, entry = e.t, e end
  end
  return target, entry, second
end

-- after a battle: the members to check (pure). before = levels by slot at the start
function M.candidates(party, before, kindAllows)
  local out = {}
  if not kindAllows then return out end
  for i = 1, math.min(6, #(party or {})) do
    local m = party[i]
    if m and (m.shadow or 0) == 0 and before and before[i] and (m.level or 0) > before[i] then out[#out + 1] = i end
  end
  return out
end

-- the scene's sound / cancel timeline (pure): state at frame n given when the first cry
-- ended (cryEnd) and when 0x3D3 ended (aEnd); returns stage 0 / 1 / 2 and whether B stops it
function M.timeline(frame, aStart, bStart)
  local stage = 0
  if aStart and frame >= aStart then stage = 1 end
  if bStart and frame >= bStart then stage = 2 end
  return stage, frame >= M.CANCEL_FROM and stage >= 2
end

-- ---- data ------------------------------------------------------------------------------
local docCache = setmetatable({}, { __mode = "k" })
function M.doc(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = docCache[cache]
  if d == nil then
    local ok, v = pcall(function() return cache:loadLua(M.DATA) end)
    d = ok and type(v) == "table" and v or false
    docCache[cache] = d
  end
  return d or nil
end

local function battleData(f)
  local ok, d = pcall(function() return require("src.colosseum.battle.BattleApp").data(f) end)
  return ok and d or nil
end

local function clean(s) return (tostring(s or ""):gsub("[%z\1-\31]", "")) end

function M.speciesName(f, sp)
  local d = battleData(f)
  local row = d and d.party and d.party.species and d.party.species[sp]
  return row and d.common and clean(d.common[row.n]) or ("#" .. tostring(sp))
end

function M.moveName(f, id)
  local d = battleData(f)
  local ok, n = pcall(function() return require("src.colosseum.battle.BattleText").moveName(d and d.battle and d.battle.moves, d and d.common, id) end)
  return ok and n or tostring(id)
end

local function kindAllows(f, battleId)
  local d = M.doc(f)
  if not (d and d.kindEvo) then return false end
  local ok, b25 = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Box25Import").PATH)
  local kind = ok and type(b25) == "table" and b25.battleKind and b25.battleKind[battleId]
  if kind == nil then return false end
  return (d.kindEvo[kind] or 0) ~= 0
end

-- the evolution itself (0x8012805C's copy): species, name, stats, the moves it learns now;
-- returns the moves still waiting (no free slot)
function M.apply(f, m, target)
  local oldName = M.speciesName(f, m.species)
  m.species = target
  m.faceImg, m._shiny1Face = nil, nil -- items: the party / bag face picture cached on the member is the old species'
  if m.name == nil or m.name == oldName then m.name = M.speciesName(f, target) end
  local d = battleData(f)
  local prow = d and d.party and d.party.species and d.party.species[target]
  if prow and prow.b then
    local nat = m.nature
    if nat == 255 then nat = nil end
    local ok, st = pcall(require("src.colosseum.battle.Battle20").statsFor, prow.b, m.level, nat, m.ivs, m.evs)
    if ok and st then
      local grow = st.hp - (m.max or st.hp)
      m.max = st.hp
      if (m.hp or 0) > 0 then m.hp = math.max(1, math.min(m.max, (m.hp or 0) + grow)) end
      if m.stats then m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe } end
    end
  end
  local waiting = {}
  local ok19, d19 = pcall(function() return require("src.colosseum.battle.Battle19").data(f) end)
  local moves = (ok19 and d19) and require("src.colosseum.Battle19Import").movesAt(d19, target, m.level) or {}
  m.moves = m.moves or {}
  for _, mv in ipairs(moves) do
    local have = false
    for _, x in ipairs(m.moves) do if x == mv then have = true end end
    if not have then
      if #m.moves < 4 then m.moves[#m.moves + 1] = mv; if m.pp then m.pp[#m.moves] = nil end; M.stats.learned = M.stats.learned + 1
      else waiting[#waiting + 1] = mv end
    end
  end
  return waiting
end

-- ---- the scene (field overlay) ---------------------------------------------------------
local Scene = {}
Scene.__index = Scene

function M.newScene(f, m, target, onDone)
  local s = setmetatable({ f = f, m = m, target = target, onDone = onDone, frame = 0, phase = "intro",
    oldName = m.name or M.speciesName(f, m.species), newSpecies = M.speciesName(f, target),
    holdOld = { f = f }, holdNew = { f = f } }, Scene)
  return s
end

local function audio(fn, ...) local A = require("src.colosseum.ColosseumAudio"); local ok = pcall(A[fn], ...); return ok end

function Scene:say(id, codes, nextFn)
  local ev = self.f.events
  ev.msgCodes = codes
  if not ev:openText(id, nil, nextFn) then nextFn() end
end

function Scene:start()
  M.stats.scenes = M.stats.scenes + 1
  self:say(M.MSG.EVOLVING, { [M.CODE.NAME] = self.oldName }, function() self.phase = "run"; self.frame = 0 end)
end

function Scene:update(dt)
  if self.phase ~= "run" then return end
  local steps = math.max(1, math.floor(dt * 60 + 0.5))
  for _ = 1, steps do
    self.frame = self.frame + 1
    -- 0x3D3 after the (unplayed) cry: at once here; 0x3D4 30 frames after 0x3D3 ends (its length ~ 1 s)
    if not self.aAt then self.aAt = self.frame; audio("play", M.SND_A) end
    if self.aAt and not self.bAt and self.frame >= self.aAt + 60 + M.GAP then self.bAt = self.frame; audio("play", M.SND_B) end
    if self.frame >= M.FRAMES then self:finish(false); return end
  end
end

function Scene:cancelable()
  local _, can = M.timeline(self.frame, self.aAt, self.bAt)
  return self.phase == "run" and can
end

function Scene:keypressed(key)
  if (key == "escape" or key == "backspace" or key == "x") and self:cancelable() then self:finish(true); return true end
  return true
end

function Scene:finish(stopped)
  self.phase = "end"
  audio("stop", M.SND_B)
  if stopped then
    M.stats.stopped = M.stats.stopped + 1
    self:say(M.MSG.STOPPED, { [M.CODE.NAME] = self.oldName }, function() self:close() end)
    return
  end
  self.evolved = true
  M.stats.evolved = M.stats.evolved + 1
  local oldName = self.oldName
  local waiting = M.apply(self.f, self.m, self.target)
  audio("play", M.SND_FANFARE)
  self:say(M.MSG.DONE, { [M.CODE.NAME] = oldName, [M.CODE.NEW] = self.newSpecies }, function()
    M.forgetChain(self.f, self.m, waiting, function() self:close() end)
  end)
end

function Scene:close()
  self.phase = "done"
  if self.onDone then self.onDone(self.evolved) end
end

-- the two models: old until the end, white pulses (faster as it runs), the new one after
function Scene:draw3d(L)
  local g = love.graphics
  g.setColor(0.02, 0.03, 0.08, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  local S17 = require("src.colosseum.field.FieldSummary17")
  local showNew = self.evolved
  local white = 0
  if self.phase == "run" then
    local t = self.frame / M.FRAMES
    local rate = 0.5 + 6 * t * t
    local w = 0.5 + 0.5 * math.sin(self.frame / 60 * rate * 2 * math.pi)
    white = math.min(1, t * 1.6) * w
    if t > 0.45 and w > 0.8 then showNew = true end
  end
  local m = showNew and { species = self.target, pid = self.m.pid } or self.m
  local hold = showNew and self.holdNew or self.holdOld
  local ok, st = pcall(S17.view, hold, m)
  if not (ok and st and st.model and st.cam) then return end
  local size = math.floor(math.min(L.view.w, L.view.h) * 0.7)
  local w, h = size, math.floor(size * S17.RT_H / S17.RT_W)
  local okr, cv = pcall(S17.render, st, w, h)
  if not okr or not cv then return end
  local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + (L.view.h - h) / 2 - L.view.h * 0.08
  g.setColor(1, 1, 1, 1)
  g.draw(cv, x, y)
  if white > 0 then
    g.setBlendMode("add")
    g.setColor(white, white, white, 1)
    g.draw(cv, x, y)
    g.draw(cv, x, y)
    g.setBlendMode("alpha")
  end
  pcall(function() require("src.colosseum.field.Wzx32").evoDraw(self, L, st, x, y, w, h) end) -- round 32: the .wzx effects
  g.setColor(1, 1, 1, 1)
end

-- ---- the forget-a-move menu (0x802600E4) ------------------------------------------------
-- waiting moves one after another, then done()
function M.forgetChain(f, m, list, done)
  local k = 0
  local function nextMove()
    k = k + 1
    local mv = list and list[k]
    if not mv then done(); return end
    M.forget(f, m, mv, nextMove)
  end
  nextMove()
end

function M.forget(f, m, move, done)
  local ev = f.events
  local name = m.name or "?"
  local mvName = M.moveName(f, move)
  local function say(id, codes, cb) ev.msgCodes = codes; if not ev:openText(id, nil, cb) then cb() end end
  local ask
  local function giveUp()
    say(M.MSG.STOP_TRY, { [M.CODE.NAME] = name, [M.CODE.MOVE] = mvName }, function()
      ev:openChoice(function(pick)
        if pick == 0 then
          M.stats.notLearned = M.stats.notLearned + 1
          say(M.MSG.NOT_LEARN, { [M.CODE.NAME] = name, [M.CODE.MOVE] = mvName }, done)
        else ask() end
      end)
    end)
  end
  ask = function()
    say(M.MSG.WANTS, { [M.CODE.NAME] = name, [M.CODE.MOVE] = mvName }, function()
      ev:openChoice(function(pick)
        if pick ~= 0 then giveUp(); return end
        M.pickMove(f, m, move, function(slot)
          if not slot then giveUp(); return end
          local old = m.moves[slot]
          m.moves[slot] = move
          if m.pp then m.pp[slot] = nil end
          M.stats.forgot = M.stats.forgot + 1
          say(M.MSG.FORGOT, { [M.CODE.NAME] = name, [M.CODE.MOVE] = M.moveName(f, old) }, function()
            say(M.MSG.LEARNED, { [M.CODE.NAME] = name, [M.CODE.MOVE] = mvName }, done)
          end)
        end)
      end)
    end)
  end
  ask()
end

-- the move picker: the four moves + the new one (cancel = B or the new one)
function M.pickMove(f, m, move, cb)
  f.evo30Pick = { m = m, move = move, sel = 1, cb = cb }
end

function M.pickKey(f, key)
  local p = f.evo30Pick
  if not p then return false end
  if p.xd35 then return require("src.xd.Xd35Learn").pickKey(f, key) end -- xd35: XD's picker
  local n = #(p.m.moves or {}) + 1
  if key == "up" or key == "w" then p.sel = (p.sel - 2) % n + 1
  elseif key == "down" or key == "s" then p.sel = p.sel % n + 1
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    f.evo30Pick = nil
    p.cb(p.sel < n and p.sel or nil)
  elseif key == "escape" or key == "backspace" or key == "x" then
    f.evo30Pick = nil
    p.cb(nil)
  end
  return true
end

function M.drawPick(f, L)
  local p = f.evo30Pick
  if not p then return end
  if p.xd35 then pcall(require("src.xd.Xd35Learn").drawPick, f, L); return end -- xd35: XD's picker
  local g = love.graphics
  local fn = f:font(16 * L.u)
  g.setFont(fn)
  local rows = {}
  for _, mv in ipairs(p.m.moves or {}) do rows[#rows + 1] = M.moveName(f, mv) end
  rows[#rows + 1] = M.moveName(f, p.move)
  local lh = fn:getHeight() + 6 * L.u
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, fn:getWidth(r)) end
  w = w + 48 * L.u
  local h = #rows * lh + 16 * L.u
  local x, y = L.view.x + L.view.w - w - 24 * L.u, L.view.y + L.view.h * 0.12
  g.setColor(0.05, 0.2, 0.25, 0.94)
  g.rectangle("fill", x, y, w, h, 6, 6)
  g.setColor(0.8, 0.85, 0.9, 1)
  g.rectangle("line", x, y, w, h, 6, 6)
  for i, r in ipairs(rows) do
    local ry = y + 8 * L.u + (i - 1) * lh
    if i == #rows then g.setColor(1, 0.9, 0.4, 1) else g.setColor(1, 1, 1, 1) end
    g.print((i == p.sel and "> " or "  ") .. r, x + 12 * L.u, ry)
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- the field hooks ---------------------------------------------------------------------
function M.hookField(f)
  if f._evo30 then return end
  f._evo30 = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local function orig(name) return f[name] or F[name] end
  local up, d3, kp, gp = orig("update"), orig("draw3d"), orig("keypressed"), orig("gamepadpressed")
  f._evo30d3 = d3 -- xd35: the field's own 3D pass, for XD's fade to black before its scene (Xd30Evo.pre)
  f.update = function(self, dt, ...)
    local s = self.evo30
    if s and not self.battle then
      dt = math.min(dt or 0, 1 / 20)
      local ev = self.events
      if ev and ev.box then pcall(ev.updateBox, ev, dt) end
      pcall(s.update, s, dt)
      pcall(require("src.colosseum.ColosseumAudio").update)
      return
    end
    return up(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    local s = self.evo30
    if s and not self.battle then pcall(s.draw3d, s, L); M.drawPick(self, L); return end
    return d3(self, L, ...)
  end
  f.keypressed = function(self, key, ...)
    local s = self.evo30
    if s and not self.battle then
      if self.evo30Pick then return M.pickKey(self, key) end
      local ev = self.events
      if ev and (ev.box or ev.choiceBox) and not (ev.box and ev.box.hold34 and not ev.choiceBox) then return ev:keypressed(key) end -- xd34: XD's held line 50201 (Xd30Evo.holdLine) lets the keys reach the scene (B stops it)
      return s:keypressed(key)
    end
    return kp(self, key, ...)
  end
  f.gamepadpressed = function(self, j, b, ...)
    local s = self.evo30
    if s and not self.battle then
      local map = { a = "return", b = "escape", dpup = "up", dpdown = "down" }
      return self:keypressed(map[b] or b)
    end
    if gp then return gp(self, j, b, ...) end
  end
end

-- run the evolutions of the slots in order, then done()
function M.runQueue(f, party, slots, done)
  local k = 0
  local function nextOne()
    k = k + 1
    local i = slots[k]
    if not i then f.evo30 = nil; done(); return end
    local m = party[i]
    local d = M.doc(f)
    local hold = 0
    pcall(function() hold = require("src.colosseum.field.Items26").holdEffect(f.cache, m.item or 0) end)
    local n = 0
    for _ in ipairs(party) do n = n + 1 end
    M.stats.checked = M.stats.checked + 1
    local target, _, second = M.levelTarget(m, d and d.evo and d.evo[m.species], hold, n)
    if second and second > 0 then M.stats.shedinja = M.stats.shedinja + 1 end
    if not target or target == 0 then nextOne(); return end
    M.stats.found = M.stats.found + 1
    M.hookField(f)
    local s = M.newScene(f, m, target, function() nextOne() end)
    f.evo30 = s
    s:start()
  end
  nextOne()
end

-- FieldBattle18.start wrapped: levels at the start; a won battle's onDone waits for the evolutions
function M.install(scripts)
  local B = require("src.colosseum.field.FieldBattle18")
  if B._evo30 then return end
  B._evo30 = true
  local start = B.start
  B.start = function(sc, vm, th, id, kind)
    local party = sc.shop and sc.shop.st and sc.shop.st.party or {}
    local before = {}
    for i, m in ipairs(party) do before[i] = m.level end
    local r = start(sc, vm, th, id, kind)
    local f = sc.f
    local b = f and f.battle
    if b and b.opts and not b.opts._evo30 then
      b.opts._evo30 = true
      local onDone = b.opts.onDone
      b.opts.onDone = function(result, battle)
        local slots = result == "won" and M.candidates(party, before, kindAllows(f, id)) or {}
        if #slots == 0 or M.DISABLE then return onDone(result, battle) end
        f.battle = nil
        local ok = pcall(M.runQueue, f, party, slots, function()
          if sc.shop and sc.shop.save then pcall(sc.shop.save, sc.shop) end
          onDone(result, battle)
        end)
        if not ok then f.evo30 = nil; onDone(result, battle) end
      end
    end
    return r
  end
end

return M
