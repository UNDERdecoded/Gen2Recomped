-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128, read off the player's ROM.  Nothing here holds cartridge
-- data: every constant below is found in, and checked against, the bytes of
-- the routine that uses it.
--
--   elm128 (field.gen2RomTables)   Polished Crystal's evolution phone line.
--       ElmPhone_GetFirstMonEvolutionData farcalls GetEvolutionData with the
--       first non-egg party mon (c species, b form byte, d level):
--         bit EGG, b / jr z / ld a, n / ret            -> egg = n
--         and MASK / ld b, a / ld hl, MultipleEvolutions / ld de, n /
--         call IsInWordArray / jr nc / inc hl x k / ld a, [hl] / ret
--                                                      -> multiple rows
--         call GetEvosAttacksPointer / ld a, [hl+] / inc a / ret z
--                                                      -> 0 = no evolution
--         dec a / push af / ld a, [hl-] / ld [buf4], a / ld a, [hl+] /
--         (cp n / jr z, .get_<kind>) ...               -> the param byte to
--                                       buf4 and, per evolution kind, a name
--       Kept: egg, mask, multiple = { {species, form, answer}, ... }, buf4,
--       buf5, kinds = { [type] = "<kind>" } (the labels the jumps land on),
--       variants (VariantSpeciesAndFormTable rows) + variantBase (the
--       `ld de, n` in GetSpeciesAndFormIndexFromHL.final), and first =
--       { [pointer index] = { type, b1, b2 } }, each EvosAttacks record's
--       first evolution row (type 0 = none).
--
--   score128 (field.gen2BugContest)  ContestScore's terms that are not
--       Crystal's: Polished adds a DV bonus per DV nibble (`ld bc, n` with c
--       the bonus, `and BIT / ret nz` per nibble, six calls) and a shiny
--       bonus (`and MASK / jr z / ld a, n`).  Gold / Crystal keep the four
--       bit-1 DV term the port already had (kind = "gsc").
--
--   hram names for TX_RAM / TX_DECIMAL / TX_BCD: gen2RamName only knew WRAM,
--       so every Gold / Crystal line splicing hMoneyTemp came out as
--       {RAM:FFC3} and was refused as "not text" (the mart's price lines).
--
--   textContinues: a TX_START run's `@` hands back to the text commands
--       (DoTextUntilTerminator), so a text_pause / text_start after it is
--       more of the same line.  Gold / Crystal's first-place contest line
--       ("...winner is@" text_pause "…" <name> "who caught a" <mon>) stopped
--       at the `@`.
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

local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    local ok = true
    for k, v in ipairs(want) do
      if v ~= false and byte(x, bank, from + i + k - 1) ~= v then ok = false break end
    end
    if ok then return from + i end
  end
  return nil
end

-- the label at bank:address (a `.local` one allowed)
local function labelAt(x, bank, address)
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == bank and tonumber(loc[2]) == address then
      local kind = name:match("%.get_([%w_]+)$")
      if kind then return kind end
    end
  end
  return nil
end

-- ------------------------------------------------------------------ elm128
local function elm128(x)
  if not sym(x, "ElmPhone_GetFirstMonEvolutionData") then return nil end
  local g = sym(x, "GetEvolutionData")
  if not g then return nil end
  local b, a = g.bank, g.address
  -- bit n, b / jr z, .not_egg / ld a, EGG / ret
  local op = byte(x, b, a + 1)
  if byte(x, b, a) ~= 0xCB or not op or op < 0x40 or op > 0x7F or op % 8 ~= 0
     or byte(x, b, a + 2) ~= 0x28 or byte(x, b, a + 4) ~= 0x3E or byte(x, b, a + 6) ~= 0xC9 then
    return nil
  end
  local out = { eggBit = 2 ^ ((op - 0x40) / 8), egg = byte(x, b, a + 5) }
  -- and MASK / ld b, a / ld hl, table / ld de, n / call / jr nc, d
  local k = find(x, b, a + 7, 0x10, { 0xE6, false, 0x47, 0x21, false, false, 0x11, false, 0x00, 0xCD, false, false, 0x30, false })
  if not k then return nil end
  out.mask = byte(x, b, k + 1)
  local tbl, stride = word(x, b, k + 4), byte(x, b, k + 7)
  local p = k + 14
  local skip = 0
  while skip < 8 and byte(x, b, p) == 0x23 do skip = skip + 1 p = p + 1 end
  if byte(x, b, p) ~= 0x7E or byte(x, b, p + 1) ~= 0xC9 or skip >= stride then return nil end
  out.multiple = {}
  for i = 0, 127 do
    local r = tbl + i * stride
    local c, f = byte(x, b, r), byte(x, b, r + 1)
    if not (c and f) then return nil end
    if c == 0xFF and f == 0xFF then break end
    out.multiple[#out.multiple + 1] = { c, f, byte(x, b, r + skip) }
  end
  -- .not_multiple
  local d = byte(x, b, k + 13)
  local nm = k + 14 + (d >= 0x80 and d - 0x100 or d)
  -- call GetEvosAttacksPointer / ld a, [hl+] / inc a / ret z / dec a / push af /
  -- ld a, [hl-] / ld [buf4], a / ld a, [hl+]
  if byte(x, b, nm) ~= 0xCD or byte(x, b, nm + 3) ~= 0x2A or byte(x, b, nm + 4) ~= 0x3C
     or byte(x, b, nm + 5) ~= 0xC8 or byte(x, b, nm + 6) ~= 0x3D or byte(x, b, nm + 7) ~= 0xF5
     or byte(x, b, nm + 8) ~= 0x3A or byte(x, b, nm + 9) ~= 0xEA or byte(x, b, nm + 12) ~= 0x2A then
    return nil
  end
  out.buf4 = word(x, b, nm + 10)
  out.kinds = {}
  local q = nm + 13
  for _ = 1, 16 do
    if byte(x, b, q) ~= 0xFE or byte(x, b, q + 2) ~= 0x28 then break end
    local t = byte(x, b, q + 1)
    local dd = byte(x, b, q + 3)
    local target = q + 4 + (dd >= 0x80 and dd - 0x100 or dd)
    local kind = labelAt(x, b, target)
    if kind then
      out.kinds[t] = kind
      -- the trade / holding blocks park a byte in a second buffer
      local st = find(x, b, target, 4, { 0xEA, false, false })
      if st and (kind == "trade_item" or kind == "item_name_and_time") then out.buf5 = word(x, b, st + 1) end
    end
    q = q + 4
  end
  -- GetEvosAttacksPointer: call GetSpeciesAndFormIndex / ld hl, EvosAttacksPointers
  local gp = word(x, b, nm + 1)
  if not gp or byte(x, b, gp) ~= 0xCD or byte(x, b, gp + 3) ~= 0x21 then return nil end
  local ptrs = word(x, b, gp + 4)
  local fin = sym(x, "GetSpeciesAndFormIndexFromHL.final")
  local vt = sym(x, "VariantSpeciesAndFormTable")
  out.variants = {}
  if fin and vt then
    local f2 = find(x, fin.bank, fin.address, 0x10, { 0x19, 0xCB, 0x3C, 0xCB, 0x1D, 0x11, false, false, 0x19 })
    if not f2 then return nil end
    out.variantBase = word(x, fin.bank, f2 + 6)
    for i = 0, 255 do
      local s = byte(x, vt.bank, vt.address + i * 2)
      if not s or s == 0 then break end
      out.variants[#out.variants + 1] = { s, byte(x, vt.bank, vt.address + i * 2 + 1) }
    end
  end
  local count = (out.variantBase or 0) + #out.variants
  if count < 1 then count = 0x200 end
  out.first = {}
  for i = 0, count - 1 do
    local ptr = word(x, b, ptrs + i * 2)
    if not ptr or ptr < 0x4000 or ptr >= 0x8000 then break end
    local t = byte(x, b, ptr)
    if t == 0xFF then out.first[i + 1] = { 0 }
    else out.first[i + 1] = { t, byte(x, b, ptr + 1), byte(x, b, ptr + 2) } end
  end
  if #out.first == 0 then return nil end
  return out
end

-- ------------------------------------------------------- ContestScore terms
local function score128(x)
  local s = sym(x, "ContestScore")
  if not s then return nil end
  local b, a = s.bank, s.address
  -- ld bc, n / ld a, [dv] / call .AddDVBonus ... ; .AddDVBonus: and BIT / ret nz / ld a, b / add a, c / ld b, a / ret
  local k = find(x, b, a, 0x60, { 0x01, false, 0x00, 0xFA, false, false, 0xCD, false, false })
  if not k then return { kind = "gsc" } end
  local fn = word(x, b, k + 7)
  if byte(x, b, fn) ~= 0xE6 or byte(x, b, fn + 2) ~= 0xC0 or byte(x, b, fn + 3) ~= 0x78
     or byte(x, b, fn + 4) ~= 0x81 then
    return { kind = "gsc" }
  end
  local calls = 0
  local p = k + 3
  for _ = 1, 12 do
    if byte(x, b, p) ~= 0xFA then break end
    local q = p + 3
    if byte(x, b, q) == 0xCB and byte(x, b, q + 1) == 0x37 then q = q + 2 end -- swap a
    if byte(x, b, q) ~= 0xCD or word(x, b, q + 1) ~= fn then break end
    calls = calls + 1
    p = q + 3
  end
  local out = { kind = "nibbles", bonus = byte(x, b, k + 1), bit = byte(x, b, fn + 1), nibbles = calls }
  -- and MASK / jr z, .not_shiny / ld a, n / call .AddContestStat
  local sh = find(x, b, p, 0x20, { 0xE6, false, 0x28, false, 0x3E, false, 0xCD })
  if sh then out.shinyMask, out.shinyBonus = byte(x, b, sh + 1), byte(x, b, sh + 5) end
  return out
end

function M.bugContest(x, out)
  if type(out) ~= "table" then return end
  out.score128 = score128(x)
end

-- ------------------------------------------------------ HRAM text operands
function M.hramNames(x, names)
  if type(names) ~= "table" then return end
  for name, loc in pairs(x.symbols or {}) do
    if type(name) == "string" and name:sub(1, 1) == "h" and not name:find(".", 1, true)
       and type(loc) == "table" then
      local at = tonumber(loc[2])
      if at and at >= 0xFF80 and at <= 0xFFFE
         and (not names[at] or #name < #names[at] or (#name == #names[at] and name < names[at])) then
        names[at] = name
      end
    end
  end
end

-- ------------------------------------------- `@` inside a TX_START run
-- the command bytes after which the line carries on (text_start, text_pause,
-- the prompts, the dots, the sounds, the far / string-buffer / day forms)
local GOES_ON = { [0x00] = true, [0x05] = true, [0x06] = true, [0x07] = true, [0x0A] = true,
  [0x0B] = true, [0x0C] = true, [0x0D] = true, [0x0E] = true, [0x0F] = true, [0x10] = true,
  [0x11] = true, [0x12] = true, [0x13] = true, [0x14] = true, [0x15] = true, [0x16] = true }
function M.textContinues(nextByte)
  return GOES_ON[nextByte] == true
end

function M.register(T)
  T.readers.elm128 = elm128
end

M._elm128, M._score128 = elm128, score128
return M
