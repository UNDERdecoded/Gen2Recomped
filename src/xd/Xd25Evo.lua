-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 25 (XD-STORY): EVOLUTION AFTER A BATTLE (installed by Xd24Story; data: Xd24StoryImport, cache 26). No game data here.
-- The port never evolved an XD member (Colosseum's field/Evo30 hooks Colosseum's battle start only). FROM CODE (start.dol USA):
--   * AFTER A BATTLE (0x80208DAC): the player won (0x801F2434 == 1), the battle KIND lets members evolve (0x801F7374 ->
--     the kind row's +0x08, 0x801EF904) and the player's side is the player's own (0x801F9C1C); then each of the six party
--     slots that holds a POKeMON (0x80140CD0), is NOT a Shadow POKeMON (0x8013EFEC), whose battle copy gained a level in it
--     (0x80148E6C) is checked in mode 0 (0x8014A978: nothing for a held item with hold effect 0x26) and evolves
--     (0x80149CF0 -> the scene 0x80235EA0).
--   * THE RULE (0x8014A554): the species row's five entries (+0xA6, 6 bytes: method, -, u16 parameter, u16 target), the
--     LAST that passes is kept: 1 friendship >= 220; 2 / 3 friendship and a clock half that never answers (0x8014A380
--     returns 2: they never pass); 4 level >= p; 8 / 9 / 10 level >= p and Attack > / = / < Defense; 11 / 12 level >= p
--     and (personality % 10) < 5 / >= 5; 14 level >= p and a free slot -> a SECOND new POKeMON (counted, not made); 15
--     beauty >= p; 16 friendship >= 220 and the bag holds key item p (EEVEE: the SUN / MOON SHARD -> ESPEON / UMBREON).
--     Method 7 (an item: stones) is the bag's item use (mode 1), not a level-up.
--   * THE SCENE (0x80235B4C, Colosseum's 0x80260910 with XD's ids): message 50201 (0x32 the name), 570 frames, sounds
--     0x3D0 / 0x3D1 (30 frames after 0x3D0 ends); from frame 120 once 0x3D1 plays, B stops it (0x3D1 fades, 50203);
--     else 50202 (0x32 the old name, 0x4E the new species, 0x5D the fanfare 0x3CF). The new species' level-up moves of the
--     current level are learned (free slots at once; else 0x80235628: 50026 + YES / NO, 50029 / 50030, 50027, 50028).
-- RECONSTRUCTED: "gained a level in it" = the member's level after the battle is above its level before; the scene's
-- look is field/Evo30's (the two summary models, white pulses); the battle kind gate needs cache 26 (older caches: no
-- evolution, as before); the member's friendship / beauty are the record's when it has them (0 else).

local M = { ON = true }
M.EVERSTONE = 0x26
M.FRIEND = 220
M.MSG = { EVOLVING = 50201, STOPPED = 50203, DONE = 50202, WANTS = 50026, STOP_TRY = 50027, NOT_LEARN = 50028, FORGOT = 50029, LEARNED = 50030 }
M.SND = { A = 0x3D0, B = 0x3D1, FANFARE = 0x3CF }
M.stats = { checked = 0, found = 0, evolved = 0, stopped = 0, learned = 0, second = 0, runs = 0 }

-- (pure) the target of a level-up check (0 none), the entry, the method-14 second target
-- m: { level, friendship, stats = { hp, atk, def, ... }, pid, beauty }; has(item) -> bag holds item
function M.levelTarget(m, evo, holdEffect, partyCount, has)
  if not m or (holdEffect or 0) == M.EVERSTONE then return 0 end
  local target, entry, second = 0, nil, 0
  local lv = m.level or 1
  local atk = m.stats and m.stats[2] or 0
  local def = m.stats and m.stats[3] or 0
  local fr = m.friendship or 0
  for _, e in ipairs(evo or {}) do
    local mt, p = e.m, e.p or 0
    local ok = false
    if mt == 1 then ok = fr >= M.FRIEND
    elseif mt == 4 then ok = lv >= p
    elseif mt == 8 then ok = lv >= p and atk > def
    elseif mt == 9 then ok = lv >= p and atk == def
    elseif mt == 10 then ok = lv >= p and atk < def
    elseif mt == 11 then ok = lv >= p and (m.pid or 0) % 10 < 5
    elseif mt == 12 then ok = lv >= p and (m.pid or 0) % 10 >= 5
    elseif mt == 14 then if lv >= p and (partyCount or 6) < 6 then second = e.t end
    elseif mt == 15 then ok = (m.beauty or 0) >= p
    elseif mt == 16 then ok = fr >= M.FRIEND and has ~= nil and has(p) == true end
    if ok then target, entry = e.t, e end
  end
  return target, entry, second
end

