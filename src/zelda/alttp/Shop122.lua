-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 122: SHOP 13 (THE DARK WORLD'S BEE SHOP), WARES 0x10-0x12, BOTTLED WARES SOLD.
--
-- SpritePrep_Shopkeeper (0x0810E1AC) knows 14 rooms (the room-byte list at
-- the literal of 0x0810E1EC, `cmp r4, #13` 0x0810E206); the port's list had
-- the first 13. The 14th (room low byte 0x28: room 0x128, entrance 0x88 in
-- the Village of Outcasts, a room the GBA added) lays out (its routine from
-- the table at the literal of 0x0810E1F4, run at import as Shop120 does) the
-- bee (ware 0xD), ware 0x10 -- or ware 0x12 once the save byte at the
-- literal of 0x0810F22C is set -- and ware 0x11. The wares (their routines
-- from the table at the literal of 0x0810EF1E):
--   * 0x11 (0x0810F41C): the bottle ware 0x0810EDB4 with index `movs r1, #i`
--     (0x0810F422): an empty bottle (0x080C99F8) or message `movs r1, #n;
--     lsls #1` (0x0810EE18); the price (s16 of the table at the literal of
--     0x0810EE20 [i * 4]) or message (literal of 0x0810EE36); then the
--     rupees paid and receipt (byte of the table at the literal of 0x0810EE62
--     [i * 4]) through 0x0810EF44: Link_ReceiveItem, the thanks message
--     (the table at the literal of 0x0810EF6C [ware - 7]);
--   * 0x12 (0x0810F42C): the same checks with its own price (`subs r0, #n`
--     0x0810F456 / `movs r0, #n` 0x0810F474) and receipt (`movs r1, #n`
--     0x0810F488): the golden bee;
--   * 0x10 (0x0810F3D8): not sold -- R shows message `movs r5, #n; lsls #1`
--     (0x0810F3E0), one more while the clerk's state is `cmp r0, #2`
--     (0x0810F3F4).
-- The clerk (0x0810E38A..0x0810E412): in this room (0x0810F0E0: `cmp r0,
-- #0x28`) with a golden bee in a bottle (0x080D1050: a bottle byte with bit
-- `lsrs r1, r1, #3` set) and the byte not set, he greets with message (the
-- literal of 0x0810E3BE) instead; showing it sets the byte (literal of
-- 0x0810E40A) and his state `movs r0, #2`: the golden bee is then for sale.
-- The receipts fill the first empty bottle with kPotionList's index + 3
-- (Gear.giveBottled); the GBA's list has a sixth entry (the golden bee,
-- bottle value 8) the port's RomTables list stops before -- read here.
-- The wares' pictures: kShopKeeper_ItemWithPrice_Dmd (the literal of
-- 0x0810F044) has 5 entries a ware for wares 7..0x12; the port's import read
-- 35 (7..0xD); the 25 after are read here.
-- Also: the bottled wares (the red potion 7, the bee 0xD, 0x11, 0x12) are now
-- sold (Shop.lua's buy refused every one with the no-bottle message: anchored
-- call M.buyBottle).
-- OURS: as Shop.lua, a bought ware is gone; the clerk's state 2 lasts while
-- the room is loaded (game.rareBee122Room).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "shop122" }

M.SITES = {
  rooms = 0x0810E1EC, last = 0x0810E206, tab = 0x0810E1F4, altLit = 0x0810F22C,
  wareTab = 0x0810EF1E, bottleWare = 0x0810EDB4,
  w11idx = 0x0810F422, w11call = 0x0810F424,
  noBottle = 0x0810EE18, priceLit = 0x0810EE20, poorLit = 0x0810EE36, itemLit = 0x0810EE62,
  w12sub = 0x0810F456, w12price = 0x0810F474, w12item = 0x0810F488,
  w10msg = 0x0810F3E0, w10state = 0x0810F3F4,
  clerkMsg = 0x0810E3BE, clerkFlag = 0x0810E40A, clerkState = 0x0810E410,
  roomCmp = 0x0810F0EC, beeShift = 0x080D1066,
  giveLit = 0x0810EF6C, dmdLit = 0x0810F044,
  potionList = 0x16E51F,   -- (file offset of kPotionList, as RomTablesSpec "gear.potionList")
}
M.FIRST_WARE, M.LAST_WARE, M.PORT_DMD = 7, 0x12, 35
M.WARES = { talk = 0x10, bottle = 0x11, gold = 0x12 }

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, op) local h = rom:u16(off(a)); if band(h, 0xF800) ~= op then return nil end return band(h, 0xFF) end
-- movs rX, #n ; lsls rX, rX, #s
local function shifted(rom, a)
  local n = imm(rom, a, 0x2000)
  local h = rom:u16(off(a) + 2)
  if not n or band(h, 0xF800) ~= 0x0000 then return nil end
  return n * 2 ^ band(rshift(h, 6), 31)
