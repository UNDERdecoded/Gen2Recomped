-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 139, read off the player's ROM.
--
-- GOLD / SILVER / CRYSTAL / PRISM (field.gen2RomTables.statBox139)
--   the battle level-up stats box GiveExperiencePoints prints once per gain:
--   its `ld hl, coord / ld b, rows / ld c, cols` (Prism: `ld bc, rows:cols`)
--   before `call Textbox`, then `ld hl, coord / ld bc, n` handed to
--   PrintTempMonStats; that routine's `ld de, names` (the "next"-separated
--   labels, decoded here), its `ld de, wTempMon<stat>` order, `ld bc, fmt`
--   (PrintNum's bytes / digits) and `ld de, n / add hl, de` row step
-- GOLD / SILVER / CRYSTAL (field.gen2RomTables.qty139)
--   the buy / sell / toss quantity box BuySellToss draws (the same reader
--   shape round 138 runs on Polished / Prism): the three MenuHeaders' coords,
--   BuySellToss_UpdateQuantityDisplay's `ld de, n / add hl, de / ld [hl], ch`
--   and `ld bc, fmt / call PrintNum`, BuySell_DisplaySubtotal's money
--   `ld bc, fmt / call PrintNum`, the joypad arm's `add a, n` step and
--   StandardMartAskPurchaseQuantity's `ld a, n` ceiling (buyMax: the money is
--   checked after the YES)
-- POLISHED (field.gen2RomTables.polished139)
--   tmIcon     LoadTMHMIcon's `ld hl, gfx` (+ bank from its farcall /
--              `ld a, BANK`) and the icon's tile count, and the TM palette
--              routine's `ld hl, table` indexed by the move's type
--   towerPals  the Battle Tower mart's palette pick (_CGB_BuyMenu's arm for
--              its mart type, already in polished138.martArt) -- kept as the
--              type id the runtime asks for
-- Nothing here holds cartridge data; opcode values are the SM83 ISA, the
-- party-struct stat order (attack, defense, speed, sp.atk, sp.def) a code
-- constant of the Gen 2 engine.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym
local P137 = require("src.import.Gen2Parity137")
local find = P137._find

local M = {}

local function w(c, i) return c[i] + c[i + 1] * 256 end
local function lohi(v) return v % 256, math.floor(v / 256) end

-- wTilemap; Prism's symbols do not name it, so ClearTileMapNoDelay's
-- `ld hl, map / ld bc, SCREEN_WIDTH * SCREEN_HEIGHT` gives it (as round 133 does)
local function tileMapBase(x)
  local tm = sym(x, "wTilemap", "wTileMap")
  if tm then return tm.address end
  local c = sym(x, "ClearTileMapNoDelay", "ClearTilemapNoDelay", "ClearTileMap", "ClearTilemap")
  if not c then return nil end
  local okD, d = pcall(H.decode, x, c.bank, c.address, 6, true)
  if not okD or type(d) ~= "table" then return nil end
  for i, o in ipairs(d) do
    if o.op == 0x21 then
      for k = 1, 2 do
        if d[i + k] and d[i + k].op == 0x01 and d[i + k].w == 360 then return o.w end
      end
    end
  end
  return nil
end

local function cellOf(x, addr)
  local base = tileMapBase(x)
  if not (base and addr) then return nil end
  local d = addr - base
  if d < 0 or d >= 360 then return nil end
  return { x = d % 20, y = math.floor(d / 20) }
end

local function isVanillaish(v)
  return v == "gold" or v == "silver" or v == "crystal" or v == "prism"
end

-- ------------------------------------------------------------ stats box
-- Gen 2's party-struct stat order (MON_ATK .. MON_SDF): engine constant
local MEM_ORDER = { "attack", "defense", "speed", "spatk", "spdef" }

