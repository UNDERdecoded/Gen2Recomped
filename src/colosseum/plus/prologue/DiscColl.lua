-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 18: WALKING IN A DISC ROOM THAT HAS NO COLLISION (the opening's own rooms S2_out_1 / S2_hallway_1 /
-- S2_snatchroom_1 / S2_bossroom_1 / S2_out_3 carry render geometry only: the game never lets Wes walk them).
--
-- The room's own cached model (.cmdl, the player's import - read at run time, nothing copied) gives its triangles; they
-- are sorted the way the field's collision (field/FieldCollision) sorts a .ccd: triangles facing up (ny >= 0.5) are
-- FLOORS (slot 1), steep ones are WALLS (slot 2); translucent materials (glass, light cones, glows) and faces above
-- `ceiling` (beams, lamps, the roof) are left out. A coarse XZ grid is the broad phase, as the .ccd parts' own grids.
-- The result is a FieldCollision object (its metatable): floorAt / pushWalls / triggers work unchanged.
-- Extra hand-placed blocks (`blocks = { { x0, z0, x1, z1, h } }`) close gaps the model leaves open (a door frame the
-- movie never walks through, the room's open edge): each becomes four wall quads.
-- Pure Lua + LuaJIT ffi (no love.* beyond what the caller passes: the decompressed model bytes).

local M = {}
M.CELL = 16
M.stats = { builds = 0, tris = 0, floors = 0, walls = 0 }

local ok, ffi = pcall(require, "ffi")

local function tri(ax, ay, az, bx, by, bz, cx, cy, cz, attr)
  local ux, uy, uz = bx - ax, by - ay, bz - az
  local vx, vy, vz = cx - ax, cy - ay, cz - az
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local l = math.sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-6 then return nil end
  nx, ny, nz = nx / l, ny / l, nz / l
  -- (a floor is read from above whichever way the model wound it: some of these cutscene rooms' floor plates are wound
  -- downward - drawn two-sided - and a walk over them needs them; faces above `ceiling` are cut before this)
  if ny < 0 and -ny >= 0.5 then nx, ny, nz = -nx, -ny, -nz end
  return { ax, ay, az, bx, by, bz, cx, cy, cz, nx = nx, ny = ny, nz = nz, attr = attr or 0xFF000000 }
end
M.tri = tri

-- the model's triangles (world space: the room models are static) -> list
function M.triangles(bytes, opts)
  opts = opts or {}
  assert(ok, "LuaJIT ffi needed")
  assert(bytes:sub(1, 4) == "CMDL", "not a CMDL model")
  local p = ffi.cast("const uint8_t*", bytes)
  local function u32(o) return ffi.cast("const uint32_t*", p + o)[0] end
  local function f32(o) return ffi.cast("const float*", p + o)[0] end
  local nv, ni, isz, nmat, stride = u32(0x08), u32(0x0C), u32(0x10), u32(0x14), u32(0x18)
  local vb, ib, mt = u32(0x3C), u32(0x40), u32(0x44)
  local version = u32(0x04)
  local msz = version >= 2 and 48 or 32
  local function idx(i) if isz == 2 then return ffi.cast("const uint16_t*", p + ib)[i] else return ffi.cast("const uint32_t*", p + ib)[i] end end
  local out = {}
  local ceiling = opts.ceiling
  for m = 0, nmat - 1 do
    local mo = mt + m * msz
    local first, count, flags = u32(mo), u32(mo + 4), u32(mo + 16)
    local translucent = flags % 2 == 1
    -- `translucentFloors`: a see-through FLOOR (the halls' grates: alpha-cut mesh over a shallow trench) still carries
    -- Wes - only its flat faces are kept, never its glows' cones or the glass
    local flatOnly = translucent and opts.translucentFloors and not opts.keepTranslucent
    if not translucent or opts.keepTranslucent or flatOnly then
      for t = first, first + count - 3, 3 do
        local a, b, c = idx(t), idx(t + 1), idx(t + 2)
        if a < nv and b < nv and c < nv then
          local ao, bo, co = vb + a * stride, vb + b * stride, vb + c * stride
          local ax, ay, az = f32(ao), f32(ao + 4), f32(ao + 8)
          local bx, by, bz = f32(bo), f32(bo + 4), f32(bo + 8)
          local cx, cy, cz = f32(co), f32(co + 4), f32(co + 8)
          local clip = opts.clip
          local out1 = clip and (math.max(ax, bx, cx) < clip[1] or math.min(ax, bx, cx) > clip[3] or math.max(az, bz, cz) < clip[2] or math.min(az, bz, cz) > clip[4])
          if not (ceiling and math.min(ay, by, cy) > ceiling) and not out1 then
            local T = tri(ax, ay, az, bx, by, bz, cx, cy, cz)
            if T and flatOnly and (T.ny < 0.95 or math.max(ay, by, cy) > (opts.translucentFloors == true and 2 or opts.translucentFloors)) then T = nil end
            if T then out[#out + 1] = T end
          end
        end
      end
    end
  end
  return out
end

-- a part with an XZ grid (the FieldCollision part layout)
local function part(tris, cell, clip)
  local P = { tris = tris, count = #tris, dx = 0, dy = 0, dz = 0 }
  if #tris == 0 then return P end
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, t in ipairs(tris) do
    for v = 0, 2 do local x, z = t[v * 3 + 1], t[v * 3 + 3]; x0, z0, x1, z1 = math.min(x0, x), math.min(z0, z), math.max(x1, x), math.max(z1, z) end
  end
  -- (a terrain room: the grid only over the walked `clip` rectangle; the far terrain's huge triangles reach into it)
  if clip then x0, z0, x1, z1 = math.max(x0, clip[1]), math.max(z0, clip[2]), math.min(x1, clip[3]), math.min(z1, clip[4]) end
  local w, d = math.max(1, math.ceil((x1 - x0) / cell) + 1), math.max(1, math.ceil((z1 - z0) / cell) + 1)
  local cells = {}
  for i, t in ipairs(tris) do
    local tx0, tz0 = math.min(t[1], t[4], t[7]), math.min(t[3], t[6], t[9])
    local tx1, tz1 = math.max(t[1], t[4], t[7]), math.max(t[3], t[6], t[9])
    for cz = math.max(0, math.floor((tz0 - z0) / cell)), math.min(d - 1, math.floor((tz1 - z0) / cell)) do
      for cx = math.max(0, math.floor((tx0 - x0) / cell)), math.min(w - 1, math.floor((tx1 - x0) / cell)) do
        local c = cz * w + cx
        local l = cells[c]; if not l then l = {}; cells[c] = l end
        l[#l + 1] = i
      end
    end
  end
  P.grid = { w = w, d = d, cw = cell, cd = cell, ox = x0, oz = z0, cells = cells }
  return P
end

-- blocks -> wall quads (two triangles a side)
function M.blockTris(blocks, y0)
  local out = {}
  for _, b in ipairs(blocks or {}) do
    local x0, z0, x1, z1, h = b[1], b[2], b[3], b[4], b[5] or 40
    local ya, yb = (b.y or y0 or 0) - 2, (b.y or y0 or 0) + h
    for _, s in ipairs({ { x0, z0, x1, z0 }, { x1, z0, x1, z1 }, { x1, z1, x0, z1 }, { x0, z1, x0, z0 } }) do
      local A = tri(s[1], ya, s[2], s[3], ya, s[4], s[3], yb, s[4]); if A then out[#out + 1] = A end
      local B = tri(s[1], ya, s[2], s[3], yb, s[4], s[1], yb, s[2]); if B then out[#out + 1] = B end
    end
  end
  return out
end

-- ---- NOT BLOWN UP: the damage layer left out of a room model ---------------------------------------------------
-- The opening's "_1" rooms are the hideout before the explosion, but two of them already carry loose wreckage (the
-- hallway's crumpled wall plate and bent pipes, the machine room's rubble chips). Those pieces are separate islands of
-- triangles in the room's own model. `hide` = { boxes = { { x0, y0, z0, x1, y1, z1 } }, rubble = { maxH, maxSize, maxN,
-- yLo, yHi } } -> a copy of the model bytes whose hidden triangles are collapsed (all three corners on one vertex: drawn
-- as nothing, and no collision is built from them). A box takes every triangle with all three corners inside it except
-- the flat floor at its bottom; `rubble` takes every small island (height <= maxH, width <= maxSize, at most maxN
-- triangles) whose lowest point lies between yLo and yHi (on the floor). Nothing is added: only the disc's own pieces go.
M.hideStats = { calls = 0, hidden = 0 }
function M.hide(bytes, h)
  assert(ok, "LuaJIT ffi needed")
  if type(bytes) ~= "string" or bytes:sub(1, 4) ~= "CMDL" or type(h) ~= "table" then return bytes, 0 end
  local n = #bytes
  local buf = ffi.new("uint8_t[?]", n)
  ffi.copy(buf, bytes, n)
  local function u32(o) return ffi.cast("const uint32_t*", buf + o)[0] end
  local function f32(o) return ffi.cast("const float*", buf + o)[0] end
  local nv, ni, isz, nmat, stride = u32(0x08), u32(0x0C), u32(0x10), u32(0x14), u32(0x18)
  local vb, ib = u32(0x3C), u32(0x40)
  local i16 = ffi.cast("uint16_t*", buf + ib)
  local i32 = ffi.cast("uint32_t*", buf + ib)
  local function idx(i) if isz == 2 then return i16[i] else return i32[i] end end
  local function setIdx(i, v) if isz == 2 then i16[i] = v else i32[i] = v end end
  local function P(v) local o = vb + v * stride; return f32(o), f32(o + 4), f32(o + 8) end
  local kill = {}
  -- boxes
  for _, b in ipairs(h.boxes or {}) do
    local function inside(x, y, z) return x >= b[1] and x <= b[4] and y >= b[2] and y <= b[5] and z >= b[3] and z <= b[6] end
    for t = 0, ni - 3, 3 do
      local a, bb, c = idx(t), idx(t + 1), idx(t + 2)
      if a < nv and bb < nv and c < nv then
        local ax, ay, az = P(a); local bx, by, bz = P(bb); local cx, cy, cz = P(c)
        if inside(ax, ay, az) and inside(bx, by, bz) and inside(cx, cy, cz) then
          local floor = math.max(ay, by, cy) <= b[2] + 1 and math.abs(ay - by) < 0.2 and math.abs(by - cy) < 0.2
          if not floor then kill[t] = true end
        end
      end
    end
  end
  -- rubble islands (vertices joined by position)
  local r = h.rubble
  if r then
    local par = {}
    local function find(a) while par[a] ~= a do par[a] = par[par[a]]; a = par[a] end; return a end
    local seen = {}
    for v = 0, nv - 1 do
      par[v] = v
      local x, y, z = P(v)
      local k = ("%.1f,%.1f,%.1f"):format(x, y, z)
      local w = seen[k]
      if w then local ra, rb = find(v), find(w); if ra ~= rb then par[ra] = rb end else seen[k] = v end
    end
    for t = 0, ni - 3, 3 do
      local a, bb, c = idx(t), idx(t + 1), idx(t + 2)
      if a < nv and bb < nv and c < nv then
        local ra, rb, rc = find(a), find(bb), find(c)
        if ra ~= rb then par[ra] = rb end
        rc = find(c); rb = find(bb); if rc ~= rb then par[rc] = rb end
      end
    end
    local isl = {}
    for t = 0, ni - 3, 3 do
      local a = idx(t)
      if a < nv then
        local k = find(a)
        local I = isl[k]; if not I then I = { n = 0, tris = {}, lo = { math.huge, math.huge, math.huge }, hi = { -math.huge, -math.huge, -math.huge } }; isl[k] = I end
        I.n = I.n + 1; I.tris[#I.tris + 1] = t
        for j = 0, 2 do
          local x, y, z = P(idx(t + j))
          local q = { x, y, z }
          for e = 1, 3 do if q[e] < I.lo[e] then I.lo[e] = q[e] end; if q[e] > I.hi[e] then I.hi[e] = q[e] end end
        end
      end
    end
    for _, I in pairs(isl) do
      local hgt = I.hi[2] - I.lo[2]
      local wid = math.max(I.hi[1] - I.lo[1], I.hi[3] - I.lo[3])
      if I.n <= (r.maxN or 12) and hgt <= (r.maxH or 3) and wid <= (r.maxSize or 8) and I.lo[2] >= (r.yLo or -1) and I.lo[2] <= (r.yHi or 1) then
        for _, t in ipairs(I.tris) do kill[t] = true end
      end
    end
  end
  local count = 0
  for t in pairs(kill) do local a = idx(t); setIdx(t + 1, a); setIdx(t + 2, a); count = count + 1 end
  M.hideStats.calls = M.hideStats.calls + 1
  M.hideStats.hidden = M.hideStats.hidden + count
  M.hideStats.last = count
  return ffi.string(buf, n), count
end

-- bytes: the decompressed .cmdl; opts = { ceiling, blocks, floors = extra floor tris, cell, clip = { x0, z0, x1, z1 } (a
-- terrain room: only the walked rectangle) } -> FieldCollision object
function M.build(bytes, opts)
  opts = opts or {}
  local FC = require("src.colosseum.field.FieldCollision")
  local all = M.triangles(bytes, opts)
  local floors, walls = {}, {}
  local step = opts.step or 6.5
  local risers = 0
  for _, t in ipairs(all) do
    if t.ny >= FC.MIN_FLOOR_NY then floors[#floors + 1] = t
    elseif math.abs(t.ny) < 0.9 then
      -- a stair's riser (or a kerb, a grate's lip) is no wall: the floor above it is within a step (the .ccd parts
      -- the game walks have ramps there; these render rooms have the steps' faces)
      if math.max(t[2], t[5], t[8]) - math.min(t[2], t[5], t[8]) < step then risers = risers + 1
      else walls[#walls + 1] = t end
    end
  end
  M.stats.risers = risers
  for _, t in ipairs(M.blockTris(opts.blocks, opts.y0)) do walls[#walls + 1] = t end
  for _, t in ipairs(opts.floors or {}) do floors[#floors + 1] = t end
  if opts.flight then -- cpstair1: our own stairs in the room (prologue/P1Stairs: a ramp over the treads, a wall on the open side)
    local sf, sw = require("src.colosseum.plus.prologue.P1Stairs").coll(opts.flight, tri)
    for _, t in ipairs(sf) do floors[#floors + 1] = t end
    for _, t in ipairs(sw) do walls[#walls + 1] = t end
  end
  local cell = opts.cell or M.CELL
  local self = setmetatable({ slots = { { part(floors, cell, opts.clip) }, { part(walls, cell, opts.clip) }, {}, {}, {} }, stamp = {}, stampN = 0,
    decoded = { objects = {} }, discColl = true }, FC)
  local inf = math.huge
  local lo, hi = { inf, inf, inf }, { -inf, -inf, -inf }
  for _, t in ipairs(floors) do
    for v = 0, 2 do for a = 1, 3 do local x = t[v * 3 + a]; if x < lo[a] then lo[a] = x end; if x > hi[a] then hi[a] = x end end end
  end
  if opts.clip then lo[1], lo[3], hi[1], hi[3] = math.max(lo[1], opts.clip[1]), math.max(lo[3], opts.clip[2]), math.min(hi[1], opts.clip[3]), math.min(hi[3], opts.clip[4]) end
  self.floorMin, self.floorMax = lo, hi
  M.stats.builds = M.stats.builds + 1
  M.stats.tris, M.stats.floors, M.stats.walls = #all, #floors, #walls
  return self
end

return M