-- (pure) the slots to check after a battle: won, the kind allows, not Shadow, levelled up
function M.candidates(party, before, allowed)
  local out = {}
  if not allowed then return out end
  for i = 1, math.min(6, #(party or {})) do
    local m = party[i]
    local shadow = m and m.shadow and not m.purified
    if m and m.species and not shadow and before and before[i] and (m.level or 0) > before[i] then out[#out + 1] = i end
  end
  return out
end

-- (pure) the new species' level-up moves at a level: { move } (learnset rows { level, move })
function M.movesAt(learn, level)
  local out = {}
  for _, r in ipairs(learn or {}) do if r[1] == level then out[#out + 1] = r[2] end end
  return out
end

local function doc(f) return require("src.xd.Xd24Story").doc(f) end
local function clean(s) return (tostring(s or ""):gsub("[%z\1-\31]", "")) end

function M.speciesName(f, sp)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  local row = ok and d and d.xd and d.xd.species and d.xd.species[sp]
  return row and d.common and clean(d.common[row.n]) or ("#" .. tostring(sp))
end

-- the evolution itself: species, name, stats, the moves it learns now; returns the moves still waiting
function M.apply(f, m, target)
  local oldName = M.speciesName(f, m.species)
  m.species = target
  m.faceImg = nil
  if m.name == nil or m.name == oldName then m.name = M.speciesName(f, target) end
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local row = okD and d and d.xd and d.xd.species and d.xd.species[target]
  if row and row.b then
    local ok, st = pcall(require("src.colosseum.battle.Battle20").statsFor, row.b, m.level or 5, m.nature, m.ivs, m.evs)
    if ok and st then
      local grow = st.hp - (m.max or st.hp)
      m.max = st.hp
      if (m.hp or 0) > 0 then m.hp = math.max(1, math.min(m.max, (m.hp or 0) + grow)) end
      if m.stats then m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe } end
    end
  end
  local waiting = {}
  local okL, r10 = pcall(f.cache.loadLua, f.cache, require("src.xd.Xd10Import").PATH)
  local learn = okL and type(r10) == "table" and r10.learn and r10.learn[target]
  m.moves = m.moves or {}
  for _, mv in ipairs(M.movesAt(learn, m.level)) do
    local have = false
    for _, x in ipairs(m.moves) do if x == mv then have = true end end
    if not have then
      if #m.moves < 4 then m.moves[#m.moves + 1] = mv; if m.pp then m.pp[#m.moves] = nil end; M.stats.learned = M.stats.learned + 1
      else waiting[#waiting + 1] = mv end
    end
  end
  return waiting
end

-- the scene: field/Evo30's scene object with XD's lines, sounds, models and rule
local function withXd(fn)
  local E = require("src.colosseum.field.Evo30")
  local msg, a, b, fan = E.MSG, E.SND_A, E.SND_B, E.SND_FANFARE
  E.MSG, E.SND_A, E.SND_B, E.SND_FANFARE = M.MSG, M.SND.A, M.SND.B, M.SND.FANFARE
  local ok, r = pcall(fn, E)
  E.MSG, E.SND_A, E.SND_B, E.SND_FANFARE = msg, a, b, fan
  if not ok then error(r, 0) end
  return r
end

function M.newScene(f, m, target, onDone)
  local E = require("src.colosseum.field.Evo30")
  local s = E.newScene(f, m, target, onDone)
  s.oldName = m.name or M.speciesName(f, m.species)
  s.newSpecies = M.speciesName(f, target)
  -- the scene's methods with XD's constants in place for their calls
  local mt = getmetatable(s).__index
  for _, k in ipairs({ "start", "update", "keypressed", "close" }) do
    s[k] = function(self, ...) local a = { ... }; return withXd(function() return mt[k](self, unpack(a)) end) end
  end
  s.finish = function(self, stopped)
    withXd(function(E2)
      self.phase = "end"
      pcall(require("src.colosseum.ColosseumAudio").stop, M.SND.B)
      if stopped then
        M.stats.stopped = M.stats.stopped + 1
        self:say(M.MSG.STOPPED, { [E2.CODE.NAME] = self.oldName }, function() self:close() end)
        return
      end
      self.evolved = true
      M.stats.evolved = M.stats.evolved + 1
      local oldName = self.oldName
      local waiting = M.apply(self.f, self.m, self.target)
      pcall(require("src.colosseum.ColosseumAudio").play, M.SND.FANFARE)
      self:say(M.MSG.DONE, { [E2.CODE.NAME] = oldName, [E2.CODE.NEW] = self.newSpecies }, function()
        require("src.xd.Xd35Learn").chain(self.f, self.m, waiting, function() self:close() end) -- xd35: XD's own chain (its ids / move names / YES / NO; Evo30.forgetChain fell back on Colosseum's ids after the first line: the story-900 hang, "move 173")
      end)
    end)
  end
  s.draw3d = function(self, L)
    if self.f and self.f.learn38 then local ok38, d38 = pcall(require("src.xd.Xd38Summary").drawLearnBack, self.f, L); if ok38 and d38 then return end end -- xd38m: the move-learn lines over the party screen (Dolphin l1 .. l3)
    local g = love.graphics
    local showNew, white = self.evolved, 0
    if self.phase == "run" then
      local t = self.frame / 570
      local w = 0.5 + 0.5 * math.sin(self.frame / 60 * (0.5 + 6 * t * t) * 2 * math.pi)
      white = math.min(1, t * 1.6) * w
      if t > 0.45 and w > 0.8 then showNew = true end
    end
    local mm = showNew and { species = self.target, pid = self.m.pid } or self.m
    local hold = showNew and self.holdNew or self.holdOld
    do local ok30, d30 = pcall(require("src.xd.Xd30Evo").draw, self, L, mm, hold, white); if ok30 and d30 then return end end -- xd20 (r30 menus): XD's own stage (menu floor 0x386 = evolution.fsys's scene DAT) with the member in it (Xd30Evo); below = round 25's look (the fallback)
    g.setColor(0.02, 0.03, 0.08, 1)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    local size = math.floor(math.min(L.view.w, L.view.h) * 0.7)
    local x, y = L.view.x + (L.view.w - size) / 2, L.view.y + (L.view.h - size) / 2 - L.view.h * 0.08
    pcall(require("src.xd.Xd11Summary").drawModel, hold, mm, x, y, size, size)
    if white > 0 then
      g.setBlendMode("add"); g.setColor(white, white, white, 0.6)
      g.rectangle("fill", x + size * 0.2, y + size * 0.15, size * 0.6, size * 0.7, size * 0.2, size * 0.2)
      g.setBlendMode("alpha")
    end
    g.setColor(1, 1, 1, 1)
  end
  return s
end

-- xdpost7: THE KNOCKOUT STALL. FieldEvents' room fade (ev.phase "out" / "in", moved by the field update's updateFade) makes
-- pressA do nothing; Evo30.hookField's update skips the field update while the scene runs, so a fade still pending when the
-- won battle ends (the knockout reception's link into the colosseum: its fade was open under the battle) stayed pending and
-- the scene's 50202 line could never be closed (kit runs p4d / p6b / p7a: the scene at its last line for 15+ minutes, the
-- next knockout battle never started). The pending fade is held while the evolutions run and handed back after them (the
-- game's own order: the evolution check runs at the battle's end, 0x80208DAC, before the field moves on). XD25PHASE=0: off.
M.HOLD_PHASE = os.getenv("XD25PHASE") ~= "0"
function M.holdPhase(f)
  local ev = f and f.events
  local sc = f and f.scripts
  -- xdpost7: the script's screen fade (FieldCutscene fadeA, drawn over the 3D pass by Field:draw) is the game's one global
  -- fade, which the evolution module drives itself (Xd30Evo's fades 0x801A7854 / 0x801A7AA4): the knockout reception had
  -- faded to black before battle 1, so the whole scene (stage, POKeMON, rays) was drawn under black - only the lines showed
  local cut = sc and sc.cut
  local cutA = cut and (cut.fadeA or 0) > 0
  if not (M.HOLD_PHASE and ev and (ev.phase or cutA)) or f._xd25phase then return nil end
  f._xd25phase = { phase = ev.phase, fade = ev.fade }
  if ev.phase then ev.phase, ev.fade = nil, 0 end
  if cutA then f._xd25phase.cut, f._xd25phase.cutA = cut, cut.fadeA; cut.fadeA = 0 end
  M.stats.held = (M.stats.held or 0) + 1
  if sc and sc.log then pcall(sc.log, sc, ("xd25 evolution: the pending room fade (%s) / screen fade (%s) held until the evolutions end"):format(tostring(f._xd25phase.phase), tostring(f._xd25phase.cutA))) end
  return f._xd25phase
end
function M.restorePhase(f)
  local h = f and f._xd25phase
  if not h then return end
  f._xd25phase = nil
  if h.cut and (h.cut.fadeA or 0) == 0 then h.cut.fadeA = h.cutA end -- xdpost7: the script's fade back (black after the scene's own close fade to black, as in the game)
  local ev = f.events
  if h.phase and ev and ev.phase == nil then ev.phase, ev.fade = h.phase, h.fade end
