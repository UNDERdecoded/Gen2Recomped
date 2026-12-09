-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 125: WHERE A PERSON'S GIFT IS HELD, AND THE BOTTLED GIFTS DRAWN.
--
-- AncillaAdd_ItemReceipt (GBA 0x080AC8AC), the path that is not a chest's
-- (0x080ACE88..0x080ACF68), works in Link's block (0x03002230) on scratch
-- words that 0x080ABA78 then copies into the receipt's y / x bytes:
--   x offset (the literal of 0x080ACE8A, +0x964) = `movs r0, #n` 0x080ACE90;
--     when the item's byte in the picture-size table (the literal of
--     0x080ACEA6) is not 0 -- a 16 px picture -- it is `movs r0, #n`
--     0x080ACED0 instead, or `movs r4, #0` 0x080ACE8E for the item of
--     `cmp r7, #i` 0x080ACEB2;
--   y offset (+0x960) = the literal of 0x080ACF10 (Piece124's yDef);
--   a method that is not 0 then replaces both from its own tables (Piece124);
--   x += Link's x (+0x16C4), y += Link's y (+0x16C0).
-- The receipt's picture (0x081189A4) is that same size table's entry: `cmp
-- r4, #n` 0x08118A52 -> one 16 x 16 OBJ, else a second 8 px OBJ 8 lines
-- below (`adds r1, #8` 0x08118968): an 8 x 16 picture. The draw reads the
-- table through the literal of 0x08118A28 (checked equal to the add's).
-- So a person's gift (method 0, and the falling prize's 3) is held with its
-- picture's centre the same distance right of Link's x whichever its width.
--
-- Round 121 guessed that spot (Link's x, 12 px above); Gift121.hold and
-- Piece124's second receipt now take it from the import.
-- Also: the bottled gifts (the potions bought from the cauldrons, the bee
-- shop's bottled wares) had no picture (Escape's drawReceipt only knows the
-- items with a menu slot of their own): they are drawn with the bottle
-- slot's menu icon at the value Gear.giveBottled stores.
-- OURS: the port draws a 16 px menu icon; for an 8 px picture it is drawn
-- 4 px left so that the centres match.
--
-- The GBA's receipts past the SNES's 76: the give tables
-- (kMemoryLocationToGiveItemTo at 0x16E344, kValueToGiveItemTo at 0x16E4A4,
-- Gear.lua) hold 88 entries -- the address table ends where the value table
-- starts --, and the picture tables are 88 apart (the literal of 0x081189D2,
-- the next table, is the size table + 88: checked). Gear.lua reads 76, so
-- receipt 0x51 (kPotionList's fourth entry on the GBA: the bee shop's
-- bottled fairy, ware 0x11) gave nothing: the rupees were taken and the
-- bottle stayed empty. A receipt past 76 whose value byte is negative (a
-- routine's, as the bottles') now goes to Gear.giveBottled, which fills the
-- first empty bottle by kBottleList / kPotionList (read at import).

local bit = require("bit")
local band = bit.band

local M = { NAME = "gift125" }

M.SITES = {
  xLit = 0x080ACE8A, xInit = 0x080ACE90, zero = 0x080ACE8E, sizeLit = 0x080ACEA6, itemCmp = 0x080ACEB2,
  wide = 0x080ACED0, yLit = 0x080ACF10, drawSizeLit = 0x08118A28, bigCmp = 0x08118A52, lowerAdd = 0x08118968,
  copy = 0x080ABA78, copyCall = 0x080ACF6E, palLit = 0x081189D2,
}
M.XFIELD, M.SNES = 0x964, 76

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    x = imm8(rom, S.xInit, 0xFF00, 0x2000), wideX = imm8(rom, S.wide, 0xFF00, 0x2000),
    wideItem = imm8(rom, S.itemCmp, 0xFF00, 0x2F00), wideItemX = imm8(rom, S.zero, 0xFF00, 0x2400),
    big = imm8(rom, S.bigCmp, 0xFF00, 0x2C00), lower = imm8(rom, S.lowerAdd, 0xFF00, 0x3100),
  }
  local sz, ydef = lit(rom, S.sizeLit), lit(rom, S.yLit)
  local ok = t.x and t.wideX and t.wideItem and t.wideItemX and t.big and t.lower
    and lit(rom, S.xLit) == M.XFIELD and sz and sz == lit(rom, S.drawSizeLit)
    and ydef and ydef >= 0x8000 and ydef < 0x10000 and blTarget(rom, S.copyCall) == S.copy
    and t.wideX ~= t.x
  local GR = require("src.zelda.alttp.Gear")
  local count = (GR.OFF.giveValue - GR.OFF.giveAddr) / 4
  ok = ok and count > M.SNES and lit(rom, S.palLit) == sz + count
  if ok then
    t.count = count
    t.yDef = ydef - 0x10000
    t.size = {}
    local wide = 0
    for i = 0, count - 1 do
      t.size[i + 1] = rom:u8(sz - 0x08000000 + i)
      if t.size[i + 1] ~= 0 then wide = wide + 1 end
    end
    -- the GBA's own receipts' value bytes (negative: a routine's)
    t.extra = {}
    for i = M.SNES, count - 1 do
      local v = rom:u8(GR.OFF.giveValue + i)
      t.extra[i + 1] = v >= 128 and v - 256 or v
    end
    -- both widths are used, and the compared item is a wide one
    ok = wide > 0 and wide < count and t.size[t.wideItem + 1] ~= 0
  end
  if not ok then check(false, "gift125: a person's gift's spot and picture size") return {} end
  check(true, "gift125: a person's gift's spot and picture size")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.size and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end

local function wide(t, item) return (t.size[item + 1] or 0) ~= 0 end

-- a person's gift's spot (method 0 / 3), Link at (lx, ly)
function M.spot(t, item, lx, ly)
  local dx = t.x
  if wide(t, item) then dx = (item == t.wideItem) and t.wideItemX or t.wideX end
  return lx + dx, ly + t.yDef
end

-- OURS: the port's 16 px menu icon over the cartridge's 8 px picture, centred
function M.drawDx(t, item)
  if wide(t, item) then return 0 end
  return -4
end

local function place(game, r)
  local t = T(game)
  if not (t and r) then return end
  r.x, r.y = M.spot(t, r.item, game.link.x, game.link.y)
  r.dx125 = M.drawDx(t, r.item)
  game.giftSpots125 = (game.giftSpots125 or 0) + 1
end
M.place = place

-- the bottle slot's value for a bottled item (Gear.giveBottled's), or nil
function M.bottleValue(item)
  local RT = require("src.zelda.alttp.RomTables")
  for j, b in ipairs(RT.get("gear.bottleList") or {}) do if b == item then return (j - 1) + 2 end end
  for j, b in ipairs(RT.get("gear.potionList") or {}) do if b == item then return (j - 1) + 3 end end
  return nil
end

-- the bottle slot's menu icon at value v (as Escape's drawReceipt draws a slot's icon)
local function drawBottle(game, v, x, y)
  if not (game.view and game.data.menus and game.data.ui) then return false end
  local R = require("src.zelda.alttp.RomMap")
  local tab = R.menu.bottleTab   -- the bottle slots' words by content (Menu:drawItems)
  if not tab then return false end
  local t = game.data.menus
  local a = tab + v * 8
  local words = { t:u16(a), t:u16(a + 2), t:u16(a + 4), t:u16(a + 6) }
  local Hud = require("src.zelda.alttp.Hud")
  game.hudPal = game.hudPal or Hud.palette(game.data, 0)
  if not game.receiptPal then
    game.receiptPal = {}
    for k, c in pairs(game.hudPal) do if c ~= 0 then game.receiptPal[k] = c end end
  end
  local im = game.view:hudImage(words, 2, 2, game.receiptPal, t:get("itemLang"))
  love.graphics.draw(im, x, y)
  return true
end

function M.install(G)
  if G.gift125Installed then return end
  G.gift125Installed = true
  local G121 = require("src.zelda.alttp.Gift121")
  local hold0 = G121.hold
  function G121.hold(game, item, msg, ...)
    local res = hold0(game, item, msg, ...)
    if on(game) and game.receipt and game.receipt.gift121 then place(game, game.receipt) end
    return res
  end
  local PI = require("src.zelda.alttp.Piece124")
  local cont0 = PI.startContainer
  if cont0 then
    function PI.startContainer(game, ...)
      local res = cont0(game, ...)
      if on(game) and game.receipt and game.receipt.piece124 then place(game, game.receipt) end
      return res
    end
  end
  -- the GBA's receipts past 76 with a routine's value: bottled (Gear.giveBottled)
  local get0 = G.getItem
  function G:getItem(id, ...)
    local r = get0(self, id, ...)
    local t = T(self)
    local v = t and t.extra and type(id) == "number" and t.extra[id + 1]
    if on(self) and v and v < 0 then
      local GR = require("src.zelda.alttp.Gear")
      local f0 = self.bottleFills or 0
      GR.giveBottled(self, id)
      if (self.bottleFills or 0) > f0 then self.gbaBottled125 = (self.gbaBottled125 or 0) + 1 end
    end
    return r
  end
  local dr0 = G.drawReceipt
  if dr0 then
    function G:drawReceipt(cx, cy, ...)
      local r = self.receipt
      if not (r and r.dx125 and on(self)) then return dr0(self, cx, cy, ...) end
      local Menu = require("src.zelda.alttp.Menu")
      if not Menu.RECEIPT_SLOT[r.item] and not r.piece124 then
        local v = M.bottleValue(r.item)
        if v and drawBottle(self, v, r.x + r.dx125 - cx, r.y - cy) then
          self.bottleDraws125 = (self.bottleDraws125 or 0) + 1
          return
        end
      end
      return dr0(self, cx - r.dx125, cy, ...)
    end
  end
end

return M
