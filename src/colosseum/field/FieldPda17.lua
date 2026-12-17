-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA CARD'S COUPON ICON (round 17), for FieldPdaScreen.
--
-- FROM THE GAME'S CODE: window 0x97's element 0x6E1 (356,294 26 x 25, left
-- of "Poke Coupon") is drawn by the shared callback 0x800499BC: it reads the
-- coupon count, walks the threshold table down from its end while the
-- threshold is above the count (the table is read at import by Ui17Import)
-- and draws the rank's sprite (one of four 40 x 40
-- coupon pictures, green / bronze / silver / gold) squeezed into the
-- element's box. The rank-0 row names a run-time texture id (0x10002); its
-- rectangle is on the same atlas as the other three, which it borrows.

local P = require("src.colosseum.field.FieldPdaScreen")

local C = {}
C.ELEMENT = 0x6E1

local function data(f)
  if f._ui17 ~= nil then return f._ui17 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Ui17Import").PATH)
  f._ui17 = ok and type(d) == "table" and d or false
  return f._ui17 or nil
end

-- the rank (0-based) for a coupon count, as the callback walks the table
function C.rank(at, coupons)
  local k = #at
  while k >= 1 and at[k] > coupons do k = k - 1 end
  k = math.max(0, k - 1)
  if k > 4 then k = 0 end
  return k
end

-- a sprite row's drawable form (texture name + rect), borrowing a sibling's atlas
local function sprite(W, ui, s, siblings)
  local sp = W.doc.sprites[s]
  if not sp then return nil end
  if type(sp.t) == "string" and ui.doc.textures[sp.t] then return sp end
  for _, o in ipairs(siblings) do
    local os = W.doc.sprites[o]
    local t = os and type(os.t) == "string" and ui.doc.textures[os.t]
    if t and t.w and sp.x + sp.w <= t.w and sp.y + sp.h <= t.h then
      return { t = os.t, x = sp.x, y = sp.y, w = sp.w, h = sp.h }
    end
  end
  return nil
end

function C.draw(bag, W, ui, a)
  local d = data(bag.f)
  local c = d and d.coupon
  local e = W.doc.elements[C.ELEMENT]
  if C.DISABLE or not (c and c.sprites and c.at and e) then return end
  local shop = bag:shop()
  local coupons = shop and shop.st and shop.st.coupons or 0
  local k = C.rank(c.at, coupons)
  local sp = sprite(W, ui, c.sprites[k + 1], c.sprites)
  if not sp then return end
  local g = love.graphics
  g.setColor(1, 1, 1, a or 1)
  ui:drawRect(sp.t, sp.x, sp.y, sp.w, sp.h, e.x, e.y, e.w, e.h)
  g.setColor(1, 1, 1, 1)
  bag.stats.couponIcon = k
end

P.card17 = C.draw

return C
