-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEX round 2: WHAT BREEDING NEEDS FROM THE PLAYER'S DISC (an import piece).
--
-- Colosseum has no Day-Care, but its species rows still carry every breeding column of the GBA
-- games' base-stats rows. Found by shape on the USA disc (the DEX r2 kit, colosseum/dex2/research),
-- offsets relative to ColosseumParty.findSpecies' row anchor (the row's name id, as PlusImport):
--   * -0x01      u8   the EGG CYCLES (Bulbasaur 20, Pikachu 10, Magikarp 5, Mewtwo 120, Eevee 35)
--   * -0x16      u8   the gender ratio (Round41Import; 0 male only, 254 female only, 255 none)
--   * +0x16      u16  the row's own species index (PlusImport's INDEX_COL)
--   * +0x1C..    the TM / HM compatibility: 58 bytes (TM01..TM50, HM01..HM08), 1 = can learn
--                (the row's types sit at +0x18 / +0x19, its abilities at +0x1A / +0x1B)
--   * +0x56/+0x57 the two EGG GROUPS (Gen 3 numbers: 1 Monster .. 13 Ditto, 15 no eggs)
--   * +0x58/+0x5A u16 the two wild held items
--   * +0x5C      8 x u16 the EGG MOVES (0 = none; Bulbasaur: Light Screen, Skull Bash, Safeguard,
--                Charm, Petal Dance, Magical Leaf, GrassWhistle, Curse)
--   (+0x6C the six base stats: ColosseumParty's STATS_FROM_NAME)
-- start.dol: the TM / HM move table - 58 rows of 8 bytes (byte +0 = 1 for an HM, u16 move at +6),
-- found by its first three rows' moves (the GBA games' TM01..TM03) and checked (58 moves in range,
-- the last eight flagged). Colosseum's items have no HM rows; the table still lists the eight.
-- Written: data/generated/colosseum_dex2.lua = { version, eggCycles = { [sp] = n }, eggGroups =
--   { [sp] = { g1, g2 } }, eggMoves = { [sp] = { move, ... } }, items = { [sp] = { i1, i2 } },
--   gender = { [sp] = ratio }, tm = { [sp] = "0101..." (58 chars) }, tmMoves = { move x 58 }, count }
-- Hooked by one "-- dex2" line in FieldImport (beside PlusImport). A cache imported before that
-- line has no file: plus/daycare/DayCareData falls back (section 6: same line or Ditto, 20 cycles,
-- no egg / TM moves) and says so. Offsets are format constants; no disc bytes are in the repo.

local M = {}
M.PATH = "data/generated/colosseum_dex2.lua"
M.VERSION = 1
M.INDEX_COL = 0x16
M.COLS = { cycles = -0x01, gender = -0x16, tm = 0x1C, tmCount = 58, groups = 0x56, items = 0x58, eggMoves = 0x5C, eggMoveCount = 8 }
M.MAX_SPECIES = 450
M.TM_ROW = 8
M.TM_SIGNATURE = { 264, 337, 352 } -- the first three TM moves (row +2): only a search key

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); return (a or 0) * 256 + (b or 0) end

-- pure: the species columns from common_rel's bytes (rel) given the anchor info { first, stride }
function M.speciesCols(rel, info)
  local out = { eggCycles = {}, eggGroups = {}, eggMoves = {}, items = {}, gender = {}, tm = {} }
  local n = 0
  if type(rel) ~= "string" or not (info and info.first and info.stride) then return out, 0 end
  local C = M.COLS
  for i = 1, M.MAX_SPECIES do
    local row = info.first + (i - 1) * info.stride
    if row + info.stride > #rel or row + C.gender < 0 then break end
    if u16(rel, row + M.INDEX_COL) == i then
      out.eggCycles[i] = byte(rel, row + C.cycles + 1)
      out.gender[i] = byte(rel, row + C.gender + 1)
      out.eggGroups[i] = { byte(rel, row + C.groups + 1), byte(rel, row + C.groups + 2) }
      out.items[i] = { u16(rel, row + C.items), u16(rel, row + C.items + 2) }
      local em = {}
      for k = 0, C.eggMoveCount - 1 do
        local mv = u16(rel, row + C.eggMoves + 2 * k)
        if mv > 0 and mv < 0x400 then em[#em + 1] = mv end
      end
      if #em > 0 then out.eggMoves[i] = em end
      local bits = {}
      for k = 0, C.tmCount - 1 do bits[#bits + 1] = byte(rel, row + C.tm + k + 1) == 1 and "1" or "0" end
      out.tm[i] = table.concat(bits)
      n = n + 1
    end
  end
  return out, n
end

-- pure: start.dol's TM / HM move table -> { move x 58 } (nil when not found)
function M.tmMoves(dol)
  if type(dol) ~= "string" then return nil end
  local S = M.TM_SIGNATURE
  local key = string.char(math.floor(S[1] / 256), S[1] % 256)
  local p = 1
  while true do
    local s = dol:find(key, p, true)
    if not s then return nil end
    local o = s - 1 - 6 -- the row's start (move at +6)
    if o >= 0 and u16(dol, o + 6 + M.TM_ROW) == S[2] and u16(dol, o + 6 + 2 * M.TM_ROW) == S[3] then
      local list, ok = {}, true
      for k = 0, 57 do
        local mv = u16(dol, o + k * M.TM_ROW + 6)
        local hm = byte(dol, o + k * M.TM_ROW + 1)
        if mv < 1 or mv > 0x200 or (k >= 50) ~= (hm == 1) then ok = false; break end
        list[#list + 1] = mv
      end
      if ok then return list end
    end
    p = s + 1
  end
end

function M.build(rel, dol)
  local okP, _, info = pcall(require("src.colosseum.ColosseumParty").findSpecies, rel)
  local cols, n = M.speciesCols(rel, okP and type(info) == "table" and info or nil)
  cols.version, cols.count = M.VERSION, n
  cols.tmMoves = M.tmMoves(dol)
  return cols
end

-- at import (FieldImport): imp.commonRel is the disc's common_rel
function M.write(imp, dol)
  local doc = M.build(imp.commonRel, dol)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.dex2Species = doc.count end
  return doc
end

-- run time: the cache's doc (nil on a cache imported before DEX round 2)
local cacheDoc = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  local d = cacheDoc[cache]
  if d == nil then
    local ok, v = pcall(cache.loadLua, cache, M.PATH)
    d = ok and type(v) == "table" and v or false
    cacheDoc[cache] = d
  end
  return d or nil
end

return M
