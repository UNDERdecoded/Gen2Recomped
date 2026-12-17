-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 150, read off the player's ROM (field.gen2RomTables).
--
-- polishedPC150 (Polished Crystal): the rest of its Bill's PC screen
--   (engine/pc/bills_pc.asm), what round 149's core drew by hand --
--   tiles    every tile BillsPC_LoadUI puts in VRAM: `ld hl/de, src / ld de/hl,
--            dest / lb bc, bank, count / call Get2bpp | DecompressRequest2bpp`
--            with the rVBK bank it is in (the frame pieces, the party header
--            art, the gender / shiny marks, the cursor and the OBJ art)
--   cells    the tilemap and attribute map UseBillsPC writes, replayed: its
--            `.Box` (CreateBoxBorders with the frame's tiles and BoxAttr),
--            `.SpecialRow`, `ld [hl+], a / inc a` runs, ByteFill and
--            FillBoxWithByte; the icon slots `.WriteIconTilemap` lays out
--            (each slot's attribute byte, the step between slots)
--   themes   GetBillsPCThemePalette's table (four colours a theme), the
--            names BillsPC_ThemeNames' offsets lead to, BillsPC_DefaultBoxThemes;
--            the fixed colours _CGB_BillsPC / BillsPC_PreviewTheme load
--            (GenderAndExpBarPals, the Pokerus / shiny pair, the cursor and
--            pack palettes) and _BillsPC_SetCursorMode.CursorPals
--   cursor   the OAM rows of the cursor, its item / mode / pack sprites
--            (SpriteAnimOAMData), where InitSpriteAnimStruct puts each
--            struct, BillsPC_GetXYFromStorageBox's origins and the bop
--   info     _GetCursorMon's extra marks: PrintLevel's glyph, the "/" before
--            the species, the gender / shiny / Pokerus tiles and cells, the
--            held-item sprite and the item name's cell
--   minis    MiniIconPointers: each species' 2 x 2 storage mini (LZ), EggMini
--   menus    the theme / change-box ScrollingMenu headers, their lists, the
--            item menus and the lines the PC prints
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set, the labels pret's, the GBC tile and attribute formats
-- hardware facts.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function hex(bytes, from, n)
  local out = {}
  for i = from, from + n - 1 do
    local b = bytes[i]
    if b == nil then return nil end
    out[#out + 1] = string.format("%02x", b)
  end
  return table.concat(out)
end

local function rgb(w)
  return { math.floor(w % 32 * 255 / 31 + 0.5), math.floor(math.floor(w / 32) % 32 * 255 / 31 + 0.5),
    math.floor(math.floor(w / 1024) % 32 * 255 / 31 + 0.5) }
end
local function colour(x, bank, a)
  local w = word(x, bank, a)
  return w and rgb(w) or nil
end

-- an "@"-ended string or a text (n-grams, compression and $53 resolved)
local function str(x, bank, a)
  if not (bank and a) then return nil end
  local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
  if okT and type(chars) == "table" then
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    if okG and type(s) == "string" then return (s:gsub("%s+$", "")) end
  end
  return nil
end
M._str = str

local function rawBytes(x, bank, a, n)
  local out = {}
  for i = 0, n - 1 do
    local b = byte(x, bank, a + i)
    if not b then return nil end
    out[i + 1] = b
  end
  return out
end

-- ---------------------------------------------------------------- tiles
-- BillsPC_LoadUI's copies.  `ldh [rVBK], a` with a = n picks the bank; a
-- DecompressRequest2bpp takes hl = source, de = dest, b = bank, c = tiles;
-- Get2bpp takes de = source, hl = dest, b = bank, c = tiles.
local function loadTiles(x, ub)
  local get2, dec2 = sym(x, "Get2bpp"), sym(x, "DecompressRequest2bpp")
  if not (get2 and dec2) then return nil end
  local bg, obj = {}, {}
  local vbk, a, hl, de, bc = 0, nil, nil, nil, nil
  for _, o in ipairs(H.decode(x, ub.bank, ub.address, 90, true)) do
    if o.op == 0x3E then a = o.b1
    elseif o.op == 0xAF then a = 0
    elseif o.op == 0xE0 and o.b1 == 0x4F and a then vbk = a % 2
    elseif o.op == 0x21 then hl = o.w
    elseif o.op == 0x11 then de = o.w
    elseif o.op == 0x01 then bc = o.w
    elseif o.op == 0xCD and bc and (o.w == get2.address or o.w == dec2.address) then
      local src, dest
      if o.w == get2.address then src, dest = de, hl else src, dest = hl, de end
      local bank, n = math.floor(bc / 256), bc % 256
      if src and dest and src >= 0x4000 and src < 0x8000 and n > 0 and n < 64 then
        local bytes
        if o.w == dec2.address then
          bytes = x:gen2LzAt(bank, src, n * 16, true)
        else
          bytes = rawBytes(x, bank, src, n * 16)
        end
        if bytes then
          for t = 0, n - 1 do
            local h = hex(bytes, t * 16 + 1, 16)
            if dest >= 0x9000 and dest < 0x9800 then
              -- vTiles2: BG tiles $00-$7F (the $8800 addressing the PC uses)
              local id = (dest - 0x9000) / 16 + t
              if vbk == 0 then bg[id] = h end
            elseif dest >= 0x8000 and dest < 0x8800 then
              local id = (dest - 0x8000) / 16 + t
              obj[(vbk == 1 and 0x100 or 0) + id] = h
            end
          end
        end
      end
    elseif o.op == 0xC3 then break
    end
  end
  return bg, obj
end

-- ---------------------------------------------------------------- cells
-- UseBillsPC replayed into a 20 x 18 tile map and attribute map.  Only the
-- writes this screen makes are followed: register loads, `ld [hl+], a`,
-- `ld [hl], a`, `inc a`, ByteFill (rst $28), FillBoxWithByte and the three
-- local helpers.
local function replay(x, ub, tm, am)
  local box, sr, wit = sym(x, "UseBillsPC.Box"), sym(x, "UseBillsPC.SpecialRow"), sym(x, "UseBillsPC.WriteIconTilemap")
  local fbw = sym(x, "FillBoxWithByte")
  local battr = sym(x, "UseBillsPC.BoxAttr")
  local icon = sym(x, "UseBillsPC.icon")
  if not (box and sr and wit) then return nil end
  local T, A = {}, {}
  for y = 0, 17 do
    T[y], A[y] = {}, {}
    for xx = 0, 19 do T[y][xx], A[y][xx] = 0x7F, 0 end
  end
  local function poke(addr, v)
    if addr >= tm and addr < tm + 360 then
      local i = addr - tm
      T[math.floor(i / 20)][i % 20] = v
    elseif addr >= am and addr < am + 360 then
      local i = addr - am
      A[math.floor(i / 20)][i % 20] = v
    end
  end
  local function borders(hl, b, c, tiles)
    if not tiles then return end
    local row = 0
    local function place(set, at)
      poke(at, tiles[set * 3 + 1])
      for i = 1, c do poke(at + i, tiles[set * 3 + 2]) end
      poke(at + c + 1, tiles[set * 3 + 3])
    end
    place(0, hl)
    for r = 1, b do place(1, hl + r * 20) end
    place(2, hl + (b + 1) * 20)
    row = row + 1
  end
  -- the icon step: `.icon`'s own `ld bc, n / add hl, bc` (plus its three hl
  -- moves) -- 3 cells on this screen
  local step = 2
  if icon then
    local sum, moves = 0, 0
    for _, o in ipairs(H.decode(x, icon.bank, icon.address, 30)) do
      if o.op == 0x01 and o.w then sum = sum + o.w end
      if o.op == 0x22 or o.op == 0x23 then moves = moves + 1 end
      if o.op == 0x32 then moves = moves - 1 end
    end
    step = (sum + moves) % 65536
    if step > 20 then step = 3 end
  end
  local slots, grids = {}, {}
  local a, hl, bc, de = 0, nil, nil, nil
  local boxTiles = battr and rawBytes(x, battr.bank, battr.address, 9)
  for _, o in ipairs(H.decode(x, ub.bank, ub.address, 140, true)) do
    if o.op == 0x3E then a = o.b1
    elseif o.op == 0xAF then a = 0
    elseif o.op == 0x3C then a = (a + 1) % 256
    elseif o.op == 0x21 then hl = o.w
    elseif o.op == 0x11 then de = o.w
    elseif o.op == 0x01 then bc = o.w
    elseif o.op == 0x22 and hl then poke(hl, a) hl = hl + 1
    elseif o.op == 0x77 and hl then poke(hl, a)
    elseif o.op == 0xEF and hl and bc then
      for i = 0, bc - 1 do poke(hl + i, a) end
      hl = hl + bc
    elseif o.op == 0xCD and hl and bc then
      local b, c = math.floor(bc / 256), bc % 256
      if fbw and o.w == fbw.address then
        for r = 0, b - 1 do for i = 0, c - 1 do poke(hl + r * 20 + i, a) end end
      elseif o.w == box.address then
        local tiles = de and de >= 0x4000 and rawBytes(x, ub.bank, de, 9)
        borders(hl, b, c, tiles)
        borders(hl + (am - tm), b, c, boxTiles)
      elseif o.w == sr.address then
        -- .SpecialRow: b, then c x (b + 1), then b; the attribute ByteFill
        -- (a = 1, c cells) starts one cell in
        poke(hl, b)
        for i = 1, c do poke(hl + i, b + 1) end
        poke(hl + c + 1, b)
        local sa
        for _, p in ipairs(H.decode(x, sr.bank, sr.address, 20)) do if p.op == 0x3E then sa = p.b1 end end
        for i = 1, c do poke(hl + (am - tm) + i, sa or 1) end
      elseif o.w == wit.address and de then
        local tile, attr = math.floor(de / 256), de % 256
        local g = { x = (hl - tm) % 20, y = math.floor((hl - tm) / 20), rows = b, cols = c, tile = tile, attr = attr, step = step }
        grids[#grids + 1] = g
        for r = 0, b - 1 do
          for k = 0, c - 1 do
            local cx, cy = g.x + k * step, g.y + r * 2
            for dy = 0, 1 do for dx = 0, 1 do
              T[cy + dy][cx + dx] = (tile + (r * c + k) * 4 + dy * 2 + dx) % 256
              A[cy + dy][cx + dx] = attr + k
            end end
          end
        end
      end
    elseif o.op == 0xC3 then break
    end
  end
  return T, A, grids, step
end

-- ---------------------------------------------------------------- palettes
local function palettes(x, out)
  local gt = sym(x, "GetBillsPCThemePalette")
  local tp = sym(x, "GetBillsPCThemePalette.ThemePals")
  if gt and not tp then
    for _, o in ipairs(H.decode(x, gt.bank, gt.address, 12)) do
      if o.op == 0x21 then tp = { bank = gt.bank, address = o.w } end
    end
  end
  local tn = sym(x, "BillsPC_ThemeNames")
  local tl = sym(x, "BillsPC_Theme.ThemeList")
  local count = tl and byte(x, tl.bank, tl.address)
  if not (tp and count and count > 0 and count < 64) then return end
  local themes = {}
  for i = 0, count - 1 do
    local c = {}
    for k = 0, 3 do c[k + 1] = colour(x, tp.bank, tp.address + i * 8 + k * 2) end
    themes[i] = { colours = c }
    if tn then
      local off = byte(x, tn.bank, tn.address + i)
      if off then themes[i].name = str(x, tn.bank, tn.address + i + off) end
    end
  end
  out.themes, out.themeCount = themes, count
  local dt = sym(x, "BillsPC_DefaultBoxThemes")
  if dt then
    local d = {}
    for i = 1, 20 do d[i] = byte(x, dt.bank, dt.address + i - 1) end
    out.defaultThemes = d
  end
  -- BillsPC_PreviewTheme's fixed colours: `ld hl, src / ld de, dest / ld c, n /
  -- call LoadColorBytes` rows
  local pv = sym(x, "BillsPC_PreviewTheme")
  local lcb = sym(x, "LoadColorBytes")
  if pv and lcb then
    local hl, de, c
    local rows = {}
    for _, o in ipairs(H.decode(x, pv.bank, pv.address, 60, true)) do
      if o.op == 0x21 then hl = o.w elseif o.op == 0x11 then de = o.w elseif o.op == 0x0E then c = o.b1
      elseif o.op == 0xCD and o.w == lcb.address and hl and c then rows[#rows + 1] = { src = hl, dest = de, n = c } end
      if o.op == 0xC3 then break end
    end
    -- the first row is the gender pair (de = wBGPals1 + 2), the second the
    -- Pokerus / shiny pair; the third is the theme
    if rows[1] and rows[1].src ~= 0 then
      out.gender = { colour(x, pv.bank, rows[1].src), colour(x, pv.bank, rows[1].src + 2) }
    end
    if rows[2] then out.pkrsShiny = { colour(x, pv.bank, rows[2].src), colour(x, pv.bank, rows[2].src + 2) } end
  end
  local cp, pp = sym(x, "BillsPC_PreviewTheme.CursorPal"), sym(x, "BillsPC_PreviewTheme.PackPal")
  if cp then out.cursorPal = { colour(x, cp.bank, cp.address), colour(x, cp.bank, cp.address + 2), colour(x, cp.bank, cp.address + 4), colour(x, cp.bank, cp.address + 6) } end
  if pp then out.packPal = { colour(x, pp.bank, pp.address), colour(x, pp.bank, pp.address + 2), colour(x, pp.bank, pp.address + 4), colour(x, pp.bank, pp.address + 6) } end
  local cm = sym(x, "_BillsPC_SetCursorMode.CursorPals")
  if cm then
    local m = {}
    for i = 0, 2 do m[i] = { colour(x, cm.bank, cm.address + i * 4), colour(x, cm.bank, cm.address + i * 4 + 2) } end
    out.modeColours = m
  end
end

-- ---------------------------------------------------------------- cursor
local function oamData(x, label)
  local s = sym(x, "SpriteAnimOAMData." .. label)
  if not s then return nil end
  local n = byte(x, s.bank, s.address)
  if not n or n > 40 then return nil end
  local rows = {}
  for i = 0, n - 1 do
    local p = s.address + 1 + i * 4
    rows[#rows + 1] = { y = byte(x, s.bank, p), x = byte(x, s.bank, p + 1), tile = byte(x, s.bank, p + 2), attr = byte(x, s.bank, p + 3) }
  end
  return rows
end

local function cursor(x, ub)
  local init = sym(x, "InitSpriteAnimStruct")
  if not init then return nil end
  local out = { oam = {}, structs = {} }
  for _, k in ipairs({ "PcCursor", "PcCursorItem", "PcMode", "PcMode2", "PcPack" }) do out.oam[k] = oamData(x, "OAMData_" .. k) end
  local de, a, lastDe
  for _, o in ipairs(H.decode(x, ub.bank, ub.address, 90, true)) do
    if o.op == 0x11 then de = o.w
    elseif o.op == 0x3E then a = o.b1
    elseif o.op == 0xCD and o.w == init.address and a then
      local d = de or lastDe
      if d then out.structs[a] = { x = d % 256, y = math.floor(d / 256) } end
      lastDe, de = d, nil
    elseif o.op == 0xC3 then break end
  end
  -- BillsPC_GetXYFromStorageBox: `ld de, yx` origins in the order the code
  -- has them (box name, box, pack, party) and its row step
  local gx = sym(x, "BillsPC_GetXYFromStorageBox")
  if gx then
    local des, stepY = {}, nil
    for _, o in ipairs(H.decode(x, gx.bank, gx.address, 60, true)) do
      if o.op == 0x11 and o.w then des[#des + 1] = { x = math.floor(o.w / 256), y = o.w % 256 } end
      if o.op == 0xC6 and not stepY then stepY = o.b1 end
      if o.op == 0xD6 and not out.cursorUp then out.cursorUp = o.b1 end
      if #des >= 4 and stepY then break end
    end
    if #des >= 4 then out.xy = { boxName = des[1], box = des[2], pack = des[3], party = des[4], stepY = stepY or 16 } end
  end
  -- the bop: AnimSeq_PcCursor counts wBillsPC_CursorAnimFlag down from the
  -- value BillsPC_LoadUI seeds and lifts the cursor 2 px while it is at or
  -- above `cp n`
  local seq = sym(x, "AnimSeq_PcCursor.not_picking")
  if seq then
    for _, o in ipairs(H.decode(x, seq.bank, seq.address, 6)) do
      if o.op == 0xFE then out.bopAt = o.b1 break end
    end
  end
  return out
end

-- ---------------------------------------------------------------- info
local function info(x)
  local gc = sym(x, "_GetCursorMon")
  local tm = sym(x, "wTilemap", "wTileMap")
  if not (gc and tm) then return nil end
  tm = tm.address
  local out = {}
  local pl = sym(x, "PrintLevel")
  if pl then
    local o = H.decode(x, pl.bank, pl.address, 2)[1]
    if o and o.op == 0x3E then out.lvCode = o.b1 end
  end
  local oam30 = sym(x, "wShadowOAMSprite30")
  local cell, a, base
  local marks = {}
  local oamRow, oamAt = nil, nil
  for _, o in ipairs(H.decode(x, gc.bank, gc.address, 220, true)) do
    if o.op == 0x21 and o.w then
      if o.w >= tm and o.w < tm + 360 then cell = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) } else cell = nil end
      oamAt = (oam30 and o.w == oam30.address) and {} or nil
    elseif o.op == 0x3E then a, base = o.b1, o.b1
    elseif o.op == 0x3C and a then a = a + 1
    elseif (o.op == 0x22 or o.op == 0x77) and a then
      if oamAt and #oamAt < 4 then oamAt[#oamAt + 1] = a
        if #oamAt == 4 then oamRow = { y = oamAt[1], x = oamAt[2], tile = oamAt[3], attr = oamAt[4] } end
      elseif cell then marks[#marks + 1] = { x = cell.x, y = cell.y, code = a, base = base } if o.op == 0x22 then cell = { x = cell.x + 1, y = cell.y } end end
    elseif o.op == 0x36 and oamAt and #oamAt == 3 then
      oamAt[4] = o.b1
      oamRow = { y = oamAt[1], x = oamAt[2], tile = oamAt[3], attr = oamAt[4] }
    elseif o.op == 0x36 and cell then marks[#marks + 1] = { x = cell.x, y = cell.y, code = o.b1, fixed = true }
    elseif o.op == 0x23 and cell then cell = { x = cell.x + 1, y = cell.y }
    end
    if o.op == 0xC9 and #marks > 4 then break end
  end
  out.marks = marks
  out.itemOam = oamRow
  -- the held-item icons (`ld de, $81C0 | $81D0` -> two tiles out of HeldItemIcons)
  local hi = sym(x, "HeldItemIcons")
  if hi then
    local bytes = rawBytes(x, hi.bank, hi.address, 32)
    if bytes then out.itemTiles = { mail = hex(bytes, 1, 16), item = hex(bytes, 17, 16) } end
  end
  return out
end

-- ---------------------------------------------------------------- minis
local function minis(x)
  local mp = sym(x, "MiniIconPointers")
  if not mp then return nil end
  local out = {}
  for i = 0, 0x122 do
    local p = mp.address + i * 7
    local bank, ptr = byte(x, mp.bank, p), word(x, mp.bank, p + 1)
    if bank and ptr and bank > 0 and ptr >= 0x4000 and ptr < 0x8000 then
      local bytes = x:gen2LzAt(bank, ptr, 64, true)
      if bytes then out[i] = hex(bytes, 1, 64) end
    end
  end
  local egg = sym(x, "EggMini")
  if egg then
    local bytes = x:gen2LzAt(egg.bank, egg.address, 64, true)
    out.egg = bytes and hex(bytes, 1, 64) or nil
  end
  return out
end

-- ---------------------------------------------------------------- menus
local function scrollHeader(x, label)
  local s = sym(x, label)
  if not s then return nil end
  local out = { y1 = byte(x, s.bank, s.address + 1), x1 = byte(x, s.bank, s.address + 2),
    y2 = byte(x, s.bank, s.address + 3), x2 = byte(x, s.bank, s.address + 4) }
  local md = word(x, s.bank, s.address + 5)
  if md then out.flags, out.rows, out.spacing = byte(x, s.bank, md), byte(x, s.bank, md + 1), byte(x, s.bank, md + 2) end
  return out
end

local function menus(x, names)
  local out = {}
  out.theme = scrollHeader(x, "BillsPC_Theme.ThemeMenuDataHeader")
  out.change = scrollHeader(x, "BillsPC_Change.ChangeMenuDataHeader")
  local bl = sym(x, "BillsPC_Change.BoxList")
  if bl and out.change then out.change.count = byte(x, bl.bank, bl.address) end
  local function line(label)
    local s = sym(x, label)
    return s and str(x, s.bank, s.address) or nil
  end
  out.lines = {
    pickTheme = line("BillsPC_Theme.PickAThemeText"),
    pickBox = line("BillsPC_Change.PickABoxToChangeToText"),
    continue = line("ManageBoxes.ContinueBoxUse"),
    eggItem = line("BillsPC_EggsCantHoldItemsText"),
    partyFull = line("BillsPC_SwapStorage.PartyIsFull"),
    boxFull = line("BillsPC_SwapStorage.BoxIsFull"),
    lastMon = line("BillsPC_LastPartyMon"),
    reallyRelease = line("BillsPC_Release.ReallyReleaseMon"),
    cantReleaseEgg = line("BillsPC_Release.CantReleaseEgg"),
    movedToPack = line("BillsPC_MovedToPackText"),
    holdingMail = line("BillsPC_SwapStorage.IsHoldingMail"),
    cantStoreMail = line("BillsPC_SwapStorage.CantStoreMail"),
    releasedOutside = line("BillsPC_Release.WasReleasedOutside"),
    reallyReleaseBox = line("BillsPC_ReleaseAll.ReallyReleaseBox"),
    cantRecall = line("BillsPC_ReleaseAll.CantRecallReleasedMons"),
    nothingThere = line("BillsPC_ReleaseAll.NothingThere"),
    nothingReleased = line("BillsPC_ReleaseAll.NothingReleased"),
    releasedX = line("BillsPC_ReleaseAll.ReleasedXMon"),
    theRestWasnt = line("BillsPC_ReleaseAll.TheRestWasnt"),
    packFull = line("BillsPC_PackFullText"),
  }
  -- the item menus (MenuHeader -> MenuData -> the item id list)
  for key, label in pairs({ mail = "BillsPC_Item.MailMenu", item = "BillsPC_Item.ItemMenu", none = "BillsPC_Item.NoItemMenu" }) do
    local s = sym(x, label)
    if s then
      local y1, x1, y2, x2 = byte(x, s.bank, s.address + 1), byte(x, s.bank, s.address + 2), byte(x, s.bank, s.address + 3), byte(x, s.bank, s.address + 4)
      local md = word(x, s.bank, s.address + 5)
      local list = md and word(x, s.bank, md + 2)
      local n = list and byte(x, s.bank, list)
      if y1 and n and n > 0 and n < 10 then
        local ids, items = {}, {}
        for i = 1, n do ids[i] = byte(x, s.bank, list + i) items[i] = names and names[ids[i]] or "?" end
        out[key] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, ids = ids, items = items }
      end
    end
  end
  return out
end

-- ---------------------------------------------------------------- reader
local function polishedPC150(x)
  if x.version ~= "polishedcrystal" then return nil end
  local lu, ub = sym(x, "BillsPC_LoadUI"), sym(x, "UseBillsPC")
  local tm, am = sym(x, "wTilemap", "wTileMap"), sym(x, "wAttrmap", "wAttrMap")
  if not (lu and ub and tm and am) then return nil end
  local out = {}
  out.bg, out.obj = loadTiles(x, lu)
  if not out.bg then return nil end
  local T, A, grids, step = replay(x, ub, tm.address, am.address)
  if not T then return nil end
  -- the cells as strings: 20 hex tile bytes + 20 hex attribute bytes a row
  local rows = {}
  for y = 0, 17 do
    local t, a = {}, {}
    for xx = 0, 19 do t[#t + 1] = string.format("%02x", T[y][xx]) a[#a + 1] = string.format("%02x", A[y][xx]) end
    rows[y + 1] = table.concat(t) .. ":" .. table.concat(a)
  end
  out.cells, out.grids, out.step = rows, grids, step
  palettes(x, out)
  out.cursor = cursor(x, lu)
  out.info = info(x)
  out.minis = minis(x)
  local P149 = require("src.import.Gen2Parity149")._polishedPC149
  local ok, p = pcall(P149, x)
  out.menus = menus(x, ok and p and p.names or nil)
  return out
end
M._polishedPC150 = polishedPC150


-- ---------------------------------------------------------------- trainerItems150
-- GOLD / SILVER / CRYSTAL (and any hack keeping the labels): AI_TryItem
-- (engine/battle/ai/items.asm) -- what a trainer may use on its turn.
--   classes  TrainerClassAttributes: the two items each class carries and
--            the AI flag byte AI_TryItem points bc at (`ld hl, nn / ld bc,
--            stride / call AddNTimes`)
--   items    AI_Items: (item, handler) rows up to $FF, the handler's pret
--            label and, per handler, the operands in code order -- each
--            `bit n, a` and each `cp n` after a Random, `ld b, n` (the heal)
--   checks   the HP checks' shifts (AICheckEnemyHalfHP / QuarterHP)
local function trainerItems150(x)
  local ti, tca, ait = sym(x, "AI_TryItem"), sym(x, "TrainerClassAttributes"), sym(x, "AI_Items")
  if not (ti and tca and ait) then return nil end
  local flagsAt, stride
  for _, o in ipairs(H.decode(x, ti.bank, ti.address, 30, true)) do
    if o.op == 0x21 and o.w and o.w >= tca.address and o.w < tca.address + 16 and not flagsAt then flagsAt = o.w - tca.address end
    if o.op == 0x01 and o.w and flagsAt and not stride then stride = o.w end
    if o.op == 0xC9 and flagsAt and stride then break end
  end
  if not (flagsAt and stride and stride > flagsAt and stride < 16) then return nil end
  -- the table ends at the next top-level label in its bank
  local stop = 0x8000
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == tca.bank then
      local a = tonumber(loc[2])
      if a and a > tca.address and a < stop and not name:find("%.") then stop = a end
    end
  end
  local classes = {}
  local n = math.min(120, math.floor((stop - tca.address) / stride))
  for c = 1, n do
    local p = tca.address + (c - 1) * stride
    local i1, i2, f = byte(x, tca.bank, p), byte(x, tca.bank, p + 1), byte(x, tca.bank, p + flagsAt)
    if not (i1 and i2 and f) then break end
    classes[c] = { i1, i2, f }
  end
  local rows = {}
  for i = 0, 40 do
    local item = byte(x, ait.bank, ait.address + i * 3)
    if not item or item == 0xFF then break end
    local ptr = word(x, ait.bank, ait.address + i * 3 + 1)
    local label = ptr and H.labelOf(x, ait.bank, ptr, "^AI_Items%.")
    local kind = label and label:match("^AI_Items%.(.+)$")
    rows[#rows + 1] = { item = item, kind = kind }
  end
  -- each handler's operands in code order (bit n / cp n after Random / ld b, n)
  local rnd = sym(x, "Random")
  local own = { HealItem = { CheckQuarterHP = 1, CheckHalfOrQuarterHP = 1, UseHealItem = 1 },
    Status = { StatusCheckContext = 1, FailToxicCheck = 1 }, XItem = { notfirstturnout = 1 } }
  local function ops(label)
    local s = sym(x, "AI_Items." .. label)
    if not s then return nil end
    local out, afterRandom = {}, false
    for _, o in ipairs(H.decode(x, s.bank, s.address, 40, true)) do
      -- a handler ends where the next one starts (its own local labels go on)
      local at = o.pc ~= s.address and H.labelOf(x, s.bank, o.pc, "^AI_Items%.")
      if at and not (own[label] and own[label][at:match("^AI_Items%.(.+)$")]) then break end
      if o.op == 0xE6 then out[#out + 1] = { mask = o.b1 } end
      if o.op == 0xCB and o.b1 and o.b1 >= 0x40 and o.b1 < 0x80 then out[#out + 1] = { bit = math.floor((o.b1 - 0x40) / 8) } end
      if o.op == 0xCD and rnd and o.w == rnd.address then afterRandom = true end
      if o.op == 0xFE and afterRandom then out[#out + 1] = { cp = o.b1 } afterRandom = false end
      if o.op == 0x06 then out[#out + 1] = { heal = o.b1 } end
      if o.op == 0xC9 then break end
    end
    return out
  end
  local handlers = {}
  for _, k in ipairs({ "HealItem", "Status", "XItem", "FullRestore", "HyperPotion", "SuperPotion", "Potion",
      "MaxPotion", "FullHeal" }) do handlers[k] = ops(k) end
  return { classes = classes, rows = rows, handlers = handlers, flagsAt = flagsAt }
end
M._trainerItems150 = trainerItems150

function M.register(T)
  T.readers.polishedPC150 = polishedPC150
  T.readers.trainerItems150 = trainerItems150
end

return M
