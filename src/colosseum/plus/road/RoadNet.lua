-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, round 5: the ROAD NETWORK and the TRAVEL SEAM
-- (COLOSSEUM_PLUS.md 15.2 / 15.6 seams 1-2, decision OR1).
--
-- The network = every + room whose data has a `segment` (rooms/road_*.lua);
-- each names its two ends by disc room (a world-map place's room, by
-- reference) and the entry the world map's arrival uses there.
--
-- In a COLOSSEUM+ run only (vanilla never reaches any of this):
--   * leaving a place by its map edge (the field's openMap: map-edge exits and
--     scripts' floor changes to the world map) first offers DRIVE / FAST TRAVEL
--     / STAY when a built road starts here;
--   * FAST TRAVEL opens the game's world map screen as vanilla, but a place
--     that a built road reaches can be chosen only once VISITED (OR1); places
--     no road reaches yet stay the vanilla journey (15.3: "a segment that is
--     not built yet has no DRIVE entry");
--   * DRIVE opens the same screen in route mode: only places a built road
--     from here reaches can be chosen; the pick loads the road room at the
--     end that starts here (no journey cutscene); the world map's own POST
--     script still runs as the map is left (its story-flag bookkeeping);
--   * the road's far end (road/RoadPatch) loads the town at the world map's
--     arrival entry, `from` = the place the ride started (as a journey);
--   * VISITED: a place's floor is marked the moment one of its rooms loads
--     (15.7: written at once, so a crash after the arrival keeps it). Old +
--     slots (no road record yet) count every place whose world-map marker
--     already shows as visited (15.7); a NEW GAME starts with none.
-- The choice / map filter are wrappers installed once on the world map
-- screen and the field's events; each does nothing outside a + run.

local M = {}
M.stats = { choices = 0, drives = 0, fast = 0, stays = 0, filtered = 0, arrivals = 0, marks = 0 }
M.OPTIONS = { "DRIVE", "FAST TRAVEL", "STAY" }

local function session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end
M.session = session

-- ---- the network (pure: tests) ------------------------------------------------------------
-- content -> { { room = "plus:road_r1", seg = def.segment, a = end, b = end } }
function M.roads(content)
  local out = {}
  for id, r in pairs(content and content.rooms or {}) do
    if type(r.segment) == "table" and r.segment.a and r.segment.b and not r.segment.sea and not r.segment.seabed then -- (ROAD round 2: the sea route is reached by doors, not DRIVE)
      out[#out + 1] = { room = id, seg = r.segment, a = r.segment.a, b = r.segment.b, title = r.title }
    end
  end
  table.sort(out, function(x, y) return x.room < y.room end)
  return out
end

-- validation of a segment record: list of problems (empty = fine)
function M.validate(r)
  local errs = {}
  local s = r and r.segment
  if type(s) ~= "table" then return { "no segment" } end
  for _, e in ipairs({ "a", "b" }) do
    local v = s[e]
    if type(v) ~= "table" or type(v.place) ~= "string" or v.place:sub(1, 5) == "plus:" then errs[#errs + 1] = e .. ": { place = <disc room>, entry, title }" end
    if type(v) == "table" and v.entry ~= nil and type(v.entry) ~= "number" then errs[#errs + 1] = e .. ".entry: a number" end
    if type(v) == "table" and v.also ~= nil and type(v.also) ~= "table" then errs[#errs + 1] = e .. ".also: a list of room names" end
  end
  if type(s.curve) ~= "table" or #s.curve < 2 then errs[#errs + 1] = "curve: at least two { z, x } points" end
  local c = s.chunks
  if type(c) ~= "table" or not (c.x0 and c.x1 and c.z0 and c.z1) or c.x1 < c.x0 or c.z1 < c.z0 then errs[#errs + 1] = "chunks: { x0, x1, z0, z1 }" end
  if type(c) == "table" and c.x1 and c.x0 and c.z1 and c.z0 and (c.x1 - c.x0 + 1) * (c.z1 - c.z0 + 1) > 120 then errs[#errs + 1] = "chunks: at most 120 per segment" end
  for i, st in ipairs(s.stops or {}) do
    if type(st) ~= "table" or type(st.id) ~= "string" or type(st.x) ~= "number" or type(st.z) ~= "number" then errs[#errs + 1] = ("stops[%d]: { id, x, z, r, name }"):format(i) end
  end
  -- round 6: road events (OR-R5): { id, kind = "roadblock", z, x?, r?, trainer, cleared = <+ flag>, script? }
  for i, ev in ipairs(s.events or {}) do
    if type(ev) ~= "table" or type(ev.id) ~= "string" or type(ev.z) ~= "number" then errs[#errs + 1] = ("events[%d]: { id, kind, z, trainer }"):format(i)
    else
      if ev.kind ~= "roadblock" and ev.kind ~= "chase" then errs[#errs + 1] = ("events[%d].kind: \"roadblock\" or \"chase\""):format(i) end
      if ev.trainer ~= nil and type(ev.trainer) ~= "string" then errs[#errs + 1] = ("events[%d].trainer: a + trainer ref"):format(i) end
    end
  end
  if s.dir ~= nil and type(s.dir) ~= "number" then errs[#errs + 1] = "dir: degrees (the fallback heading a -> b)" end
  -- ROAD round 1: rivers / washes, pools, canyons, terrain character
  for i, rv in ipairs(s.rivers or {}) do
    if type(rv) ~= "table" or type(rv.id) ~= "string" or type(rv.pts) ~= "table" or #rv.pts < 2 then errs[#errs + 1] = ("rivers[%d]: { id, pts = { { x, z }, ... } }"):format(i)
    else
      for _, k in ipairs({ "fords", "rapids", "surf" }) do
        for j, r in ipairs(rv[k] or {}) do
          if type(r) ~= "table" or type(r[1]) ~= "number" or type(r[2]) ~= "number" or r[2] < r[1] then errs[#errs + 1] = ("rivers[%d].%s[%d]: { s0, s1 }"):format(i, k, j) end
        end
      end
      for j, r in ipairs(rv.surf or {}) do if not (type(r) == "table" and (type(r.wild) == "string" or type(r[3]) == "string")) then errs[#errs + 1] = ("rivers[%d].surf[%d].wild: an encounter table"):format(i, j) end end
    end
  end
  for i, p in ipairs(s.pools or {}) do
    if type(p) ~= "table" or type(p.id) ~= "string" or type(p.x) ~= "number" or type(p.z) ~= "number" then errs[#errs + 1] = ("pools[%d]: { id, x, z, r }"):format(i) end
  end
  for i, c in ipairs(s.canyons or {}) do
    if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" then errs[#errs + 1] = ("canyons[%d]: { z0, z1, wall, half }"):format(i) end
  end
  for k, b in pairs(s.biomes or {}) do
    if type(b) ~= "table" or type(b.table) ~= "string" then errs[#errs + 1] = "biomes." .. tostring(k) .. ": { table = <encounter table>, night?, rate }" end
  end
  return errs
end

-- the archive name of a floor id (a place) through the field's rooms
function M.floorName(f, floor)
  for _, r in ipairs(f and f.rooms or {}) do
    if r.field and r.field.rid == floor and r.name == r.archive then return r.name end
  end
  -- ROAD round 1: a place whose floor's room is not its archive's own name (the Under: M4_out_2 in M4_out)
  for _, r in ipairs(f and f.rooms or {}) do
    if r.field and r.field.rid == floor and not r.plusRoom then return r.name end
  end
  return nil
end
function M.floorOf(f, name)
  for _, r in ipairs(f and f.rooms or {}) do
    if r.name == name and r.archive == name and r.field then return r.field.rid end
  end
  return nil
end

-- ROAD round 1: an end is its world-map place's room, or one of the same area's other outdoor rooms
-- whose map edge opens the world map (`also = { "S2_out_1", ... }`, e.g. the hideout's three yards)
function M.isEnd(e, name)
  if not (e and name) then return false end
  if e.place == name then return true end
  for _, n in ipairs(e.also or {}) do if n == name then return true end end
  return false
end

-- the road from place `from` (room name) to `to`: road, startEnd ("a" | "b"), farEnd
function M.between(roads, from, to)
  for _, r in ipairs(roads) do
    if M.isEnd(r.a, from) and M.isEnd(r.b, to) then return r, "a", "b" end
    if M.isEnd(r.b, from) and M.isEnd(r.a, to) then return r, "b", "a" end
  end
  return nil
end

function M.fromHere(roads, here)
  local out = {}
  for _, r in ipairs(roads) do
    if M.isEnd(r.a, here) then out[#out + 1] = { road = r, start = "a", dest = r.b.place } end
    if M.isEnd(r.b, here) then out[#out + 1] = { road = r, start = "b", dest = r.a.place } end
  end
  return out
end

-- does any built road reach place `name`?
function M.reached(roads, name)
  for _, r in ipairs(roads) do if M.isEnd(r.a, name) or M.isEnd(r.b, name) then return true end end
  return false
end

-- ROAD round 1: the network as a graph (pure: tests, the report): place -> { neighbour place = road room }
function M.graph(roads)
  local g = {}
  for _, r in ipairs(roads) do
    g[r.a.place] = g[r.a.place] or {}
    g[r.b.place] = g[r.b.place] or {}
    g[r.a.place][r.b.place] = r.room
    g[r.b.place][r.a.place] = r.room
  end
  return g
end

-- every place reachable by road from `start` (breadth first)
function M.reachable(roads, start)
  local g = M.graph(roads)
  local seen, q, head = { [start] = 0 }, { start }, 1
  while head <= #q do
    local p = q[head]; head = head + 1
    for nb in pairs(g[p] or {}) do if seen[nb] == nil then seen[nb] = seen[p] + 1; q[#q + 1] = nb end end
  end
  return seen
end

-- roadroute1 (user: "when I reach the construction site after driving there it doesn't let me drive to Pyrite town, it's not selectable"):
-- a place no single road reaches from here is ridden to over several roads, through places Wes has already visited. The fewest roads
-- -> { { road, start, from, to }, ... } or nil (pure: tests)
M.MAX_LEGS = 5
function M.route(roads, from, to, visited)
  if not (from and to) or from == to then return nil end
  local places, seen = {}, {}
  for _, r in ipairs(roads or {}) do
    for _, e in ipairs({ r.a, r.b }) do if not seen[e.place] then seen[e.place] = true; places[#places + 1] = e end end
  end
  table.sort(places, function(x, y) return x.place < y.place end)
  local q, head, done = { { at = from, legs = {} } }, 1, { [from] = true }
  while q[head] do
    local n = q[head]; head = head + 1
    if #n.legs < M.MAX_LEGS then
      for _, e in ipairs(places) do
        local goal = M.isEnd(e, to)
        if not done[e.place] and (goal or (visited and visited[e.place])) then
          local road, s = M.between(roads, n.at, goal and to or e.place)
          if road then
            local legs = {}
            for i, l in ipairs(n.legs) do legs[i] = l end
            legs[#legs + 1] = { road = road, start = s, from = n.at, to = goal and to or e.place }
            if goal then return legs end
            done[e.place] = true
            q[#q + 1] = { at = e.place, legs = legs }
          end
        end
      end
    end
  end
  return nil
end

-- at a road's end: the next road of the ride Wes picked, or nil (he is there, turned back, or picked no such ride)
function M.nextLeg(s, place)
  local rt = s and s.store and M.record(s.store).route
  if type(rt) ~= "table" or not rt.to then return nil end
  local legs = place == rt.via and M.route(M.roads(s.watcher.content), place, rt.to, M.record(s.store).visited) or nil
  if not legs then M.record(s.store).route = nil; s.store.dirty = true; return nil end
  rt.from, rt.via = place, legs[1].to
  s.store.dirty = true
  return legs[1]
end

-- the choosable rule for a world-map place (pure): mode "drive" | "fast"
function M.allowed(mode, roads, here, dest, visited)
  if dest == nil then return true end
  if dest == here then return true end
  if mode == "drive" then return M.between(roads, here, dest) ~= nil or M.route(roads, here, dest, visited) ~= nil end
  if mode == "fast" then return (visited and visited[dest]) or not M.reached(roads, dest) end
  return true
end

-- pt_c2 (PLAYTEST C2, coordinator decision): a place the story's map marker opens (vanilla would offer it) that
-- NEITHER DRIVE (no built road from here) NOR FAST TRAVEL (a road place not visited yet, OR1) offers from here - e.g.
-- Pyrite seen from D4_out after Phenac - gets a toast naming the road to ride. Fast-travel rules unchanged.
-- pure: markers = { { name = room, flag = n } } (set markers only); returns the toast text or nil
M.HINT_ON = true -- pt_c2
function M.hintFor(roads, here, markers, visited, title) -- pt_c2
  if not M.HINT_ON or not here then return nil end
  local best
  for _, mk in ipairs(markers or {}) do
    local nm = mk.name
    if nm and nm ~= here and not M.allowed("drive", roads, here, nm, visited) and not M.allowed("fast", roads, here, nm, visited)
      and (not best or (mk.flag or 0) > (best.flag or 0)) then best = mk end
  end
  if not best then return nil end
  local pick, pickFar, pickNear
  for _, r in ipairs(roads or {}) do
    for _, e in ipairs({ { r.a, r.b }, { r.b, r.a } }) do
      local far, near = e[1], e[2]
      if M.isEnd(far, best.name) then
        local ok = visited and visited[near.place]
        if not pick or (ok and not (visited and visited[pickNear.place])) then pick, pickFar, pickNear = r, far, near end
      end
    end
  end
  if not pick then return nil end
  local tt = title or function(e) return e.title or e.place end
  local dest, from = tt(pickFar), tt(pickNear)
  local road = pick.title or pick.room
  if visited and visited[pickNear.place] then
    return ("%s: no road from here yet - FAST TRAVEL to %s, then DRIVE %s"):format(dest, from, road)
  end
  return ("%s: no road from here yet - DRIVE %s from %s"):format(dest, road, from)
end

-- pt_c2: the set world-map markers (vanilla's choosable places) as { name, flag } for hintFor
function M.markers(f)
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  local d = okS and S.data and select(2, pcall(S.data, f))
  local WM = require("src.colosseum.worldmap.WorldMap")
  local out = {}
  for _, p in ipairs(type(d) == "table" and d.model and d.model.places or {}) do
    if p.flag and p.flag ~= 0 and WM.isSet(f.flags, p.flag) then
      local nm = M.floorName(f, p.floor)
      if nm then out[#out + 1] = { name = nm, flag = p.flag } end
    end
  end
  return out
end

-- pt_c2: the hint for the field's current place (nil outside a + run / when every marker is offered)
function M.hint(s, f, here)
  if not (s and f and here) then return nil end
  local okT, T = pcall(require, "src.colosseum.plus.PlusStoryText")
  local title = okT and T.endTitle and function(e) local t = T.endTitle(e, f); return t ~= "" and t or e.place end or nil
  local ok, txt = pcall(M.hintFor, M.roads(s.watcher.content), here, M.markers(f), M.record(s.store).visited, title)
  if ok and txt then M.stats.hints = (M.stats.hints or 0) + 1; return txt end
  return nil
end

-- ---- the road record in the + save ------------------------------------------------------
-- store.doc.road = { visited = { [room name] = true }, odometer, rideSteps, spot = {...}, migrated }
function M.record(store)
  local d = store.doc
  if type(d.road) ~= "table" then d.road = { visited = {}, odometer = 0, rideSteps = 0 }; store.dirty = true end
  d.road.visited = d.road.visited or {}
  return d.road
end

-- old + slots: every place whose marker shows counts as visited (once); a NEW GAME: none
function M.migrate(s, f)
  local rec = M.record(s.store)
  if rec.migrated then return false end
  rec.migrated = true
  s.store.dirty = true
  if s.newGame then return false end
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  local d = okS and S.data and select(2, pcall(S.data, f))
  local WM = require("src.colosseum.worldmap.WorldMap")
  local n = 0
  for _, p in ipairs(type(d) == "table" and d.model and d.model.places or {}) do
    if WM.isSet(f.flags, p.flag) then
      local nm = M.floorName(f, p.floor)
      if nm and not rec.visited[nm] then rec.visited[nm] = true; n = n + 1 end
    end
  end
  rec.migratedPlaces = n
  return true
end

-- the place (world-map row's room) a room belongs to: its own name when it is a place
function M.placeOf(f, rec)
  if not rec or rec.plusRoom then return nil end
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  local d = okS and S.data and select(2, pcall(S.data, f))
  local rid = rec.field and rec.field.rid
  for _, p in ipairs(type(d) == "table" and d.model and d.model.places or {}) do
    if p.floor == rid then return rec.name end
  end
  return nil
end

-- per frame (PlusBoot via RoadPatch.tick): mark the place on screen visited
function M.track(s, f)
  if not (s and f and f.rec) then return end
  if f.rec == M._lastRec then return end
  M._lastRec = f.rec
  pcall(M.migrate, s, f)
  local name = M.placeOf(f, f.rec)
  if name then
    local rec = M.record(s.store)
    if rec.route then rec.route = nil; s.store.dirty = true end -- roadroute1: in a town the ride is over
    if not rec.visited[name] then
      rec.visited[name] = true
      s.store.dirty = true
      M.stats.marks = M.stats.marks + 1
      pcall(function() s.saveRules:writePlus() end) -- 15.7: written the moment the town loads
    end
  end
end

-- ---- the seam ----------------------------------------------------------------------------
M.pending = nil -- { mode, here } while the map screen opens

function M.installEvents(E)
  if not E or E._plusRoad then return end
  E._plusRoad = true
  -- round 6: the DRIVE / FAST TRAVEL / STAY box fits its longest label (the skinned box is 150 wide,
  -- sized for YES / NO: "FAST TRAVEL" ran over its right edge)
  if E.skinMenu and not E._plusFit then
    E._plusFit = true
    local oSkin = E.skinMenu
    function E:skinMenu(ui, L)
      local out = oSkin(self, ui, L)
      local cb = self.choiceBox
      if cb and cb.plus and out.panel then out = M.fitMenu(out, cb.opts, function(s) return ui:textWidth(1, s) end) end
      return out
    end
  end
  local oOpen = E.openMap
  function E:openMap(...)
    local s = session()
    if not s or self._plusTravelGo then
      self._plusTravelGo = nil
      return oOpen(self, ...)
    end
    if self.map or self.choiceBox then return end
    local f = self.f
    local here = f and f.rec and f.rec.name
    local roads = M.roads(s.watcher.content)
    local from = M.fromHere(roads, here)
    self._plusTravel = nil
    if #from == 0 then
      -- no built road starts here: the vanilla map, with OR1's rule for road places
      self._plusTravel = { mode = "fast", here = here }
      M.pending = self._plusTravel
      M.stats.fast = M.stats.fast + 1
      do local hint = M.hint(s, f, here); if hint then pcall(function() s:toast(hint, 6) end) end end -- pt_c2
      return oOpen(self, ...)
    end
    M.stats.choices = M.stats.choices + 1
    local me, args = self, { ... }
    local hint = M.hint(s, f, here) -- pt_c2: a story place neither choice offers names its road instead
    self.armed = false
    self.choiceBox = { sel = 1, opts = M.OPTIONS, plus = true, cb = function(i)
      s.toastT, s.toastText = nil, nil
      if hint and i ~= 2 then pcall(function() s:toast(hint, 5) end) end -- pt_c2: kept over the map it opens
      if i == 0 or i == 1 then
        me._plusTravel = { mode = i == 0 and "drive" or "fast", here = here }
        M.pending = me._plusTravel
        M.stats[i == 0 and "drives" or "fast"] = M.stats[i == 0 and "drives" or "fast"] + 1
        me._plusTravelGo = true
        me:openMap(unpack(args))
      else
        M.stats.stays = M.stats.stays + 1
        me.armed = false
      end
    end }
    pcall(function() s:toast(hint or "DRIVE the road, or FAST TRAVEL to a place already visited", hint and 6 or 4) end)
  end
end

function M.installMap()
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  local WM = require("src.colosseum.worldmap.WorldMap")
  if not okS or type(S) ~= "table" or S._plusRoad then return end
  S._plusRoad = true
  -- the places the pick may choose: a flags predicate in front of the map's model (+ run only)
  local oNew = WM.new
  function WM.new(doc, here, flags)
    local p = M.pending
    local s = session()
    if not (p and s) then return oNew(doc, here, flags) end
    M.pending = nil
    local f = s.field and s.field:field()
    local roads = M.roads(s.watcher.content)
    local visited = M.record(s.store).visited
    local placeOfFlag = {}
    for _, pl in ipairs(doc.places or {}) do if pl.flag and pl.flag ~= 0 then placeOfFlag[pl.flag] = pl.floor end end
    local hereName = p.here
    local pred = function(fl)
      if not WM.isSet(flags, fl) and not (function() local okP, PM = pcall(require, "src.colosseum.plus.postgame.PostMap"); return okP and PM.open(s, f, placeOfFlag[fl]) end)() then return false end -- postgame2: the hideout once E3 is open (plus/postgame/PostMap; no disc flag set)
      local floor = placeOfFlag[fl]
      if not floor then return true end
      local nm = M.floorName(f, floor)
      local ok = M.allowed(p.mode, roads, hereName, nm, visited)
      if not ok then M.stats.filtered = M.stats.filtered + 1 end
      return ok
    end
    local st = oNew(doc, here, pred)
    st.plusMode = p.mode
    return st
  end
  -- round 6: a filtered map (DRIVE / FAST TRAVEL hide places) must still be walkable with the
  -- disc's own neighbour links: a direction whose link leads to a hidden marker goes on through
  -- it the same way (Phenac -left-> the hidden Under -left-> Pyrite), at most 8 hops
  local oNb = WM.neighbour
  function WM.neighbour(s, mask)
    local i, k = oNb(s, mask)
    if i or not s.plusMode then return i, k end
    return M.hopNeighbour(s, mask, WM)
  end
  -- DRIVE: the pick loads the road room instead of the journey
  local oFinish = S.finish
  function S:finish(...)
    local E = self.E
    local tr = E and E._plusTravel
    local r = oFinish(self, ...)
    if E then E._plusTravel = nil end
    local s = session()
    if not (s and tr and tr.mode == "drive") then return r end
    local tg = E.target
    local f = self.f
    local dest = tg and tg.wmap and tg.ix and f.rooms[tg.ix] and f.rooms[tg.ix].name
    -- ROAD round 1: a place the vanilla journey cannot find a room for (the Under's floor is not its archive's
    -- own name): DRIVE still knows it by its floor
    local res = self.result
    if not dest and res and res.journey and res.floor then
      dest = M.floorName(f, res.floor)
      if dest and E.box then E.box = nil end -- (the journey's "not in the cache" line)
    end
    if not dest then return r end
    local roads = M.roads(s.watcher.content)
    local road, startEnd = M.between(roads, tr.here, dest)
    local rec = M.record(s.store)
    rec.route = nil
    if not road then -- roadroute1
      local legs = M.route(roads, tr.here, dest, rec.visited)
      if not legs then return r end
      road, startEnd = legs[1].road, legs[1].start
      rec.route = { from = tr.here, via = legs[1].to, to = dest }
      s.store.dirty = true
      M.stats.routes = (M.stats.routes or 0) + 1
      local names = {}
      for i, l in ipairs(legs) do names[i] = l.road.title or l.road.room end
      local Strings = require("src.core.Strings")
      pcall(function() s:toast(Strings("Your way: %s"):format(table.concat(names, " > ")), 7) end)
    end
    local ix = s.field:roomIndex(f, road.room)
    if not ix then return r end
    E.target = { ix = ix, entry = startEnd == "a" and 1 or 2, from = f.rec and f.rec.archive, trig = -1, plusRoad = { start = startEnd, from = tr.here, to = dest } }
    E.phase, E.fade, E.armed = "out", E.phase == "out" and E.fade or 1, false -- (ROAD r1: also when the journey found no room)
    E._travel34 = nil
    M.lastDrive = { road = road.room, start = startEnd, from = tr.here, to = dest }
    return r
  end
end

-- widen a skinned choice box (game-space rects) to the labels: the hand + text start 34 in,
-- plus a 26 margin; the box grows to the LEFT (its right edge stays on the message box's edge)
M.MENU_PAD = 34 + 26
function M.fitMenu(out, opts, width)
  local need = 0
  for _, l in ipairs(opts or {}) do need = math.max(need, (width(l) or 0) + M.MENU_PAD) end
  local p = out.panel
  local grow = need + 20 - p.w
  if grow <= 0 then return out end
  p.x, p.w = p.x - grow, p.w + grow
  for _, b in ipairs(out) do b.x, b.w = b.x - grow, b.w + grow end
  out.fitted = grow
  M.stats.fitted = (M.stats.fitted or 0) + 1
  return out
end

-- the hop rule (pure: tests): from the cursor's marker follow `mask` links through markers that
-- are not choosable until one is
function M.hopNeighbour(s, mask, WM)
  if not mask or mask == 0 then return nil end
  local cur = WM.element(s, s.cur)
  if not cur then return nil end
  local node, seen = cur, { [cur] = true }
  for hop = 1, 8 do
    local nxt
    for _, k in ipairs(s.links or {}) do
      if k.from == node and WM.band(mask, k.dir or 0) == mask and not seen[k.to] then nxt = k.to; break end
    end
    if not nxt then return nil end
    seen[nxt] = true
    local i = WM.indexOf(s, nxt)
    if i then
      M.stats.hops = (M.stats.hops or 0) + 1
      return i, { from = cur, to = nxt, dir = mask, plusHops = hop }
    end
    node = nxt
  end
  return nil
end

-- lazily, once the field's events exist (after the world map round's own wrappers)
function M.install(f)
  pcall(M.installMap)
  local E = f and f.events and getmetatable(f.events) and getmetatable(f.events).__index
  if E and E._wmap1 then pcall(M.installEvents, E) end
end

return M
