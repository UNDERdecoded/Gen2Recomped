-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 127: THE RECEIPT'S OWN PICTURE (kReceiveItemGfx on the GBA).
--
-- AncillaAdd_ItemReceipt (GBA 0x080AC8AC) picks the receipt's picture once:
--   gfx = the item's byte in the table at the literal of 0x080ACC0C
--         (`cmp r4, #0xFF` 0x080ACC1A -> `movs r4, #0` 0x080ACC1E);
--   gfx 0x20 / 0x2D / 0x2E (`cmp r4, #n` 0x080ACC38 / 3C / 40: the shields)
--         first reload Link's shield and Palette_Shield (bl 0x080ACC48 ->
--         0x08133148: sprite palette 5's last four colours by the shield
--         byte just given);
--   TransferItemReceiptToBuffer(gfx) (bl 0x080ACC4E -> 0x0812FBC4): the word
--         at the literal of 0x0812FBC8 [gfx]: sheet = word >> 11 (0x0812FBD0)
--         + `adds r0, #n` 0x0812FBD8 in the sprite sheet table (the literal of
--         0x0812FBD6), byte offset = word & the literal of 0x0812FBD2; that
--         sheet unpacked (LZ77) to its 16-tile rows, two tiles (`movs r2,
--         #0x10` words, 0x0812FBEE) copied from the offset and two from the
--         next row (the literals of 0x0812FBE0 / 0x0812FBF4, 0x200 apart);
--   gfx 6 / 0x18 (`cmp r0, #n` 0x080ACC5A / 5E: the swords) also reload
--         Link's sword (left to the port's own draw).
-- The receipt's draw (0x081189A4) puts char `movs r4, #0x44` (0x08118A1E) at
-- the receipt's spot -- 16 x 16 when the picture-size byte is Gift125's big
-- value, else 8 x 8 with char `movs r3, #0x64` (0x08118A6A, one OBJ row
-- down) 8 lines below -- in the palette of the item's signed byte in the
-- table at the literal of 0x081189D2 (a SNES sprite palette up to `cmp r3,
-- #7` 0x081189E8; a negative one is the ancilla's own byte, a higher one a
-- GBA-only OBJ palette). The rupees (`subs r0, #0x34` 0x08118912, `cmp r0, #2`
-- 0x08118918) swap their picture every few frames through another loader.
-- **Found**: the port drew a receipt with its item-menu icon, and a ware
-- without one (the shields, the heart, the bombs / arrows refills) with the
-- clerk's own shop picture (Shop126, OURS).
-- Now a ware's receipt and a person's gift (the receipts Gift125 places) are
-- drawn with this picture: the sheet tiles from the import's sprite sheets,
-- the room's / area's sprite palette row (the shields' row 5 with the given
-- shield's colours). Left to the old draw: the swords' / rupees' pictures and
-- the palettes past the SNES's eight (the ancilla's byte, GBA-only rows).

local bit = require("bit")
local band, rshift, lshift = bit.band, bit.rshift, bit.lshift

local M = { NAME = "receipt127" }

