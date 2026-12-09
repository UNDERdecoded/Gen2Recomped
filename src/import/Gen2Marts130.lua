-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: THE BARGAIN SHOP AND THE ROOFTOP SALE, OFF THE ROM.
--
-- `pokemart MARTTYPE_BARGAIN` (2) and `pokemart MARTTYPE_ROOFTOP` (4) do not
-- read the Marts table: OpenMartDialog jumps to BargainShop / RooftopSale,
-- which load their OWN tables -- `db count` then `dbw item, price` rows --
-- with `ld b, BANK / ld de, table / call LoadMartPointer`.  RooftopSale picks
-- its second table when `bit n, [flag]` (the Hall of Fame status bit) is set.
-- BargainShop, once the buy menu closes, sets a daily engine flag when
-- anything was bought (`ld hl, wBargainShopFlags / ld a,[hl+] / or [hl] /
-- jr z / ld hl, <flags> / set n, [hl]`): the merchant is gone for the day.
-- LoadMartPointer clears wBargainShopFlags each visit, so every item sells
-- ONCE per visit.  The bargain lines are GetMartDialogGroup's row 2 (slot 0
-- is the buy loop; 1..5 = final price, no funds, pack full, thanks, sold
-- out); the rooftop row uses the standard lines.
--
-- Read off each routine's own code into field.gen2RomTables:
--   bargain130 = { items = { { index, price } }, intro, comeAgain, lines = {...},
--                  dailyFlag = { row = EngineFlags row } }
--   rooftop130 = { items = {...}, itemsHof = {...}, hofFlag = { row }, intro, comeAgain }
-- The engine-flag row is found by matching the routine's (address, bit)
-- against the cartridge's EngineFlags table, so a runtime key comes from
-- Gen2Flags.scriptFlag(row) exactly as the scripts' setflag does.  Nothing
-- here holds cartridge data.
local M = {}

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

local L3 = {}
for _, o in ipairs({ 0x01, 0x08, 0x11, 0x21, 0x31, 0xC2, 0xC3, 0xC4, 0xCA, 0xCC, 0xCD, 0xD2, 0xD4,
  0xDA, 0xDC, 0xEA, 0xFA }) do L3[o] = true end
local L2 = {}
for _, o in ipairs({ 0x06, 0x0E, 0x16, 0x1E, 0x26, 0x2E, 0x36, 0x3E, 0x18, 0x20, 0x28, 0x30, 0x38,
  0xC6, 0xCE, 0xD6, 0xDE, 0xE0, 0xE6, 0xE8, 0xEE, 0xF0, 0xF6, 0xF8, 0xFE, 0xCB }) do L2[o] = true end
local function oplen(op) return L3[op] and 3 or (L2[op] and 2 or 1) end

-- the routine's instructions up to the first ret / jp (cap 40)
local function decode(x, s)
  local out, pc = {}, s.address
  for _ = 1, 40 do
    local op = byte(x, s.bank, pc)
    if not op then break end
    local n = oplen(op)
    local ins = { op = op, pc = pc, b1 = byte(x, s.bank, pc + 1), w = n == 3 and word(x, s.bank, pc + 1) or nil }
    out[#out + 1] = ins
    pc = pc + n
    if op == 0xC9 or op == 0xC3 then break end
  end
  return out
end

local function charmap(x)
  if x._g2m130Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2m130Charmap = ok and c or false
  end
  return x._g2m130Charmap or nil
end

local function text(x, bank, address)
  if not address or address < 0x4000 or address >= 0x8000 then return nil end
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, address, charmap(x), true)
  if ok and type(s) == "string" then
    s = s:gsub("%s+$", "")
    if s ~= "" then return s end
  end
  return nil
end

