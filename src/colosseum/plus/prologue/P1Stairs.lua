-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STAIRS-1 (-- cpstair1): THE HIDEOUT'S TWO FLIGHTS (the prologue's hall <-> lounge, and E3's hall <-> office).
--
-- User (2026-12-29): "the stairs look messed up in the starting building going up and down not facing the right way and both
-- seem to look like they go down". Both of the opening's rooms carry a stairwell that goes DOWN: the lounge's shaft has no
-- steps, and the hall's own steps lay under the dark ground (P1Backdrop `around`), a black pit used as the way UP. Now:
--   up    the hall: the pit closed by a solid flight that climbs NORTH along the west wall from the hall's floor to a lit
--         doorway under the ceiling - its steps face the camera, its open side has a panelled side wall and a hand rail;
--   down  the lounge: a flight that starts at the shaft's open NORTH edge (the disc's railing closes the west and south) and
--         goes down along z into the dark.
-- One table row per flight: x0 / x1 its sides, z0 its first edge, z1 its end, y0 / y1 its levels, steps. A room asks for it
-- twice: `backdrop.flight = "<row>"` (P1Backdrop draws it) and `discColl.flight = "<row>"` (DiscColl walks it: a ramp over the
-- treads, a wall on the open side). ORIGINAL geometry, vertex colours; nothing from the disc.

local M = {}
M.stats = { builds = 0, colls = 0 }
M.FLIGHTS = {
  up = { x0 = -19.1, x1 = -1.5, z0 = -103, z1 = -133, y0 = 0.1, y1 = 22, steps = 13, land = -138.95, ceil = 26.1, near = { -7, 0.1, -96 },
    tread = { 168, 146, 112 }, riser = { 92, 74, 58 }, nose = { 196, 164, 104 }, side = { 112, 88, 66 }, steel = { 142, 128, 108 }, shade = { 0.72, 1.2, 1 } }, -- lighter towards the lit doorway
  down = { x0 = 14.5, x1 = 36.9, z0 = -44.4, z1 = -15, y0 = 0.1, y1 = -28, steps = 14, near = { 25.5, 0.1, -52 },
    tread = { 176, 138, 98 }, riser = { 96, 70, 50 }, nose = { 202, 160, 94 }, side = { 110, 80, 60 }, steel = { 148, 128, 102 }, shade = { 1.0, 0.02, 0.45 } }, -- into the dark within some six steps
}
function M.get(f) return type(f) == "table" and f or M.FLIGHTS[f] end

-- the ramp's height at a z (the middle of each tread is the tread's own height)
function M.yAt(F, z)
  local t = math.max(0, math.min(1, (z - F.z0) / (F.z1 - F.z0)))
  local rise = (F.y1 - F.y0) / F.steps
  return math.max(math.min(F.y0, F.y1), math.min(math.max(F.y0, F.y1), F.y0 + rise * (t * F.steps + 0.5)))
end