M.SITES = {
  gfxLit = 0x080ACC0C, noneCmp = 0x080ACC1A, noneMov = 0x080ACC1E,
  shieldCmps = { 0x080ACC38, 0x080ACC3C, 0x080ACC40 }, shieldPalCall = 0x080ACC48, shieldPal = 0x08133148,
  loadCall = 0x080ACC4E, load = 0x0812FBC4, swordCmps = { 0x080ACC5A, 0x080ACC5E },
  wordLit = 0x0812FBC8, shift = 0x0812FBD0, maskLit = 0x0812FBD2, sheetsLit = 0x0812FBD6, sheetAdd = 0x0812FBD8,
  bufLit = 0x0812FBE0, buf2Lit = 0x0812FBF4, words = 0x0812FBEE,
  topChar = 0x08118A1E, lowChar = 0x08118A6A, palCap = 0x081189E8,
  animSub = 0x08118912, animCmp = 0x08118918,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

-- `lsrs rd, rm, #n`: n
local function lsrsImm(rom, a)
  local h = rom:u16(a - 0x08000000)
  if band(h, 0xF800) ~= 0x0800 then return nil end
  return band(rshift(h, 6), 31)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local G125 = require("src.zelda.alttp.Gift125")
  local RM = require("src.zelda.alttp.RomMap")
  local t = {
    none = imm8(rom, S.noneCmp, 0xFF00, 0x2C00), noneGfx = imm8(rom, S.noneMov, 0xFF00, 0x2400),
    shift = lsrsImm(rom, S.shift), sheetAdd = imm8(rom, S.sheetAdd, 0xFF00, 0x3000),
    words = imm8(rom, S.words, 0xFF00, 0x2200),
    top = imm8(rom, S.topChar, 0xFF00, 0x2400), low = imm8(rom, S.lowChar, 0xFF00, 0x2300),
    palCap = imm8(rom, S.palCap, 0xFF00, 0x2B00),
    animFirst = imm8(rom, S.animSub, 0xFF00, 0x3800), animSpan = imm8(rom, S.animCmp, 0xFF00, 0x2800),
    big = imm8(rom, 0x08118A52, 0xFF00, 0x2C00),
  }
  local gfxT, wordT, mask = lit(rom, S.gfxLit), lit(rom, S.wordLit), lit(rom, S.maskLit)
  local sheets, b1, b2 = lit(rom, S.sheetsLit), lit(rom, S.bufLit), lit(rom, S.buf2Lit)
  local sz, palT = lit(rom, G125.SITES.sizeLit), lit(rom, G125.SITES.palLit)
  local GR = require("src.zelda.alttp.Gear")
  local count = (GR.OFF.giveValue - GR.OFF.giveAddr) / 4
  t.shields, t.swords = {}, {}
  local ok = t.none and t.noneGfx and t.shift and t.sheetAdd and t.words and t.top and t.low and t.palCap
    and t.animFirst and t.animSpan and t.big and gfxT and wordT and mask and sheets and b1 and b2 and sz and palT
    and blTarget(rom, S.loadCall) == S.load and blTarget(rom, S.shieldPalCall) == S.shieldPal
    and sheets == RM.sprites.sheets + 0x08000000 and b2 - b1 == 0x200 and t.words == 16
    and t.low == t.top + 32 and palT == sz + count
  if ok then
    for _, a in ipairs(S.shieldCmps) do
      local v = imm8(rom, a, 0xFF00, 0x2C00)
      if not v then ok = false else t.shields[v] = true end
    end
    for _, a in ipairs(S.swordCmps) do
      local v = imm8(rom, a, 0xFF00, 0x2800)
      if not v then ok = false else t.swords[v] = true end
    end
  end
  if ok then
    t.mask, t.count = mask, count
    t.gfx, t.pal, t.word = {}, {}, {}
    local top = 0
    for i = 0, count - 1 do
      local g = rom:u8(gfxT - 0x08000000 + i)
      if g == t.none then g = t.noneGfx end
      t.gfx[i + 1] = g
      if g > top then top = g end
      local p = rom:u8(palT - 0x08000000 + i)
      t.pal[i + 1] = p >= 128 and p - 256 or p
    end
    local maxSheet = 0
    for g = 0, top do
      local w = rom:u16(wordT - 0x08000000 + g * 2)
      t.word[g + 1] = w
      local s = rshift(w, t.shift) + t.sheetAdd
      if s > maxSheet then maxSheet = s end
    end
    ok = maxSheet < RM.sprites.sheetCount and band(mask + 1, mask) == 0
  end
  if not ok then check(false, "receipt127: the receipt's own picture (kReceiveItemGfx, TransferItemReceiptToBuffer)") return {} end
  check(true, "receipt127: the receipt's own picture (kReceiveItemGfx, TransferItemReceiptToBuffer)")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.gfx and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end

-- the picture of a receipt item: { sheet, off, wide, palRow, shield } or nil (left to the old draw)
function M.picture(t, item, sizeT)
  local g = t.gfx[item + 1]
  if not g then return nil end
  if t.swords[g] then return nil end
  if item >= t.animFirst and item - t.animFirst <= t.animSpan then return nil end
  local p = t.pal[item + 1]
  if not p or p < 0 or p > t.palCap then return nil end
  local w = t.word[g + 1]
  if not w then return nil end
  return { sheet = rshift(w, t.shift) + t.sheetAdd, off = band(w, t.mask),
           wide = (sizeT and sizeT[item + 1]) == t.big, pal = p, shield = t.shields[g] or false }
end

local function rgb(c)
  return band(c, 31) / 31, band(rshift(c, 5), 31) / 31, band(rshift(c, 10), 31) / 31
end

local function blit(img, src, off, ox, oy, pal)
  for y = 0, 7 do
    for xb = 0, 3 do
      local b = src:byte(off + y * 4 + xb + 1) or 0
      local lo, hi = b % 16, math.floor(b / 16)
      if lo ~= 0 then local r, g, bb = rgb(pal[lo] or 0) img:setPixel(ox + xb * 2, oy + y, r, g, bb, 1) end
      if hi ~= 0 then local r, g, bb = rgb(pal[hi] or 0) img:setPixel(ox + xb * 2 + 1, oy + y, r, g, bb, 1) end
    end
  end
end

-- the given shield's level (kValueToGiveItemTo for an item given to the shield byte)
function M.shieldLevel(game, item)
  local g = game.data and game.data.t and game.data.t.gear
  if g and g.addr and g.addr[item + 1] == 0x3E and (g.value[item + 1] or 0) > 0 then return g.value[item + 1] end
  return require("src.zelda.alttp.Gear").shieldType(game)
end

-- the receipt picture's colours: the sprite palette row (16 colours)
function M.palette(game, spr, pic, item)
  local row = spr.pal and spr.pal[pic.pal]
  if not row then return nil end
  local pal = {}
  for i = 0, 15 do pal[i] = row[i] or 0 end
  local lvl
  if pic.shield then
    -- Palette_Shield (0x08133148): the given shield's four colours (Sprites' row 5 cols 12..15)
    local info = game.data.sprInfo
    lvl = M.shieldLevel(game, item)
    local o = info and info.pal and info.pal.shield and info.pal.shield[lvl + 1]
    if o and game.data.blobColor then
      for i = 0, 3 do pal[12 + i] = game.data:blobColor(0x300 + o + i) end
    end
  end
  return pal, lvl
