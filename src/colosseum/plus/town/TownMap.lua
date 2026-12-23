-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 12: NEW TOWNS on the world map's FLY / FAST TRAVEL screen (COLOSSEUM_PLUS.md 16.17).
--
-- A + room with `townMap = { near = "<disc place room>", dx, dy, entry, blurb = "ns.key"? }` is a TOWN of its own on
-- the disc's world map once Wes has been there in this + run (the road record's `visited`, written here the first
-- time the town loads - as RoadNet does for the disc's places). While a + travel map is up (FLY from hm/HmFly or the
-- road's FAST TRAVEL), its marker is added beside the named place's marker (dx / dy map pixels), with direction links
-- to and from that place (a copy of the map's link table: the disc's own table is never changed), the town's name in
-- the description box, and the pick = the field's own room change to the town's `entry`. The disc's map screen and
-- hm/HmFlyCamps' camps are wrapped from outside, the same way; vanilla runs install nothing.

local M = {}
M.BASE = 91000                 -- element ids of the town markers (the camps use 90000+)
M.stats = { opened = 0, towns = 0, picks = 0, draws = 0, marks = 0 }

local function session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end

-- the towns the map may show: { { id, title, near, dx, dy, at, entry, blurb, fly } } (pure over content + the road record)
-- mapmarks1: opts = { fly = true when the map is FLY's, flag = fn(cond) -> bool for `visitedIf` }; a town with `fly = true`
-- (no road reaches it / leaving needs an HM) is listed on FLY's map only; `visitedIf` (a PlusCond) counts as a visit for
-- saves made before the town had a marker; `at = { x, y }` = its marker's spot on the map (else near's marker + dx / dy)
function M.towns(content, roadRec, opts)
  local out = {}
  local seen = roadRec and roadRec.visited or {}
  local ids = {}
  for id in pairs(content and content.rooms or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local r = content.rooms[id]
    local tm = type(r.townMap) == "table" and r.townMap or nil
    local was = tm and (seen[id] or (tm.visitedIf and opts and opts.flag and opts.flag(tm.visitedIf))) -- mapmarks1
    if tm and tm.fly and not (opts and opts.fly) then was = false end -- mapmarks1: FLY-only towns
    if tm and (tm.near or tm.at) and was then
      out[#out + 1] = { id = id, title = tm.title or r.title or id, near = tm.near, dx = tm.dx or 16, dy = tm.dy or -16, at = tm.at, entry = tm.entry or 1, blurb = tm.blurb, icon = tm.icon, fly = tm.fly } -- ice: + icon -- mapmarks1: at / title / fly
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

-- add the towns to an open map screen (mapmarks1: markers / links / description by town/MapMarks - the disc's own marker)
function M.add(scr, list)
  local st, f = scr.st, scr.f
  local function elOf(name)
    if type(name) == "string" and name:sub(1, 5) == "plus:" then return nil end
    local rid
    for _, rec in ipairs(f.rooms or {}) do if rec.name == name and rec.field then rid = rec.field.rid; break end end
    if not rid then return nil end
    for _, p in ipairs(st.places) do if p.floor == rid and st.shown[p.part] then return p.part end end
    return nil
  end
  local added, byId = {}, {}
  for k, t in ipairs(list) do
    local en = elOf(t.near)
    local x, y
    if t.at then x, y = t.at[1], t.at[2] else local ax, ay = scr.posOf(en); if ax then x, y = ax + t.dx, ay + t.dy end end
    if x then
      local id = M.BASE + k
      scr.pos[id] = { math.floor(x + 0.5), math.floor(y + 0.5) }
      st.shown[id] = true
      st.choosable[#st.choosable + 1] = id
      t.el, t.nearEl = id, en
      added[#added + 1] = t
      byId[t.id] = t
      local blurb
      pcall(function() blurb = require("src.colosseum.plus.town.MapMarks").text(t.blurb) end)
      t.lines = require("src.colosseum.plus.town.MapMarks").lines(t.title, blurb or "A town on the volcano's flank.")
    end
  end
  for _, t in ipairs(added) do if not t.nearEl and byId[t.near] then t.nearEl = byId[t.near].el end end -- a town beside another + town
  scr.plusTowns = added
  M.stats.towns = M.stats.towns + #added
  -- the map opened in the town itself: the cursor starts on its marker
  local here = scr.E and scr.E._plusTravel and scr.E._plusTravel.here
  for _, t in ipairs(added) do
    if t.id == here then
      local WM = require("src.colosseum.worldmap.WorldMap")
      local ix = WM.indexOf(st, t.el)
      if ix then st.cur, st.sel, st.target = ix, ix, ix end
    end
  end
  local okM, errM = pcall(function() require("src.colosseum.plus.town.MapMarks").sync(scr) end)
  if not okM then M.lastError = tostring(errM) end
  return added
end

function M.townAt(scr)
  local WM = require("src.colosseum.worldmap.WorldMap")
  local e = WM.element(scr.st, scr.st.cur)
  for _, t in ipairs(scr.plusTowns or {}) do if t.el == e then return t end end
  return nil
end

function M.install()
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  if not okS or type(S) ~= "table" or S._plusTowns then return end
  S._plusTowns = true
  local oOpen = S.open
  function S.open(E, here, ...)
    local scr, why = oOpen(E, here, ...)
    local s = session()
    local tr = E and E._plusTravel
    if scr and s and tr then
      local ok, err = pcall(function()
        local Net = require("src.colosseum.plus.road.RoadNet")
        local fl = function(cnd) local okC, v = pcall(function() return s.field:cond(cnd, E.f) end); return okC and v end -- mapmarks1
        if tr.mode ~= "drive" then M.add(scr, M.towns(s.watcher.content, Net.record(s.store), { fly = tr.fly, flag = fl })) end -- mapmarks1: FLY / FAST TRAVEL only
      end)
      if not ok then M.lastError = tostring(err) end
      M.stats.opened = M.stats.opened + 1
    end
    return scr, why
  end
  local oDraw = S.draw
  function S:draw(L)
    local r = oDraw(self, L)
    if self.plusTowns and #self.plusTowns > 0 and self.state ~= "done" and not self.mapMarks then pcall(M.draw, self, L) end -- mapmarks1: the disc's markers draw them
    return r
  end
  local oDecide = S.decide
  function S:decide()
    local t = self.plusTowns and self.state == "run" and not self.st.moving and M.townAt(self)
    local hereT = t and self.E and self.E._plusTravel and self.E._plusTravel.here -- mapmarks1: the town Wes is in = no journey (as the disc's own floor)
    if t and hereT == t.id then self:menuSound("decide"); self.result = { floor = self.st.here, journey = false }; self.state, self.t = "out", 0; return true end -- mapmarks1
    if t then
      self:menuSound("decide")
      self.result = { plusTown = t }
      self.state, self.t = "out", 0
      return true
    end
    return oDecide(self)
  end
  local oFinish = S.finish
  function S:finish()
    local t = self.result and self.result.plusTown
    if not t then return oFinish(self) end
    local E, f = self.E, self.f
    E.map = nil
    self.state = "done"
    if E then E._plusTravel = nil end
    local s = session()
    local ix = s and s.field:roomIndex(f, t.id)
    if not ix then E.phase, E.fade, E.armed = "in", 1, false; return end
    E.phase, E.fade = "out", 1
    E.target = { ix = ix, entry = t.entry, from = f.rec and f.rec.archive, trig = -1 }
    E.armed = false
    E.warps = (E.warps or 0) + 1
    s.field.lastWarp = { room = t.id, entry = t.entry }
    M.stats.picks = M.stats.picks + 1
    M.last = { town = t.id, entry = t.entry }
    pcall(function() require("src.core.Logger").info("colosseum+ travel: to town %s entry %d", t.id, t.entry) end)
  end
end

-- the town markers + the town's name in the description box (game space, the map's own ui)
function M.draw(scr, L)
  local ui = scr.ui
  local g = love.graphics
  local k = 1
  local FADE = require("src.colosseum.worldmap.WorldMapScreen").FADE or 0.3
  if scr.state == "in" then k = math.min(1, math.max(0, (scr.t - FADE) / FADE)) elseif scr.state == "out" then k = 1 - math.min(1, scr.t / FADE) end
  if k <= 0 then return end
  ui:begin(L)
  local pulse = 0.75 + 0.25 * math.sin(love.timer.getTime() * 5)
  for _, t in ipairs(scr.plusTowns) do
    local p = scr.pos[t.el]
    if p then
      local x, y = p[1] + 8, p[2] + 8
      g.setColor(0.1, 0.05, 0.03, 0.9 * k)
      g.circle("fill", x, y, 9)
      g.setColor(1, 0.55, 0.2, k)
      if t.icon == "snow" then g.setColor(0.6, 0.85, 1, k) end -- ice: THE NORTHREACH's marker (plus/ice)
      g.circle("line", x, y, 9)
      if t.icon == "snow" then -- ice: a snowflake (an original marker) instead of the flame
        g.setColor(0.92, 0.97, 1, k); g.setLineWidth(1.5)
        for a = 0, 2 do local an = a * math.pi / 3 + 0.2 * pulse; g.line(x - math.cos(an) * 6, y - math.sin(an) * 6, x + math.cos(an) * 6, y + math.sin(an) * 6) end
      else -- ice
      -- a little flame over three steps (an original marker)
      g.setColor(1, 0.5 + 0.2 * pulse, 0.15, k)
      g.polygon("fill", x - 4, y + 2, x + 4, y + 2, x, y - 7)
      g.setColor(0.8, 0.62, 0.45, k)
      g.rectangle("fill", x - 6, y + 3, 12, 2); g.rectangle("fill", x - 4, y + 5, 8, 2)
      end -- ice
    end
  end
  local t = M.townAt(scr)
  if t and scr.d and scr.d.els then
    local S = require("src.colosseum.worldmap.WorldMapScreen")
    local blurb = "A town on the volcano's flank."
    pcall(function()
      local s = session()
      local C = require("src.colosseum.plus.PlusContent")
      local ns, key = tostring(t.blurb or ""):match("^([^%.]+)%.(.+)$")
      local line = ns and C.text(s.watcher.content, ns, key, "en")
      if type(line) == "string" then blurb = line end
    end)
    for _, el in ipairs(scr.d.els) do
      if el.i == S.EL.DESC then
        ui:text(S.FONT, t.title, el.e.x + 8, el.e.y + 2, { color = { 1, 1, 1, k }, shadow = { 0, 0, 0, 0.55 * k } })
        ui:text(S.FONT, blurb, el.e.x + 8, el.e.y + 29, { color = { 1, 1, 1, k }, shadow = { 0, 0, 0, 0.55 * k } })
      end
    end
  end
  ui:finish()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
end

-- per frame (hm/HmGround.tick): the first time a town loads it counts as visited (+ road record), and the map
-- screen is wrapped (cheap once done)
function M.tick(s, f)
  pcall(M.install)
  if not (s and f and f.rec and f.rec.plusRoom and f.rec.plusRoom.townMap) then return end
  if M._lastRec == f.rec then return end
  M._lastRec = f.rec
  local Net = require("src.colosseum.plus.road.RoadNet")
  local rec = Net.record(s.store)
  if not rec.visited[f.rec.name] then
    rec.visited[f.rec.name] = true
    s.store.dirty = true
    M.stats.marks = M.stats.marks + 1
    pcall(function() s.saveRules:writePlus() end)
  end
end

return M
