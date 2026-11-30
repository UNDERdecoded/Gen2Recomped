-- Round 113: the Goron Merchant's Kinstone shop in Hyrule Town (after world event 16 brings him).  His script
-- (script_GoronMerchant, read from the ROM) called four natives no round had ported -- sub_08069684 (the shop
-- manager), sub_080696B0, sub_08069660 (the price text) and GoronMerchant_TryToBuyKinstone ($08069718) -- and the
-- port had no GORON_MERCHANT_SHOP_MANAGER ($31): no Kinstones lay on his mat and he could sell nothing.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/npc/goronMerchant.c, src/manager/goronMerchantShopManager.c,
-- src/object/itemForSale.c sub_080819B4, data/scripts/hyruleTown/script_GoronMerchant.inc):
--   sub_08069684: FindEntityByID(MANAGER, GORON_MERCHANT_SHOP_MANAGER, 8) == NULL -> a new manager $31 (list 8).
--   sub_080696B0: gRoomVars.shopItemType = 0.
--   sub_08069660: MessageNoOverlap(TEXT_STOCKWELL $1C), gMessage.rupees = GoronMerchant_GetSalePrice.
--   GetSalePrice: kinstoneType = shopItemType2 > $70 ? (> $72 ? 2 : 1) : 0; restock = the last set of
--     GORON_KAKERA_LV2 .. LV5 (1 .. 4, else 0); sKinstonePrices[restock * 3 + kinstoneType] (u16, from the ROM).
--   TryToBuyKinstone: price <= rupees -> GetAmountInKinstoneBag(shopItemType2) < 99 -> ModRupees(-price),
--     InitItemGetSequence(ITEM_KINSTONE, shopItemType2, 0), shopItemType / shopItemType2 = 0, condition 1;
--     a full bag -> TEXT_STOCKWELL $1F, condition 0; too few rupees -> TEXT_STOCKWELL $1E, condition 0;
--     gActiveScriptInfo.flags |= 1.
--   GoronMerchantShopManager_Main, the first frame: CheckGoronKakera (L, M and R all set and the next level's
--     LVn_CLEAR set -> GORON_KAKERA_LV(n+1), L / M / R cleared); for each slot 0 .. 2 whose GORON_KAKERA_L + slot
--     is clear: CreateObject(SHOP_ITEM, ITEM_KINSTONE, Random() % numTypes + minType) at shopSpawnData's x / y
--     (room origin), timer 1, subtimer = slot, layer 1, parent = the manager, itemActive[slot] = 1.  Every frame:
--     a slot whose item set itemActive to $FF (sold: itemForSale.c sub_080819B4 while shopItemType is 0) sets
--     GORON_KAKERA_L + slot.  shopSpawnData (minType, numTypes, x, y) is read from the ROM.
--   ScriptCommand_PlayerDropHeldObject ($0807F83C, also unported): PlayerDropHeldObject.
-- The tables come from the player's ROM: RomTablesCat "GoronShop113.SPAWN" / "GoronShop113.PRICES" (address +
-- checksum only).  Listed in R27A.MODULES.
-- SIMPLIFIED: the manager runs from the module's frame hook (the cartridge's manager list order is not modelled).
local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = {}

local RT = require("src.zelda.tmc.RomTables")
M.SPAWN = RT.t("GoronShop113.SPAWN")   -- shopSpawnData[3] { minType, numTypes, x, y }
M.PRICES = RT.t("GoronShop113.PRICES") -- sKinstonePrices[15]

M.MANAGER = 0x31                       -- GORON_MERCHANT_SHOP_MANAGER
M.SHOP_ITEM = 0x02                     -- ITEM_FOR_SALE (Shop45)
M.ITEM_KINSTONE = 0x5C
M.TEXT_STOCKWELL = 0x2C
M.MSG_PRICE, M.MSG_POOR, M.MSG_FULL = 0x1C, 0x1E, 0x1F
-- global flags (include/flags.h)
M.LV_CLEAR = { 0x02, 0x03, 0x04, 0x05 } -- LV1_CLEAR .. LV4_CLEAR
M.KAKERA_LV = { 0x3E, 0x3F, 0x40, 0x41 } -- GORON_KAKERA_LV2 .. LV5
M.KAKERA_L = 0x42                       -- GORON_KAKERA_L, M = $43, R = $44

M.A_GET_PRICE, M.A_MAKE_MGR, M.A_CLEAR, M.A_BUY = 0x08069660, 0x08069684, 0x080696B0, 0x08069718

local function gflag(f, n) return f:flag("global", n) end
local function setG(f, n, v) f:setFlag("global", n, v) end
local function msg(f, e, lo) f:message(M.TEXT_STOCKWELL * 256 + lo, e) end
local function rand(f) return require("src.zelda.tmc.Story27Town").rand(f) end

