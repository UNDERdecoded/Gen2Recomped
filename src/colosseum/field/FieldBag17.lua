-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BAG'S TAB STRIP AS THE GAME DRAWS IT (round 17), for FieldBagWindows.
--
-- FROM THE GAME'S CODE (window 0x59's element callbacks, start.dol):
--   * 0x80017790 (the six tab elements 515-520): each takes its row of the
--     tab table (Ui17Import: the row whose element is it) and its COLOUR
--     (the pockets' tints: one per pocket); a row whose pocket is -1 is not
--     drawn (alpha 0).
--   * 0x80017990 (the six chosen-tab elements 523-528, choosable): only the
--     current row's chosen element shows, in that row's colour at alpha
--     255 - the chosen tab is a second, full layer over the strip.
--   * 0x80016348 (element 532, 281,50 334 x 22): the current pocket's name
--     (the row's message) centred over the strip.
--   * 0x800178EC / 0x80017914 / 0x80017868 (elements 533-535: the money box
--     at the top left) show only in mode 3 (the mart's SELL): hidden in the
--     field's bag.
-- The tab picture (menu_010) is a white piece with a knob and see-through
-- pockets: the "icons" of the strip are these tinted tabs; window 0x59 has
-- no other picture per pocket (its elements are all listed in FORMATS.md).
-- RECONSTRUCTED: the name's slide between tabs (the callback moves it by a
-- float over a few frames) is not played.

local BW = require("src.colosseum.field.FieldBagWindows")

local T = {}
T.NAME_EL = 532
T.MONEY_ELS = { 533, 534, 535 }
T.FRAME_ELS = { 511, 512, 513, 514, 521, 522, 537, 538, 539, 540, 541, 542, 544, 545 } -- uifx1: callback 0x8001793C

local function data(f)
  if f._ui17 ~= nil then return f._ui17 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Ui17Import").PATH)
  f._ui17 = ok and type(d) == "table" and d or false
  return f._ui17 or nil
end
T.data = data

-- the tab table's row of the port's tab k (by the pocket name's message)
function T.rowOf(d, k)
  local B = require("src.colosseum.field.FieldBag")
  local msg = B.TEXT and B.TEXT.POCKETS and B.TEXT.POCKETS[k]
  for _, r in ipairs(d and d.tabs or {}) do if msg and r.msg == msg then return r end end
  return nil
end

-- before W:drawWindow: tints, the chosen layer, the money box hidden. True when it applied.
function T.tabs(bag, W, o, u)
  local d = data(bag.f)
  if T.DISABLE or not (d and d.tabs and #d.tabs > 0) then return false end
  local GW = require("src.colosseum.field.GameWindows")
  local cur = T.rowOf(d, u.tab)
  local byEl, byChosen = {}, {}
  for _, r in ipairs(d.tabs) do byEl[r.el] = r; byChosen[r.chosen] = r end
  for _, el in ipairs(W:elements(BW.BAG)) do
    local e = el.e
    local r = byEl[el.i]
    if r then
      local ob = o.els[el.i] or GW.newObj(e.x, e.y)
      ob.r, ob.g, ob.b = r.rgb[1], r.rgb[2], r.rgb[3]
      if r.pocket == -1 then o.skip[el.i] = true end
      o.els[el.i] = ob
    end
    r = byChosen[el.i]
    if r then
      if r ~= cur then o.skip[el.i] = true
      else
        local ob = o.els[el.i] or GW.newObj(e.x, e.y)
        ob.r, ob.g, ob.b, ob.a = r.rgb[1], r.rgb[2], r.rgb[3], 255
        o.els[el.i] = ob
      end
    end
  end
  for _, i in ipairs(T.MONEY_ELS) do o.skip[i] = true end
  -- uifx1: the frame pieces' callback 0x8001793C colours them with the CURRENT row's colour (the tab table +0x00:
  -- Dolphin's bag frame is green on TMs, blue on BERRIES, purple on KEY ITEMS, white on ITEMS)
  if cur and cur.rgb and not T.FRAME_TINT_OFF then
    for _, i in ipairs(T.FRAME_ELS) do
      local e = W.doc.elements[i]
      if e then
        local ob = o.els[i] or GW.newObj(e.x, e.y)
        ob.r, ob.g, ob.b = cur.rgb[1], cur.rgb[2], cur.rgb[3]
        o.els[i] = ob
      end
    end
  end
  bag.stats.tabIcons = (bag.stats.tabIcons or 0) + 1
  return true
end

-- after W:drawWindow: the pocket's name centred in element 532. True when drawn.
function T.title(bag, W, ui, u)
  local d = data(bag.f)
  if T.DISABLE or not (d and d.tabs and #d.tabs > 0) then return false end
  local e = W.doc.elements[T.NAME_EL]
  local r = T.rowOf(d, u.tab)
  if not (e and r) then return false end
  local s = bag:pocketText(r.msg, nil)
  if type(s) ~= "string" then return false end
  s = s:gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")
  local th = ui:lineHeight(1)
  ui:text(1, s, e.x, e.y + (e.h - th) / 2, { color = { 1, 1, 1, 1 }, align = "center", w = e.w })
  return true
end

BW.tabs17, BW.title17 = T.tabs, T.title

return T
