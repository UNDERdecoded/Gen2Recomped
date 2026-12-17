-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE STORY'S COUPON MARTS (front round 9), over field/FieldShop + FieldShop17.
--
-- FROM THE GAME'S CODE (start.dol, USA): native 25's mart runner 0x8002D91C
-- reads the mart table word's byte + 1 (pocket_menu's REL; BattleMode9Import
-- martFlow): 0 = BUY / SELL / QUIT (window 0x62), 1 = buy only (0x8002CE6C),
-- 2 and up = the COUPON EXCHANGE (window 0x83: EXCHANGE / PRIZE LIST / INFO /
-- EXIT; EXCHANGE 0x8002C408). The list window 0x60 is the same; its callbacks
-- switch on the flow (the window argument + 0x1C): 0 / 1 show the money
-- (0x8002ACB8: field 0xC), 2 / 4.. the coupons (field 0xD, 0x8002A5B0) and the
-- coupon rank picture (0x8002AB40: elements 681-684, the one whose sprite is
-- the rank's by the thresholds 0x802E61D8); 3 the GBA's coupons. Prices: the
-- item row's coupon price (+0x0C) instead of +0x0A.
-- RECONSTRUCTED: the exchange opens straight on its list (the port's mart has
-- no EXCHANGE / PRIZE LIST / INFO menu) and B / CANCEL leave; the rank by the
-- coupons held (the port's save keeps no lifetime total, field 0xE); the
-- lines ("not enough", "Bought") are the port's own.

local C = {}
C.MIN_FLOW = 2
C.on = not (os.getenv and os.getenv("COLOFRONT9_OFF") == "1")
C.stats = { opened = 0, bought = 0, refused = 0 }

-- the flow byte of mart k (nil on an older cache)
function C.flow(f, k)
  local ok, d = pcall(function() return require("src.colosseum.front.Front1Import").load(f and f.cache) end)
  local t = ok and d and d.battleMode9 and d.battleMode9.martFlow
  return t and t[k] or nil
end

function C.isCoupon(shop)
  local u = shop and shop.ui
  return C.on and u ~= nil and u.kind == "mart" and u.coupon9 == true
end

-- the item's coupon price (FieldShop's item rows keep +0x0C as c)
local function couponPrice(shop, id)
  local d = shop:items()
  local it = d and d.items and d.items[id]
  return it and it.c or 0
end

function C.install()
  local S = require("src.colosseum.field.FieldShop")
  if S._coupon9 then return end
  S._coupon9 = true
  local oPrice, oBuy, oOpen = S.price, S.buy, S.open
  function S:price(id)
    if C.isCoupon(self) then return couponPrice(self, id) end
    return oPrice(self, id)
  end
  -- what the shown list's prices are paid with
  function S:funds()
    if C.isCoupon(self) then return self.st.coupons or 0 end
    return self.st.money
  end
  function S:buy(id, qty)
    if not C.isCoupon(self) then return oBuy(self, id, qty) end
    local cost = couponPrice(self, id) * qty
    if cost > (self.st.coupons or 0) then C.stats.refused = C.stats.refused + 1; return false, "You don't have enough POKe COUPONS." end
    self.st.coupons = (self.st.coupons or 0) - cost
    self.buys = self.buys + 1
    self.lastBuy = { id = id, qty = qty, cost = cost, coupons = true }
    self:add(id, qty)
    C.stats.bought = C.stats.bought + 1
    return true
  end
  function S:open(th, kind, data)
    local r = oOpen(self, th, kind, data)
    local u = self.ui
    if C.on and kind == "mart" and u and u.mart then
      local fl = C.flow(self.f, u.mart)
      if fl and fl >= C.MIN_FLOW then
        u.coupon9, u.flow9 = true, fl
        u.stage, u.sel, u.top = "buy", 1, 1 -- RECONSTRUCTED: straight to the list (see the header)
        C.stats.opened = C.stats.opened + 1
      end
    end
    return r
  end
end

-- FieldShop17's hooks ("-- front r9"): a price / the count as the list shows them (nil = money's own format)
function C.unit(shop, v)
  if C.isCoupon(shop) then return tostring(v or 0) end
  return nil
end
function C.count(shop)
  if C.isCoupon(shop) then return tostring(shop.st.coupons or 0) end
  return nil
end
-- the list window's options: the rank picture (0x8002AB40) shows on a coupon mart
function C.listOpts(shop, W, ui, u, o)
  if not (C.isCoupon(shop) and o and o.skip) then return end
  local f = shop.f
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Ui17Import").PATH)
  local c = ok and type(d) == "table" and d.coupon
  if not (c and c.at and c.sprites) then return end
  local k = require("src.colosseum.field.FieldPda17").rank(c.at, shop.st.coupons or 0)
  local want = c.sprites[k + 1]
  for i = 681, 684 do
    local e = W.doc.elements[i]
    if e and e.s == want then o.skip[i] = nil end
  end
end

return C
