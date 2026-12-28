-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-ICONMAP-1 (-- cpiconmap1): the legendaries' SPOTS on the travel map (the FLY / FAST TRAVEL map and the P*DA's
-- map: worldmap/WorldMapScreen, through PlusMap's draw wrapper - one tagged line there). Follows QUESTFLOW-1/2's map rules:
-- a spot is marked only once the player has LEARNED of it (no spoilers), on the map place of its room's area
-- (ux/QuestDest.areaOf - the door graph; never a + room's geometry `base`), places hidden on this map get nothing.
--   GEM    a legendary's GEM still lying at its capture spot (legends/LegendGems.findable: snagged or gone, not taken) - only
--          once DR. ISCA told Wes about the gems (lgem.asked). A faceted gem in that gem's own colour.
--   HOME   a purified legendary's HOMECOMING not done yet whose call Wes heard (home2.heard_<lq>), once ISCA's HOMECOMING idea
--          is known (home1.asked). A small house.
--   CALL   the same call heard BEFORE ISCA's idea (a riddle only): a violet "?" - its label is the riddle line the journal
--          already shows (data/text/en/home2.lua step_<lq>), never the room's name.
-- Several spots on one place: one icon per kind with a count; the cursor's place lists each spot's line; a legend line names
-- the kinds on screen. Original code and words; no disc data.

local M = {}
M.OFF = false
M.stats = { draws = 0, marks = 0, legends = 0, err = nil }
M.KINDS = { "gem", "home", "call" }
M.LEGEND = { gem = "GEM", home = "HOMECOMING", call = "A CALL HEARD" }
M.ICON = 13         -- icon size (map screen units, GameUi 640 x 480)
M.LEGEND_Y = 296    -- the legend line's top (above the disc's place panel at ~318)

local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end