local function names(x, bank, a)
  local rows, cur = {}, {}
  for i = 0, 80 do
    local c = byte(x, bank, a + i)
    if c == nil then return nil end
    -- "@" ends PlaceString; Prism's PlaceText string ends on "done" ($57)
    if c == 0x50 or c == 0x57 then break end
    if c == 0x4E then
      rows[#rows + 1] = table.concat(cur) cur = {}
    else
      local okG, g = pcall(P137._glyph, x, c)
      cur[#cur + 1] = (okG and g) or "?"
    end
  end
  if #cur > 0 then rows[#rows + 1] = table.concat(cur) end
  return #rows > 0 and rows or nil
end

local function statBox(x)
  if not isVanillaish(x.version) then return nil end
  local g, tb, ps = sym(x, "GiveExperiencePoints"), sym(x, "Textbox", "TextBox"), sym(x, "PrintTempMonStats")
  if not (g and tb and ps) then return nil end
  local tl, th = lohi(tb.address)
  local out
  local a = g.address
  for _ = 1, 4 do
    local p = find(x, g.bank, a, 0x400 - (a - g.address), { 0xCD, tl, th })
    if not p then break end
    local rows, cols, hl
    if byte(x, g.bank, p - 7) == 0x21 and byte(x, g.bank, p - 4) == 0x06 and byte(x, g.bank, p - 2) == 0x0E then
      hl, rows, cols = word(x, g.bank, p - 6), byte(x, g.bank, p - 3), byte(x, g.bank, p - 1)
    elseif byte(x, g.bank, p - 6) == 0x21 and byte(x, g.bank, p - 3) == 0x01 then
      hl, cols, rows = word(x, g.bank, p - 5), byte(x, g.bank, p - 2), byte(x, g.bank, p - 1)
    end
    local q, c = find(x, g.bank, p + 3, 3, { 0x21, false, false, 0x01, false, 0x00 })
    if hl and q then
      local box, at = cellOf(x, hl), cellOf(x, w(c, 1))
      if box and at then
        out = { box = { x = box.x, y = box.y, rows = rows, cols = cols }, at = at, spacing = c[3] }
        break
      end
    end
    a = p + 3
  end
  if not out then return nil end
  -- PrintTempMonStats
  local pn, cn = find(x, ps.bank, ps.address, 8, { 0x11, false, false })
  if not pn then return nil end
  out.labels = names(x, ps.bank, w(cn, 1))
  local order, addrs, lowest = {}, {}, nil
  local p = pn + 3
  for _ = 1, 8 do
    local q, c = find(x, ps.bank, p, 0x30 - (p - ps.address), { 0x11, false, false })
    if not q then break end
    local v = w(c, 1)
    if v >= 0xC000 and v < 0xE000 then
      addrs[#addrs + 1] = v
      if not lowest or v < lowest then lowest = v end
    end
    p = q + 3
  end
  if #addrs < 5 or not out.labels then return nil end
  for i, v in ipairs(addrs) do
    local k = MEM_ORDER[(v - lowest) / 2 + 1]
    if not k then return nil end
    order[i] = k
  end
  out.order = order
  local pf, cf = find(x, ps.bank, ps.address, 0x30, { 0x01, false, false, 0xCD })
  if not pf then pf, cf = find(x, ps.bank, ps.address, 0x30, { 0x01, false, false, 0x11 }) end
  if pf then out.digits, out.bytes = cf[1] % 32, cf[2] % 32 end
  local pr, cr = find(x, ps.bank, ps.address, 0x48, { 0x11, false, 0x00, 0x19 })
  if pr and cr[1] % 20 == 0 then out.rowStep = cr[1] / 20 end
  -- PlaceString's "next" goes down two rows (NextLineChar: SCREEN_WIDTH * 2)
  out.labelStep = 2
  return out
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

local function qty139(x)
  local v = x.version
  if v ~= "gold" and v ~= "silver" and v ~= "crystal" then return nil end
  local out = {
    toss = header(x, "TossItem_MenuHeader", "TossItem_MenuDataHeader"),
    buy = header(x, "BuyItem_MenuHeader", "BuyItem_MenuDataHeader"),
    sell = header(x, "SellItem_MenuHeader", "SellItem_MenuDataHeader"),
  }
  if not (out.toss and out.buy) then return nil end
  local pn = sym(x, "PrintNum")
  local joy, up, sub = sym(x, "BuySellToss_InterpretJoypad"), sym(x, "BuySellToss_UpdateQuantityDisplay"),
    sym(x, "BuySell_DisplaySubtotal")
  if not (pn and joy and up and sub) then return nil end
  local pl, ph = lohi(pn.address)
  -- the cell and its glyph: `ld de, n / add hl, de / ld [hl], ch`
  local p2, c2 = find(x, up.bank, up.address, 0x20, { 0x11, false, false, 0x19, 0x36, false })
  if not p2 then return nil end
  local n = w(c2, 1)
  out.dx, out.dy = n % 20, math.floor(n / 20)
  local okG, g = pcall(P137._glyph, x, c2[3])
  if okG and g then out.glyph = g end
  -- the count: `ld bc, fmt / call PrintNum`
  local p, c = find(x, up.bank, p2, 0x20, { 0x01, false, false, 0xCD, pl, ph })
  if not p then return nil end
  out.digits, out.zeros = c[1] % 32, c[2] >= 0x80
  -- the subtotal: `ld bc, fmt / call PrintNum` (money flag)
  local p3, c3 = find(x, sub.bank, sub.address, 0x30, { 0x01, false, false, 0xCD, pl, ph })
  if p3 then out.price = { digits = c3[1] % 32, bytes = c3[2] % 16, money = math.floor(c3[2] / 32) % 2 == 1 } end
  -- left / right: `ld a, [qty] / add a, n`
  local p4, c4 = find(x, joy.bank, joy.address, 0x80, { 0xFA, false, false, 0xC6, false })
  local n4 = p4 and c4[3]
  if n4 and n4 > 1 and n4 <= 100 then out.step = n4 end
  if not out.step then return nil end
  -- StandardMartAskPurchaseQuantity's `ld a, n / ld [max], a`: the box's
  -- ceiling, before any money check (CompareMoney runs after the YES)
  local ask = sym(x, "StandardMartAskPurchaseQuantity")
  if ask then
    local p5, c5 = find(x, ask.bank, ask.address, 8, { 0x3E, false, 0xEA })
    if p5 and c5[1] > 0 then out.buyMax = c5[1] end
  end
  return out
end

-- ------------------------------------------------------------ Polished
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

local function rgb(c)
  local r, g, b = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
  return { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5), math.floor(b * 255 / 31 + 0.5) }
end

-- LoadTMHMIcon: `ld hl, gfx / ld bc, bank:tiles / jr _LoadItemIcon`; the
-- palette LoadTMHMIconPalette builds: GetMoveProperty(`ld hl, MOVE_TYPE`) of
-- the machine's move, `ld hl, TMHMTypeIconPals` + type * 4 (two colours)
local function tmIcon(x)
  local li, lp = sym(x, "LoadTMHMIcon"), sym(x, "LoadTMHMIconPalette")
  local mv, ga = sym(x, "TMHMMoves"), sym(x, "GetMoveAttr")
  if not (li and lp and mv and ga) then return nil end
  local p, c = find(x, li.bank, li.address, 4, { 0x21, false, false, 0x01, false, false })
  if not p then return nil end
  local src, tiles, bank = w(c, 1), c[3], c[4]
  local okL, gfx = pcall(x.gen2LzAt, x, bank, src)
  if not (okL and type(gfx) == "table" and #gfx >= tiles * 16) then return nil end
  local hx = {}
  for i = 1, tiles * 16 do hx[#hx + 1] = string.format("%02x", gfx[i] or 0) end
  local out = { gfx = table.concat(hx), tiles = tiles, pal = {} }
  -- GetMoveAttr: `ld bc, rowSize / rst AddNTimes / ld a, BANK / call GetFarByte`
  local pg, cg = find(x, ga.bank, ga.address, 6, { 0x01, false, false })
  local pb, cb = find(x, ga.bank, ga.address, 10, { 0x3E, false })
  local pt, ct = find(x, lp.bank, lp.address, 8, { 0x21, false, false, 0xCD })
  local pp, cp = find(x, lp.bank, lp.address, 16, { 0x21, false, false, 0x4F })
  if not (pg and pb and pt and pp) then return out end
  local rowSize, moveBank, typeAt, pals = w(cg, 1), cb[1], w(ct, 1), w(cp, 1)
  for n = 1, 120 do
    local m = byte(x, mv.bank, mv.address + n - 1)
    if not m or m == 0 then break end
    -- GetMoveProperty's `dec a`: move ids are 1-based rows
    local t = byte(x, moveBank, typeAt + (m - 1) * rowSize)
    local c1, c2 = t and word(x, lp.bank, pals + t * 4), t and word(x, lp.bank, pals + t * 4 + 2)
    if c1 and c2 then out.pal[n] = { rgb(c1), rgb(c2) } end
  end
  return out
end

-- TMMart: `call ReadMart / call LoadStandardMenuHeader / ld hl, intro / call
-- MartTextbox / call BuyTMMenu / ld hl, bye / jp MartTextbox`; the rows
-- `db n, (db machine - 1, dw price) x n, db -1` of every Marts row laid out
-- that way; the dialog group (GetMartDialogGroup) of TMMart's type;
-- TMMartAskPurchaseQuantity's already-have line
local function tmMart(x)
  local t, d = sym(x, "TMMart"), sym(x, "OpenMartDialog.dialogs")
  local mtb, marts = sym(x, "MartTextbox"), sym(x, "Marts")
  if not (t and d and mtb and marts) then return nil end
  local mtype
  for i = 0, 15 do if word(x, d.bank, d.address + i * 2) == t.address then mtype = i break end end
  if not mtype then return nil end
  local out = { type = mtype, rows = {} }
  local ml, mh = lohi(mtb.address)
  local texts, a = {}, t.address
  for _ = 1, 2 do
    local p = find(x, t.bank, a, 0x20, { 0x21, false, false, false, ml, mh })
    if not p then break end
    local op = byte(x, t.bank, p + 3)
    if op == 0xCD or op == 0xC3 then texts[#texts + 1] = word(x, t.bank, p + 1) end
    a = p + 6
  end
  if #texts < 2 then return nil end
  out.intro, out.comeAgain = text(x, t.bank, texts[1]), text(x, t.bank, texts[2])
  local okG, ptrs, _, gb = pcall(require("src.import.Gen2Marts130").group, x, mtype)
  if okG and ptrs then
    out.lines = { howMany = text(x, gb, ptrs[1]), final = text(x, gb, ptrs[2]), noMoney = text(x, gb, ptrs[3]),
      packFull = text(x, gb, ptrs[4]), thanks = text(x, gb, ptrs[5]) }
  end
  local ah = sym(x, "TMMartAskPurchaseQuantity.AlreadyHaveTMText")
  if ah then out.alreadyHave = text(x, ah.bank, ah.address) end
  -- UpdateTMHMDescriptionAndOwnership: `ld de, Owned / jr c / ld de, Unowned`
  -- then `.GotString: ld hl, coord / rst PlaceString`
  local own, unown, got = sym(x, "OwnedTMString"), sym(x, "UnownedTMString"),
    sym(x, "UpdateTMHMDescriptionAndOwnership.GotString")
  if own and unown and got then
    local pg, cg = find(x, got.bank, got.address, 2, { 0x21, false, false })
    local at = pg and cellOf(x, w(cg, 1))
    local okA, so = pcall(P137._str, x, own.bank, own.address)
    local okB, su = pcall(P137._str, x, unown.bank, unown.address)
    if at and okA and so and okB and su then out.owned = { x = at.x, y = at.y, yes = so, no = su } end
  end
  -- the rows: a Marts entry whose `db n` is followed by n three-byte rows
  -- and the -1 end
  for i = 0, 127 do
    local ptr = word(x, marts.bank, marts.address + i * 2)
    if not ptr or ptr < 0x4000 or ptr >= 0x8000 then break end
    local n = byte(x, marts.bank, ptr)
    if n and n > 0 and n < 40 and byte(x, marts.bank, ptr + 1 + n * 3) == 0xFF then
      local rows, okRows = {}, true
      for k = 0, n - 1 do
        local m, pr = byte(x, marts.bank, ptr + 1 + k * 3), word(x, marts.bank, ptr + 2 + k * 3)
        if not (m and pr) or m >= 0xFF then okRows = false break end
        rows[#rows + 1] = { machine = m + 1, price = pr }
      end
      if okRows then out.rows[i] = rows end
    end
  end
  return out.intro and out.comeAgain and out or nil
end

local function polished139(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  for k, f in pairs({ tmIcon = tmIcon, tmMart = tmMart }) do
    local ok, v = pcall(f, x)
    if ok and v then out[k] = v end
  end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.statBox139 = statBox
  T.readers.qty139 = qty139
  T.readers.polished139 = polished139
end
M._statBox, M._qty139, M._polished139 = statBox, qty139, polished139
return M
