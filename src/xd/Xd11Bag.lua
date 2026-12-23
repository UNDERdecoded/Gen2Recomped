-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE ITEMS (BAG) SCREEN AS THE GAME SHOWS IT (round 11).
--
-- Texts from pocket_menu's own text (the player's cache): the pockets 15001-15005 (ITEMS,
-- BALLS, TMs, BERRIES, KEY ITEMS), CANCEL 15006, "Return to the field." 15009. The current
-- pocket's mark is uv_str_item_00's red circle (pocket_menu art, found as its reddest
-- part), the cursor uv_str_root_csr. The window's frames are drawn as the frame shows them
-- (grey rim, dark body) and their places measured on the game's frame (Dolphin, kit xd11
-- dolphin/shots/i2.png) - RECONSTRUCTED: the screen's REL code and uv_str_item_00's slicing
-- are not read.

local M = {}

M.HEAD = { 30, 38, 328, 37 }
M.STRIP = { 72, 80, 246, 32 }
M.LIST = { 30, 92, 328, 348 }
M.ROW = { 45, 142, 298, 26 }
M.PITCH = 28
M.HELP = { 363, 342, 245, 98 }
M.TEXT = { pockets = { 15001, 15002, 15003, 15004, 15005 }, cancel = 15006, field = 15009 }
M.GREY, M.BODY = { 0.6, 0.6, 0.62, 0.96 }, { 0.09, 0.09, 0.09, 0.96 }