end

-- run the evolutions of the slots in order, then done()
function M.runQueue(f, party, slots, bag, done)
  local E = require("src.colosseum.field.Evo30")
  local d = doc(f)
  local k = 0
  local function has(item) return bag ~= nil and (bag[item] or 0) > 0 end
  local function nextOne()
    k = k + 1
    local i = slots[k]
    if not i then f.evo30 = nil; M.restorePhase(f); done(); return end -- xdpost7: the held fade back
    local m = party[i]
    local hold = 0
    pcall(function() hold = require("src.colosseum.field.Items26").holdEffect(f.cache, m.item or 0) end)
    M.stats.checked = M.stats.checked + 1
    local target, _, second = M.levelTarget(m, d and d.evo and d.evo[m.species], hold, #party, has)
    if second and second > 0 then M.stats.second = M.stats.second + 1 end
    if not target or target == 0 then nextOne(); return end
    M.stats.found = M.stats.found + 1
    local sc = f.scripts
    if sc and sc.log then pcall(sc.log, sc, ("xd25 evolution: %s -> %s"):format(tostring(m.name), M.speciesName(f, target))) end
    M.holdPhase(f) -- xdpost7: a pending room fade would block the scene's lines (see M.HOLD_PHASE)
    E.hookField(f)
    local s = M.newScene(f, m, target, function() nextOne() end)
    f.evo30 = s
    s:start()
  end
  nextOne()
end

-- ---- after a purification (round 26) -----------------------------------------------------------
-- The evolution check 0x8014A978 (mode 0) has callers in the purification modules (0x800A54AC / 0x800A5994, the
-- Purify Chamber's, and 0x8015F438): a purified POKeMON whose released EXP raised its level is checked as after a
-- battle. RECONSTRUCTED: when (the port runs it once the field is free again: no battle, no screen over it).
M.pending = {}
-- the level is compared when the check runs: the stored EXP is released by Xd21Story's wrapper of the same call
function M.queuePurified(m, levelBefore)
  if m then M.pending[#M.pending + 1] = { m = m, lv = levelBefore or m.level or 0 }; M.stats.queued = (M.stats.queued or 0) + 1 end
end
function M.tick(s)
  local f = s and s.f
  if #M.pending == 0 or not f or f.battle or f.evo30 or (f.bag and f.bag.ui) or s.chamber20 then return end
  if s.cut and s.cut.locked then return end
  local list = M.pending
  M.pending = {}
  -- the purified member's own moves (its Story deck row's: the Shadow moves go), as Xd22Story's load-time repair does:
  -- the purification wrapper's restore needs battle data a run may not have loaded yet (r26: seen in play)
  pcall(function() local d = require("src.xd.XdBattle").data(f); require("src.xd.Xd22Story").repair(s.state, d and d.xd and d.xd.decks) end)
  local party, slots = s.state and s.state.party or {}, {}
  for _, q in ipairs(list) do if (q.m.level or 0) > q.lv then for i, pm in ipairs(party) do if pm == q.m then slots[#slots + 1] = i end end end end
  if #slots == 0 then return end
  local bag = s.shop and s.shop.st and s.shop.st.bag or (s.state and s.state.bag)
  pcall(M.runQueue, f, party, slots, bag, function() if s.state then s.state.dirty = true end end)
end

-- XdBattle.start wrapped: levels at the start; a won battle's end waits for the evolutions
function M.install(XS)
  if XS and not XS._xd25evo then
    XS._xd25evo = true
    local X8 = require("src.xd.Xd8Field")
    local oP = X8.purify
    X8.purify = function(mem, st)
      local lv = mem and mem.level
      local ok = oP(mem, st)
      if ok then pcall(M.queuePurified, mem, lv) end
      return ok
    end
    local oStep = XS.step
    XS.step = function(s, ...)
      local r = oStep(s, ...)
      pcall(M.tick, s)
      return r
    end
  end
  local XB = require("src.xd.XdBattle")
  if XB._xd25evo then return end
  XB._xd25evo = true
  local oStart = XB.start
  XB.start = function(scripts, id, done)
    local st = scripts and scripts.state
    local party = st and st.party or {}
    local before = {}
    for i, m in ipairs(party) do before[i] = m.level end
    local wrapped = function(result)
      local f = scripts.f
      local d = M.ON and doc(f)
      local okD, bd = pcall(XB.data, f)
      local row = okD and bd and bd.xd and bd.xd.battles and bd.xd.battles[id]
      local kind = row and d and d.kinds and d.kinds[row.kind]
      local allowed = result == XB.WON and kind ~= nil and kind.evo == true and row.kind ~= XB.SIM_KIND
      local slots = allowed and M.candidates(party, before, true) or {}
      if #slots == 0 then return done(result) end
      M.stats.runs = M.stats.runs + 1
      local bag = scripts.shop and scripts.shop.st and scripts.shop.st.bag or (st and st.bag)
      local ok = pcall(M.runQueue, f, party, slots, bag, function()
        if st then st.dirty = true end
        done(result)
      end)
      if not ok then f.evo30 = nil; M.restorePhase(f); done(result) end -- xdpost7: restorePhase
    end
    return oStart(scripts, id, wrapped)
  end
end

return M
