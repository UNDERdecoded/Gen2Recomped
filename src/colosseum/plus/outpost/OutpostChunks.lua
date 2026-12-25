-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS CHUNKED BATCHING (BUILD round 1, COLOSSEUM_PLUS.md 43.10; rebuilt for THOUSANDS of pieces in BUILD round 4,
-- 43.31). A base's STATIC pieces (no machine, no power, not mirrored, not cut away, not below ground) are grouped into
-- BATCHES and each batch is baked into ONE mesh per material (road/RoadMerge.bakeMulti, the roads' cross-model bake) drawn as
-- one call per material:
--   * a batch = (CELL u square of road units, STOREY band, LOD class, tint) - so a storey that is cut away, a tinted wall or
--     a far-away chair never forces the rest of its cell to re-bake or to draw;
--   * at most `maxMembers` pieces a batch (a large cell splits into several), so one re-bake stays a few milliseconds;
--   * placing / picking up a piece marks only its CELL dirty; dirty cells re-bake within a TIME BUDGET a frame (`bakeMs`;
--     always at least one), and a cell's old batches keep drawing until its new ones are ready (no hole, no pop);
--   * DRAW: each batch culled by the view FRUSTUM (its box) and by its LOD class's distance (main pieces to `far`, small ones
--     to `smallFar`, furniture / fittings to `detailFar`); a TINT batch draws with its colour.
-- The budgets (desktop / phone) are OutpostData4.BUDGETS, picked by outpost/OutpostPerf. The planning (M.plan) is pure and
-- tested; the bake and draw run in the field.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.ON = true
M.CELL = 64
M.MIN = 3
M.BAND = 28
M.REBAKE_PER_FRAME = 1 -- (round 1's rule; round 4 bakes by time: budget.bakeMs)
M.FAR = 2600
M.stats = { chunks = 0, baked = 0, rebakes = 0, members = 0, calls = 0, errors = 0, batches = 0, culled = 0, lodSkip = 0, bakeMs = 0, bakeMsMax = 0, frameBakes = 0 }
M.chunks = {}  -- [cell key] = { key, batches = { { key, members = { actor }, obj, box, tint, cls } } }
M.dirty = {}

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
local function now() if love and love.timer then return love.timer.getTime() end return os.clock() end

function M.budget()
  local okP, P = pcall(require, "src.colosseum.plus.outpost.OutpostPerf")
  return (okP and P.budget()) or (D.BUDGETS and D.BUDGETS.desktop) or { cell = 64, band = 1, maxMembers = 96, bakeMs = 4, far = 2600, smallFar = 1100, detailFar = 700, cull = true }
end

function M.key(x, z) return floor(x / M.CELL) * 65536 + floor(z / M.CELL) end

-- a piece may be batched: static and drawn plain (a tint / material is batched by its colour)
function M.static(rec)
  local bd = rec.bd
  if not bd or bd.machine or D.POWER.use[bd.id] then return false end
  if rec.cut or (rec.p.dy and rec.p.dy < -1) then return false end -- build3: a cutaway storey / a basement piece (the X-ray draws it) stays its own actor
  if rec.pocket14 or rec.in14 then return false end -- build14: (in14 = near Wes indoors: outpost/OutpostIndoor14 cuts it on its own) a room's furniture draws only inside its room (outpost/OutpostDoor14)
  if rec.p.mx then return false end -- build4: a mirrored piece draws with its faces turned (its own actor)
  return rec.actor ~= nil
end

local function tintKey(rec)
  local r, g, b = D.tintOf(rec.p)
  if not r then return "", nil end
  return ("%.3f,%.3f,%.3f"):format(r, g, b), { r, g, b }
end

-- pure (round 1's shape): the static recs by cell -> { [cell key] = { recs } }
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

-- pure: the BATCHES of a list of recs -> { [cell key] = { { key, recs, tint, cls, band } } } (a cell's batches by key)
function M.batches(recs, budget)
  budget = budget or M.budget()
  local cells = {}
  for _, rec in pairs(recs) do
    if M.static(rec) then
      local ck = M.key(rec.p.x, rec.p.z)
      local band = budget.band and floor((rec.p.dy or 0) / M.BAND) or 0
      local tk, tint = tintKey(rec)
      local cls = D.lodClass and D.lodClass(rec.bd.id) or "main"
      local gk = band .. "|" .. cls .. "|" .. tk
      local c = cells[ck]
      if not c then c = { groups = {}, order = {} }; cells[ck] = c end
      local g = c.groups[gk]
      if not g then g = { key = gk, recs = {}, tint = tint, cls = cls, band = band }; c.groups[gk] = g; c.order[#c.order + 1] = gk end
      g.recs[#g.recs + 1] = rec
    end
  end
  local out = {}
  local cap = max(4, budget.maxMembers or 96)
  for ck, c in pairs(cells) do
    table.sort(c.order)
    local list = {}
    for _, gk in ipairs(c.order) do
      local g = c.groups[gk]
      table.sort(g.recs, function(a, b) return (a.p.n or 0) < (b.p.n or 0) end)
      -- split by members AND by vertices (a bake's cost is its vertices: heavy pieces make smaller batches)
      local maxV = budget.maxVerts or 30000
      local s, sub, verts = 0, nil, 0
      for _, rec in ipairs(g.recs) do
        local m = rec.actor and rec.actor.m and rec.actor.m.mesh
        local v = (type(m) == "table" and tonumber(m.vertices)) or 200
        if not sub or #sub.recs >= cap or (verts + v > maxV and #sub.recs > 0) then
          s = s + 1
          sub = { key = gk .. "#" .. s, recs = {}, tint = g.tint, cls = g.cls, band = g.band }
          list[#list + 1] = sub
          verts = 0
        end
        sub.recs[#sub.recs + 1] = rec
        verts = verts + v
      end
    end
    out[ck] = list
  end
  return out
end

local function releaseObj(b) if b and b.obj and b.obj.mesh then pcall(b.obj.mesh.release, b.obj.mesh); b.obj.mesh = nil end end
local function release(c)
  for _, b in ipairs(c.batches or {}) do
    releaseObj(b)
    for _, a in ipairs(b.members or {}) do a.merged = nil end
  end
  c.batches = {}
end

function M.reset()
  for _, c in pairs(M.chunks) do release(c) end
  if M.pending then for _, b in ipairs(M.pending.fresh.batches) do releaseObj(b) end end -- build5
  M.chunks, M.dirty, M.pending, M._plan = {}, {}, nil, nil
end

function M.markAll(recs) for k in pairs(M.plan(recs)) do M.dirty[k] = true end; M._plan = nil; M.pending = nil end
function M.markAt(x, z) local k = M.key(x, z); M.dirty[k] = true; M._plan = nil; if M.pending and M.pending.k == k then for _, b in ipairs(M.pending.fresh.batches) do releaseObj(b) end; M.pending = nil end end -- build5: the cached plan / a half-baked cell start again

-- re-bake dirty cells within the frame's time budget (field side); budgetMs overrides the device budget
-- build5 (build4 leftover "heavy bake > 20 ms spikes"): a cell bakes ONE BATCH AT A TIME across frames (its old batches draw
-- until the last new one is ready), so one heavy cell no longer costs a whole frame; the plan (M.batches over every piece) is
-- kept between frames until a piece changes (markAt / markAll), not rebuilt each frame of a dirty wave.
function M.update(recs, budgetMs)
  if not M.ON or (not next(M.dirty) and not M.pending) then M.stats.frameBakes = 0; return end
  local B = M.budget()
  M.CELL = B.cell or M.CELL
  local limit = budgetMs or B.bakeMs or 4
  local t0 = now()
  local n = 0
  local function over() return (now() - t0) * 1000 >= limit end
  while true do
    local P = M.pending
    if not P then
      local k = next(M.dirty)
      if not k or (n > 0 and over()) then break end
      if not M._plan or M._planRecs ~= recs then M._plan, M._planRecs = M.batches(recs, B), recs end
      M.dirty[k] = nil
      P = { k = k, list = M._plan[k] or {}, i = 1, fresh = { key = k, batches = {} }, ms = 0 }
      M.pending = P
      n = n + 1
    end
    local k, fresh = P.k, P.fresh
    while P.i <= #P.list do
      if P.i > 1 and over() then break end
      local sub = P.list[P.i]
      P.i = P.i + 1
      local tb = now()
      if #sub.recs >= M.MIN then
        local members = {}
        for _, rec in ipairs(sub.recs) do members[#members + 1] = rec.actor end
        local okB, obj, box = pcall(function() return require("src.colosseum.plus.road.RoadMerge").bakeMulti(members) end)
        if okB and obj then
          fresh.batches[#fresh.batches + 1] = { key = sub.key, members = members, obj = obj, box = box, m = members[1].m, tint = sub.tint, cls = sub.cls }
          M.stats.rebakes = M.stats.rebakes + 1
        else
          M.stats.errors = M.stats.errors + 1
          M.lastError = tostring(obj)
        end
      end
      local ms1 = (now() - tb) * 1000
      P.ms = P.ms + ms1
      M.stats.batchMsMax = max(M.stats.batchMsMax or 0, ms1)
    end
    if P.i <= #P.list then break end -- (the rest of this cell next frame)
    -- the old batches go only now (they drew until the new ones were ready)
    local old = M.chunks[k]
    if old then release(old) end
    for _, b in ipairs(fresh.batches) do for _, a in ipairs(b.members) do a.merged = true end end
    M.chunks[k] = (#fresh.batches > 0) and fresh or nil
    M.pending = nil
    M.stats.bakeMs = P.ms
    M.stats.bakeMsMax = max(M.stats.bakeMsMax, P.ms)
    if over() then break end
  end
  M.stats.frameBakes = n
  local nc, nm, nb = 0, 0, 0
  for _, c in pairs(M.chunks) do nc = nc + 1; for _, b in ipairs(c.batches) do nb = nb + 1; nm = nm + #b.members end end
  M.stats.chunks, M.stats.members, M.stats.batches = nc, nm, nb
end

-- the view frustum's planes from a row-major view-projection (clip = vp * v): { a, b, c, d } with a x + b y + c z + d >= 0 inside
function M.planes(vp)
  local r1 = { vp[1], vp[2], vp[3], vp[4] }
  local r2 = { vp[5], vp[6], vp[7], vp[8] }
  local r3 = { vp[9], vp[10], vp[11], vp[12] }
  local r4 = { vp[13], vp[14], vp[15], vp[16] }
  local out = {}
  for _, s in ipairs({ { r1, 1 }, { r1, -1 }, { r2, 1 }, { r2, -1 }, { r3, 1 }, { r3, -1 } }) do
    local r, k = s[1], s[2]
    out[#out + 1] = { r4[1] + k * r[1], r4[2] + k * r[2], r4[3] + k * r[3], r4[4] + k * r[4] }
  end
  return out
end
-- is the box { x0, y0, z0, x1, y1, z1 } outside a plane?
function M.boxOut(P, b)
  for _, p in ipairs(P) do
    local x = p[1] >= 0 and b[4] or b[1]
    local y = p[2] >= 0 and b[5] or b[2]
    local z = p[3] >= 0 and b[6] or b[3]
    if p[1] * x + p[2] * y + p[3] * z + p[4] < 0 then return true end
  end
  return false
end
-- the eye from a row-major view matrix (rotation R, translation t: eye = -R^T t)
function M.eyeOf(view)
  if not view then return nil end
  local tx, ty, tz = view[4], view[8], view[12]
  return -(view[1] * tx + view[5] * ty + view[9] * tz), -(view[2] * tx + view[6] * ty + view[10] * tz), -(view[3] * tx + view[7] * ty + view[11] * tz)
end

function M.farOf(B, cls)
  if cls == "detail" then return B.detailFar or 700 elseif cls == "small" then return B.smallFar or 1100 end
  return B.far or M.FAR
end

function M.draw(f, vp, view, opts)
  local B = M.budget()
  local ex, ey, ez = M.eyeOf(view)
  if not ex then local c0 = f.camTarget or { 0, 0, 0 }; ex, ey, ez = c0[1], c0[2], c0[3] end
  local P = (B.cull ~= false) and M.planes(vp) or nil
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view = view
  o.noSort = true
  local calls, culled, lodSkip = 0, 0, 0
  local G = love.graphics
  for _, c in pairs(M.chunks) do
    for _, bt in ipairs(c.batches) do
      local b = bt.box
      if bt.obj and b then
        local dx = max(b[1] - ex, 0, ex - b[4])
        local dy = max(b[2] - ey, 0, ey - b[5])
        local dz = max(b[3] - ez, 0, ez - b[6])
        local far = M.farOf(B, bt.cls)
        if dx * dx + dy * dy + dz * dz > far * far then lodSkip = lodSkip + 1
        elseif P and M.boxOut(P, b) then culled = culled + 1
        else
          for _, p in ipairs(bt.obj.parts) do local s = p.src; if s then p.diffuseLit, p.diffuse, p.image = s.diffuseLit, s.diffuse, s.image end end
          o.lights = bt.m and bt.m.rec and bt.m.rec.lights
          if bt.tint then G.setColor(bt.tint[1], bt.tint[2], bt.tint[3], 1) end
          local okD, nC = pcall(bt.obj.draw, bt.obj, vp, o)
          if bt.tint then G.setColor(1, 1, 1, 1) end
          calls = calls + ((okD and nC) or 0)
        end
      end
    end
  end
  M.stats.calls, M.stats.culled, M.stats.lodSkip = calls, culled, lodSkip
  return calls
end

return M
