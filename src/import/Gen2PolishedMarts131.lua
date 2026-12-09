-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 131: ITS OWN MART TYPES (8, 10, 12 ...).
--
-- Polished numbers its marts its own way: OpenMartDialog's StackJumpTable
-- runs MartDialog, HerbShop, BargainShop, Pharmacist, RooftopSale, then
-- SilphMart, AdventurerMart, InformalMart, BazaarMart (8), TMMart,
-- BlueCardMart (10), BTMart, ExpCandyMart (12).  The port opened every one
-- of them as the standard BUY / SELL / QUIT counter.  Each is
--     [ld b, BANK / ld de, table / call LoadMartPointer]   its own table
--     call <reader>                                        the rows
--     call LoadStandardMenuHeader
--     ld hl, <intro> / call MartTextbox
--     call <buy menu>                                      no SELL
--     ld hl, <come again> / jp MartTextbox
-- and the buy menu's loop says what is spent (money; Buena's Blue Card
-- points, wBlueCardBalance; or money for an Exp. Candy that goes into
-- wCandyAmounts, not the bag) and how the amount is asked
-- (MartAskPurchaseQuantity by the dialog group's kind, or one only).  The
-- rows: FarReadMart uses the script's Marts row (prices from the items);
-- ReadMart `db id, dw price`; ReadBlueCardMart `db id, db points`.
--
-- field.gen2RomTables.polishedMarts131 = { [type] = { kind, rows?, rowBytes?,
--   quantity, intro, comeAgain, lines = { howMany, final, noMoney, packFull,
--   thanks }, candyNames?, candyCap? } }, for the types past the five the
-- port already runs (0-4).  Nothing here holds cartridge data.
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

local L3 = { [0x01]=1,[0x11]=1,[0x21]=1,[0x31]=1,[0xC2]=1,[0xC3]=1,[0xCA]=1,[0xD2]=1,[0xDA]=1,
  [0xC4]=1,[0xCC]=1,[0xCD]=1,[0xD4]=1,[0xDC]=1,[0xEA]=1,[0xFA]=1 }
local L2 = { [0x06]=1,[0x0E]=1,[0x16]=1,[0x1E]=1,[0x3E]=1,[0x18]=1,[0x20]=1,[0x28]=1,[0x30]=1,[0x38]=1,
  [0xE0]=1,[0xF0]=1,[0xFE]=1,[0xE6]=1,[0xCB]=1,[0xC6]=1,[0xD6]=1 }
local function len(op) if op == 0xD7 then return 4 end return L3[op] and 3 or (L2[op] and 2 or 1) end

local function decode(x, bank, a, cap)
  local out = {}
  for _ = 1, cap or 40 do
    local op = byte(x, bank, a)
    if not op then break end
    local n = len(op)
    out[#out + 1] = { op = op, pc = a, b1 = byte(x, bank, a + 1), w = n == 3 and word(x, bank, a + 1) or nil }
    a = a + n
    if op == 0xC9 or op == 0xC3 then break end
  end
  return out
end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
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

-- call GetFarByte count up to the first ret: 1 = the Marts row reader,
-- otherwise the own table's row size + 1
local function readerRowBytes(x, bank, a)
  local gfb = sym(x, "GetFarByte")
  if not gfb then return nil end
  local n = 0
  for _, o in ipairs(decode(x, bank, a, 60)) do
    if o.op == 0xCD and o.w == gfb.address then n = n + 1 end
    if o.op == 0xC9 or o.op == 0xC8 then break end
  end
  return n > 1 and (n - 1) or nil
end

-- `call BuyMenu_InitGFX / .loop: call <loop> / jr nc`
local function loopOf(x, bank, menu)
  local ins = decode(x, bank, menu, 6)
  if ins[1] and ins[1].op == 0xCD and ins[2] and ins[2].op == 0xCD then return ins[2].w end
  return nil
end

local function candyNames(x)
  local gn, np = sym(x, "GetExpCandyName"), sym(x, "GetName.NamesPointers")
  if not (gn and np) or byte(x, 0, gn.address) ~= 0x3E then return nil end
  local row = np.address + byte(x, 0, gn.address + 1)
  local bias, bank, ptr = byte(x, 0, row), byte(x, 0, row + 1), word(x, 0, row + 2)
  if not (bias and bank and ptr) then return nil end
  local names, p = {}, ptr
  local okC = pcall(x.gen2PolishedText, x, bank, p, 0)
  if not okC then return nil end
  -- GetNthString((id + bias) & $FF): the strings run back to back, "@"-ended
  local list = {}
  for i = 0, 15 do
    local okT, chars, after = pcall(x.gen2PolishedText, x, bank, p, 0)
    if not (okT and type(after) == "number") then break end
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    list[i] = okG and type(s) == "string" and s or nil
    p = after + 1
  end
  for id = 1, 15 do
    local s = list[(id + bias) % 256]
    if s and s ~= "" then names[id] = s end
  end
  return next(names) and names or nil
end

local function martType(x, b, at, t)
  local ins = decode(x, b, at, 24)
  local spec = {}
  local lmp, lsmh, mtb = sym(x, "LoadMartPointer"), sym(x, "LoadStandardMenuHeader"), sym(x, "MartTextbox")
  if not (lmp and lsmh and mtb) then return nil end
  local reader, menu, bank
  local sawHeader = false
  local texts = {}
  for i, o in ipairs(ins) do
    if o.op == 0x06 then bank = o.b1 end
    if o.op == 0x11 and ins[i + 1] and ins[i + 1].op == 0xCD and ins[i + 1].w == lmp.address then
      spec.table = { bank = bank, address = o.w }
    end
    if o.op == 0xCD and o.w == lsmh.address then sawHeader = true end
    if o.op == 0xCD and not sawHeader and o.w ~= lmp.address then reader = o.w end
    if o.op == 0x21 and ins[i + 1] and (ins[i + 1].op == 0xCD or ins[i + 1].op == 0xC3) and ins[i + 1].w == mtb.address then
      texts[#texts + 1] = o.w
    end
    if o.op == 0xCD and sawHeader and o.w ~= mtb.address and #texts == 1 then menu = o.w end
  end
  if not (reader and menu and #texts == 2) then return nil end
  spec.intro, spec.comeAgain = text(x, b, texts[1]), text(x, b, texts[2])
  spec.rowBytes = readerRowBytes(x, b, reader)
  if spec.rowBytes and spec.table then
    local tb, ta = spec.table.bank, spec.table.address
    local n = byte(x, tb, ta)
    spec.rows = {}
    for i = 0, (n or 0) - 1 do
      local q = ta + 1 + i * spec.rowBytes
      local id = byte(x, tb, q)
      local price = spec.rowBytes == 3 and word(x, tb, q + 1) or byte(x, tb, q + 1)
      if not (id and price) or id == 0xFF then break end
      spec.rows[#spec.rows + 1] = { index = id, price = price }
    end
  elseif spec.rowBytes then
    return nil
  end
  spec.table = nil
  -- the loop: what it spends, how it asks
  local loop = loopOf(x, b, menu)
  if not loop then return nil end
  local ask, confirm = sym(x, "MartAskPurchaseQuantity"), sym(x, "MartConfirmPurchase")
  local bc, ca, take = sym(x, "wBlueCardBalance"), sym(x, "wCandyAmounts"), sym(x, "TakeMoney")
  spec.kind, spec.quantity = "money", "one"
  local asks = false
  for _, o in ipairs(decode(x, b, loop, 40)) do
    if o.op == 0xCD and ask and o.w == ask.address then asks = true end
    if (o.op == 0xFA or o.op == 0xEA) and bc and o.w == bc.address then spec.kind = "points" end
    if o.op == 0xCD and ca and o.w then
      -- a routine whose first load is wCandyAmounts: the candy jar
      local first = decode(x, b, o.w, 2)[1]
      if first and first.op == 0x21 and first.w == ca.address then
        spec.kind = "candy"
        for _, q in ipairs(decode(x, b, o.w, 16)) do
          if q.op == 0xFE then spec.candyCap = q.b1 - 1 break end
        end
      end
    end
  end
  -- the dialog group: lines, and the ask's kind (0 standard, 1 one, 2 rooftop)
  local G = require("src.import.Gen2Marts130")
  local ptrs, gkind, gb = G.group(x, t)
  if ptrs then
    spec.lines = { howMany = text(x, gb, ptrs[1]), final = text(x, gb, ptrs[2]), noMoney = text(x, gb, ptrs[3]),
      packFull = text(x, gb, ptrs[4]), thanks = text(x, gb, ptrs[5]) }
    if asks then spec.quantity = (gkind == 1) and "one" or "qty" end
    spec.groupKind = gkind
  end
  if spec.kind == "candy" then
    local all = candyNames(x) or {}
    spec.candyNames = {}
    for _, r in ipairs(spec.rows or {}) do spec.candyNames[r.index] = all[r.index] end
  end
  return spec
end

local function polishedMarts131(x)
  if x.version ~= "polishedcrystal" then return nil end
  local d = sym(x, "OpenMartDialog.dialogs")
  if not d then return nil end
  local out = {}
  for t = 5, 15 do
    local p = word(x, d.bank, d.address + t * 2)
    if not p or p < 0x4000 or p >= 0x8000 then break end
    local ok, spec = pcall(martType, x, d.bank, p, t)
    if ok and spec then
      local okN, name = pcall(x.gen2AsmName, x, d.bank, p)
      spec.label = okN and name or nil
      out[t] = spec
    end
  end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.polishedMarts131 = polishedMarts131
end

M._polishedMarts131 = polishedMarts131
return M
