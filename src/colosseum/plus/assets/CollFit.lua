-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A PLACED MODEL IS SOLID WHERE YOU SEE IT (tag "-- collfit1"; user 2026-12-30: "many rocks, and 3d models are still walkable
-- through ... ensure the collision matches the border of them ... if resized their collisions need to move with their new size").
--
-- A piece with no typed shape had ONE circle, 0.85 of its NARROW half: the ends of a long rock, a fence, a pair of barrels were
-- open. Now its outline is read from the model it is drawn with (disc cut or our own, at the size it is drawn): the cells its
-- triangles fill between LO and HI over the ground, holes closed, covered with a few circles that never stand out of it.
--   * run time only, once per model and size; nothing of the disc is kept in a file
--   * trees, bushes and grass keep their trunk; a typed box stays (assets/TrueColl holds the measured ones)
--   * a natural rock that was placed `solid = false` is solid from BIG_H x BIG_W on
--   * M.OPEN: the places that must stay as they were: solid there, the piece would shut off a person, a find, a trigger or a big
--     piece of ground (2026-12-30: every room walked before / after in the real game)
-- M.ON = false: everything as it was.

local M = { ON = true, LO = 1.5, HI = 13, SLACK = 1.5, MAX = 48, BIG_H = 6, BIG_W = 9 }
M.stats = { fitted = 0, circles = 0, ms = 0, none = 0, raised = 0 }
M.OPEN = {
  ["D2_out"] = { e12_arch = true, i5_arch = true },
  ["plus:e13_flats"] = { e13_bones = true, e13_isle3 = true },
  ["plus:e14_flats"] = true, -- (its glass spires stand so close that the ways between them would shut)
  ["plus:e6_camp"] = { e6_trio = true },
  ["plus:e8_basin"] = { frag18 = true, met1 = true, met3 = true, rim26 = true, rim27 = true, rim28 = true, rim43 = true, rim44 = true },
  ["plus:es_steppe"] = { d19_149 = true },
  ["plus:gym1_hall"] = { boulder_b = true },
  ["plus:i9_galleries"] = { gl_spire = true },
  ["plus:i9_press"] = { pr_crys1 = true },
  ["plus:league_plaza"] = { lp_hoodoo1 = true },
  ["plus:lq04_glass"] = { g_spire_2 = true },
  ["plus:r3_hollow"] = { r3_hollow_d2 = true },
  ["plus:rl_mirrorlake"] = { rm_stone = true },
  ["plus:salv_climb"] = { cl_rock1b = true },
  ["plus:salv_narrows"] = { na_xtal2 = true, na_xtal5 = true },
  ["plus:salv_trench"] = { tr_fork_plates = true },
  ["plus:sq56_wash"] = { sq56_d13 = true, sq56_pil16 = true },
}

local floor, ceil, min, max, abs, sqrt = math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt

local GREEN = { "tree", "palm", "pine", "bush", "fern", "shrub", "grass", "leaf", "leaves", "flower", "reed", "kelp", "weed", "vine", "scrub", "foliage", "canopy", "trunk", "stump", "sapling", "cypress" }
local ROCK = { "rock", "boulder", "hoodoo", "crag_spur", "mesa_spur", "crystal", "spire", "spine", "standing_stone", "stone_peak", "springstone", "fulgurite", "meteor", "thunderspike", "%.bones$", "%.perch", "coast_cliff", "climb_face", "basalt" }
local function any(ref, list) for _, p in ipairs(list) do if ref:find(p) then return true end end return false end
function M.green(ref) return any(ref, GREEN) end
function M.rock(ref) return type(ref) == "string" and any(ref, ROCK) and not any(ref, GREEN) end

-- towercoll1 (user: "the sandstone tower doesn't have collision ... for some of the new objects"): our own pieces whose typed shape
-- is one small circle in the middle of a long slab (the ribs: 70 u wide, solid over 28) or that got rubble beside them when they were
-- remade (the broken column). Their own outline in the rooms named; elsewhere (roads, old ruins) the typed shape stays.
M.ALSO = { "^fossil1%.fossil_", "^original3%.ruin_column$" }
M.ALSO_ROOMS = { "^plus:st_f%d$", "^plus:fossil_lab$" }
function M.also(ref) return type(ref) == "string" and any(ref, M.ALSO) end
function M.alsoHere(room) return type(room) == "string" and any(room, M.ALSO_ROOMS) end

-- does the piece get its outline? (coll = the catalog's shape)
function M.wants(ref, coll)
  if M.also(ref) then return true end
  if type(ref) ~= "string" or M.green(ref) then return false end
  if coll == nil or coll == "auto" then return true end
  if type(coll) == "table" and coll[1] == "box" and not coll.w and M.rock(ref) then return true end -- roadsolid2: a big rock whose box is its cut's own (a road made one small circle of it; a room keeps the box: M.prop)
  return type(coll) == "table" and coll[1] == "cyl" and M.rock(ref)
end

-- pure: tri(k) -> 9 numbers, n triangles -> the plan's cells with the heights the surface has over each (lowest, highest)
function M.cells(tri, n, bmin, bmax)
  local w, d = bmax[1] - bmin[1], bmax[3] - bmin[3]
  local C = max(1, max(w, d) / 48)
  local x0, z0 = bmin[1] - C * 1.5, bmin[3] - C * 1.5
  local nx, nz = ceil((bmax[1] - x0) / C) + 2, ceil((bmax[3] - z0) / C) + 2
  local g = { lo = {}, hi = {}, C = C, nx = nx, nz = nz, x0 = x0, z0 = z0, base = max(0, bmin[2]) }
  local L, H = g.lo, g.hi
  for t = 1, n do
    local ax, ay, az, bx, by, bz, cx, cy, cz = tri(t)
    do
      local far = max(abs(ax - bx), abs(ax - cx), abs(bx - cx), abs(az - bz), abs(az - cz), abs(bz - cz), (max(ay, by, cy) - min(ay, by, cy)) * 0.5)
      local s = min(90, ceil(far / (C * 0.7)) + 1)
      for i = 0, s do
        local u = i / s
        for j = 0, s - i do
          local v = j / s
          local y = ay + u * (by - ay) + v * (cy - ay)
          local k = floor((az + u * (bz - az) + v * (cz - az) - z0) / C) * nx + floor((ax + u * (bx - ax) + v * (cx - ax) - x0) / C)
          if not L[k] or y < L[k] then L[k] = y end
          if not H[k] or y > H[k] then H[k] = y end
        end
      end
    end
  end
  return g
end

-- pure: the cells filled between LO and HI over the ground (at: the ground's height in the model, nil = its foot) ->
-- { { x, z, r }, ... } (nil: nothing at body height)
function M.circles(s, at)
  local C, nx, nz, x0, z0 = s.C, s.nx, s.nz, s.x0, s.z0
  local lo, hi = (at or s.base) + M.LO, (at or s.base) + M.HI
  local g = {}
  for k, h in pairs(s.hi) do if h >= lo and s.lo[k] <= hi then g[k] = true end end
  if not next(g) then return nil end
  -- closed inside: what the outside cannot reach
  local out, q, h = { [0] = true }, { 0 }, 1
  while q[h] do
    local k = q[h]; h = h + 1
    local x, z = k % nx, floor(k / nx)
    if x > 0 and not out[k - 1] and not g[k - 1] then out[k - 1] = true; q[#q + 1] = k - 1 end
    if x < nx - 1 and not out[k + 1] and not g[k + 1] then out[k + 1] = true; q[#q + 1] = k + 1 end
    if z > 0 and not out[k - nx] and not g[k - nx] then out[k - nx] = true; q[#q + 1] = k - nx end
    if z < nz - 1 and not out[k + nx] and not g[k + nx] then out[k + nx] = true; q[#q + 1] = k + nx end
  end
  -- distance to the outside, in cells (two passes, 1 / 1.41)
  local D = {}
  for k = 0, nx * nz - 1 do D[k] = out[k] and 0 or 1e9 end
  local D2 = sqrt(2)
  for z = 1, nz - 1 do for x = 1, nx - 2 do local k = z * nx + x; D[k] = min(D[k], D[k - 1] + 1, D[k - nx] + 1, D[k - nx - 1] + D2, D[k - nx + 1] + D2) end end
  for z = nz - 2, 0, -1 do for x = nx - 2, 1, -1 do local k = z * nx + x; D[k] = min(D[k], D[k + 1] + 1, D[k + nx] + 1, D[k + nx + 1] + D2, D[k + nx - 1] + D2) end end
  local left = {}
  for k = 0, nx * nz - 1 do if not out[k] then left[#left + 1] = k end end
  local list, slack = {}, max(M.SLACK, C)
  while #left > 0 and #list < M.MAX do
    local best = left[1]
    for i = 2, #left do if D[left[i]] > D[best] then best = left[i] end end
    local cx, cz = x0 + (best % nx + 0.5) * C, z0 + (floor(best / nx) + 0.5) * C
    local r = max(0.8, (D[best] - 0.5) * C)
    list[#list + 1] = { cx, cz, r }
    local keep, rr = {}, (r + slack) ^ 2
    for i = 1, #left do
      local k = left[i]
      local dx, dz = x0 + (k % nx + 0.5) * C - cx, z0 + (floor(k / nx) + 0.5) * C - cz
      if dx * dx + dz * dz > rr then keep[#keep + 1] = k end
    end
    left = keep
  end
  return list
end

-- a cached model's bytes -> its cells
function M.fromCmdl(bytes)
  local F = require("src.colosseum.CmdlFormat")
  local m = F.parse(bytes)
  if not m then return nil end
  local ffi = require("ffi")
  local p = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", p + m.vertexOffset)
  local ix = ffi.cast(m.indexSize == 2 and "const uint16_t*" or "const uint32_t*", p + m.indexOffset)
  local st = m.stride / 4
  local function tri(t)
    local a, b, c = ix[t * 3 - 3] * st, ix[t * 3 - 2] * st, ix[t * 3 - 1] * st
    return vf[a], vf[a + 1], vf[a + 2], vf[b], vf[b + 1], vf[b + 2], vf[c], vf[c + 1], vf[c + 2]
  end
  return M.cells(tri, floor(m.indexCount / 3), m.bmin, m.bmax)
end

-- the piece of a field model just made (Pieces.cutModel / fieldModel): coll.fit = its circles
function M.attach(piece, ref, bytes)
  if not (piece and piece.info and type(bytes) == "string") then return end
  piece.ref = ref
  local h = piece.info.bmax[2] - max(0, piece.info.bmin[2])
  if h < M.LO + 1 then return end
  if not (M.wants(ref, piece.def.coll) or M.rock(ref)) then return end
  local t = os.clock()
  local ok, list = pcall(function() piece.cells1 = M.fromCmdl(bytes); return piece.cells1 and M.circles(piece.cells1) end)
  M.stats.ms = M.stats.ms + (os.clock() - t) * 1000
  if ok and list and #list > 0 then
    piece.coll.fit = list
    M.stats.fitted, M.stats.circles = M.stats.fitted + 1, M.stats.circles + #list
  else M.stats.none = M.stats.none + 1; if not ok then M.lastErr = tostring(list) end end
end

-- the circles of a piece whose ground lies `sunk` over its own zero (a rock set into the ground shows less of itself, a lamp on a
-- wall nothing at all); one answer per whole unit, false = nothing to walk into
function M.sunk(piece, sunk)
  local s = piece.cells1
  local at = floor((sunk or 0) + 0.5)
  if not s or abs(at - s.base) < 2 then return piece.coll.fit end
  piece.fits1 = piece.fits1 or {}
  if piece.fits1[at] == nil then piece.fits1[at] = M.circles(s, at) or false end
  return piece.fits1[at]
end

-- a rock too big to be walked through, whatever its placement says (k = how much bigger than the model it is drawn)
function M.big(piece, k, sunk)
  if not (M.ON and piece and piece.coll and piece.coll.fit and M.rock(piece.ref)) then return false end
  local a, b = piece.info.bmin, piece.info.bmax
  k = k or 1
  return (b[2] - max(0, a[2], sunk or 0)) * k >= M.BIG_H and min(b[1] - a[1], b[3] - a[3]) * k >= M.BIG_W
end

-- the circles in the world for a model at (x, z) turned by f degrees (as Pieces.boxAt turns a box)
function M.at(fit, x, z, f, k)
  local r = math.rad(f or 0)
  local c, s = math.cos(r), math.sin(r)
  k = k or 1
  local out = {}
  for i, q in ipairs(fit) do out[i] = { x = x + (c * q[1] + s * q[2]) * k, z = z + (-s * q[1] + c * q[2]) * k, r = q[3] * k } end
  return out
end

-- rooms (PiecesField.place): the shape a prop is placed with -> its circles | nil. sunk = the floor's height over the prop's own zero
function M.prop(room, e, sh, piece, sunk)
  if not M.ON or not sh then return nil end
  local open = M.OPEN[room]
  if open == true or open and open[e.id] then return nil end
  if piece and M.also(piece.ref) then -- towercoll1
    return M.alsoHere(room) and e.coll == nil and e.solid ~= false and sh.fit and M.sunk(piece, sunk) or nil
  end
  if e.coll == nil and sh.fit and sh.kind == "cyl" and e.solid ~= false then return piece and M.sunk(piece, sunk) or nil end
  if e.solid == false and M.big(piece, 1, sunk) then M.stats.raised = M.stats.raised + 1; return M.sunk(piece, sunk) or nil end
  return nil
end

-- a road room's doors, finds, people, entries ... in the world: no rock grows over one of them
M.KEEP_U = 12
function M.keep(st)
  local rec = st.rec and st.rec.plusRoom
  if st._keep1 and st._keep1.rec == rec then return st._keep1 end
  local out = { rec = rec }
  for _, l in ipairs({ "triggers", "links", "doors", "items", "finds", "obstacles", "npcs", "trainers", "entries", "plants" }) do
    for _, t in ipairs(rec and type(rec[l]) == "table" and rec[l] or {}) do
      local x, z = type(t) == "table" and tonumber(t.x or t[1]), type(t) == "table" and tonumber(t.z or t[3])
      if x and z then
        if st.frame and st.frame.toWorld then x, z = st.frame:toWorld(x, z) end
        out[#out + 1] = { x, z }
      end
    end
  end
  st._keep1 = out
  return out
end
local function over(st, list)
  for _, p in ipairs(M.keep(st)) do
    for _, c in ipairs(list) do if (c.x - p[1]) ^ 2 + (c.z - p[2]) ^ 2 < (c.r + M.KEEP_U) ^ 2 then return true end end
  end
  return false
end

-- roads (RoadDecor.place): instead of the one circle. a.collCircle = the widest, its mates follow it
function M.road(st, a, piece, collide, k)
  local fit = M.ON and piece and piece.coll and piece.coll.fit
  if piece and M.also(piece.ref) then fit = nil end -- towercoll1: on a road as typed
  if not fit or (collide == false and not M.big(piece, k)) then return false end
  local at = M.at(fit, a.x, a.z, a.facing, k)
  if over(st, at) then a.collOpen = true; return false end
  local list = {}
  for i, q in ipairs(at) do
    st.coll:addCircle(q.x, q.z, q.r)
    list[i] = st.coll.circles[#st.coll.circles]
  end
  a.collCircle, a.collFit, a.collRaised = list[1], list, collide == false or nil
  list[1].mates = list
  for _, c in ipairs(list) do c.r0 = c.r end
  return true
end

-- roadsolid2 (user: "the sandstone tower itself and the garage of the fossil restoration lab, those had no collision"): a road only
-- knows circles, one a piece and 60 u at most: the tower (100) was open all round, of the laboratory's three boxes only the middle of the
-- hall was solid. A big typed shape of a hand-placed piece is now covered as it is typed: boxes with a row of circles along their
-- edges and one inside, a wide cylinder with its own circle. A door, a person, a find, a trigger keeps its room.
M.COVER_MIN, M.EDGE = 24, 8
-- pure: shape -> { { x, z, r } } in the piece's own units (already at its size) | nil = the one circle is right
function M.coverOf(sh)
  if type(sh) ~= "table" then return nil end
  if sh.kind == "cyl" then return (sh.r or 0) > 60 and { { 0, 0, sh.r } } or nil end
  local list = sh.kind == "boxes" and sh.list or sh.kind == "box" and not sh.r and { { cx = sh.cx, cz = sh.cz, w = sh.w, d = sh.d } } or nil
  if not list or sh.kind == "box" and max(sh.w or 0, sh.d or 0) < M.COVER_MIN then return nil end
  local out = {}
  for _, b in ipairs(list) do
    local cx, cz, w, d = b.cx or 0, b.cz or 0, b.w, b.d
    local r = max(2.5, min(M.EDGE, w, d)) -- (a fence is thinner than that)
    local iw, id = max(0, w - r), max(0, d - r)
    local nx, nz = max(1, ceil(2 * iw / r)), max(1, ceil(2 * id / r))
    for i = 0, nx do local x = cx - iw + 2 * iw * i / nx; out[#out + 1] = { x, cz - id, r }; if id > 0.5 then out[#out + 1] = { x, cz + id, r } end end
    for j = 1, nz - 1 do local z = cz - id + 2 * id * j / nz; out[#out + 1] = { cx - iw, z, r }; if iw > 0.5 then out[#out + 1] = { cx + iw, z, r } end end
    -- the inside: a row of the widest circles that stay in it (nobody lands there from a glide or a jump)
    local big = min(w, d)
    if big > r + 1 then
      local L = max(w, d) - big
      local n = max(0, ceil(2 * L / (big * 1.2)))
      for i = 0, n do local t = n == 0 and 0 or -L + 2 * L * i / n; out[#out + 1] = { cx + (w > d and t or 0), cz + (w > d and 0 or t), big } end
    end
  end
  return out
end
-- a hand-placed road piece (RoadDecor's typed lists), after it stands. k = how much bigger than its model it is drawn
M.KEEP_EDGE = 8
function M.cover(st, a, k)
  local piece = a and a.m and a.m.piece
  if not M.ON or not piece or not piece.coll or a.collFit or a.collOpen or a.collCover or not a.collCircle then return false end
  local list = M.coverOf(piece.coll)
  if not list then return false end
  local keep, n = M.keep(st), 0
  a.collCover = {}
  a.collCircle.r = 0 -- (a parked circle: TerrainCollision passes it over)
  for _, q in ipairs(M.at(list, a.x, a.z, a.facing, k)) do
    local r = q.r
    for _, p in ipairs(keep) do
      local d = sqrt((q.x - p[1]) ^ 2 + (q.z - p[2]) ^ 2) - M.KEEP_EDGE
      if d < r then r = d end -- (smaller beside a door, gone over it)
    end
    if r > 1.5 then
      st.coll:addCircle(q.x, q.z, r)
      n = n + 1
      local c = st.coll.circles[#st.coll.circles]
      c.r0 = r
      a.collCover[n] = c
    end
  end
  M.stats.covered = (M.stats.covered or 0) + 1
  return true
end

-- a harvested rock's circles go and come back with it (outpost/DecorNodes1): c = the widest, r = its radius now
function M.follow(c, r)
  if not (c and c.mates) then return end
  local r0 = (c.r0 or 0) > 0 and c.r0 or 1
  for _, m in ipairs(c.mates) do if m ~= c then m.r = (m.r0 or m.r) * r / r0 end end
end
local function keepR(list) for _, c in ipairs(list) do c.r0 = c.r end end

-- a road piece drawn k times its size (RoadBiomeDecor): its circles grow and move out with it
function M.scale(st, a, k)
  local piece = a.m and a.m.piece
  if a.collFit then
    for i, q in ipairs(M.at(piece.coll.fit, a.x, a.z, a.facing, k)) do local c = a.collFit[i]; c.x, c.z, c.r = q.x, q.z, q.r end
    if over(st, a.collFit) then -- (at this size it would: as it was before - one circle, or none)
      local one = a.collRaised and 0 or max(2, min(60, (piece.coll.r or 4) * k))
      for i, c in ipairs(a.collFit) do c.r = i == 1 and one or 0; if i == 1 then c.x, c.z = a.x, a.z end end
    end
    keepR(a.collFit)
    st.coll._cgrid = nil
    return true
  end
  if not a.collCircle and M.big(piece, k) then return M.road(st, a, piece, false, k) end
  return false
end

return M
