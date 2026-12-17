-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ DEX round 1: the wild-table ROUTER (COLOSSEUM_PLUS.md 10.10).
--
-- Rooms written before the dex (road_r1 / road_r2 / roads / oasis_r2 / towns2) name their own small tables.
-- The dex plan (data/encounters/dex_plan.lua) gives every road segment and area its OWN tables
-- (data/encounters/dex_roads / dex_areas / dex_post) and maps each older ref to the dex table that replaces
-- it. PlusField:startWild calls route() once (its "-- dex" line), so every wild start - biome zones
-- (road/RoadZones), + room zones, pools and SURF water (hm/HmSurf), smashed rocks - goes through here.
-- A ref is changed only when its dex table is really loaded in the content; anything else passes through,
-- so a room another round writes with a dex ref (or its own new table) is untouched.

local M = {}

M.ENABLED = true
M.PLAN = "src.colosseum.plus.data.encounters.dex_plan"
M.stats = { routed = 0, passed = 0 }

local plan -- nil = not loaded yet, false = missing

function M.plan()
  if plan == nil then
    local ok, p = pcall(require, M.PLAN)
    plan = (ok and type(p) == "table") and p or false
  end
  return plan or nil
end

-- tests: use an invented plan
function M.setPlan(p) plan = p end

-- pure: the dex table for `ref` when it exists in `encounters`, else ref
function M.target(ref, routes, encounters)
  if type(ref) ~= "string" or type(routes) ~= "table" then return ref end
  local to = routes[ref]
  if to and type(encounters) == "table" and encounters[to] then return to end
  return ref
end

-- the ref a wild start should use (c = the + content)
function M.route(ref, c)
  if not M.ENABLED then return ref end
  local p = M.plan()
  local to = M.target(ref, p and p.routes, c and c.encounters)
  if to ~= ref then M.stats.routed = M.stats.routed + 1 else M.stats.passed = M.stats.passed + 1 end
  return to
end

return M
