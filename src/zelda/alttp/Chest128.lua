-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 128: THE CHEST RECEIPT'S SPOT AND PICTURE, THE RUPEES' TURN, THE SWORDS' COLOURS.
--
-- The chest's spot. AncillaAdd_ItemReceipt (GBA 0x080AC8AC) reads the scratch
-- pair +0x1732 / +0x1733 at its start (0x080AC8E0, sb / sl) and, for method 1
-- (`cmp r0, #1` 0x080ACD7E, the method byte +0x1776), puts the receipt at
--   y = ((pos & (`movs r0, #0xFC` 0x080ACD9A << 5)) >> 4 (0x080ACDA0)) + the
--       room's base y (+0xBAA & 0xFF00) + (0xFF00 | the item's byte in the
--       table at the literal of 0x080ACDDA)
--   x = ((pos & `movs r0, #0x7E` 0x080ACDC2) << 2 (0x080ACDC6)) + the room's
--       base x (+0xBA8, written as (room & 0xF) << 9 at 0x080701DA) + the
--       item's byte in the table at the literal of 0x080ACDE6 (0x080ACF5E)
-- i.e. the tile's row * 8 + a small negative y, its column * 8 + 0 / 4 / 5.
-- The pair is the chest's tile: the small chest stores its own location
-- (dung_chest_locations & the literal of 0x08083F64, 0x08083F72), the big chest
-- (0x08083C08, called at 0x080846F0) its location + `adds r0, r7, #2`
-- (0x08083C96): one tile to the right of the big chest's left edge.
-- **Found**: the port started a chest's receipt at its own guess (the chest's
-- left edge, + 8 for a big chest, 4 px down) and drew the item-menu icon.
-- Now the cartridge's spot and Receipt127's picture (the spot is the picture's
-- top left, as the draw 0x081189A4 puts it).
--
-- The rupees' turn. The receipt's frame routine (0x08118898) turns a rupee
-- receipt (`subs r0, #0x34` 0x08118912 / `cmp r0, #2` 0x08118918): its count
-- (+0x1832, started at `movs r4, #9` 0x080ACC98) goes down a frame; below 0
-- the frame index (+0x1837, `cmp r1, #3` 0x0811893C wraps) steps, the count
-- takes the byte of the table at the literal of 0x08118946 and the picture the
-- byte of the table at the literal of 0x0811894E, loaded by 0x0812FC24 (the
-- word table less the literal of 0x0812FC2E in the sheet of the literal of
-- 0x0812FC3A -- checked equal to TransferItemReceiptToBuffer's own sheet and
-- offset for those pictures). The ancillae stand still under a text.
--
-- The swords' colours. gfx 6 / 0x18 (Receipt127's compares) with an item that
-- is not 0 (0x080ACC68) reload Link's sword (bl 0x080ACC6C -> 0x0812F250) and
-- Palette_Sword (bl 0x080ACC70 -> 0x081330EC): `movs r4, #3` + 1 colours
-- from the colour blob (the literal of 0x081330FE) at the sword palette table
-- (the literal of 0x081330EE, RomMap's swordPal) [the sword byte just given],
-- to OBJ colour (the literal of 0x08133106 - 0x02000A00) / 2 (row 5, col 8).
-- A negative palette byte is the ancilla's own (+0xDBB, started at `movs r1,
-- #5` 0x080ACCF2). Item `cmp r0, #0x53` (0x081189BE) is not drawn.
-- Left: palette bytes past the SNES's eight (receipts 0x4C-0x4F, the Four
-- Sword's, given only in the unported Palace of the Four Sword: GBA OBJ row 9
-- has four loaders, 0x081304D8 / 0x08130520 / 0x08130558 / 0x08130590), the
-- Master Sword's palette flash (item 1 with a method that is not 2; the
-- pedestal draws its own sword, Grove.lua).

local bit = require("bit")
local band, rshift, lshift = bit.band, bit.rshift, bit.lshift

local M = { NAME = "chest128" }

