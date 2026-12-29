-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS round 2 (BUILD r2, COLOSSEUM_PLUS.md 43.16): BUILDER PROGRESSION - missions, XP popups, the level-up.
-- (user 2026-12-22: "a base progression system too with missions and stuff that raise your level with xp for collecting and
-- defeating pokemon catching pokemon, catching them multiple times will give more exp. Each level will progressively let
-- you craft new items via unlocks ...")
--
-- MISSIONS (M.MISSIONS): STARTER (teach the loop, in order), DAILY (two a day from a pool, rotating by the calendar day),
-- MILESTONE (levels / totals; open tool tiers early with tokens). Each counts EVENTS (M.event: gather <mat> n, craft <id>,
-- place <build>, power (lamps lit), collect <mat> n, catch <species> (types), win, snag, level) and pays XP, materials and
-- BLUEPRINT TOKENS on completion (a MISSION COMPLETE popup). Pure state (o.missions = { done, prog, day, daily }) + a
-- popup queue the field draws (Outpost.draw). XP sources: OutpostState.addXp's onXp callback (every gain pops "+n XP").
-- The battle hook (PlusBattle.finish's "-- build2" line): a WILD WIN (D.XP.wildWin), a CATCH (OutpostState.onCatch: more
-- for repeats of a species, capped), each SNAG (D.XP.snag).

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.popups = {}
M.stats = { events = 0, completed = 0, levelUps = 0, xpPops = 0, battles = 0 }
local floor, max, min = math.floor, math.max, math.min

-- goal = { ev, key?, n, any? (key prefix) }; reward = { xp, mats = { [mat] = n }, token = n }
M.MISSIONS = {
  { id = "st_timber", kind = "starter", title = "FIRST TIMBER", text = "Gather 10 TIMBER from marked trees.", goal = { ev = "gather", key = "wood", n = 10 }, reward = { xp = 40, mats = { rope = 1 } } },
  { id = "st_axe", kind = "starter", title = "TOOLMAKER", text = "Craft an AXE at a workbench.", goal = { ev = "craft", key = "axe_", any = true, n = 1 }, reward = { xp = 50, token = 1 } },
  { id = "st_furnace", kind = "starter", title = "HOT WORK", text = "Place a STONE FURNACE.", goal = { ev = "place", key = "furnace", n = 1 }, reward = { xp = 60, mats = { coal = 2 } } },
  { id = "st_lamp", kind = "starter", title = "LIGHTS ON", text = "Light a LANTERN with an ELECTRIC worker at a SPARK DYNAMO.", goal = { ev = "power", key = "lamp", n = 1 }, reward = { xp = 80, token = 1 } },
  { id = "st_grass", kind = "starter", title = "GREEN HELPERS", text = "Catch 3 GRASS-type POKeMON.", goal = { ev = "catch", key = "GRASS", n = 3 }, reward = { xp = 100, token = 1 } },
  -- dailies (the pool; two a day)
  { id = "dy_stone", kind = "daily", title = "STONE RUN", text = "Gather 20 STONE.", goal = { ev = "gather", key = "stone", n = 20 }, reward = { xp = 60, mats = { metal = 1 } } },
  { id = "dy_fibre", kind = "daily", title = "SCRUB CUTTER", text = "Gather 15 SCRUB FIBRE.", goal = { ev = "gather", key = "fibre", n = 15 }, reward = { xp = 50, mats = { rope = 2 } } },
  { id = "dy_iron", kind = "daily", title = "SMELTER'S SHIFT", text = "Collect 3 IRON BARS from a furnace.", goal = { ev = "collect", key = "metal", n = 3 }, reward = { xp = 70, mats = { coal = 2 } } },
  { id = "dy_catch", kind = "daily", title = "NEW FACES", text = "Catch 2 POKeMON.", goal = { ev = "catch", key = "any", n = 2 }, reward = { xp = 80, token = 1 } },
  { id = "dy_wins", kind = "daily", title = "ROAD PATROL", text = "Win 3 wild battles.", goal = { ev = "win", n = 3 }, reward = { xp = 60, mats = { berry = 3 } } },
  { id = "dy_planks", kind = "daily", title = "SAWYER", text = "Craft PLANKS 5 times.", goal = { ev = "craft", key = "plank", n = 5 }, reward = { xp = 50, mats = { wood = 5 } } },
  -- milestones
  { id = "ms_lv6", kind = "milestone", title = "THE IRON AGE", text = "Reach BUILDER LEVEL 6.", goal = { ev = "level", n = 6 }, reward = { xp = 0, token = 2 } },
  { id = "ms_lv12", kind = "milestone", title = "THE STEEL AGE", text = "Reach BUILDER LEVEL 12.", goal = { ev = "level", n = 12 }, reward = { xp = 0, token = 2, mats = { steel = 2 } } },
  { id = "ms_lv20", kind = "milestone", title = "GEMCUTTER", text = "Reach BUILDER LEVEL 20.", goal = { ev = "level", n = 20 }, reward = { xp = 0, token = 3 } },
  { id = "ms_place30", kind = "milestone", title = "OUTPOST BUILDER", text = "Place 30 pieces.", goal = { ev = "place", key = "any", n = 30 }, reward = { xp = 150, token = 1 } },
  { id = "ms_iron20", kind = "milestone", title = "IRONWORKS", text = "Collect 20 IRON BARS from furnaces.", goal = { ev = "collect", key = "metal", n = 20 }, reward = { xp = 200, token = 1 } },
}
local Xp1 = require("src.colosseum.plus.outpost.OutpostXp1") -- obxp1
Xp1.scaleMissions(M.MISSIONS) -- obxp1: the rewards' XP for the slower curve
M.MISSION = {}
for i, m in ipairs(M.MISSIONS) do m.ix = i; M.MISSION[m.id] = m end
M.DAILY_N = 2

function M.state(o)
  local ms = o.missions
  if type(ms) ~= "table" then ms = { done = {}, prog = {} }; o.missions = ms end
  ms.done, ms.prog = ms.done or {}, ms.prog or {}
  return ms
end

-- the day's dailies (calendar day index -> two of the pool, rotating)
function M.dailiesFor(day)
  local pool = {}
  for _, m in ipairs(M.MISSIONS) do if m.kind == "daily" then pool[#pool + 1] = m.id end end
  local out = {}
  for k = 0, M.DAILY_N - 1 do out[#out + 1] = pool[((day or 0) * M.DAILY_N + k) % #pool + 1] end
  return out
end

function M.today(nowReal) local t = os.date("*t", nowReal or os.time()); return (t.year * 400 + t.yday) end

-- the missions open now: the first unfinished starter, today's dailies (reset each day), every unfinished milestone
function M.active(o, nowReal)
  local ms = M.state(o)
  local day = M.today(nowReal)
  if ms.day ~= day then
    ms.day = day
    for _, m in ipairs(M.MISSIONS) do if m.kind == "daily" then ms.done[m.id] = nil; ms.prog[m.id] = nil end end
  end
  local out = {}
  for _, m in ipairs(M.MISSIONS) do if m.kind == "starter" and not ms.done[m.id] then out[#out + 1] = m; break end end
  for _, id in ipairs(M.dailiesFor(day)) do if not ms.done[id] then out[#out + 1] = M.MISSION[id] end end
  for _, m in ipairs(M.MISSIONS) do if m.kind == "milestone" and not ms.done[m.id] then out[#out + 1] = m end end
  return out
end

local function matches(goal, ev, key)
  if goal.ev ~= ev then return false end
  if goal.key == "any" and Xp1.ON then return key == nil or key == "any" end -- obxp1: every piece / catch also sends one "any" event; its own key (a build, each type) counted it 2-3 times (30 pieces after 15, 2 catches after 1)
  if not goal.key or goal.key == "any" then return true end
  if goal.any then return type(key) == "string" and key:sub(1, #goal.key) == goal.key end
  if type(key) == "table" then for _, k in ipairs(key) do if k == goal.key then return true end end return false end
  return key == goal.key
end

-- an event -> the missions it completed (list)
function M.event(o, ev, key, n, nowReal)
  M.stats.events = M.stats.events + 1
  if Xp1.ON and ev == "place" and key == "any" then -- obxp1: pieces put down by the placement mode or the editor: XP (and the mission count) only for those past your outposts' largest size so far
    n = Xp1.placed(o, n or 1)
    if n <= 0 then return {} end
  end
  local ms = M.state(o)
  local done = {}
  for _, m in ipairs(M.active(o, nowReal)) do
    local g = m.goal
    if matches(g, ev, key) then
      if ev == "level" or ev == "power" then ms.prog[m.id] = max(ms.prog[m.id] or 0, n or 1)
      else ms.prog[m.id] = (ms.prog[m.id] or 0) + (n or 1) end
      if (ms.prog[m.id] or 0) >= g.n then
        ms.done[m.id] = true
        done[#done + 1] = m
        M.reward(o, m)
      end
    end
  end
  return done
end

function M.reward(o, m)
  local r = m.reward or {}
  M.stats.completed = M.stats.completed + 1
  M.pop("MISSION COMPLETE: " .. m.title, "mission")
  for mat, k in pairs(r.mats or {}) do S.add(o, mat, k) end
  if (r.token or 0) > 0 then S.add(o, "token", r.token) end
  if (r.xp or 0) > 0 then S.addXp(o, r.xp, "mission") end
end

function M.progress(o, m) return min(m.goal.n, (M.state(o).prog[m.id] or 0)), m.goal.n end

-- ---- popups -------------------------------------------------------------------------------------------------------------
function M.pop(text, kind) M.popups[#M.popups + 1] = { text = text, kind = kind or "xp", t = 0, life = (kind == "level") and 3.2 or (kind == "mission" and 3 or 1.6) } end

-- the onXp callback: a "+n XP" pop (merged while one shows), a LEVEL UP banner + sound, level missions
function M.onXp(o, amount, why, up)
  local last = M.popups[#M.popups]
  if last and last.kind == "xp" and last.t < 0.8 then last.n = (last.n or 0) + amount; last.text = ("+%d XP"):format(last.n); last.t = 0
  else M.popups[#M.popups + 1] = { text = ("+%d XP"):format(amount), n = amount, kind = "xp", t = 0, life = 1.6 } end
  M.stats.xpPops = M.stats.xpPops + 1
  if up then
    M.stats.levelUps = M.stats.levelUps + 1
    local unlocked = {}
    for _, r in ipairs(D.RECIPES) do if (D.RECIPE_LVL[r.id] or 1) == up then unlocked[#unlocked + 1] = r end end
    M.pop(("BUILDER LEVEL %d!%s"):format(up, #unlocked > 0 and (("  %d new blueprint%s"):format(#unlocked, #unlocked > 1 and "s" or "")) or ""), "level")
    M.levelSound = true
    M.event(o, "level", nil, up)
  end
end

function M.tick(dt)
  local keep = {}
  for _, p in ipairs(M.popups) do p.t = p.t + dt; if p.t < p.life then keep[#keep + 1] = p end end
  M.popups = keep
end

function M.install()
  S.onXp = M.onXp
  S.onGather = function(o, kind, gains) for mat, n in pairs(gains) do M.event(o, "gather", mat, n) end end
end

-- ---- the battle hook (PlusBattle.finish) -----------------------------------------------------------------------------------
function M.onBattle(store, spec, result, battle, f)
  if not (store and spec) then return end
  local o = S.of(store)
  M.stats.battles = M.stats.battles + 1
  if spec.kind == "wild" and result == "won" then S.addXp(o, D.XP.wildWin, "win"); M.event(o, "win", nil, 1) end
  if result == "caught" and battle and battle.plusCaught then
    local sp = battle.plusCaught.species
    S.onCatch(o, sp)
    local types = {}
    pcall(function()
      local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
      for _, t in ipairs(TP.speciesTypes(f, sp) or {}) do types[#types + 1] = TP.typeName(t) end
    end)
    types[#types + 1] = "any"
    for _, t in ipairs(types) do M.event(o, "catch", t, 1) end
  end
  for _ in ipairs(battle and battle.snaggedList or {}) do S.addXp(o, D.XP.snag, "snag"); M.event(o, "snag", nil, 1) end
  store.dirty = true
end

-- ---- the JOURNAL's OUTPOST tab (PlusJournal's "-- build2" line): level, XP, today's missions --------------------------
function M.drawJournal(session, f, ui, a, th)
  if not (session and ui) then return false end
  local o = S.of(session.store)
  local GREEN, DIM, GOLD, WHITE = { 0.12, 0.94, 0, a }, { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }, { 1, 1, 1, a }
  local lv = S.levelOf(o.xp or 0)
  local y = 150
  ui:text(1, ("BUILDER LEVEL %d   %d / %d XP   TOKENS %d"):format(lv, o.xp or 0, S.xpFor(lv + 1), o.bag.token or 0), 42, y, { color = GREEN }); y = y + th + 10
  for _, m in ipairs(M.active(o)) do
    local n, need = M.progress(o, m)
    ui:text(1, ("%s %s  %d/%d"):format(m.kind == "starter" and "*" or (m.kind == "daily" and "-" or "+"), m.title, n, need), 42, y, { color = m.kind == "milestone" and GOLD or WHITE }); y = y + th + 2
    ui:text(1, "   " .. m.text, 42, y, { color = DIM }); y = y + th + 6
    if y > 410 then break end
  end
  local done = 0
  for _ in pairs(M.state(o).done) do done = done + 1 end
  ui:text(1, ("Missions done: %d   (the board: OUTPOST menu, MISSIONS)"):format(done), 42, math.min(424, y + 4), { color = DIM })
  return true
end

-- ---- the load filter (OutpostState.clean) -------------------------------------------------------------------------------------
function M.clean(d)
  local out = { done = {}, prog = {}, day = tonumber(d.day) }
  for k, v in pairs(type(d.done) == "table" and d.done or {}) do if M.MISSION[k] and v then out.done[k] = true end end
  for k, v in pairs(type(d.prog) == "table" and d.prog or {}) do if M.MISSION[k] and tonumber(v) then out.prog[k] = math.max(0, math.min(9999, tonumber(v))) end end
  return out
end

return M
