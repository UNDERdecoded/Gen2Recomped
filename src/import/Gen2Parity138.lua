-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 138, read off the player's ROM.
--
-- POLISHED (field.gen2RomTables.polished138)
--   martArt    BuyMenu_InitGFX's `ld hl, src / ld de, vram / ld bc, bank:n /
--              call DecompressRequest2bpp` (the shop art, decompressed here),
--              its `ld hl, coord / ld de, string / ld bc, skip` left column
--              (the string walked as the loop does: 0 skips, $FF ends);
--              _CGB_BuyMenu's palettes per mart type (`cp n / ld hl, pals /
--              jr z`, the default `ld hl, pals`, `ld c, bytes`) and its
--              FillBoxWithByte boxes (`ld hl, attr / ld bc, hw / ld a, pal`)
--   icons      _LoadItemIcon's `ld de, vram` (the icon's first tile),
--              _SetupLoadItemOrKeyItemIcon's `ld c, n` tiles, ItemIconPointers'
--              dba rows (each decompressed here) up to KeyItemIconPointers,
--              LoadItemIconPaletteFromA's `ld bc, table` (two colours a row),
--              LoadIconPaletteFromHL's `ld de, pal` (which palette, which
--              colour) and `ld hl, colour` (the third colour); the Exp. Candy
--              icons (ExpCandyIconPointers, `cp n`) and ExpCandyIconPalette
--   candyDesc  PrintExpCandyDescription's `ld hl, table` and PrintDescription's
--              `dec a` row (the strings in that bank)
-- POLISHED + PRISM (field.gen2RomTables.qty138)
--   the buy / sell / toss quantity box: the MenuHeaders' coords, the inner
--   `ld de, n / add hl, de` cell, the quantity's and the price's PrintNum
--   formats and BuySellToss's `add a, n` step (left / right)
-- PRISM (field.gen2RomTables.prism138)
--   pokeonly   Script_startpokeonly / Script_endpokeonly / Script_backup- and
--              restoresecondpokemon: the `ld a, [f] / bit n, a / jr z|nz` (or
--              `ret z|nz`) guards, the `ld de, n / call _EngineFlagAction`
--              flag; the guard flag's own engine-flag index found in
--              EngineFlags (`dw addr / db mask` rows)
--   tower      DoBadgeTypeBoosts' `ld a, [v] / and mask / ret nz` against the
--              bit StartBattleTowerBattle sets (`ld hl, v / ... set k, [hl]`)
--              and the value InitializeArcadeBattle stores (`ld a, n / ld [v], a`)
-- Nothing here holds cartridge data; opcode values are the SM83 ISA, `rst
-- $10` / `rst $08` the hacks' own farcall shapes.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym
local P137 = require("src.import.Gen2Parity137")
local find = P137._find

local M = {}

local function w(c, i) return c[i] + c[i + 1] * 256 end
local function lohi(v) return v % 256, math.floor(v / 256) end

local function hex(list, from, n)
  local out = {}
  for i = from, from + n - 1 do out[#out + 1] = string.format("%02x", list[i] or 0) end
  return table.concat(out)
end

local function rgb(c)
  local r, g, b = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
  return { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5), math.floor(b * 255 / 31 + 0.5) }
end

local function colors(x, bank, a, n)
  local out = {}
  for i = 0, n - 1 do
    local v = word(x, bank, a + i * 2)
    if not v then return nil end
    out[#out + 1] = rgb(v)
  end
  return out
end

local function cellOf(x, addr, mapName)
  local tm = sym(x, mapName or "wTilemap", mapName and mapName or "wTileMap")
  if not (tm and addr) then return nil end
  local d = addr - tm.address
  if d < 0 or d >= 360 then return nil end
  return { x = d % 20, y = math.floor(d / 20) }
end

local function attrCell(x, addr)
  local am = sym(x, "wAttrmap", "wAttrMap")
  local base = am and am.address
  if not base then
    local tm = sym(x, "wTilemap", "wTileMap")
    base = tm and (tm.address + 360)
  end
  if not (base and addr) then return nil end
  local d = addr - base
  if d < 0 or d >= 360 then return nil end
  return { x = d % 20, y = math.floor(d / 20) }
end

-- VRAM tile number of a BG tile address ($8800 addressing: $9000 is tile 0)
local function tileOf(vram)
  if vram >= 0x9000 then return math.floor((vram - 0x9000) / 16) end
  if vram >= 0x8800 then return 256 + math.floor((vram - 0x8800) / 16) - 128 end
  return math.floor((vram - 0x8000) / 16)
end

local function lz(x, bank, a, tiles)
  local ok, out = pcall(x.gen2LzAt, x, bank, a)
  if not (ok and type(out) == "table") then return nil end
  if #out < tiles * 16 then return nil end
  return hex(out, 1, tiles * 16)
end

-- ------------------------------------------------------------ the shop art
local function martArt(x)
  local g, dr = sym(x, "BuyMenu_InitGFX"), sym(x, "DecompressRequest2bpp")
  if not (g and dr) then return nil end
  local dl, dh = lohi(dr.address)
  local p, c = find(x, g.bank, g.address, 0x30, { 0x21, false, false, 0x11, false, false, 0x01, false, false, 0xCD, dl, dh })
  if not p then return nil end
  local src, vram, tiles, bank = w(c, 1), w(c, 3), c[5], c[6]
  local out = { firstTile = tileOf(vram), tiles = tiles }
  out.gfx = lz(x, bank, src, tiles)
  if not out.gfx then return nil end
  -- the left column: `ld hl, coord / ld de, string / ld bc, skip`, then the loop
  local p2, c2 = find(x, g.bank, p + 12, 0x20, { 0x21, false, false, 0x11, false, false, 0x01, false, false, 0x1A, 0xA7 })
  if not p2 then return nil end
  local at, str, skip = cellOf(x, w(c2, 1)), w(c2, 3), w(c2, 5)
  if not at then return nil end
  local cells, pos = {}, at.y * 20 + at.x
  for i = 0, 200 do
    local v = byte(x, g.bank, str + i)
    if v == nil or v == 0xFF then break end
    if v == 0 then pos = pos + skip
    else
      cells[#cells + 1] = { x = pos % 20, y = math.floor(pos / 20), tile = v }
      pos = pos + 1
    end
  end
  out.cells = cells
  -- _CGB_BuyMenu: the palettes and the attribute boxes
  local cg, fb = sym(x, "_CGB_BuyMenu"), sym(x, "FillBoxWithByte")
  if cg then
    local pals = { byType = {} }
    local a = cg.address
    for _ = 1, 6 do
      local q, cq = find(x, cg.bank, a, 0x20, { 0xFE, false, 0x21, false, false, 0x28 })
      if not q or q > cg.address + 0x20 then break end
      pals.byType[cq[1]] = w(cq, 2)
      a = q + 6
    end
    -- the default: the `ld hl, pals` right before `ld de, pals / ld c, n`
    local q, cq = find(x, cg.bank, cg.address, 0x30, { 0x21, false, false, 0x11, false, false, 0x0E, false })
    if q then
      pals.default = w(cq, 1)
      local count = math.floor(cq[5] / 8)
      local function read(addr)
        local t = {}
        for i = 0, count - 1 do t[i] = colors(x, cg.bank, addr + i * 8, 4) end
        return t
      end
      out.palettes = { default = read(pals.default), byType = {} }
      for k, v in pairs(pals.byType) do out.palettes.byType[k] = read(v) end
    end
    if fb then
      local fl, fh = lohi(fb.address)
      out.attrs = {}
      local s = cg.address
      for _ = 1, 8 do
        local r, cr = find(x, cg.bank, s, 0x50, { 0x21, false, false, 0x01, false, false, 0x3E, false, 0xCD, fl, fh })
        if not r then break end
        local ac = attrCell(x, w(cr, 1))
        if ac then out.attrs[#out.attrs + 1] = { x = ac.x, y = ac.y, w = cr[3], h = cr[4], pal = cr[5] } end
        s = r + 11
      end
    end
  end
  return out
end

-- ------------------------------------------------------------ item icons
local function icons(x)
  local li, su = sym(x, "_LoadItemIcon"), sym(x, "_SetupLoadItemOrKeyItemIcon")
  local tbl, nxt = sym(x, "ItemIconPointers"), sym(x, "KeyItemIconPointers")
  local pf, ph = sym(x, "LoadItemIconPaletteFromA"), sym(x, "LoadIconPaletteFromHL")
  if not (li and su and tbl and nxt and pf and ph) then return nil end
  local p, c = find(x, li.bank, li.address, 3, { 0x11, false, false })
  local p2, c2 = find(x, su.bank, su.address, 16, { 0x0E, false, 0xC9 })
  if not (p and p2) then return nil end
  local out = { firstTile = tileOf(w(c, 1)), tiles = c2[1], gfx = {}, item = {}, pal = {} }
  local n = math.floor((nxt.address - tbl.address) / 3)
  if n <= 0 or n > 512 then return nil end
  local seen = {}
  for i = 0, n - 1 do
    local b, a = byte(x, tbl.bank, tbl.address + i * 3), word(x, tbl.bank, tbl.address + i * 3 + 1)
    if b and a then
      local key = string.format("%02x%04x", b, a)
      if seen[key] == nil then
        seen[key] = lz(x, b, a, out.tiles) and key or false
        if seen[key] then out.gfx[key] = lz(x, b, a, out.tiles) end
      end
      if seen[key] then out.item[i] = key end
    end
  end
  -- the palettes: `ld bc, table` (two colours a row, four bytes)
  local q, cq = find(x, pf.bank, pf.address, 3, { 0x01, false, false })
  if q then
    local t = w(cq, 1)
    for i = 0, n - 1 do out.pal[i] = colors(x, pf.bank, t + i * 4, 2) end
  end
  -- LoadIconPaletteFromHL: `ld de, wBGPals1 + pal * 8 + colour * 2 / ld bc, 4`,
  -- then `ld hl, colour / ld bc, 2`
  local r, cr = find(x, ph.bank, ph.address, 3, { 0x11, false, false, 0x01, 0x04, 0x00 })
  local bg = sym(x, "wBGPals1", "wBGPals")
  if r and bg then
    local off = w(cr, 1) - bg.address
    out.palette = math.floor(off / 8)
    out.color = math.floor((off % 8) / 2)
  end
  local r2, cr2 = find(x, ph.bank, ph.address, 16, { 0x21, false, false, 0x01, 0x02, 0x00 })
  if r2 then out.last = colors(x, ph.bank, w(cr2, 1), 1) end
  -- the Exp. Candy icons
  local cu, ct, cp = sym(x, "UpdateExpCandyIconAndDescriptionAndBagQuantity"), sym(x, "ExpCandyIconPointers"),
    sym(x, "ExpCandyIconPalette")
  if cu and ct then
    local s, cs = find(x, cu.bank, cu.address, 16, { 0xFE, false, 0x38 })
    if s then
      out.candy = {}
      for i = 0, cs[1] - 1 do
        local b, a = byte(x, ct.bank, ct.address + i * 3), word(x, ct.bank, ct.address + i * 3 + 1)
        if b and a then
          local key = string.format("%02x%04x", b, a)
          if seen[key] == nil then
            seen[key] = lz(x, b, a, out.tiles) and key or false
            if seen[key] then out.gfx[key] = lz(x, b, a, out.tiles) end
          end
          if seen[key] then out.candy[i] = key end
        end
      end
    end
    if cp then out.candyPal = colors(x, cp.bank, cp.address, 2) end
  end
  if not next(out.item) then return nil end
  return out
end

-- ------------------------------------------------- Exp. Candy descriptions
local function candyDesc(x)
  local pd, d = sym(x, "PrintExpCandyDescription"), sym(x, "PrintDescription")
  if not (pd and d) then return nil end
  local p, c = find(x, pd.bank, pd.address, 3, { 0x21, false, false })
  if not p then return nil end
  local t = w(c, 1)
  -- PrintDescription: `dec a` -- the rows are 1-based
  local base = (byte(x, d.bank, d.address) == 0x3D) and 1 or 0
  local str = P137._str
  local out = {}
  for i = 0, 15 do
    local ptr = word(x, pd.bank, t + i * 2)
    if not ptr or ptr < 0x4000 or ptr >= 0x8000 then break end
    -- the table ends where the first string starts
    if t + i * 2 >= ptr then break end
    local s = str and str(x, pd.bank, ptr)
    if not s then break end
    out[i + base] = s
  end
  return next(out) and out or nil
end

local function polished138(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  for k, f in pairs({ martArt = martArt, icons = icons, candyDesc = candyDesc }) do
    local ok, v = pcall(f, x)
    if ok and v then out[k] = v end
  end
  return next(out) and out or nil
end

-- ------------------------------------------------------ quantity box
local function header(x, ...)
  local h = sym(x, ...)
  if not h then return nil end
  local y1, x1, y2, x2 = byte(x, h.bank, h.address + 1), byte(x, h.bank, h.address + 2),
    byte(x, h.bank, h.address + 3), byte(x, h.bank, h.address + 4)
  if not (y1 and x1 and y2 and x2) then return nil end
  return { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
end

local function qty138(x)
  if x.version ~= "polishedcrystal" and x.version ~= "prism" then return nil end
  local out = {
    toss = header(x, "TossItem_MenuDataHeader", "TossItem_MenuHeader"),
    buy = header(x, "BuyItem_MenuDataHeader", "BuyItem_MenuHeader"),
    sell = header(x, "SellItem_MenuDataHeader", "SellItem_MenuHeader"),
  }
  if not (out.toss and out.buy) then return nil end
  local pn = sym(x, "PrintNum")
  local loop = sym(x, "Toss_Sell_Loop")
  local joy = sym(x, "BuySellToss_InterpretJoypad") or loop
  local up = sym(x, "BuySellToss_UpdateQuantityDisplay") or loop
  local sub = sym(x, "BuySell_DisplaySubtotal") or loop
  if not (pn and loop and joy and up and sub) then return nil end
  local pl, ph = lohi(pn.address)
  -- the quantity: `ld bc, fmt / call PrintNum` (Polished: in the loop; Prism inline)
  local p, c = find(x, loop.bank, loop.address, 0x30, { 0x01, false, false, 0xCD })
  if p and c[2] >= 0x80 then out.digits, out.zeros = c[1] % 32, true
  elseif p then out.digits, out.zeros = c[1] % 32, false end
  -- the cell: `ld de, n / add hl, de` after MenuBoxCoord2Tile
  -- (`ld a, ch / ld [hl+], a` on Polished, `ld [hl], ch / inc hl` on Prism)
  local p2, c2 = find(x, up.bank, up.address, 0x20, { 0x11, false, false, 0x19, 0x3E, false })
  if not p2 then p2, c2 = find(x, up.bank, up.address, 0x20, { 0x11, false, false, 0x19, 0x36, false }) end
  if p2 then
    local n = w(c2, 1)
    out.dx, out.dy = n % 20, math.floor(n / 20)
    -- the multiply glyph the box prints (Polished's charmap names $DB only as
    -- a tile; Gen2Parity137's glyph() spells it "x" as the PACK does)
    local okG, g = pcall(P137._glyph, x, c2[3])
    if okG and g then out.glyph = g end
  end
  -- the price: `ld bc, fmt / call PrintNum` with the money flag
  -- (Prism picks its format first and calls PrintNum a branch later)
  local p3, c3 = find(x, sub.bank, sub.address, 0x40, { 0x01, false, 0x23, 0xCD, pl, ph })
  if not p3 then p3, c3 = find(x, sub.bank, sub.address, 0x60, { 0x01, false, 0x23 }) end
  if p3 then out.price = { digits = c3[1] % 32, bytes = 3 } end
  -- left / right: `add a, n` in the joypad arm
  -- (`ld a, [hl] / add a, n` or `ld a, [qty] / add a, n`; an operand byte
  -- that happens to be $C6 is not it)
  local p4, c4 = find(x, joy.bank, joy.address, 0x80, { 0x7E, 0xC6, false })
  if not p4 then p4, c4 = find(x, joy.bank, joy.address, 0x80, { 0xFA, false, false, 0xC6, false }) end
  local n4 = p4 and c4[#c4]
  if n4 and n4 > 1 and n4 <= 100 then out.step = n4 end
  if not out.step then return nil end
  return out
end

-- ------------------------------------------------------------- Prism
local function guardOf(x, s, kind)
  -- `ld a, [v] / bit k, a / jr z|nz` or `ret z|nz`
  local p, c = find(x, s.bank, s.address, 4, { 0xFA, false, false, 0xCB, false })
  if not (p and c[3] >= 0x47 and c[3] < 0x80 and c[3] % 8 == 7) then return nil end
  local nx = byte(x, s.bank, p + 5)
  local sense
  if nx == 0x28 or nx == 0xC8 then sense = (nx == 0x28) and "clear" or "set"  -- jr z: work when clear; ret z: work when set
  elseif nx == 0x20 or nx == 0xC0 then sense = (nx == 0x20) and "set" or "clear" end
  return { addr = w(c, 1), bit = math.floor((c[3] - 0x47) / 8), works = sense }
end

local function engineIndex(x, addr, bit)
  local t, a = sym(x, "EngineFlags"), sym(x, "EngineFlagAction")
  if not t then return nil end
  for i = 0, 255 do
    local lo, hi, m = byte(x, t.bank, t.address + i * 3), byte(x, t.bank, t.address + i * 3 + 1), byte(x, t.bank, t.address + i * 3 + 2)
    if not (lo and hi and m) then break end
    if lo + hi * 256 == addr and m == 2 ^ bit then return i end
  end
  return nil
end

local function pokeonly(x)
  local s, e = sym(x, "Script_startpokeonly"), sym(x, "Script_endpokeonly")
  local b, r = sym(x, "Script_backupsecondpokemon"), sym(x, "Script_restoresecondpokemon")
  if not (s and e and b and r) then return nil end
  local out = { start = guardOf(x, s), finish = guardOf(x, e), backup = guardOf(x, b), restore = guardOf(x, r) }
  if not (out.start and out.finish and out.backup and out.restore) then return nil end
  out.modeIndex = engineIndex(x, out.start.addr, out.start.bit)
  -- `ld de, n / call _EngineFlagAction` in each
  local ef = sym(x, "_EngineFlagAction")
  if ef then
    local el, eh = lohi(ef.address)
    local p, c = find(x, s.bank, s.address, 0x20, { 0x11, false, false, 0xCD, el, eh })
    if p then out.flag = w(c, 1) end
  end
  return out.modeIndex and out or nil
end

local function tower(x)
  local d, st = sym(x, "DoBadgeTypeBoosts"), sym(x, "StartBattleTowerBattle")
  if not (d and st) then return nil end
  local p, c = find(x, d.bank, d.address, 12, { 0xFA, false, false, 0xE6, false, 0xC0 })
  if not p then return nil end
  local v, mask = w(c, 1), c[3]
  local vl, vh = lohi(v)
  local out = { mask = mask }
  local p2, c2 = find(x, st.bank, st.address, 0x20, { 0x21, vl, vh, 0x7E, 0xF5, 0xCB, false })
  if p2 and c2[1] >= 0xC6 and c2[1] % 8 == 6 then
    local bit = math.floor((c2[1] - 0xC6) / 8)
    out.towerBit = bit
    out.tower = math.floor(mask / 2 ^ bit) % 2 == 1
  end
  local ia = sym(x, "InitializeArcadeBattle")
  if ia then
    local p3, c3 = find(x, ia.bank, ia.address, 0x20, { 0x3E, false, 0xEA, vl, vh })
    if p3 then
      out.arcadeValue = c3[1]
      local hit = false
      for k = 0, 7 do
        if math.floor(c3[1] / 2 ^ k) % 2 == 1 and math.floor(mask / 2 ^ k) % 2 == 1 then hit = true end
      end
      out.arcade = hit
    end
  end
  return out.towerBit and out or nil
end

local function prism138(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  for k, f in pairs({ pokeonly = pokeonly, tower = tower }) do
    local ok, v = pcall(f, x)
    if ok and v then out[k] = v end
  end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.polished138 = polished138
  T.readers.qty138 = qty138
  T.readers.prism138 = prism138
end
M._polished138, M._qty138, M._prism138 = polished138, qty138, prism138
M._martArt, M._icons, M._candyDesc, M._pokeonly, M._tower = martArt, icons, candyDesc, pokeonly, tower
return M
