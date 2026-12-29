-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-QUESTMARK-1 (-- qmark1): THE TRACKED QUEST'S WAYPOINT IN THE FIELD (user 2026-12-28, verbatim: "If a
-- quest is tracked be sure it shows in the overworld as an icon in the world on where to go next if it's taking you to a
-- player inside a building have it in that buildings door show it through walls the ground etc without needing to be
-- close etc").
--
-- WHAT IT POINTS AT (the journal's tracked quest, + var plus.tracked; its next step from ux/QuestDest.current):
--   * SAME ROOM: the person the step needs (step.npc, the giver before the quest starts, else the person QuestMarkers
--     would mark for it) - FOLLOWED as they walk; else the step's spot (x, z; a road's spot in road units -> world).
--   * ANOTHER ROOM: the EXIT of this room that leads there - a disc door / lift warp (its trigger's centre), a + door
--     (the room set's, its `when` holding), a road's gate end (toward segment.a / .b), or the world-map exit. The exit is
--     the one whose far side is CLOSEST to the target along the room graph (disc links of every cached room + every +
--     door / overlay door / roadMark door + road ends + the world map), so nested rooms resolve too: from the town the
--     icon sits on the building's door; inside on 1F it sits on the stairs to 2F.
--   * a room only reached by a scripted ride (QuestDest.ANCHOR) routes to its anchor room.
-- HOW IT LOOKS (drawn in PlusBoot:draw over the finished field frame, so walls, the ground, props and the post chain
--   never hide it): the + quest colour (PlusJournal.TYPE_COL: MAIN amber / SIDE gold) - a glowing pin with a diamond core
--   and the quest kind's glyph, a thin beam down to the ground spot with a ring there, the distance under it (metres:
--   10 room units = 1 m) and where it leads ("> PHENAC CITY"). Screen-size clamped (M.ICON_H of the view's height,
--   M.ICON_MIN..M.ICON_MAX px) so it reads at any distance and on phones. OFF SCREEN or behind the camera: an arrow on
--   the view's edge pointing at it, with the small pin and the distance.
-- WHEN: hidden in scenes, message boxes, menus, battles, fades, the editor (QuestMarkers.quiet), with no tracked quest or a
--   quest with no fixed place, and when OPTIONS > TEXT & GAMEPLAY > QUEST WAYPOINT is OFF (ColoOptionsSettings
--   `questBeacon`, default ON). Near the target (M.NEAR) it fades to M.NEAR_ALPHA (the "!" bubble takes over).
-- ONLINE: it reads only the local session's own store, so every player sees their own tracked quest; ghosts never count.

local M = {}
M.ON = true
M.RECHECK = 0.4        -- s between target re-resolves (a followed person's position is read every frame)
M.ICON_H = 0.075       -- the pin's height as a share of the view's height
M.ICON_MIN, M.ICON_MAX = 26, 60
M.LIFT = 30            -- room units over a door's / a spot's base for the pin
M.LIFT_NPC = 42        -- over a person's feet (above QuestMarkers' "!" bubble on the head)
M.NEAR = 36            -- room units: closer than this the pin fades down
M.NEAR_ALPHA = 0.35
M.EDGE = 34            -- px from the view's edge for the off-screen arrow
M.UNIT_M = 10          -- room units per metre (Wes ~17 u tall)
M.W_DOOR, M.W_ROAD, M.W_MAP = 1, 2, 6
M.stats = { ticks = 0, resolves = 0, draws = 0, onScreen = 0, edge = 0, hidden = 0, lastKind = nil, err = nil }
M.state = nil
M.last = nil           -- the last drawn { kind, via, sx, sy, edge, dist, label } (harness / tests)

-- ---- the option ------------------------------------------------------------------------------------------------------
function M.enabled()
  if not M.ON then return false end
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "questBeacon")
  end)
  if ok and v == false then return false end
  return true
end

