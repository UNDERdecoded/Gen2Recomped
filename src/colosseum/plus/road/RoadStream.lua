-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 5: STREAMING a road segment's terrain
-- (COLOSSEUM_PLUS.md 15.5, first cut of OR-R3's rings, main thread only).
--
--   * GRIDS (heights, kinds, zone grid) are made on demand, the first time
--     anything samples a chunk (the bike, Wes on foot, the camera, the zones),
--     and kept (about 0.1 MB each; a whole 4 x 10 segment is ~40 grids);
--   * MESHES are built around a focus point (the bike / Wes, pushed ahead
--     along the velocity) in rings: near ring (Chebyshev distance <= 1) at
--     full detail (64 x 64 cells), ring 2 at step 2, ring 3 at step 4 (with
--     skirts); at most RS.BUILDS_PER_FRAME builds a frame, nearest first;
--     meshes beyond ring 4 are released (hysteresis ring);
--   * a chunk whose mesh is not built yet is simply not drawn (the fog closes
--     the far ring); the collision never waits for a mesh, only for its grid.
-- The worker-thread decode of the plan (pre-baked .bin chunks) comes with the
-- Blender export (OR-R4); generated chunks cost ~5 ms grid + ~10-30 ms mesh.

local Terrain = require("src.colosseum.plus.road.Terrain")

local RS = {}
RS.BUILDS_PER_FRAME = 1
RS.RINGS = { 1, 2, 4 }   -- mesh step by ring (Chebyshev chunk distance 0-1, 2, 3)
RS.KEEP = 4              -- release meshes farther than this ring
RS.AHEAD = 1.4           -- seconds of velocity the focus is pushed ahead

local S = {}
S.__index = S

function RS.new(seg)
  return setmetatable({ seg = seg, grids = {}, meshes = {}, lod = {}, builds = 0, releases = 0, gridBuilds = 0,
    buildMs = 0, maxBuildMs = 0, lastBuildMs = 0 }, S)
end

local function key(cx, cz) return cx .. "," .. cz end

function S:inside(cx, cz)
  local s = self.seg
  if s.chunkUsed then return s.chunkUsed(cx, cz) end -- round 6: a turned segment's rectangle
  return cx >= s.cx0 and cx <= s.cx1 and cz >= s.cz0 and cz <= s.cz1
end

-- the grid of a chunk (made now if needed); nil outside the segment
function S:grid(cx, cz)
  if not self:inside(cx, cz) then return nil end
  local k = key(cx, cz)
  local g = self.grids[k]
  if not g then
    g = Terrain.grid(self.seg, cx, cz)
    self.grids[k] = g
    self.gridBuilds = self.gridBuilds + 1
  end
  return g
end

-- round 6: a grid even outside the road rectangle (the collision of a turned segment's corners)
function S:gridAny(cx, cz)
  local k = key(cx, cz)
  local g = self.grids[k]
  if not g then
    g = Terrain.grid(self.seg, cx, cz)
    self.grids[k] = g
    self.gridBuilds = self.gridBuilds + 1
  end
  return g
end

function S:gridAt(x, z)
  return self:grid(math.floor(x / Terrain.CHUNK), math.floor(z / Terrain.CHUNK))
end

-- the wanted step of a chunk for a focus chunk (nil = not drawn)
function S:wantStep(cx, cz, fcx, fcz)
  local d = math.max(math.abs(cx - fcx), math.abs(cz - fcz))
  if d <= 1 then return RS.RINGS[1] end
  if d == 2 then return RS.RINGS[2] end
  if d == 3 then return RS.RINGS[3] end
  return nil
end

-- per frame: focus (x, z) and velocity (vx, vz); builds at most n meshes
function S:update(x, z, vx, vz, n)
  local fx, fz = x + (vx or 0) * RS.AHEAD, z + (vz or 0) * RS.AHEAD
  local fcx, fcz = math.floor(fx / Terrain.CHUNK), math.floor(fz / Terrain.CHUNK)
  self.focus = { fcx, fcz }
  -- release far meshes
  for k, m in pairs(self.meshes) do
    local cx, cz = k:match("^(-?%d+),(-?%d+)$")
    cx, cz = tonumber(cx), tonumber(cz)
    if math.max(math.abs(cx - fcx), math.abs(cz - fcz)) > RS.KEEP then
      pcall(m.release, m)
      self.meshes[k], self.lod[k] = nil, nil
      self.releases = self.releases + 1
    end
  end
  -- the missing / wrong-detail chunks, nearest first
  local todo = {}
  for cz = fcz - 3, fcz + 3 do
    for cx = fcx - 3, fcx + 3 do
      if self:inside(cx, cz) then
        local want = self:wantStep(cx, cz, fcx, fcz)
        local k = key(cx, cz)
        local have = self.lod[k]
        -- a finer mesh is kept while it is still wanted coarser (no rebuild just to coarsen)
        if want and (not have or have > want) then
          todo[#todo + 1] = { cx = cx, cz = cz, step = want, d = (cx - fcx) ^ 2 + (cz - fcz) ^ 2 }
        end
      end
    end
  end
  table.sort(todo, function(a, b) return a.d < b.d end)
  self.pending = #todo
  -- round 6: a worker thread builds the meshes (road/RoadWorker); this frame only uploads
  if self.worker then
    for _, t in ipairs(todo) do self.worker:request(t.cx, t.cz, t.step) end
    self:collect(RS.UPLOADS_PER_FRAME)
    return
  end
  n = n or RS.BUILDS_PER_FRAME
  for i = 1, math.min(n, #todo) do self:build(todo[i].cx, todo[i].cz, todo[i].step) end
end

-- round 6: the worker's finished chunks -> GPU meshes (at most n a frame)
RS.UPLOADS_PER_FRAME = 2
RS.WORKER_GRIDS = true -- road9
function S:collect(n)
  local w = self.worker
  if not w then return 0 end
  local got = w:poll(n or RS.UPLOADS_PER_FRAME)
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local TT = require("src.colosseum.plus.road.TerrainTex")
  for _, m in ipairs(got) do
    local t0 = love.timer.getTime()
    local k = key(m.cx, m.cz)
    if m.grid and not self.grids[k] and RS.WORKER_GRIDS then -- road9: the worker's grid (the collision no longer builds it here)
      local g = m.grid
      self.grids[k] = { cx = m.cx, cz = m.cz, x0 = m.cx * Terrain.CHUNK, z0 = m.cz * Terrain.CHUNK, h = g.h, kind = g.kind, zone = g.zone, seed = self.seg.seed, seg = self.seg, under = g.under or {} }
      self.workerGrids = (self.workerGrids or 0) + 1
    end
    local have = self.lod[k]
    if not have or have > m.step then
      local ok, mesh = pcall(CmdlMesh.fromBytes, m.bytes, TT.cache())
      if ok and mesh then
        if self.meshes[k] then pcall(self.meshes[k].release, self.meshes[k]) end
        self.meshes[k], self.lod[k] = mesh, m.step
        pcall(require("src.colosseum.plus.road.RoadOffroad1").markNoCast, mesh) -- offroad3: cover / blend parts cast no shadow
        self.builds = self.builds + 1
        self.uploads = (self.uploads or 0) + 1
      end
    end
    local ms = (love.timer.getTime() - t0) * 1000
    self.lastBuildMs = ms
    self.uploadMs = (self.uploadMs or 0) + ms
    if ms > self.maxBuildMs then self.maxBuildMs = ms end
    self.workerMs = (self.workerMs or 0) + (m.ms or 0)
  end
  if w.fatal and not self.workerDead then
    -- the thread died: build on this thread from now on (round 5's path)
    self.workerDead = tostring(w.fatal)
    self.worker = nil
  end
  return #got
end

-- round 6: start the worker (nil, why = stay on the main thread)
function S:useWorker()
  local okW, w, why = pcall(require("src.colosseum.plus.road.RoadWorker").new, self.seg)
  if okW and w then self.worker = w; return true end
  self.workerWhy = okW and why or tostring(w)
  return false
end

-- round 6: every chunk of the near ring (Chebyshev <= 1 around x, z) has a mesh
function S:nearReady(x, z)
  local fcx, fcz = math.floor(x / Terrain.CHUNK), math.floor(z / Terrain.CHUNK)
  for cz = fcz - 1, fcz + 1 do
    for cx = fcx - 1, fcx + 1 do
      if self:inside(cx, cz) and not self.meshes[key(cx, cz)] then return false end
    end
  end
  return true
end

function S:build(cx, cz, step)
  local t0 = love.timer.getTime()
  local g = self:grid(cx, cz)
  local bytes = Terrain.mesh(g, step)
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local mesh = CmdlMesh.fromBytes(bytes, require("src.colosseum.plus.road.TerrainTex").cache())
  pcall(require("src.colosseum.plus.road.RoadOffroad1").markNoCast, mesh) -- offroad3: cover / blend parts cast no shadow
  local k = key(cx, cz)
  if self.meshes[k] then pcall(self.meshes[k].release, self.meshes[k]) end
  self.meshes[k], self.lod[k] = mesh, step
  local ms = (love.timer.getTime() - t0) * 1000
  self.builds = self.builds + 1
  self.buildMs = self.buildMs + ms
  self.lastBuildMs = ms
  if ms > self.maxBuildMs then self.maxBuildMs = ms end
  return mesh
end

-- everything near the focus at once (behind a fade: entering the room / continue)
function S:warm(x, z)
  if self.worker then self:update(x, z, 0, 0, 0); return end -- round 6: the worker fills in behind the held fade
  self:update(x, z, 0, 0, 0)
  for _ = 1, 64 do
    if (self.pending or 0) == 0 then break end
    self:update(x, z, 0, 0, 4)
  end
end

function S:resident()
  local n, tris = 0, 0
  for _ in pairs(self.meshes) do n = n + 1 end
  return n
end

-- road4 (draw calls): a chunk wholly behind the camera or wholly outside its side planes is not drawn (the view
-- matrix of the scene pass; never in a pass with `noCull`, e.g. the shadow map's light view). RS.CULL_TAN: the half
-- view's tangent with margin (45-53 deg fov on a 16:9 view is ~0.9); RS.CULL_R: a chunk's bounding radius
RS.CULL = true
RS.CULL_TAN = 1.25
RS.CULL_R = 1700
local Terrain_CHUNK = Terrain.CHUNK
function RS.visible(view, cx, cz, y)
  local x, z = (cx + 0.5) * Terrain_CHUNK, (cz + 0.5) * Terrain_CHUNK
  local xc = view[1] * x + view[2] * y + view[3] * z + view[4]
  local zc = view[9] * x + view[10] * y + view[11] * z + view[12]
  local depth = -zc -- in front of the camera > 0
  if depth < -RS.CULL_R then return false end
  if math.abs(xc) - RS.CULL_R > math.max(0, depth) * RS.CULL_TAN then return false end
  return true
end

function S:draw(vp, opts)
  local calls = 0
  local view = RS.CULL and opts and opts.view and not opts.noCull and opts.view or nil
  local y = view and self.focusY or 0
  local culled = 0
  for k, m in pairs(self.meshes) do
    local cx, cz
    if view then cx, cz = k:match("^(-?%d+),(-?%d+)$") end
    if view and cx and not RS.visible(view, tonumber(cx), tonumber(cz), y) then culled = culled + 1
    else calls = calls + (m:draw(vp, opts) or 0) end
  end
  self.culled = culled
  return calls
end

function S:release()
  if self.worker then self.worker:quit(); self.worker = nil end
  for k, m in pairs(self.meshes) do pcall(m.release, m); self.meshes[k] = nil end
end

RS.Stream = S
return RS
