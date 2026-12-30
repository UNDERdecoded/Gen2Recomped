-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ON THE WORLD MAP (foundation round 3): quest places marked on the
-- game's world map screen (worldmap/WorldMapScreen, window 0xBD).
--
-- A quest's `where` and its steps' `where` name a room. A marker goes on the
-- world map place of that room's AREA: the place rows (colosseum_mail27's
-- places: floor = a room id) are matched to the room by the area prefix of the
-- room names ("M1_out" and "M1_houseA_1F" are both Phenac: "M1"). The marker is
-- a small gold diamond on the place's own marker element (the game's layout
-- positions), the tracked quest's brighter, with the quest's title beside it
-- while the cursor is on that place. Done quests and locked offers have none.
-- WorldMapScreen.draw is wrapped from here (once); outside a COLOSSEUM+ run the
-- wrapper only calls the original.

local M = {}
M.stats = { draws = 0, markers = 0 }

local function active()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end

-- pure: the area prefix of a room name ("M1_out" -> "M1"); "plus:" rooms use their base room
function M.area(name)
  if type(name) ~= "string" then return nil end
  return name:match("^(%u+%d+)_") or name
end

-- the quests' places: { { room, quest, title, tracked } } for quests in play (pure: tests)
function M.places(c, store, condFn, heardFn) -- cpqflow1: heardFn(qid) - an offer nobody gave yet marks nothing (as the journal)
  local out = {}
  local tracked = store:var("plus.tracked")
  local QD = require("src.colosseum.plus.ux.QuestDest") -- cpqflow1
  for id, q in pairs(c.quests or {}) do
    local st = store:quest(id)
    if not st and q.offer and (not condFn or condFn(q.offer)) and (not heardFn or heardFn(id)) then st = "offered" end -- cpqflow1: (heardFn)
    if st and q.journal ~= nil and not require("src.colosseum.plus.PlusJournal").listable(q, condFn and { cond = condFn } or nil) then st = nil end -- cpqflow2: TEST quests marked only on a dev install
    if st and st ~= "done" then
      local seen = {}
      local function add(w)
        if type(w) == "table" and w.room and not seen[w.room] then
          seen[w.room] = true
          local room = w.room
          local plusRoom = w.room:sub(1, 5) == "plus:" and w.room or nil -- cpqflow1: (was inline)
          if room:sub(1, 5) == "plus:" then
            -- cpqflow1: a + room's map place through the door graph (QuestDest.areaOf); its `base` is only its geometry host
            local a = QD.areaOf(c, room)
            if a and a.kind == "disc" then room, plusRoom = a.room, nil
            elseif a and a.kind == "town" then room, plusRoom = a.near or room, a.id
            elseif a and a.kind == "road" then room, plusRoom = a.a or room, nil
            else local r = c.rooms[room]; room = r and r.base or room end
          end
          out[#out + 1] = { room = room, plusRoom = plusRoom, quest = id, title = q.title or id, tracked = tracked == id } -- mapmarks1: plusRoom (a + town's marker) -- cpqflow1: (plusRoom from QuestDest)
        end
      end
      add(q.where)
      for _, s in ipairs(q.steps or {}) do
        local done = s.flag and store:flag(id .. "." .. s.flag)
        if not done then add(s.where) end
      end
    end
  end
  table.sort(out, function(a, b) return a.quest < b.quest end)
  return out
end

-- the world map row (index into places) of a room's area: floors -> room names through f.rooms
function M.rowFor(f, places, room)
  local want = M.area(room)
  local nameOf = {}
  for _, r in ipairs(f.rooms or {}) do
    local rid = r.field and r.field.rid
    if rid and r.name == r.archive then nameOf[rid] = r.name end
  end
  for i, p in ipairs(places or {}) do
    if M.area(nameOf[p.floor]) == want then return i end
  end
  return nil
end

function M.install()
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  if not okS or type(S) ~= "table" or S._plusMap then return end
  S._plusMap = true
  local oDraw = S.draw
  S.draw = function(self, L, ...)
    local r = oDraw(self, L, ...)
    local s = active()
    if s and self.state == "run" then
      do local okS, errS = pcall(function() require("src.colosseum.plus.legends.SpotMarks").draw(s, self, L) end); if not okS then M.spotError = tostring(errS) end end -- cpiconmap1: learned gem / homecoming / call spots (under the quest marks)
      local ok, err = pcall(M.draw, s, self, L)
      if not ok then M.lastError = tostring(err) end
      do local okS, errS = pcall(function() require("src.colosseum.plus.legends.SpotMarks").drawLate(s, self, L) end); if not okS then M.spotError = tostring(errS) end end -- cpiconmap1: the cursor place's spot list, over the quest marks
    end
    return r
  end
end

function M.draw(session, scr, L)
  local f = scr.f
  local pf = session.field
  local QG = require("src.colosseum.plus.ux.QuestGivers") -- cpqflow1
  local list = M.places(session.watcher.content, session.store, function(cnd) return pf:cond(cnd, f) end,
    function(qid) return QG.heard(session.store, session.watcher.content, qid) end) -- cpqflow1: (heard, as the journal)
  if #list == 0 then pcall(M.drawTracked, session, scr, L); return end -- cpqflow1: (a tracked quest with no place still shows its hint)
  local st = scr.st
  local g = love.graphics
  local ui = scr.ui
  ui:begin(L)
  local WM = require("src.colosseum.worldmap.WorldMap")
  local curEl = WM.element(st, st.cur or st.sel)
  local shown = 0
  -- mapmarks1: the quest mark is the disc's own place-marker sprite (world_map's atlas), small and tinted gold (its white
  -- turns gold, its red rim stays): the + towns (town/MapMarks) get theirs on their own marker
  local tpl = require("src.colosseum.plus.town.MapMarks").template(scr.d0 or scr.d)
  local sp = tpl and scr.d.layout.sprites[tpl.s]
  local tex = sp and scr:spriteTex(sp)
  local townEl = {}
  for _, t in ipairs(scr.plusTowns or {}) do townEl[t.id] = t.el end
  local done = {}
  for _, m in ipairs(list) do
    local row = M.rowFor(f, st.places, m.room)
    local p = row and st.places[row]
    local x, y
    local part = p and p.part
    if m.plusRoom and townEl[m.plusRoom] then part = townEl[m.plusRoom]; p = { part = part } -- mapmarks1: on the + town's marker
    elseif m.plusRoom then local r = session.watcher.content.rooms[m.plusRoom]; if r and r.townMap then p = nil end end -- mapmarks1: a + town not on this map: no mark (its base is Phenac's house)
    if p then x, y = scr.posOf(p.part) end
    if x and (st.shown == nil or st.shown[p.part] ~= false) and not done[p.part .. (m.tracked and "t" or "")] then
      done[p.part .. (m.tracked and "t" or "")] = true
      local cx, cy = x + 4, y - 10
      local s = m.tracked and 7 or 5
      if tex then
        local sz = m.tracked and 19 or 15
        g.setColor(1, m.tracked and 0.86 or 0.72, m.tracked and 0.3 or 0.18, 1)
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, math.floor(cx - sz / 2), math.floor(cy - sz / 2), sz, sz)
      else
      g.setColor(0, 0, 0, 0.7)
      g.polygon("fill", cx, cy - s - 1, cx + s + 1, cy, cx, cy + s + 1, cx - s - 1, cy)
      g.setColor(1, m.tracked and 0.86 or 0.72, m.tracked and 0.3 or 0.18, 1)
      g.polygon("fill", cx, cy - s, cx + s, cy, cx, cy + s, cx - s, cy)
      end -- mapmarks1
      if curEl and p.part == curEl then
        local tx = math.max(4, math.min(cx + 10, 636 - (ui:textWidth(1, "+ " .. m.title) or 0))) -- cpiconmap1: kept on screen (run b: a title off Outskirt Stand ran past the right edge)
        ui:text(1, "+ " .. m.title, tx, cy - 10, { color = { 1, 0.86, 0.35, 1 }, shadow = { 0, 0, 0, 0.7 } })
      end
      shown = shown + 1
      M.stats.markers = M.stats.markers + 1
    end
  end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
  M.last = { quests = #list, shown = shown }
  local okT, errT = pcall(M.drawTracked, session, scr, L) -- cpqflow1: the TRACKED quest's next place, highlighted
  if not okT then M.trackError = tostring(errT) end
end

-- ---- cpqflow1: the tracked quest on the map (user 2026-12-27: "If tracking a quest show it on the travel map highlighted
-- in the area your supposed to go") ------------------------------------------------------------------------------------------
M.trackStats = { draws = 0, marked = 0, hints = 0, roads = 0 }

-- the screen spot (centre) of a map area on an open map screen: x, y, extra { ax, ay, bx, by } for a road (nil = not on it)
function M.spotXY(session, scr, area, w)
  local f, st = scr.f, scr.st
  local tpl = require("src.colosseum.plus.town.MapMarks").template(scr.d0 or scr.d)
  local hw, hh = math.abs(tpl and tpl.w or 33) / 2, math.abs(tpl and tpl.h or 33) / 2
  local function rowXY(room)
    local row = room and M.rowFor(f, st.places, room)
    local p = row and st.places[row]
    if not p or (st.shown and st.shown[p.part] == false) then return nil end
    local x, y = scr.posOf(p.part)
    if x then return x + hw, y + hh end
  end
  if area.kind == "disc" then return rowXY(area.room) end
  if area.kind == "town" then
    for _, t in ipairs(scr.plusTowns or {}) do
      if t.id == area.id then local x, y = scr.posOf(t.el); if x then return x + hw, y + hh end end
    end
    return rowXY(area.near) -- (a town not on this map yet: the place it lies by)
  end
  if area.kind == "road" then
    local ax, ay = rowXY(area.a)
    local bx, by = rowXY(area.b)
    if ax and bx then
      local t = 0.5
      if w and tonumber(w.z) and area.len then t = math.max(0.08, math.min(0.92, w.z / area.len)) end
      return ax + (bx - ax) * t, ay + (by - ay) * t, { ax, ay, bx, by }
    end
    return ax or bx, ay or by
  end
  return nil
end

-- the callout's lines for the tracked quest (pure over content + store: tests) -> { title, place, step, hint, kind } | nil
function M.trackedInfo(c, store, f)
  local qid = store:var("plus.tracked")
  local QD = require("src.colosseum.plus.ux.QuestDest")
  local cur = QD.current(c, store, qid)
  if not cur then return nil end
  local Content = require("src.colosseum.plus.PlusContent")
  local function tx(key)
    if type(key) ~= "string" then return nil end
    local s = Content.text(c, qid, key, "en")
    if type(s) == "table" then s = table.concat(s, " ") end
    return s
  end
  local q = cur.q
  local info = { qid = qid, title = q.title or qid, kind = q.type or "side", cur = cur }
  if cur.step then info.step = tx(cur.step.text) or tx(cur.step.title) or cur.step.id
  else info.step = tx(q.offerHint) or tx(q.hint) end
  if cur.hint then
    info.hint = type(cur.hint) == "string" and cur.hint or "No fixed place - see the journal."
    return info
  end
  local area, w = QD.spot(c, cur)
  info.area, info.w = area, w
  local label = w and type(w.label) == "string" and tx(w.label)
  if not label and w and w.room then
    pcall(function() label = require("src.online.PlaceNames").coloRoom(f, w.room, "colosseum") end)
  end
  info.place = label or (w and w.room)
  if not area then info.hint = "Not on the map yet - see the journal." end
  return info
end

function M.drawTracked(session, scr, L)
  local c, store = session.watcher.content, session.store
  local info = M.trackedInfo(c, store, scr.f)
  if not info then return end
  local g = love.graphics
  local ui = scr.ui
  local col = require("src.colosseum.plus.PlusJournal").TYPE_COL[info.kind] or { 1, 0.86, 0.35 }
  local t = love.timer.getTime()
  local pulse = 0.5 + 0.5 * math.sin(t * 4)
  ui:begin(L)
  local x, y, road
  if info.area then x, y, road = M.spotXY(session, scr, info.area, info.w) end
  if road then
    -- the road lit between its two end places
    g.setLineWidth(6); g.setColor(col[1], col[2], col[3], 0.22 + 0.12 * pulse); g.line(road[1], road[2], road[3], road[4])
    g.setLineWidth(2); g.setColor(col[1], col[2], col[3], 0.85); g.line(road[1], road[2], road[3], road[4])
    g.setLineWidth(1)
    M.trackStats.roads = M.trackStats.roads + 1
  end
  if x then
    -- glow + pulsing ring + a small diamond core
    for k = 4, 1, -1 do g.setColor(col[1], col[2], col[3], 0.07 * k * (0.6 + 0.4 * pulse)); g.circle("fill", x, y, 10 + k * 5 + pulse * 4) end
    g.setLineWidth(3); g.setColor(col[1], col[2], col[3], 0.95); g.circle("line", x, y, 16 + pulse * 7)
    g.setLineWidth(1); g.setColor(1, 1, 1, 0.9); g.circle("line", x, y, 16 + pulse * 7 + 3)
    g.setColor(0, 0, 0, 0.75); g.polygon("fill", x, y - 7, x + 7, y, x, y + 7, x - 7, y)
    g.setColor(col[1], col[2], col[3], 1); g.polygon("fill", x, y - 5, x + 5, y, x, y + 5, x - 5, y)
    M.trackStats.marked = M.trackStats.marked + 1
  else
    M.trackStats.hints = M.trackStats.hints + 1
    if not info.hint then info.hint = "Not on your map yet - head for " .. tostring(info.place or "the place in the journal") .. "." end -- (run b: a road whose ends are not visited yet drew nothing)
  end
  -- the callout: TRACKED + title (the quest's colour), the place, the step (or the hint)
  local W, SC = 250, 0.78 -- (run a: the place line ran out of the box at full size - everything wraps, a smaller face)
  local lines = {}
  local function add(s, cl) for _, l in ipairs(ui:wrap(1, s, (W - 14) / SC) or { s }) do lines[#lines + 1] = { l, cl } end end
  add((info.kind == "main" and "MAIN  " or "SIDE  ") .. info.title, { col[1], col[2], col[3], 1 })
  if info.place and x then add("> " .. tostring(info.place), { 1, 1, 1, 1 }) end
  if info.step then add(info.step, { 0.85, 0.9, 0.88, 1 }) end
  local stepEnd = #lines
  if info.hint then add(info.hint, { 1, 0.86, 0.35, 1 }) end
  while #lines > 8 and stepEnd > 2 do table.remove(lines, stepEnd); stepEnd = stepEnd - 1 end -- (run c: the hint was cut - the step's tail goes first)
  while #lines > 8 do table.remove(lines) end
  local th = math.ceil(ui:lineHeight(1) * SC)
  local bh = #lines * (th + 1) + 10
  local TOP, BOTTOM = 52, 318 -- (the map between the A / B keys and the place description panel)
  local bx, by
  if x then
    bx = (x + 30 + W < 632) and (x + 30) or (x - 30 - W)
    if bx < 6 then bx = 6 end
    by = math.max(TOP, math.min(BOTTOM - bh, y - bh - 24)) -- (above the marker: the panel below is the disc's)
    if by + bh > y - 18 and by < y + 18 then by = math.min(BOTTOM - bh, y + 24) end
  else bx, by = 16, TOP end
  g.setColor(0, 0, 0, 0.72); g.rectangle("fill", bx, by, W, bh, 6, 6)
  g.setColor(col[1], col[2], col[3], 0.95); g.rectangle("fill", bx, by, 4, bh)
  g.setLineWidth(1); g.setColor(col[1], col[2], col[3], 0.6); g.rectangle("line", bx, by, W, bh, 6, 6)
  if x then g.setColor(col[1], col[2], col[3], 0.7); g.line(x + (bx > x and 18 or -18), y, bx > x and bx or bx + W, by + bh / 2) end
  local ly = by + 5
  for _, l in ipairs(lines) do ui:text(1, l[1], bx + 10, ly, { color = l[2], scale = SC }); ly = ly + th + 1 end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.trackStats.draws = M.trackStats.draws + 1
  M.lastTracked = { qid = info.qid, x = x, y = y, place = info.place, step = info.step, hint = info.hint, road = road ~= nil }
end

return M
