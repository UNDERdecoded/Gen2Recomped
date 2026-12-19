-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 16 (FISHING): the rods' rules and the fishing data. ORIGINAL design data only (species by the
-- disc's species index as the other + tables: Gen 1-2 = the national number, Gen 3 = the game's own index; `dex` =
-- the national number). COLOSSEUM_PLUS.md 16.21.
--
--   RODS      per rod: the bite chance, the wait before a bite (s), the hook window (s) and the cast distance (u).
--   TABLES    fish tables for waters whose area has none in the DEX tables (the Phenac canal, the Northreach ice hole).
--   FALLBACK  every other water whose area has no `fish` table: a table made at run time from the area's own SURF /
--             DIVE table levels and the water's kind (fresh / sea) - so no water ever answers "no water to fish in".
--   SPOTS     per + room (`skip`: water obstacles that are not fishing spots, by id): extra fishing spots that are not HmSurf water (the ice hole) and a room-wide area for waters
--             that carry no `wild` table of their own (the canal's basins and channels).

local M = {}

-- OLD: the most common entry of a table, GOOD: all but the rarest, SUPER: all (PlusItems.rodTable, items round 1)
M.RODS = {
  { key = "old_rod", bite = 0.70, wait = { 1.6, 4.2 }, window = 1.00, cast = 46, color = { 0.55, 0.36, 0.18 }, tip = { 0.80, 0.66, 0.42 } },
  { key = "good_rod", bite = 0.80, wait = { 1.4, 3.8 }, window = 0.95, cast = 54, color = { 0.16, 0.38, 0.62 }, tip = { 0.70, 0.82, 0.92 } },
  { key = "super_rod", bite = 0.90, wait = { 1.2, 3.4 }, window = 0.90, cast = 62, color = { 0.62, 0.10, 0.12 }, tip = { 0.95, 0.80, 0.30 } },
}
M.NIBBLE = 0.35        -- chance of a small twitch of the bobber during a wait (no bite: just life on the line)
M.REACH = 44           -- u: the water must start within this distance in front of Wes
M.MIN_CAST = 14        -- u: the bobber lands at least this far out past the water's edge (holes: the hole's middle)

-- original fish tables (ns "fish"; refs "fish.<id>")
M.TABLES = {
  -- PHENAC'S CANAL and its basins (the OLD ROD's giver stands there): early-game levels
  canal = { id = "canal", area = "phenac_canal", method = "fish", time = "any", stage = "S2_out_bf", mons = {
    { species = 129, dex = 129, min = 16, max = 20, weight = 6 },  -- Magikarp
    { species = 118, dex = 118, min = 16, max = 20, weight = 3 },  -- Goldeen
    { species = 323, dex = 339, min = 18, max = 21, weight = 1 },  -- Barboach
  } },
  -- THE NORTHREACH: the ice-fishing hole on GLASSWATER (beside the ICE FISHER's camp)
  ice_hole = { id = "ice_hole", area = "r15_lake", method = "fish", time = "any", stage = "D2_cloud_1_bf", mons = {
    { species = 129, dex = 129, min = 48, max = 52, weight = 30 }, -- Magikarp
    { species = 86, dex = 86, min = 49, max = 52, weight = 25 },   -- Seel
    { species = 341, dex = 363, min = 49, max = 52, weight = 20 }, -- Spheal
    { species = 90, dex = 90, min = 49, max = 53, weight = 15 },   -- Shellder
    { species = 131, dex = 131, min = 52, max = 55, weight = 10 }, -- Lapras (SUPER ROD only)
  } },
}

-- the fallback species by water kind (weights; the levels come from the area's own water table)
M.FALLBACK = {
  fresh = { { species = 129, dex = 129, weight = 6 }, { species = 118, dex = 118, weight = 3 }, { species = 60, dex = 60, weight = 2 }, { species = 323, dex = 339, weight = 1 } },
  sea = { { species = 129, dex = 129, weight = 6 }, { species = 72, dex = 72, weight = 3 }, { species = 116, dex = 116, weight = 2 }, { species = 223, dex = 223, weight = 1 } },
}
-- areas of the sea (the fallback's kind)
M.SEA = { cove = true, sea1 = true, isles = true, isle1 = true, sea_cave = true, reef = true, driftwood = true, whirl = true }

-- per + room: extra spots and room-wide areas
--   holes: { id, x, y, z, r } an ice hole (Wes stands beside it facing it; drawn by fishing/FishGear)
M.SPOTS = {
  -- (basin_s holds the city's FOUNTAIN piece: its own pool surface and water sheets hide a bobber - not a fishing spot)
  ["plus:phenac_canal"] = { area = "phenac_canal", table = "canal", kind = "fresh", skip = { basin_s = true } },
  -- (road units; y = the lake's -18 + its ice sheet 0.6 (ice/IceRegion.lakeVerts) + a little)
  ["plus:ice_road"] = { holes = { { id = "glasswater_hole", x = -1205, y = -17.25, z = 8890, r = 7, table = "ice_hole" } } },
}

-- a fallback table for area `area` from its water tables' level band (pure)
function M.fallback(encounters, area, kind)
  local band = {}
  for _, t in pairs(encounters or {}) do
    if type(t) == "table" and t.area == area and t.method then
      local k = (t.method == "surf" or t.method == "dive") and "water" or "land"
      local b = band[k] or {}
      band[k] = b
      for _, m in ipairs(t.mons or {}) do
        b.lo = math.min(b.lo or m.min or 5, m.min or 5)
        b.hi = math.max(b.hi or m.max or 5, m.max or 5)
      end
    end
  end
  local b = band.water or band.land
  local lo, hi = b and b.lo, b and b.hi
  if not lo then return nil end
  local list = M.FALLBACK[kind == "sea" and "sea" or "fresh"]
  local mons = {}
  for i, m in ipairs(list) do mons[i] = { species = m.species, dex = m.dex, min = lo, max = math.max(lo, hi), weight = m.weight } end
  return { id = "fallback_" .. tostring(area), area = area, method = "fish", time = "any", mons = mons, fallback = true }
end

return M
