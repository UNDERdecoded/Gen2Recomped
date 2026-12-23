-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-SYSTEMS round 2 ("-- csys2"): the WALL CAP under a disc interior's open side.
--
-- The disc's interiors are cut away on the camera's side. The STAND's DINER (S1_shop_1F) is filmed by DAYNIGHT's raid
-- (44.5) on the room's own camera, which looks down past the floor's south edge: below it the disc draws nothing, so a
-- black band filled the bottom of every captain frame (sheet dn4_stand_captain4). A + session now draws, under such a
-- room, the CUT WALL the cutaway implies: a plinth along the floor's open edges (a top trim at the floor, a wainscot of
-- dark boards with batten lines, a base course) and the ground the building stands on far below - in the room's own wood
-- tones, so the frame ends in the building's section instead of the void.
-- Built from boxes (road/RoadGate.box, vertex colours) with CmdlFormat / CmdlMesh like P1Backdrop; nothing from the disc
-- is copied. No collision. Vanilla never runs this (DayNight.tick is a + session's).
-- csys4: a room with `tex` gets the cap in its OWN texture sheet (read at run time from the room mesh), a tread-plate porch
-- over the collision floor past the drawn one, the cut walls at that floor's edges and facades over its black outer wall faces.

local M = {}
M.OFF = false
M.stats = { builds = 0, wraps = 0, fails = 0 }
M.cache = setmetatable({}, { __mode = "k" })

-- per disc room: the open edges (z1 = south = the disc camera's side) and the tones (0-255)
M.ROOMS = {
  S1_shop_1F = { edges = { "s", "e", "w" }, depth = 120, trim = { 168, 104, 52 }, board = { 96, 54, 30 }, batten = { 70, 38, 22 },
    base = { 58, 40, 30 }, ground = { 34, 26, 22 }, sub = { 74, 50, 34 },
    -- csys4: the cut wall in the room's OWN material - rects of the room's texture atlas (pixels of the 1024 sheet, read at run
    -- time from the room mesh; nothing copied): { x0, y0, x1, y1, tile along u, tile up u, tint }. trim = the riveted rail the
    -- room's walls end in, panel = the riveted orange plate of its walls, base = the dark riveted footing, (ground = a sheet's
    -- sand, when a room lists one), deck = the tread plate of its doors (the porch the collision floor makes past the drawn floor)
    tex = { trim = { 305, 593, 463, 638, 36, 10, 1.0 }, panel = { 467, 448, 590, 536, 34, 24, 0.92 }, base = { 466, 355, 526, 428, 11, 13, 0.9 },
      deck = { 196, 2, 286, 120, 24, 31, 0.9 } }, -- (the ground far below stays the flat dark colour: a sheet's sand tiled that wide reads as a checkerboard - kit csys4 st4)
    stubs = true }, -- csys4: the room's black outer wall faces (the front-wall stubs) get a facade in the wall's plate (M.stubRuns)
}

-- csys4: the room's black OUTER wall faces (the disc never shows them: they are filled from one black texel of the atlas, with
-- dark vertex colours). The diner's front-wall stubs either side of the entrance read as black blocks from its own camera. A
-- face counts when it is vertical, opaque, in the wall band (bottom y - 10 .. y + 30, top y + 2 .. y + 40), is painted flat (its
-- UVs one point) or dark (vertex colour < STUB_DARK), and is on the floor's OUTER rim: no drawn floor at 3 / 6 / 10 / 14 u on
-- one side, floor on the other (a partition between two floors is left alone). Faces on one plane (same outward normal to
-- 2 deg, same offset to 0.5 u) are merged into runs -> { { ax, az, bx, bz, nx, nz, top } } (outward normal; a FACADE in the
-- wall material is drawn 0.3 u in front of each - M.build). The disc mesh itself is not changed.
M.STUB_DARK, M.FACADE_OUT = 0.15, 0.3
function M.stubRuns(room, inside, y, edges)
  local mesh, parts = room and room.mesh, room and room.parts
  if not (mesh and parts and mesh.getVertexMap and inside) then return {} end
  local want = {}
  for _, e in ipairs(edges or {}) do want[e] = true end
  local okM, map = pcall(mesh.getVertexMap, mesh)
  if not (okM and type(map) == "table") then return {} end
  local planes, order, faces = {}, {}, 0
  local function isIn(x, z) return inside(x, z) and true or false end
  for _, p in ipairs(parts) do
    if not p.translucent then
      for k = p.first, p.first + p.count - 1, 3 do
        local ia, ib, ic = map[k], map[k + 1], map[k + 2]
        if ic then
          local A, B, C = { mesh:getVertex(ia) }, { mesh:getVertex(ib) }, { mesh:getVertex(ic) }
          local ux, uy, uz = B[1] - A[1], B[2] - A[2], B[3] - A[3]
          local vx, vy, vz = C[1] - A[1], C[2] - A[2], C[3] - A[3]
          local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
          local l = math.sqrt(nx * nx + ny * ny + nz * nz)
          local h = math.sqrt(nx * nx + nz * nz)
          if l > 1e-6 and h > 1e-6 and math.abs(ny / l) < 0.3 then
            local br = ((A[6] or 0) + (A[7] or 0) + (A[8] or 0) + (B[6] or 0) + (B[7] or 0) + (B[8] or 0) + (C[6] or 0) + (C[7] or 0) + (C[8] or 0)) / 9
            local uvA = math.abs(((B[4] or 0) - (A[4] or 0)) * ((C[5] or 0) - (A[5] or 0)) - ((C[4] or 0) - (A[4] or 0)) * ((B[5] or 0) - (A[5] or 0)))
            local bot, top = math.min(A[2], B[2], C[2]), math.max(A[2], B[2], C[2])
            local flat = br < M.STUB_DARK or uvA < 1e-7
            if bot <= y + 30 and bot >= y - 10 and top <= y + 40 and top > y + 2 then -- (a raised floor's riser runs on down under the floor)
              local cx, cz = (A[1] + B[1] + C[1]) / 3, (A[3] + B[3] + C[3]) / 3
              local hx, hz = nx / h, nz / h
              local pos, neg, posFar, negFar = false, false, false, false
              for _, d in ipairs({ 3, 6, 10, 14 }) do
                if isIn(cx + hx * d, cz + hz * d) then pos = true end
                if isIn(cx - hx * d, cz - hz * d) then neg = true end
              end
              for _, d in ipairs({ 20, 28, 36, 48 }) do -- (an outer side has no floor far out either: a bench's or counter's side has)
                if isIn(cx + hx * d, cz + hz * d) then posFar = true end
                if isIn(cx - hx * d, cz - hz * d) then negFar = true end
              end
              if pos ~= neg and not (pos and negFar) and not (neg and posFar) then
                faces = faces + 1
                if pos then hx, hz = -hx, -hz end -- outward = the side with no floor
                local ang = math.floor(math.deg(math.atan2(hx, hz)) / 2 + 0.5)
                local off = math.floor((cx * hx + cz * hz) * 2 + 0.5)
                local key = ang .. "_" .. off
                local pl = planes[key]
                if not pl then pl = { hx = hx, hz = hz, off = off / 2, segs = {}, all = {} }; planes[key] = pl end
                local tx, tz = -hz, hx -- along the plane
                local a0, a1 = 1e9, -1e9
                for _, V in ipairs({ A, B, C }) do local a = V[1] * tx + V[3] * tz; a0, a1 = math.min(a0, a), math.max(a1, a) end
                -- every rim face of the plane gives the wall's top there (the upper band fades orange -> black from the texture
                -- itself: the facade runs up to the wall's top); the black / flat ones make the runs
                pl.all[#pl.all + 1] = { a0, a1, top }
                -- (a rim face turned to an open side - spec.edges - is covered too: its texture fades it to black there)
                if flat or (want.s and hz > 0.4) or (want.e and hx > 0.4) or (want.w and hx < -0.4) or (want.n and hz < -0.4) then
                  if #pl.segs == 0 then order[#order + 1] = key end
                  pl.segs[#pl.segs + 1] = { a0, a1, top }
                end
              end
            end
          end
        end
      end
    end
  end
  local out = {}
  for _, key in ipairs(order) do
    local pl = planes[key]
    table.sort(pl.segs, function(p, q) return p[1] < q[1] end)
    local cur
    local function flush()
      if cur and cur[2] - cur[1] > 0.5 then
        for _, s in ipairs(pl.all) do if s[2] > cur[1] + 0.25 and s[1] < cur[2] - 0.25 then cur[3] = math.max(cur[3], s[3]) end end
        local tx, tz = -pl.hz, pl.hx
        local ox, oz = pl.hx * pl.off, pl.hz * pl.off
        out[#out + 1] = { ox + tx * cur[1], oz + tz * cur[1], ox + tx * cur[2], oz + tz * cur[2], pl.hx, pl.hz, cur[3] }
      end
    end
    for _, s in ipairs(pl.segs) do
      if cur and s[1] <= cur[2] + 0.5 then cur[2] = math.max(cur[2], s[2]); cur[3] = math.max(cur[3], s[3])
      else flush(); cur = { s[1], s[2], s[3] } end
    end
    flush()
  end
  M.stats.stubFaces, M.stats.stubRuns = faces, #out
  return out
end

-- csys4: a box (M.boxes' tuple) in an atlas material: every side and the top tiled with the rect (tiles start at the top of a
-- side so the rail / rivet row lines up under the floor; a part tile takes the matching part of the rect). W, H = the atlas
-- size. Vertices as RoadGate's quads (12 numbers), colours 0-255 (tint x face shade).
local function tquad(v, p1, p2, p3, p4, t1, t2, t3, t4, n, c)
  for _, k in ipairs({ 1, 2, 3, 1, 3, 4 }) do
    local p = k == 1 and p1 or k == 2 and p2 or k == 3 and p3 or p4
    local t = k == 1 and t1 or k == 2 and t2 or k == 3 and t3 or t4
    local m = #v
    v[m + 1], v[m + 2], v[m + 3], v[m + 4], v[m + 5] = p[1], p[2], p[3], t[1], t[2]
    v[m + 6], v[m + 7], v[m + 8], v[m + 9] = c, c, c, 255
    v[m + 10], v[m + 11], v[m + 12] = n[1], n[2], n[3]
  end
end
local function rectUV(mat, W, H)
  local rx0, ry0, rx1, ry1 = mat[1] + 0.5, mat[2] + 0.5, mat[3] - 0.5, mat[4] - 0.5
  return function(fu, fv) return { (rx0 + (rx1 - rx0) * fu) / W, (ry0 + (ry1 - ry0) * fv) / H } end
end
-- one vertical side a -> b (outward normal nx, nz) from y0 up to y1, tiled with the rect from the top down
function M.texSide(v, ax, az, bx, bz, y0, y1, nx, nz, mat, W, H, shade)
  local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  if len < 1e-6 or y1 <= y0 then return end
  local tw, th, tint = mat[5], mat[6], mat[7] or 1
  local uv = rectUV(mat, W, H)
  local c = math.floor(255 * math.min(1, tint * (shade or 1)) + 0.5)
  local s = 0
  while s < len - 1e-6 do
    local s1 = math.min(len, s + tw)
    local fa, fb = s / len, s1 / len
    local pa = { ax + (bx - ax) * fa, 0, az + (bz - az) * fa }
    local pb = { ax + (bx - ax) * fb, 0, az + (bz - az) * fb }
    local ua = 0; local ub = (s1 - s) / tw
    local yt = y1
    while yt > y0 + 1e-6 do
      local yb = math.max(y0, yt - th)
      local vb = (yt - yb) / th
      tquad(v, { pa[1], yb, pa[3] }, { pb[1], yb, pb[3] }, { pb[1], yt, pb[3] }, { pa[1], yt, pa[3] },
        uv(ua, vb), uv(ub, vb), uv(ub, 0), uv(ua, 0), { nx, 0, nz }, c)
      yt = yb
    end
    s = s1
  end
end
-- a top at y over x0..x1 / z0..z1, tiled on the WORLD grid (tw in x, th in z: neighbouring strips line up)
function M.texTop(v, x0, z0, x1, z1, y, mat, W, H)
  local tw, th, tint = mat[5], mat[6], mat[7] or 1
  local uv = rectUV(mat, W, H)
  local c = math.floor(255 * math.min(1, tint) + 0.5)
  local x = x0
  while x < x1 - 1e-6 do
    local gx = math.floor(x / tw + 1e-9) * tw
    local xe = math.min(x1, gx + tw)
    local z = z0
    while z < z1 - 1e-6 do
      local gz = math.floor(z / th + 1e-9) * th
      local ze = math.min(z1, gz + th)
      local ua, ub, va, vb = (x - gx) / tw, (xe - gx) / tw, (z - gz) / th, (ze - gz) / th
      tquad(v, { x, y, ze }, { xe, y, ze }, { xe, y, z }, { x, y, z }, uv(ua, vb), uv(ub, vb), uv(ub, va), uv(ua, va), { 0, 1, 0 }, c)
      z = ze
    end
    x = xe
  end
end
function M.texBox(v, b, mat, W, H, opts)
  local cx, cz, y0, y1, hw, hd = b[1], b[2], b[3], b[4], b[5], b[6]
  local n0 = #v
  if not (opts and opts.topOnly) then
    M.texSide(v, cx - hw, cz + hd, cx + hw, cz + hd, y0, y1, 0, 1, mat, W, H, 0.86)
    M.texSide(v, cx + hw, cz + hd, cx + hw, cz - hd, y0, y1, 1, 0, mat, W, H, 0.92)
    M.texSide(v, cx + hw, cz - hd, cx - hw, cz - hd, y0, y1, 0, -1, mat, W, H, 0.86)
    M.texSide(v, cx - hw, cz - hd, cx - hw, cz + hd, y0, y1, -1, 0, mat, W, H, 0.92)
  end
  M.texTop(v, cx - hw, cz - hd, cx + hw, cz + hd, y1, mat, W, H)
  return (#v - n0) / 12
end

-- csys4: the room's atlas = the image of its largest opaque textured part (the diner's walls, floor and trims share one sheet)
function M.atlasOf(room)
  local best, bn
  for _, p in ipairs(room and room.parts or {}) do
    if p.image and not p.translucent and (not bn or p.count > bn) then best, bn = p.image, p.count end
  end
  return best
end

M.LEDGE_IN = 12 -- csys3: u the ledge runs back UNDER the drawn floor (hidden there by the floor; where the slab's skirt stands inside the sampled edge it is covered)
M.LEDGE = 12 -- csys3: u the ledge reaches past the drawn floor's edge (the walls stand at its outer side)
-- csys3: the floor's open EDGES from the collision (inside(x, z) = a floor within 3 u of y there), on a G u grid over the box:
-- a south edge where a floor cell has none south of it (z + G), east / west likewise; runs of equal edges merged. Returns
-- { { cx, cz, hw, hd, along } } with each wall just outside the edge (T thick). Only the edges listed in spec.edges.
function M.outline(spec, inside, x0, z0, x1, z1, G, T, lg) -- csys4: lg = the walls' offset past the edge instead of LEDGE, no ledges
  G, T = G or 2, T or 3
  local want = {}
  for _, e in ipairs(spec.edges or { "s" }) do want[e] = true end
  local nx, nz = math.floor((x1 - x0) / G), math.floor((z1 - z0) / G)
  local cell = {}
  local function at(i, j) if i < 0 or j < 0 or i >= nx or j >= nz then return false end; local k = j * nx + i; local v = cell[k]; if v == nil then v = inside(x0 + (i + 0.5) * G, z0 + (j + 0.5) * G) and true or false; cell[k] = v end; return v end
  local runs = {}
  local function merge(list, along)
    -- list: { { fixed, a0, a1 } } sorted; merge touching runs with the same fixed coordinate
    table.sort(list, function(p, q) if p[1] ~= q[1] then return p[1] < q[1] end; return p[2] < q[2] end)
    local cur
    for _, s in ipairs(list) do
      if cur and cur[1] == s[1] and math.abs(cur[3] - s[2]) < 1e-6 then cur[3] = s[3]
      else if cur then runs[#runs + 1] = { cur, along } end; cur = { s[1], s[2], s[3] } end
    end
    if cur then runs[#runs + 1] = { cur, along } end
  end
  local sx, ex, wx = {}, {}, {}
  for j = 0, nz - 1 do
    for i = 0, nx - 1 do
      if at(i, j) then
        local xa, za = x0 + i * G, z0 + j * G
        if want.s and not at(i, j + 1) then sx[#sx + 1] = { za + G + T / 2, xa, xa + G } end
        if want.e and not at(i + 1, j) then ex[#ex + 1] = { xa + G + T / 2, za, za + G } end
        if want.w and not at(i - 1, j) then wx[#wx + 1] = { xa - T / 2, za, za + G } end
      end
    end
  end
  local out = {}
  -- each wall also gets a LEDGE (out[k][6] = { cx, cz, hw, hd }): a band just under the floor top from 1 u inside the edge to
  -- LEDGE u out - the disc slab's skirt (its orange-to-black fading front faces) stands there and is covered from above
  local Lg = lg or M.LEDGE
  runs = {}; merge(sx, "x"); for _, r in ipairs(runs) do local s = r[1]; local e = s[1] - T / 2; out[#out + 1] = { (s[2] + s[3]) / 2, s[1] + Lg - T / 2, (s[3] - s[2]) / 2 + T / 2, T / 2, "x", { (s[2] + s[3]) / 2, e + (Lg - M.LEDGE_IN) / 2, (s[3] - s[2]) / 2 + T, (Lg + M.LEDGE_IN) / 2 } } end
  runs = {}; merge(ex, "z"); for _, r in ipairs(runs) do local s = r[1]; local e = s[1] - T / 2; out[#out + 1] = { s[1] + Lg - T / 2, (s[2] + s[3]) / 2, T / 2, (s[3] - s[2]) / 2 + T / 2, "z", { e + (Lg - M.LEDGE_IN) / 2, (s[2] + s[3]) / 2, (Lg + M.LEDGE_IN) / 2, (s[3] - s[2]) / 2 + T } } end
  runs = {}; merge(wx, "z"); for _, r in ipairs(runs) do local s = r[1]; local e = s[1] + T / 2; out[#out + 1] = { s[1] - Lg + T / 2, (s[2] + s[3]) / 2, T / 2, (s[3] - s[2]) / 2 + T / 2, "z", { e - (Lg - M.LEDGE_IN) / 2, (s[2] + s[3]) / 2, (Lg + M.LEDGE_IN) / 2, (s[3] - s[2]) / 2 + T } } end
  if lg then for _, r in ipairs(out) do r[6] = nil end end -- csys4
  return out
end

-- csys4: the deck's strips - per G u row of the box, the runs of cells with a floor (inside(x, z) at the cell centre) ->
-- { { x0, z0, x1, z1 } }
function M.deckStrips(inside, x0, z0, x1, z1, G)
  G = G or 4
  local out = {}
  local nx, nz = math.floor((x1 - x0) / G), math.floor((z1 - z0) / G)
  for j = 0, nz - 1 do
    local za = z0 + j * G
    local run
    for i = 0, nx do
      local inn = i < nx and inside(x0 + (i + 0.5) * G, za + G / 2)
      if inn and not run then run = i
      elseif not inn and run then out[#out + 1] = { x0 + run * G, za, x0 + i * G, za + G }; run = nil end
    end
  end
  return out
end

-- csys3: the room mesh's own FLOOR (faces turned up, within 1 u of y), rasterised on a G u grid -> inside(x, z), bounds; nil
-- when the mesh cannot be read (CmdlMesh: room.mesh + room.parts, vertices in the room's drawn space)
function M.meshFloor(room, y, G, tol) -- csys4: tol = the faces' height band round y (default 1 u)
  G = G or 2
  tol = tol or 1
  local mesh, parts = room and room.mesh, room and room.parts
  if not (mesh and parts and mesh.getVertexMap) then return nil end
  local okM, map = pcall(mesh.getVertexMap, mesh)
  if not (okM and type(map) == "table") then return nil end
  local tris, x0, z0, x1, z1 = {}, 1e9, 1e9, -1e9, -1e9
  for _, p in ipairs(parts) do
    if not p.translucent then
      for k = p.first, p.first + p.count - 1, 3 do
        if map[k + 2] then
          local ax, ay, az = mesh:getVertex(map[k]); local bx, by, bz = mesh:getVertex(map[k + 1]); local cx, cy, cz = mesh:getVertex(map[k + 2])
          if ax and bx and cx and math.abs(ay - y) < tol and math.abs(by - y) < tol and math.abs(cy - y) < tol then
            local area = (bx - ax) * (cz - az) - (cx - ax) * (bz - az)
            if math.abs(area) > 1e-3 then
              tris[#tris + 1] = { ax, az, bx, bz, cx, cz, area }
              x0, z0, x1, z1 = math.min(x0, ax, bx, cx), math.min(z0, az, bz, cz), math.max(x1, ax, bx, cx), math.max(z1, az, bz, cz)
            end
          end
        end
      end
    end
  end
  if #tris == 0 then return nil end
  local cells = {}
  local nx = math.floor((x1 - x0) / G) + 3
  for _, t in ipairs(tris) do
    local ax, az, bx, bz, cx, cz, A = t[1], t[2], t[3], t[4], t[5], t[6], t[7]
    for i = math.floor((math.min(ax, bx, cx) - x0) / G), math.floor((math.max(ax, bx, cx) - x0) / G) do
      for j = math.floor((math.min(az, bz, cz) - z0) / G), math.floor((math.max(az, bz, cz) - z0) / G) do
        local px, pz = x0 + (i + 0.5) * G, z0 + (j + 0.5) * G
        local w1 = ((bx - px) * (cz - pz) - (cx - px) * (bz - pz)) / A
        local w2 = ((cx - px) * (az - pz) - (ax - px) * (cz - pz)) / A
        if w1 >= -0.02 and w2 >= -0.02 and 1 - w1 - w2 >= -0.02 then cells[j * nx + i] = true end
      end
    end
  end
  M.stats.floorTris, M.stats.floorBox = #tris, { x0, z0, x1, z1 }
  local function inside(x, z) return cells[math.floor((z - z0) / G) * nx + math.floor((x - x0) / G)] == true end
  return inside, x0, z0, x1, z1
end

-- pure: the boxes of a cap round floor box (x0, z0, x1, z1) at floor height y -> { { cx, cz, y0, y1, hw, hd, col } }
function M.boxes(spec, x0, z0, x1, z1, y)
  local out = {}
  local D = spec.depth or 120
  local T = 6 -- the cut wall's thickness
  local function run(cx, cz, hw, hd, along)
    -- trim (the floor's edge), wainscot boards with batten lines every 14 u, a base course, all just under the floor top
    local tx = spec.tex -- csys4: [8] = the atlas material (M.texBox) when the room's sheet is there; the battens are the plates' own seams then
    out[#out + 1] = { cx, cz, y - (tx and 10 or 5), y - 0.4, hw, hd, spec.trim, tx and "trim" }
    out[#out + 1] = { cx, cz, y - D + 12, y - (tx and 10 or 5), hw * 0.999, hd * 0.999, spec.board, tx and "panel" }
    out[#out + 1] = { cx, cz, y - D, y - D + 12, hw, hd, spec.base, tx and "base" }
    local len = along == "x" and hw * 2 or hd * 2
    local n = tx and 0 or math.max(1, math.floor(len / 14))
    for i = 1, n - 1 do
      local t = -len / 2 + i * len / n
      if along == "x" then out[#out + 1] = { cx + t, cz, y - D + 12, y - 5, 0.8, hd + 0.35, spec.batten }
      else out[#out + 1] = { cx, cz + t, y - D + 12, y - 5, hw + 0.35, 0.8, spec.batten } end
    end
  end
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local hw, hd = (x1 - x0) / 2, (z1 - z0) / 2
  -- csys3: the walls along the floor's OWN open edges (spec.runs, from M.outline: the disc slab's black-fading faces stand at
  -- those edges, inside the floor box - a cap on the box's sides left them showing in front of it)
  for _, r in ipairs(spec.runs or {}) do if not r.ledgeOnly then run(r[1], r[2], r[3], r[4], r[5]) end; if r[6] then out[#out + 1] = { r[6][1], r[6][2], y - 1.1, y - 0.25, r[6][3], r[6][4], spec.ledge or spec.trim, spec.tex and "trim" } end end
  for _, e in ipairs(spec.runs and {} or spec.edges or { "s" }) do
    if e == "s" then run(cx, z1 - T / 2, hw + T, T / 2, "x")
    elseif e == "n" then run(cx, z0 + T / 2, hw + T, T / 2, "x")
    elseif e == "e" then run(x1 - T / 2, cz, T / 2, hd, "z")
    elseif e == "w" then run(x0 + T / 2, cz, T / 2, hd, "z") end
  end
  -- the SUBFLOOR: the floor box filled a little under the disc floor (the diner's collision runs past the floor the disc draws -
  -- people and the follower stood over the pit there in the wide frames) - dark boards, read as the floor in shadow
  if spec.sub and not spec.deck then out[#out + 1] = { cx, cz, y - 4, y - 1.2, hw, hd, spec.sub } end
  -- csys4: the DECK - where the collision floor runs past the drawn one (people and the follower stand there) a tread-plate
  -- porch at the floor's level (0.6 u down: under the ledges, over nothing else), strips from M.deckStrips; the walls stand at
  -- its outer edges (the collision outline)
  for _, d in ipairs(spec.deck or {}) do
    out[#out + 1] = { (d[1] + d[3]) / 2, (d[2] + d[4]) / 2, y - 3, y - 0.6, (d[3] - d[1]) / 2, (d[4] - d[2]) / 2, spec.sub, spec.tex and "deck", topOnly = spec.tex and true or nil }
  end
  -- the ground under the building (never the void past the cap)
  out[#out + 1] = { cx, cz, y - D - 4, y - D, 2400, 2400, spec.ground }
  -- csys4: the sand round the building in the atlas's grey ground, 1 u over the plain ground (the far plain stays flat)
  if spec.tex then out[#out + 1] = { cx, cz, y - D - 4, y - D + 1, 900, 900, spec.ground, "ground", topOnly = true } end
  return out
end

-- atlas (csys4): the room's texture sheet (M.atlasOf) - boxes with a material [8] are tiled from it, the rest flat colour
function M.build(spec, x0, z0, x1, z1, y, atlas)
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local TV = {}
  local W, H = 1024, 1024
  if atlas and atlas.getDimensions then local okD, w, h = pcall(atlas.getDimensions, atlas); if okD and w then W, H = w, h end end
  for _, b in ipairs(M.boxes(spec, x0, z0, x1, z1, y)) do
    local mat = atlas and b[8] and spec.tex and spec.tex[b[8]]
    if mat then M.texBox(TV, b, mat, W, H, { topOnly = b.topOnly })
    elseif not b.topOnly then RG.box(B, fr, b[1], b[2], b[3], b[4], b[5], b[6], b[7], 0) end
  end
  -- csys4: a FACADE in the wall's plate 0.3 u in front of each black outer wall face run (M.stubRuns), from the ledge up to its top
  local pm = atlas and spec.tex and spec.tex.panel
  for _, r in ipairs(pm and spec.stubRuns or {}) do
    local o = M.FACADE_OUT
    M.texSide(TV, r[1] + r[5] * o, r[2] + r[6] * o, r[3] + r[5] * o, r[4] + r[6] * o, y - 1.1, r[7], r[5], r[6], pm, W, H, 0.95)
    M.stats.facades = (M.stats.facades or 0) + 1
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local meshes = {}
  if #TV > 0 then meshes[#meshes + 1] = { verts = TV, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } end
  if #B.v > 0 then meshes[#meshes + 1] = { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } end
  local bytes = Cmdl.build({ meshes = meshes }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.builds = M.stats.builds + 1
  if ok and mesh and #TV > 0 then
    for _, p in ipairs(mesh.parts or {}) do
      if p.first == 1 then p.image, p.wrapS, p.wrapT, p.uvScale, p.uvOffset = atlas, "clamp", "clamp", { 1, 1 }, { 0, 0 } end
    end
    M.stats.texVerts = #TV / 12
  end
  return ok and mesh or nil
end

-- DayNight.tick (a + session): the room on screen, if listed, gets its cap drawn before the room (once per room object)
function M.tick(f)
  if M.OFF then return false end
  local name = f and f.rec and f.rec.name
  local spec = name and M.ROOMS[name]
  local room = f and f.room
  if not (spec and room) or rawget(room, "_csys2cap") then return false end
  local co = f.coll and (f.coll.hmBase or f.coll)
  local lo, hi = co and co.floorMin, co and co.floorMax
  if not (lo and hi and hi[1] > lo[1] and hi[3] > lo[3]) then return false end -- (the collision is not up yet: next tick)
  rawset(room, "_csys2cap", true)
  local y = spec.y or (lo[2] or 0)
  do -- csys3: the walls follow the DRAWN floor's open edges (the room mesh's own floor faces at y; the diner's collision floor
    -- runs ~40 u past the drawn floor on the south, so a collision outline put the walls far in front of the slab's fading
    -- skirt faces - kit csys2 sl3 / sl5)
    local inside, bx0, bz0, bx1, bz1 = M.meshFloor(room, y, 2)
    local insideC = function(x, z) local okF, fy = pcall(co.floorAt, co, x, z, y + 20, 40); return okF and type(fy) == "number" and math.abs(fy - y) < 3 end
    local insideS = (inside and spec.stubs) and M.meshFloor(room, y + 3, 2, 4.5) or nil -- csys4: the floors y - 1.5 .. y + 7.5 (the booths' raised floor too)
    local stubRuns = insideS and select(2, pcall(M.stubRuns, room, insideS, y, spec.edges)) or nil -- csys4: the black outer wall faces -> facades
    if not inside then inside, bx0, bz0, bx1, bz1 = insideC, lo[1], lo[3], hi[1], hi[3] end
    local okO, runs = pcall(M.outline, spec, inside, bx0 - 4, bz0 - 4, bx1 + 4, bz1 + 4, 2, 3)
    if okO and type(runs) == "table" and #runs > 0 then
      local s2 = {}; for k, v in pairs(spec) do s2[k] = v end; s2.runs = runs; spec = s2; M.stats.runs = #runs
      if spec.tex then -- csys4: a DECK over the collision floor, the cut walls at ITS open edges, the drawn floor's edges keep only their ledges
        for _, r in ipairs(runs) do r.ledgeOnly = true end
        local okW, wruns = pcall(M.outline, spec, insideC, lo[1] - 4, lo[3] - 4, hi[1] + 4, hi[3] + 4, 2, 3, 1.5)
        if okW and type(wruns) == "table" then for _, r in ipairs(wruns) do runs[#runs + 1] = r end; M.stats.wallRuns = #wruns end
        local okD, deck = pcall(M.deckStrips, insideC, lo[1] - 4, lo[3] - 4, hi[1] + 4, hi[3] + 4, 2)
        if okD and type(deck) == "table" and #deck > 0 then spec.deck = deck; M.stats.deckStrips = #deck end
      end
      if type(stubRuns) == "table" then spec.stubRuns = stubRuns end
    else M.stats.outlineErr = tostring(runs) end
  end
  local mesh = M.build(spec, lo[1], lo[3], hi[1], hi[3], y, spec.tex and M.atlasOf(room) or nil) -- csys4: in the room's own atlas
  if not mesh then M.stats.fails = M.stats.fails + 1; return false end
  M.cache[room] = mesh
  M.last = { room = name, x0 = lo[1], z0 = lo[3], x1 = hi[1], z1 = hi[3], y = y }
  local orig = room.draw
  room.draw = function(r, vp, opts)
    local o = opts or {}
    if not M.OFF then pcall(mesh.draw, mesh, vp, { flipY = o.flipY or -1, texMatrix = o.texMatrix, view = o.view, lights = o.lights }) end
    return orig(r, vp, opts)
  end
  M.stats.wraps = M.stats.wraps + 1
  return true
end

return M
