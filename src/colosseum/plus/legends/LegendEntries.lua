-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 9: STABLE NUMBERS for the entries that content APPENDS to a loaded road room.
--
-- A road room's own file lists its entries (1 = one end, 2 = the other, 3+ = camps / stops). Three loaders add more once
-- the content is loaded - TownLink (Cinderstep's way back onto R5), LegendRoad (a quest's trail mouth: I1 on R1) and
-- DesertLink (the deep desert's dugout / shrine on R1) - and each used to take "the next number". Their numbers then
-- depended on WHICH loaders ran and in WHAT ORDER: LEGENDS r8's I1 entry (LegendRoad runs before DesertLink) moved the
-- desert's two R1 entries up by one, so a save holding one of those numbers (a room-entry record, the + state's road spot,
-- a CONTINUE) pointed one entry off.
--
-- Every appended entry now has a KEY ("<owner>:<door id>") and its number comes from a fixed RESERVED ORDER per road,
-- not from load order:
--   * the reserved keys of a road take base + 1, base + 2, ... in the order listed below (base = the entries the road's
--     own file has), whether or not the others are loaded (a missing one's slot holds a copy of entry 1, never used by a
--     door);
--   * the order reproduces the numbers saves were written with BEFORE LEGENDS r8 (DesertLink's shrine, then its dugout;
--     TownLink's Cinderstep), and I1's trail mouth takes the next free one;
--   * a key not listed takes the first number after every reserved slot (in load order) - list it here when it ships so
--     its number never moves again. NEW KEYS ARE ONLY EVER ADDED AT THE END OF A LIST.
-- Pure on the content tables (tests/colosseum_legends9_test.lua).

local M = {}

M.RESERVED = {
  ["plus:road_r1"] = {
    "desert:to_desert_ruin",    -- DESERT r1 (the Sunken Shrine's way back): base + 1 before and after LEGENDS r8's slip
    "desert:to_desert_dugout",  -- DESERT r1 (Roska's dugout): base + 2
    "i1:to_i1_trail",           -- LEGENDS r8 (I1's trail mouth): base + 3
  },
  ["plus:road_r5"] = {
    "plus12:to_cinderstep",     -- COLOSSEUM+ r12 (Cinderstep's way back): base + 1
    "mqh:to_bw_yard",           -- LEGENDS r21 (MQH's gully mouth, THE BROOD WORKS): base + 2 (E2's road cells stay at the end)
  },
  ["plus:road_r3"] = {
    "i6:to_i6_yard",            -- LEGENDS r10 (I6's relay-station service road): base + 1 (no appended R3 entry before it)
    "lq14k:to_lq14_yard",       -- deoxys1 (LQ14's STARFALL RANGE service road): base + 2
    "roadhm1:rh1_r3_gate",      -- postgame10: ROAD-HM r1's two R3 way-backs at the numbers they took as free slots (base + 3, + 4) ...
    "roadhm1:rh1_r3_tunnel",
    "r13:to_road_r13",          -- postgame10: R13 THE STAR TRAIL's mouth (quests/r13.lua; the trail's a end comes back here): base + 5
  },
  ["plus:road_r4"] = {
    "i7:to_i7_platform",        -- LEGENDS r11 (I7's freight-platform turn-off): base + 1 (no appended R4 entry before it)
    "roadhm1:rh1_r4_gate",      -- postgame13: ROAD-HM r1's R4 way-back at the number it took as a free slot (base + 2) ...
    "r7:to_road_r7",            -- postgame13: R7 THE RAIL LINE's gate (quests/r7.lua): base + 3
  },
  ["plus:road_r6"] = {
    "roadhm1:rh1_r6_gate",      -- postgame15: ROAD-HM r1's R6 way-back at the number it took as a free slot (base + 1) ...
    "r11:to_road_r11",          -- postgame15: R11 THE COAST ROAD's gate (quests/r11.lua): base + 2
  },
  ["plus:sea_s1_deep"] = {
    "kyogre1:to_lq05_shelf",    -- kyogre1 (LQ05's DROP-OFF in the GULL TRENCH, the way back up from the deep): base + 1
  },
}
pcall(function() require("src.colosseum.plus.postgame.CellKit").reserve(M.RESERVED) end) -- postgame1: E2's road cells' way-back entries, at the END of their roads' lists (postgame/CellKit)
do local r5 = M.RESERVED["plus:road_r5"]; r5[#r5 + 1] = "roadhm1:rh1_r5_mouth"; r5[#r5 + 1] = "r10:to_road_r10"; r5[#r5 + 1] = "r12:to_road_r12" end -- postgame15: AFTER E2's cells, ROAD-HM r1's R5 way-back at the number it took as a free slot (base + 5), then R10 THE CALDERA ROAD's gate (quests/r10.lua): base + 6, R12 THE HIGHMESA CLIMB's gate (quests/r12.lua): base + 7
do local r1 = M.RESERVED["plus:road_r1"]; r1[#r1 + 1] = "roadhm1:rh1_r1_gate"; r1[#r1 + 1] = "r14:to_road_r14" end -- postgame15: AFTER E2's cell, ROAD-HM r1's R1 way-back at the number it took as a free slot, then R14 THE GLASS FLATS' mouth (quests/r14.lua)
do local r1 = M.RESERVED["plus:road_r1"]; r1[#r1 + 1] = "r15:to_road_r15" end -- cpcred1: R15 THE CRASH ROAD's mouth (quests/r15.lua), LAST on R1 (every earlier number unchanged)
do local r1 = M.RESERVED["plus:road_r1"]; r1[#r1 + 1] = "desert:to_st_f1"; r1[#r1 + 1] = "desert:to_fossil_lab" end -- fos1: the fossil tower's and the laboratory's way back (quests/fos1.lua), LAST on R1
do for road, key in pairs({ ["plus:road_r2"] = "camp1:scrub", ["plus:road_r4"] = "camp1:talus", ["plus:road_r5"] = "camp1:fern", ["plus:road_r6"] = "camp1:salt", ["plus:ice_road"] = "camp1:rime" }) do M.RESERVED[road] = M.RESERVED[road] or {}; local r = M.RESERVED[road]; r[#r + 1] = key end end -- camp1: the enemy camps' FLY / arrival entries (plus/enemycamp), at the END of their roads' lists
do local ir = M.RESERVED["plus:ice_road"]; ir[#ir + 1] = "cpaerie2:to_aerie2_hold" end -- cpaerie2: THE BOARDING TETHER's way back down from THE AERIE II (quests/cpaerie2.lua), LAST on the ice road (camp1:rime's number unchanged)
do local ir = M.RESERVED["plus:ice_road"]; ir[#ir + 1] = "cpaerie2l:to_aerie2_lab" end -- cpaerie2b: RIMEWATCH STATION's way back out (quests/cpaerie2l.lua), after the tether's (every earlier number unchanged)
do local r4 = M.RESERVED["plus:road_r4"]; r4[#r4 + 1] = "r16:to_road_r16" end -- cpmine2: R16 THE BRIGHTVEIN CUT's mouth (quests/r16.lua), LAST on R4 (after camp1:talus; every earlier number unchanged)
do M.RESERVED["plus:road_r15"] = M.RESERVED["plus:road_r15"] or {}; local r15 = M.RESERVED["plus:road_r15"]; r15[#r15 + 1] = "salv:to_salv_camp" end -- cpsalv2: SKYFALL CAMP's mouth (quests/salv.lua), the first appended entry on R15 (base + 1)
do local r1, r6 = M.RESERVED["plus:road_r1"], M.RESERVED["plus:road_r6"]; r1[#r1 + 1] = "desert:to_da_inn1"; r1[#r1 + 1] = "desert:to_da_wind1"; r6[#r6 + 1] = "desert:to_da_salt1"; r6[#r6 + 1] = "desert:to_da_ship1" end -- da1: the deep desert's four hidden places (quests/da1 .. da3.lua), LAST on R1 and R6 (every earlier number unchanged)
do local bed = M.RESERVED["plus:sea_s1_deep"]; for _, k in ipairs({ "rav1", "coral", "glow", "vill", "cargo" }) do bed[#bed + 1] = "desert:to_dp_" .. k end end -- deep1: the five deep places' ways back onto the SALTWIND SEABED (quests/dp1.lua), LAST there

M.stats = { added = 0, reserved = 0, free = 0, placeholders = 0 }

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

-- the number `key` has (or will have) on road `roadId`, without adding it (nil: not reserved)
function M.reservedIndex(road, roadId, key)
  local res = M.RESERVED[roadId]
  if not res then return nil end
  local base = road._entryBase or #(road.entries or {})
  for j, k in ipairs(res) do if k == key then return base + j end end
  return nil
end

-- add (or replace) the entry `at` = { x, y, z, f } under `key` on the loaded road room -> its number
function M.add(road, roadId, key, at)
  road.entries = road.entries or {}
  road._entryKeys = road._entryKeys or {}
  local had = road._entryKeys[key]
  if had then road.entries[had] = copy(at); return had end
  if not road._entryBase then road._entryBase = #road.entries end
  local base = road._entryBase
  local res = M.RESERVED[roadId] or {}
  local pos = M.reservedIndex(road, roadId, key)
  if pos then M.stats.reserved = M.stats.reserved + 1
  else
    pos = math.max(#road.entries, base + #res) + 1
    M.stats.free = M.stats.free + 1
  end
  -- the slots before it that nobody filled yet: a copy of entry 1 (keeps the list without holes; no door points there)
  for i = #road.entries + 1, pos - 1 do
    local ph = copy(road.entries[1] or { 0, 0, 0, 0 })
    ph._reservedFor = res[i - base]
    road.entries[i] = ph
    M.stats.placeholders = M.stats.placeholders + 1
  end
  road.entries[pos] = copy(at)
  road._entryKeys[key] = pos
  M.stats.added = M.stats.added + 1
  return pos
end

-- the key a road entry number stands for (nil: the road file's own, or unknown)
function M.keyOf(road, ix)
  for k, i in pairs(road and road._entryKeys or {}) do if i == ix then return k end end
  return nil
end

return M