-- ---- the room graph (pure over content + the cached disc rooms) ---------------------------------------------------------
-- discRooms: { { name = archive, links = { { k, to, t }, ... } }, ... } (Field.rooms' records)
-- DIRECTED: g[a][b] = w (a -> b). Disc warps / lifts as linked (each room lists its own); + doors both ways (QuestDest's
-- graph); a disc room's world-map exit room -> WORLD (M.W_MAP) and WORLD -> room (0: the map's arrival); a road's gate ends
-- road -> place, and WORLD -> road (the map's journey); + towns' doors onto roads come from the + graph.
local function addEdge(g, a, b, w)
  if type(a) ~= "string" or type(b) ~= "string" or a == b then return end
  g[a] = g[a] or {}
  if not g[a][b] or g[a][b] > w then g[a][b] = w end
end

function M.buildGraph(c, discRooms)
  local g = {}
  for _, r in ipairs(discRooms or {}) do
    for _, k in ipairs(r.links or {}) do
      if (k.k == "warp" or k.k == "lift") and type(k.to) == "string" then addEdge(g, r.name, k.to, M.W_DOOR)
      elseif k.k == "map" then addEdge(g, r.name, "WORLD", M.W_MAP); addEdge(g, "WORLD", r.name, 0) end
    end
  end
  local QD = require("src.colosseum.plus.ux.QuestDest")
  local pg = QD.graphOf(c)
  for a, nb in pairs(pg) do for b in pairs(nb) do addEdge(g, a, b, M.W_DOOR) end end
  for id, r in pairs(c.rooms or {}) do
    local seg = type(r.segment) == "table" and r.segment or nil
    if seg then
      if type(seg.a) == "table" and seg.a.place then addEdge(g, id, seg.a.place, M.W_ROAD) end
      if type(seg.b) == "table" and seg.b.place then addEdge(g, id, seg.b.place, M.W_ROAD) end
      addEdge(g, "WORLD", id, M.W_ROAD)
    end
    if type(r.townMap) == "table" then addEdge(g, "WORLD", id, M.W_MAP) end -- (FLY / FAST TRAVEL to a + town once visited)
  end
  return g
end

-- distances from every room TO `target` (Dijkstra over the reversed edges, a small binary heap)
local revCache = setmetatable({}, { __mode = "k" })
function M.distances(gF, target)
  local rev = revCache[gF]
  if not rev then
    rev = {}
    for a, nb in pairs(gF) do for b, w in pairs(nb) do rev[b] = rev[b] or {}; rev[b][a] = w end end
    revCache[gF] = rev
  end
  local g = rev
  local dist = { [target] = 0 }
  local heap = { { 0, target } }
  local function push(d, n)
    heap[#heap + 1] = { d, n }
    local i = #heap
    while i > 1 do local p = math.floor(i / 2); if heap[p][1] <= heap[i][1] then break end; heap[p], heap[i] = heap[i], heap[p]; i = p end
  end
  local function pop()
    local top = heap[1]
    local last = table.remove(heap)
    if #heap > 0 then
      heap[1] = last
      local i = 1
      while true do
        local l, r, s = i * 2, i * 2 + 1, i
        if heap[l] and heap[l][1] < heap[s][1] then s = l end
        if heap[r] and heap[r][1] < heap[s][1] then s = r end
        if s == i then break end
        heap[s], heap[i] = heap[i], heap[s]; i = s
      end
    end
    return top
  end
  while #heap > 0 do
    local top = pop()
    local d, n = top[1], top[2]
    if d <= (dist[n] or math.huge) then
      for m, w in pairs(g[n] or {}) do
        local nd = d + w
        if nd < (dist[m] or math.huge) then dist[m] = nd; push(nd, m) end
      end
    end
  end
  return dist
end

-- the anchor of a room only reached by a scripted ride (QuestDest.ANCHOR) or nil
function M.anchorOf(room)
  local QD = require("src.colosseum.plus.ux.QuestDest")
  for _, an in ipairs(QD.ANCHOR) do if type(room) == "string" and room:sub(1, #an[1]) == an[1] and room ~= an[2] then return an[2] end end
  return nil
end

-- the best exit of `room` toward `target` -> exit, cost (nil: no way)
-- exits: { { x, y, z, to, kind, label }, ... } - the room's concrete ways out
function M.pickExit(g, room, target, exits, px, pz)
  local dist = M.distances(g, target)
  local best, bc
  for _, e in ipairs(exits or {}) do
    local d = e.to == target and 0 or dist[e.to]
    if d then
      local cost = d + ((px and e.x) and math.sqrt((e.x - px) ^ 2 + (e.z - pz) ^ 2) * 1e-5 or 0)
      if not bc or cost < bc then best, bc = e, cost end
    end
  end
  if best and dist[room] and bc >= dist[room] + 1e-3 and best.to ~= target then
    -- every exit leads farther (a one-way chain): still the least bad one
    best.away = true
  end
  return best, bc
end

-- ---- the tracked quest's target in a room (pure over a context: tests) --------------------------------------------------
-- ctx = { c, store, room, player = {x,y,z}, actors = { { id, x, y, z, def } }, exits, graph, cond(c) -> bool,
--         toWorld(x, z) -> x, z (roads), floorY(x, z) -> y }
-- -> { kind = "npc"|"spot"|"exit", x, y, z, actor, exit, qid, cur, room } | nil, why
function M.resolve(ctx)
  local c, store = ctx.c, ctx.store
  local qid = store:var("plus.tracked")
  if not qid then return nil, "untracked" end
  local QD = require("src.colosseum.plus.ux.QuestDest")
  local cur = QD.current(c, store, qid)
  if not cur then return nil, "done" end
  if not cur.where or cur.hint then return nil, "noplace" end
  local w = cur.where
  local q = cur.q
  local room = ctx.room
  if w.room == room then
    -- the person: step.npc, the giver (not started), else whoever QuestMarkers would mark for it
    local QM = require("src.colosseum.plus.ux.QuestMarkers")
    local want = cur.step and cur.step.npc or nil
    if not cur.step and store:quest(qid) == nil then want = QM.giverNpc(q) end
    local hit
    for _, a in ipairs(ctx.actors or {}) do if want and a.id == want then hit = a; break end end
    if not hit then
      for _, a in ipairs(ctx.actors or {}) do
        local okN, need = pcall(QM.needs, q, qid, store, a.def or { id = a.id }, room, ctx.cond)
        if okN and need then hit = a; break end
      end
    end
    if hit then return { kind = "npc", actor = hit, x = hit.x, y = hit.y, z = hit.z, qid = qid, cur = cur, room = w.room } end
    if type(w.x) == "number" and type(w.z) == "number" then
      local x, z = w.x, w.z
      if ctx.toWorld then x, z = ctx.toWorld(x, z) end
      local y = (type(w.y) == "number" and w.y) or (ctx.floorY and ctx.floorY(x, z)) or (ctx.player and ctx.player.y) or 0
      return { kind = "spot", x = x, y = y, z = z, qid = qid, cur = cur, room = w.room }
    end
    return nil, "noxz"
  end
  -- another room: the exit toward it
  local g = ctx.graph
  if not g then return nil, "nograph" end
  local p = ctx.player or {}
  local ex, target
  for _, t in ipairs(M.targetRooms(cur)) do
    if t == room then
      -- the scripted way in starts in this room: the spot the quest names here (an earlier step's / the quest's own)
      local sw = M.spotIn(cur, room)
      if sw then
        local x, z = sw.x, sw.z
        if ctx.toWorld then x, z = ctx.toWorld(x, z) end
        local y = (type(sw.y) == "number" and sw.y) or (ctx.floorY and ctx.floorY(x, z)) or (p.y) or 0
        return { kind = "spot", x = x, y = y, z = z, qid = qid, cur = cur, room = w.room, wayIn = true }
      end
      return nil, "way-in-here"
    end
    ex = M.pickExit(g, room, t, ctx.exits, p.x, p.z)
    if ex then target = t; break end
  end
  if not ex then return nil, "noroute" end
  return { kind = "exit", exit = ex, x = ex.x, y = ex.y, z = ex.z, qid = qid, cur = cur, room = w.room, via = ex.to, toward = target }
end

-- a placed spot of quest cur in `room` (the latest earlier step's, else the quest's own) or nil
function M.spotIn(cur, room)
  local q = cur.q or {}
  local steps = type(q.steps) == "table" and q.steps or {}
  for i = (cur.index or #steps + 1) - 1, 1, -1 do
    local sw = steps[i] and steps[i].where
    if type(sw) == "table" and sw.room == room and type(sw.x) == "number" and type(sw.z) == "number" then return sw end
  end
  local qw = q.where
  if type(qw) == "table" and qw.room == room and type(qw.x) == "number" and type(qw.z) == "number" then return qw end
  return nil
end

-- the rooms to route toward, in order: the step's room, its ride anchor, the quest's own place, the earlier steps' rooms
-- (a room reached only by a script - a cave's slide, the league's halls - is entered from where the quest last was)
function M.targetRooms(cur)
  local out, seen = {}, {}
  local function add(r) if type(r) == "string" and not seen[r] then seen[r] = true; out[#out + 1] = r end end
  local w = cur.where
  add(w and w.room); add(M.anchorOf(w and w.room))
  local q = cur.q or {}
  local steps = type(q.steps) == "table" and q.steps or {}
  for i = (cur.index or #steps + 1) - 1, 1, -1 do
    local sw = steps[i] and steps[i].where
    if type(sw) == "table" then add(sw.room); add(M.anchorOf(sw.room)) end
  end
  if type(q.where) == "table" then add(q.where.room); add(M.anchorOf(q.where.room)) end
  return out
end

-- ---- the live context (-- qmark1) ---------------------------------------------------------------------------------------
local graphCache = setmetatable({}, { __mode = "k" })
local function liveGraph(c, f)
  local byC = graphCache[c]
  if not byC then byC = setmetatable({}, { __mode = "k" }); graphCache[c] = byC end
  local key = f.rooms or M
  local g = byC[key]
  if g then return g end
  local disc = {}
  for _, rec in ipairs(f.rooms or {}) do
    local nm = rec.archive or rec.name
    if type(nm) == "string" and nm:sub(1, 5) ~= "plus:" and rec.field and rec.field.links then disc[#disc + 1] = { name = nm, links = rec.field.links } end
  end
  g = M.buildGraph(c, disc)
  byC[key] = g
  return g
end
M.liveGraph = liveGraph

local function placeName(f, room)
  if room == "WORLD" then return "WORLD MAP" end
  local ok, n = pcall(function() return require("src.online.PlaceNames").coloRoom(f, room, "colosseum") end)
  if ok and type(n) == "string" and n ~= "" then return n:upper() end
  return nil
end
M.placeName = placeName

-- the road room's live frame / segment (RoadPatch.state on this field) or nil
local function roadOf(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.isSegment and st.frame and st.seg then return st end
  return nil
end

function M.exitsOf(session, f, c)
  local out = {}
  local rec = f.rec
  local pf = session.field
  local function cond(w) if w == nil then return true end; local ok, v = pcall(pf.cond, pf, w, f); return ok and v end
  if rec and not rec.plusRoom then
    local tl = f.triggerList or {}
    for _, k in ipairs(rec.field and rec.field.links or {}) do
      local t = tl[k.t]
      if t and t.center then
        -- the floor under the trigger's centre (a door plane's centre sits mid-height)
        local y = t.center[2]
        pcall(function() local fy = f.coll and f.coll:floorAt(t.center[1], t.center[3], t.center[2], 4); if type(fy) == "number" and fy <= y and y - fy < 120 then y = fy end end)
        if (k.k == "warp" or k.k == "lift") and type(k.to) == "string" then
          out[#out + 1] = { x = t.center[1], y = y, z = t.center[3], to = k.to, kind = "door" }
        elseif k.k == "map" then
          out[#out + 1] = { x = t.center[1], y = y, z = t.center[3], to = "WORLD", kind = "map" }
        end
      end
    end
  end
  local okS, set = pcall(pf.roomSet, pf, f)
  if okS and type(set) == "table" then
    for _, d in ipairs(set.doors or {}) do
      if type(d.x) == "number" and d.to and type(d.to.room) == "string" and cond(d.when) then
        out[#out + 1] = { x = d.x, y = d.y or (f.player and f.player.y) or 0, z = d.z, to = d.to.room, kind = "door", id = d.id }
      end
    end
  end
  local rd = roadOf(f)
  if rd then
    local def = rec.plusRoom and (c.rooms[rec.name] or rec.plusRoom)
    local sg = def and def.segment
    local RPm = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local gate = (RPm and RPm.GATE) or 1000
    local len = rd.seg.length or 0
    local function endAt(z, place, title)
      local x = rd.seg.roadX and rd.seg.roadX(z) or 0
      local wx, wz = rd.frame:toWorld(x, z)
      local okY, y = pcall(function() return rd.seg.height(wx, wz) end)
      out[#out + 1] = { x = wx, y = (okY and type(y) == "number") and y or (f.player and f.player.y) or 0, z = wz, to = place, kind = "road", label = title }
    end
    if sg and type(sg.a) == "table" and sg.a.place then endAt(gate, sg.a.place, sg.a.title) end
    if sg and type(sg.b) == "table" and sg.b.place and len > 0 then endAt(len - gate, sg.b.place, sg.b.title) end
  end
  return out
end

function M.context(session, f)
  local c = session.watcher and session.watcher.content
  if not (c and f and f.rec and session.store) then return nil end
  local pf = session.field
  local rd = roadOf(f)
  local actors = {}
  for _, a in ipairs(f.npcs or {}) do
    if a.plus and a.plusKind == "npcs" and not a.isGhost and not a.online and not a.hidden then
      actors[#actors + 1] = { id = a.plus.id or a.plusId, x = a.x, y = a.y, z = a.z, def = a.plus, live = a }
    end
  end
  local ctx = {
    c = c, store = session.store, room = f.rec.name,
    player = f.player and { x = f.player.x, y = f.player.y, z = f.player.z } or nil,
    actors = actors, graph = liveGraph(c, f), exits = M.exitsOf(session, f, c),
    cond = function(cnd) local ok, v = pcall(pf.cond, pf, cnd, f); return ok and v end,
  }
  if rd then
    ctx.toWorld = function(x, z) return rd.frame:toWorld(x, z) end
    ctx.floorY = function(x, z) local ok, y = pcall(function() return rd.seg.height(x, z) end); return ok and type(y) == "number" and y or nil end
  else
    ctx.floorY = function(x, z) local ok, y = pcall(function() return f.coll and f.coll:floorAt(x, z, 1e4, 2e4) end); return ok and type(y) == "number" and y or nil end
  end
  return ctx
end

-- ---- per frame ----------------------------------------------------------------------------------------------------------
function M.tick(session, f, dt)
  M.stats.ticks = M.stats.ticks + 1
  dt = dt or 0
  local st = M.state
  if not (session and f) then if st then st.visible = false end return end
  if not st or st.f ~= f or st.session ~= session then st = { f = f, session = session, t = M.RECHECK, alpha = 0, clock = 0 }; M.state = st end
  st.clock = st.clock + dt
  local on = M.enabled()
  local QM = package.loaded["src.colosseum.plus.ux.QuestMarkers"] or require("src.colosseum.plus.ux.QuestMarkers")
  local quiet = QM.quiet(session, f)
  if quiet and f.playerHidden and roadOf(f) and not f.battle then
    -- on a road Wes rides (the field's player is hidden under the bike): only the other quiet reasons count
    local pf = session.field
    local cut = f.scripts and f.scripts.cut
    quiet = (pf and (pf.fade or pf.editing or (pf.idle and not pf:idle(f)))) or (cut and cut.active) or (session.editor and session.editor.active) or false
  end
  st.t = st.t + dt
  if on and (st.t >= M.RECHECK or st.room ~= (f.rec and f.rec.name)) then
    st.t = 0
    st.room = f.rec and f.rec.name
    local okC, ctx = pcall(M.context, session, f)
    if okC and ctx then
      local okR, tgt, why = pcall(M.resolve, ctx)
      if okR then
        st.target, st.why = tgt, why
        if tgt then
          local dest = tgt.kind == "exit" and tgt.exit
          st.label = dest and (dest.label and tostring(dest.label):upper() or placeName(f, dest.to) or (dest.kind == "map" and "WORLD MAP") or "DOOR") or nil
          local okI, info = pcall(function() return require("src.colosseum.plus.PlusMap").trackedInfo(ctx.c, ctx.store, f) end)
          st.title = okI and info and info.title or tgt.qid
          st.qkind = okI and info and info.kind or "side"
        end
      else M.stats.err = tostring(tgt); st.target = nil end
      M.stats.resolves = M.stats.resolves + 1
    elseif not okC then M.stats.err = tostring(ctx) end
  elseif not on then st.target = nil end
  local tgt = st.target
  -- a followed person: read every frame
  if tgt and tgt.kind == "npc" and tgt.actor and tgt.actor.live then
    local a = tgt.actor.live
    tgt.x, tgt.y, tgt.z = a.x, a.y, a.z
    if a.hidden then tgt = nil end
  end
  st.visible = on and not quiet and tgt ~= nil
  local want = st.visible and 1 or 0
  if st.visible and f.player then
    local d = math.sqrt((tgt.x - f.player.x) ^ 2 + (tgt.z - f.player.z) ^ 2)
    st.dist = d
    if d < M.NEAR then want = M.NEAR_ALPHA end
  end
  if st.alpha < want then st.alpha = math.min(want, st.alpha + dt * 5) else st.alpha = math.max(want, st.alpha - dt * 5) end
  if not st.visible then M.stats.hidden = M.stats.hidden + 1 end
end

-- ---- drawing (PlusBoot:draw, over the finished field frame) -------------------------------------------------------------
local fonts = {}
local function font(px)
  px = math.max(9, math.floor(px + 0.5))
  if not fonts[px] then local ok, fo = pcall(love.graphics.newFont, px); fonts[px] = ok and fo or love.graphics.getFont() end
  return fonts[px]
end

local function project(vp, V, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  local behind = cw <= 1e-4
  if behind then cw = math.max(1e-4, -cw); cx, cy = -cx, -cy end
  return V.x + (cx / cw * 0.5 + 0.5) * V.w, V.y + (0.5 - cy / cw * 0.5) * V.h, behind
end
M.project = project

-- the pin: a teardrop with a dark rim, the colour, a light core and the kind's glyph; (x, y) = its tip
function M.drawPin(x, y, h, col, alpha, kind, pulse)
  local g = love.graphics
  local r = h * 0.36
  local cy = y - h + r
  local function body(rr, c, a)
    g.setColor(c[1], c[2], c[3], a)
    g.circle("fill", x, cy, rr)
    g.polygon("fill", x - rr * 0.72, cy + rr * 0.62, x + rr * 0.72, cy + rr * 0.62, x, y - (r - rr) * 0.9)
  end
  for k = 3, 1, -1 do g.setColor(col[1], col[2], col[3], alpha * 0.10 * k * (0.6 + 0.4 * pulse)); g.circle("fill", x, cy, r + k * r * 0.22 + pulse * r * 0.12) end
  body(r + 2.5, { 0.08, 0.05, 0.02 }, alpha * 0.9)
  body(r, col, alpha)
  g.setColor(1, 1, 1, alpha * 0.85); g.circle("fill", x, cy, r * 0.58)
  g.setColor(col[1] * 0.35, col[2] * 0.3, col[3] * 0.2, alpha)
  if kind == "main" then
    local s = r * 0.42
    g.polygon("fill", x, cy - s * 1.2, x + s, cy, x, cy + s * 1.2, x - s, cy)
  else
    g.polygon("fill", x - r * 0.12, cy - r * 0.42, x + r * 0.12, cy - r * 0.42, x + r * 0.07, cy + r * 0.12, x - r * 0.07, cy + r * 0.12)
    g.circle("fill", x, cy + r * 0.3, r * 0.1)
  end
end

local function distText(d) local m = (d or 0) / M.UNIT_M; return (m >= 100 and ("%d m"):format(math.floor(m + 0.5))) or ("%.0f m"):format(m) end
M.distText = distText

local function label(text, x, y, fo, col, alpha)
  local g = love.graphics
  g.setFont(fo)
  local w = fo:getWidth(text)
  local h = fo:getHeight()
  local V = M._view
  if V then x = math.max(V.x + w / 2 + 8, math.min(V.x + V.w - w / 2 - 8, x)) end -- (kept inside the view: never cut at an edge)
  g.setColor(0, 0, 0, 0.62 * alpha); g.rectangle("fill", x - w / 2 - 5, y - 1, w + 10, h + 2, 4, 4)
  g.setColor(col[1], col[2], col[3], alpha); g.print(text, math.floor(x - w / 2 + 0.5), math.floor(y + 0.5))
  return h + 3
end

function M.draw(session)
  local st = M.state
  if not (st and st.session == session and st.target and st.alpha > 0.01) then return end
  local f = st.f
  if not (f and f.viewProj and f.layout and session.field and session.field:field() == f) then return end
  if session.editor and session.editor.active then return end
  local okL, L = pcall(f.layout, f)
  local V = okL and L and L.view
  if not V then return end
  local g = love.graphics
  local tgt = st.target
  local col = { 1, 0.86, 0.35 }
  pcall(function() local c0 = require("src.colosseum.plus.PlusJournal").TYPE_COL[st.qkind or "side"]; if c0 then col = c0 end end)
  local a = st.alpha
  local pulse = 0.5 + 0.5 * math.sin((st.clock or 0) * 4)
  local lift = tgt.kind == "npc" and M.LIFT_NPC or M.LIFT
  local sx, sy, behind = project(f.viewProj, V, tgt.x, tgt.y + lift, tgt.z)
  local gx, gy, gBehind = project(f.viewProj, V, tgt.x, tgt.y, tgt.z)
  local h = math.max(M.ICON_MIN, math.min(M.ICON_MAX, V.h * M.ICON_H))
  local fo = font(math.max(11, h * 0.3))
  M._view = V
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  g.setScissor(V.x, V.y, V.w, V.h)
  local m = M.EDGE
  -- ON SCREEN when the target's ground spot is in the view; the pin sits over it (its lifted point when that is in the view
  -- too, else kept just inside the top so the high camera never pushes it out while the spot itself is seen)
  local inside = not gBehind and gx >= V.x + m and gx <= V.x + V.w - m and gy >= V.y + m * 0.5 and gy <= V.y + V.h - m * 0.5
  if inside then
    local top = V.y + h + 6
    if behind or sy > gy or math.abs(sx - gx) > V.w * 0.25 then sx, sy = gx, gy - 4 end
    if sy < gy - h * 2.2 then sy = gy - h * 2.2 end -- (never far over its spot on screen: the high camera, a person close by)
    if sy < top then sy = math.min(top, gy - 2) end
    if sy < top then sy = top end
    sx = math.max(V.x + h * 0.6, math.min(V.x + V.w - h * 0.6, sx))
  else
    sx, sy, behind = gx, gy, gBehind -- the edge arrow points at the ground spot
  end
  local dtxt = distText(st.dist)
  if inside then
    -- the beam down to the ground spot and its ring (in the world, through every wall)
    if not gBehind and gy > sy + 6 then
      g.setLineWidth(3); g.setColor(col[1], col[2], col[3], a * 0.35); g.line(sx, sy, gx, gy)
      g.setLineWidth(1); g.setColor(1, 1, 1, a * 0.5); g.line(sx, sy, gx, gy)
      local rr = h * 0.32 + pulse * h * 0.1
      g.setLineWidth(2); g.setColor(col[1], col[2], col[3], a * 0.8); g.ellipse("line", gx, gy, rr, rr * 0.38)
      g.setLineWidth(1)
    end
    local bob = math.sin((st.clock or 0) * 3) * h * 0.05
    M.drawPin(sx, sy + bob, h, col, a, st.qkind, pulse)
    local ly = sy + bob + 3
    ly = ly + label(dtxt, sx, ly, fo, { 1, 1, 1 }, a)
    if st.label then label("> " .. st.label, sx, ly, font(math.max(10, h * 0.24)), col, a) end
    M.stats.onScreen = M.stats.onScreen + 1
    M.last = { kind = tgt.kind, via = tgt.via, sx = sx, sy = sy, edge = false, dist = st.dist, label = st.label, qid = tgt.qid }
  else
    -- the edge arrow: from the view's centre toward the point, clamped to the border
    local cx, cy = V.x + V.w / 2, V.y + V.h / 2
    local dx, dy = sx - cx, sy - cy
    if behind and math.abs(dy) < 1 then dy = V.h end
    if dx * dx + dy * dy < 1 then dy = -1 end
    local hw, hh = V.w / 2 - m, V.h / 2 - m
    local k = math.min(hw / math.max(1e-6, math.abs(dx)), hh / math.max(1e-6, math.abs(dy)))
    local ax, ay = cx + dx * k, cy + dy * k
    local ang = math.atan2(dy, dx)
    local s = h * 0.42
    local tipX, tipY = ax + math.cos(ang) * s, ay + math.sin(ang) * s
    local lx, ly = ax + math.cos(ang + 2.4) * s, ay + math.sin(ang + 2.4) * s
    local rx, ry = ax + math.cos(ang - 2.4) * s, ay + math.sin(ang - 2.4) * s
    g.setColor(0.08, 0.05, 0.02, a * 0.9); g.setLineWidth(5); g.polygon("line", tipX, tipY, lx, ly, rx, ry)
    g.setColor(col[1], col[2], col[3], a * (0.75 + 0.25 * pulse)); g.polygon("fill", tipX, tipY, lx, ly, rx, ry)
    g.setLineWidth(1)
    -- the small pin inward from the arrow, the distance under it
    local px, py = ax - math.cos(ang) * s * 1.6, ay - math.sin(ang) * s * 1.6 + h * 0.3
    M.drawPin(px, py, h * 0.7, col, a, st.qkind, pulse)
    local ly2 = py + 2
    ly2 = ly2 + label(dtxt, px, ly2, font(math.max(10, h * 0.25)), { 1, 1, 1 }, a)
    if st.label then label("> " .. st.label, px, ly2, font(math.max(9, h * 0.21)), col, a) end
    M.stats.edge = M.stats.edge + 1
    M.last = { kind = tgt.kind, via = tgt.via, sx = ax, sy = ay, edge = true, behind = behind, dist = st.dist, label = st.label, qid = tgt.qid }
  end
  g.setScissor()
  g.pop()
  g.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
end

-- a line for logs / harnesses
function M.describe()
  local st = M.state
  local t = st and st.target
  if not t then return ("beacon none (%s) visible %s"):format(tostring(st and st.why), tostring(st and st.visible)) end
  return ("beacon %s q=%s room=%s via=%s at %.0f,%.0f,%.0f dist %.0f label %s alpha %.2f visible %s"):format(t.kind, tostring(t.qid), tostring(t.room),
    tostring(t.via), t.x or 0, t.y or 0, t.z or 0, st.dist or -1, tostring(st.label), st.alpha or 0, tostring(st.visible))
end

return M