end

-- the receipt drawn with its own picture at (x, y) on the screen; false when left to the old draw
function M.draw(game, item, x, y)
  local t = T(game)
  local g125 = require("src.zelda.alttp.Gift125").T(game)
  if not (t and g125 and game.data.spr) then return false end
  local pic = M.picture(t, item, g125.size)
  if not pic then return false end
  local spr = game.shadowSprites and game:shadowSprites()
  if not spr then return false end
  local pal, lvl = M.palette(game, spr, pic, item)
  if not pal then return false end
  game.receiptPics127 = game.receiptPics127 or {}
  local key = item .. "/" .. tostring(spr.key) .. "/" .. tostring(lvl) .. "/" .. tostring(spr)
  local im = game.receiptPics127[key]
  if not im then
    local src = game.data.spr
    local base = pic.sheet * 4096 + pic.off
    if base + 0x200 + 64 > #src then return false end
    local w = pic.wide and 16 or 8
    local img = love.image.newImageData(w, 16)
    for ty = 0, 1 do
      for tx = 0, (pic.wide and 1 or 0) do
        blit(img, src, base + ty * 0x200 + tx * 32, tx * 8, ty * 8, pal)
      end
    end
    im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    game.receiptPics127[key] = im
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(im, x, y)
  game.receiptDraws127 = (game.receiptDraws127 or 0) + 1
  game.lastReceipt127 = { item = item, x = x, y = y, sheet = pic.sheet, off = pic.off, wide = pic.wide, pal = pic.pal, frame = game.frame }
  return true
end

function M.install(G)
  if G.receipt127Installed then return end
  G.receipt127Installed = true
  local dr0 = G.drawReceipt
  if not dr0 then return end
  function G:drawReceipt(cx, cy, ...)
    local r = self.receipt
    -- a ware's receipt (Shop126) and a person's gift (placed by Gift125): the cartridge's spot is the picture's top left
    if r and (r.shop126 or r.dx125) and on(self) and M.draw(self, r.item, r.x - cx, r.y - cy) then return end
    return dr0(self, cx, cy, ...)
  end
end

return M
