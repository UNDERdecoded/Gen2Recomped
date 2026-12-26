-- Pure-Lua port of tools/blender/adventure_red_volume/volume_geometry.py for
-- the launcher's Adventure Red manga volume.  The dust jacket is ONE sheet:
-- back fore-edge -> back flat -> back spine corner -> spine -> front corner
-- -> front flat.  Book space: spine on the left (x<0), fore-edge at x=W,
-- front faces -Y, z up.  No LÖVE calls here, so it is unit-tested headless
-- (tools/test_adventure_red_volume_geometry.lua pins the Python numbers).
local Geo = {}

Geo.PARAMS = { -- = params.json (keep in sync; the parity test pins it)
  width = 1.0, height = 1.5, thickness = 0.26, board = 0.008, overhang = 0.006,
  spine_round = 0.07, page_inset = 0.009, wrap_steps = 16,
  red = { 158 / 255, 9 / 255, 9 / 255 }, page = { 0.93, 0.91, 0.86 },
}

local function rnd(v) return math.floor(v + 0.5) end

function Geo.section(P)
  local W, T, sr = P.width, P.thickness, P.spine_round
  local r = math.min(sr, T / 2) * 0.98
  local R = r + 0.0008
  local cx = -sr + r
  local ybc, yfc = T / 2 - r, -T / 2 + r
  local n = P.wrap_steps or 16
  local pts = { { W, T / 2 - r + R }, { cx, ybc + R } }
  for k = 1, n do
    local phi = math.rad(90 * k / n)
    pts[#pts + 1] = { cx - R * math.sin(phi), ybc + R * math.cos(phi) }
  end
  local spineStart = #pts
  pts[#pts + 1] = { cx - R, yfc }
  local spineEnd = #pts
  for k = 1, n do
    local phi = math.rad(90 * (1 - k / n))
    pts[#pts + 1] = { cx - R * math.sin(phi), yfc - R * math.cos(phi) }
  end
  local crease = #pts
  pts[#pts + 1] = { W, yfc - R }
  local s = { 0 }
  for i = 2, #pts do
    local dx, dy = pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2]
    s[i] = s[i - 1] + math.sqrt(dx * dx + dy * dy)
  end
  return { pts = pts, s = s, length = s[#s], backEnd = 2, spineStart = spineStart,
           spineEnd = spineEnd, crease = crease,
           z0 = -P.overhang * 0.3, z1 = P.height + P.overhang * 0.3 }
end

function Geo.jacketLayout(P, frontPx)
  frontPx = frontPx or 480
  local g = Geo.section(P)
  local s = g.s
  local scale = frontPx / (s[#s] - s[g.crease])
  local xb, xs, total = rnd(s[2] * scale), rnd(s[g.crease] * scale), rnd(s[#s] * scale)
  return { width = total, height = rnd((g.z1 - g.z0) * scale),
           back = { 0, xb }, wrap = { xb, xs },
           spineFace = { rnd(s[g.spineStart] * scale), rnd(s[g.spineEnd] * scale) },
           front = { xs, total }, scale = scale }
end

local function segNormal(a, b)
  local dx, dy = b[1] - a[1], b[2] - a[2]
  local l = math.sqrt(dx * dx + dy * dy)
  return dy / l, -dx / l
end

local function pointNormals(pts)
  local out = {}
  for i = 1, #pts do
    local nx, ny = 0, 0
    if i > 1 then local x, y = segNormal(pts[i - 1], pts[i]); nx, ny = nx + x, ny + y end
    if i < #pts then local x, y = segNormal(pts[i], pts[i + 1]); nx, ny = nx + x, ny + y end
    local l = math.sqrt(nx * nx + ny * ny)
    out[i] = { nx / l, ny / l }
  end
  return out
end

-- a quad as two triangles
local function quad(t, a, b, c, d)
  t[#t + 1] = a; t[#t + 1] = b; t[#t + 1] = c
  t[#t + 1] = a; t[#t + 1] = c; t[#t + 1] = d
end

-- one jacket span i0..i1: outer art surface, inner (endpaper) surface and
-- top/bottom rims, plus the fore-edge rim at i1; coordinates relative to `o`
local function span(P, g, nrm, i0, i1, o, art, solid, foreEdge)
  local pts, s, L, b = g.pts, g.s, g.length, P.board
  local red, page = P.red, P.page
  local white = { 1, 1, 1 }
  -- vertex: {x,y,z, u,v, nx,ny,nz, r,g,b,a}
  local function V(i, z, inner, col, nz, flip)
    local x, y = pts[i][1], pts[i][2]
    local nx, ny = nrm[i][1], nrm[i][2]
    if inner then x, y = x - nx * b, y - ny * b end
    local sgn = flip and -1 or 1
    local v = (z == g.z1) and 0 or 1
    if nz then nx, ny, sgn = 0, 0, 1 end
    return { x - o[1], y - o[2], z, s[i] / L, v, nx * sgn, ny * sgn, nz or 0,
             col[1], col[2], col[3], 1 }
  end
  for i = i0, i1 - 1 do
    quad(art, V(i, g.z0, false, white), V(i + 1, g.z0, false, white),
              V(i + 1, g.z1, false, white), V(i, g.z1, false, white))
    quad(solid, V(i + 1, g.z0, true, page, nil, true), V(i, g.z0, true, page, nil, true),
                V(i, g.z1, true, page, nil, true), V(i + 1, g.z1, true, page, nil, true))
    quad(solid, V(i, g.z1, false, red, 1), V(i + 1, g.z1, false, red, 1),
                V(i + 1, g.z1, true, red, 1), V(i, g.z1, true, red, 1))
    quad(solid, V(i + 1, g.z0, false, red, -1), V(i, g.z0, false, red, -1),
                V(i, g.z0, true, red, -1), V(i + 1, g.z0, true, red, -1))
  end
  if foreEdge then
    local a, c = pts[i1 - 1], pts[i1]
    local dx, dy = c[1] - a[1], c[2] - a[2]
    local l = math.sqrt(dx * dx + dy * dy)
    local function E(z, inner)
      local x, y = c[1], c[2]
      if inner then x, y = x - nrm[i1][1] * b, y - nrm[i1][2] * b end
      return { x - o[1], y - o[2], z, 0, 0, dx / l, dy / l, 0, red[1], red[2], red[3], 1 }
    end
    quad(solid, E(g.z0, false), E(g.z0, true), E(g.z1, true), E(g.z1, false))
  end
end

local function box(t, x0, x1, y0, y1, z0, z1, c)
  local f = {
    { { x0, y0, z0 }, { x1, y0, z0 }, { x1, y0, z1 }, { x0, y0, z1 }, { 0, -1, 0 } },
    { { x1, y1, z0 }, { x0, y1, z0 }, { x0, y1, z1 }, { x1, y1, z1 }, { 0, 1, 0 } },
    { { x1, y0, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x1, y0, z1 }, { 1, 0, 0 } },
    { { x0, y1, z0 }, { x0, y0, z0 }, { x0, y0, z1 }, { x0, y1, z1 }, { -1, 0, 0 } },
    { { x0, y0, z1 }, { x1, y0, z1 }, { x1, y1, z1 }, { x0, y1, z1 }, { 0, 0, 1 } },
    { { x0, y1, z0 }, { x1, y1, z0 }, { x1, y0, z0 }, { x0, y0, z0 }, { 0, 0, -1 } },
  }
  for _, q in ipairs(f) do
    local n, vs = q[5], {}
    for k = 1, 4 do
      vs[k] = { q[k][1], q[k][2], q[k][3], 0, 0, n[1], n[2], n[3], c[1], c[2], c[3], 1 }
    end
    quad(t, vs[1], vs[2], vs[3], vs[4])
  end
end

-- Triangle lists for the launcher mesh.  Front parts are relative to
-- `hinge` (the crease), so opening is one rotation about Z there.
function Geo.buildParts(P)
  local g = Geo.section(P)
  local nrm = pointNormals(g.pts)
  local W, H, T, b, sr, pi = P.width, P.height, P.thickness, P.board, P.spine_round, P.page_inset
  local hinge = { g.pts[g.crease][1], g.pts[g.crease][2] }
  local parts = { backArt = {}, frontArt = {}, backSolid = {}, frontSolid = {},
                  pages = {}, firstPage = {}, hinge = hinge,
                  bbox = { -sr - 0.001, W, -T / 2 - 0.001, T / 2 + 0.001, g.z0, g.z1 } }
  span(P, g, nrm, 1, g.crease, { 0, 0 }, parts.backArt, parts.backSolid, false)
  span(P, g, nrm, g.crease, #g.pts, hinge, parts.frontArt, parts.frontSolid, true)
  -- the back fore-edge rim (point 1) closes the back panel
  local a, c = g.pts[2], g.pts[1]
  local dx, dy = c[1] - a[1], c[2] - a[2]
  local l = math.sqrt(dx * dx + dy * dy)
  local function E(z, inner)
    local x, y = c[1], c[2]
    if inner then x, y = x - nrm[1][1] * b, y - nrm[1][2] * b end
    return { x, y, z, 0, 0, dx / l, dy / l, 0, P.red[1], P.red[2], P.red[3], 1 }
  end
  quad(parts.backSolid, E(g.z0, true), E(g.z0, false), E(g.z1, false), E(g.z1, true))
  -- page block and the first page printed on its front
  local yf = -T / 2
  box(parts.pages, sr * 0.6, W - pi, yf + b, T / 2 - b, pi, H - pi, P.page)
  local fx0, fx1, fz0, fz1 = sr * 0.6 + 0.01, W - pi - 0.01, pi + 0.01, H - pi - 0.01
  local y = yf + b - 0.0008
  quad(parts.firstPage,
    { fx0, y, fz0, 0, 1, 0, -1, 0, 1, 1, 1, 1 }, { fx1, y, fz0, 1, 1, 0, -1, 0, 1, 1, 1, 1 },
    { fx1, y, fz1, 1, 0, 0, -1, 0, 1, 1, 1, 1 }, { fx0, y, fz1, 0, 0, 0, -1, 0, 1, 1, 1, 1 })
  return parts
end

return Geo
