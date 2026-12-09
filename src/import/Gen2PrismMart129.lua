-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 129: PRISM'S MART LINES, FOUND THROUGH ITS OWN CODE.
--
-- Prism's mart texts carry no labels of their own: the standard counter's
-- lines are reached through GetMartDialogGroup, which is
--
--   ld a, [wMartType] / ld e, a / ld d, 0 / ld hl, <groups> / add hl, de x3 / ret
--
-- and each 3-byte group row is `dw <pointers>, db <kind>`; the pointers are
-- five text addresses (how many, the total, no money, pack full, thanks)
-- and the buy loop.  This reads row 0 (the standard mart) and decodes those
-- texts with the extractor's own decoder, under the labels Gold / Crystal
-- give the same lines, into field.gen2RomTables.mart129 -- where
-- src/ui/Gen2RomLines128.lua looks when the cartridge's text has no such
-- label.  Only a cartridge whose routine has that exact shape is read.
-- Nothing here holds cartridge data.
local M = {}

local ROLES = { "_MartHowManyText", "_MartFinalPriceText", "_MartInsufficientFundsText",
  "_MartPackFullText", "_MartThanksText" }
M.ROLES = ROLES

local function byte(x, bank, a)
  if a < 0x4000 then bank = 0 end
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end

local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and (lo + hi * 256) or nil
end

local function sym(x, name)
  local ok, s = pcall(x.symbol, x, name)
  return ok and s or nil
end

local function charmap(x)
  if x._g2m129Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2m129Charmap = ok and c or false
  end
  return x._g2m129Charmap or nil
end

local function text(x, bank, address)
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, address, charmap(x), true)
  if ok and type(s) == "string" then
    s = s:gsub("%s+$", "")
    if s ~= "" then return s end
  end
  return nil
end

-- the standard group's text pointers, or nil when the routine is not the
-- expected shape
function M.pointers(x)
  local g = sym(x, "GetMartDialogGroup")
  if not g then return nil end
  local b, a = g.bank, g.address
  -- ld a, [nn] / ld e, a / ld d, 0 / ld hl, nn / add hl, de x3
  if byte(x, b, a) ~= 0xFA or byte(x, b, a + 3) ~= 0x5F or byte(x, b, a + 4) ~= 0x16
     or byte(x, b, a + 5) ~= 0x00 or byte(x, b, a + 6) ~= 0x21
     or byte(x, b, a + 9) ~= 0x19 or byte(x, b, a + 10) ~= 0x19 or byte(x, b, a + 11) ~= 0x19 then
    return nil
  end
  local groups = word(x, b, a + 7)
  local row = groups and word(x, b, groups)
  if not row or row < 0x4000 then return nil end
  local out = {}
  for i = 1, #ROLES do
    local p = word(x, b, row + (i - 1) * 2)
    if not p or p < 0x4000 or p >= 0x8000 then return nil end
    out[i] = p
  end
  return out, b
end

local function mart129(x)
  -- a cartridge that labels its mart lines has them in its text already
  if sym(x, "_MartFinalPriceText") or sym(x, "MartFinalPriceText") then return nil end
  local ptrs, bank = M.pointers(x)
  if not ptrs then return nil end
  local out = {}
  for i, role in ipairs(ROLES) do out[role] = text(x, bank, ptrs[i]) end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.mart129 = mart129
end

M._mart129 = mart129
return M
