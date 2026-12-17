-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE RELIC STONE: NATIVES 242 / 194 AND THE PURIFICATION (round 29).
--
-- FROM CODE (start.dol, USA addresses):
--   * NATIVE 242 (0x801CAF0C, no arguments): the number of party slots (six,
--     save area 3) whose POKeMON exists (0x80123FBC), is a Shadow POKeMON
--     (0x8011ED68: +0xD8 non-zero and +0xDC >= 0) and whose heart counter
--     (field 0xC5) / 100 is 0 (0x8011FC14) - the door to its heart is open.
--     M3_shrine_1F's stone (fn 9) asks for it: 0 -> "This is a mystical
--     relic..."; more -> native 194 (0, 0).
--   * NATIVE 194 (mode, arg) (0x8025F2C0 -> 0x8025EF58): a state from the
--     party and whether the bag holds item 537 (0x80129B2C (0, 0x219): native
--     120's test); mode 0 gives state 4 when native 242 is
--     above 0 (else 5: nothing). State 4: message 0x3B0F (15119, the room's
--     text) then the party menu 0x8001BDF4 in its mode 7 (a slot or -1); the
--     slot goes to the relic scene (process 3: the archive M3_shrine_1F_rl -
--     its scene model is not drawn here) where 0x8025E9BC purifies it:
--       1. the Shadow row's +0x14 flag is set (0x801EECD8 (id, 1): the
--          PURIFIED flag; Round29Import reads it), Hyper Mode (status 0x3E)
--          is cleared, the heart counter becomes -100 (0x8011FBCC (-1.0));
--       2. when slot 1's own move is not 0 (0x8011F228): line 15120 (the
--          name 0x32, the move 0x39) - "opened the door ... regained ...";
--       3. line 15115 with the stored EXP (+0xE0, var 0x2F);
--       4. friendship (+0xB0) = +0xB0 + (+0xE4) + 70, capped at 255
--          (0x8011D904); +0xE4 = 0 (0x8011DE68);
--       5. the stored EXP is added (0x8025E640): every level it reaches -
--          line 17614 (var 0x2F = the level), the stats again, each move of
--          that level learned when a slot is free;
--       6. 0x80128A64 then looks for an evolution;
--       7. sound 0x3CA, a ribbon (0x80265E7C) and line 15116, then 15117
--          with a YES / NO (a nickname).
-- RECONSTRUCTED / NOT PORTED: the party menu's mode 7 is the field's party
-- page with only the ready members taking A; the relic scene's model and
-- camera; the level-up stat window (0x80105E7C); the forget-a-move menu
-- (0x802600E4: a fifth move is not learned - counted); the evolution
-- (0x80128A64: round 30's field/Evo30 runs it between the level and ribbon
-- lines); the nickname entry (YES - counted);
-- the friendship bonus +0xE4 (the port keeps none: 0); mode 1 (state 2).

local M = {}
M.N_COUNT, M.N_RELIC = 242, 194
M.MSG_ASK, M.MSG_MOVE, M.MSG_EXP, M.MSG_LEVEL, M.MSG_RIBBON, M.MSG_NICK = 15119, 15120, 15115, 17614, 15116, 15117
M.CODE_NAME, M.CODE_NUM, M.CODE_MOVE = 0x32, 0x2F, 0x39
M.FRIEND_BONUS, M.FRIEND_CAP = 70, 255
M.PURIFIED_COUNTER = -100
M.DATA = "data/generated/colosseum_round29.lua"
M.stats = { counts = 0, asked = 0, purified = 0, levels = 0, learned = 0, notLearned = 0, evolutionsSkipped = 0, nickYes = 0, mode1 = 0 }

local function num(v) return type(v) == "number" and v or (type(v) == "table" and type(v.value) == "number" and v.value) or 0 end

-- ---- the rules (headless) ----------------------------------------------------------------
-- a party member whose heart's door is open (native 242's test)
function M.ready(m)
  return m ~= nil and (m.shadow or 0) ~= 0 and math.floor((m.heart or 0) / 100) == 0 and (m.heart or 0) >= 0
end

