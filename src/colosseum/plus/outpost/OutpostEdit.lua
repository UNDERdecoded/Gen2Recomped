-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (COLOSSEUM_PLUS.md 43.21+): THE EDITOR'S MODEL. Pure (no love.*): every edit the editor
-- (outpost/OutpostEditor: mouse + keyboard panels and gizmos, the pad / touch radial) makes goes through here, so the tests
-- drive the same code the player does.
--
--   * TRANSFORMS in the base's road-local frame: x, z (road units) and y = `dy`, the height above the base's DATUM (the
--     land at the claim's centre: the editor's pieces keep their own height, so storeys line up wherever the land rolls);
--     rotation on three axes (rx, ry, rz degrees: R = Ry * Rx * Rz, the actors' own convention), size per axis (sx, sy, sz).
--     The round-1/2 pieces (no dy) stand on the land as before until the editor moves them (then they get a dy).
--   * a COMMAND STACK: every edit is one command { name, before, after, need } - the touched pieces before and after (a
--     copy, or false = absent) and the materials it took; undo / redo re-apply them (history kept per base for the game
--     session, M.HISTORY deep). Costs: an editor piece takes its `cost` from the bag scaled by its size (a kit piece of
--     round 1/2 takes its kit); delete / undo give them back.
--   * SNAPPING: a grid (1 - 32 u, on / off), angle steps (5 / 15 / 22.5 / 45 / 90, on / off), MAGNET sockets (a piece's
--     corners and bottom edge middles pull to a neighbour's within MAGNET u: walls meet end to end, floors edge to edge,
--     a roof's eave sits on the wall tops - "pieces snap together automatically"), SURFACE ATTACHMENT (on a wall face a
--     piece turns its back to it; on a top face it stands on it; on a slope it tilts to the normal).
--   * selection ops: move / rotate (any axis, about the selection's centre) / scale, numeric fields, ALIGN (min / centre /
--     max on x, y or z to the first selected), COPY / PASTE / DUPLICATE / MIRROR (x or z, in place or as a copy), GROUP.
--   * LEVELS: floors -2 .. 4, each with its own ceiling height and floor thickness (base.lv); DIG: 32 u cells of the plot
--     excavated down to a basement level (base.dig), a below-ground piece needs dug cells under it (a basement floor digs
--     its own cells); the field's walk / collision (outpost/OutpostWalk) reads the same data.
--   * BUILDERS: a ROOF fitted over the selection (gable / hip / shed / curved by pitch, overhang, segments, ridge axis) and
--     an ARC of wall segments (radius, sweep, segments) - each a group of modular pieces, one command.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.GRIDS = { 1, 2, 4, 8, 16, 32 }
M.ANGLES = { 5, 15, 22.5, 45, 90 }
M.MAGNET = 5
M.SNAP_Y2 = true -- obuild2: the magnet's neighbour also gives the ghost its exact height (M.magnet)
M.CELL = 32
M.hist = {}  -- [base] = { undo = {}, redo = {} } (weak: the session's bases)
setmetatable(M.hist, { __mode = "k" })
M.stats = { commands = 0, undos = 0, redos = 0, refused = 0 }

local floor, max, min, abs, sqrt, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2
local function round(v, s) s = s or 1; return floor(v / s + 0.5) * s end
local function r2(v) return floor(v * 100 + 0.5) / 100 end

-- ---- the editor state ----------------------------------------------------------------------------------------------------
function M.new(o, base, room)
  local h = M.hist[base]
  if not h then h = { undo = {}, redo = {} }; M.hist[base] = h end
  return { o = o, base = base, room = room, sel = {}, hist = h, clip = nil,
    grid = 8, gridOn = true, angle = 15, angleOn = true, magnet = true, attach = true, level = 0,
    roof = { style = "gable", pitch = D.BUILDERS.roof.pitch, over = D.BUILDERS.roof.over, segs = D.BUILDERS.roof.segs, axis = "auto" },
    arc = { radius = D.BUILDERS.arc.radius, sweep = D.BUILDERS.arc.sweep, segs = D.BUILDERS.arc.segs, piece = D.BUILDERS.arc.piece } }
end

local function copy(p) if not p then return false end; local c = {}; for k, v in pairs(p) do c[k] = v end; return c end
M.copy = copy
-- build4: an index n -> slot per base (weak, outside the base so the save never carries it), checked on every hit and rebuilt
-- when stale: 4,000-piece selections were O(n^2) through the linear search
local IX = setmetatable({}, { __mode = "k" })
function M.pieceAt(base, n)
  local ps = base.pieces
  local ix = IX[base]
  local i = ix and ix[n]
  if i and ps[i] and ps[i].n == n then return ps[i], i end
  if ix and i == nil and ix._n == #ps and ix._p == ps and ix._last == (ps[#ps] and ps[#ps].n) and ix._first == (ps[1] and ps[1].n) then return nil end
  ix = { _n = #ps, _p = ps, _last = ps[#ps] and ps[#ps].n, _first = ps[1] and ps[1].n }
  for k, p in ipairs(ps) do ix[p.n] = k end
  IX[base] = ix
  i = ix[n]
  if i then return ps[i], i end
end

-- ---- levels ---------------------------------------------------------------------------------------------------------------
function M.levelDef(base, L)
  for _, e in ipairs(base.lv or {}) do if e.L == L then return e.h or D.LEVEL.h, e.t or D.LEVEL.t end end
  return D.LEVEL.h, D.LEVEL.t
end
-- the floor top of level L above the datum (level 0 = 0; a storey = its ceiling height + the next floor's thickness)
function M.levelY(base, L)
  local y = 0
  if L > 0 then for k = 0, L - 1 do local h = M.levelDef(base, k); local _, t = M.levelDef(base, k + 1); y = y + h + t end
  elseif L < 0 then for k = -1, L, -1 do local h = M.levelDef(base, k); local _, t = M.levelDef(base, k + 1); y = y - t - h end end
  return y
end
-- the level a height belongs to
function M.levelOf(base, y)
  local best = D.LEVEL.min
  for L = D.LEVEL.min, D.LEVEL.max do if M.levelY(base, L) <= y + 0.5 then best = L end end
  return best
end

-- ---- transforms -----------------------------------------------------------------------------------------------------------
-- (M.seat[n] = a land-seated round-1/2 piece's height above the datum, filled by the field so the editor moves it from
-- where it really stands)
M.seat = {}
function M.T(p)
  local t = S.T(p)
  t.y = p.dy or (p.n and M.seat[p.n]) or (p.y or 0)
  return t
end
-- write a transform (x, y = dy, z, rx, ry, rz, sx, sy, sz) onto a piece (only non-defaults kept; it becomes a datum piece)
function M.setT(p, t)
  local w = {}
  for _, k in ipairs({ "rx", "ry", "rz", "sx", "sy", "sz" }) do if t[k] ~= nil then w[k] = r2(t[k]) end end
  if t.x then w.x = r2(t.x) end
  if t.z then w.z = r2(t.z) end
  if w.rx then w.rx = r2(w.rx % 360) end
  if w.rz then w.rz = r2(w.rz % 360) end
  S.setT(p, w)
  if p.rx == 0 then p.rx = nil end
  if p.rz == 0 then p.rz = nil end
  if t.y ~= nil then p.dy = r2(t.y); p.y = nil end
  return p
end

-- R = Ry(ry) * Rx(rx) * Rz(rz) (3x3, row-major, degrees)
function M.rot(rx, ry, rz)
  local a, b, c = rad(ry or 0), rad(rx or 0), rad(rz or 0)
  local cy, sy, cx, sx, cz, sz = cos(a), sin(a), cos(b), sin(b), cos(c), sin(c)
  local a11, a12, a13 = cy, sy * sx, sy * cx
  local a21, a22, a23 = 0, cx, -sx
  local a31, a32, a33 = -sy, cy * sx, cy * cx
  return { a11 * cz + a12 * sz, -a11 * sz + a12 * cz, a13, a21 * cz + a22 * sz, -a21 * sz + a22 * cz, a23, a31 * cz + a32 * sz, -a31 * sz + a32 * cz, a33 }
end
local function mul3(A, B)
  local C = {}
  for i = 0, 2 do for j = 0, 2 do C[i * 3 + j + 1] = A[i * 3 + 1] * B[j + 1] + A[i * 3 + 2] * B[j + 4] + A[i * 3 + 3] * B[j + 7] end end
  return C
end
M.mul3 = mul3
local function apply3(R, x, y, z) return R[1] * x + R[2] * y + R[3] * z, R[4] * x + R[5] * y + R[6] * z, R[7] * x + R[8] * y + R[9] * z end
M.apply3 = apply3
-- R -> rx, ry, rz (degrees) for R = Ry Rx Rz
function M.euler(R)
  local sb = max(-1, min(1, -R[6]))
  local b = math.asin(sb)
  local a, c
  if abs(cos(b)) > 1e-5 then a = atan2(R[3], R[9]); c = atan2(R[4], R[5])
  else c = 0; a = atan2(-R[7], R[1]) end
  return deg(b), deg(a), deg(c)
end
-- the rotation of an axis ("x" / "y" / "z") by `d` degrees
function M.axisRot(axis, d)
  if axis == "x" then return M.rot(d, 0, 0) elseif axis == "z" then return M.rot(0, 0, d) end
  return M.rot(0, d, 0)
end

-- the oriented box of a piece: centre, R (3x3), half extents (road-local, y above the datum)
function M.obb(p, bd)
  bd = bd or D.BUILD[p.b]
  local t = M.T(p)
  local R = M.rot(t.rx, t.ry, t.rz)
  local hx, hy, hz = bd.w / 2 * t.sx, bd.h / 2 * t.sy, bd.d / 2 * t.sz
  local cx, cy, cz = apply3(R, 0, hy, 0)
  return { x = t.x + cx, y = t.y + cy, z = t.z + cz, R = R, hx = hx, hy = hy, hz = hz, t = t }
end
function M.corners(p, bd)
  bd = bd or D.BUILD[p.b]
  local t = M.T(p)
  local R = M.rot(t.rx, t.ry, t.rz)
  local out = {}
  for _, cy in ipairs({ 0, bd.h }) do
    for _, cx in ipairs({ -bd.w / 2, bd.w / 2 }) do
      for _, cz in ipairs({ -bd.d / 2, bd.d / 2 }) do
        local x, y, z = apply3(R, cx * t.sx, cy * t.sy, cz * t.sz)
        out[#out + 1] = { t.x + x, t.y + y, t.z + z }
      end
    end
  end
  return out
end
-- the axis box of a set of pieces -> { x0, y0, z0, x1, y1, z1 }
function M.bounds(base, ns)
  local b = { math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge }
  for _, n in ipairs(ns) do
    local p = M.pieceAt(base, n)
    if p and D.BUILD[p.b] then
      for _, c in ipairs(M.corners(p)) do
        b[1], b[2], b[3] = min(b[1], c[1]), min(b[2], c[2]), min(b[3], c[3])
        b[4], b[5], b[6] = max(b[4], c[1]), max(b[5], c[2]), max(b[6], c[3])
      end
    end
  end
  return b
end
function M.centre(base, ns) local b = M.bounds(base, ns); return (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2, b end

-- a ray (origin o, direction d; road-local) against a piece's box -> t, nx, ny, nz (the face's normal) | nil
function M.rayObb(ox, oy, oz, dx, dy, dz, box)
  local R = box.R
  local px, py, pz = ox - box.x, oy - box.y, oz - box.z
  -- into the box's frame: R^T
  local lo = { R[1] * px + R[4] * py + R[7] * pz, R[2] * px + R[5] * py + R[8] * pz, R[3] * px + R[6] * py + R[9] * pz }
  local ld = { R[1] * dx + R[4] * dy + R[7] * dz, R[2] * dx + R[5] * dy + R[8] * dz, R[3] * dx + R[6] * dy + R[9] * dz }
  local h = { box.hx, box.hy, box.hz }
  local tmin, tmax, axis, sgn = -math.huge, math.huge, 1, -1
  for i = 1, 3 do
    if abs(ld[i]) < 1e-9 then
      if lo[i] < -h[i] or lo[i] > h[i] then return nil end
    else
      local t1, t2 = (-h[i] - lo[i]) / ld[i], (h[i] - lo[i]) / ld[i]
      local s = -1
      if t1 > t2 then t1, t2 = t2, t1; s = 1 end
      if t1 > tmin then tmin, axis, sgn = t1, i, s end
      if t2 < tmax then tmax = t2 end
      if tmin > tmax then return nil end
    end
  end
  if tmax < 0 then return nil end
  local t = tmin >= 0 and tmin or tmax
  local n = { 0, 0, 0 }; n[axis] = sgn
  local nx, ny, nz = apply3(R, n[1], n[2], n[3])
  return t, nx, ny, nz
end

-- the nearest piece a ray hits -> { t, x, y, z, nx, ny, nz, n } | nil (skip = { [n] = true })
function M.pick(base, ox, oy, oz, dx, dy, dz, skip)
  local best
  for _, p in ipairs(base.pieces) do
    local bd = D.BUILD[p.b]
    if bd and not (skip and skip[p.n]) then
      local t, nx, ny, nz = M.rayObb(ox, oy, oz, dx, dy, dz, M.obb(p, bd))
      if t and (not best or t < best.t) then best = { t = t, x = ox + dx * t, y = oy + dy * t, z = oz + dz * t, nx = nx, ny = ny, nz = nz, n = p.n } end
    end
  end
  return best
end
-- a ray against the level plane y -> x, z | nil
function M.rayPlane(ox, oy, oz, dx, dy, dz, y)
  if abs(dy) < 1e-6 then return nil end
  local t = (y - oy) / dy
  if t < 0 then return nil end
  return ox + dx * t, oz + dz * t, t
end

-- ---- snapping -------------------------------------------------------------------------------------------------------------
function M.snapXZ(ed, x, z)
  if not ed.gridOn then return x, z end
  local g, b = ed.grid, ed.base
  return b.x + round(x - b.x, g), b.z + round(z - b.z, g)
end
function M.snapY(ed, y) if not ed.gridOn then return y end; return round(y, min(ed.grid, 2)) end
function M.snapAngle(ed, a) if not ed.angleOn then return a end; return round(a, ed.angle) end
function M.stepIn(list, v, d)
  local ix = 1
  for i, s in ipairs(list) do if s == v then ix = i end end
  return list[max(1, min(#list, ix + d))]
end

-- a piece's sockets: its eight corners and the middles of its bottom and top edges
function M.sockets(p, bd)
  bd = bd or D.BUILD[p.b]
  local t = M.T(p)
  local R = M.rot(t.rx, t.ry, t.rz)
  local w, d, h = bd.w / 2, bd.d / 2, bd.h
  local out = {}
  local pts = { { -w, 0, -d }, { w, 0, -d }, { -w, 0, d }, { w, 0, d }, { -w, h, -d }, { w, h, -d }, { -w, h, d }, { w, h, d },
    { 0, 0, -d }, { 0, 0, d }, { -w, 0, 0 }, { w, 0, 0 }, { 0, h, -d }, { 0, h, d }, { -w, h, 0 }, { w, h, 0 } }
  for _, q in ipairs(pts) do
    local x, y, z = apply3(R, q[1] * t.sx, q[2] * t.sy, q[3] * t.sz)
    out[#out + 1] = { t.x + x, t.y + y, t.z + z }
  end
  return out
end
-- MAGNET: pull a ghost piece (a table with b and a transform) onto the nearest neighbour socket -> moved (true), dx, dy, dz
function M.magnet(ed, ghost, skip, radius)
  if not ed.magnet then return false end
  radius = radius or M.MAGNET
  local bd = D.BUILD[ghost.b]
  local gs = M.sockets(ghost, bd)
  local gx, gz = ghost.x, ghost.z
  local reach = max(bd.w, bd.d) * max(M.T(ghost).sx, M.T(ghost).sz) + 70
  local best, bd2, mv
  for _, p in ipairs(ed.base.pieces) do
    local pd = D.BUILD[p.b]
    -- (only pieces of the same layer standing at the same height: a wall to a wall, a floor to a floor - the height comes
    -- from the level / the face the cursor is on, the magnet only closes the gaps across)
    if pd and pd.editor and pd.layer == bd.layer and not (skip and skip[p.n]) and (p.x - gx) ^ 2 + (p.z - gz) ^ 2 < reach * reach and p.dy and math.abs(p.dy - (ghost.dy or 0)) < 1.5 then
      -- turn with a straight neighbour of the same layer when the angles are close (a wall continues the wall)
      -- edge middles pull to edge middles first (a wall's end to a wall's end, a floor's edge to a floor's edge), corners
      -- to corners after (weighted: a corner match must be clearly nearer to win)
      for si, s in ipairs(M.sockets(p, pd)) do
        for gi, g in ipairs(gs) do
          if (si > 8) == (gi > 8) then
            local d2 = (s[1] - g[1]) ^ 2 + (s[2] - g[2]) ^ 2 + (s[3] - g[3]) ^ 2
            local w2 = d2 * ((si > 8) and 1 or 2.5)
            if d2 < radius * radius and d2 > 1e-6 and (not bd2 or w2 < bd2) then bd2, mv = w2, { s[1] - g[1], s[2] - g[2], s[3] - g[3] }; best = p end -- obuild2: best = the neighbour (SNAP_Y2)
          end
        end
      end
    end
  end
  if not mv then return false end
  ghost.x, ghost.z = r2(ghost.x + mv[1]), r2(ghost.z + mv[3])
  -- (the height stays: same-height neighbours only)
  -- obuild2 (user 2026-12-28: "walls, floors etc should snap at the same height"): SNAP_Y2 - the ghost also takes the neighbour's
  -- exact height (a cursor on a foundation's top read 4.05 beside a 4.00 wall: a 0.05 u step along the row, or 1.4 u off a slope)
  if M.SNAP_Y2 and best and best.dy and ghost.dy and ghost.dy ~= best.dy then ghost.dy = best.dy; M.stats.snapY2 = (M.stats.snapY2 or 0) + 1 end
  return true, mv[1], mv[2], mv[3]
end

-- SURFACE ATTACHMENT: the transform for build `bd` put on a hit { x, y, z, nx, ny, nz } (t = the ghost's own rx / ry / rz /
-- size, kept where the surface does not decide them)
function M.attach(hit, bd, t)
  t = t or {}
  local out = { x = hit.x, y = hit.y, z = hit.z, rx = t.rx or 0, ry = t.ry or 0, rz = t.rz or 0, sx = t.sx or 1, sy = t.sy or 1, sz = t.sz or 1 }
  local ny = hit.ny or 1
  if ny > 0.92 then return out end -- a top face / the ground: it stands on it
  if abs(ny) < 0.25 then
    -- a wall face: its back to the wall (local +Z = the face's normal), centred on the hit
    out.rx, out.rz = 0, 0
    out.ry = deg(atan2(hit.nx, hit.nz))
    local half = bd.d / 2 * out.sz
    out.x, out.z = hit.x + hit.nx * half, hit.z + hit.nz * half
    out.y = hit.y - bd.h * out.sy / 2
    return out
  end
  if ny > 0 then
    -- a slope (a roof): its up axis along the normal
    out.rx = deg(math.acos(max(-1, min(1, ny))))
    out.ry = deg(atan2(hit.nx, hit.nz))
    out.rz = 0
    return out
  end
  -- an underside: hang from it
  out.y = hit.y - bd.h * out.sy
  return out
end

-- ---- validity -------------------------------------------------------------------------------------------------------------
function M.cellOf(base, x, z) local P = D.RULES.plot; return floor((x - (base.x - P)) / M.CELL), floor((z - (base.z - P)) / M.CELL) end
function M.cellCount() return floor(D.RULES.plot * 2 / M.CELL) end
function M.cellRange(base) local e = floor(((tonumber(base and base.plot) or D.RULES.plot) - D.RULES.plot) / M.CELL); return -e, M.cellCount() + e end -- build8: a BIG CLAIM's cells run past the round-1 grid (lo..hi-1), the origin unchanged
function M.dugTo(base, i, j) local v = base.dig and base.dig[i .. ":" .. j]; return v end
-- the cells under a piece's footprint
function M.cellsUnder(base, p, bd)
  local b = M.bounds({ pieces = { p } }, { p.n })
  -- (inset 2.5 u: a wall standing on a dug cell's edge belongs to that cell - basement walls line the pit)
  local ix, iz = math.min(2.5, (b[4] - b[1]) / 2 - 0.01), math.min(2.5, (b[6] - b[3]) / 2 - 0.01)
  local i0, j0 = M.cellOf(base, b[1] + ix, b[3] + iz)
  local i1, j1 = M.cellOf(base, b[4] - ix, b[6] - iz)
  local out = {}
  for i = i0, i1 do for j = j0, j1 do out[#out + 1] = { i, j } end end
  return out
end

-- may piece p (a transform + b) stand in the base? -> ok, why
function M.check(ed, p)
  local base = ed.base
  local bd = D.BUILD[p.b]
  if not bd then return false, "none" end
  if ed.gate and not M.pieceAt(base, p.n) then local need = require("src.colosseum.plus.outpost.OutpostStation1").need(base, bd); if need then return false, "station:" .. need end end -- cpopux1: a new editor piece needs its station (a WORKBENCH) in this outpost
  local b = M.bounds({ pieces = { p } }, { p.n })
  local P = tonumber(base.plot) or D.RULES.plot -- build8: a BIG CLAIM's own plot (base.plot)
  if b[1] < base.x - P - 0.5 or b[4] > base.x + P + 0.5 or b[3] < base.z - P - 0.5 or b[6] > base.z + P + 0.5 then return false, "plot" end
  local y = M.T(p).y
  if y < M.levelY(base, D.LEVEL.min) - 1 or b[5] > M.levelY(base, D.LEVEL.max + 1) + 40 then return false, "height" end
  if y < -1.5 and bd.layer == "wall" then
    -- a wall below ground lines a dug pit: along its length one side or the other must be dug deep enough
    local need = y + 0.5
    local t = M.T(p)
    local a = rad(t.ry)
    local ax, az = cos(a), -sin(a)   -- its X
    local nx, nz = sin(a), cos(a)    -- its Z (the faces' normal)
    local half = bd.w / 2 * t.sx * 0.8
    for _, k in ipairs({ -1, 0, 1 }) do
      local px, pz = t.x + ax * half * k, t.z + az * half * k
      local okSide = false
      for _, s in ipairs({ -3, 3 }) do
        local i, j = M.cellOf(base, px + nx * s, pz + nz * s)
        local L = M.dugTo(base, i, j)
        if L and M.levelY(base, L) <= need then okSide = true end
      end
      if not okSide then return false, "dig" end
    end
  elseif y < -1.5 then
    local need = y + 0.5
    local lo, n = M.cellRange(base) -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
    for _, c in ipairs(M.cellsUnder(base, p, bd)) do
      if c[1] < lo or c[2] < lo or c[1] >= n or c[2] >= n then return false, "plot" end
      local L = M.dugTo(base, c[1], c[2])
      if not L or M.levelY(base, L) > need then return false, "dig" end
    end
  end
  return true
end

-- ---- costs ----------------------------------------------------------------------------------------------------------------
-- what a piece takes from the bag: an editor piece its materials x its size, a kit piece its kit
function M.cost(p)
  local bd = D.BUILD[p.b]
  if not bd then return {} end
  if not bd.cost then return { ["b:" .. bd.id] = 1 } end
  local t = M.T(p)
  local k = max(0.5, abs(t.sx * t.sy * t.sz))
  local out = {}
  for id, n in pairs(bd.cost) do out[id] = math.ceil(n * k - 1e-6) end
  return out
end
local function addTo(acc, c, sgn) for id, n in pairs(c) do acc[id] = (acc[id] or 0) + n * sgn end end

-- ---- the command stack ----------------------------------------------------------------------------------------------------
local function applyMap(ed, map, dig, lv)
  local base, o = ed.base, ed.o
  local touched = {}
  -- build4: one pass (index once, removals compacted at the end): a 4,000-piece paste / undo is O(n), not O(n^2)
  local slot = {}
  for i, p in ipairs(base.pieces) do slot[p.n] = i end
  local gone = false
  for n, v in pairs(map) do
    local i = slot[n]
    local p = i and base.pieces[i]
    if v == false then
      if p then
        base.pieces[i] = false; gone = true; slot[n] = nil
        local mm = base.machines[n]
        if mm then for mat, k in pairs(mm.out or {}) do S.add(o, mat, k) end; base.machines[n] = nil end
      end
    else
      local c = copy(v)
      if p then base.pieces[i] = c else base.pieces[#base.pieces + 1] = c; slot[n] = #base.pieces end
      local bd = D.BUILD[c.b]
      if bd and bd.machine and not base.machines[n] then base.machines[n] = { q = {}, out = {}, fuel = 0, prog = 0, real = os.time() } end
      base.seq = max(base.seq or 0, n)
    end
    touched[#touched + 1] = n
  end
  if gone then
    local keep = {}
    for _, p in ipairs(base.pieces) do if p then keep[#keep + 1] = p end end
    for i = #base.pieces, 1, -1 do base.pieces[i] = nil end
    for i, p in ipairs(keep) do base.pieces[i] = p end
  end
  if dig ~= nil then base.dig = dig and copy(dig) or nil end
  if lv ~= nil then base.lv = lv and M.copyLv(lv) or nil end
  table.sort(base.pieces, function(a, b) return a.n < b.n end)
  IX[base] = nil -- build4: the index is rebuilt on the next look-up
  M.lastTouched = touched
  if ed.onChange then pcall(ed.onChange, touched) end
  return touched
end
function M.copyLv(lv) local out = {}; for i, e in ipairs(lv or {}) do out[i] = copy(e) end; return out end

-- the materials a change takes (positive) or gives back (negative)
local function needOf(before, after)
  local need = {}
  for _, v in pairs(after) do if v then addTo(need, M.cost(v), 1) end end
  for _, v in pairs(before) do if v then addTo(need, M.cost(v), -1) end end
  for id, n in pairs(need) do if n == 0 then need[id] = nil end end
  return need
end
local function spend(o, need)
  local take = {}
  for id, n in pairs(need) do if n > 0 then take[id] = n end end
  local ok, miss = S.has(o, take)
  if not ok then return false, miss end
  for id, n in pairs(need) do S.add(o, id, -n) end
  return true
end

-- run a change: after = { [n] = piece | false }, extra = { dig = new dig table | false, lv = new levels | false } -> ok, why
function M.run(ed, name, after, extra)
  extra = extra or {}
  local base = ed.base
  local before = {}
  local count = #base.pieces
  for n, v in pairs(after) do
    local p = M.pieceAt(base, n)
    before[n] = copy(p)
    if v and not p then count = count + 1 elseif not v and p then count = count - 1 end
  end
  if count > D.RULES.maxPieces then M.stats.refused = M.stats.refused + 1; return false, "full" end
  if ed.gate then -- cpopux1: new pieces (place / paste / duplicate / builders / blueprints) need their station in this outpost
    local St1 = require("src.colosseum.plus.outpost.OutpostStation1")
    for n, v in pairs(after) do
      if v and not before[n] then local s = St1.need(base, D.BUILD[v.b]); if s then M.stats.refused = M.stats.refused + 1; St1.stats.refused = St1.stats.refused + 1; return false, "station:" .. s end end
    end
  end
  local need = needOf(before, after)
  local ok, miss = spend(ed.o, need)
  if not ok then M.stats.refused = M.stats.refused + 1; return false, "mat:" .. tostring(miss) end
  local cmd = { name = name, before = before, after = after, need = need }
  if extra.dig ~= nil then cmd.digB = base.dig and copy(base.dig) or false; cmd.digA = extra.dig end
  if extra.lv ~= nil then cmd.lvB = base.lv and M.copyLv(base.lv) or false; cmd.lvA = extra.lv end
  applyMap(ed, after, cmd.digA, cmd.lvA)
  local h = ed.hist
  h.undo[#h.undo + 1] = cmd
  while #h.undo > (D.HISTORY or 200) do table.remove(h.undo, 1) end
  h.redo = {}
  M.stats.commands = M.stats.commands + 1
  M.last = cmd
  if cmd.digA then local okD, r = pcall(function() return require("src.colosseum.plus.outpost.OutpostDig1").dug(ed, cmd.digB, cmd.digA) end); if okD then cmd.found = r else M.lastError = tostring(r) end end -- outunlock1: what lay in the dug ground (undo / redo never pay)
  return true, cmd
end

function M.undo(ed)
  local h = ed.hist
  local cmd = h.undo[#h.undo]
  if not cmd then return false, "empty" end
  local back = {}
  for id, n in pairs(cmd.need) do back[id] = -n end
  local ok, miss = spend(ed.o, back)
  if not ok then return false, "mat:" .. tostring(miss) end
  table.remove(h.undo)
  applyMap(ed, cmd.before, cmd.digB, cmd.lvB)
  h.redo[#h.redo + 1] = cmd
  M.stats.undos = M.stats.undos + 1
  -- the selection keeps only pieces that still exist
  M.prune(ed)
  return true, cmd
end

function M.redo(ed)
  local h = ed.hist
  local cmd = h.redo[#h.redo]
  if not cmd then return false, "empty" end
  local ok, miss = spend(ed.o, cmd.need)
  if not ok then return false, "mat:" .. tostring(miss) end
  table.remove(h.redo)
  applyMap(ed, cmd.after, cmd.digA, cmd.lvA)
  h.undo[#h.undo + 1] = cmd
  M.stats.redos = M.stats.redos + 1
  M.prune(ed)
  return true, cmd
end

-- ---- selection ------------------------------------------------------------------------------------------------------------
function M.prune(ed)
  local keep = {}
  for _, n in ipairs(ed.sel) do if M.pieceAt(ed.base, n) then keep[#keep + 1] = n end end
  ed.sel = keep
end
function M.isSel(ed, n) for _, k in ipairs(ed.sel) do if k == n then return true end end return false end
-- mode: "set" | "add" | "toggle"; a grouped piece brings its group
function M.select(ed, n, mode)
  local p = n and M.pieceAt(ed.base, n)
  local list = {}
  if p then
    if p.g then for _, q in ipairs(ed.base.pieces) do if q.g == p.g then list[#list + 1] = q.n end end else list = { n } end
  end
  if mode == "set" or not mode then ed.sel = {} end
  for _, k in ipairs(list) do
    if mode == "toggle" and M.isSel(ed, k) then
      for i, s in ipairs(ed.sel) do if s == k then table.remove(ed.sel, i); break end end
    elseif not M.isSel(ed, k) then ed.sel[#ed.sel + 1] = k end
  end
  return ed.sel
end
function M.selectAll(ed, level)
  ed.sel = {}
  for _, p in ipairs(ed.base.pieces) do
    if p.b ~= "claim" and (level == nil or (p.dy and M.levelOf(ed.base, p.dy) == level)) then ed.sel[#ed.sel + 1] = p.n end
  end
  return ed.sel
end

-- ---- edits ----------------------------------------------------------------------------------------------------------------
local function newN(base, k) return (base.seq or 0) + (k or 1) end

-- place build `bid` with transform t (x, y, z, rx, ry, rz, sx, sy, sz; + mat, col, g) -> ok, p | why
function M.place(ed, bid, t, extra)
  local bd = D.BUILD[bid]
  if not bd then return false, "none" end
  if bd.unique then for _, q in ipairs(ed.base.pieces) do if q.b == bid then return false, "unique" end end end
  local p = { n = newN(ed.base), b = bid, x = t.x, z = t.z }
  M.setT(p, t)
  if extra then p.mat, p.col, p.g = extra.mat, extra.col, extra.g end
  if extra and extra.mx then p.mx = true end -- opad2: SAME PIECE of a mirrored piece
  local dig
  if M.T(p).y < -1.5 and bd.layer == "floor" then dig = M.digFor(ed, p, bd) end
  local ok, why = M.check(ed.dig and ed or ed, p)
  if not ok and why == "dig" and dig then
    local saved = ed.base.dig
    ed.base.dig = dig
    ok, why = M.check(ed, p)
    ed.base.dig = saved
  end
  if not ok then M.stats.refused = M.stats.refused + 1; return false, why end
  local okR, w = M.run(ed, "PLACE " .. bd.name, { [p.n] = p }, dig and { dig = dig } or nil)
  if not okR then return false, w end
  ed.o.stats.placed = (ed.o.stats.placed or 0) + 1
  return true, M.pieceAt(ed.base, p.n)
end

-- the dig table with the cells under a basement floor dug to its level (nil when nothing changes)
function M.digFor(ed, p, bd)
  local base = ed.base
  local L = M.levelOf(base, M.T(p).y)
  local dig = copy(base.dig or {}) or {}
  local changed = false
  local lo, n = M.cellRange(base) -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
  for _, c in ipairs(M.cellsUnder(base, p, bd)) do
    if c[1] >= lo and c[2] >= lo and c[1] < n and c[2] < n then
      local k = c[1] .. ":" .. c[2]
      if not dig[k] or dig[k] > L then dig[k] = L; changed = true end
    end
  end
  return changed and dig or nil
end
-- DIG a cell (i, j) down to level L (< 0) or fill it (L = nil) -> ok, why
function M.dig(ed, i, j, L)
  local lo, n = M.cellRange(ed.base) -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
  if i < lo or j < lo or i >= n or j >= n then return false, "plot" end
  local dig = copy(ed.base.dig or {}) or {}
  local k = i .. ":" .. j
  if L and L >= 0 then return false, "level" end
  if L == nil then
    -- filling needs the cell empty of below-ground pieces
    for _, p in ipairs(ed.base.pieces) do
      if p.dy and p.dy < -1.5 then for _, c in ipairs(M.cellsUnder(ed.base, p)) do if c[1] == i and c[2] == j then return false, "busy" end end end
    end
  end
  if dig[k] == L then return false, "same" end
  dig[k] = L
  return M.run(ed, L and "DIG" or "FILL", {}, { dig = next(dig) and dig or false })
end

function M.delete(ed, ns)
  local after = {}
  local any = false
  for _, n in ipairs(ns or ed.sel) do
    local p = M.pieceAt(ed.base, n)
    if p and not (p.b == "claim") then after[n] = false; any = true end
  end
  if not any then return false, "none" end
  local ok, w = M.run(ed, "DELETE", after)
  if ok then M.prune(ed) end
  return ok, w
end

-- apply fn(t, p) -> new t to every piece in ns (one command)
function M.transform(ed, ns, name, fn)
  local after = {}
  for _, n in ipairs(ns) do
    local p = M.pieceAt(ed.base, n)
    if p then
      local q = copy(p)
      local t = fn(M.T(p), p)
      if not q.dy then q.y = nil end
      M.setT(q, t)
      local ok, why = M.check(ed, q)
      if not ok then M.stats.refused = M.stats.refused + 1; return false, why end
      after[n] = q
    end
  end
  if not next(after) then return false, "none" end
  return M.run(ed, name, after)
end

function M.moveBy(ed, ns, dx, dy, dz)
  return M.transform(ed, ns, "MOVE", function(t) t.x, t.y, t.z = t.x + (dx or 0), t.y + (dy or 0), t.z + (dz or 0); return t end)
end
function M.moveTo(ed, ns, x, y, z)
  local cx, cy, cz, b = M.centre(ed.base, ns)
  return M.moveBy(ed, ns, x and (x - cx) or 0, y and (y - b[2]) or 0, z and (z - cz) or 0)
end

-- rotate the selection about its centre (or pivot) on an axis
function M.rotateBy(ed, ns, axis, d, pivot)
  local px, py, pz
  if pivot then px, py, pz = pivot[1], pivot[2], pivot[3] else px, py, pz = M.centre(ed.base, ns) end
  local A = M.axisRot(axis, d)
  return M.transform(ed, ns, "ROTATE " .. axis:upper(), function(t)
    local R = mul3(A, M.rot(t.rx, t.ry, t.rz))
    t.rx, t.ry, t.rz = M.euler(R)
    t.ry = t.ry % 360
    if #ns > 1 or pivot then
      local x, y, z = apply3(A, t.x - px, t.y - py, t.z - pz)
      t.x, t.y, t.z = px + x, py + y, pz + z
    end
    return t
  end)
end

-- scale the selection by k (axis "x" / "y" / "z" or nil = all), positions about the centre for a group
function M.scaleBy(ed, ns, axis, k)
  local px, py, pz, b = M.centre(ed.base, ns)
  return M.transform(ed, ns, "SCALE", function(t)
    local function cl(v) return max(0.1, min(20, v)) end
    if axis == "x" or not axis then t.sx = cl(t.sx * k) end
    if axis == "y" or not axis then t.sy = cl(t.sy * k) end
    if axis == "z" or not axis then t.sz = cl(t.sz * k) end
    if #ns > 1 then
      if axis == "x" or not axis then t.x = px + (t.x - px) * k end
      if axis == "z" or not axis then t.z = pz + (t.z - pz) * k end
      if axis == "y" or not axis then t.y = b[2] + (t.y - b[2]) * k end
    end
    return t
  end)
end

-- a numeric field: key x / y / z (the selection's centre; y its bottom), rx / ry / rz, sx / sy / sz (each piece)
function M.setField(ed, ns, key, v)
  if key == "x" then return M.moveTo(ed, ns, v, nil, nil) end
  if key == "z" then return M.moveTo(ed, ns, nil, nil, v) end
  if key == "y" then return M.moveTo(ed, ns, nil, v, nil) end
  if key == "sx" or key == "sy" or key == "sz" then v = max(0.1, min(20, v)) end
  return M.transform(ed, ns, "SET " .. key:upper(), function(t) t[key] = v; return t end)
end

-- ALIGN the selection on an axis (x / y / z) to the first selected piece's min / mid / max
function M.align(ed, ns, axis, mode)
  if #ns < 2 then return false, "two" end
  local ref = M.bounds(ed.base, { ns[1] })
  local ia = axis == "x" and 1 or (axis == "y" and 2 or 3)
  local function at(b) if mode == "min" then return b[ia] elseif mode == "max" then return b[ia + 3] end return (b[ia] + b[ia + 3]) / 2 end
  local want = at(ref)
  local after = {}
  for i = 2, #ns do
    local p = M.pieceAt(ed.base, ns[i])
    if p then
      local d = want - at(M.bounds(ed.base, { ns[i] }))
      local q = copy(p)
      local t = M.T(p)
      if axis == "x" then t.x = t.x + d elseif axis == "y" then t.y = t.y + d else t.z = t.z + d end
      M.setT(q, t)
      after[ns[i]] = q
    end
  end
  return M.run(ed, "ALIGN " .. axis:upper() .. " " .. mode:upper(), after)
end

-- COPY the selection -> clip { pieces relative to the selection's centre bottom }
function M.copySel(ed, ns)
  ns = ns or ed.sel
  if #ns == 0 then return nil end
  local cx, _, cz, b = M.centre(ed.base, ns)
  local clip = { pieces = {}, w = b[4] - b[1], d = b[6] - b[3] }
  for _, n in ipairs(ns) do
    local p = M.pieceAt(ed.base, n)
    if p and p.b ~= "claim" then
      local q = copy(p)
      local t = M.T(p)
      t.x, t.y, t.z = t.x - cx, t.y - b[2], t.z - cz
      q.n = nil
      M.setT(q, t)
      clip.pieces[#clip.pieces + 1] = q
    end
  end
  ed.clip = clip
  return clip
end

-- PASTE a clip with its centre at (x, z), its bottom at y, turned `turn` degrees about Y, mirrored across "x" / "z"
function M.paste(ed, clip, x, y, z, turn, mirror)
  clip = clip or ed.clip
  if not (clip and #clip.pieces > 0) then return false, "clip" end
  local A = M.axisRot("y", turn or 0)
  local after, ns = {}, {}
  local gmap = {}
  for k, q in ipairs(clip.pieces) do
    local p = copy(q)
    p.n = newN(ed.base, k)
    local t = M.T(q)
    if mirror == "x" then t.x = -t.x; t.ry, t.rz = -t.ry, -t.rz; p.mx = (not q.mx) or nil -- build4: a true reflection (mx)
    elseif mirror == "z" then t.z = -t.z; t.ry, t.rz = 180 - t.ry, -t.rz; p.mx = (not q.mx) or nil end
    local R = mul3(A, M.rot(t.rx, t.ry, t.rz))
    t.rx, t.ry, t.rz = M.euler(R)
    t.ry = t.ry % 360
    local px, py, pz = apply3(A, t.x, t.y, t.z)
    t.x, t.y, t.z = x + px, y + py, z + pz
    M.setT(p, t)
    if q.g then
      if not gmap[q.g] then ed.base.gseq = (ed.base.gseq or 0) + 1; gmap[q.g] = ed.base.gseq; ed.base.groups = ed.base.groups or {}; ed.base.groups[gmap[q.g]] = { name = "GROUP " .. gmap[q.g] } end
      p.g = gmap[q.g]
    end
    local ok, why = M.check(ed, p)
    if not ok then M.stats.refused = M.stats.refused + 1; return false, why end
    after[p.n] = p
    ns[#ns + 1] = p.n
  end
  local ok, w = M.run(ed, mirror and "MIRROR COPY" or "PASTE", after)
  if not ok then return false, w end
  ed.sel = ns
  return true, ns
end

-- DUPLICATE: a copy beside the original (along the first piece's own X by its width: a wall runs on)
function M.duplicate(ed, ns)
  ns = ns or ed.sel
  if #ns == 0 then return false, "none" end
  local clip = M.copySel(ed, ns)
  local cx, _, cz, b = M.centre(ed.base, ns)
  local p = M.pieceAt(ed.base, ns[1])
  local t = M.T(p)
  local step = (#ns == 1) and (D.BUILD[p.b].w * t.sx) or (b[4] - b[1])
  if step < 2 then step = ed.grid end
  local a = rad(t.ry)
  local dx, dz = cos(a) * step, -sin(a) * step
  if #ns > 1 then dx, dz = step, 0 end
  return M.paste(ed, clip, cx + dx, b[2], cz + dz, 0)
end

-- MIRROR across the selection's centre on "x" or "z": in place (asCopy false) or as a mirrored copy beside it
function M.mirror(ed, ns, axis, asCopy)
  ns = ns or ed.sel
  if #ns == 0 then return false, "none" end
  local cx, _, cz, b = M.centre(ed.base, ns)
  local clip = M.copySel(ed, ns)
  if asCopy then
    local w = (axis == "x") and (b[4] - b[1]) or (b[6] - b[3])
    return M.paste(ed, clip, cx + (axis == "x" and w or 0), b[2], cz + (axis == "z" and w or 0), 0, axis)
  end
  local after = {}
  for _, n in ipairs(ns) do
    local p = M.pieceAt(ed.base, n)
    if p and p.b ~= "claim" then
      local q = copy(p)
      local t = M.T(p)
      -- build4: a true reflection - the piece's own X flips too (mx), so asymmetric shapes (roof corners, a door's hinge,
      -- an awning's rods) mirror, not only their places: X: R' = Mx R Mx (ry, rz negated); Z: R' = Ry(180) Mx R Mx
      if axis == "x" then t.x = 2 * cx - t.x; t.ry, t.rz = -t.ry, -t.rz else t.z = 2 * cz - t.z; t.ry, t.rz = 180 - t.ry, -t.rz end
      t.ry = t.ry % 360
      M.setT(q, t)
      q.mx = (not p.mx) or nil
      after[n] = q
    end
  end
  return M.run(ed, "MIRROR " .. axis:upper(), after)
end

function M.group(ed, ns, name)
  ns = ns or ed.sel
  if #ns < 2 then return false, "two" end
  local base = ed.base
  base.groups = base.groups or {}
  base.gseq = (base.gseq or 0) + 1
  local g = base.gseq
  base.groups[g] = { name = name or ("GROUP " .. g) }
  local after = {}
  for _, n in ipairs(ns) do local p = M.pieceAt(base, n); if p then local q = copy(p); q.g = g; after[n] = q end end
  return M.run(ed, "GROUP", after)
end
function M.ungroup(ed, ns)
  local after = {}
  for _, n in ipairs(ns or ed.sel) do local p = M.pieceAt(ed.base, n); if p and p.g then local q = copy(p); q.g = nil; after[n] = q end end
  if not next(after) then return false, "none" end
  return M.run(ed, "UNGROUP", after)
end

-- a LEVEL's ceiling height h and the floor thickness t above it (everything above moves with it; the walls standing on it
-- stretch to the new height) - one command
function M.setLevel(ed, L, h, t)
  local base = ed.base
  local oh, ot = M.levelDef(base, L)
  h = max(D.LEVEL.hMin, min(D.LEVEL.hMax, h or oh))
  local _, nt0 = M.levelDef(base, L + 1)
  t = max(D.LEVEL.tMin, min(D.LEVEL.tMax, t or nt0))
  local y0 = M.levelY(base, L)
  local top = y0 + oh
  local shift = (h - oh) + (t - nt0)
  local lv = M.copyLv(base.lv)
  local function setDef(LL, hh, tt)
    for _, e in ipairs(lv) do if e.L == LL then e.h, e.t = hh or e.h, tt or e.t; return end end
    lv[#lv + 1] = { L = LL, h = hh, t = tt }
  end
  setDef(L, h, nil)
  setDef(L + 1, nil, t)
  for _, e in ipairs(lv) do e.h = e.h or D.LEVEL.h; e.t = e.t or D.LEVEL.t end
  local after = {}
  for _, p in ipairs(base.pieces) do
    if p.dy then
      local q
      if p.dy >= top - 0.5 then q = copy(p); q.dy = r2(p.dy + shift)
      elseif abs(p.dy - y0) < 0.6 and D.BUILD[p.b] and D.BUILD[p.b].layer == "wall" then
        local tt = M.T(p)
        if abs(tt.rx) < 1 and abs(tt.rz) < 1 and abs(D.BUILD[p.b].h * tt.sy - oh) < 1.5 then q = copy(p); tt.sy = tt.sy * h / oh; M.setT(q, tt) end
      end
      if q then after[p.n] = q end
    end
  end
  return M.run(ed, ("LEVEL %d: CEILING %d, FLOOR %d"):format(L, h, t), after, { lv = lv })
end

-- ---- BUILDERS -------------------------------------------------------------------------------------------------------------
-- a ROOF over the box { x0, z0, x1, z1 } with its eaves at y: style gable / hip / shed / curved, pitch (deg), over (u),
-- segs (curved), axis "x" (ridge along x) | "z" | "auto" (along the longer side) -> list of { b, t }
function M.roofPlan(box, y, spec)
  spec = spec or {}
  local style, pitch, o = spec.style or "gable", rad(spec.pitch or 30), spec.over or 0
  local x0, z0, x1, z1 = box[1] - o, box[2] - o, box[3] + o, box[4] + o
  local axis = spec.axis
  if axis == nil or axis == "auto" then axis = (x1 - x0 >= z1 - z0) and "x" or "z" end
  -- work in a frame where the ridge runs along u (the x axis); turn back at the end
  local L, Dd
  if axis == "x" then L, Dd = x1 - x0, z1 - z0 else L, Dd = z1 - z0, x1 - x0 end
  local cu, cv = 0, 0
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local yE = y - o * math.tan(pitch) -- the eave drops with the overhang
  local out = {}
  local function add(b, u, yy, v, rx, ry, rz, sx, sy, sz)
    local x, z, ryy
    if axis == "x" then x, z, ryy = cx + u, cz + v, ry else x, z, ryy = cx + v, cz - u, ry + 90 end
    out[#out + 1] = { b = b, t = { x = x, y = yy, z = z, rx = rx, ry = ryy % 360, rz = rz or 0, sx = sx, sy = sy or 1, sz = sz } }
  end
  local half = Dd / 2
  if style == "shed" then
    local s = Dd / cos(pitch)
    add("m_roof", 0, yE + half * math.tan(pitch), 0, -deg(pitch), 0, 0, L / 32, 1, s / 32)
  elseif style == "curved" then
    local segs = max(2, min(D.BUILDERS.roof.segsMax, spec.segs or 6))
    local rise = half * math.tan(pitch) -- the crown's height over the eaves
    local R = (rise * rise + half * half) / (2 * rise)
    local th = math.asin(min(1, half / R))
    for i = 0, segs - 1 do
      local a0, a1 = -th + 2 * th * i / segs, -th + 2 * th * (i + 1) / segs
      local v0, y0 = R * sin(a0), R * cos(a0) - (R - rise)
      local v1, y1 = R * sin(a1), R * cos(a1) - (R - rise)
      local len = sqrt((v1 - v0) ^ 2 + (y1 - y0) ^ 2) * 1.03
      local slope = atan2(y1 - y0, v1 - v0)
      add("m_roof", 0, yE + (y0 + y1) / 2, (v0 + v1) / 2, -deg(slope), 0, 0, L / 32, 1, len / 32)
    end
  elseif style == "hip" then
    local s = half / cos(pitch)
    local yc = yE + half * math.tan(pitch) / 2
    local mid = max(0, L - Dd)
    -- the long sides: a rectangle (L - D) + a half triangle at each end; the short sides: two half triangles
    for _, side in ipairs({ -1, 1 }) do
      local v = side * half / 2
      local ry = side < 0 and 0 or 180
      local sgnU = side < 0 and 1 or -1
      if mid > 0.5 then add("m_roof", 0, yc, v, -deg(pitch), ry, 0, mid / 32, 1, s / 32) end
      add("m_roof_tl", sgnU * -(mid / 2 + half / 2), yc, v, -deg(pitch), ry, 0, half / 32, 1, s / 32)
      add("m_roof_tr", sgnU * (mid / 2 + half / 2), yc, v, -deg(pitch), ry, 0, half / 32, 1, s / 32)
    end
    for _, side in ipairs({ -1, 1 }) do
      local u = side * (L / 2 - half / 2)
      local ry = side < 0 and 90 or 270
      local sgnV = side < 0 and -1 or 1
      add("m_roof_tl", u, yc, sgnV * -half / 2 * 1, -deg(pitch), ry, 0, (half) / 32, 1, s / 32)
      add("m_roof_tr", u, yc, sgnV * half / 2 * 1, -deg(pitch), ry, 0, (half) / 32, 1, s / 32)
    end
  else -- gable
    local s = half / cos(pitch)
    local yc = yE + half * math.tan(pitch) / 2
    add("m_roof", 0, yc, -half / 2, -deg(pitch), 0, 0, L / 32, 1, s / 32)
    add("m_roof", 0, yc, half / 2, -deg(pitch), 180, 0, L / 32, 1, s / 32)
    -- the gable ends (triangles over the end walls, inside the overhang) and the ridge beam
    local gh = (half - o) * math.tan(pitch)
    for _, side in ipairs({ -1, 1 }) do add("m_gable", side * (L / 2 - o), y, 0, 0, 90, 0, (Dd - 2 * o) / 32, gh / 16, 1) end
    add("m_beam", 0, yE + half * math.tan(pitch) - 1, 0, 0, 0, 0, L / 32, 1, 1)
  end
  return out
end

-- an ARC of wall segments: centre (cx, cz), radius, start angle a0 and sweep (deg), segs, piece build, y -> list of { b, t }
function M.arcPlan(cx, cz, y, spec)
  spec = spec or {}
  local R = spec.radius or 64
  local sweep = rad(spec.sweep or 180)
  local a0 = rad(spec.start or 0)
  local segs = max(1, min(D.BUILDERS.arc.segsMax, spec.segs or 8))
  local bd = D.BUILD[spec.piece or "m_wall_stone"]
  local out = {}
  for i = 0, segs - 1 do
    local p0, p1 = a0 + sweep * i / segs, a0 + sweep * (i + 1) / segs
    local x0, z0 = cx + R * sin(p0), cz + R * cos(p0)
    local x1, z1 = cx + R * sin(p1), cz + R * cos(p1)
    local len = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
    -- the piece's X runs from p0 to p1: Ry maps (1, 0, 0) to (cos ry, 0, -sin ry)
    local ry = deg(atan2(-(z1 - z0), x1 - x0))
    out[#out + 1] = { b = bd.id, t = { x = (x0 + x1) / 2, y = y, z = (z0 + z1) / 2, ry = ry % 360, sx = (len + bd.d * 0.9) / bd.w, sy = spec.sy or 1, sz = 1 } }
  end
  return out
end

-- build4: the dig table a plan needs - every below-ground FLOOR's cells dug down to its level (nil when nothing changes)
function M.planDig(ed, plan)
  local base = ed.base
  local dig, changed = nil, false
  local lo, n = M.cellRange(base) -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
  for _, it in ipairs(plan) do
    if (it.t.y or 0) < -1.5 then
      local bd = D.BUILD[it.b]
      if bd and bd.layer == "floor" then -- (the basement's floors dig, as a floor placed by hand does; its walls line that pit)
        local p = { n = -1, b = it.b, x = it.t.x, z = it.t.z }
        M.setT(p, it.t)
        local L = M.levelOf(base, M.T(p).y)
        dig = dig or (copy(base.dig or {}) or {})
        for _, c in ipairs(M.cellsUnder(base, p, bd)) do
          if c[1] >= lo and c[2] >= lo and c[1] < n and c[2] < n then -- build8: a BIG CLAIM's cells (OutpostEdit.cellRange)
            local k = c[1] .. ":" .. c[2]
            if not dig[k] or dig[k] > L then dig[k] = L; changed = true end
          end
        end
      end
    end
  end
  return changed and dig or nil
end

-- commit a builder's plan as ONE command (and one group) -> ok, ns | why
function M.build(ed, plan, name)
  local base = ed.base
  base.groups = base.groups or {}
  base.gseq = (base.gseq or 0) + 1
  local g = base.gseq
  base.groups[g] = { name = name or ("BUILD " .. g) }
  local after, ns = {}, {}
  -- build4: a plan that reaches below ground (a blueprint with a basement) digs its own cells in the same command
  local dig = M.planDig(ed, plan)
  local saved = base.dig
  if dig then base.dig = dig end
  for k, it in ipairs(plan) do
    local p = { n = newN(base, k), b = it.b, x = it.t.x, z = it.t.z, g = g }
    M.setT(p, it.t)
    p.mat, p.col, p.mx = it.mat, it.col, it.mx or nil -- build4: a blueprint's pieces keep their material, colour, mirror
    local ok, why = M.check(ed, p)
    if not ok then base.dig = saved; base.groups[g] = nil; base.gseq = g - 1; return false, why end
    after[p.n] = p
    ns[#ns + 1] = p.n
  end
  base.dig = saved
  local ok, w = M.run(ed, name or "BUILD", after, dig and { dig = dig } or nil)
  if not ok then base.groups[g] = nil; return false, w end
  ed.sel = ns
  return true, ns
end

-- the selection's box for the roof builder: its walls' tops are the eaves
function M.roofOver(ed, ns, spec)
  ns = ns or ed.sel
  if #ns == 0 then return nil, "none" end
  local b = M.bounds(ed.base, ns)
  return M.roofPlan({ b[1], b[3], b[4], b[6] }, b[5], spec or ed.roof)
end

return M