-- ---- the drawing -------------------------------------------------------------------------------------------------------
function M.verts(flight)
  local F = M.get(flight)
  local v, n = {}, 0
  local function put(p, nx, ny, nz, c, k)
    v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5] = p[1], p[2], p[3], 0, 0
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = math.min(255, c[1] * k), math.min(255, c[2] * k), math.min(255, c[3] * k), 255
    v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
    n = n + 12
  end
  -- a face: a b c d round its edge, ka = the shade at a / b, kb = at c / d
  local function quad(a, b, c, d, nx, ny, nz, col, ka, kb)
    kb = kb or ka
    put(a, nx, ny, nz, col, ka); put(b, nx, ny, nz, col, ka); put(c, nx, ny, nz, col, kb)
    put(a, nx, ny, nz, col, ka); put(c, nx, ny, nz, col, kb); put(d, nx, ny, nz, col, kb)
  end
  local function box(x0, y0, z0, x1, y1, z1, col, k)
    quad({ x0, y1, z1 }, { x1, y1, z1 }, { x1, y1, z0 }, { x0, y1, z0 }, 0, 1, 0, col, k * 1.05)
    quad({ x0, y0, z1 }, { x1, y0, z1 }, { x1, y1, z1 }, { x0, y1, z1 }, 0, 0, 1, col, k * 0.85, k)
    quad({ x1, y0, z0 }, { x0, y0, z0 }, { x0, y1, z0 }, { x1, y1, z0 }, 0, 0, -1, col, k * 0.8)
    quad({ x1, y0, z1 }, { x1, y0, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, 1, 0, 0, col, k * 0.8, k * 0.9)
    quad({ x0, y0, z0 }, { x0, y0, z1 }, { x0, y1, z1 }, { x0, y1, z0 }, -1, 0, 0, col, k * 0.8, k * 0.9)
  end
  -- a square bar between two points of one x (the rail)
  local function bar(x, ya, za, yb, zb, r, col, ka, kb)
    local dy, dz = yb - ya, zb - za
    local l = math.sqrt(dy * dy + dz * dz); if l < 1e-6 then return end
    local uy, uz = -dz / l * r, dy / l * r -- across the bar, in the y / z plane
    if uy < 0 then uy, uz = -uy, -uz end
    local function P(s, w, e) return { x + s * r, (e and yb or ya) + w * uy, (e and zb or za) + w * uz } end
    quad(P(-1, 1), P(1, 1), P(1, 1, true), P(-1, 1, true), 0, uy / r, uz / r, col, ka * 1.1, kb * 1.1)
    quad(P(-1, -1), P(1, -1), P(1, -1, true), P(-1, -1, true), 0, -uy / r, -uz / r, col, ka * 0.6, kb * 0.6)
    quad(P(1, -1), P(1, 1), P(1, 1, true), P(1, -1, true), 1, 0, 0, col, ka * 0.85, kb * 0.85)
    quad(P(-1, -1), P(-1, 1), P(-1, 1, true), P(-1, -1, true), -1, 0, 0, col, ka * 0.85, kb * 0.85)
  end
  local up = F.y1 > F.y0
  local N = F.steps
  local rise, run = (F.y1 - F.y0) / N, (F.z1 - F.z0) / N
  -- the light along the flight: shade = { first step, end, the part of the flight it takes }
  local function K(i) return F.shade[1] + (F.shade[2] - F.shade[1]) * math.min(1, math.max(0, i - 1) / N / F.shade[3]) end
  local s = run > 0 and 1 or -1
  local rz = up and -s or s -- the way the risers face
  local x0, x1 = F.x0, F.x1
  for i = 1, N do
    local za, zb = F.z0 + run * (i - 1), F.z0 + run * i
    local y, yp = F.y0 + rise * i, F.y0 + rise * (i - 1)
    local k = K(i)
    -- the riser (darker at its foot)
    local lo, hi = math.min(y, yp), math.max(y, yp)
    quad({ x0, lo, za }, { x1, lo, za }, { x1, hi, za }, { x0, hi, za }, 0, 0, rz, F.riser, k * 0.7, k)
    -- the tread: bright at its open edge, dark in the corner under the next riser
    local zo, zc = up and za or zb, up and zb or za
    quad({ x0, y, zo }, { x1, y, zo }, { x1, y, zc }, { x0, y, zc }, 0, 1, 0, F.tread, k * 1.06, k * 0.78)
    -- its worn yellow edge (a lip proud of the riser below)
    local e = 0.45 * rz
    box(x0 + 0.3, y - 0.45, math.min(zo + e, zo - e), x1 - 0.3, y + 0.12, math.max(zo + e, zo - e), F.nose, k)
    if up then -- the open side under the step, down to the hall's floor, with a panel seam every other step
      local k2 = (i % 2 == 0) and 0.9 or 1
      quad({ x1, F.y0, za }, { x1, F.y0, zb }, { x1, y, zb }, { x1, y, za }, 1, 0, 0, F.side, 0.62 * k2, 0.95 * k2)
    end
  end
  if up then
    -- the landing under the ceiling, its side, and the lit doorway to the floor above
    quad({ x0, F.y1, F.z1 }, { x1, F.y1, F.z1 }, { x1, F.y1, F.land }, { x0, F.y1, F.land }, 0, 1, 0, F.tread, 1.1, 0.95)
    quad({ x1, F.y0, F.z1 }, { x1, F.y0, F.land }, { x1, F.y1, F.land }, { x1, F.y1, F.z1 }, 1, 0, 0, F.side, 0.6, 0.95)
    local cx, w = (x0 + x1) / 2, 6
    quad({ cx - w, F.y1, F.land + 0.15 }, { cx + w, F.y1, F.land + 0.15 }, { cx + w, F.ceil, F.land + 0.15 }, { cx - w, F.ceil, F.land + 0.15 }, 0, 0, 1, { 255, 196, 110 }, 1.0, 0.75)
    for _, sx in ipairs({ -1, 1 }) do box(cx + sx * (w + 0.7) - 0.7, F.y1, F.land, cx + sx * (w + 0.7) + 0.7, F.ceil, F.land + 1.4, F.steel, 0.95) end
    -- the string: a steel plate that follows the steps along the open side
    bar(x1 + 0.1, F.y0 + rise * 0.6, F.z0, F.y1 + rise * 0.3, F.z1, 0.7, F.steel, 0.9, 1.0)
  else
    -- the edge you step off: a steel strip in the lounge's floor
    box(x0 + 0.3, F.y0 - 0.5, F.z0 - 0.9 * s, x1 - 0.3, F.y0 + 0.16, F.z0 + 0.35 * s, F.nose, 1.0)
  end
  -- the hand rail: posts on every third step, a sloping bar (the hall's is cut at the ceiling line like the walls)
  local rx = up and x1 - 0.9 or x0 + 1.2
  local H = 8.6
  local function top(i) return F.y0 + rise * i + H end
  local last = N
  if up then while last > 1 and top(last) > F.ceil do last = last - 1 end end
  local function zm(i) return F.z0 + run * (i - 0.5) end
  for i = 1, last, 3 do
    local y, z, k = F.y0 + rise * i, zm(i), K(i)
    box(rx - 0.4, y, z - 0.4, rx + 0.4, top(i), z + 0.4, F.steel, k)
  end
  bar(rx, top(1), zm(1), top(last), zm(last), 0.5, F.steel, K(1), K(last))
  bar(rx, top(1) - H * 0.5, zm(1), top(last) - H * 0.5, zm(last), 0.3, F.steel, K(1), K(last))
  return v, n / 12
end

function M.build(flight)
  local v, n = M.verts(flight)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.builds = M.stats.builds + 1
  return ok and mesh or nil, n
end

-- ---- the walk ----------------------------------------------------------------------------------------------------------
-- tri = DiscColl.tri -> floor triangles, wall triangles
function M.coll(flight, tri)
  local F = M.get(flight)
  local floors, walls = {}, {}
  local function quad(out, a, b, c, d)
    out[#out + 1] = tri(a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3])
    out[#out + 1] = tri(a[1], a[2], a[3], c[1], c[2], c[3], d[1], d[2], d[3])
  end
  local rise = (F.y1 - F.y0) / F.steps
  local ya, yb = F.y0 + rise * 0.5, F.y1 + rise * 0.5
  -- (the ramp stops at the last tread's level: the half step past it is flat)
  local zt = F.z0 + (F.z1 - F.z0) * (F.steps - 0.5) / F.steps
  quad(floors, { F.x0, ya, F.z0 }, { F.x1, ya, F.z0 }, { F.x1, F.y1, zt }, { F.x0, F.y1, zt })
  local ze = F.land or F.z1
  quad(floors, { F.x0, F.y1, zt }, { F.x1, F.y1, zt }, { F.x1, F.y1, ze }, { F.x0, F.y1, ze })
  if yb > ya then -- up: the open side is shut (nobody walks into it from the hall, nobody steps off it)
    quad(walls, { F.x1, F.y0 - 2, F.z0 }, { F.x1, F.y0 - 2, ze }, { F.x1, F.y1 + 20, ze }, { F.x1, F.y1 + 20, F.z0 })
  end
  M.stats.colls = M.stats.colls + 1
  return floors, walls
end

-- a save made where a flight now stands (E3's hall: the floor north of the old pit) must not leave Wes inside it: under the
-- treads -> the flight's own near end. P1Backdrop.tick, rooms with a flight only (a few compares a frame).
function M.keep(f, flight)
  local F, p = M.get(flight), f and f.player
  if not (F and p and p.x and p.z) then return false end
  if p.x <= F.x0 or p.x >= F.x1 then return false end
  local ze = F.land or F.z1
  if p.z <= math.min(F.z0, ze) or p.z >= math.max(F.z0, ze) then return false end
  if (p.y or 0) >= M.yAt(F, p.z) - 4.5 then return false end
  p.x, p.y, p.z = F.near[1], F.near[2], F.near[3]
  M.stats.kept = (M.stats.kept or 0) + 1
  return true
end

return M