function M.count(party)
  local n = 0
  for i = 1, math.min(6, #(party or {})) do if M.ready(party[i]) then n = n + 1 end end
  return n
end

-- native 194's state (0x8025EF58): mode 0 -> 4 (purify) or 5; mode 1 -> 2
function M.state(mode, party, item537)
  local unpurified, ready = 0, M.count(party)
  for i = 1, math.min(6, #(party or {})) do if (party[i].shadow or 0) ~= 0 then unpurified = unpurified + 1 end end
  local s
  if item537 then
    if unpurified > 0 then s = ready > 0 and 2 or 1 else s = 3 end
  else
    s = ready > 0 and 4 or 5
  end
  if mode == 0 then
    if s == 1 then s = 5 elseif s == 2 then s = 4 elseif s == 3 then s = 5 end
  elseif mode == 1 then
    s = 2
  end
  return s
end

-- the purification's effect on member m: returns the list of lines
-- { id, codes } and the level-ups; deps = { expFor(g, n), growth, base, movesAt(lv), moveName(id) }
function M.purify(m, deps)
  local out = {}
  local name = m.name or "?"
  local sid = m.shadow
  m.purified = sid
  m.shadow = nil
  m.hyper = nil
  m.heart = M.PURIFIED_COUNTER
  local mv1 = m.moves and m.moves[1]
  if mv1 and mv1 ~= 0 then out[#out + 1] = { id = M.MSG_MOVE, codes = { [M.CODE_NAME] = name, [M.CODE_MOVE] = deps.moveName and deps.moveName(mv1) or tostring(mv1) } } end
  local stored = m.storedExp or 0
  out[#out + 1] = { id = M.MSG_EXP, codes = { [M.CODE_NAME] = name, [M.CODE_NUM] = tostring(stored) } }
  m.friendship = math.min(M.FRIEND_CAP, (m.friendship or 0) + (m.friendBonus or 0) + M.FRIEND_BONUS)
  m.friendBonus = 0
  m.storedExp = 0
  -- 0x8025E640: the stored EXP, level by level
  local g = deps.growth or 0
  local exp = (m.exp or deps.expFor(g, m.level or 1)) + stored
  local levels = 0
  while (m.level or 1) < 100 and exp >= deps.expFor(g, (m.level or 1) + 1) do
    m.level = (m.level or 1) + 1
    levels = levels + 1
    M.stats.levels = M.stats.levels + 1
    out[#out + 1] = { id = M.MSG_LEVEL, codes = { [M.CODE_NAME] = name, [M.CODE_NUM] = tostring(m.level) } }
    if deps.restat then deps.restat(m) end
    for _, mv in ipairs(deps.movesAt and deps.movesAt(m.level) or {}) do
      local have = false
      for _, x in ipairs(m.moves or {}) do if x == mv then have = true end end
      if not have then
        m.moves = m.moves or {}
        if #m.moves < 4 then m.moves[#m.moves + 1] = mv; M.stats.learned = M.stats.learned + 1
        else M.stats.notLearned = M.stats.notLearned + 1 end
      end
    end
  end
  m.exp = exp
  if levels > 0 then M.stats.evolutionsSkipped = M.stats.evolutionsSkipped + 1 end
  m.ribbons = (m.ribbons or 0) + 1
  out[#out + 1] = { id = M.MSG_RIBBON, codes = { [M.CODE_NAME] = name } }
  out[#out + 1] = { id = M.MSG_NICK, codes = { [M.CODE_NAME] = name }, ask = true, mon = m } -- round 31: mon = the name entry's member
  M.stats.purified = M.stats.purified + 1
  return out, levels
end

-- ---- run time -----------------------------------------------------------------------------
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

-- the relic scene's lines join the room's table (Round29Import: <room>_rl text)
function M.joinText(f)
  local ev = f and f.events
  local rec = f and f.rec
  if not (ev and rec and rec.archive) then return end
  local t = ev:text(rec)
  if not t or t._rl29 then return end
  local ok, rl = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. rec.archive .. "_rl.lua")
  if not ok or type(rl) ~= "table" then return end
  for id, s in pairs(rl) do if t[id] == nil then t[id] = s end end
  t._rl29 = true
end

local function deps(f, m)
  local BA = require("src.colosseum.battle.BattleApp")
  local d = BA.data(f)
  local B19 = require("src.colosseum.battle.Battle19")
  local d19 = B19.data(f)
  local I = require("src.colosseum.SummaryImport")
  local srow = d and d.summary and d.summary.species and d.summary.species[m.species]
  local prow = d and d.party and d.party.species and d.party.species[m.species]
  local B20 = require("src.colosseum.battle.Battle20")
  return {
    expFor = I.expFor,
    growth = srow and srow.g or 0,
    movesAt = function(lv) return d19 and require("src.colosseum.Battle19Import").movesAt(d19, m.species, lv) or {} end,
    moveName = function(id) return require("src.colosseum.battle.BattleText").moveName(d and d.battle and d.battle.moves, d and d.common, id) end,
    restat = function(mm)
      if not (prow and prow.b) then return end
      local nat = mm.nature
      if nat == 255 then nat = nil end
      local st = B20.statsFor(prow.b, mm.level, nat, mm.ivs, mm.evs)
      local grow = st.hp - (mm.max or st.hp)
      mm.max = st.hp
      if (mm.hp or 0) > 0 then mm.hp = math.min(mm.max, (mm.hp or 0) + math.max(0, grow)) end
      if mm.stats then mm.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe } end
    end,
  }
end

-- the lines one after another, then done()
local function lines(f, list, done)
  local ev = f.events
  local k = 0
  local function nextLine()
    k = k + 1
    local e = list[k]
    if not e then if done then done() end; return end
    ev.msgCodes = e.codes
    if e.ask then
      if not ev:openText(e.id, nil, function()
        ev:openChoice(function(pick)
          if pick == 0 then M.stats.nickYes = M.stats.nickYes + 1 end
          -- round 31: YES opens the game's name entry (0x80029660 (2, slot): field/Name31)
          if pick == 0 and e.mon and not M.NO_NAME_ENTRY then
            local ok = pcall(require("src.colosseum.field.Name31").open, f, e.mon, function() nextLine() end)
            if ok then return end
          end
          nextLine()
        end)
      end) then nextLine() end
    else
      if not ev:openText(e.id, nil, nextLine) then nextLine() end
    end
  end
  nextLine()
end

-- the party page in its "purify" mode: A on a ready member picks it, B gives -1
function M.pick(f, cb)
  local B = f.bag
  if not B then cb(nil); return false end
  B.ui = { kind = "party", sel = 1, relic29 = cb, note = "" }
  return true
end

function M.installBag(B)
  if not B or B._relic29 then return end
  B._relic29 = true
  local oKey = B.keypressed
  function B:keypressed(key)
    local u = self.ui
    if u and u.kind == "party" and u.relic29 then
      local party = self:party()
      local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
      local Bk = key == "escape" or key == "backspace" or key == "x"
      if A and u.sel <= #party then
        if M.ready(party[u.sel]) then local cb = u.relic29; self.ui = nil; cb(u.sel); return true end
        return true
      elseif Bk or (A and u.sel > #party) then local cb = u.relic29; self.ui = nil; cb(nil); return true end
    end
    return oKey(self, key)
  end
end

function M.run(scripts, vm, th, slot)
  local f = scripts.f
  local party = scripts.shop and scripts.shop.st and scripts.shop.st.party or {}
  local m = party[slot]
  if not (m and M.ready(m)) then vm:resume(th, 0); return end
  M.joinText(f)
  local list, levels = M.purify(m, deps(f, m))
  pcall(function() require("src.colosseum.ColosseumAudio").play(0x3CA) end)
  local flag = M.purifiedFlag(f, m.purified)
  if flag and scripts.flags then scripts.flags:set(flag) end
  -- round 30: 0x8025E9BC checks an evolution (0x80128A64 mode 0) after the stored EXP's levels and
  -- before the ribbon / nickname lines (the last two), when the levels grew (field/Evo30)
  local head, tail = {}, {}
  for i, e in ipairs(list) do if i <= #list - 2 then head[#head + 1] = e else tail[#tail + 1] = e end end
  lines(f, head, function()
    local function finish()
      lines(f, tail, function()
        if scripts.shop and scripts.shop.save then pcall(scripts.shop.save, scripts.shop) end
        vm:resume(th, 0)
      end)
    end
    if (levels or 0) > 0 then
      local ok = pcall(require("src.colosseum.field.Evo30").runQueue, f, party, { slot }, finish)
      if not ok then f.evo30 = nil; finish() end
    else finish() end
  end)
end

function M.purifiedFlag(f, sid)
  local d = M.doc(f)
  return d and d.purified and d.purified[sid] or nil
end

function M.install(scripts, t)
  local VM = require("src.colosseum.ScriptVM")
  local f = scripts.f
  pcall(function() M.installBag(require("src.colosseum.field.FieldBag")) end)
  local function party() return scripts.shop and scripts.shop.st and scripts.shop.st.party or {} end
  t[M.N_COUNT] = function()
    M.stats.counts = M.stats.counts + 1
    return M.count(party())
  end
  t[M.N_RELIC] = function(vm, th, a)
    local mode = num(a[2])
    local bag = scripts.shop and scripts.shop.st and scripts.shop.st.bag or {}
    local s = M.state(mode, party(), (bag[537] or 0) > 0)
    if s == 2 then M.stats.mode1 = M.stats.mode1 + 1; return 0 end
    if s ~= 4 or not (f and f.events) then return 0 end
    M.stats.asked = M.stats.asked + 1
    M.joinText(f)
    local ev = f.events
    local okT = ev:openText(M.MSG_ASK, nil, function()
      M.pick(f, function(slot)
        if not slot then vm:resume(th, 0) else M.run(scripts, vm, th, slot) end
      end)
    end)
    if not okT then return 0 end
    return VM.block(th, "relic29")
  end
end

return M
