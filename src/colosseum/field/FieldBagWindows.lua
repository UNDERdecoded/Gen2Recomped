-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BAG ON THE GAME'S WINDOWS (round 13), over field/FieldBag (installed
-- after FieldPdaScreen, before FieldMenuFlow).
--
-- FROM THE GAME'S CODE: the field menu's ITEMS switches to scene 0x38F
-- (pocket_menu: no model); its script picks native 16 (the bag), 20 (an
-- item on a POKeMON) or 26 (the mart). Native 16 (start.dol 0x80018F30)
-- runs windows 0x59 (the bag), 0x5A / 0x5F (the item's action menus: five
-- / four choices) and 0x107 (a shared six-text window); its sound 0x3CB.
-- Window 0x59, from its rows: the list panel on the right (318, 153, 282 x
-- 240 inside a frame 273..618 x 137..420), the cursor bar (three sprites +
-- an icon at y 149, 30 high), the pocket strip above it (six choosable
-- tabs: the five pockets + CANCEL, pocket_menu's 11001-11006), the title box
-- top left (its text line 70, 54) and the description box bottom left (its
-- text area 26, 343, 216 x 66).
-- RECONSTRUCTED (the callbacks that fill them are not read): the list's
-- rows are 30 high from the bar's y (eight in the panel), the name at the
-- bar's left + 12, the count right-aligned at the bar's right edge, the
-- chosen tab brighter, the action menu's labels in its first rows (the
-- port's USE / TOSS / CANCEL; the game's five are not named yet).

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local BW = {}
BW.DISABLE = false
BW.BAG, BW.ACTION = 0x59, 0x5a
BW.ROW_H, BW.ROWS = 30, 8
BW.WHITE = { 1, 1, 1, 1 }
BW.DIM_TAB = 0.55

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- the window's text boxes (no sprite) by role, found by their shape in the rows
function BW.layout(W)
  local L = { tabs = {}, bar = {} }
  for _, el in ipairs(W:elements(BW.BAG)) do
    local e = el.e
    local choosable = math.floor(e.f / 0x80) % 2 == 1
    if choosable and e.h > 0 and e.h < 60 then L.tabs[#L.tabs + 1] = el end
    if e.s == 0 and e.w > 200 and e.h >= 200 and e.h < 260 then L.list = e end            -- 318,153 282x240
    if e.s == 0 and e.w > 150 and e.h >= 50 and e.h < 100 then L.desc = e end              -- 26,343 216x66
    if e.s == 0 and e.w > 100 and e.w < 200 and e.h > 0 and e.h < 25 then L.title = e end  -- 70,54 132x19
    if e.s > 0 and e.h == 30 and e.y < 200 and e.x > 250 then L.bar[#L.bar + 1] = el end   -- the cursor bar + icon
  end
  table.sort(L.tabs, function(a, b) return a.e.x < b.e.x end)
  return L
end

function BW.install(B)
  local oDraw = B.draw
  pcall(require, "src.colosseum.field.FieldBag17") -- round 17: the tab strip's tints, chosen layer and name
  local P = require("src.colosseum.field.FieldPdaScreen")

  local function wins(self)
    if BW.DISABLE then return nil end
    local W = GameWindows.get(self.f)
    return W and W:window(BW.BAG) and W or nil
  end

  local function drawBag(self, L, W, ui, u)
    local lay = self.bwLayout
    if not lay then lay = BW.layout(W); self.bwLayout = lay end
    local bag = u.kind == "bag" and u or u.back
    local list = self:tabItems(bag.tab)
    local shop = self:shop()
    -- the bar follows the chosen row (rows of 30 from the bar's own y)
    local first = math.max(1, bag.sel - BW.ROWS + 1)
    local row = bag.sel - first
    local o = P.windowOpts(W, ui, BW.BAG, {})
    local barY
    for _, el in ipairs(lay.bar) do
      local ob = o.els[el.i] or GameWindows.newObj(el.e.x, el.e.y)
      barY = barY or el.e.y
      ob.y = el.e.y + row * BW.ROW_H
      o.els[el.i] = ob
    end
    -- the tabs: the chosen one full, the others dimmed (reconstructed); round 17: the game's
    -- tints + chosen layer from the tab table (FieldBag17) when the cache has it
    if not (BW.tabs17 and BW.tabs17(self, W, o, bag)) then
    for k, el in ipairs(lay.tabs) do
      local ob = o.els[el.i] or GameWindows.newObj(el.e.x, el.e.y)
      if k ~= bag.tab then ob.r, ob.g, ob.b = 255 * BW.DIM_TAB, 255 * BW.DIM_TAB, 255 * BW.DIM_TAB end
      o.els[el.i] = ob
    end
    end
    W:drawWindow(ui, BW.BAG, o)
    local th = ui:lineHeight(1)
    if not (BW.title17 and BW.title17(self, W, ui, bag)) and lay.title then -- round 17: the name over the strip (FieldBag17)
      ui:text(1, clean(self:pocketText(B.TEXT.POCKETS[bag.tab], "POCKET " .. bag.tab)), lay.title.x, lay.title.y + (lay.title.h - th) / 2,
        { color = BW.WHITE, align = "center", w = lay.title.w })
    end
    local lx, lw = lay.list and lay.list.x or 318, lay.list and lay.list.w or 282
    local y0 = barY or 149
    for k = first, math.min(#list + 1, first + BW.ROWS - 1) do
      local y = y0 + (k - first) * BW.ROW_H
      local id = list[k]
      local name = id and (shop and shop:itemName(id) or ("#" .. id)) or clean(self:pocketText(11006, "CANCEL"))
      ui:text(1, name, lx + 12, y + (BW.ROW_H - th) / 2, { color = BW.WHITE })
      if id and shop then
        ui:text(1, ("x%d"):format(shop.st.bag[id] or 0), lx, y + (BW.ROW_H - th) / 2, { color = BW.WHITE, align = "right", w = lw - 16 })
      end
    end
    -- the description of the chosen item
    local d = lay.desc
    if d then
      local it = list[bag.sel] and self:item(list[bag.sel])
      local text = u.note or bag.note or (it and clean(self:pocketText(it.d, ""))) or clean(self:pocketText(11015, ""))
      local lines = ui:wrap(1, text, d.w)
      do -- uifx1: the message's own line breaks (code 0x00: "Return to the" / "field.", the items' descriptions) as the game prints them (Dolphin)
        local raw = not (u.note or bag.note) and (it and self:pocketText(it.d, "") or (not it and self:pocketText(11015, "")))
        if type(raw) == "string" and raw:find("\1%z") then
          lines = {}
          for part in (raw .. "\1\0"):gmatch("(.-)\1%z") do for _, ln in ipairs(ui:wrap(1, clean(part), d.w)) do lines[#lines + 1] = ln end end
        end
      end
      for i, ln in ipairs(lines) do
        if i > 3 then break end
        ui:text(1, ln, d.x, d.y + (i - 1) * (th + (BW.DESC_GAP or 6)), { color = BW.WHITE }) -- uifx1: rows 24 apart in Dolphin (was th + 2)
      end
    end
  end

  local function drawAction(self, W, ui, u)
    local labels = { clean(self:common(B.TEXT.USE, "USE")), clean(self:common(B.TEXT.TOSS, "TOSS")), clean(self:common(B.TEXT.CANCEL, "CANCEL")) }
    local o = P.windowOpts(W, ui, BW.ACTION, {})
    local boxes, marks = {}, {}
    for _, el in ipairs(W:elements(BW.ACTION)) do
      if el.e.s == 0 and el.e.w > 0 and el.e.h > 0 then boxes[#boxes + 1] = el end
      if math.floor(el.e.f / 0x80) % 2 == 1 then marks[#marks + 1] = el end
    end
    table.sort(boxes, function(a, b) return a.e.y < b.e.y end)
    table.sort(marks, function(a, b) return a.e.y < b.e.y end)
    -- the rows' small arrows: only on rows with a label (reconstructed)
    local arrows = {}
    for _, el in ipairs(W:elements(BW.ACTION)) do
      local e = el.e
      if e.s > 0 and math.floor(e.f / 0x80) % 2 == 0 and e.w > 0 and e.w < 24 and e.h < 24 then arrows[#arrows + 1] = el end
    end
    table.sort(arrows, function(a, b) return a.e.y < b.e.y end)
    -- round 15: the game's list (FieldBag15) sits BOTTOM-ALIGNED in the boxes (callback 0x80014C38)
    local okE, FB15 = pcall(require, "src.colosseum.field.FieldBag15")
    local entries = okE and u.item and FB15.entries(self, u.item) or nil
    local shift = entries and math.max(0, #boxes - #entries) or 0
    if entries then
      labels = {}
      for k, e in ipairs(entries) do labels[k + shift] = { s = clean(self:common(e.msg, e.what:upper())), grey = e.grey } end
    end
    for k, el in ipairs(arrows) do if not labels[k] or (entries and k <= shift) then o.skip[el.i] = true end end
    -- the choice marks: only the chosen one shows (reconstructed)
    for k, el in ipairs(marks) do if k ~= u.sel + shift then o.skip[el.i] = true end end
    W:drawWindow(ui, BW.ACTION, o)
    local th = ui:lineHeight(1)
    for k, el in ipairs(boxes) do
      local s = labels[k]
      local grey = type(s) == "table" and s.grey
      if type(s) == "table" then s = s.s end
      if s then ui:text(1, s, el.e.x, el.e.y + (el.e.h - th) / 2, { color = grey and { 0.5, 0.5, 0.5, 1 } or BW.WHITE }) end
    end
  end

  function B:draw(L)
    local u = self.ui
    local W = u and (u.kind == "bag" or (u.kind == "action" and u.back and u.back.kind == "bag")) and wins(self)
    local ui = W and GameUi.get(self.f)
    if not (W and ui) then return oDraw(self, L) end
    ui:begin(L)
    drawBag(self, L, W, ui, u)
    if u.kind == "action" and W:window(BW.ACTION) then drawAction(self, W, ui, u) end
    ui:finish()
  end
end

return BW
