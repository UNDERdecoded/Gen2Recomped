-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROADS-DRESS (tag "-- roaddress1"; user 2026-12-31: "the new places in road 1 and other roads need to be polished and fit the game and they look
-- too basic and bare"): THE PAINTED GROUND of the filled places, for every road. PURE: the terrain worker runs it (Terrain.segment calls M.install,
-- Terrain.mesh asks seg.dress1). A segment def carries dress1 = { place, ... }, made by road/RoadMore1 from a site's `ground` (road units):
--   { x, z, r (nothing is painted outside), seed,
--     ways = { { w = 40, { x, z }, { x, z }, ... } }     a worn way: trodden earth, ragged edges, a pale middle, darker rims
--     soil = { { x, z, r } }  trampled earth (a camp, a door)       wet = { { x, z, r } }  dark damp earth      grass = { { x, z, r } }  green on sand
--     pools = { "<pool id>" }  damp earth round that water          vale = "<vale id>" / mesa = "<mesa id>"  rubble at its wall's foot, layers on the wall
--     green = true  (grass land: bare spots and lush spots in it, moss down the walls)   cover = 1..4  how much thicker the small plants stand }
-- How it is drawn: every place has ONE PICTURE of its floor, painted by the GPU with the shader of Hollowmere's painted ground
-- (ground/GroundPaint: earth, gravel, grass, trails, flagstones, wet, moss at the rock's foot, all per pixel) from distance fields of the
-- data above. It lies on the land's OWN triangles (Terrain.mesh, one more blended part a near chunk; nothing over or under them), fades out
-- by its alpha, and is made a little a frame when the place comes near (M.tick). The far steps wear the same colours at their own points.
-- The walls get layers and moss (vertex colours on the rock picture). `look` = { earth = {..}, ... } over M.LOOKS[green | sand].
-- A way may say kind = "stone" (flagstones). `base` = how much of an open place's own ground is painted (0 .. 1).

local M = {}
M.ON = os.getenv("ROADDRESS1") ~= "0"
M.LIFT = 0.35
M.G = 5              -- the fields' grid (u)
M.LOOKS = { -- 0 .. 1
  green = { earth = { 0.62, 0.50, 0.34 }, earth2 = { 0.52, 0.41, 0.27 }, rock = { 0.62, 0.48, 0.38 }, gravel = { 0.68, 0.57, 0.42 }, sand = { 0.76, 0.64, 0.45 }, stone = { 0.74, 0.68, 0.56 }, stone2 = { 0.64, 0.56, 0.45 },
    moss = { 0.36, 0.44, 0.18 }, grass = { 0.31, 0.43, 0.17 }, grass2 = { 0.46, 0.51, 0.25 }, damp = { 0.34, 0.28, 0.19 }, wall = { 0.7, 0.5, 0.4 } },
  sand = { earth = { 0.83, 0.65, 0.43 }, earth2 = { 0.74, 0.55, 0.36 }, rock = { 0.73, 0.49, 0.35 }, gravel = { 0.80, 0.63, 0.45 }, sand = { 0.90, 0.75, 0.52 }, stone = { 0.84, 0.70, 0.52 }, stone2 = { 0.74, 0.58, 0.42 },
    moss = { 0.60, 0.52, 0.28 }, grass = { 0.55, 0.55, 0.26 }, grass2 = { 0.70, 0.64, 0.34 }, damp = { 0.46, 0.36, 0.25 }, wall = { 0.7, 0.5, 0.4 } },
}
M.stats = { places = 0, tris = 0 }
local sqrt, floor, abs, min, max = math.sqrt, math.floor, math.abs, math.min, math.max
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
-- palette (brightness of the land's own colours; divided by the maps' mean when drawn)
M.WALLC = { green = { 150, 104, 76 }, red = { 176, 104, 72 } }
M.C = {
  way = { 196, 158, 112 }, wayMid = { 216, 182, 138 }, wayGreen = { 158, 126, 84 }, wayGreenMid = { 184, 152, 106 },
  damp = { 92, 78, 52 }, mud = { 66, 58, 42 }, bare = { 150, 124, 78 }, lush = { 74, 118, 50 }, moss = { 82, 116, 56 }, dry = { 170, 166, 92 },
}

function M.install(s, def, T)
  if not M.ON or type(def.dress1) ~= "table" or #def.dress1 == 0 then return end
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local V = require("src.colosseum.plus.road.RoadVale1")
  local vn = require("src.colosseum.plus.polish.FloorTex2").vn
  local L = {}
  for i, p in ipairs(def.dress1) do
    local q = { d = p, x = p.x, z = p.z, r = p.r or 300, seed = (p.seed or i) * 7 + 3, pools = {} }
    for _, id in ipairs(p.pools or {}) do for _, pl in ipairs(s.water and s.water.pools or {}) do if pl.def and pl.def.id == id then q.pools[#q.pools + 1] = pl end end end
    for _, v in ipairs(def.vales or {}) do if v.id == p.vale then q.vale = v; q.r = max(q.r, v.r * 1.25 + 160) end end
    for _, v in ipairs(def.mesas or {}) do if v.id == p.mesa then q.mesa = v; q.r = max(q.r, v.r * 1.25 + 90 + (v.stair and (v.stair.w or 90) or 0)) end end
    -- the picture's square (road units)
    local pr = q.vale and max(p.r or 0, q.vale.r * 1.12 + 20) or q.mesa and q.mesa.r * 1.15 + 10 or (p.r or 300) + 50
    for _, w in ipairs(q.vale and p.ways or {}) do for _, e in ipairs(w) do pr = max(pr, abs(e[1] - p.x) + 60, abs(e[2] - p.z) + 60) end end
    q.pr = pr
    q.tex = 100 + i
    q.name = ("plusroaddress_%d_%d"):format(p.x, p.z)
    require("src.colosseum.plus.road.TerrainTex").NAMES[q.tex] = q.name
    L[i] = q
  end
  local D = { list = L }
  s.dress1 = D
  M.stats.places = #L
  function D.at(x, z)
    for i = 1, #L do local q = L[i]; local dx, dz = x - q.x, z - q.z; if dx * dx + dz * dz < q.r * q.r then return q end end
  end
  local function rockAt(wx, wz)
    local k = T.KIND.rock
    local c = (s.tint and s.tint[k]) or T.COLOURS[k]
    if s.biomeTint then c = s.biomeTint(k, wx, wz, c) or c end
    return c
  end
  D.rockAt = rockAt
  local function wayD(w, x, z) -- distance to the way, along it nothing else is needed
    local best = 1e9
    for i = 1, #w - 1 do
      local ax, az, bx, bz = w[i][1], w[i][2], w[i + 1][1], w[i + 1][2]
      local dx, dz = bx - ax, bz - az
      local t = ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)
      if t < 0 then t = 0 elseif t > 1 then t = 1 end
      local ex, ez = x - ax - dx * t, z - az - dz * t
      local d = ex * ex + ez * ez
      if d < best then best = d end
    end
    return sqrt(best)
  end
  -- the paint at a road point: earth (alpha, r, g, b), grass (alpha, r, g, b)
  function D.paint(q, x, z)
    local p, C, sd = q.d, M.C, q.seed
    local n1, n2, n3 = vn(x, z, 23, sd), vn(x, z, 64, sd + 1), vn(x, z, 150, sd + 2)
    local wob = (n1 - 0.5) * 16 + (n2 - 0.5) * 22
    local ea, er, eg, eb = 0, 0, 0, 0
    local function lay(a, c, k)
      if a <= 0 then return end
      k = k or 1
      if ea <= 0 then ea, er, eg, eb = a, c[1] * k, c[2] * k, c[3] * k; return end
      local o = a + ea * (1 - a)
      er, eg, eb = (c[1] * k * a + er * ea * (1 - a)) / o, (c[2] * k * a + eg * ea * (1 - a)) / o, (c[3] * k * a + eb * ea * (1 - a)) / o
      ea = o
    end
    local fade = sstep(q.r, q.r - 70, sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2))
    -- bare spots in the grass
    local out = q.vale and V.dist(q.vale, x, z) > q.vale.r + 60
    if p.green and not out then lay(sstep(0.6, 0.74, n2 * 0.6 + n3 * 0.4) * 0.8, C.bare, 0.92 + 0.16 * n1) end
    -- the rubble at the wall's foot, darker right against it
    local foot = 0
    local v = q.vale or q.mesa
    if v then
      local d = V.dist(v, x, z)
      local u = q.vale and (v.r - d) or (d - v.r - V.FACE)
      if q.vale and d > v.r + 60 then u = d - (v.r + 2 * V.FACE + (v.rim or V.RIM)) end
      if u > -40 then
        foot = sstep(78, 6, u + wob * 1.5)
        if foot > 0 then
          local wx, wz = s.frame:toWorld(x, z)
          local rc = rockAt(wx, wz)
          lay(foot * 0.88, rc, 0.80 + 0.12 * n1 - 0.28 * sstep(26, 0, u + wob * 0.4))
        end
      end
    end
    for _, e in ipairs(p.soil or {}) do
      local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2)
      lay(sstep(e[3] + 16, e[3] * 0.55, d + wob) * 0.92, p.green and C.wayGreen or C.way, 0.86 + 0.2 * n1)
    end
    for _, w in ipairs(p.ways or {}) do
      local hw = (w.w or 40) / 2
      local d = wayD(w, x + (n2 - 0.5) * 16, z + (n3 - 0.5) * 20)
      if d < hw + 34 then
        local a = sstep(hw + 11, hw - 7, d + (n1 - 0.5) * 15)
        lay(a * 0.95, p.green and C.wayGreen or C.way, 0.86 + 0.14 * n1)
        lay(sstep(hw * 0.75, hw * 0.1, d + (n1 - 0.5) * 9) * 0.75, p.green and C.wayGreenMid or C.wayMid, 0.94 + 0.12 * n2)
      end
    end
    for _, e in ipairs(p.wet or {}) do
      local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2)
      lay(sstep(e[3] + 14, e[3] * 0.4, d + wob) * 0.85, C.damp, 0.9 + 0.2 * n1)
    end
    for _, pl in ipairs(q.pools) do
      local u = RR.poolD(pl, x, z) - pl.r
      if u < 70 then
        lay(sstep(52, 12, u + wob) * 0.9, C.damp, 0.94 + 0.2 * n1)
        lay(sstep(18, 2, u + wob * 0.35), C.mud, 0.9 + 0.2 * n1)
      end
    end
    local ga, gc, gk = 0, C.lush, 1
    if p.green and not out then ga = sstep(0.52, 0.7, n3 * 0.55 + (1 - n2) * 0.45) * 0.7; gk = 0.9 + 0.25 * n1 end
    for _, pl in ipairs(q.pools) do local u = RR.poolD(pl, x, z) - pl.r; ga = max(ga, sstep(120, 40, u + wob * 1.4) * sstep(4, 26, u + wob * 0.6) * 0.9) end
    for _, e in ipairs(p.grass or {}) do
      local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2)
      local a = sstep(e[3] + 22, e[3] * 0.45, d + wob * 1.5) * 0.95
      if a > ga then ga = a; gc = n2 > 0.55 and C.dry or C.lush end
    end
    ea = ea * fade
    return ea, er, eg, eb, ga * (1 - ea) * fade, gc[1] * gk, gc[2] * gk, gc[3] * gk
  end
  -- what the picture is painted from: signed distances (trail, path; under 0 = on it), grass, wet, the rock's foot (0 at it), how much is painted
  function D.field(q, x, z)
    local p, sd = q.d, q.seed
    local n2, n3 = vn(x, z, 64, sd + 1), vn(x, z, 150, sd + 2)
    local trail, path, wet, rk, a = 14, 14, 0, 1, 0
    local grass = p.green and 0.40 + 0.9 * sstep(0.30, 0.62, n2 * 0.5 + n3 * 0.5) or 0
    local v = q.vale or q.mesa
    if v then
      local d = V.dist(v, x, z)
      if q.vale then
        a = 1 - sstep(v.r + 100, v.r + 124, d)
        if d < v.r + 30 then rk = min(1, max(0, (v.r - 14 - d) / 60)) end
        if d > v.r + 60 then rk = min(1, max(0, (d - (v.r + 2 * V.FACE + (v.rim or V.RIM)) - 14) / 60)); grass = 0 end
        for _, cl in ipairs(v.clefts or {}) do -- (in the way through the wall its own two sides are the rock)
          local ca = math.rad(cl.a or 0)
          local ux, uz = math.sin(ca), math.cos(ca)
          local al, ac = (x - v.x) * ux + (z - v.z) * uz, abs((x - v.x) * uz - (z - v.z) * ux)
          if al > 0 and ac < (cl.w or 84) / 2 + 4 and d > v.r - 74 and d < v.r + 150 then rk = max(rk, min(1, ((cl.w or 84) / 2 - ac) / 34)); if d > v.r + 60 then rk = 1 end end
        end
      else a = 1 - sstep(v.r - 8, v.r + 6, d) end
    elseif (p.base or 0) > 0 then a = p.base * sstep(q.pr - 10, q.pr - 90, sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2)) end
    for _, w in ipairs(p.ways or {}) do
      local d = wayD(w, x + (n2 - 0.5) * 14, z + (n3 - 0.5) * 18) - (w.w or 40) / 2
      if w.kind == "stone" then path = min(path, d) else trail = min(trail, d) end
      a = max(a, sstep(26, 2, d))
    end
    for _, e in ipairs(p.soil or {}) do
      local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2) - e[3]
      if e.kind == "stone" then path = min(path, d) end
      grass = grass * sstep(-14, 20, d); a = max(a, sstep(24, -4, d))
      if e.kind ~= "stone" then trail = min(trail, d + 10) end
    end
    for _, e in ipairs(p.grass or {}) do local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2) - e[3]; local k = sstep(18, -e[3] * 0.4, d); grass = max(grass, k); a = max(a, sstep(20, -8, d)) end
    for _, e in ipairs(p.wet or {}) do local d = sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2) - e[3]; wet = max(wet, sstep(6, -e[3] * 0.7, d) * 0.5); a = max(a, sstep(22, -6, d)) end
    for _, pl in ipairs(q.pools) do
      local u = RR.poolD(pl, x, z) - pl.r
      wet = max(wet, 0.38 * sstep(34, -2, u)); a = max(a, sstep(95, 50, u))
      if u > 8 then grass = max(grass, sstep(100, 45, u) * 0.95) else grass = grass * sstep(-6, 12, u) end
      if u < 14 then trail = max(trail, 14 - u) end
    end
    a = a * sstep(q.pr - 44, q.pr - 96, max(abs(x - q.x), abs(z - q.z)) + (n2 - 0.5) * 30) -- (never cut off by the picture's own square)
    return trail, path, grass, wet, rk, a
  end
  -- the wall at a road point and height: how much moss, how dark the layer
  function D.wall(q, x, z, y)
    local sd = q.seed
    local bend = (vn(x, z, 120, sd + 5) - 0.5) * 26
    local h = y + bend
    local band = vn(h, 0, 17, sd + 6) * 0.65 + vn(h, 40, 7, sd + 7) * 0.35
    local streak = vn(x, z, 26, sd + 8) * 0.6 + vn(x, z, 70, sd + 9) * 0.4
    return band, streak
  end
  -- all steps: the land's own colour at a grid point
  function D.col(c, wx, wz, kind)
    local x, z = s.frame:toLocal(wx, wz)
    local q = D.at(x, z)
    if not q or kind == T.KIND.water then return c end
    local inv = 1 / 0.86
    if kind == T.KIND.rock then
      if not (q.vale or q.mesa) then return c end
      local b = 0.86 + 0.24 * vn(x, z, 46, q.seed + 8)
      return { min(255, c[1] * b), min(255, c[2] * b), min(255, c[3] * b) }
    end
    local a, r, g, b, ga, gr, gg, gb = D.paint(q, x, z)
    a, ga = a * 0.85, ga * 0.6
    local o = { c[1], c[2], c[3] }
    if ga > 0 then o[1], o[2], o[3] = o[1] + (gr * inv - o[1]) * ga, o[2] + (gg * inv - o[2]) * ga, o[3] + (gb * inv - o[3]) * ga end
    if a > 0 then o[1], o[2], o[3] = o[1] + (r * inv - o[1]) * a, o[2] + (g * inv - o[2]) * a, o[3] + (b * inv - o[3]) * a end
    for i = 1, 3 do o[i] = max(0, min(255, o[i])) end
    return o
  end
  -- the small plants (road/Foliage1): thicker in a place, none on a way or on trampled earth
  function D.cover(x, z)
    local q = D.at(x, z)
    if not q then return 1, 0 end
    local ea, _, _, _, ga = D.paint(q, x, z)
    local k = (q.d.cover or 1) * (q.d.green and 1 or 0.4 + ga)
    for _, pl in ipairs(q.pools) do local u = RR.poolD(pl, x, z) - pl.r; if u > 0 then k = k * (1 + 1.6 * sstep(90, 20, u)) end end
    if q.d.green or ga > 0.3 then k = k * (1 + ga) end
    return k * (1 - sstep(0.35, 0.8, ea)), ea
  end
  function D.bare(x, z) local q = D.at(x, z); if not q then return false end return (D.paint(q, x, z)) > 0.62 end

  -- full detail: the finer triangles. ovPart(map, kind) -> { verts, n }; H(i, j) heights; TT, units as in Terrain.mesh
  function D.mesh(ch, H, ovPart, units, steepOf)
    local N, S = T.N, T.STEP
    local x0, z0 = ch.x0, ch.z0
    local inv = 1 / 0.86
    local EARTH, GRASS, ROCK = 3, 6, 4
    local U = { [EARTH] = units(EARTH), [GRASS] = units(GRASS), [ROCK] = units(ROCK) }
    if s.texk and s.texk[1] == 5 then GRASS = nil end -- (snow: no grass)
    local fr = s.frame
    local parts = {}
    local function vert(tk, p, a, r, g, b, side)
      local P = parts[tk]
      if not P then P = ovPart(tk, tk == GRASS and T.KIND.green or tk); parts[tk] = P end
      local v, n = P.verts, P.n
      local ux, uz = p.lx, p.lz
      if side == 1 then ux, uz = uz, p.y elseif side == 2 then uz = p.y end
      v[n + 1], v[n + 2], v[n + 3] = p.x + p.nx * M.LIFT, p.y + p.ny * M.LIFT, p.z + p.nz * M.LIFT
      v[n + 4], v[n + 5] = ux / U[tk], uz / U[tk]
      v[n + 6], v[n + 7], v[n + 8], v[n + 9] = max(0, min(255, r * inv)), max(0, min(255, g * inv)), max(0, min(255, b * inv)), max(0, min(255, a * 255))
      v[n + 10], v[n + 11], v[n + 12] = p.nx, p.ny, p.nz
      P.n = n + 12
    end
    local NC = {}
    local function normal(i, j)
      local k = j * N + i + 1
      local c = NC[k]
      if not c then
        local nx, ny, nz = H(i - 1, j) - H(i + 1, j), 2 * S, H(i, j - 1) - H(i, j + 1)
        local l = sqrt(nx * nx + ny * ny + nz * nz)
        c = { nx / l, ny / l, nz / l }
        NC[k] = c
      end
      return c
    end
    local tris = 0
    -- a wall's triangle in the layered rock (M.wallImage), upright, its own corners
    local function wall(q, a, b, c, side)
      local clx, clz = fr:toLocal(x0 + a[1] * S, z0 + a[2] * S)
      local tk = q.d.green and (q.mesa or V.dist(q.vale, clx, clz) < q.vale.r + 60 or q.d.greenOut) and 90 or 91 -- (outside a green valley in dry land the wall is the land's rock)
      local P = parts[tk]
      if not P then P = ovPart(tk, T.KIND.rock); parts[tk] = P end
      local v = P.verts
      for _, p in ipairs({ a, b, c }) do
        local n = P.n
        local i, j = p[1], p[2]
        local x, z, y = x0 + i * S, z0 + j * S, H(i, j)
        local lx, lz = fr:toLocal(x, z)
        local nn = normal(i, j)
        local k = 200 + 55 * vn(lx, lz, 90, q.seed + 8)
        v[n + 1], v[n + 2], v[n + 3] = x, y, z
        v[n + 4], v[n + 5] = (side == 1 and lz or lx) / M.WALL_U, -y / M.WALL_U
        v[n + 6], v[n + 7], v[n + 8], v[n + 9] = k, k, k, 255
        v[n + 10], v[n + 11], v[n + 12] = nn[1], nn[2], nn[3]
        P.n = n + 12
      end
      tris = tris + 1
    end
    -- the picture on the land's own corners
    local full = {}
    D.full = full
    local function flat(q, i, j)
      local P = parts[q.tex]
      if not P then P = ovPart(q.tex, T.KIND.sand); parts[q.tex] = P end
      local v, n = P.verts, P.n
      local x, z = x0 + i * S, z0 + j * S
      local lx, lz = fr:toLocal(x, z)
      local nn = normal(i, j)
      v[n + 1], v[n + 2], v[n + 3] = x, H(i, j), z
      v[n + 4], v[n + 5] = max(0.002, min(0.998, (lx - q.x + q.pr) / (2 * q.pr))), max(0.002, min(0.998, (lz - q.z + q.pr) / (2 * q.pr)))
      v[n + 6], v[n + 7], v[n + 8], v[n + 9] = 255, 255, 255, 255
      v[n + 10], v[n + 11], v[n + 12] = nn[1], nn[2], nn[3]
      P.n = n + 12
    end
    for j = 0, N - 2 do
      for i = 0, N - 2 do
        local lx, lz = fr:toLocal(x0 + (i + 0.5) * S, z0 + (j + 0.5) * S)
        local q = D.at(lx, lz)
        if q then
          if not q.rc then
            local wx, wz = fr:toWorld(q.x, q.z)
            q.rc = rockAt(wx, wz)
            local t; for _, l in ipairs({ s.vales1 or {}, s.mesas1 or {} }) do for _, e in ipairs(l) do if e.def == q.vale or e.def == q.mesa or (q.vale and e.def.id == q.vale.id) or (q.mesa and e.def.id == q.mesa.id) then t = e end end end
            if t then q.topY = t.top(); q.lowY = t.floor or q.topY - 200 end
          end
          local s1, s2 = steepOf(i, j, i + 1, j, i, j + 1, 1), steepOf(i + 1, j + 1, i, j + 1, i + 1, j, -1)
          local wallOn = q.vale or q.mesa
          if s1 and wallOn then wall(q, { i, j }, { i, j + 1 }, { i + 1, j }, s1) end
          if s2 and wallOn then wall(q, { i + 1, j }, { i, j + 1 }, { i + 1, j + 1 }, s2) end
          local dx, dz = lx - q.x, lz - q.z
          if abs(dx) < q.pr - 24 and abs(dz) < q.pr - 24 and not (s1 and s2) then
            local va = 0
            if q.vale or (q.d.base or 0) > 0 then va = 1 else for _, o in ipairs({ { 0, 0 }, { 16, 16 }, { -16, 16 }, { 16, -16 }, { -16, -16 } }) do local _, _, _, _, _, a = D.field(q, lx + o[1], lz + o[2]); va = max(va, a) end end
            if va > 0.02 then
              if not s1 then flat(q, i, j); flat(q, i, j + 1); flat(q, i + 1, j); tris = tris + 1 end
              if not s2 then flat(q, i + 1, j); flat(q, i, j + 1); flat(q, i + 1, j + 1); tris = tris + 1 end
              if q.vale and not s1 and not s2 and V.dist(q.vale, lx, lz) < q.vale.r + 90 then full[j * N + i] = true
              elseif not q.vale and not s1 and not s2 then local _, _, _, _, _, fa = D.field(q, lx, lz); if fa > 0.2 then full[j * N + i] = true end end
            end
          end
        end
      end
    end
    M.stats.tris = M.stats.tris + tris
  end
end

-- ---- the pictures (main thread) -----------------------------------------------------------------------------------------------
-- a terrain chunk asks for its place's picture by name (TerrainTex.cache): an empty one at first, painted by M.tick when he comes near
M.img, M.jobs, M.done = {}, {}, {}
M.BUDGET, M.BUDGET_NEAR = 0.0015, 0.012 -- s a frame for the fields
M.stats.pictures, M.stats.fails, M.stats.ms = 0, 0, 0
local function small() local ok, l = pcall(function() return require("src.colosseum.plus.road.RoadVista").low() or require("src.colosseum.render.gfx.Gfx").caps().phone end); return ok and l or false end
function M.image(name)
  local e = M.img[name]
  if e then return e.im end
  local side = 600
  local rs = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local d = rs and rs.state and rs.state.seg and rs.state.seg.dress1
  if d then for _, q in ipairs(d.list) do if q.name == name then side = q.pr * 2 end end end
  local n = min(2048, math.ceil(side * 2.6 / 64) * 64)
  if small() then n = min(1024, math.ceil(n / 128) * 64) end
  pcall(function() n = min(n, love.graphics.getSystemLimits().texturesize) end)
  local im = love.graphics.newImage(love.image.newImageData(n, n), { mipmaps = true })
  im:setFilter("linear", "linear"); im:setWrap("clamp", "clamp")
  pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
  M.img[name] = { im = im, n = n }
  return im
end
-- the wall's picture: layered rock (beds of uneven height and tone, a shadow under every ledge, joints, grit), moss on the green one. Tiles
-- both ways; painted once by the GPU for all places of a look
M.WALL_U = 256
require("src.colosseum.plus.road.TerrainTex").NAMES[90] = "plusroadwall_green"
require("src.colosseum.plus.road.TerrainTex").NAMES[91] = "plusroadwall_red"
M.WALLPIC = { green = { 0.60, 0.42, 0.30, 0.45, 0.31, 0.23, 0.70, 0.53, 0.38, 1 }, red = { 0.72, 0.43, 0.30, 0.56, 0.31, 0.22, 0.86, 0.60, 0.42, 0 } }
local WFRAG = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
uniform HP Image rnd; uniform vec3 ca, cb, cc; uniform float green;
vec4 R(HP vec2 c, float s) { c = mod(c + vec2(s * 17.0, s * 31.0), 256.0); return Texel(rnd, (c + 0.5) / 256.0); }
float N(HP vec2 p, HP vec2 n, float s) { HP vec2 q = p * n; HP vec2 i = floor(q); vec2 f = q - i; f = f * f * (3.0 - 2.0 * f);
  float a = R(mod(i, n), s).x, b = R(mod(i + vec2(1.0, 0.0), n), s).x, c = R(mod(i + vec2(0.0, 1.0), n), s).x, d = R(mod(i + vec2(1.0), n), s).x; return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
vec4 effect(vec4 col, Image t, vec2 uv, vec2 sc) {
  HP vec2 p = uv;
  float w = (N(p, vec2(3.0, 2.0), 1.0) - 0.5) * 0.060 + (N(p, vec2(9.0, 5.0), 2.0) - 0.5) * 0.022 + (N(p, vec2(31.0, 13.0), 3.0) - 0.5) * 0.007;
  HP float y = p.y + w; HP float b = y * 13.0; float bi = floor(b), f = b - bi; vec4 id = R(vec2(mod(bi, 13.0), 5.0), 4.0);
  // some beds are split again
  if (id.w > 0.45) { float c2 = 0.35 + 0.3 * id.x; if (f < c2) { f = f / c2; id = R(vec2(mod(bi, 13.0), 9.0), 6.0); } else f = (f - c2) / (1.0 - c2); }
  float g = N(p, vec2(64.0, 64.0), 7.0), m = N(p, vec2(12.0, 9.0), 8.0), v = N(p, vec2(40.0, 6.0), 9.0), fine = R(floor(p * 512.0), 10.0).x;
  vec3 c = mix(ca, cb, id.x); c = mix(c, cc, step(0.72, id.y) * 0.8);
  c *= 0.90 + 0.16 * (g - 0.5) + 0.22 * (m - 0.5) + 0.20 * (v - 0.5) + 0.07 * (fine - 0.5) + 0.06;
  c *= 1.0 + 0.24 * (1.0 - smoothstep(0.0, 0.16, f)) - 0.50 * smoothstep(0.74, 1.0, f);       // the ledge's lit edge, the shadow under it
  HP float jx = p.x * 9.0 + 7.0 * id.z + 0.5 * (N(p, vec2(16.0, 16.0), 11.0) - 0.5); float ji = floor(jx), jf = abs(jx - ji - 0.5) * 2.0; vec4 jr = R(vec2(mod(ji, 9.0), mod(bi, 13.0)), 12.0);
  c *= 1.0 - 0.45 * step(0.5, jr.x) * (1.0 - smoothstep(0.0, 0.07, 1.0 - jf)); c *= 0.92 + 0.14 * jr.y;
  if (green > 0.5) { float s = N(p, vec2(14.0, 2.0), 13.0) * 0.55 + N(p, vec2(37.0, 5.0), 14.0) * 0.30 + g * 0.22 + 0.22 * (1.0 - smoothstep(0.0, 0.5, f));
    c = mix(c, vec3(0.28, 0.36, 0.15) * (0.75 + 0.6 * g + 0.25 * (fine - 0.5)), smoothstep(0.56, 0.78, s) * 0.88); }
  return vec4(clamp(c, 0.0, 1.0), 1.0);
}
]]
M.wallImg = {}
function M.wallImage(name)
  if M.wallImg[name] then return M.wallImg[name] end
  local C = M.WALLPIC[name:match("_(%a+)$")] or M.WALLPIC.red
  local g = love.graphics
  local n = small() and 512 or 1024
  local rd = love.image.newImageData(256, 256)
  local rng = love.math.newRandomGenerator(815)
  rd:mapPixel(function() return rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255 end)
  local ir = g.newImage(rd); ir:setFilter("nearest", "nearest"); ir:setWrap("repeat", "repeat")
  local sh, cv = g.newShader(WFRAG), g.newCanvas(n, n, { dpiscale = 1 })
  local mesh = g.newMesh({ { 0, 0, 0, 0 }, { n, 0, 1, 0 }, { n, n, 1, 1 }, { 0, n, 0, 1 } }, "fan", "static")
  g.push("all")
  local ok, err = pcall(function()
    g.reset(); sh:send("rnd", ir); sh:send("ca", { C[1], C[2], C[3] }); sh:send("cb", { C[4], C[5], C[6] }); sh:send("cc", { C[7], C[8], C[9] }); sh:send("green", C[10])
    g.setCanvas(cv); g.setBlendMode("replace", "premultiplied"); g.setShader(sh); g.draw(mesh); g.setShader(); g.setCanvas()
  end)
  g.pop()
  if not ok then error(err, 0) end
  local im = g.newImage(cv:newImageData(), { mipmaps = true })
  im:setFilter("linear", "linear"); im:setWrap("repeat", "repeat")
  pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
  cv:release(); mesh:release(); ir:release(); sh:release()
  M.wallImg[name] = im
  return im
end
-- the shader of ground/GroundPaint with an alpha of its own (its two sources are read off its bake function: one kit, not two)
local function shader()
  if M.sh ~= nil then return M.sh or nil end
  M.sh = false
  local GP = require("src.colosseum.plus.ground.GroundPaint")
  local vert, frag = GP.VERT, GP.FRAG
  for i = 1, 60 do
    local _, v = debug.getupvalue(GP.bake, i)
    if type(v) == "string" then if v:find("vec4 effect", 1, true) then frag = frag or v elseif v:find("vec4 position", 1, true) then vert = vert or v end end
  end
  if not (vert and frag) then return nil end
  local a, b = "return vec4(clamp(c, 0.0, 1.0), 1.0);", "vec4 effect(vec4 col"
  local i, j = frag:find(a, 1, true)
  if not i then return nil end
  frag = frag:sub(1, i - 1) .. "float al = smoothstep(0.30, 0.70, Texel(fc, (wp + vec2(N(wp, 9.0, 51.0), N(wp, 9.0, 52.0)) * 3.0 - box.xy) * box.zw).r + 0.20 * N(wp, 21.0, 53.0) + 0.08 * N(wp, 3.6, 54.0)); return vec4(clamp(c, 0.0, 1.0), al);" .. frag:sub(j + 1)
  i = frag:find(b, 1, true)
  frag = frag:sub(1, i - 1) .. "uniform Image fc;\n" .. frag:sub(i)
  M.sh = love.graphics.newShader(vert .. "\n", frag)
  return M.sh
end
-- roadspeed1: the two things that took one long step at the first picture of a road (the shader's compile, the noise) are made at the road's load,
-- behind its fade (RoadMerge.build); kept for the next road
local noise
local function noiseData()
  if not noise then
    noise = love.image.newImageData(256, 256)
    local rng = love.math.newRandomGenerator(4711)
    noise:mapPixel(function() return rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255 end)
  end
  return noise
end
function M.warm(seg)
  if not (M.ON and seg and seg.dress1 and love and love.graphics and love.graphics.newShader) then return end
  pcall(shader); pcall(noiseData)
end
local function paint(D, q, e) -- a coroutine: the fields row by row, the picture strip by strip, then the image's own pixels
  local g = love.graphics
  local nf = math.ceil(2 * q.pr / M.G) + 1
  local da, db, dc = love.image.newImageData(nf, nf), love.image.newImageData(nf, nf), love.image.newImageData(nf, nf)
  local function b(x) return max(0, min(1, x)) end
  local x0, z0 = q.x - q.pr, q.z - q.pr
  for j = 0, nf - 1 do
    for i = 0, nf - 1 do
      local trail, path, grass, wet, rk, a = D.field(q, x0 + i * M.G, z0 + j * M.G)
      da:setPixel(i, j, 1, 1, b((trail + 14) / 28), b((path + 14) / 28))
      db:setPixel(i, j, b(grass), b(wet), b(rk), 0.5)
      dc:setPixel(i, j, b(a), 0, 0, 1)
    end
    coroutine.yield()
  end
  local sh = shader()
  if not sh then error("no shader") end
  local rd = noiseData() -- roadspeed1
  local ia, ib, ic, ir = g.newImage(da), g.newImage(db), g.newImage(dc), g.newImage(rd)
  for _, i in ipairs({ ia, ib, ic }) do i:setFilter("linear", "linear") end
  ir:setFilter("nearest", "nearest"); ir:setWrap("repeat", "repeat")
  local n, side = e.n, 2 * q.pr
  local cv = g.newCanvas(n, n, { dpiscale = 1 })
  local look = {}
  for k, v in pairs(M.LOOKS[q.d.green and "green" or "sand"]) do look[k] = q.d.look and q.d.look[k] or v end
  local K = 8
  for k = 0, K - 1 do
    coroutine.yield("gpu")
    local y0, y1 = n * k / K, n * (k + 1) / K
    local u0, u1 = side * k / K, side * (k + 1) / K
    local mesh = g.newMesh({ { 0, y0, 0, u0, 0, 0, 0, 1 }, { n, y0, side, u0, 0, 0, 0, 1 }, { n, y1, side, u1, 0, 0, 0, 1 }, { 0, y1, 0, u1, 0, 0, 0, 1 } }, "fan", "static")
    g.push("all")
    local ok, err = pcall(function()
      g.reset()
      local function send(key, ...) if sh:hasUniform(key) then sh:send(key, ...) end end
      send("rnd", ir); send("fa", ia); send("fb", ib); send("fc", ic)
      send("box", { -M.G / 2, -M.G / 2, 1 / (nf * M.G), 1 / (nf * M.G) }); send("shoreH", -9)
      for key, c in pairs(look) do send("c" .. key:sub(1, 1):upper() .. key:sub(2), c) end
      local P, S = {}, {}
      for i = 1, 8 do P[i], S[i] = { 0, 0, 1, 0 }, { 0, 0, 0, 0 } end
      send("planks", unpack(P)); send("plankS", unpack(S))
      g.setCanvas(cv); if k == 0 then g.clear(0, 0, 0, 0) end
      g.setBlendMode("replace", "premultiplied"); g.setShader(sh); g.setColor(1, 1, 1, 1); g.draw(mesh); g.setShader(); g.setCanvas()
    end)
    g.pop()
    mesh:release()
    if not ok then error(err, 0) end
  end
  -- roadspeed1: read back and handed over strip by strip (a 2,048 picture at once = 16 MB in one frame); its small versions with the last strip
  for k = 0, K - 1 do
    coroutine.yield("gpu")
    local y0, y1 = floor(n * k / K), floor(n * (k + 1) / K)
    local d = cv:newImageData(1, 1, 0, y0, n, y1 - y0)
    e.im:replacePixels(d, 1, 1, 0, y0, k == K - 1)
    d:release()
  end
  cv:release(); ia:release(); ib:release(); ic:release(); ir:release()
end
-- a road frame (RoadMore1.tick): px, pz in road units
function M.tick(seg, px, pz)
  local D = seg and seg.dress1
  if not M.ON or not D or not (love and love.graphics) then return end
  if M.seg ~= seg then -- (another road: its pictures go)
    M.seg, M.job = seg, nil
    local keep = {}
    for _, q in ipairs(D.list) do keep[q.name] = M.img[q.name] end
    M.img = keep
  end
  local j = M.job
  if not j then
    local best, bd
    for _, q in ipairs(D.list) do
      local e = M.img[q.name]
      if e and not e.done and not e.bad then local d = (q.x - px) ^ 2 + (q.z - pz) ^ 2; if not bd or d < bd then best, bd = q, d end end
    end
    if not best or bd > 3600 ^ 2 then return end
    j = { q = best, e = M.img[best.name], co = coroutine.create(paint), d = sqrt(bd) }
    M.job = j
  end
  local t0 = love.timer.getTime()
  local lim = (j.q.x - px) ^ 2 + (j.q.z - pz) ^ 2 < (j.q.pr + 500) ^ 2 and M.BUDGET_NEAR or M.BUDGET
  repeat
    local ok, what = coroutine.resume(j.co, D, j.q, j.e)
    if not ok then
      j.e.bad = true; M.job = nil; M.stats.fails = M.stats.fails + 1; M.lastError = what
      pcall(function() require("src.core.Logger").warn("road dress: %s: %s", j.q.name, tostring(what)) end)
      return
    end
    if coroutine.status(j.co) == "dead" then j.e.done = true; M.job = nil; M.stats.pictures = M.stats.pictures + 1; break end
    if what == "gpu" then break end
  until love.timer.getTime() - t0 > lim
  local ms = (love.timer.getTime() - t0) * 1000
  M.stats.ms = M.stats.ms + ms
  M.stats.worst = max(M.stats.worst or 0, ms)
end

return M