local function text(f, id, fallback)
  if f._pm11 == nil then
    local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/xd_text/pocket_menu.lua")
    f._pm11 = ok and type(t) == "table" and t or false
  end
  local v = f._pm11 and f._pm11[id]
  if type(v) ~= "string" then return fallback end
  return (v:gsub("[%z\1-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
M.text = text

-- the rows shown (pure): items of the pocket, then CANCEL; first = the first shown
function M.window(n, sel, maxRows)
  local count = n + 1
  local first = math.max(1, math.min(sel - math.floor(maxRows / 2), count - maxRows + 1))
  return first, math.min(count, first + maxRows - 1)
end

function M.draw(ui, bag, L)
  local f = ui.f
  local u = bag.ui
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local function R(b) return ox + b[1] * s, oy + b[2] * s, b[3] * s, b[4] * s end
  local function win(b, rimR)
    local x, y, w, h = R(b)
    g.setColor(M.GREY); g.rectangle("fill", x, y, w, h, (rimR or 12) * s, (rimR or 12) * s)
    g.setColor(M.BODY); g.rectangle("fill", x + 6 * s, y + 5 * s, w - 12 * s, h - 10 * s, ((rimR or 12) - 4) * s, ((rimR or 12) - 4) * s)
    return x, y, w, h
  end
  local function say(t, x, y, sc, col) ui.g:text(0, t, x, y, { scale = sc * s, color = col or { 1, 1, 1, 1 } }) end
  local tab = u.tab or 1
  -- the list window, the header (pocket name between arrows), the pockets' strip
  win(M.LIST)
  local hx, hy, hw, hh = win(M.HEAD, 18)
  local name = text(f, M.TEXT.pockets[tab], "ITEMS")
  say(name, hx + (hw - ui.g:textWidth(0, name) * 0.9 * s) / 2, hy + 7 * s, 0.9)
  g.setColor(1, 1, 1, 1)
  g.polygon("fill", hx + 22 * s, hy + hh / 2, hx + 30 * s, hy + hh / 2 - 7 * s, hx + 30 * s, hy + hh / 2 + 7 * s)
  g.polygon("fill", hx + hw - 22 * s, hy + hh / 2, hx + hw - 30 * s, hy + hh / 2 - 7 * s, hx + hw - 30 * s, hy + hh / 2 + 7 * s)
  local sx, sy, sw, sh = win(M.STRIP, 16)
  local item = require("src.xd.Xd11Party").pic(ui, "uv_str_item_00")
  local red = item and M.reddest(item)
  for k = 1, 5 do
    local cx, cy, r = sx + (48 + (k - 1) * 37.5) * s, sy + sh / 2, 12 * s
    if k == tab and red then
      local b = red
      g.setColor(1, 1, 1, 1)
      g.draw(item.img, g.newQuad(b[1], b[2], b[3] - b[1], b[4] - b[2], item.w, item.h), cx - r, cy - r, 0, 2 * r / (b[3] - b[1]), 2 * r / (b[4] - b[2]))
    else
      local dot = item and M.darkDot(item, red) -- xd20: the other pockets' mark = the atlas's own black disc (the part beside the red one)
      if dot then
        g.setColor(1, 1, 1, 1)
        g.draw(item.img, g.newQuad(dot[1], dot[2], dot[3] - dot[1], dot[4] - dot[2], item.w, item.h), cx - r, cy - r, 0, 2 * r / (dot[3] - dot[1]), 2 * r / (dot[4] - dot[2]))
      else
        g.setColor(0, 0, 0, 1); g.circle("fill", cx, cy, r)
      end
    end
  end
  -- the rows
  local list = bag:tabItems(tab)
  local shop = bag:shop()
  local maxRows = 10
  local first, last = M.window(#list, u.sel or 1, maxRows)
  local csr = ui:pic("uv_str_root_csr")
  for i = first, last do
    local x, y, w, h = R({ M.ROW[1], M.ROW[2] + (i - first) * M.PITCH, M.ROW[3], M.ROW[4] })
    local id = list[i]
    local label = id and shop:itemName(id) or text(f, M.TEXT.cancel, "CANCEL")
    if i == (u.sel or 1) then
      g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", x, y, w, h, h / 2, h / 2); g.setLineWidth(1)
      if csr then require("src.xd.Xd10Menu").cursor(ui, x + 3 * s, y + 3 * s, h - 6 * s) end
    end
    say(label, x + 22 * s, y + 2 * s, 0.9)
    if id then
      local q = "x" .. tostring(shop.st.bag[id] or 0)
      say(q, x + w - 12 * s - ui.g:textWidth(0, q) * 0.9 * s, y + 2 * s, 0.9)
    end
  end
  -- the help window: the item's description, or "Return to the field."
  local px, py = win(M.HELP)
  local id = list[u.sel or 1]
  local help = text(f, M.TEXT.field, "Return to the field.")
  if id and shop.itemDesc then local okD, d = pcall(shop.itemDesc, shop, id); if okD and d then help = d end end
  if id and help == text(f, M.TEXT.field, "Return to the field.") then -- xd20: the item's own description (the item table's +d, pocket_menu text)
    local it = bag:item(id)
    local okX, X20 = pcall(require, "src.xd.Xd20Menu")
    local raw = okX and it and it.d and X20.pm(f, it.d)
    if raw then help = X20.flat(raw) end
  end
  local lines = ui.g:wrap(0, help, (M.HELP[3] - 28) / 0.9)
  for k, l in ipairs(lines) do say(l, px + 14 * s, py + (12 + (k - 1) * 22) * s, 0.9) end
  return true
end

-- the reddest opaque part of a picture (cached on it)
function M.reddest(p)
  if p.red11 ~= nil then return p.red11 or nil end
  local best, bv
  for _, b in ipairs(p.parts or {}) do
    local r, gg = p.data:getPixel(math.floor((b[1] + b[3]) / 2), math.floor((b[2] + b[4]) / 2))
    local v = r - gg
    if (b[3] - b[1]) > 10 and (not bv or v > bv) then best, bv = b, v end
  end
  p.red11 = (bv and bv > 0.3) and best or false
  return p.red11 or nil
end

-- xd20: the black disc of uv_str_item_00 - the part level with the red mark, of its size, darkest in
-- the middle (cached on the picture)
function M.darkDot(p, red)
  if p.dot20 ~= nil then return p.dot20 or nil end
  p.dot20 = false
  if not red then return nil end
  local rw, rh = red[3] - red[1], red[4] - red[2]
  local best, bv
  for _, b in ipairs(p.parts or {}) do
    local w, h = b[3] - b[1], b[4] - b[2]
    if b ~= red and math.abs(w - rw) <= rw * 0.25 and math.abs(h - rh) <= rh * 0.25 and math.abs(b[2] - red[2]) <= rh * 0.5 then
      local r, g, bb, a = p.data:getPixel(math.floor((b[1] + b[3]) / 2), math.floor((b[2] + b[4]) / 2))
      local v = r + g + bb
      if a > 0.5 and (not bv or v < bv) then best, bv = b, v end
    end
  end
  if best and bv < 0.3 then p.dot20 = best end
  return p.dot20 or nil
end

-- the touch rows: the list rows where they are drawn, the pockets in the strip as tabs
function M.rects(bag, L)
  local u = bag.ui
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local list = bag:tabItems(u.tab or 1)
  local first, last = M.window(#list, u.sel or 1, 10)
  local rows, tabs = {}, {}
  for i = first, last do rows[#rows + 1] = { i = i, x = ox + M.ROW[1] * s, y = oy + (M.ROW[2] + (i - first) * M.PITCH) * s, w = M.ROW[3] * s, h = M.ROW[4] * s } end
  for k = 1, 5 do tabs[k] = { k = k, x = ox + (M.STRIP[1] + 30 + (k - 1) * 37.5) * s, y = oy + M.STRIP[2] * s, w = 36 * s, h = M.STRIP[4] * s } end
  return { panel = { x = ox + M.HEAD[1] * s, y = oy + M.HEAD[2] * s, w = (M.HELP[1] + M.HELP[3] - M.HEAD[1]) * s, h = 402 * s }, rows = rows, tabs = tabs, lh = M.PITCH * s }
end

return M
