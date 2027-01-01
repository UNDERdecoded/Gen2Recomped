-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROADS-KIT (tag "-- roadkit1"; user 2026-12-31: the roads filled): ONE DATA FILE PER ROAD, data/roadmore/<road>.lua, joined to the loaded road
-- rooms (PlusContent.load, one line before TrainerLook1). Several files may name one road (they add up). kind = "roadmore":
--   road = "plus:road_r5"
--   LAND (road/RoadVale1): ramps, vales, mesas; also rivers, pools, falls, flats (the segment's own formats)
--   sites = { { id, title, x, z, r (found within, default 260), hint?, secret? (no FOUND line), and in units FROM ITS MIDDLE:
--     decor = { { piece, dx, dz, face, scale, solid = false?, y? } }, npcs / finds / triggers / props / zones / obstacles = { { id, dx, dz, ... } },
--     mouths = { { id, dx, dz, face (which way it looks), room, entry?, when?, piece?, bare = true? } or { id, fall = "<fall id>", room } (behind that waterfall; the road's fallEdits = { [fall id] = { ledge = 44 } } makes the dry ledge) }  a door in the land, its way back beside it
--     woodbars = { { id, dx, dz, f, w, piece?, hits?, look? } }   a barrier of trees a POKeMON chops down (M.CHOP types)
--     obstacles may carry gapW = u: a cracked rock that closes a gap that wide until it is broken (f = across it, as a woodbar)
--     climbs = { { id, dx, dz, f = 0 | 90 | 180 | 270 (the way the face looks), w } }  ROCK CLIMB up a cliff of the land (its height is measured)
--     jump = { blocks, finds, npcs, signs, markers, area } (jump/JumpSites.M.ROADS' own format, u = x, v = z)
--     course = { start = "<block>", goal = "<block>", par = seconds, item, n } } }  a timed run over the jump's blocks
--     ground = { ways, soil, wet, grass, pools, vale | mesa, green, cover } }  the painted ground (road/RoadDress1's header; units from the site's middle)
--   rooms = { ["plus:<id>"] = a road/RoadHm1Sites ROOMS spec + gate = "<mouth id>" }  (+ mouths2: a second way out, `doors2`)
-- Everything placed carries rk = <site id>. Old bases: a vale / plateau / solid site that a player's outpost already covered before this came
-- stays away on that save (M.forSave).

local M = {}
M.OFF = os.getenv("ROADMORE1") == "0"
M.stats = { roads = 0, sites = 0, rooms = 0, errors = 0, chops = 0, felled = 0, found = 0 }
local floor, sqrt, abs, max, min, sin, cos, rad = math.floor, math.sqrt, math.abs, math.max, math.min, math.sin, math.cos, math.rad

pcall(require, "src.colosseum.plus.road.BikeSlope1") -- (Field.tryMove asks package.loaded: the walking limit is on with the + content)

local function deep(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = deep(v) end
  return o
end
local function list(t, k) t[k] = t[k] or {}; return t[k] end

-- ---- the content --------------------------------------------------------------------------------------------------------
M.LAND = { "ramps", "vales", "mesas", "rivers", "pools", "falls", "flats", "regions" }
M.LISTS = { "npcs", "finds", "triggers", "props", "zones", "obstacles" }

function M.validate(rec, v)
  if rec.all then return end
  if type(rec.road) ~= "string" then v:err("roadmore.road", "the road room's id") end
  local seen = {}
  for i, s in ipairs(rec.sites or {}) do
    local p = ("sites[%d]"):format(i)
    if type(s.id) ~= "string" then v:err(p .. ".id", "a string") elseif seen[s.id] then v:err(p .. ".id", "used twice") end
    seen[s.id or i] = true
    if type(s.x) ~= "number" or type(s.z) ~= "number" then v:err(p, "x and z are needed") end
  end
end

-- is a road point on a vale's inner stair or against its wall? (`rise` = the wall's height over the floor when it is more than 280)
function M.onStair(seg, x, z)
  local V = require("src.colosseum.plus.road.RoadVale1")
  for _, v in ipairs(seg.vales or {}) do
    if abs(x - v.x) < v.r * 1.4 and abs(z - v.z) < v.r * 1.4 then
      local d, a = V.dist(v, x, z)
      if d > v.r - 16 and d < v.r + 130 then return true end
      local st = v.stair
      if st and d <= v.r and d > v.r - (st.w or 90) - 36 then
        local len = (v.rise or 280) / math.tan(rad(V.STAIR)) + 100
        local q = ((a - rad(st.a or 0)) * (st.dir or 1) + 0.12) % (2 * math.pi) * (v.r - (st.w or 90) / 2)
        if q < len then return true end
      end
    end
  end
  return false
end

local function addSite(c, road, s, backs)
  local seg = road.segment
  local place = list(list(seg, "decor"), "place")
  local function X(dx) return floor(s.x + (dx or 0) + 0.5) end
  local function Z(dz) return floor(s.z + (dz or 0) + 0.5) end
  local function put(p) p.rk = s.id; place[#place + 1] = p end
  for _, d in ipairs(s.decor or {}) do put({ d[1], X(d[2]), Z(d[3]), d[4] or 0, d[5] or 1, solid = d.solid, y = d.y }) end
  -- groves = { { dx, dz, r, n, { pieces }, { smallest, largest scale }, solid? } }: a natural group, thicker in its middle; paths = { { { dx, dz }, ... } }:
  -- a worn way of set stones and trodden grass. The same every time (DesertLink.hash)
  local HS = require("src.colosseum.plus.desert.DesertLink").hash
  local sd = 0
  for i = 1, #s.id do sd = (sd * 31 + s.id:byte(i)) % 9973 end
  for gi, g in ipairs(s.groves or {}) do
    local got = {}
    for i = 1, g[4] * 5 do
      if #got >= g[4] then break end
      local h1, h2, h3 = HS(i * 3 + gi * 101, sd), HS(i * 3 + 1 + gi * 101, sd), HS(i * 3 + 2 + gi * 101, sd)
      local rr = g.ring and g.ring + (g[3] - g.ring) * h2 or g[3] * h2 ^ 0.75 -- (roaddress1: ring = only outside that radius, round water)
      local x, z = g[1] + sin(h1 * 6.283) * rr, g[2] + cos(h1 * 6.283) * rr
      local okS = true
      if M.onStair(seg, X(x), Z(z)) then okS = false end
      for _, q in ipairs(got) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (g.gap or 22) ^ 2 then okS = false end end
      for _, l in ipairs({ "npcs", "finds", "triggers" }) do for _, e in ipairs(s[l] or {}) do if (e.dx - x) ^ 2 + (e.dz - z) ^ 2 < 34 ^ 2 then okS = false end end end
      if okS then
        got[#got + 1] = { x, z }
        local sc = g[6] or { 0.8, 1.2 }
        put({ g[5][1 + floor(h3 * #g[5]) % #g[5]], X(x), Z(z), floor(h1 * 360), floor((sc[1] + (sc[2] - sc[1]) * h3) * 100) / 100, solid = g.solid })
      end
    end
  end
  -- roaddress1: walls = { { vale | mesa = id, side = "in" | "out", a = { degrees... }, look = "red" | "green" | "sand", s = scale, talus = true } }:
  -- cliff faces (models roadkit.cliff_*) set into the land's own wall, blocks fallen at its foot between them
  for wi, w in ipairs(s.walls or {}) do
    local V = require("src.colosseum.plus.road.RoadVale1")
    local v
    for _, l in ipairs({ "vales", "mesas" }) do for _, q in ipairs(seg[l] or {}) do if q.id == (w.vale or w.mesa) then v = q end end end
    if not v then error("walls: no " .. tostring(w.vale or w.mesa)) end
    local inner = w.vale and w.side ~= "out"
    local foot = inner and 0 or w.vale and 2 * V.FACE + (v.rim or V.RIM) or V.FACE
    local n = #w.a
    for i, a in ipairs(w.a) do
      local h = HS(i * 5 + wi * 41, sd)
      local soft = false -- (`soft` = the angles without a collider: a hole between it and the wall that nobody could leave, tests/colosseum_roadreach_test.lua)
      for _, e in ipairs(w.soft or {}) do if e == a then soft = true end end
      local x, z = V.at(v, a, inner and -18 or foot + 20)
      put({ "roadkit.cliff_" .. w.look .. "_" .. ("abc"):sub((i + wi) % 3 + 1, (i + wi) % 3 + 1), floor(x + 0.5), floor(z + 0.5), (inner and a + 180 or a) % 360, floor((w.s or 1) * (0.94 + 0.14 * h) * 100) / 100, y = w.y, solid = not soft and nil or false })
      if w.talus and (h > 0.35 or n < 4) then
        local b = a + (w.gap or 0)
        x, z = V.at(v, b, inner and -48 or foot + 52)
        if not M.onStair(seg, x, z) or not inner then put({ "roadkit.talus_" .. w.look .. "_" .. (h > 0.6 and "a" or "b"), floor(x + 0.5), floor(z + 0.5), (inner and b + 180 or b) % 360, floor((0.7 + 0.5 * HS(i * 7 + wi, sd)) * 100) / 100 }) end
      end
    end
  end
  -- `cleft = true`: a face on either side of the way in through a valley's wall (wide clefts, 130 u and more; the land's own wall is painted there)
  for _, w in ipairs(s.walls or {}) do
    local V = require("src.colosseum.plus.road.RoadVale1")
    local v; for _, q in ipairs(seg.vales or {}) do if q.id == w.vale and w.cleft then v = q end end
    for ci, cl in ipairs(v and v.clefts or {}) do
      local a = rad(cl.a or 0)
      local ux, uz = sin(a), cos(a)
      local mx, mz = V.at(v, cl.a or 0, V.FACE + (v.rim or V.RIM) / 2)
      for _, sd in ipairs({ -1, 1 }) do
        local o = ((cl.w or 84) / 2 + 9) * sd
        put({ "roadkit.cliff_" .. w.look .. (sd > 0 and "_c" or "_a"), floor(mx + uz * o + 0.5), floor(mz - ux * o + 0.5), ((cl.a or 0) - 90 * sd) % 360, floor((w.s or 1) * 92) / 100, solid = false, y = w.cleftY })
      end
    end
  end
  -- the way out runs up inside a valley's wall: `stairs` = { { vale, look, rise = u from the floor to the top } }: the wall over it and the ramp's own side
  -- wear cliff faces too, each as high as the land is there
  for wi, w in ipairs(s.stairs or {}) do
    local V = require("src.colosseum.plus.road.RoadVale1")
    local v
    for _, q in ipairs(seg.vales or {}) do if q.id == w.vale then v = q end end
    local st = v and v.stair
    if st then
      local W = st.w or 90
      local rr = v.r - W / 2
      local len = w.rise / math.tan(rad(st.deg or V.STAIR))
      local u, i = 34, 0
      while u < len + 40 do
        i = i + 1
        local share = min(1, u / len)
        local a = (st.a or 0) + math.deg(u / rr) * (st.dir or 1)
        local hi, lo = w.rise * (1 - share) / 200, w.rise * share / 200
        local x, z = V.at(v, a, -9)
        if hi > 0.3 then put({ "roadkit.cliff_" .. w.look .. "_" .. ("abc"):sub(i % 3 + 1, i % 3 + 1), floor(x + 0.5), floor(z + 0.5), (a + 180) % 360, floor(hi * 104) / 100, solid = false }) end
        x, z = V.at(v, a, -W - 14)
        if lo > 0.22 then put({ "roadkit.cliff_" .. w.look .. "_" .. ("bca"):sub(i % 3 + 1, i % 3 + 1), floor(x + 0.5), floor(z + 0.5), (a + 180) % 360, floor(lo * 96) / 100, solid = lo > 0.5 and nil or false }) end
        u = u + max(40, 118 * max(0.4, max(hi, lo)) * 0.72)
      end
    end
  end
  if s.ground then -- roaddress1: the painted ground (road/RoadDress1): ways / soil / wet / grass from the site's middle
    local g = deep(s.ground)
    g.x, g.z, g.r, g.seed = X(g.dx), Z(g.dz), g.r or s.r, g.seed or sd
    g.dx, g.dz = nil, nil
    for _, w in ipairs(g.ways or {}) do for _, q in ipairs(w) do q[1], q[2] = X(q[1]), Z(q[2]) end end
    for _, l in ipairs({ "soil", "wet", "grass" }) do for _, e in ipairs(g[l] or {}) do e[1], e[2] = X(e[1]), Z(e[2]) end end
    list(seg, "dress1")[#seg.dress1 + 1] = g
  end
  for pi, p in ipairs(s.paths or {}) do
    for i = 1, #p - 1 do
      local a, b = p[i], p[i + 1]
      local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
      for k = 0, floor(L / 26) do
        local t = k * 26 / L
        local side = ((k + i) % 2 == 0) and 1 or -1
        local w = 13 + 6 * HS(k + i * 40 + pi * 400, sd)
        put({ (k + i) % 3 == 0 and "desert.stone_a" or "desert.stone_b", X(a[1] + (b[1] - a[1]) * t + (b[2] - a[2]) / L * w * side), Z(a[2] + (b[2] - a[2]) * t - (b[1] - a[1]) / L * w * side), k * 67 % 360, 0.28 + 0.16 * HS(k * 7 + i, sd), solid = false })
      end
    end
  end
  for _, l in ipairs(M.LISTS) do
    for _, e0 in ipairs(s[l] or {}) do
      local e = deep(e0)
      e.x, e.z, e.y = X(e.dx), Z(e.dz), e.y or 0
      e.dx, e.dz, e.rk = nil, nil, s.id
      if l == "finds" then e.y = nil end
      if (l == "triggers" or l == "zones") and not e.h then e.h = 4000 end
      if l == "obstacles" then if e.gapW then e.when, e.flag = e.when or { flag = e.flag, is = false }, e.flag end; e._legendSign = e._legendSign or "roadkit1" end
      list(road, l)[#road[l] + 1] = e
    end
  end
  for _, w in ipairs(s.woodbars or {}) do
    list(road, "obstacles")[#road.obstacles + 1] = { id = w.id, kind = "woodbar", x = X(w.dx), y = 0, z = Z(w.dz), f = w.f or 0, w = w.w or 80, piece = w.piece, scale = w.scale,
      hits = w.hits or 3, flag = "roadmore." .. w.id, look = w.look, rk = s.id }
  end
  for _, k in ipairs(s.climbs or {}) do
    list(road, "obstacles")[#road.obstacles + 1] = { id = k.id, kind = "climb", x = X(k.dx), y = 0, z = Z(k.dz), f = k.f or 0, w = k.w or 40, h = k.h or 150, d = k.d or 34, roadClimb = true, rock = k.rock,
      look = k.look or "roadmore.climb_look", rk = s.id }
  end
  for _, m in ipairs(s.mouths or {}) do
    local a = rad(m.face or 0)
    local fx, fz = sin(a), cos(a)
    local x, z = X(m.dx), Z(m.dz)
    local fl
    for _, q in ipairs(m.fall and seg.falls or {}) do if q.id == m.fall then fl = q end end
    if m.fall and not fl then error("no fall " .. tostring(m.fall)) end
    if fl then -- behind the sheet of a waterfall (its `ledge`)
      m = deep(m); m.face = fl.f or 0; a = rad(m.face); fx, fz = sin(a), cos(a)
      x, z = floor(fl.x + fx * 36 + 0.5), floor(fl.z + fz * 36 + 0.5)
      m.back = m.back or 10
    end
    local LE = require("src.colosseum.plus.legends.LegendEntries")
    local out = m.back or 56
    backs[m.id] = LE.add(road, road.id, "roadmore:" .. m.id, { floor(x + fx * out + fz * 12 + 0.5), 0, floor(z + fz * out - fx * 12 + 0.5), m.backFace or ((m.face or 0) + 90) % 360 })
    list(road, "doors")[#road.doors + 1] = { id = m.id, x = x, y = 0, z = z, r = m.r or 14, h = 4000, to = { room = m.room, entry = m.entry or 1 }, when = m.when, noTour = true, rk = s.id }
    if fl then put({ m.piece or "road_pola.cave_mouth", floor(x - fx * 18 + 0.5), floor(z - fz * 18 + 0.5), m.face, m.scale or 0.8, solid = false })
    elseif not m.bare then
      put({ m.piece or "road_pola.cave_mouth", floor(x - fx * 6 + 0.5), floor(z - fz * 6 + 0.5), m.face or 0, m.scale or 1, solid = false })
      put({ "desert.boulder_c", floor(x - fx * 30 + fz * 46 + 0.5), floor(z - fz * 30 - fx * 46 + 0.5), (m.face or 0) + 20, 0.55 })
      put({ "desert.boulder_e", floor(x - fx * 30 - fz * 46 + 0.5), floor(z - fz * 30 + fx * 46 + 0.5), (m.face or 0) - 30, 0.55 })
    end
  end
  if s.jump then
    local JS = require("src.colosseum.plus.jump.JumpSites")
    local T = require("src.colosseum.plus.road.Terrain")
    local rx = T.curve(seg.curve or { { 0, 0 } })
    local j = deep(s.jump)
    j.id, j.road, j.z, j.title = s.id, road.id, s.z, s.title
    j.off = s.x - rx(s.z)
    if j.off < 0 then -- (JumpSites counts u outward from the road: here u = x whichever side)
      for _, l in ipairs({ "blocks", "finds", "npcs", "signs", "markers" }) do for _, e in ipairs(j[l] or {}) do e.u = -e.u end end
      local ar = j.area
      if ar and ar.u then ar.u = -ar.u elseif ar then ar.u0, ar.u1 = -ar.u1, -ar.u0 end
    end
    local n0 = #place
    local r0, b0 = JS.stats.roads, JS.stats.blocks
    local ok, why = JS.roadSite(c, j)
    JS.stats.roads, JS.stats.blocks = r0, b0 -- (its own count is of its own sites)
    if not ok then error("jump: " .. tostring(why)) end
    for i = n0 + 1, #place do place[i].rk = s.id end
  end
  M.stats.sites = M.stats.sites + 1
end

function M.applyRoad(c, rec)
  local road = c.rooms[rec.road]
  if not (road and type(road.segment) == "table") then c.warnings[#c.warnings + 1] = "roadmore: " .. tostring(rec.road) .. " is not loaded"; return end
  local seg = road.segment
  for _, k in ipairs(M.LAND) do for _, e in ipairs(rec[k] or {}) do list(seg, k)[#seg[k] + 1] = deep(e) end end
  for id, ed in pairs(rec.fallEdits or {}) do for _, q in ipairs(seg.falls or {}) do if q.id == id then for k, v in pairs(ed) do q[k] = v end end end end
  local backs = {}
  road.roadmore = road.roadmore or {}
  for _, s in ipairs(rec.sites or {}) do
    local ok, e = pcall(addSite, c, road, s, backs)
    if not ok then c.errors[#c.errors + 1] = ("roadmore %s: %s"):format(tostring(s.id), tostring(e)); M.stats.errors = M.stats.errors + 1 end
    road.roadmore[#road.roadmore + 1] = { id = s.id, title = s.title, x = s.x, z = s.z, r = s.r or 260, secret = s.secret, course = s.course, hint = s.hint }
  end
  local ids = {}
  for id in pairs(rec.rooms or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  local Content = require("src.colosseum.plus.PlusContent")
  for _, id in ipairs(ids) do
    local spec = deep(rec.rooms[id])
    spec.road = rec.road
    if c.rooms[id] then c.errors[#c.errors + 1] = "roadmore: room " .. id .. " defined twice"
    else
      local ok, r = pcall(require("src.colosseum.plus.road.RoadHm1").buildRoom, c, id, spec, backs[spec.gate])
      if not ok then c.errors[#c.errors + 1] = ("roadmore room %s: %s"):format(id, tostring(r)); M.stats.errors = M.stats.errors + 1
      else
        for _, d in ipairs(spec.doors2 or {}) do r.doors[#r.doors + 1] = { id = d.id, x = d.x, y = d.y or 0, z = d.z, r = d.r or 12, to = { room = rec.road, entry = backs[d.gate] or 1 }, when = d.when } end
        r.roadhm1, r.roadmore1 = true, true
        if spec.legendShow then r.legendShow = deep(spec.legendShow) end
        for _, l in ipairs({ "triggers" }) do for _, e in ipairs(spec[l] or {}) do list(r, l)[#r[l] + 1] = deep(e) end end
        local v = Content.validate(r, "roadmore:" .. id)
        for _, e in ipairs(v.errors) do c.errors[#c.errors + 1] = e end
        if #v.errors == 0 then
          r._file = "roadmore#" .. id
          c.rooms[id] = r
          M.stats.rooms = M.stats.rooms + 1
          pcall(function() require("src.colosseum.plus.polish.PolishEdge").apply(r) end)
        end
      end
    end
  end
  M.stats.roads = M.stats.roads + 1
end

function M.apply(c)
  M.stats.roads, M.stats.sites, M.stats.rooms, M.stats.errors = 0, 0, 0, 0
  if M.OFF then return end
  local recs = c.roadmore or {}
  table.sort(recs, function(a, b) if a.road ~= b.road then return a.road < b.road end return tostring(a._file) < tostring(b._file) end)
  for _, rec in ipairs(recs) do M.applyRoad(c, rec) end
end

-- ---- an old save's bases (RoadPatch.enterSegment, before the land is made) -------------------------------------------------
-- plots: { { x, z, half } } road units. The first visit to a road with this data settles it for good (a base built later chose its place)
function M.covered(plots, x, z, r)
  for _, p in ipairs(plots or {}) do local dx, dz = max(0, abs(x - p[1]) - p[3]), max(0, abs(z - p[2]) - p[3]); if dx * dx + dz * dz < r * r then return true end end
  return false
end
function M.plots(store, roadName)
  local out = {}
  pcall(function()
    local b = require("src.colosseum.plus.outpost.OutpostState").of(store).bases[roadName]
    if b then out[1] = { b.x, b.z, tonumber(b.plot) or require("src.colosseum.plus.outpost.OutpostData").RULES.plot } end
  end)
  return out
end
function M.skips(store, def, plots)
  local seg, name = def.segment, def.id
  local key = "roadmore.seen_" .. tostring(name):gsub("[^%w]", "_")
  local skip = {}
  if not (store and (seg.vales or seg.mesas or def.roadmore)) then return skip end
  local first = not store:flag(key)
  local function test(id, x, z, r)
    local k = "roadmore.skip_" .. id
    if first and M.covered(plots, x, z, r) then store:setFlag(k, true) end
    if store:flag(k) then skip[id] = true end
  end
  for _, l in ipairs({ "vales", "mesas" }) do for _, v in ipairs(seg[l] or {}) do test(v.id, v.x, v.z, (v.r or 300) * 1.3 + 160) end end
  for _, s in ipairs(def.roadmore or {}) do test(s.id, s.x, s.z, 120) end
  if first then store:setFlag(key, true) end
  return skip
end
function M.forSave(def, store, plots)
  if M.OFF or not (def and def.segment) then return def end
  local skip = M.skips(store, def, plots or M.plots(store, def.id))
  if not next(skip) then return def end
  local d, seg = {}, {}
  for k, v in pairs(def) do d[k] = v end
  for k, v in pairs(def.segment) do seg[k] = v end
  for _, l in ipairs({ "vales", "mesas" }) do if seg[l] then local o = {}; for _, v in ipairs(seg[l]) do if not skip[v.id] then o[#o + 1] = v end end; seg[l] = o end end
  if seg.decor and seg.decor.place then
    local dc = {}
    for k, v in pairs(seg.decor) do dc[k] = v end
    dc.place = {}
    for _, p in ipairs(seg.decor.place) do if not (p.rk and skip[p.rk]) then dc.place[#dc.place + 1] = p end end
    seg.decor = dc
  end
  d.segment = seg
  d._plusWorld = nil
  return d
end

-- roaddress1 (speed): a place's small things are not drawn from half a road away (RoadMerge keeps a group per reach)
M.REACH = { { 9, 900 }, { 22, 1800 } } -- { half width up to, drawn within }
function M.reach(a)
  if not a or a.drawFar then return end
  local ok, br = pcall(function() return (require("src.colosseum.plus.road.RoadSolid1").boxOf(a.m)) end)
  if not (ok and br) then return end
  br = br * (a.decScale or 1)
  for _, r in ipairs(M.REACH) do if br <= r[1] then a.drawFar = r[2]; return end end
end
-- roaddress1: Pieces.fieldModel makes an ORIGINAL model once, at its own size: the placed actor is scaled (as RoadBiomeDecor does), its collider too
function M.sized(st, a, k)
  if not (a and a.m and a.m.piece and a.m.piece.original) or abs(k - 1) < 0.01 then return end
  a.world = function(self)
    local r = rad(self.facing)
    local c, sn = cos(r), sin(r)
    return { c * k, 0, sn * k, self.x, 0, k, 0, self.y, -sn * k, 0, c * k, self.z, 0, 0, 0, 1 }
  end
  a.decScale = k
  if require("src.colosseum.plus.assets.CollFit").scale(st, a, k) then return end
  if a.collCircle then a.collCircle.r = max(2, min(60, a.collCircle.r * k)) end
end

-- ---- WOODBAR: what stands in the way and who can fell it -------------------------------------------------------------------
M.CHOP = "tree"        -- (outpost/OutpostData.NODES' own word: the types that chop there chop here)
M.WOOD_R = 74          -- u from the bar a throw may land
function M.chopTypes()
  local D = require("src.colosseum.plus.outpost.OutpostData")
  local n = D.NODES[M.CHOP]
  return n and n.help and n.help.types or {}
end
function M.canChop(f, member)
  local ok, yes = pcall(function() return require("src.colosseum.plus.outpost.OutpostThrow").works(f, member, M.CHOP) end)
  return ok and yes or false
end
function M.chopper(f)
  local shop = f and f.scripts and f.scripts.shop
  for i, m in ipairs(shop and shop.st and shop.st.party or {}) do if m and not m.egg and (m.hp or 1) > 0 and M.canChop(f, m) then return m, i end end
end
function M.barBox(o)
  local w, d = (o.def.w or 80) / 2, (o.def.thick or 26) / 2
  local a = rad(o.def.f or 0)
  if abs(sin(a)) > 0.7 then w, d = d, w end
  return w, d
end
-- circles along the bar (an axis box is wrong on a turned road)
function M.block(st, o)
  if not (st.coll and st.coll.setDyn) then return end
  local n = max(1, floor((o.def.gapW or o.def.w or 80) / 18 + 0.5))
  local W = o.def.gapW or o.def.w or 80
  local a = rad(o.def.f or 0)
  local ax, az = cos(a), -sin(a)
  for i = 1, n do
    local u = ((i - 0.5) / n - 0.5) * W
    st.coll:setDyn(("rk_%s_%d"):format(o.id, i), (o.alive and not o.done) and { x = o.x + ax * u, z = o.z + az * u, r = 13 } or nil)
  end
  o._rkColl = st.coll
end
local function flagOn(st, fl) local s = st.session and st.session.store; if not (s and fl) then return false end local ok, v = pcall(s.flag, s, fl); return ok and v == true end
M.PIECE = "roadkit.wood_bar"
function M.makeActor(st, o)
  if o.def and o.def.gapW then o.gapBar = true end -- (a cracked rock that closes a whole gap: circles over its width)
  if o.kind == "climb" and o.def.roadClimb then M.climbFit(st, o); return false end
  if o.kind ~= "woodbar" then return false end
  local f = st.f
  o.done = flagOn(st, o.def.flag) or o.done or false
  o.hits = 0
  pcall(function()
    local content = st.session and st.session.watcher and st.session.watcher.content
    local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, o.def.piece or M.PIECE, tonumber(o.def.scale) or 1, content)
    if pm and pm.mesh then
      local a = require("src.colosseum.field.FieldActor").new(pm, nil, o.x, o.y, o.z, o.def.f or 0)
      a.radius = 0
      local ok, y = pcall(f.coll.floorAt, f.coll, o.x, o.z, (o.y or 0) + 10, 30)
      if ok and y then a.y, o.y = y, y end
      a.hmObstacle = o
      a.hidden = o.done
      o.actor = a
    end
  end)
  if not o.actor then o.err = "no piece " .. tostring(o.def.piece or M.PIECE) end
  if o.done then o.fixed = true end
  M.block(st, o)
  return true
end
-- one chop: a shiver, chips; the last one brings it down
function M.chop(session, f, st, o)
  if o.done then return end
  o.hits = (o.hits or 0) + 1
  o.shake = 0.35
  M.stats.chops = M.stats.chops + 1
  pcall(function() require("src.colosseum.plus.outpost.Outpost").burst(o.x, (o.y or 0) + 14, o.z, { 0.72, 0.55, 0.34 }, 12, 34, true) end)
  pcall(function() require("src.colosseum.ColosseumAudio").play(0x3CA, f.cache) end)
  if o.hits >= (o.def.hits or 3) then
    o.done, o.fixed, o.fall = true, true, 0
    if o.def.flag and session and session.store then pcall(session.store.setFlag, session.store, o.def.flag, true) end
    M.stats.felled = M.stats.felled + 1
    M.block(st, o)
    if session and session.toast then session:toast("The way is open.", 3) end
  end
end
function M.near(st, x, z, r)
  local best, bd
  for _, o in ipairs(st and st.list or {}) do
    if o.kind == "woodbar" and o.alive and not o.done then
      local a = rad(o.def.f or 0)
      local ax, az = cos(a), -sin(a)
      local u = max(-(o.def.w or 80) / 2, min((o.def.w or 80) / 2, (x - o.x) * ax + (z - o.z) * az))
      local d = sqrt((x - o.x - ax * u) ^ 2 + (z - o.z - az * u) ^ 2)
      if d <= r and (not bd or d < bd) then best, bd = o, d end
    end
  end
  return best, bd
end
local function hmState(f) local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]; local st = HO and HO.state; return st and st.f == f and st or nil end
-- outpost/OutpostThrow's TARGETS: a throw that lands by the bar; the POKeMON stands there and hops while it chops
function M.target(f, o, what, x, z)
  local st = hmState(f)
  local b = st and M.near(st, x, z, M.WOOD_R)
  if not b then return false end
  if what == "can" then return true end
  if not (o and o.member) then return false end
  if not M.canChop(f, o.member) then return false end
  M.job = { f = f, o = b, t = 0, n = 0, name = tostring(o.member.name or "POKeMON") }
  o.targetSecs = 1.1 * max(1, (b.def.hits or 3) - (b.hits or 0)) + 0.6
  return true
end
-- the sign's / A's lines (HmObstacles.script)
function M.script(session, f, st, o)
  if o.kind ~= "woodbar" then return nil end
  return function(p)
    if o.done then p.say("roadmore.wood_done"); return end
    p.say(o.def.look or "roadmore.wood_look")
    local names = {}
    for _, t in ipairs(M.chopTypes()) do names[#names + 1] = tostring(t):upper() end
    local types = #names > 1 and (table.concat(names, ", ", 1, #names - 1) .. " or " .. names[#names]) or names[1] or "GRASS"
    local m = M.chopper(f)
    if not m then p.say("roadmore.wood_needs", { types = types }); return end
    if not p.yesno("roadmore.wood_ask", { mon = tostring(m.name) }) then return end
    local TH = require("src.colosseum.plus.outpost.OutpostThrow")
    local shop = f.scripts.shop
    for i, q in ipairs(shop.st.party) do if q == m then TH.pick = i end end
    local dx, dz = o.x - f.player.x, o.z - f.player.z
    f.player.facing = math.deg(math.atan2(dx, dz))
    M.wantThrow = { f = f, t = 0 }
  end
end

-- ---- ROCK CLIMB up the land's own cliff: foot and top read off the ground -----------------------------------------------------
function M.climbFit(st, o)
  local f = st.f
  local c = require("src.colosseum.plus.road.BikeSlope1").landOf(f.coll)
  if not c then return end
  local d = deep(o.def)
  local a = rad(d.f or 0)
  local nx, nz = sin(a), cos(a)
  local function h(u) return (c:sample(o.x + nx * u, o.z + nz * u)) end
  -- the steepest place within 60 u either way is the face; the model stands at its foot
  local bu, bs = 0, 0
  for u = -60, 60, 4 do local s = h(u - 8) - h(u + 8); if s > bs then bu, bs = u, s end end
  local foot = bu
  while foot < bu + 60 and h(foot) - h(foot + 4) > 1.5 do foot = foot + 4 end
  local top = bu
  while top > bu - 70 and h(top - 4) - h(top) > 1.5 do top = top - 4 end
  o.x, o.z = o.x + nx * foot, o.z + nz * foot
  d.x, d.z = o.x, o.z
  o.y = h(foot) and (c:sample(o.x, o.z)) or o.y
  d.y = o.y
  d.h = max(12, floor((c:sample(o.x + nx * (top - foot - 8), o.z + nz * (top - foot - 8))) - o.y + 0.5))
  d.d = max(22, floor(foot - top + 14))
  d.model = false -- (no plank on the wall: the holds below are the wall's own rock)
  o.def = d
  o.y = d.y
  -- holds and ledges up the face, left and right in turn, each where the land has that height
  pcall(function()
    local P, FA = require("src.colosseum.plus.assets.Pieces"), require("src.colosseum.field.FieldActor")
    local content = st.session and st.session.watcher and st.session.watcher.content
    local tx, tz = cos(a), -sin(a)
    local u, k = 0, 0
    for y = 8, d.h - 6, 11 do
      k = k + 1
      local off = (k % 2 == 0 and 7 or -7) + ((k * 37) % 7 - 3)
      local bx, bz = o.x + tx * off, o.z + tz * off
      local q = 0
      while q < 110 and c:sample(bx - nx * q, bz - nz * q) < o.y + y do q = q + 1 end
      local m = P.fieldModel(f, "roadkit.hold_" .. (d.rock or "red") .. (k % 3 == 0 and "_b" or "_a"), 0.85 + ((k * 53) % 10) / 28, content)
      if m and m.mesh then
        local act = FA.new(m, nil, bx - nx * (q - 1), o.y + y, bz - nz * (q - 1), (d.f or 0) + ((k * 29) % 30 - 15))
        act.radius, act.plusKind = 0, "props"
        act.hmObstacle = o
        f.npcs[#f.npcs + 1] = act
      end
    end
  end)
end

-- ---- per frame (PlusField, beside RoadHm1.tick) ---------------------------------------------------------------------------------
local function road(f) local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local rs = RP and RP.state; if rs and f and rs.f == f and f.player then return rs end end
function M.tick(session, f, dt)
  local rs = road(f)
  local TH = package.loaded["src.colosseum.plus.outpost.OutpostThrow"]
  if TH and not M._target then M._target = true; TH.TARGETS[#TH.TARGETS + 1] = M.target end
  if not rs then M.job, M.run = nil, nil; return end
  local st = hmState(f)
  local ride = rs.mode == "ride"
  local px, pz = ride and rs.x or f.player.x, ride and rs.z or f.player.z
  if st then
    for _, o in ipairs(st.list) do
      if o.kind == "woodbar" or o.gapBar then
        if o.gapBar and not o.alive and not o.done then o.done = true; M.block(st, o) end
        if o._rkColl ~= st.coll then M.block(st, o) end
        if o.kind == "woodbar" and o.done and not o.fall and o.alive then o.alive = false; M.block(st, o) end -- (roaddress1: a felled bar is gone: no lines and no prompt in the open way)
        local a = o.kind == "woodbar" and o.actor
        if a then
          if o.shake then o.shake = o.shake - dt; a.x = o.x + (o.shake > 0 and sin(o.shake * 70) * 1.6 or 0); if o.shake <= 0 then o.shake = nil end end
          if o.fall then o.fall = o.fall + dt; a.y = o.y - (o.fall / 0.9) ^ 2 * 40; if o.fall > 0.95 then o.fall = nil; a.hidden = true end
          elseif o.done then a.hidden, a.y = true, -1e5 end -- (roaddress1: field/Move33 pushes Wes off a hidden actor too: he stood still in the middle of the open way)
        end
        -- the bike: the bar's circles stop a walker (setDyn); the bike asks the land only
        if ride and not o.done then
          local ba = rad(o.def.f or 0)
          local ax, az = cos(ba), -sin(ba)
          local u, v = (px - o.x) * ax + (pz - o.z) * az, (px - o.x) * az - (pz - o.z) * ax
          if abs(u) < (o.def.gapW or o.def.w or 80) / 2 + 8 and abs(v) < 21 then local s = v < 0 and -21 or 21; rs.x, rs.z, rs.v = o.x + ax * u + az * s, o.z + az * u - ax * s, 0 end
        end
      end
    end
  end
  local j = M.job
  if j then
    if j.f ~= f or j.o.done or not st then M.job = nil
    else j.t = j.t + dt; if j.t > 1.0 then j.t = 0; M.chop(session, f, st, j.o) end end
  end
  local w = M.wantThrow
  if w then w.t = w.t + dt; if w.f ~= f or w.t > 3 then M.wantThrow = nil elseif w.t > 0.25 and session.field:idle(f) then M.wantThrow = nil; pcall(function() require("src.colosseum.plus.outpost.OutpostThrow").request(f, "asked") end) end end
  -- places found; the timed runs
  pcall(function() local lx1, lz1 = rs.frame:toLocal(px, pz); require("src.colosseum.plus.road.RoadDress1").tick(rs.seg, lx1, lz1) end) -- roaddress1
  local rec = f.rec and session.watcher and session.watcher.content and session.watcher.content.rooms[f.rec.name]
  local sites = rec and rec.roadmore
  if not sites then return end
  local lx, lz = rs.frame:toLocal(px, pz)
  M.scanT = (M.scanT or 0) - dt
  if M.scanT <= 0 then
    M.scanT = 0.4
    for _, s in ipairs(sites) do
      if s.title and (s.x - lx) ^ 2 + (s.z - lz) ^ 2 < s.r * s.r and not session.store:flag("roadmore.found_" .. s.id) then
        session.store:setFlag("roadmore.found_" .. s.id, true)
        M.stats.found = M.stats.found + 1
        if not s.secret then session:toast("FOUND: " .. s.title, 3.5) end
      end
    end
  end
  M.runTick(session, f, rs, rec, sites, lx, lz, dt)
end

-- a timed run: the clock starts when he lands on the start block and stops on the goal; off for 6 s on the ground = over
function M.onBlock(rec, id, lx, lz, y, base)
  for _, b in ipairs(rec.jump and rec.jump.blocks or {}) do
    if b.id == id then
      if b.r then return (lx - b.x) ^ 2 + (lz - b.z) ^ 2 <= (b.r + 3) ^ 2 end
      return lx >= b.x0 - 3 and lx <= b.x1 + 3 and lz >= b.z0 - 3 and lz <= b.z1 + 3
    end
  end
  return false
end
function M.runTick(session, f, rs, rec, sites, lx, lz, dt)
  local r = M.run
  if rs.mode == "ride" then M.run = nil; return end
  local c = require("src.colosseum.plus.road.BikeSlope1").landOf(f.coll)
  local up = c and f.player.y > (c:sample(f.player.x, f.player.z)) + 6
  if r then
    r.t = r.t + dt
    r.low = up and 0 or (r.low or 0) + dt
    local k = r.site.course
    if up and M.onBlock(rec, r.site.id .. ":" .. k.goal, lx, lz) then
      M.run = nil
      local key, best = "roadmore.best_" .. r.site.id, tonumber(session.store:var("roadmore.best_" .. r.site.id))
      local t = floor(r.t * 10 + 0.5) / 10
      if not best or t < best then session.store:setVar(key, t) end
      if t <= k.par and not session.store:flag("roadmore.won_" .. r.site.id) then
        session.store:setFlag("roadmore.won_" .. r.site.id, true)
        session.runner:start("roadmore.course", { interactive = true, fn = function(p) p.say("roadmore.course_won", { secs = ("%.1f"):format(t) }); if not p.giveItem(k.item, k.n or 1) then session.store:setFlag("roadmore.won_" .. r.site.id, nil) end end })
      else session:toast(("%s: %.1f s (to beat: %d s)"):format(r.site.title, t, k.par), 4) end
    elseif r.low > 6 then M.run = nil; session:toast("The run is over. Start again at the first block.", 3) end
    return
  end
  if not up then M.runArm = true; return end
  for _, s in ipairs(sites) do
    if s.course and M.runArm and (s.x - lx) ^ 2 + (s.z - lz) ^ 2 < 700 ^ 2 and M.onBlock(rec, s.id .. ":" .. s.course.start, lx, lz) then
      M.runArm = nil
      M.run = { site = s, t = 0 }
      session:toast(("%s: %d seconds to the top!"):format(s.title, s.course.par), 3)
    end
  end
end

return M
