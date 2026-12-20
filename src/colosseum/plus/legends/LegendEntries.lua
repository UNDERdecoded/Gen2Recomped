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
  },
  ["plus:road_r3"] = {
    "i6:to_i6_yard",            -- LEGENDS r10 (I6's relay-station service road): base + 1 (no appended R3 entry before it)
    "lq14k:to_lq14_yard",       -- deoxys1 (LQ14's STARFALL RANGE service road): base + 2
  },
  ["plus:road_r4"] = {
    "i7:to_i7_platform",        -- LEGENDS r11 (I7's freight-platform turn-off): base + 1 (no appended R4 entry before it)
  },
  ["plus:sea_s1_deep"] = {
    "kyogre1:to_lq05_shelf",    -- kyogre1 (LQ05's DROP-OFF in the GULL TRENCH, the way back up from the deep): base + 1
  },
}
pcall(function() require("src.colosseum.plus.postgame.CellKit").reserve(M.RESERVED) end) -- postgame1: E2's road cells' way-back entries, at the END of their roads' lists (postgame/CellKit)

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