end
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end
local function bmg(n) return require("src.zelda.alttp.Text").bmgIndex(n) end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local S120 = require("src.zelda.alttp.Shop120")
  local rooms, tab, last = lit(rom, S.rooms), lit(rom, S.tab), imm(rom, S.last, 0x2800)
  local alt, wt = lit(rom, S.altLit), lit(rom, S.wareTab)
  local ok = rooms and tab and last and alt and wt and alt >= 0x02000000 and alt < 0x02040000
  local t = {}
  if ok then
    t.index = last                                   -- the last shop (13)
    t.room = rom:u8(off(rooms) + last)
    local fn = rom:u32(off(tab) + last * 4)
    local w0 = S120.run(rom.data, fn, { [alt] = 0 })
    local w1 = S120.run(rom.data, fn, { [alt] = 1 })
    ok = w0 and w1 and w0[1] and w0[2] and w0[3] and w1[2] and true
    if ok then t.wares, t.alt, t.altByte = w0, w1, alt end
  end
  if ok then
    local W = M.WARES
    local fn10, fn11, fn12 = rom:u32(off(wt) + W.talk * 4), rom:u32(off(wt) + W.bottle * 4), rom:u32(off(wt) + W.gold * 4)
    -- the sites belong to these routines
    ok = fn10 - fn10 % 2 < S.w10msg and S.w10msg < fn10 + 0x20 and fn11 - fn11 % 2 + 6 == S.w11idx
         and fn12 - fn12 % 2 < S.w12sub and S.w12item < fn12 + 0x80 and blTarget(rom, S.w11call) == S.bottleWare
         and S.bottleWare < S.priceLit and S.itemLit < S.bottleWare + 0xC0
    local idx = imm(rom, S.w11idx, 0x2000)
    local priceTab, itemTab = lit(rom, S.priceLit), lit(rom, S.itemLit)
    ok = ok and idx and priceTab and itemTab
    if ok then
      local p = rom:u16(off(priceTab) + idx * 4)
      if p >= 0x8000 then p = p - 0x10000 end
      t.bottle = { index = idx, price = p, item = rom:u8(off(itemTab) + idx * 4) }
      local sub, mv = imm(rom, S.w12sub, 0x3800), imm(rom, S.w12price, 0x2000)
      t.gold = { price = mv, item = imm(rom, S.w12item, 0x2000) }
      t.talk = { msg = shifted(rom, S.w10msg), state = imm(rom, S.w10state, 0x2800) }
      t.noBottle, t.poor = shifted(rom, S.noBottle), lit(rom, S.poorLit)
      ok = sub and mv and sub == mv and t.gold.item and t.talk.msg and t.talk.state and t.noBottle and t.poor and p > 0
    end
  end
  -- the clerk's rare-bee line
  if ok then
    t.clerk = { msg = lit(rom, S.clerkMsg), flag = lit(rom, S.clerkFlag), state = imm(rom, S.clerkState, 0x2000),
                room = imm(rom, S.roomCmp, 0x2800), beeBit = imm(rom, S.beeShift, 0x0800) }
    local h = rom:u16(off(S.beeShift))
    t.clerk.beeBit = band(h, 0xF800) == 0x0800 and band(rshift(h, 6), 31) or nil
    ok = t.clerk.msg and t.clerk.flag == t.altByte and t.clerk.state and t.clerk.room == t.room and t.clerk.beeBit
         and t.clerk.state == t.talk.state
  end
  -- the thanks messages (wares 7..0x12), the potion list's sixth entry, the pictures after the port's 35
  if ok then
    local gt = lit(rom, S.giveLit)
    local dt = lit(rom, S.dmdLit)
    ok = gt and dt
    if ok then
      t.give = {}
      for w = M.FIRST_WARE, M.LAST_WARE do t.give[w] = rom:u16(off(gt) + (w - M.FIRST_WARE) * 2) end
      t.potion6 = rom:u8(S.potionList + 5)
      t.dmd = {}
      local n = (M.LAST_WARE - M.FIRST_WARE + 1) * 5
      for i = M.PORT_DMD, n - 1 do
        local p = off(dt) + i * 8
        local x, y = rom:u16(p), rom:u16(p + 2)
        t.dmd[#t.dmd + 1] = { x >= 0x8000 and x - 0x10000 or x, y >= 0x8000 and y - 0x10000 or y, rom:u8(p + 4), rom:u8(p + 5), rom:u8(p + 7) }
      end
      ok = #t.dmd == n - M.PORT_DMD and t.give[t.wares[3]] and t.give[t.alt[2]]
    end
  end
  if not ok then check(false, "shop122: shop 13 and wares 0x10-0x12") return {} end
  check(true, "shop122: shop 13 and wares 0x10-0x12")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.wares and t
end
M.T = T

local BOTTLES = { 0x25, 0x2B, 0x31, 0x37 }
M.BOTTLES = BOTTLES
local function inv(game) return require("src.zelda.alttp.Menu").inventory(game) end
function M.emptyBottle(game)
  local iv = inv(game)
  for _, k in ipairs(BOTTLES) do if (iv[k] or 0) == 2 then return k end end
  return nil
end
function M.goldenBee(game, t)
  local iv = inv(game)
  local v = 0
  for _, k in ipairs(BOTTLES) do v = bit.bor(v, iv[k] or 0) end
  return band(rshift(v, t.clerk.beeBit), 1) ~= 0
end
local function flagSet(game) return game.progress and game.progress.rareBee122 == true end

-- Shop.ITEMS / WHERE / GIVE_MSG / WARES[13] from the import
function M.bind(game)
  local t = T(game)
  if not t or M.disabled then return end
  local Shop = require("src.zelda.alttp.Shop")
  if M.bound ~= t then
    M.bound = t
    Shop.ITEMS[M.WARES.talk] = { talk = true, cost = 0, ware122 = true }
    Shop.ITEMS[M.WARES.bottle] = { item = t.bottle.item, bottle = true, cost = t.bottle.price, ware122 = true }
    Shop.ITEMS[M.WARES.gold] = { item = t.gold.item, bottle = true, cost = t.gold.price, ware122 = true }
    for w, v in pairs(t.give) do
      if Shop.GIVE_MSG[w] == nil and v ~= 0xFFFF then Shop.GIVE_MSG[w] = bmg(v) end
    end
    require("src.zelda.alttp.Shop120").bound = nil   -- the wares bound again with the new items
  end
  if #Shop.WHERE == t.index then Shop.WHERE[t.index + 1] = t.room end
  -- the golden bee for sale once the clerk has seen one (the save byte)
  local W = Shop.WARES
  local want = flagSet(game) and t.alt or t.wares
  local cur = W[t.index]
  if require("src.zelda.alttp.Shop120").bound and (not cur or cur[2] ~= want[2]) then
    W[t.index] = { want[1], want[2], want[3] }
  end
end

-- Shop.lua's buy for a bottled ware or the talk ware (true when handled here)
function M.buyBottle(game, actors, a, it)
  local t = T(game)
  if M.disabled or not t then return false end
  local Shop = require("src.zelda.alttp.Shop")
  local st = game.stats
  if it.talk then
    local n = t.talk.msg + ((game.rareBee122Room ~= nil and game.rareBee122Room == game.interior) and 1 or 0)
    game:showMessage(bmg(n))
    game.wareTalks122 = (game.wareTalks122 or 0) + 1
    return true
  end
  if not it.bottle then return false end
  local b = M.emptyBottle(game)
  if not b then game:showMessage(bmg(t.noBottle)) return true end
  if (st.rupees or 0) < it.cost then game:showMessage(bmg(t.poor)) return true end
  st.rupees = st.rupees - it.cost
  local before = inv(game)[b]
  game:getItem(it.item)
  -- the golden bee: kPotionList's sixth entry (bottle value 3 + 5)
  if inv(game)[b] == before and it.item == t.potion6 then
    local p = game.progress
    p.inv = p.inv or {}
    p.inv[b], p.inv[tostring(b)] = 3 + 5, nil
  end
  a.dead = true
  game.shopBought = (game.shopBought or 0) + 1
  game.bottleWares122 = (game.bottleWares122 or 0) + 1
  game.shopLog = game.shopLog or {}
  game.shopLog[#game.shopLog + 1] = { ware = a.shopItem, cost = it.cost, room = actors.inside and actors.inside.room }
  local msg = Shop.GIVE_MSG[a.shopItem]
  if msg then game:showMessage(msg) end
  return true
end

function M.install(G)
  if G.shop122Installed then return end
  G.shop122Installed = true
  local up0 = G.update
  function G:update(dt, ...)
    if T(self) and not M.disabled then M.bind(self) end
    return up0(self, dt, ...)
  end
  -- the clerk's rare-bee greeting
  local show0 = G.showMessage
  function G:showMessage(n, ...)
    local t = T(self)
    local Shop = require("src.zelda.alttp.Shop")
    if t and not M.disabled and n == Shop.MSG_HELLO and self.state == "room" and self.interior
       and band(self.interior.room, 0xFF) == t.clerk.room and not flagSet(self) and M.goldenBee(self, t) then
      self.progress.rareBee122 = true
      self.rareBee122Room = self.interior   -- (the clerk's state 2: this visit)
      self.rareBees122 = (self.rareBees122 or 0) + 1
      return show0(self, bmg(t.clerk.msg), ...)
    end
    return show0(self, n, ...)
  end
  -- the pictures of wares 0xE..0x12 (after the port's 35 entries)
  local Shop = require("src.zelda.alttp.Shop")
  local draw0 = Shop.draw
  function Shop.draw(spr, a, x, y, frame, game)
    local t = game and T(game)
    local w = a.shopItem
    if t and not M.disabled and w and w >= M.FIRST_WARE + M.PORT_DMD / 5 and t.dmd then
      local f = band(spr.info.flags3[Shop.TYPE + 1] or 0, 0x0F)
      spr:drawDmd(a, t.dmd, (w - M.FIRST_WARE - M.PORT_DMD / 5) * 5, 5, x, y, f)
      return true
    end
    return draw0(spr, a, x, y, frame, game)
  end
end

return M
