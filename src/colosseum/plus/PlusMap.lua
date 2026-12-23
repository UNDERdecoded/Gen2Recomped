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
function M.places(c, store, condFn)
  local out = {}
  local tracked = store:var("plus.tracked")
  for id, q in pairs(c.quests or {}) do
    local st = store:quest(id)
    if not st and q.offer and (not condFn or condFn(q.offer)) then st = "offered" end
    if st and st ~= "done" then
      local seen = {}
      local function add(w)
        if type(w) == "table" and w.room and not seen[w.room] then
          seen[w.room] = true
          local room = w.room
          if room:sub(1, 5) == "plus:" then local r = c.rooms[room]; room = r and r.base or room end
          out[#out + 1] = { room = room, plusRoom = w.room:sub(1, 5) == "plus:" and w.room or nil, quest = id, title = q.title or id, tracked = tracked == id } -- mapmarks1: plusRoom (a + town's marker)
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
      local ok, err = pcall(M.draw, s, self, L)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
end

function M.draw(session, scr, L)
  local f = scr.f
  local pf = session.field
  local list = M.places(session.watcher.content, session.store, function(cnd) return pf:cond(cnd, f) end)
  if #list == 0 then return end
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
        ui:text(1, "+ " .. m.title, cx + 10, cy - 10, { color = { 1, 0.86, 0.35, 1 }, shadow = { 0, 0, 0, 0.7 } })
      end
      shown = shown + 1
      M.stats.markers = M.stats.markers + 1
    end
  end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
  M.last = { quests = #list, shown = shown }
end

return M
