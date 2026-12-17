-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 2: the SEA ROUTE terrain (user request 2026-12-16: "a sea with ISLANDS
-- crossed by SURF ... to a NEW ISLAND TOWN reachable ONLY by surfing").
--
-- A segment room with `segment.sea` is open water with islands instead of a road through the desert:
--   sea = { level (the water height), bed (u below the level), shelf (u the island slopes under water),
--           wade (water shallower than this is wadeable: "shallow"), wild / rate (the open water's table),
--           islands = { { id, x, z, r, h, rough?, sx?, sz? (stretch) } } }
-- Heights (road units, pure - the terrain worker builds grids with it): every island is a dome (beach ring at
-- level + 3, rising to h above the level inside, noise-roughened), the shelf runs down to the bed; the water
-- class: "deep" (SURF only), "shallow" (wading, the beach edge), nil on land. The segment's road curve, gates,
-- ribbon and bike are off (`bike = false`, no ends: the sea is entered by doors).
-- SURF over the open sea: ONE `water` obstacle (hm/HmSurf) marks the sea (RoadFrame adds it, road = true,
-- sea = true); hm/HmSurf / HmObstacles are wrapped from OUTSIDE here (installHm, as DiscWater does for the pool
-- skin - no edit of the hm files): inside the sea "in the water" means deep sea water, walking into deep water
-- asks SURF, and SURF starts at the water ahead of Wes.

local M = {}
M.stats = { bumps = 0, starts = 0, wrapped = false }

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
local function hash(ix, iz, seed)
  -- (Terrain's hash: every product below 2^53, exact with JIT on or off - no bit operators in LuaJIT)
  local h = (ix * 73856093 + iz * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271 + iz % 977) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function vnoise(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = fx - ix, fz - iz
  tx, tz = tx * tx * (3 - 2 * tx), tz * tz * (3 - 2 * tz)
  local a, b = hash(ix, iz, seed), hash(ix + 1, iz, seed)
  local c, d = hash(ix, iz + 1, seed), hash(ix + 1, iz + 1, seed)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end
M.vnoise = vnoise

-- a `sea` record -> prepared
function M.prep(d, seed)
  if type(d) ~= "table" then return nil end
  local S = { def = d, level = tonumber(d.level) or 0, bed = tonumber(d.bed) or 60, shelf = tonumber(d.shelf) or 260,
    wade = tonumber(d.wade) or 7, seed = (seed or 7) + 31, islands = {} }
  for _, i in ipairs(d.islands or {}) do
    S.islands[#S.islands + 1] = { id = i.id or "isle", x = i.x or 0, z = i.z or 0, r = i.r or 200, h = i.h or 30,
      rough = i.rough or 0.35, sx = i.sx or 1, sz = i.sz or 1 }
  end
  -- road3: CLIFF RINGS (an atoll of sheer rock around a hidden lagoon: no beach, no landing - reached from the
  -- seabed only, road/RoadSeabed) { id, x, z, inner, outer, h, lagoon (the lagoon's depth) }
  S.rings = {}
  for _, g in ipairs(d.rings or {}) do
    S.rings[#S.rings + 1] = { id = g.id or "ring", x = g.x or 0, z = g.z or 0, inner = g.inner or 300, outer = g.outer or 480, h = g.h or 140,
      lagoon = g.lagoon or 34 }
  end
  return S
end

-- road3: a ring's height at a point (nil = outside its reach)
function M.ringHeight(S, g, x, z)
  local d = sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
  if d > g.outer + S.shelf * 0.6 then return nil end
  local mid, half = (g.inner + g.outer) / 2, (g.outer - g.inner) / 2
  local e = abs(d - mid)
  local wob = (vnoise(x, z, 90, S.seed + 17) - 0.5) * 18
  if e <= half then
    -- sheer walls: the top plateau with crags
    local t = sstep(half, half * 0.72, e)
    return S.level - 8 + (g.h + 8 + wob) * t + (vnoise(x, z, 60, S.seed + 18) - 0.5) * 22 * t
  end
  if d < g.inner then return S.level - g.lagoon + (vnoise(x, z, 120, S.seed + 19) - 0.5) * 6 end
  return S.level - 8 - (S.bed - 8) * sstep(g.outer, g.outer + S.shelf * 0.6, d)
end

-- road3: push a body out of a ring's cliff band (to the side it came from): x, z, pushed
function M.ringPush(S, x, z, r)
  for _, g in ipairs(S.rings or {}) do
    local d = sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
    local lo, hi = g.inner - (r or 4), g.outer + (r or 4)
    if d > lo and d < hi and d > 1e-6 then
      local to = (d - lo < hi - d) and lo or hi
      return g.x + (x - g.x) / d * to, g.z + (z - g.z) / d * to, true
    end
  end
  return x, z, false
end

-- the sea floor / island height at a road point (pure)
function M.height(S, x, z)
  local best = S.level - S.bed
  for _, i in ipairs(S.islands) do
    local dx, dz = (x - i.x) / i.sx, (z - i.z) / i.sz
    local d = sqrt(dx * dx + dz * dz)
    -- a ragged coast: the radius wobbles with the angle
    local rr = i.r * (0.86 + 0.28 * vnoise(x, z, 180, S.seed + 3))
    if d < rr + S.shelf then
      local h
      if d <= rr then
        local inland = sstep(rr, rr * 0.45, d)
        h = S.level + 3 + (i.h - 3) * inland + (vnoise(x, z, 140, S.seed) - 0.5) * 26 * i.rough * inland
      else
        h = S.level + 3 - (3 + S.bed) * sstep(rr, rr + S.shelf, d)
      end
      if h > best then best = h end
    end
  end
  for _, g in ipairs(S.rings or {}) do -- road3: a cliff ring rules its own ground (the lagoon inside is shallower than the bed)
    local h = M.ringHeight(S, g, x, z)
    if h then
      local d = sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
      if d < g.inner and best > S.level then return best end -- an islet inside the lagoon
      if d < (g.inner + g.outer) / 2 or h > best then best = h end
    end
  end
  return best
end

-- the water class at a road point given its ground height g: "deep" | "shallow" | nil
function M.classify(S, g)
  if g >= S.level then return nil end
  if S.level - g < S.wade then return "shallow" end
  return "deep"
end

-- the way to the nearest land from a deep-water point (pushOut): the nearest island's beach edge
function M.nearestShore(S, x, z, r)
  local bi, bd
  for _, i in ipairs(S.islands) do
    local d = sqrt((x - i.x) ^ 2 + (z - i.z) ^ 2)
    if not bd or d - i.r < bd then bi, bd = i, d - i.r end
  end
  if not bi then return x, z end
  local d = sqrt((x - bi.x) ^ 2 + (z - bi.z) ^ 2)
  if d < 1e-6 then return x, z end
  -- walk in toward the island until the water is no longer deep
  local ux, uz = (bi.x - x) / d, (bi.z - z) / d
  for k = 2, d, 4 do
    local px, pz = x + ux * k, z + uz * k
    if M.classify(S, M.height(S, px, pz)) ~= "deep" then return px + ux * (r or 4), pz + uz * (r or 4) end
  end
  return x, z
end

-- ---- hm/HmSurf + HmObstacles wraps (installed once from RoadPatch.tick) -----------------------------
local function seaState()
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.seg and st.seg.sea then return st end
  return nil
end
-- world point -> "deep" | "shallow" | nil on the current sea room
function M.waterClass(x, z)
  local st = seaState()
  if not st then return nil end
  local lx, lz = st.frame:toLocal(x, z)
  return M.classify(st.seg.sea, M.height(st.seg.sea, lx, lz))
end
local function isSea(o) local d = o and (o.def or o); return d and (d.sea or (d._local and d._local.sea)) end
M.isSea = isSea

-- the deep water ahead of Wes (from his facing), within reach: a point or nil
function M.ahead(p, reach)
  local fr = math.rad(p.facing or 0)
  local dx, dz = math.sin(fr), math.cos(fr)
  for d = 4, reach or 18, 2 do
    local x, z = p.x + dx * d, p.z + dz * d
    if M.waterClass(x, z) == "deep" then return x + dx * 8, z + dz * 8 end
  end
  return nil
end

function M.installHm()
  local okS, HS = pcall(require, "src.colosseum.plus.hm.HmSurf")
  local okO, HO = pcall(require, "src.colosseum.plus.hm.HmObstacles")
  if not (okS and okO) or HS._roadSea then return false end
  HS._roadSea = true
  -- "in the water": the sea obstacle answers for every deep-sea point of the room
  local inWater = HS.inWater
  HS.inWater = function(list, x, z)
    local o = inWater(list, x, z)
    if o then return o end
    if not seaState() then return nil end
    for _, w in ipairs(list) do
      if w.kind == "water" and isSea(w) and M.waterClass(x, z) == "deep" then return w end
    end
    return nil
  end
  -- SURF starts at the deep water in front of Wes (not at the obstacle's own centre)
  local start = HS.start
  HS.start = function(session, f, st, o, member)
    local p = f and f.player
    local ax, az
    if p and isSea(o and o.def) then ax, az = M.ahead(p, 40) end
    local r = start(session, f, st, o, member)
    if r and member then HS.lastMember = member end -- (a door hop while surfing - cove <-> sea <-> town - keeps the same SURF POKeMON under Wes)
    if r and p and ax then
      p.x, p.z = ax, az
      if HS.state then HS.state.lastX, HS.state.lastZ = ax, az end
      M.stats.starts = M.stats.starts + 1
    end
    return r
  end
  -- walking into deep sea asks SURF (the circle rule of hm/HmSurf.bump does not see the sea)
  local bump = HS.bump
  HS.bump = function(session, f, st, dt)
    bump(session, f, st, dt)
    if HS.state or not seaState() or not (st and f and f.player) then return end
    if session.runner:busy() or not session.field:idle(f) then M.bumpT = 0; return end
    local sea
    for _, o in ipairs(st.list or {}) do if o.kind == "water" and isSea(o.def) then sea = o end end
    if not sea then return end
    local p = f.player
    local moving = M.lastX and ((p.x - M.lastX) ^ 2 + (p.z - M.lastZ) ^ 2) > 0 or false
    local pushing = f.autoMoveInput or moving or (love and love.keyboard and love.keyboard.isDown("w", "a", "s", "d", "up", "down", "left", "right"))
    M.lastX, M.lastZ = p.x, p.z
    if not (M.ahead(p, 14) and pushing) then M.bumpT = 0; M.asked = nil; return end
    M.bumpT = (M.bumpT or 0) + dt
    if M.bumpT < (HS.BUMP_S or 0.35) or M.asked then return end
    M.bumpT = 0
    local u = HO.canUse(session, f, "surf")
    if not u.ok then return end
    M.asked = true
    M.stats.bumps = M.stats.bumps + 1
    session.runner:start("hm.use_water", { interactive = true, fn = HO.script(session, f, st, sea) })
  end
  -- A facing the deep sea: the SURF prompt (the sea obstacle stands for the water ahead)
  local facing = HO.facing
  HO.facing = function(st, p, kinds, extra)
    local o = facing(st, p, kinds, extra)
    if o and isSea(o.def) then
      -- (its small marker circle: only where the sea really lies ahead)
      if not M.ahead(p, 18) then o = nil end
    end
    if o or not seaState() or (kinds and not kinds.water) or HS.state then return o end
    if not M.ahead(p, 18) then return nil end
    for _, w in ipairs(st.list or {}) do if w.kind == "water" and w.alive ~= false and isSea(w.def) then return w end end
    return nil
  end
  M.stats.wrapped = true
  return true
end

-- the sea's water surface (world units): a grid of quads at the level over the whole room (land rises
-- through it), wearing the disc's pool water (DiscWater "pool")
function M.verts(seg, tile, step)
  local S = seg.sea
  local fr = seg.frame
  step = step or 512
  local v = {}
  local y = S.level + 0.3
  local function put(lx, lz)
    local x, z = fr:toWorld(lx, lz)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = x / tile, z / tile
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = 255, 255, 255, 255
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  for z = seg.lz0 - 2048, seg.lz1 + 2048 - step, step do
    for x = seg.lx0 - 2048, seg.lx1 + 2048 - step, step do
      put(x, z); put(x, z + step); put(x + step, z)
      put(x + step, z); put(x, z + step); put(x + step, z + step)
    end
  end
  return v
end

return M
