-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD: the open terrain as a field collision object
-- (COLOSSEUM_PLUS.md 15.5, OR6 "dismount anywhere"). It has the methods the
-- port's field calls on FieldCollision -- floorAt, pushWalls, triggers,
-- triggerList, nearestFloor -- so Wes walks the generated desert with the
-- field's own movement, camera, clips and step rules, and the bike uses the
-- same heights. Walls: soft walls at the patch edge + circle colliders
-- (props). No triggers yet (stops / doors come with OR-R3).

local Terrain = require("src.colosseum.plus.road.Terrain")

local TC = {}
TC.__index = TC

-- chunks: { [key "cx,cz"] = Terrain.chunk(...) }; bounds = { x0, z0, x1, z1 } (soft walls)
function TC.new(chunks, bounds)
  return setmetatable({ chunks = chunks, bounds = bounds, circles = {}, queries = 0 }, TC)
end

-- round 5: a streamed segment (road/RoadStream): grids are made on demand
function TC.newStream(stream, bounds)
  return setmetatable({ stream = stream, chunks = stream.grids, bounds = bounds, circles = {}, queries = 0 }, TC)
end

function TC:chunkAt(x, z)
  local cx, cz = math.floor(x / Terrain.CHUNK), math.floor(z / Terrain.CHUNK)
  if self.stream then
    local s = self.stream.seg
    cx = math.max(s.cx0, math.min(s.cx1, cx))
    cz = math.max(s.cz0, math.min(s.cz1, cz))
    -- round 6: a turned segment: a point outside its chunks samples the height function
    return self.stream:grid(cx, cz) or self.stream:gridAny(cx, cz)
  end
  return self.chunks[cx .. "," .. cz]
end

-- round 5: the biome zone under a point (0 = none: the road and its shoulder)
function TC:zoneAt(x, z)
  local ch = self:chunkAt(x, z)
  if not (ch and ch.zone) then return 0 end
  return Terrain.zoneAt(ch, x, z)
end

-- height, normal, surface kind (the edge of the patch keeps the last chunk's border height)
function TC:sample(x, z)
  self.queries = self.queries + 1
  if self.stream and TC.FAST and not self:gridResident(x, z) then return self:fastSample(x, z) end -- road9: no grid built on the main thread for a point
  local ch = self:chunkAt(x, z)
  if not ch then
    -- outside the resident chunks: the nearest resident chunk (never fall through)
    local best, bd
    for _, c in pairs(self.chunks) do
      local mx, mz = c.x0 + Terrain.CHUNK / 2, c.z0 + Terrain.CHUNK / 2
      local d = (mx - x) ^ 2 + (mz - z) ^ 2
      if not bd or d < bd then best, bd = c, d end
    end
    ch = best
    if not ch then return 0, 0, 1, 0, Terrain.KIND.sand end
  end
  -- ROAD round 1: a bridge deck (road/RoadRiver) is the floor where it spans a river
  local seg = self.stream and self.stream.seg
  if seg and seg.deckAt then
    local dy = seg.deckAt(x, z)
    if dy then
      local y = Terrain.sample(ch, x, z)
      if dy >= y - 2 then self.deckHits = (self.deckHits or 0) + 1; return dy, 0, 1, 0, Terrain.KIND.road end
    end
  end
  return Terrain.sample(ch, x, z)
end

-- ROAD round 1: surfing (hm/HmSurf) rides ON the water: the floor of a river / pool is its surface
local function surfing() local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]; return HS and HS.state ~= nil end
TC.surfing = surfing

-- FieldCollision:floorAt -> y, t (t.nx / ny / nz / attr, as a floor triangle)
function TC:floorAt(x, z, yFrom, up)
  local y, nx, ny, nz, k = self:sample(x, z)
  if (k == Terrain.KIND.water or k == Terrain.KIND.shallow) and surfing() then
    local seg = self.stream and self.stream.seg
    local cls, L
    if seg and seg.waterAt then cls, L = seg.waterAt(x, z) end
    if L and (cls == "deep" or cls == "shallow") and L > y then y, nx, ny, nz = L, 0, 1, 0 end
  end
  return y, { nx = nx, ny = ny, nz = nz, attr = k, kind = k }
end

