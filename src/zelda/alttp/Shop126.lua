-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 126: A BOUGHT WARE IS HELD UP (ShopKeeper_GiveItem's receipt).
--
-- Every ware the clerk sells (the wares' routines, the bottle ware 0x0810EDB4,
-- the golden bee 0x0810F42C; also the Dark World bomb shop) ends in
-- ShopKeeper_GiveItem (0x0810EF44, Link's block 0x03002230):
--   * the receipt method byte (the literal of 0x0810EF50, +0x1776) =
--     `movs r0, #n` 0x0810EF54 (0: a person's gift -- Link holds it up, pose
--     row 1, Pose123);
--   * Link_ReceiveItem (bl 0x0810EF5A -> 0x080A1588): the receipt ancilla
--     0x22 with the person's timer (Gift121);
--   * the thanks message (the table at the literal of 0x0810EF6C [ware - 7])
--     through 0x080C9564 (bl 0x0810EF78), which opens it on the same frame;
--   * ShopKeeper_RapidTerminateReceiveItem (bl 0x0810EF7C -> 0x080B0214): every
--     ancilla slot (`movs r1, #4` 0x080B0216 down to 0) of type `cmp r0, #0x22`
--     (0x080B0224) gets its timer (the literal pair of 0x080B0218 /
--     0x080B021A: +0x1844, Gift121's field) = `movs r3, #n` 0x080B021E.
-- The receipt's logic (0x081183E4) counts that timer down only while the
-- game runs (the message's module stops the ancillae, Receipt120): `subs r0,
-- #1` 0x08118468, `cmp r0, #0` 0x08118470 -> its end (no message), `cmp r0,
-- #1` 0x08118474 -> the item's own message. A timer of 1 therefore reaches 0
-- on the first frame after the thanks text closes: the ware is held over
-- Link's raised hand for the whole thanks text and goes, without its own
-- message, as the text closes.
-- **Found**: the port's shop (Shop.lua / Shop122) gave the ware and opened
-- the thanks text with Link in his normal pose and nothing held.
-- Now the held receipt (Gift121.hold, placed by Gift125, Pose123's pose) with
-- the import's terminate timer; it ends the frame its timer reaches 0.
-- **Found too**: the bombs / arrows wares and the bomb shop's bag added their
-- count at once; Link_ReceiveItem puts them in the bomb / arrow fillers
-- (Receipt52: 0x31 +10, 0x44 stores 10, 0x28 +3) that Hud_RefillLogic turns
-- into one a frame, and the bomb shop first stores its own count in the bomb
-- filler (`movs r0, #n` 0x080DE99C, RomTables "price37"; Sprite_B5_BombShop,
-- whose bag also goes through ShopKeeper_GiveItem: `movs r1, #item`
-- 0x080DE9B8, bl 0x080DE9BA). Now the count Shop.lua / Townsfolk30 added is
-- taken back and the receipt goes through G:getItem (Receipt52's fillers).
-- And Link_ReceiveItem's item sound (sfx 0x7A at 0x080ACE82, every item but
-- 0x3E / 0x17 / the prizes) now plays for the wares that did not go through
-- G:getItem (the shields, the heart).
-- OURS: a ware without a menu icon (the shields, the heart, the arrows and
-- bombs refills) is drawn with its own shop picture (the clerk's
-- kShopKeeper_ItemWithPrice_Dmd entries above the price row) instead of the
-- cartridge's receipt picture (kReceiveItemGfx is not ported).

local bit = require("bit")
local band = bit.band

local M = { NAME = "shop126" }

M.SITES = {
  give = 0x0810EF44, methodLit = 0x0810EF50, method = 0x0810EF54, receiveCall = 0x0810EF5A, receive = 0x080A1588,
  msgCall = 0x0810EF78, msg = 0x080C9564, rapidCall = 0x0810EF7C, rapid = 0x080B0214,
  slots = 0x080B0216, baseLit = 0x080B0218, fieldLit = 0x080B021A, value = 0x080B021E, typeCmp = 0x080B0224,
  dec = 0x08118468, endCmp = 0x08118470, msgCmp = 0x08118474,
  bombItem = 0x080DE9B8, bombCall = 0x080DE9BA,   -- the bomb shop's bag (Sprite_B5_BombShop): `movs r1, #item`, bl GiveItem
}
M.LINK, M.METHOD, M.RECEIPT = 0x03002230, 0x1776, 0x22

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    method = imm8(rom, S.method, 0xFF00, 0x2000), slots = imm8(rom, S.slots, 0xFF00, 0x2100),
    value = imm8(rom, S.value, 0xFF00, 0x2300), anc = imm8(rom, S.typeCmp, 0xFF00, 0x2800),
    dec = imm8(rom, S.dec, 0xFF00, 0x3800), endAt = imm8(rom, S.endCmp, 0xFF00, 0x2800),
    msgAt = imm8(rom, S.msgCmp, 0xFF00, 0x2800),
  }
  local base, field = lit(rom, S.baseLit), lit(rom, S.fieldLit)
  local G121 = require("src.zelda.alttp.Gift121")
  local ok = t.method and t.slots and t.value and t.anc and t.dec and t.endAt and t.msgAt and base and field
    and lit(rom, S.methodLit) == M.METHOD
    and blTarget(rom, S.receiveCall) == S.receive and blTarget(rom, S.msgCall) == S.msg
    and blTarget(rom, S.rapidCall) == S.rapid
    and base + field == M.LINK + G121.TIMER and t.anc == M.RECEIPT
    and t.dec == 1 and t.endAt == 0 and t.msgAt == t.endAt + 1 and t.value >= 1
  if not ok then check(false, "shop126: ShopKeeper_GiveItem's receipt and its terminate timer") return {} end
  check(true, "shop126: ShopKeeper_GiveItem's receipt and its terminate timer")
  -- the bomb shop's bag goes through the same routine (its own text first; ware byte < 7: no thanks text)
  local bomb = blTarget(rom, S.bombCall) == S.give and imm8(rom, S.bombItem, 0xFF00, 0x2100) or nil
  return { method = t.method, value = t.value, endAt = t.endAt, msgAt = t.msgAt, bombItem = bomb }
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.value and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end

-- the ware's receipt item (Shop.ITEMS, Shop122's wares)
function M.itemOf(ware)
  local it = require("src.zelda.alttp.Shop").ITEMS[ware]
  return it and it.item
end

-- Receipt52's fillers are in place (its getItem turns the bombs / arrows receipts into them)
function M.fillers(game)
  local d = game.data and game.data.t
  return d and d.rcpt52 and d.rcpt52.bombs and game.getItem ~= nil and game.stats ~= nil
end

-- the held receipt after a purchase: Gift121's hold (Gift125's spot, Pose123's
-- pose while method 0), the terminate timer, no message of its own
function M.give(game, item)
  local t = T(game)
  if not (t and item) then return false end
  local had = game.receipt
  if had and not had.shop126 then return false end   -- (another receipt already running)
  require("src.zelda.alttp.Gift121").hold(game, item, nil)
  local r = game.receipt
  if not r then return false end
  r.t = t.value
  r.shop126 = true
  -- Link_ReceiveItem's item sound (0x080ACE82) unless a G:getItem played it this frame
  local played = false
  for _, e in ipairs(game.sfxLog or {}) do if e.frame == game.frame and e.ev == "itemGet" then played = true end end
  if not played then
    local ok = pcall(require("src.zelda.alttp.Sfx").play, game, "itemGet")
    if ok then game.shopSounds126 = (game.shopSounds126 or 0) + 1 end
  end
  r.held126 = t.method == 0
  game.shopHolds126 = (game.shopHolds126 or 0) + 1
  game.lastShop126 = { item = item, frame = game.frame, text = game.textBox ~= nil }
  return true
end

-- one game frame of a shop receipt (the cartridge's count); true when it ended
function M.step(game, r)
  local t = T(game)
  r.t = r.t - 1
  if r.t <= t.endAt then
    game.receipt = nil
    game.shopEnds126 = (game.shopEnds126 or 0) + 1
    game.lastShop126End = game.frame
    return true
  end
  if r.t == t.msgAt then
    -- (a longer terminate timer would reach the item's own message here)
    local msg = game.receiptMessage and game:receiptMessage(r.item)
    if msg then game:showMessage(msg) end
  end
  return false
end

-- the ware's own shop picture (the entries above the price row), or false
function M.drawWare(game, ware, x, y)
  local spr = game.spriteGfx and game:spriteGfx()
  if not spr then return false end
  local Shop = require("src.zelda.alttp.Shop")
  local list, first
  local t22 = game.data.t and game.data.t.shop122
  local np = spr.data.t and spr.data.t.npc
  local base = np and np.dmd and np.dmd.shopItems
  if base and #base == 35 and ware >= 7 and ware <= 13 then
    list, first = base, (ware - 7) * 5
  elseif t22 and t22.dmd and ware > 13 then
    list, first = t22.dmd, (ware - 14) * 5
  end
  if not list then return false end
  -- the price's digits sit on the row below the picture; the last entry above
  -- that row is the ware's shadow
  local sel = {}
  for i = 1, 5 do
    local e = list[first + i]
    if e and e[2] < 16 then sel[#sel + 1] = e end
  end
  sel[#sel] = nil
  if #sel == 0 then return false end
  local f = band(spr.info.flags3[Shop.TYPE + 1] or 0, 0x0F)
  -- the picture's left at the receipt's spot; its 16-line cell (a small
  -- picture sits in its lower half) from the spot's top, as the receipt's cell
  spr:drawDmd({ type = Shop.TYPE }, sel, 0, #sel, x - sel[1][1], y, f)
  return true
end

function M.install(G)
  if G.shop126Installed then return end
  G.shop126Installed = true
  local Shop = require("src.zelda.alttp.Shop")
  local upd0 = Shop.update
  function Shop.update(actors, a, lk, ...)
    local game = actors.game
    local n0 = game and game.shopBought or 0
    local st = game and game.stats
    local b0, a0 = st and st.bombs, st and st.arrows
    local res = upd0(actors, a, lk, ...)
    if game and a.shopItem and a.dead and (game.shopBought or 0) > n0 and on(game) then
      local it = Shop.ITEMS[a.shopItem]
      -- the bombs / arrows wares: Link_ReceiveItem's fillers (Receipt52), one a frame
      if it and (it.bombs or it.arrows) and it.item and M.fillers(game) then
        if it.bombs then st.bombs = b0 else st.arrows = a0 end
        game:getItem(it.item)
        game.fillWares126 = (game.fillWares126 or 0) + 1
      end
      if M.give(game, M.itemOf(a.shopItem)) then game.receipt.ware126 = a.shopItem end
    end
    return res
  end
  -- the bomb shop's bag (Townsfolk30's 0xB5 ware 1): its text opens, then the same receipt
  local P30 = require("src.zelda.alttp.Townsfolk30")
  local talk0 = P30.talk
  function P30.talk(game, a, ...)
    local n0 = game.bombsBought or 0
    local b0 = game.stats and game.stats.bombs
    local res = talk0(game, a, ...)
    local t = T(game)
    if a and a.type == 0xB5 and a.ware and (game.bombsBought or 0) > n0 and on(game) and t.bombItem then
      -- the bag: the bomb filler set to the shop's count (Townsfolk30 added it at once), then the receipt's own add
      local cnt = require("src.zelda.alttp.RomTables").get("price37")
      cnt = cnt and cnt.bombBagCount
      if cnt and M.fillers(game) then
        game.stats.bombs = b0
        game.bombFill = cnt
        game:getItem(t.bombItem)
        game.fillWares126 = (game.fillWares126 or 0) + 1
      end
      if M.give(game, t.bombItem) then game.receipt.bombWare126 = a end
    end
    return res
  end
  local ur0 = G.updateReceipt
  if ur0 then
    function G:updateReceipt(...)
      local r = self.receipt
      if r and r.shop126 and on(self) then
        if self.textBox then return true end
        M.step(self, r)
        return false
      end
      return ur0(self, ...)
    end
  end
  local dr0 = G.drawReceipt
  if dr0 then
    function G:drawReceipt(cx, cy, ...)
      local r = self.receipt
      if r and r.shop126 and r.bombWare126 and on(self) and not require("src.zelda.alttp.Menu").RECEIPT_SLOT[r.item] then
        -- OURS: the bag drawn with the bomb shop's own ware picture
        local spr = self.spriteGfx and self:spriteGfx()
        if spr then
          local w = r.bombWare126
          local keep = w.dead
          w.dead = nil
          require("src.zelda.alttp.Townsfolk30").draw(spr, w, r.x - cx, r.y - cy, self.frame or 0)
          w.dead = keep
          self.wareDraws126 = (self.wareDraws126 or 0) + 1
          return
        end
      end
      if r and r.shop126 and r.ware126 and on(self) then
        local Menu = require("src.zelda.alttp.Menu")
        local G125 = require("src.zelda.alttp.Gift125")
        if not Menu.RECEIPT_SLOT[r.item] and not G125.bottleValue(r.item) then
          if M.drawWare(self, r.ware126, r.x - cx, r.y - cy) then
            self.wareDraws126 = (self.wareDraws126 or 0) + 1
            return
          end
        end
      end
      return dr0(self, cx, cy, ...)
    end
  end
end

return M