M.SITES = {
  methodCmp = 0x080ACD7E, yMask = 0x080ACD9A, yShift = 0x080ACDA0, xMask = 0x080ACDC2, xShift = 0x080ACDC6,
  yLit = 0x080ACDDA, xLit = 0x080ACDE6, smallMask = 0x08083F64, bigAdd = 0x08083C96,
  bigCall = 0x080846F0, bigOpen = 0x08083C08,
  animStart = 0x080ACC98, animWrap = 0x0811893C, animTimerLit = 0x08118946, animGfxLit = 0x0811894E,
  animLoadCall = 0x08118954, animLoad = 0x0812FC24, animSubLit = 0x0812FC2E, animSheetLit = 0x0812FC3A,
  swordGfxCall = 0x080ACC6C, swordGfx = 0x0812F250, swordPalCall = 0x080ACC70, swordPal = 0x081330EC,
  swordTabLit = 0x081330EE, swordCount = 0x081330FA, swordBlobLit = 0x081330FE, swordDstLit = 0x08133106,
  negPal = 0x080ACCF2, noDraw = 0x081189BE,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

-- `lsls rd, rm, #n` / `asrs rd, rm, #n`: n
local function shiftImm(rom, a, op)
  local h = rom:u16(a - 0x08000000)
  if band(h, 0xF800) ~= op then return nil end
  return band(rshift(h, 6), 31)
end
-- `adds rd, rn, #imm3`: imm3
local function addImm3(rom, a)
  local h = rom:u16(a - 0x08000000)
  if band(h, 0xFE00) ~= 0x1C00 then return nil end
  return band(rshift(h, 6), 7)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local RM = require("src.zelda.alttp.RomMap")
  local GR = require("src.zelda.alttp.Gear")
  local R127 = require("src.zelda.alttp.Receipt127")
  local count = (GR.OFF.giveValue - GR.OFF.giveAddr) / 4
  local t = {
    method = imm8(rom, S.methodCmp, 0xFF00, 0x2800),
    yMask = imm8(rom, S.yMask, 0xFF00, 0x2000), yMaskShift = shiftImm(rom, S.yMask + 2, 0x0000),
    yShift = shiftImm(rom, S.yShift, 0x1000),
    xMask = imm8(rom, S.xMask, 0xFF00, 0x2000), xShift = shiftImm(rom, S.xShift, 0x0000),
    bigAdd = addImm3(rom, S.bigAdd),
    animStart = imm8(rom, S.animStart, 0xFF00, 0x2400), animWrap = imm8(rom, S.animWrap, 0xFF00, 0x2900),
    swordCount = imm8(rom, S.swordCount, 0xFF00, 0x2400),
    negPal = imm8(rom, S.negPal, 0xFF00, 0x2100), noDraw = imm8(rom, S.noDraw, 0xFF00, 0x2800),
  }
  local yT, xT, small = lit(rom, S.yLit), lit(rom, S.xLit), lit(rom, S.smallMask)
  local tT, gT, sub, sheetP = lit(rom, S.animTimerLit), lit(rom, S.animGfxLit), lit(rom, S.animSubLit), lit(rom, S.animSheetLit)
  local swTab, blob, dst = lit(rom, S.swordTabLit), lit(rom, S.swordBlobLit), lit(rom, S.swordDstLit)
  local ok = t.method and t.yMask and t.yMaskShift and t.yShift and t.xMask and t.xShift and t.bigAdd
    and t.animStart and t.animWrap and t.swordCount and t.negPal and t.noDraw
    and yT and xT and small == 0x7FFF and tT and gT and sub and sheetP and swTab and blob and dst
    and blTarget(rom, S.bigCall) == S.bigOpen and blTarget(rom, S.animLoadCall) == S.animLoad
    and blTarget(rom, S.swordGfxCall) == S.swordGfx and blTarget(rom, S.swordPalCall) == S.swordPal
    and swTab == RM.sprites.swordPal + 0x08000000 and band(dst, 1) == 0 and dst >= 0x02000A00 and dst < 0x02000C00
    and blob == 0x02030600 and t.animWrap >= 1 and t.animWrap <= 8
  if ok then
    -- the tile masks / shifts: the row * 8 and the column * 8 of a 64-wide tile map word offset
    local ym = lshift(t.yMask, t.yMaskShift)
    ok = rshift(ym, t.yShift) == 0x1F8 and lshift(t.xMask, t.xShift) == 0x1F8 and t.bigAdd == 2
  end
  if ok then
    t.count = count
    t.yOff, t.xOff = {}, {}
    for i = 0, count - 1 do
      t.yOff[i + 1] = rom:u8(yT - 0x08000000 + i) - 256      -- 0xFF00 | byte
      t.xOff[i + 1] = rom:u8(xT - 0x08000000 + i)
    end
    t.frames, t.timers = {}, {}
    for i = 0, t.animWrap - 1 do
      t.frames[i + 1] = rom:u8(gT - 0x08000000 + i)
      t.timers[i + 1] = rom:u8(tT - 0x08000000 + i)
    end
    local s = sub < 0 and sub + 4294967296 or sub
    t.sub = (4294967296 - s) % 65536                   -- the loader adds a negative word (-> the offset subtracted)
    t.sheetPtr = sheetP
    t.swordCol = (dst - 0x02000A00) / 2
    -- the rupees' loader against TransferItemReceiptToBuffer's own words (Receipt127's rule)
    local okR = {}
    local p127 = R127.extract(rom, R, function(c) okR[#okR + 1] = c end)
    if not (p127 and p127.word and okR[1]) then ok = false end
    if ok then
      for _, g in ipairs(t.frames) do
        local w = p127.word[g + 1]
        if not w then ok = false break end
        local s = rshift(w, p127.shift) + p127.sheetAdd
        local ptr = rom:u32(RM.sprites.sheets + s * 4)
        if ptr ~= sheetP or band(w - t.sub, 0xFFFF) ~= band(w, p127.mask) then ok = false break end
      end
    end
  end
  if not ok then check(false, "chest128: the chest receipt's spot, the rupees' turn, the swords' colours") return {} end
  check(true, "chest128: the chest receipt's spot, the rupees' turn, the swords' colours")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.yOff and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end

-- the chest receipt's spot (room-local px) from the chest's tile (column, row) and the item
function M.spot(t, item, col, row, big)
  if big then col = col + t.bigAdd / 2 end
  local yo, xo = t.yOff[item + 1], t.xOff[item + 1]
  if not (yo and xo) then return nil end
  return col * 8 + xo, row * 8 + yo
end

function M.isRupee(t127, item)
  return t127.animFirst and item >= t127.animFirst and item - t127.animFirst <= t127.animSpan
end

-- one receipt frame of the rupees' turn
function M.tick(t, a)
  a.timer = a.timer - 1
  if a.timer < 0 then
    a.frame = a.frame + 1
    if a.frame >= t.animWrap then a.frame = 0 end
    a.timer = t.timers[a.frame + 1]
  end
end

-- the picture of a receipt: { sheet, off, wide, pal, shield, sword, gfx } ; "none" (not drawn) ; nil (left)
function M.picture(t, t127, sizeT, item, anim)
  if item == t.noDraw then return "none" end
  local g = t127.gfx[item + 1]
  if not g then return nil end
  if M.isRupee(t127, item) then g = t.frames[((anim and anim.frame) or 0) + 1] end
  local p = t127.pal[item + 1]
  if not p then return nil end
  if p < 0 then p = t.negPal end
  if p > t127.palCap then return nil end
  local w = t127.word[g + 1]
  if not w then return nil end
  return { sheet = rshift(w, t127.shift) + t127.sheetAdd, off = band(w, t127.mask), gfx = g,
           wide = (sizeT and sizeT[item + 1]) == t127.big, pal = p,
           shield = t127.shields[g] or false, sword = t127.swords[g] or false }
end

-- the given sword's level (kValueToGiveItemTo for an item given to the sword byte)
function M.swordLevel(game, item)
  local g = game.data and game.data.t and game.data.t.gear
  local v = g and g.addr and g.addr[item + 1] == 0x3D and g.value and g.value[item + 1]
  if v and v > 0 and v < 5 then return v end
  return require("src.zelda.alttp.Gear").swordType(game)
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

-- the receipt drawn at (x, y) on the screen; false when left to the older draws
function M.draw(game, r, x, y)
  local t = T(game)
  local R127 = require("src.zelda.alttp.Receipt127")
  local t127 = R127.T(game)
  local g125 = require("src.zelda.alttp.Gift125").T(game)
  if not (t and t127 and g125 and game.data.spr) then return false end
  local pic = M.picture(t, t127, g125.size, r.item, r.anim128)
  if pic == "none" then game.lastReceipt128 = { item = r.item, none = true, frame = game.frame } return true end
  if not pic then return false end
  local spr = game.shadowSprites and game:shadowSprites()
  if not spr then return false end
  local pal, lvl = R127.palette(game, spr, pic, r.item)
  if not pal then return false end
  local slvl
  if pic.sword then
    -- Palette_Sword (0x081330EC): the given sword's colours at row 5 col 8..
    slvl = M.swordLevel(game, r.item)
    local info = game.data.sprInfo
    local o = info and info.pal and info.pal.sword and info.pal.sword[slvl + 1]
    local c0 = t.swordCol - pic.pal * 16
    if o and game.data.blobColor and c0 >= 0 and c0 + t.swordCount <= 15 then
      for i = 0, t.swordCount do pal[c0 + i] = game.data:blobColor(0x300 + o + i) end
    end
  end
  game.receiptPics128 = game.receiptPics128 or {}
  local key = r.item .. "/" .. pic.gfx .. "/" .. pic.pal .. "/" .. tostring(lvl) .. "/" .. tostring(slvl) .. "/" .. tostring(spr.key) .. "/" .. tostring(spr)
  local im = game.receiptPics128[key]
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
    game.receiptPics128[key] = im
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(im, x, y)
  game.receiptDraws128 = (game.receiptDraws128 or 0) + 1
  game.lastReceipt128 = { item = r.item, x = x, y = y, gfx = pic.gfx, sheet = pic.sheet, off = pic.off, wide = pic.wide,
                          pal = pic.pal, sword = slvl, chest = r.chest128 or false, frame = game.frame }
  return true
end

function M.install(G)
  if G.chest128Installed then return end
  G.chest128Installed = true
  -- the chest's receipt at the cartridge's spot
  local start0 = G.startReceipt
  if start0 then
    function G:startReceipt(item, chest, ...)
      local had = self.receipt
      local res = start0(self, item, chest, ...)
      local r = self.receipt
      local t = T(self)
      if on(self) and chest and type(chest) == "table" and chest.x and chest.y and r and r ~= had and r.item == item
         and not (r.gift121 or r.dx125 or r.shop126 or r.piece124 or r.heart123) then
        local x, y = M.spot(t, item, chest.x, chest.y, chest.w == 4)
        if x then
          r.x, r.y, r.chest128 = x, y, true
          self.chestSpots128 = (self.chestSpots128 or 0) + 1
        end
      end
      return res
    end
  end
  -- the rupees' turn: one step a frame while the receipt runs (not under a text)
  local upd0 = G.updateReceipt
  if upd0 then
    function G:updateReceipt(...)
      local r = self.receipt
      local t = T(self)
      local t127 = require("src.zelda.alttp.Receipt127").T(self)
      if r and on(self) and t127 and not r.waiting and not self.textBox and M.isRupee(t127, r.item) then
        r.anim128 = r.anim128 or { timer = t.animStart, frame = 0 }
        M.tick(t, r.anim128)
      end
      return upd0(self, ...)
    end
  end
  local dr0 = G.drawReceipt
  if dr0 then
    function G:drawReceipt(cx, cy, ...)
      local r = self.receipt
      if r and (r.chest128 or r.shop126 or r.dx125) and not r.piece124 and on(self) and M.draw(self, r, r.x - cx, r.y - cy) then return end
      return dr0(self, cx, cy, ...)
    end
  end
end

return M