-- `db count / dbw item, price ... / db -1`
local function table_(x, bank, a)
  local n = byte(x, bank, a)
  if not n or n == 0 or n > 20 then return nil end
  local out = {}
  for i = 0, n - 1 do
    local item, price = byte(x, bank, a + 1 + i * 3), word(x, bank, a + 2 + i * 3)
    if not (item and price) then return nil end
    out[#out + 1] = { index = item, price = price }
  end
  return out
end

-- the EngineFlags row whose (address, mask) is (addr, 1 << bit)
local function engineRow(x, addr, bit)
  local t = sym(x, "EngineFlags")
  if not t then return nil end
  for i = 0, 255 do
    local a, m = word(x, t.bank, t.address + i * 3), byte(x, t.bank, t.address + i * 3 + 2)
    if not (a and m) then return nil end
    if a == addr and m == 2 ^ bit then return i end
  end
  return nil
end

-- the text an `ld hl, nn` loads right before a call / jp
local function textsBeforeCalls(ins)
  local out = {}
  for i = 1, #ins - 1 do
    if ins[i].op == 0x21 and (ins[i + 1].op == 0xCD or ins[i + 1].op == 0xC3) then out[#out + 1] = ins[i].w end
  end
  return out
end

-- GetMartDialogGroup's row `mtype`: its pointers (6) and kind byte
function M.group(x, mtype)
  local g = sym(x, "GetMartDialogGroup")
  if not g then return nil end
  local b, a = g.bank, g.address
  if byte(x, b, a) ~= 0xFA or byte(x, b, a + 3) ~= 0x5F or byte(x, b, a + 4) ~= 0x16
     or byte(x, b, a + 6) ~= 0x21 or byte(x, b, a + 9) ~= 0x19 or byte(x, b, a + 11) ~= 0x19 then
    return nil
  end
  local groups = word(x, b, a + 7)
  local row = groups and word(x, b, groups + mtype * 3)
  if not row or row < 0x4000 then return nil end
  local ptrs = {}
  for i = 1, 6 do ptrs[i] = word(x, b, row + (i - 1) * 2) end
  return ptrs, byte(x, b, groups + mtype * 3 + 2), b
end

local function bargain130(x)
  local s = sym(x, "BargainShop")
  if not s then return nil end
  local ins = decode(x, s)
  local out = {}
  for i = 1, #ins - 1 do
    if ins[i].op == 0x06 and ins[i + 1].op == 0x11 and not out.items then
      out.items = table_(x, ins[i].b1, ins[i + 1].w)
    end
    -- ld hl, <flags> / set n, [hl] after the or [hl] / jr z
    if ins[i].op == 0x21 and ins[i + 1].op == 0xCB and ins[i + 1].b1 and ins[i + 1].b1 >= 0xC6
       and (ins[i + 1].b1 - 0xC6) % 8 == 0 then
      local bit = (ins[i + 1].b1 - 0xC6) / 8
      out.dailyFlag = { address = ins[i].w, bit = bit, row = engineRow(x, ins[i].w, bit) }
    end
  end
  if not out.items then return nil end
  local t = textsBeforeCalls(ins)
  out.intro = text(x, s.bank, t[1])
  out.comeAgain = text(x, s.bank, t[#t])
  local ptrs, kind, gb = M.group(x, 2)
  if ptrs then
    out.kind = kind
    out.lines = { final = text(x, gb, ptrs[2]), noMoney = text(x, gb, ptrs[3]),
      packFull = text(x, gb, ptrs[4]), thanks = text(x, gb, ptrs[5]), soldOut = text(x, gb, ptrs[6]) }
  end
  return out
end

local function rooftop130(x)
  local s = sym(x, "RooftopSale")
  if not s then return nil end
  local ins = decode(x, s)
  local out, bank = {}, nil
  for i = 1, #ins do
    local o = ins[i]
    if o.op == 0x06 then bank = o.b1 end
    if o.op == 0x11 and bank then
      local t = table_(x, bank, o.w)
      if t then
        if not out.items then out.items = t else out.itemsHof = out.itemsHof or t end
      end
    end
    if o.op == 0x21 and ins[i + 1] and ins[i + 1].op == 0xCB and ins[i + 1].b1
       and ins[i + 1].b1 >= 0x46 and ins[i + 1].b1 < 0x80 and (ins[i + 1].b1 - 0x46) % 8 == 0 then
      local bit = (ins[i + 1].b1 - 0x46) / 8
      out.hofFlag = { address = o.w, bit = bit, row = engineRow(x, o.w, bit) }
    end
  end
  if not out.items then return nil end
  local t = textsBeforeCalls(ins)
  out.intro = text(x, s.bank, t[1])
  out.comeAgain = text(x, s.bank, t[#t])
  -- the rooftop row: the standard counter's lines (how many, the total, no
  -- money, pack full, thanks; slot 6 is the buy loop)
  local ptrs, kind, gb = M.group(x, 4)
  out.kind = kind
  if ptrs then
    out.lines = { howMany = text(x, gb, ptrs[1]), final = text(x, gb, ptrs[2]), noMoney = text(x, gb, ptrs[3]),
      packFull = text(x, gb, ptrs[4]), thanks = text(x, gb, ptrs[5]) }
  end
  return out
end

function M.register(T)
  T.readers.bargain130 = bargain130
  T.readers.rooftop130 = rooftop130
end

M._bargain130, M._rooftop130 = bargain130, rooftop130
return M
