-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS CHUNKED BATCHING (BUILD round 1, COLOSSEUM_PLUS.md 43.10; the performance base for thousands of pieces).
-- A base's STATIC pieces (no machine, no power, no tint, not the ghost) are grouped by CHUNK (CELL u squares of road units);
-- a chunk with at least MIN members is baked into ONE mesh per material (road/RoadMerge.bakeMulti: the same cross-model bake
-- the roads' kit buildings use) and its actors are marked `merged` (RoadPatch.draw3d skips them); placing or picking up a
-- piece marks only ITS chunk DIRTY, and a dirty chunk is re-baked (at most REBAKE_PER_FRAME a frame). Draw = one call per
-- material per chunk, culled by the chunk's box and reach. Pure bookkeeping (M.key / M.plan) is tested; the bake runs in
-- the field.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.ON = true
M.CELL = 64
M.MIN = 3
M.REBAKE_PER_FRAME = 1
M.FAR = 2600
M.stats = { chunks = 0, baked = 0, rebakes = 0, members = 0, calls = 0, errors = 0 }
M.chunks = {}  -- [key] = { key, members = { actor }, obj, box, dirty }
M.dirty = {}

local floor = math.floor

function M.key(x, z) return floor(x / M.CELL) * 65536 + floor(z / M.CELL) end

-- a piece may be batched: static and drawn plain
function M.static(rec)
  local bd = rec.bd
  if not bd or bd.machine or D.POWER.use[bd.id] or rec.p.col or rec.p.mat then return false end
  if rec.cut or (rec.p.dy and rec.p.dy < -1) then return false end -- build3: a cutaway storey / a basement piece (the X-ray draws it) stays its own actor
  return rec.actor ~= nil
end

-- pure: the chunk plan of a list of recs -> { [key] = { recs } }
function M.plan(recs)
  local out = {}
  for _, rec in pairs(recs) do
    if M.static(rec) then
      local k = M.key(rec.p.x, rec.p.z)
      out[k] = out[k] or {}
      out[k][#out[k] + 1] = rec
    end
  end
  return out
end

local function release(c)
  if c.obj and c.obj.mesh then pcall(c.obj.mesh.release, c.obj.mesh); c.obj.mesh = nil end
  for _, a in ipairs(c.members or {}) do a.merged = nil end
  c.obj, c.members = nil, {}
end

function M.reset()
  for _, c in pairs(M.chunks) do release(c) end
  M.chunks, M.dirty = {}, {}
end

function M.markAll(recs) for k in pairs(M.plan(recs)) do M.dirty[k] = true end end
function M.markAt(x, z) M.dirty[M.key(x, z)] = true end

-- re-bake dirty chunks (field side)
function M.update(recs)
  if not M.ON then return end
  local n = 0
  local plan
  for k in pairs(M.dirty) do
    if n >= M.REBAKE_PER_FRAME then break end
    plan = plan or M.plan(recs)
    M.dirty[k] = nil
    n = n + 1
    local c = M.chunks[k]
    if c then release(c) end
    local list = plan[k] or {}
    if #list >= M.MIN then
      local members = {}
      for _, rec in ipairs(list) do members[#members + 1] = rec.actor end
      local okB, obj, box = pcall(function() return require("src.colosseum.plus.road.RoadMerge").bakeMulti(members) end)
      if okB and obj then
        c = { key = k, members = members, obj = obj, box = box, m = members[1].m }
        for _, a in ipairs(members) do a.merged = true end
        M.chunks[k] = c
        M.stats.rebakes = M.stats.rebakes + 1
      else
        M.stats.errors = M.stats.errors + 1
        M.lastError = tostring(obj)
        M.chunks[k] = nil
      end
    else
      M.chunks[k] = nil
    end
  end
  local nc, nm = 0, 0
  for _, c in pairs(M.chunks) do nc = nc + 1; nm = nm + #c.members end
  M.stats.chunks, M.stats.members = nc, nm
end

function M.draw(f, vp, view, opts)
  local c0 = f.camTarget or { 0, 0, 0 }
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view = view
  o.noSort = true
  local calls = 0
  for _, c in pairs(M.chunks) do
    local b = c.box
    if c.obj and b then
      local dx = math.max(b[1] - c0[1], 0, c0[1] - b[4])
      local dz = math.max(b[3] - c0[3], 0, c0[3] - b[6])
      if dx * dx + dz * dz <= M.FAR * M.FAR then
        for _, p in ipairs(c.obj.parts) do local s = p.src; if s then p.diffuseLit, p.diffuse, p.image = s.diffuseLit, s.diffuse, s.image end end
        o.lights = c.m and c.m.rec and c.m.rec.lights
        calls = calls + (c.obj:draw(vp, o) or 0)
      end
    end
  end
  M.stats.calls = calls
  return calls
end

return M
