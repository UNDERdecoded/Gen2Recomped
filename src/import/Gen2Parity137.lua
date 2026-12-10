-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 137, read off the player's ROM.
--
-- POLISHED (field.gen2RomTables.polished137)
--   candy      CandyJar_MonSelected.CandyMenu (MenuHeader flags / y1 / x1 /
--              y2 / x2, its MenuData's rows and spacing), the scrolling menu's
--              own placement (ScrollingMenu_UpdateDisplay `ld bc, n / jr z /
--              ld c, m` first-row step and `ld bc, n / add hl, bc` row step,
--              InitScrollingMenu's `dec a` border one cell outside the
--              coords), .DisplayCandyAmount's `ld bc, n / add hl, bc / ld a, ch
--              / ld [hl+], a / ld bc, fmt`, .DisplayCandyDesc's `ld hl, coord`;
--              SelectCandyQuantity's MenuHeader, `ld bc, fmt` and
--              BuySellToss_UpdateQuantityDisplay's `ld de, n / add hl, de / ld
--              a, ch`; UseItem_SelectMon_Loop's `ld a, [buf] / and a / jr z` and
--              `ld a, [mode] / and a / jr nz` (the party menu reopens while the
--              quantity buffer is set, out of battle)
--   statDiff   PrintStatDifferences: the digit widths (`ld d, n` / `cp n`),
--              .PrintStatNames' `ld hl, coord / dec hl` box and `ld bc, rc /
--              add a, c` size, the names' `ld hl, coord` and string, .Print-
--              StatDisplay's `ld bc, n / add hl, bc` value column, .PrintStat's
--              `ld bc, fmt` / `inc hl` x3 / `ld a, ch`, and .PrintStats' calls
--              and `ld bc, n / add hl, bc` jumps (the row each stat lands on)
--   mart       MenuDataHeader_Buy (and the Blue Card / Exp. Candy / TM ones):
--              coords, rows, spacing, flags; MartMenu_PrintBCDPrices' and the
--              Blue Card's `ld bc, n / add hl, bc`; BuyMenu_InitGFX's
--              `ld hl, coord / ld bc, size / call Textbox` and the left
--              column's `ld hl, coord / ... ld bc, skip`;
--              UpdateItemDescriptionAndBagQuantity's coords, BagString, its
--              PrintNum format and "x" glyph, the description box and line
-- PRISM (field.gen2RomTables.prism137)
--   guard      BattleMenu_Guard `ld hl, v / set k, [hl]`; LoadBattleMenu's
--              `ld a, [f] / bit n, a` and PokemonOnlyModeBattleMenuHeader (box,
--              spacing, labels); CheckPlayerTurn's `ld hl, v / bit k, [hl] / ret
--              z / ld hl, text`; BattleCommand_DamageVariation's `bit k, a /
--              ret z / ld a, [crit] / and a / ret nz / ld hl, e / dec [hl]`;
--              DetermineMoveOrder's `ld a, [v] / bit k, a / jr nz`
--   badges     DoBadgeTypeBoosts: the three badge bytes, the type row (to $FF),
--              `add a, n` and the two `dec [hl]`
--   confusion  HitSelfInConfusion's power `ld [hl], n`, HitConfusion's `ld a,
--              n / ld [pct], a`
-- Nothing here holds cartridge data; opcode values are the SM83 ISA, `rst
-- $10` / `rst $08` the hacks' own farcall shapes.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function find(x, bank, a, span, pat)
  for p = a, a + span - 1 do
    local caps, ok = {}, true
    for i, v in ipairs(pat) do
      local b = byte(x, bank, p + i - 1)
      if b == nil then ok = false break end
      if v == false then caps[#caps + 1] = b
      elseif b ~= v then ok = false break end
    end
    if ok then return p, caps end
  end
  return nil
end
M._find = find

local function w(c, i) return c[i] + c[i + 1] * 256 end
local function lohi(v) return v % 256, math.floor(v / 256) end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function glyph(x, c)
  local ok, g = pcall(x.textGlyph, x, charmap(x), c)
  if ok and type(g) == "string" and not g:find("^{BYTE") then return g end
  -- Polished's charmap names $DB only as a tile ("x", the multiply sign the
  -- quantity boxes print): the port's Gen 2 font spells it "x", as the PACK does
  if c == 0xDB then return "x" end
  return nil
end

-- an "@"-ended PlaceString string (Polished's n-grams resolved)
local function str(x, bank, a)
  if x.version == "polishedcrystal" and x.gen2PolishedText then
    local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
    if okT and type(chars) == "table" then
      local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
      if okG and type(s) == "string" then return s end
    end
    return nil
  end
  local out = {}
  for i = 0, 40 do
    local c = byte(x, bank, a + i)
    if not c or c == 0x50 then break end
    out[#out + 1] = glyph(x, c) or "?"
  end
  return table.concat(out)
end

local function cellOf(x, addr)
  local tm = sym(x, "wTilemap", "wTileMap")
  if not (tm and addr) then return nil end
  local d = addr - tm.address
  if d < 0 or d >= 360 then return nil end
  return { x = d % 20, y = math.floor(d / 20) }
end

-- MenuHeader: flags, y1, x1, y2, x2, dw MenuData; MenuData: flags, rows,
-- spacing (the scrolling menu's)
local function menuHeader(x, bank, a)
  local f, y1, x1, y2, x2 = byte(x, bank, a), byte(x, bank, a + 1), byte(x, bank, a + 2),
    byte(x, bank, a + 3), byte(x, bank, a + 4)
  local md = word(x, bank, a + 5)
  if not (f and y1 and x1 and y2 and x2 and md) then return nil end
  return { flags = f, y1 = y1, x1 = x1, y2 = y2, x2 = x2,
    mdFlags = byte(x, bank, md), rows = byte(x, bank, md + 1), spacing = byte(x, bank, md + 2),
    fn3 = { bank = byte(x, bank, md + 13), addr = word(x, bank, md + 14) } }
end

-- ScrollingMenu_UpdateDisplay: `ld bc, n / jr z, +2 / ld c, m` (the first
-- row from the box's corner; m when the menu flag's bit 7 is set) and the
-- `ld bc, n / add hl, bc` between rows; ScrollingMenu_InitFlags' `inc a` on
-- the top coord (the cursor's first row) and the cursor column = x1
local function scrolling(x)
  local u = sym(x, "ScrollingMenu_UpdateDisplay")
  if not u then return nil end
  local p, c = find(x, u.bank, u.address, 0x50, { 0x01, false, false, 0x28, 0x02, 0x0E, false })
  local p2, c2 = find(x, u.bank, u.address, 0x80, { 0xE5, 0xCD, false, false, 0xE1, 0x01, false, false, 0x09 })
  if not (p and p2) then return nil end
  local out = { first = w(c, 1), firstFlag7 = c[3], step = w(c2, 3) }
  -- InitScrollingMenu: `ld a, [top] / dec a` ... `ld a, [left] / dec a`:
  -- the Textbox border sits one cell outside the coords
  local ism = sym(x, "InitScrollingMenu")
  if ism and byte(x, ism.bank, ism.address) == 0xFA and byte(x, ism.bank, ism.address + 3) == 0x3D then
    out.border = 1
  end
  return out
end

-- ------------------------------------------------------------ candy menu
local function candy(x)
  local cm = sym(x, "CandyJar_MonSelected.CandyMenu")
  if not cm then return nil end
  local out = { menu = menuHeader(x, cm.bank, cm.address), scroll = scrolling(x) }
  if not (out.menu and out.scroll) then return nil end
  local da = sym(x, "CandyJar_MonSelected.DisplayCandyAmount")
  if da then
    local p, c = find(x, da.bank, da.address, 24, { 0x01, false, false, 0x09, 0x3E, false, 0x22, 0x01, false, false })
    if p then out.amount = { step = w(c, 1), glyph = glyph(x, c[3]), bytes = c[5] % 32, digits = c[4] % 32, flags = c[5] - c[5] % 32 } end
  end
  local dd = sym(x, "CandyJar_MonSelected.DisplayCandyDesc")
  if dd then
    local p, c = find(x, dd.bank, dd.address, 4, { 0x21, false, false, 0x11 })
    if p then out.desc = cellOf(x, w(c, 1)) end
  end
  -- SelectCandyQuantity: its header, `ld bc, fmt / call BuySellToss_UpdateQuantityDisplay`
  local sq, sqh = sym(x, "SelectCandyQuantity"), sym(x, "SelectCandyQuantity.MenuHeader")
  local up = sym(x, "BuySellToss_UpdateQuantityDisplay")
  if sq and sqh and up then
    local ul, uh = lohi(up.address)
    local p, c = find(x, sq.bank, sq.address, 24, { 0x01, false, false, 0xCD, ul, uh })
    local p2, c2 = find(x, up.bank, up.address, 16, { 0x11, false, false, 0x19, 0x3E, false })
    local y1, x1, y2, x2 = byte(x, sqh.bank, sqh.address + 1), byte(x, sqh.bank, sqh.address + 2),
      byte(x, sqh.bank, sqh.address + 3), byte(x, sqh.bank, sqh.address + 4)
    if p and p2 and y1 then
      local inner = w(c2, 1)
      out.quantity = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, digits = c[1] % 32, zeros = c[2] >= 0x80,
        dx = inner % 20, dy = math.floor(inner / 20), glyph = glyph(x, c2[3]) }
    end
  end
  -- UseItem_SelectMon_Loop.loop: `ld a, [buf] / and a / jr z, .done / ld a, [mode] / and a / jr nz, .done`
  local lp = sym(x, "UseItem_SelectMon_Loop.loop")
  if lp and find(x, lp.bank, lp.address, 1, { 0xFA, false, false, 0xA7, 0x28, false, 0xFA, false, false, 0xA7, 0x20 }) then
    out.loop = { whileBuffer = true, notInBattle = true }
  end
  return out
end

-- ------------------------------------------------- PrintStatDifferences
local function statDiff(x)
  local s = sym(x, "PrintStatDifferences")
  local names = sym(x, "PrintStatDifferences.PrintStatNames")
  local disp = sym(x, "PrintStatDifferences.PrintStatDisplay")
  local one = sym(x, "PrintStatDifferences.PrintStat")
  local stats = sym(x, "PrintStatDifferences.PrintStats")
  local tb = sym(x, "Textbox", "TextBox")
  if not (s and names and disp and one and stats and tb) then return nil end
  local out = {}
  -- the widths: `ld d, n` then `cp 100 / jr nc / dec d / cp 10 / jr nc / dec d`
  local p, c = find(x, s.bank, s.address, 0x40, { 0x16, false, 0x20, false, 0xFE, false, 0x30, false, 0x15, 0xFE, false })
  if not p then return nil end
  out.width = { max = c[1], hundred = c[3], ten = c[5] }
  -- `ld bc, $01nn`: the narrowest width
  local p0, c0 = find(x, s.bank, s.address, 0x20, { 0x01, false, false, 0xCD })
  out.width.min = p0 and c0[2] or 1
  -- `set k, a / ld [wTextboxFlags], a`: single-spaced lines
  if find(x, s.bank, s.address, 12, { 0xCB, 0xD7 }) then out.single = true end
  -- the box: `ld hl, coord / dec hl / dec a / jr nz` then `ld bc, rc / add a, c / ld c, a / call Textbox`
  local tl, th = lohi(tb.address)
  local p1, c1 = find(x, names.bank, names.address, 8, { 0x21, false, false, 0x2B, 0x3D, 0x20 })
  local p2, c2 = find(x, names.bank, names.address, 20, { 0x01, false, false, 0x81, 0x4F, 0xCD, tl, th })
  local p3, c3 = find(x, names.bank, (p2 or names.address), 24, { 0x21, false, false, 0x2B, 0x3D, 0x20 })
  local p4, c4 = find(x, names.bank, names.address, 40, { 0x11, false, false })
  if not (p1 and p2 and p3 and p4) then return nil end
  out.box = cellOf(x, w(c1, 1))
  out.box.rows, out.box.cols = c2[2], c2[1]
  out.names = cellOf(x, w(c3, 1))
  local ns = str(x, names.bank, w(c4, 1))
  if ns then
    out.labels = {}
    for line in (ns .. "\n"):gmatch("([^\n]*)\n") do
      line = line:gsub("^%s+", ""):gsub("%s+$", "")
      -- six stats; the decoder runs on past the string's own end
      if line ~= "" and #out.labels < 6 then out.labels[#out.labels + 1] = line end
    end
  end
  -- the value column: `ld bc, n / add hl, bc` in .PrintStatDisplay
  local p5, c5 = find(x, disp.bank, disp.address, 10, { 0x01, false, false, 0x09 })
  if not p5 then return nil end
  out.valueCol = w(c5, 1)
  -- .PrintStat: `ld bc, fmt / push af / call PrintNum`, `inc hl` x3, `ld a, ch`
  local p6, c6 = find(x, one.bank, one.address, 10, { 0x01, false, false, 0xF5 })
  local p7, c7 = find(x, one.bank, one.address, 30, { 0x23, 0x23, 0x23, 0x3E, false })
  if not (p6 and p7) then return nil end
  out.value = { digits = c6[1] % 32 }
  out.plus = { col = 3, glyph = glyph(x, c7[1]) }
  -- .PrintStats: the row each stat (memory order) lands on
  local rows, row = {}, 0
  local a = stats.address
  for _ = 1, 16 do
    local op = byte(x, stats.bank, a)
    if a == one.address then
      -- falling through into .PrintStat is the last stat
      rows[#rows + 1] = row
      break
    elseif op == 0xCD and word(x, stats.bank, a + 1) == one.address then
      rows[#rows + 1] = row
      row = row + 1
      a = a + 3
      if #rows == 6 then break end
    elseif op == 0xC5 or op == 0xC1 or op == 0x09 then a = a + 1
    elseif op == 0x01 then
      local n = word(x, stats.bank, a + 1)
      if n >= 0x8000 then n = n - 0x10000 end
      row = row + math.floor(n / 20)
      a = a + 3
    elseif op == 0xC3 and word(x, stats.bank, a + 1) == one.address then
      rows[#rows + 1] = row
      break
    else
      break
    end
  end
  if #rows ~= 6 then return nil end
  out.rows = rows
  return out
end

-- ------------------------------------------------------------ mart screen
local function mart(x)
  local buy = sym(x, "MenuDataHeader_Buy")
  if not buy then return nil end
  local out = { headers = {}, scroll = scrolling(x) }
  for _, k in ipairs({ { "money", "MenuDataHeader_Buy" }, { "points", "BlueCardMenuDataHeader_Buy" },
                       { "candy", "MenuDataHeader_ExpCandyBuy" }, { "tm", "TMMenuDataHeader_Buy" } }) do
    local h = sym(x, k[2])
    if h then out.headers[k[1]] = menuHeader(x, h.bank, h.address) end
  end
  if not (out.headers.money and out.scroll) then return nil end
  -- the price: `ld bc, n / add hl, bc / ld c, flags / jp PrintBCDNumber`
  local pr = sym(x, "MartMenu_PrintBCDPrices")
  if pr then
    local p, c = find(x, pr.bank, pr.address, 24, { 0x01, false, false, 0x09, 0x0E, false })
    if p then out.price, out.priceFlags = w(c, 1), c[3] end
  end
  -- BuyMenu_InitGFX: the top-left box and the left column
  local gfx, tbx = sym(x, "BuyMenu_InitGFX"), sym(x, "Textbox", "TextBox")
  if gfx and tbx then
    local tl, th = lohi(tbx.address)
    local p, c = find(x, gfx.bank, gfx.address, 0x40, { 0x21, false, false, 0x01, false, false, 0xCD, tl, th })
    if p then
      local at = cellOf(x, w(c, 1))
      if at then out.bagBox = { x = at.x, y = at.y, w = c[3] + 2, h = c[4] + 2 } end
      local p2, c2 = find(x, gfx.bank, p + 9, 12, { 0x21, false, false, 0x11, false, false, 0x01, false, false })
      if p2 then
        local col = cellOf(x, w(c2, 1))
        if col then out.leftColumn = { x = col.x, y = col.y, w = 20 - w(c2, 5) } end
      end
    end
  end
  -- UpdateItemDescriptionAndBagQuantity
  local u = sym(x, "UpdateItemDescriptionAndBagQuantity")
  local bs = sym(x, "BagString")
  if u then
    local p, c = find(x, u.bank, u.address, 0x20, { 0x21, false, false, 0x11, false, false })
    if p then
      out.bag = cellOf(x, w(c, 1))
      out.bagLabel = str(x, u.bank, w(c, 3)) or (bs and str(x, bs.bank, bs.address))
    end
    local p2, c2 = find(x, u.bank, u.address, 0x30, { 0x21, false, false, 0xE5, 0x11, false, false, 0x01, false, false })
    if p2 then
      out.count = cellOf(x, w(c2, 1))
      if out.count then out.count.digits, out.count.bytes = c2[5] % 32, c2[6] end
    end
    local p3, c3 = find(x, u.bank, u.address, 0x40, { 0x36, false })
    if p3 then out.countGlyph = glyph(x, c3[1]) end
    local tl, th = lohi((tbx and tbx.address) or 0)
    local p4, c4 = find(x, u.bank, u.address, 0x50, { 0x21, false, false, 0x01, false, false, 0xCD, tl, th })
    if p4 then
      local at = cellOf(x, w(c4, 1))
      if at then out.descBox = { x = at.x, y = at.y, w = c4[3] + 2, h = c4[4] + 2 } end
    end
    local p5, c5 = find(x, u.bank, u.address, 0x60, { 0x11, false, false, 0xD7 })
    if p5 then out.desc = cellOf(x, w(c5, 1)) end
  end
  return out
end

local function polished137(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  for k, f in pairs({ candy = candy, statDiff = statDiff, mart = mart }) do
    local ok, v = pcall(f, x)
    if ok and v then out[k] = v end
  end
  return next(out) and out or nil
end

-- ------------------------------------------------------------- Prism
local function guard(x)
  local bg, cpt = sym(x, "BattleMenu_Guard"), sym(x, "CheckPlayerTurn")
  local dv, dmo = sym(x, "BattleCommand_DamageVariation"), sym(x, "DetermineMoveOrder")
  if not (bg and cpt and dv and dmo) then return nil end
  -- `ld hl, v / set k, [hl]`
  local p, c = find(x, bg.bank, bg.address, 1, { 0x21, false, false, 0xCB, false })
  if not (p and c[3] >= 0xC6 and c[3] % 8 == 6) then return nil end
  local v, bit = w(c, 1), math.floor((c[3] - 0xC6) / 8)
  local vl, vh = lohi(v)
  local out = { var = v, bit = bit }
  -- CheckPlayerTurn: `ld hl, v / bit k, [hl] / ret z / ld hl, text`
  local p2, c2 = find(x, cpt.bank, cpt.address, 0x200, { 0x21, vl, vh, 0xCB, 0x46 + bit * 8, 0xC8, 0x21, false, false })
  if p2 then
    out.textAddr = w(c2, 1)
    out.line = H.battleText(x, out.textAddr)
  end
  -- DamageVariation: `ld a, [v] / bit k, a / ret z / ld a, [crit] / and a / ret nz / ld hl, e / dec [hl]`
  local p3, c3 = find(x, dv.bank, dv.address, 24, { 0xFA, vl, vh, 0xCB, 0x47 + bit * 8, 0xC8, 0xFA, false, false, 0xA7, 0xC0, 0x21, false, false, 0x35 })
  if p3 then out.halves = { crit = w(c3, 1), exp = w(c3, 3) } end
  -- DetermineMoveOrder: `ld a, [v] / bit k, a / jr nz` (the guard moves first)
  if find(x, dmo.bank, dmo.address, 0x80, { 0xFA, vl, vh, 0xCB, 0x47 + bit * 8, 0x20 }) then out.first = true end
  -- LoadBattleMenu: `ld a, [f] / bit n, a / ld hl, normal / jr z / ld hl, pokeonly`
  local lb, ph = sym(x, "LoadBattleMenu"), sym(x, "PokemonOnlyModeBattleMenuHeader")
  if lb and ph then
    local p4, c4 = find(x, lb.bank, lb.address, 4, { 0xFA, false, false, 0xCB, false })
    if p4 and c4[3] >= 0x47 and c4[3] < 0x80 and c4[3] % 8 == 7 then
      out.modeFlag = { addr = w(c4, 1), bit = math.floor((c4[3] - 0x47) / 8) }
    end
    local m = { y1 = byte(x, ph.bank, ph.address + 1), x1 = byte(x, ph.bank, ph.address + 2),
      y2 = byte(x, ph.bank, ph.address + 3), x2 = byte(x, ph.bank, ph.address + 4) }
    local md = word(x, ph.bank, ph.address + 5)
    if md then
      m.spacing = byte(x, ph.bank, md + 2)
      -- `dba strings` after the 2D menu's flags / dims / spacing; four "@" strings
      local sa = word(x, ph.bank, md + 4)
      if sa then
        m.labels = {}
        local a = sa
        for i = 1, 4 do
          local s = str(x, ph.bank, a)
          if not s then break end
          m.labels[i] = s
          for k = 0, 24 do if byte(x, ph.bank, a + k) == 0x50 then a = a + k + 1 break end end
        end
      end
    end
    out.menu = m
  end
  if not out.halves then return nil end
  return out
end

local function badges(x)
  local d = sym(x, "DoBadgeTypeBoosts")
  if not d then return nil end
  local p, c = find(x, d.bank, d.address, 0x20, { 0x21, false, false, 0x0E, 0x00 })
  if not p then return nil end
  local t = w(c, 1)
  local out = { bytes = {}, types = {} }
  local q = p + 5
  for _ = 1, 3 do
    local p2, c2 = find(x, d.bank, q, 8, { 0xFA, false, false, 0xCD })
    if not p2 then break end
    out.bytes[#out.bytes + 1] = w(c2, 1)
    q = p2 + 6
  end
  for i = 0, 31 do
    local v = byte(x, d.bank, t + i)
    if not v or v == 0xFF then break end
    local ok, n = pcall(x.gen2TypeName, x, v)
    out.types[i + 1] = { id = v, name = ok and n or nil }
  end
  -- `ld a, c / and a / ret z / add a, n`
  local p3, c3 = find(x, d.bank, d.address, 0x40, { 0x79, 0xA7, 0xC8, 0xC6, false })
  if not p3 then return nil end
  out.base = c3[1]
  -- the divisor: modD x 25 (`ld b, h / ld c, l / add hl, hl` x2 / `add hl, bc`
  -- twice) and the exponent stepped down twice (`dec [hl]` x2): / 100
  if find(x, d.bank, d.address, 0x70, { 0x35, 0x35, 0xC3 }) and find(x, d.bank, d.address, 0x70, { 0x29, 0x29, 0x09, 0x44, 0x4D, 0x29, 0x29, 0x09 }) then
    out.den = 100
  end
  -- the guards: `ld a, [link] / and a / ret nz`, `ld a, [type] / and n / ret nz`, `ldh a, [turn] / and a / ret nz`
  local p4, c4 = find(x, d.bank, d.address, 12, { 0xFA, false, false, 0xE6, false, 0xC0 })
  if p4 then out.battleTypeMask = c4[3] end
  out.playerOnly = find(x, d.bank, d.address, 0x14, { 0xF0, false, 0xA7, 0xC0 }) ~= nil
  return out.den and out or nil
end

local function confusion(x)
  local h, hc = sym(x, "HitSelfInConfusion"), sym(x, "HitConfusion")
  if not (h and hc) then return nil end
  -- `ld hl, power / xor a / ld [hl+], a / ld [hl], n`
  local p, c = find(x, h.bank, h.address, 0x40, { 0x21, false, false, 0xAF, 0x22, 0x36, false })
  if not p then return nil end
  local out = { power = c[3] }
  -- HitConfusion: `ld a, n / ld [pct], a` after BattleCommand_DamageCalc
  local p2, c2 = find(x, hc.bank, hc.address, 0x20, { 0x3E, false, 0xEA, false, false })
  if p2 then out.pct = c2[1] end
  -- the user's own screen: `ld a, [screens] / ld hl, stats / bit 4, a`
  out.ownScreen = find(x, h.bank, h.address, 0x30, { 0xFA, false, false, 0x21, false, false, 0xCB, 0x67 }) ~= nil
  -- no BattleCommand_DamageVariation on this path: ResetDamage's zero byte
  out.noVariation = true
  return out
end

local function prism137(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  for k, f in pairs({ guard = guard, badges = badges, confusion = confusion }) do
    local ok, v = pcall(f, x)
    if ok and v then out[k] = v end
  end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.polished137 = polished137
  T.readers.prism137 = prism137
end
M._polished137 = polished137
M._prism137 = prism137
M._glyph = glyph
M._str = str -- round 138 reads its strings the same way (src/import/Gen2Parity138.lua)
return M