function TC:addCircle(x, z, r) self.circles[#self.circles + 1] = { x = x, z = z, r = r } end

-- push a body of radius r out of the soft walls and circles
-- road5: a SPATIAL GRID over the circle colliders (the seabed / biome decor add hundreds: every move step tested
-- them all - LOW + JIT off 32 ms an update on the seabed). Buckets of TC.CELL u by each circle's reach; rebuilt when
-- the list grows (addCircle appends; RoadEvents only shrinks / parks a circle, which its own fields still answer).
TC.CELL, TC.GRID_MIN = 256, 48
local max1 = math.max
function TC:circleGrid()
  local cs = self.circles
  local gr = self._cgrid
  if gr and gr.n == #cs and gr.list == cs then return gr end
  local cell, floor = TC.CELL, math.floor
  gr = { n = #cs, list = cs, b = {}, big = {} }
  for _, c in ipairs(cs) do
    local reach = max1(c.r or 0, c.r0 or 0) + 32 -- (+ the largest body radius tested)
    if reach > cell * 2 then gr.big[#gr.big + 1] = c
    else
      for gx = floor((c.x - reach) / cell), floor((c.x + reach) / cell) do
        for gz = floor((c.z - reach) / cell), floor((c.z + reach) / cell) do
          local k = gx * 65536 + gz
          local bk = gr.b[k]
          if not bk then bk = {}; gr.b[k] = bk end
          bk[#bk + 1] = c
        end
      end
    end
  end
  self._cgrid = gr
  TC.gridBuilds = (TC.gridBuilds or 0) + 1
  return gr
end
local EMPTY = {}
local function pushCircle(c, x, z, r)
  if c.r <= 0 then return x, z end -- collfit1: a parked circle (a mined rock's) left an unseen post
  local dx, dz = x - c.x, z - c.z
  local rr = c.r + r
  local d2 = dx * dx + dz * dz
  if d2 < rr * rr then
    local d = math.sqrt(d2)
    if d < 1e-4 then dx, dz, d = 1, 0, 1 end
    return c.x + dx / d * rr, c.z + dz / d * rr
  end
  return x, z
end
function TC:pushWalls(x, y, z, r, h)
  if #self.circles >= TC.GRID_MIN and (r or 0) <= 32 and not TC.NO_GRID then -- road5: only the circles in Wes's bucket
    local gr = self:circleGrid()
    local cell = TC.CELL
    local bk = gr.b[math.floor(x / cell) * 65536 + math.floor(z / cell)] or EMPTY
    for i = 1, #bk do x, z = pushCircle(bk[i], x, z, r) end
    for i = 1, #gr.big do x, z = pushCircle(gr.big[i], x, z, r) end
  else
  for _, c in ipairs(self.circles) do
    local dx, dz = x - c.x, z - c.z
    local rr = c.r + r
    local d2 = dx * dx + dz * dz
    if d2 < rr * rr and c.r > 0 then -- collfit1
      local d = math.sqrt(d2)
      if d < 1e-4 then dx, dz, d = 1, 0, 1 end
      x, z = c.x + dx / d * rr, c.z + dz / d * rr
    end
  end
  end
  -- ROAD round 1: deep water (rivers, pools) pushes to the near bank / back onto a bridge deck, except in a
  -- SURF section while surfing (hm/HmSurf's own colliders hold Wes there)
  local seg = self.stream and self.stream.seg
  local W = seg and seg.water
  if W and (#W.rivers > 0 or #W.pools > 0 or W.sea) then -- (ROAD round 2: + the sea)
    local RR = require("src.colosseum.plus.road.RoadRiver")
    local fr = seg.frame
    local lx, lz = fr:toLocal(x, z)
    if not (surfing() and RR.surfAt(W, lx, lz)) then
      local nx, nz, pushed = RR.pushOut(W, lx, lz, r or 4, seg.roadX, seg.roadHalf)
      if pushed then x, z = fr:toWorld(nx, nz); self.waterPushes = (self.waterPushes or 0) + 1 end
    end
  end
  if seg and seg.biomePush then local px, pz, pushed = seg.biomePush(x, z, r or 4); if pushed then x, z = px, pz; self.biomePushes = (self.biomePushes or 0) + 1 end end -- road3: lava / the seabed's rock / ring cliffs (road/RoadBiome)
  local b = self.bounds
  if b and b.frame then
    -- round 6: a turned segment's soft walls are its road rectangle (road units)
    local lx, lz = b.frame:toLocal(x, z)
    local cx = math.max(b[1] + r, math.min(b[3] - r, lx))
    local cz = math.max(b[2] + r, math.min(b[4] - r, lz))
    if cx ~= lx or cz ~= lz then x, z = b.frame:toWorld(cx, cz) end
  elseif b then
    x = math.max(b[1] + r, math.min(b[3] - r, x))
    z = math.max(b[2] + r, math.min(b[4] - r, z))
  end
  return x, z
end

function TC:triggers() return {} end
function TC:triggerList() return {} end
function TC:nearestFloor(x, z)
  local y = self:sample(x, z)
  return { x, y, z }
end

-- ---- road9 (the DRIVE freeze: placing ~600 roadside pieces built 18 chunk grids, 1.3 s, on the main thread) --------------
-- A point's height without its chunk's grid: Terrain.grid stores h = seg.height(node) and Terrain.sample interpolates the
-- cell's four nodes, so four height calls (and the nearest node's kind by the grid's own rock rule) give the SAME
-- answer bit for bit. Used while the chunk's grid is not resident; the worker's grids (RoadWorker) fill those in.
TC.FAST = true
TC.fastStats = { n = 0 }
function TC:clampedChunk(x, z)
  local s = self.stream.seg
  local cx, cz = math.floor(x / Terrain.CHUNK), math.floor(z / Terrain.CHUNK)
  cx = math.max(s.cx0, math.min(s.cx1, cx))
  cz = math.max(s.cz0, math.min(s.cz1, cz))
  return cx, cz
end
function TC:gridResident(x, z)
  local cx, cz = self:clampedChunk(x, z)
  return self.stream.grids[cx .. "," .. cz] ~= nil
end
-- the grid's kind at node (i, j) of the chunk at x0, z0 (Terrain.grid's rule: steep non-road land is rock)
local function nodeKind(s, x0, z0, i, j)
  local N, S, K = Terrain.N, Terrain.STEP, Terrain.KIND
  local k = s.kindAt(x0 + i * S, z0 + j * S)
  if k ~= K.road and k < K.water then
    local function H(a, b) return s.height(x0 + a * S, z0 + b * S) end
    local nx, ny, nz = H(i - 1, j) - H(i + 1, j), 2 * S, H(i, j - 1) - H(i, j + 1)
    if ny / math.sqrt(nx * nx + ny * ny + nz * nz) < Terrain.ROCK_NY then k = K.rock end
  end
  return k
end
TC.nodeKind = nodeKind
function TC:fastSample(x, z)
  TC.fastStats.n = TC.fastStats.n + 1
  local s = self.stream.seg
  local seg = s
  local N, S = Terrain.N, Terrain.STEP
  local cx, cz = self:clampedChunk(x, z)
  local x0, z0 = cx * Terrain.CHUNK, cz * Terrain.CHUNK
  local fx, fz = (x - x0) / S, (z - z0) / S
  local i, j = math.floor(fx), math.floor(fz)
  if i < 0 then i = 0 elseif i > N - 2 then i = N - 2 end
  if j < 0 then j = 0 elseif j > N - 2 then j = N - 2 end
  local tx, tz = math.max(0, math.min(1, fx - i)), math.max(0, math.min(1, fz - j))
  local hx0, hx1, hz0, hz1 = x0 + i * S, x0 + (i + 1) * S, z0 + j * S, z0 + (j + 1) * S
  local a, b = s.height(hx0, hz0), s.height(hx1, hz0)
  local c, d = s.height(hx0, hz1), s.height(hx1, hz1)
  local y = (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
  local dx = ((b - a) * (1 - tz) + (d - c) * tz) / S
  local dz = ((c - a) * (1 - tx) + (d - b) * tx) / S
  local l = math.sqrt(dx * dx + 1 + dz * dz)
  local idx = math.floor(fz + 0.5) * N + math.floor(fx + 0.5) -- (0-based; Terrain.sample's index, wrap and all)
  local k = Terrain.KIND.sand
  if idx >= 0 and idx < N * N then k = nodeKind(s, x0, z0, idx % N, math.floor(idx / N)) end
  if seg.deckAt then
    local dy = seg.deckAt(x, z)
    if dy and dy >= y - 2 then self.deckHits = (self.deckHits or 0) + 1; return dy, 0, 1, 0, Terrain.KIND.road end
  end
  return y, -dx / l, 1 / l, -dz / l, k
end

return TC