-- pure: where a capture room sits on the world map -> { room = disc room | nil, plusRoom = + town id | nil } | nil
function M.placeOf(c, room, lq)
  local QD = require("src.colosseum.plus.ux.QuestDest")
  local function conv(a)
    if not a then return nil end
    if a.kind == "disc" then return { room = a.room } end
    if a.kind == "town" then return { room = a.near, plusRoom = a.id } end
    if a.kind == "road" then return { room = a.a } end
    return nil
  end
  local ok, a = pcall(QD.areaOf, c, room)
  local p = ok and conv(a) or nil
  if not p then -- (a room reached only by a scripted ride: the hunt's own quest place)
    local q = c.quests and c.quests[lq]
    local w = q and q.where
    if type(w) == "table" and w.room then
      local ok2, a2 = pcall(QD.areaOf, c, w.room)
      p = ok2 and conv(a2) or nil
      if not p and w.room:sub(1, 5) ~= "plus:" then p = { room = w.room } end
    end
  end
  return p
end

-- pure over content + store: the learned spots -> { { kind, lq, room, plusRoom, label } }
function M.spots(c, store)
  local out = {}
  if M.OFF or not (c and store) then return out end
  local LG = require("src.colosseum.plus.legends.LegendGems")
  local Content = require("src.colosseum.plus.PlusContent")
  local gemsKnown = fl(store, "lgem.asked")
  local homeKnown = fl(store, "home1.asked")
  for _, g in ipairs(LG.GEMS) do
    local function add(kind, label)
      local p = M.placeOf(c, g.room, g.lq)
      if p then out[#out + 1] = { kind = kind, lq = g.lq, room = p.room, plusRoom = p.plusRoom, label = label } end
    end
    if gemsKnown and LG.findable(store, g) then add("gem", g.gem .. " - where " .. g.name .. " was snagged") end
    if fl(store, "home2.heard_" .. g.lq) and not fl(store, "home1." .. g.lq) then
      if homeKnown then add("home", "HOMECOMING: bring " .. g.name .. " here")
      else
        local okT, s = pcall(Content.text, c, "home2", "step_" .. g.lq, "en")
        if type(s) == "table" then s = table.concat(s, " ") end
        add("call", (okT and type(s) == "string" and s ~= "" and s ~= ("step_" .. g.lq)) and s or (g.name .. ": a distant call"))
      end
    end
  end
  return out
end

-- pure: spots grouped per map part -> { [part] = { gem = {spots}, home = {...}, call = {...} } }, ordered list of parts
function M.group(list, partOf)
  local by, order = {}, {}
  for _, s in ipairs(list) do
    local part = partOf(s)
    if part then
      if not by[part] then by[part] = {}; order[#order + 1] = part end
      local k = by[part]
      k[s.kind] = k[s.kind] or {}
      table.insert(k[s.kind], s)
    end
  end
  return by, order
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------
function M.drawIcon(kind, cx, cy, s, col)
  local g = love.graphics
  local h = s / 2
  if kind == "gem" then
    local c = col or { 0.6, 0.9, 1 }
    local pts = { cx - h * 0.55, cy - h * 0.8, cx + h * 0.55, cy - h * 0.8, cx + h, cy - h * 0.2, cx, cy + h, cx - h, cy - h * 0.2 }
    g.setColor(0, 0, 0, 0.75); g.setLineWidth(3); g.polygon("line", pts)
    g.setColor(c[1], c[2], c[3], 1); g.polygon("fill", pts)
    g.setColor(1, 1, 1, 0.75); g.polygon("fill", cx - h * 0.55, cy - h * 0.8, cx, cy - h * 0.8, cx - h * 0.3, cy - h * 0.2, cx - h, cy - h * 0.2)
    g.setLineWidth(1); g.setColor(1, 1, 1, 0.9); g.polygon("line", pts)
  elseif kind == "home" then
    local roof = { cx - h, cy - h * 0.05, cx, cy - h, cx + h, cy - h * 0.05 }
    g.setColor(0, 0, 0, 0.75); g.rectangle("fill", cx - h * 0.78, cy - h * 0.2, h * 1.56, h * 1.3); g.setLineWidth(3); g.polygon("line", roof)
    g.setColor(1, 0.95, 0.85, 1); g.rectangle("fill", cx - h * 0.62, cy - h * 0.1, h * 1.24, h * 1.05)
    g.setColor(0.95, 0.42, 0.5, 1); g.polygon("fill", roof)
    g.setColor(0.45, 0.25, 0.2, 1); g.rectangle("fill", cx - h * 0.18, cy + h * 0.35, h * 0.36, h * 0.6)
  else -- call
    g.setColor(0, 0, 0, 0.75); g.circle("fill", cx, cy, h + 1.5, 20)
    g.setColor(0.62, 0.42, 0.95, 1); g.circle("fill", cx, cy, h, 20)
    g.setColor(1, 1, 1, 1)
    local ui = M._ui
    if ui then ui:text(1, "?", cx - h, cy - ui:lineHeight(1) * 0.8 / 2, { color = { 1, 1, 1, 1 }, scale = 0.8, align = "center", w = s }) end
  end
end

local function colOf(lq)
  local okV, GV = pcall(require, "src.colosseum.plus.legends.GemView")
  if not okV then return nil end
  return GV.COLOR and GV.KEY and GV.COLOR[GV.KEY[lq]]
end

function M.draw(session, scr, L)
  if M.OFF then return end
  local c, store = session.watcher.content, session.store
  local list = M.spots(c, store)
  M.last = { spots = #list, shown = 0 }
  if #list == 0 then return end
  local PM = require("src.colosseum.plus.PlusMap")
  local WM = require("src.colosseum.worldmap.WorldMap")
  local f, st, ui = scr.f, scr.st, scr.ui
  local g = love.graphics
  local tpl = require("src.colosseum.plus.town.MapMarks").template(scr.d0 or scr.d)
  local hw, hh = math.abs(tpl and tpl.w or 33) / 2, math.abs(tpl and tpl.h or 33) / 2
  local townEl = {}
  for _, t in ipairs(scr.plusTowns or {}) do townEl[t.id] = t.el end
  local function partOf(s)
    local part
    if s.plusRoom and townEl[s.plusRoom] then part = townEl[s.plusRoom]
    elseif s.plusRoom and c.rooms[s.plusRoom] and c.rooms[s.plusRoom].townMap then return nil -- (a + town not on this map)
    else
      local row = s.room and PM.rowFor(f, st.places, s.room)
      local p = row and st.places[row]
      part = p and p.part
    end
    if part == nil or (st.shown and st.shown[part] == false) then return nil end
    return part
  end
  local by, order = M.group(list, partOf)
  M.last.parts = order
  local curEl = WM.element(st, st.cur or st.sel)
  local present = {}
  local S = M.ICON
  ui:begin(L)
  M._ui = ui
  local cursorLines
  M._cursor = nil
  for _, part in ipairs(order) do
    local x, y = scr.posOf(part)
    if x then
      -- the icons in a row off the marker's right edge, at its middle (the quest mark + its title sit top-left / above, the
      -- disc's place name under the marker) (run a: along the lower edge they covered the place names)
      local ix, iy = x + hw * 2 - 2, y + hh
      for _, kind in ipairs(M.KINDS) do
        local set = by[part][kind]
        if set then
          present[kind] = true
          M.drawIcon(kind, ix + S / 2, iy, S, kind == "gem" and colOf(set[1].lq) or nil)
          if #set > 1 then
            ui:text(1, tostring(#set), ix + S - 3, iy - 2, { color = { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.9 }, scale = 0.6 })
          end
          ix = ix + S + (#set > 1 and 7 or 2)
          M.stats.marks = M.stats.marks + 1
          M.last.shown = M.last.shown + 1
        end
      end
      if curEl and part == curEl then cursorLines = { x = x, y = y, w = hw * 2, h = hh * 2, iconsEnd = ix, part = by[part] } end
    end
  end
  M._cursor = cursorLines -- (its list is drawn by M.drawLate, after the quest marks: run a had them on top of the box)
  -- the legend line: the kinds on screen
  local items = {}
  for _, kind in ipairs(M.KINDS) do if present[kind] then items[#items + 1] = kind end end
  if #items > 0 then
    local SC = 0.7
    local th = math.ceil(ui:lineHeight(1) * SC)
    local W = 8
    for _, kind in ipairs(items) do W = W + S + 4 + (ui:textWidth(1, M.LEGEND[kind]) or 60) * SC + 10 end
    local bx, by0 = 14, M.LEGEND_Y
    g.setColor(0, 0, 0, 0.62); g.rectangle("fill", bx, by0, W, th + 6, 5, 5)
    local lx = bx + 6
    for _, kind in ipairs(items) do
      M.drawIcon(kind, lx + S / 2, by0 + 3 + th / 2, S * 0.9, kind == "gem" and { 0.55, 0.9, 1 } or nil)
      lx = lx + S + 4
      ui:text(1, M.LEGEND[kind], lx, by0 + 3, { color = { 1, 1, 1, 1 }, scale = SC })
      lx = lx + (ui:textWidth(1, M.LEGEND[kind]) or 60) * SC + 10
    end
    M.stats.legends = M.stats.legends + 1
  end
  M._ui = nil
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
end

-- pure: where the cursor place's list box goes -> bx, by (left of the marker, else right of its icons; inside the map band
-- TOP..BOTTOM, clear of the quest title that sits right of the marker's top)
M.TOP, M.BOTTOM = 52, M.LEGEND_Y - 4 -- (run b: clamped at 316 the box covered the legend line)
function M.listBox(cur, W, bh)
  local bx = cur.x - W - 6
  if bx < 6 then bx = (cur.iconsEnd or (cur.x + cur.w)) + 6 end
  if bx + W > 634 then bx = 634 - W end
  local by = math.max(cur.y + cur.h / 2 - bh / 2, cur.y - 2) -- (not over the quest title row: PlusMap draws it at y-20..y-6)
  if by + bh > M.BOTTOM then by = cur.y - 22 - bh end -- no room below: above the title row
  by = math.max(M.TOP, by)
  return bx, by
end

-- the cursor's place: one line per spot, on top of the quest marks (PlusMap's wrapper, after its own draw)
function M.drawLate(session, scr, L)
  local cursorLines = M._cursor
  M._cursor = nil
  if M.OFF or not cursorLines then return end
  local ui, g = scr.ui, love.graphics
  local S = M.ICON
  ui:begin(L)
  M._ui = ui
  do
    local SC = 0.72
    local th = math.ceil(ui:lineHeight(1) * SC)
    local rows = {}
    for _, kind in ipairs(M.KINDS) do for _, s in ipairs(cursorLines.part[kind] or {}) do rows[#rows + 1] = s end end
    local MAXW = 300
    local W, nl = 0, 0
    for _, s in ipairs(rows) do
      s._lines = ui:wrap(1, s.label, (MAXW - S - 14) / SC) or { s.label }
      for _, l in ipairs(s._lines) do W = math.max(W, (ui:textWidth(1, l) or 100) * SC + S + 14) end
      nl = nl + #s._lines
    end
    while nl > 9 and #rows > 1 do nl = nl - #rows[#rows]._lines; table.remove(rows) end -- (many spots on one place: the first ones)
    W = math.min(W, MAXW)
    local bh = nl * (th + 1) + #rows + 6
    local bx, by0 = M.listBox(cursorLines, W, bh)
    g.setColor(0, 0, 0, 0.78); g.rectangle("fill", bx, by0, W, bh, 5, 5)
    g.setColor(0.78, 0.76, 0.92, 0.6); g.setLineWidth(1); g.rectangle("line", bx, by0, W, bh, 5, 5)
    local ly = by0 + 3
    for _, s in ipairs(rows) do
      M.drawIcon(s.kind, bx + 4 + S / 2 * 0.8, ly + th / 2, S * 0.8, s.kind == "gem" and colOf(s.lq) or nil)
      for _, l in ipairs(s._lines) do ui:text(1, l, bx + 8 + S, ly, { color = { 1, 1, 1, 1 }, scale = SC }); ly = ly + th + 1 end
      ly = ly + 1
      s._lines = nil
    end
    M.stats.lists = (M.stats.lists or 0) + 1
  end
  M._ui = nil
  ui:finish()
  g.setColor(1, 1, 1, 1)
end

return M
