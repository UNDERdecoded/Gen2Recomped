-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 9: FLY to CAMPS (user decision D-G5, COLOSSEUM_PLUS.md 16.3 / 16.13a).
--
-- FLY opens the disc's own world map (hm/HmFly -> the field's openMap, FAST TRAVEL rules: visited towns).
-- While a FLY map is up this module adds the open road's CAMPS as extra markers on it:
--   * which: every road stop with `fly = <entry>` (its road room's entry by the camp) that Wes has SEEN
--     (the road record's `stops`, written by road/RoadZones the first time he rides or walks into it);
--   * where: on the line between the road's two town markers, at the stop's distance along the road
--     (z / length) - the map's own pixels, so the marker sits between the towns the road joins;
--   * how it is walked: the map's direction links get town -> camp -> town hops in front of the disc's
--     own town -> town links (a copy: the disc's link table is never changed), so pressing toward the
--     next town stops at the camp first;
--   * how it looks: a small original marker (a tent-shaped gold pip in a dark ring) and the camp's name
--     in the map's description box when the cursor is on it;
--   * the pick: the field's own room change to the road room's camp entry (the road streams in there).
-- Nothing is drawn or added outside a FLY map; vanilla and the plain FAST TRAVEL map are unchanged.

local M = {}
M.BASE = 90000                 -- element ids of the camp markers (the disc's window elements are ~2300-2700)
M.stats = { opened = 0, camps = 0, picks = 0, draws = 0 }

local function session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end

-- the camps FLY can reach: { { id, title, room, entry, a, b, t } } (pure over content + the road record)
function M.camps(content, roadRec)
  local out = {}
  local seen = roadRec and roadRec.stops or {}
  local ids = {}
  for id in pairs(content and content.rooms or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local r = content.rooms[id]
    local seg = type(r.segment) == "table" and r.segment or nil
    if seg and seg.a and seg.b then
      local len = 1
      for _, c in ipairs(seg.curve or {}) do if c[1] > len then len = c[1] end end
      for _, s in ipairs(seg.stops or {}) do
        if s.fly and seen[s.id] then
          out[#out + 1] = { id = s.id, title = s.title or s.id, room = id, entry = s.fly, a = seg.a.place, b = seg.b.place,
            t = math.max(0.08, math.min(0.92, (s.z or 0) / len)), kind = s.kind }
        end
      end
    end
  end
  return out
end

-- a direction mask from a screen delta (up 1, right 2, down 4, left 8): the dominant axis
function M.maskOf(dx, dy)
  if math.abs(dx) >= math.abs(dy) then return dx >= 0 and 2 or 8 end
  return dy >= 0 and 4 or 1
end
local OPP = { [1] = 4, [2] = 8, [4] = 1, [8] = 2 }

-- add the camps to an open map screen (scr = WorldMapScreen object)
function M.add(scr, list)
  local st, f = scr.st, scr.f
  local WM = require("src.colosseum.worldmap.WorldMap")
  -- the town marker element of a disc room name
  local function elOf(name)
    local rid
    for _, rec in ipairs(f.rooms or {}) do if rec.name == name and rec.field then rid = rec.field.rid; break end end
    if not rid then return nil end
    for _, p in ipairs(st.places) do if p.floor == rid and st.shown[p.part] then return p.part end end
    return nil
  end
  local links = {}
  local added = {}
  for k, c in ipairs(list) do
    local ea, eb = elOf(c.a), elOf(c.b)
    local ax, ay = scr.posOf(ea)
    local bx, by = scr.posOf(eb)
    if ax and bx then
      local id = M.BASE + k
      local x, y = ax + (bx - ax) * c.t, ay + (by - ay) * c.t
      scr.pos[id] = { math.floor(x + 0.5), math.floor(y + 0.5) }
      st.shown[id] = true
      st.choosable[#st.choosable + 1] = id
      c.el = id
      added[#added + 1] = c
      local m1, m2 = M.maskOf(x - ax, y - ay), M.maskOf(bx - x, by - y)
      links[#links + 1] = { from = ea, to = id, dir = m1, plusCamp = true }
      links[#links + 1] = { from = id, to = ea, dir = OPP[m1], plusCamp = true }
      links[#links + 1] = { from = id, to = eb, dir = m2, plusCamp = true }
      links[#links + 1] = { from = eb, to = id, dir = OPP[m2], plusCamp = true }
    end
  end
  for _, k in ipairs(st.links or {}) do links[#links + 1] = k end
  st.links = links
  scr.plusCamps = added
  M.stats.camps = M.stats.camps + #added
  pcall(function() require("src.colosseum.plus.town.MapMarks").sync(scr) end) -- mapmarks1: drawn as the disc's own place marker (smaller), loop-road camps placed beside their town
  return added
end

function M.campAt(scr)
  local WM = require("src.colosseum.worldmap.WorldMap")
  local e = WM.element(scr.st, scr.st.cur)
  for _, c in ipairs(scr.plusCamps or {}) do if c.el == e then return c end end
  return nil
end

function M.install()
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  if not okS or type(S) ~= "table" or S._plusCamps then return end
  S._plusCamps = true
  local oOpen = S.open
  function S.open(E, here, ...)
    local scr, why = oOpen(E, here, ...)
    local s = session()
    local tr = E and E._plusTravel
    if scr and s and tr and tr.fly then
      local ok, err = pcall(function()
        local Net = require("src.colosseum.plus.road.RoadNet")
        M.add(scr, M.camps(s.watcher.content, Net.record(s.store)))
      end)
      if not ok then M.lastError = tostring(err) end
      M.stats.opened = M.stats.opened + 1
    end
    return scr, why
  end
  local oDraw = S.draw
  function S:draw(L)
    local r = oDraw(self, L)
    if self.plusCamps and #self.plusCamps > 0 and self.state ~= "done" then pcall(M.draw, self, L) end
    return r
  end
  local oDecide = S.decide
  function S:decide()
    local c = self.plusCamps and self.state == "run" and not self.st.moving and M.campAt(self)
    if c then
      self:menuSound("decide")
      self.result = { camp = c }
      self.state, self.t = "out", 0
      return true
    end
    return oDecide(self)
  end
  local oFinish = S.finish
  function S:finish()
    local c = self.result and self.result.camp
    if not c then return oFinish(self) end
    local E, f = self.E, self.f
    E.map = nil
    self.state = "done"
    if E then E._plusTravel = nil end
    local s = session()
    local ix = s and s.field:roomIndex(f, c.room)
    if not ix then E.phase, E.fade, E.armed = "in", 1, false; return end
    E.phase, E.fade = "out", 1
    E.target = { ix = ix, entry = c.entry, from = f.rec and f.rec.archive, trig = -1 }
    E.armed = false
    E.warps = (E.warps or 0) + 1
    s.field.lastWarp = { room = c.room, entry = c.entry }
    M.stats.picks = M.stats.picks + 1
    M.last = { camp = c.id, room = c.room, entry = c.entry }
    pcall(function() require("src.core.Logger").info("colosseum+ FLY: to camp %s (%s entry %d)", c.id, c.room, c.entry) end)
  end
end

-- the camp markers + the camp's name in the description box (game space, the map's own ui)
function M.draw(scr, L)
  if scr.mapMarks then return end -- mapmarks1: town/MapMarks draws the camps with the disc's marker + its description box
  local ui = scr.ui
  local g = love.graphics
  local k = 1
  local FADE = require("src.colosseum.worldmap.WorldMapScreen").FADE or 0.3
  if scr.state == "in" then k = math.min(1, math.max(0, (scr.t - FADE) / FADE)) elseif scr.state == "out" then k = 1 - math.min(1, scr.t / FADE) end
  if k <= 0 then return end
  ui:begin(L)
  local pulse = 0.75 + 0.25 * math.sin(love.timer.getTime() * 5)
  for _, c in ipairs(scr.plusCamps) do
    local p = scr.pos[c.el]
    if p then
      local x, y = p[1] + 8, p[2] + 8 -- (a marker's position is its top-left, as the disc's markers)
      g.setColor(0.08, 0.06, 0.04, 0.85 * k)
      g.circle("fill", x, y, 8)
      g.setColor(0.95, 0.78, 0.32, k)
      g.circle("line", x, y, 8)
      g.setColor(1, 0.86, 0.45, pulse * k)
      g.polygon("fill", x - 5, y + 4, x + 5, y + 4, x, y - 5) -- a little tent
    end
  end
  local c = M.campAt(scr)
  if c and scr.d and scr.d.els then
    local S = require("src.colosseum.worldmap.WorldMapScreen")
    for _, el in ipairs(scr.d.els) do
      if el.i == S.EL.DESC then
        ui:text(S.FONT, c.title, el.e.x + 8, el.e.y + 2, { color = { 1, 1, 1, k }, shadow = { 0, 0, 0, 0.55 * k } })
        ui:text(S.FONT, "A ROAD CAMP: rest and save here.", el.e.x + 8, el.e.y + 29, { color = { 1, 1, 1, k }, shadow = { 0, 0, 0, 0.55 * k } })
      end
    end
  end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
end

return M
