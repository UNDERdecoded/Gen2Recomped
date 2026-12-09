-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 124: WHICH STATUS A HEALER CURES, BY THE CARTRIDGE.
--
-- ItemEffects' STATUS_HEAL is a hand-typed list keyed by Gen 1 / Gen 2 item
-- names.  GetItemHealingAction says it per cartridge
-- (field.gen2RomTables.cures124, src/import/Gen2Parity124.lua): Gold /
-- Silver / Crystal / Prism read a status mask off their StatusHealingActions
-- rows, Polished Crystal off the item's own param.  The mask is the party
-- struct's status byte -- sleep counter bits 0-2, then poison, burn, freeze,
-- paralysis (the same layout the Gen 2 save codecs decode) -- and the all-
-- ones mask is the heal-everything row, which also clears confusion.
-- Nothing here holds cartridge data.
local M = {}

-- the status byte's layout (engine: the save codecs read the same bits)
local BITS = { { 7, "SLP" }, { 8, "PSN" }, { 16, "BRN" }, { 32, "FRZ" }, { 64, "PAR" } }

local function tables(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local c = type(t) == "table" and t.cures124
  return type(c) == "table" and c or nil
end

local function bitAnd(a, b)
  local r, p = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + p end
    a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
  end
  return r
end

-- the ROM's mask for this item, or nil (not a status healer / no import)
function M.mask(data, def)
  if not require("src.core.GameVersion").isGen2() then return nil end
  local C = tables(data)
  local n = def and tonumber(def.index)
  if not (C and n) then return nil end
  if C.mode == "table" then
    local m = C.masks and (C.masks[n] or C.masks[tostring(n)])
    return tonumber(m)
  end
  if C.mode == "param" then
    for _, v in ipairs(C.items or {}) do
      if tonumber(v) == n then return tonumber(def.heldParam) end
    end
  end
  return nil
end

-- (statuses it cures as a set, clears confusion) or nil
function M.cures(data, def)
  local m = M.mask(data, def)
  if not m then return nil end
  local set = {}
  for _, b in ipairs(BITS) do
    if bitAnd(m, b[1]) ~= 0 then set[b[2]] = true end
  end
  return set, m == 0xFF
end

return M
