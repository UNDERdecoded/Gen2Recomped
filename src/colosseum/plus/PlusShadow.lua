-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 11: SHADOW POKeMON for + trainers (COLOSSEUM_PLUS.md 16.16, section 8 / 10.6).
--
-- The port's battle and field read a Shadow POKeMON through ONE number, its Shadow id:
--   * battle/Battle19.setup:   d19.monShadow[trainer mon row] -> m.shadowId (the aura, "There's a SHADOW
--                              POKeMON!", balls allowed = the SNAG, Hyper Mode / Shadow Rush rules)
--   * battle/Battle19.doBall:  d19.shadow[id].rate = the snag's catch rate
--   * battle/Battle20:         d20.heart[id].points = the heart gauge (shown moves, Shadow Rush, heart changes)
--   * field/Heart44, Field20, Summary45, Relic29: d20.heart[member.shadow] (walking purifies, the gauge in the
--                              summary, the Relic Stone)
-- A + Shadow therefore gets its own id, ABOVE every disc row (the disc has 48; + ids start at M.BASE), and
-- rows in those two in-memory tables while a + run is loaded. Nothing is written to the cache: the rows are
-- made from the + roster (plus/data/shadow/roster.lua: species, level) and the species' catch rate read from
-- the player's own disc (PlusCatch.rateOf). The ids live only in the + slot's party (PlusSave).
--   * a + trainer POKeMON `shadow = "sh01"` (the roster's id) is a Shadow in its battle (PlusBattle.inject
--     sets the synthetic row's monShadow entry for that one battle);
--   * snagged: the member keeps its + Shadow id (purified as any Shadow: walking, the day-care-free rules of
--     the disc, the Relic Stone); + flag "shadow.snag_<sh id>"; a later battle with that trainer fields the
--     species as an ordinary POKeMON (the Shadow is gone, as on the disc);
--   * vanilla runs never install anything (PlusField only runs in a + run).

local M = {}
M.LEGEND_RATE = 15 -- legends: the snag rate of a + legendary = the disc's legendary Shadow rows' (was 3)
M.BASE = 1024            -- + Shadow ids: BASE + the roster's index (disc ids 1..~90)
M.stats = { installs = 0, battles = 0, snags = 0, shown = 0 }

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ shadow: %s", s) end) end

-- the roster (plain data, original): { list = { { id = "sh01", species, level, legend? }, ... } }
function M.roster()
  if M._roster == nil then
    local ok, r = pcall(require, "src.colosseum.plus.data.shadow.roster")
    M._roster = ok and type(r) == "table" and r or false
  end
  return M._roster or nil
end

-- "sh01" -> 1025 (nil for an unknown key); a number passes through when it is already a + id
function M.idOf(key, roster)
  if type(key) == "number" then return key >= M.BASE and key or nil end
  roster = roster or M.roster()
  for i, e in ipairs(roster and roster.list or {}) do if e.id == key then return M.BASE + i end end
  return nil
end
function M.keyOf(id, roster)
  roster = roster or M.roster()
  local e = roster and roster.list and roster.list[(id or 0) - M.BASE]
  return e and e.id or nil
end
function M.isPlus(id) return type(id) == "number" and id > M.BASE end

-- the heart gauge of a + Shadow (x100 = the counter): the disc's rows run 30 (early) .. 50 (late); legendaries 80
function M.points(e)
  if e.legend then return 80 end
  local lv = e.level or 30
  return math.max(30, math.min(70, 30 + math.floor((lv - 25) / 10) * 10))
end

-- the rows for one roster entry: (d19 row, d20 row)
function M.rows(e, rate)
  rate = rate or (e.legend and M.LEGEND_RATE) or 45 -- legends: the disc's own legendary Shadows snag at 15
  return { rate = rate, species = e.species, lv = e.level, plus = true },
    { points = M.points(e), rate = rate, species = e.species, freeze = 0, plus = true }
end

-- put the + rows into the field's loaded battle tables (idempotent; again after a reload of the tables)
function M.install(f)
  if not (f and f.cache) then return false end
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  local okC, B20 = pcall(require, "src.colosseum.battle.Battle20")
  if not (okB and okC) then return false end
  local d19, d20 = B19.data(f), B20.data(f)
  if not (d19 and d20) then return false end
  if d19.plusShadow and d20.plusShadow then return true end
  local roster = M.roster()
  if not roster then return false end
  d19.shadow = d19.shadow or {}
  d20.heart = d20.heart or {}
  local Catch = require("src.colosseum.plus.PlusCatch")
  local n = 0
  for i, e in ipairs(roster.list or {}) do
    local id = M.BASE + i
    local okR, rate = pcall(Catch.rateOf, f.cache, e.species, 45)
    if not okR then rate = 45 end
    if e.legend then rate = M.LEGEND_RATE end -- legends: as the disc's Shadow ENTEI / RAIKOU / SUICUNE rows (rate 15, colosseum_battle19)
    local r19, r20 = M.rows(e, rate)
    if d19.shadow[id] == nil then d19.shadow[id] = r19 end
    if d20.heart[id] == nil then d20.heart[id] = r20 end
    n = n + 1
  end
  d19.plusShadow, d20.plusShadow = true, true
  M.stats.installs = M.stats.installs + 1
  log(("%d + Shadow rows installed (ids %d..%d)"):format(n, M.BASE + 1, M.BASE + n))
  return true
end

-- PlusBattle.inject: the synthetic rows' Shadow ids for one battle (undo list entries through put)
-- spec.mons[j].shadow = "shXX" (skipped once snagged: store flag "shadow.snag_<key>")
function M.injectRows(d19, base, spec, put, store)
  if not (d19 and spec and spec.mons) then return 0 end
  d19.monShadow = d19.monShadow or {}
  local n = 0
  for j, m in ipairs(spec.mons) do
    local id = m.shadow and M.idOf(m.shadow)
    if id and not (store and store.flag and store:flag("shadow.snag_" .. tostring(m.shadow))) then
      put(d19.monShadow, base + j - 1, id)
      n = n + 1
    end
  end
  if n > 0 then M.stats.battles = M.stats.battles + 1 end
  return n
end

-- after a battle: the + Shadows that were snagged get their + flag
function M.afterBattle(battle, store)
  if not (battle and store) then return 0 end
  local n = 0
  for _, mem in ipairs(battle.snaggedList or {}) do
    local key = M.isPlus(mem.shadow) and M.keyOf(mem.shadow)
    if key then
      store:setFlag("shadow.snag_" .. key, true)
      store:setVar("shadow.snagCount", (store:var("shadow.snagCount") or 0) + 1)
      store.dirty = true
      M.stats.snags = M.stats.snags + 1
      n = n + 1
      log("snagged + Shadow " .. key .. " (id " .. tostring(mem.shadow) .. ")")
    end
  end
  return n
end

return M
