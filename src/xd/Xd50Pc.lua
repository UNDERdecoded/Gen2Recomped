-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 50 (XD-MENUS, -- xd50m): THE PC's ITEM STORAGE LISTS AS THE BAG's POCKET VIEW.
-- Dolphin (kit xd/menus49 movie g49item from g48pcw: the Gateon PC -> ITEM STORAGE -> "Deposit Items", frames/g49item f760 ..
-- f880): the PERSONAL COMPUTER page fades out to black, then the BAG's pocket screen stands on the black + circuits ground
-- (Xd48Pc.backdrop): the pocket header ("ITEMS" between the arrows), the five pocket marks (the chosen one red), the list
-- window ("Cancel" last) and the help window - on Cancel "Return to the PC." (pocket_menu 15031) where the bag says "Return to
-- the field."; B goes back to the Item Storage page. The port drew a plain grey list of every bag item over the field.
-- Ported: the list is the chosen pocket's items (left / right change the pocket) drawn by Xd11Bag over Xd48Pc's ground; the
-- quantity asks keep their line in the help window with start.dol's three-digit window 0x2F (Xd47Bag's) over it.
-- RECONSTRUCTED: WITHDRAW / TOSS (not filmed: the save's PC holds no items) use the same pocket view over the PC's items; the
-- fade between the pages; the quantity window's place for these asks (TOSS's, Dolphin t47).

local M = {}
M.ON = true
M.TEXT_PC = 15031 -- "Return to the PC."
M.TABS = 5
M.stats = { draws = 0 }

local function wrap(v, n) if v < 1 then return n elseif v > n then return 1 end return v end
M.wrap = wrap

-- (pure) the ids of `src` ({ id = count }) in pocket `tab` (pocketOf: id -> the item's pocket byte; pockets: tab -> { bytes })
function M.pocketList(src, tab, pocketOf, pockets)
  local want = {}
  for _, p in ipairs((pockets or {})[tab] or {}) do want[p] = true end
  local out = {}
  for id, n in pairs(src or {}) do
    if n > 0 and want[pocketOf(id)] then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

-- the list of the page's pocket: "in" = the bag's, "out" / "toss" = the PC's
function M.list(bag, mode)
  local u = bag.ui or {}
  local tab = u.itab or 1
  if not (bag.POCKET_OF_TAB and bag.tabItems) then return nil end -- (no pockets: the caller's whole list)
  if mode == "in" then return bag:tabItems(tab) end
  local st = require("src.xd.Xd20MenuPc").store(bag)
  return M.pocketList(st.pcItems, tab, function(id) local it = bag:item(id); return it and it.b end, bag.POCKET_OF_TAB)
end

-- left / right on the list: the pocket
function M.key(bag, u, key)
  if not M.ON or u.phase ~= "ilist" then return false end
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  if not (left or right) then return false end
  u.itab, u.li = wrap((u.itab or 1) + (left and -1 or 1), M.TABS), 1
  return true
end

-- the page: the ground, the bag's pocket view over the page's list, the quantity window; true = drawn
function M.draw(ui, bag, L, ox, oy, s)
  if not M.ON then return false end
  local u = bag.ui
  local f = ui.f
  local B11 = require("src.xd.Xd11Bag")
  pcall(require("src.xd.Xd48Pc").backdrop, ui, ox, oy, s)
  local list = M.list(bag, u.mode)
  if not list then return false end
  local shop = bag:shop()
  local st = require("src.xd.Xd20MenuPc").store(bag)
  local pu = { tab = u.itab or 1, sel = u.li or 1, sell49 = true, cancel50 = require("src.xd.Xd20Menu").label(f, 15290, nil) } -- the PC's "Cancel" (Dolphin g49item f800), not the bag's "CANCEL"
  if (u.li or 1) > #list then pu.help46 = B11.text(f, M.TEXT_PC, "Return to the PC.") end
  if u.pages and u.pages[1] then local p = u.pages[1]; pu.help46 = type(p) == "table" and table.concat(p, " ") or tostring(p) end -- (a page's lines)
  local pshop = shop
  if u.mode ~= "in" then pshop = setmetatable({ st = setmetatable({ bag = st.pcItems }, { __index = shop.st }) }, { __index = shop }) end
  local pbag = setmetatable({ ui = pu, tabItems = function() return list end, shop = function() return pshop end }, { __index = bag })
  local ok, drawn = pcall(B11.draw, ui, pbag, L)
  if not (ok and drawn) then return false end
  if u.phase == "iqty" and u.qty then M.qty(ui, f, u, ox, oy, s) end
  M.stats.draws = M.stats.draws + 1
  return true
end

-- start.dol's three-digit window 0x2F with the ask's number (Xd47Bag's elements; the arrows on the ones)
function M.qty(ui, f, u, ox, oy, s)
  local W = require("src.xd.Xd21Win")
  local X47 = require("src.xd.Xd47Bag")
  local d = W.doc(f and f.cache)
  if not (d and W.window(d, X47.WIN)) then return false end
  u.qtyw50 = u.qtyw50 or W.open(d, X47.WIN) or false
  local inst = u.qtyw50 or nil
  if not inst then return false end
  W.clock(inst, love.timer.getTime())
  local dg = X47.digits(u.qty.n)
  W.draw(f, inst, ox, oy, s, {
    show = function(el)
      for k, aid in ipairs(X47.ARROW_EL) do if el.i == aid then return k == 3 end end
      return true
    end,
    other = function(el, x, y, w, h, a)
      for k, did in ipairs(X47.DIGIT_EL) do
        if el.i == did then
          local t = tostring(dg[k])
          ui.g:text(X47.FONT, t, ox + (x + (math.abs(w) - ui.g:textWidth(X47.FONT, t) * 0.8) / 2) * s, oy + (y - 3) * s, { scale = 0.8 * s, color = { 1, 1, 1, a } })
        end
      end
    end })
  return true
end

return M