-- GoronMerchant_GetSalePrice
function M.priceOf(f, item2)
  local t = item2 or f.shopItem2 or 0
  local k = 0
  if t > 0x70 then k = 1 end
  if t > 0x72 then k = 2 end
  local r = 0
  for i, fl in ipairs(M.KAKERA_LV) do if gflag(f, fl) then r = i end end
  return M.PRICES[r * 3 + k] or 0
end

-- CheckGoronKakera
function M.checkKakera(f)
  for i = 0, 2 do if not gflag(f, M.KAKERA_L + i) then return false end end
  local lv
  for i, fl in ipairs(M.KAKERA_LV) do
    if not gflag(f, fl) then lv = i break end
  end
  if not lv then return false end
  if not gflag(f, M.LV_CLEAR[lv]) then return false end
  setG(f, M.KAKERA_LV[lv], true)
  for i = 0, 2 do setG(f, M.KAKERA_L + i, false) end
  return true
end

-- GoronMerchantShopManager_Main, action 0
function M.startManager(f)
  local m = { room = f.room, action = 1, active = { [0] = 0, 0, 0 }, items = {} }
  f.goronShop113 = m
  M.checkKakera(f)
  for slot = 0, 2 do
    local s = M.SPAWN[slot]
    if s and not gflag(f, M.KAKERA_L + slot) then
      local t2 = (rand(f) % math.max(1, s.numTypes)) + s.minType
      local e = f:spawn({ kind = 6, id = M.SHOP_ITEM, paramA = M.ITEM_KINSTONE, paramB = t2 + 256, paramC = 0,
                          x = s.x, y = s.y, pool = 0, collision = 1 })
      if e then
        e.type2, e.timer0 = t2, 1
        e.layer = 1
        e.goronSlot113 = slot
        m.items[slot] = e
        m.active[slot] = 1
      end
    end
  end
  return m
end

-- the manager's every-frame part
function M.updateManager(f)
  local m = f.goronShop113
  if not m or m.room ~= f.room then return end
  for slot = 0, 2 do
    if not gflag(f, M.KAKERA_L + slot) and m.active[slot] == 0xFF then setG(f, M.KAKERA_L + slot, true) end
  end
end

-- itemForSale.c sub_080819B4: sold (shopItemType 0 while held) -> parent's itemActive[subtimer] = $FF
local function hookShop()
  local S = require("src.zelda.tmc.Shop45")
  if S._goron113 then return end
  S._goron113 = true
  local up0 = S.update
  S.update = function(f, e, ...)
    if e.goronSlot113 and e.carried and (f.shopItem or 0) == 0 then
      local m = f.goronShop113
      if m and m.items[e.goronSlot113] == e then m.active[e.goronSlot113] = 0xFF end
    end
    return up0(f, e, ...)
  end
end

local N = require("src.zelda.tmc.Native").N
local function reg(addr, fn) if not N[addr] then N[addr] = fn end end
reg(M.A_MAKE_MGR, function(f)
  hookShop()
  local m = f.goronShop113
  if not (m and m.room == f.room) then M.startManager(f) end
end)
reg(M.A_CLEAR, function(f) f.shopItem = 0 end)
reg(M.A_GET_PRICE, function(f, e)
  local pr = M.priceOf(f)
  f.messageRupees = pr -- gMessage.rupees (Field:message reads it for this text)
  msg(f, e, M.MSG_PRICE)
end)
reg(M.A_BUY, function(f, e, ctx, a)
  local pr = M.priceOf(f)
  local item2 = f.shopItem2 or 0
  if pr <= (f.save.stats.rupees or 0) then
    local bag = f.save.kinstones and f.save.kinstones.bag or {}
    if (bag[item2] or 0) < 99 then
      f:modStat("rupees", -pr)
      f:giveItem(M.ITEM_KINSTONE, item2)
      f.shopItem, f.shopItem2 = 0, 0
      ctx.condition = 1
    else
      msg(f, e, M.MSG_FULL)
      ctx.condition = 0
    end
  else
    msg(f, e, M.MSG_POOR)
    ctx.condition = 0
  end
  if a then a.flags = bor(a.flags or 0, 1) end
end)

-- script.c ScriptCommand_PlayerDropHeldObject ($0807F83C, the merchant's "No" path): PlayerDropHeldObject -- a held
-- shop item goes back on its spot (Shop45's hook), anything else is dropped as the port drops a carried object
M.A_DROP_HELD = 0x0807F83C
reg(M.A_DROP_HELD, function(f)
  local p = f.player
  if p and p.carried then
    f:objects():dropCarried(p)
    if p.state == "carry" or p.state == "lift" then p.state = "normal"; p.animId = -1 end
  end
end)

function M.spawnManager(d, m)
  if m.id ~= M.MANAGER then return nil end
  hookShop()
  local f = d.field
  if not (f.goronShop113 and f.goronShop113.room == f.room) then M.startManager(f) end
  return true
end

function M.frame(f)
  if f.goronShop113 then M.updateManager(f) end
  return false
end

return M
