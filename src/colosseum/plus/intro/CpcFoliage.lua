-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Original code. -- cpworld5
--
-- THE MONTAGE'S LEAF-CARD FOLIAGE (CPLUS-WORLD-5, 2026-12-26). USER: "These need more work especially celebies area the trees
-- leaves canopy is still boxy and not highly detailed leaves more high poly detailed meshes and improvements".
-- Every broadleaf / conifer tree the post-credits montage places (CpcWorld.libTree) is grown here at run time instead of the
-- cpworld2 kit's lobed canopies: a real branch structure (trunk with root flare, buttress roots and bark ridges -> limbs ->
-- sub-limbs -> twigs, tapered tubes with a tiling bark texture), and canopies of many alpha-cut LEAF CARDS on the twig tips -
-- no box or sphere lobes. The textures are ORIGINAL and procedural, drawn once at run time (a leaf atlas: oak / broadleaf
-- clusters, willow strands, fern fronds, ivy strands, conifer needle sprays, a dense far cluster; and a ridged bark tile).
-- Cards carry normals bent outward from the crown (soft, rounded shading), crown-depth occlusion in the vertex colour,
-- translucency (backlit leaves glow), and a sway weight (vertex colour alpha) for the leaf flutter in the vertex shader; the
-- whole tree's sway stays CpcWorld.drawInst's shear about the base. Species: "oak" (the forest broadleaf), "ancient" (the
-- grove's hero tree, buttress roots + hanging vines + moss), "willow" (hanging strands, by the waterfall), "pine",
-- "snowpine", "fern" (a ground rosette). Tiers: hero (near the camera), mid, far (impostor-style big cluster cards).
-- Ids: "fol5_<species>_<tier>_<variant>". Headless (no love.graphics) or M.ON = false -> CpcWorld keeps the kit glb trees.
local M = {}
M.ON = true
M.stats = { built = 0, verts = 0, draws = 0, err = nil, texMs = 0, ms = {} }
local sin, cos, sqrt, pi, floor, abs, max, min = math.sin, math.cos, math.sqrt, math.pi, math.floor, math.abs, math.max, math.min

local function rng(seed)
  local s = floor(seed) % 2147483647; if s <= 0 then s = s + 2147483646 end
  return function(a, b) s = (s * 16807) % 2147483647; local r = (s - 1) / 2147483646; if a then return a + (b - a) * r end; return r end
end
local function add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function mul(a, k) return { a[1] * k, a[2] * k, a[3] * k } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function norm(a) local l = sqrt(dot(a, a)); if l < 1e-9 then return { 0, 1, 0 } end; return { a[1] / l, a[2] / l, a[3] / l } end
local function lerp(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local function perp(d) local a = abs(d[2]) < 0.9 and { 0, 1, 0 } or { 1, 0, 0 }; return norm(cross(d, a)) end

function M.available()
  return M.ON and love and love.graphics and love.graphics.newCanvas and love.image and true or false
end

-- ==== the textures (original, procedural; drawn once) ============================================================
-- atlas cells (4 x 2): 1 oak cluster, 2 broadleaf cluster, 3 willow strand (hangs), 4 fern frond, 5 ivy strand (hangs),
-- 6 conifer needle spray, 7 dense far cluster (impostor cards). Stems at the cell's bottom centre (hanging ones: the top).
M.CELLS = { oak = 1, broad = 2, willow = 3, fern = 4, ivy = 5, needle = 6, dense = 7 }
local atlasImg, barkImg
local function leafPts(kind, L, Wd)
  local n = kind == "needle" and 3 or 12
  local function hw(t)
    if kind == "oak" then return Wd * sin(pi * t ^ 0.8) ^ 0.85 * (0.72 + 0.34 * abs(sin(t * pi * 4.5))) end
    if kind == "lance" then return Wd * sin(pi * t) ^ 1.3 * 0.5 end
    if kind == "heart" then return Wd * sin(pi * t ^ 0.55) ^ 0.7 end
    if kind == "needle" then return Wd * 0.12 end
    return Wd * sin(pi * t ^ 0.7) ^ 0.8 -- ovate
  end
  local P = {}
  for i = 0, n do local t = i / n; P[#P + 1] = { hw(t), t * L } end
  for i = n - 1, 1, -1 do local t = i / n; P[#P + 1] = { -hw(t), t * L } end
  return P
end
local function drawLeaf(g, kind, x, y, a, L, Wd, col, R)
  local ca, sa = cos(a), sin(a)
  local flat = {}
  for _, p in ipairs(leafPts(kind, L, Wd)) do flat[#flat + 1] = x + p[1] * ca - p[2] * sa; flat[#flat + 1] = y - (p[1] * sa + p[2] * ca) end
  local ok, tris = pcall(love.math.triangulate, flat)
  g.setColor(col[1], col[2], col[3], 1)
  if ok and tris then for _, t in ipairs(tris) do g.polygon("fill", t) end end
  if kind == "needle" then return end
  -- veins: a lighter midrib, darker side veins
  local function P(px, py) return x + px * ca - py * sa, y - (px * sa + py * ca) end
  g.setLineWidth(max(1, L * 0.035))
  g.setColor(col[1] * 1.12, col[2] * 1.1, col[3] * 1.05, 1)
  local x0, y0 = P(0, 0); local x1, y1 = P(0, L * 0.95); g.line(x0, y0, x1, y1)
  g.setLineWidth(max(1, L * 0.018))
  g.setColor(col[1] * 0.8, col[2] * 0.84, col[3] * 0.78, 1)
  for k = 1, 5 do
    local t = k / 6.5
    local w = Wd * 0.75 * sin(pi * t)
    for s = -1, 1, 2 do local ax, ay = P(0, t * L); local bx, by = P(s * w, t * L + w * 0.7); g.line(ax, ay, bx, by) end
  end
end
local function leafCol(R, warm)
  local l = R(0.78, 1.0)
  local y = R(-0.06, 0.08) + (warm or 0)
  return { l * (0.88 + y), l * 1.0, l * (0.78 - y * 0.5) }
end
local function drawCell(g, cell, x0, y0, cw, ch, R)
  local cx, by = x0 + cw / 2, y0 + ch - 2
  g.setColor(0.36, 0.3, 0.22, 1)
  if cell == 1 or cell == 2 then -- a twig with leaves radiating up and out
    local kind = cell == 1 and "oak" or "ovate"
    g.setLineWidth(cw * 0.022); g.line(cx, by, cx, y0 + ch * 0.35)
    local n = cell == 1 and 15 or 13
    for k = 1, n do
      local t = (k - 1) / (n - 1)
      local sx, sy = cx + R(-0.04, 0.04) * cw, by - (0.12 + 0.55 * t) * ch
      local a = (k % 2 == 0 and 1 or -1) * (0.35 + 0.9 * (1 - t)) + R(-0.2, 0.2)
      if k == n then a = R(-0.1, 0.1) end
      drawLeaf(g, kind, sx, sy, a, ch * R(0.26, 0.34), cw * (cell == 1 and 0.13 or 0.12), leafCol(R), R)
    end
  elseif cell == 3 or cell == 5 then -- a hanging strand: the stem from the top, leaves angled down
    local kind = cell == 3 and "lance" or "heart"
    local top = y0 + 2
    g.setLineWidth(cw * 0.012); g.line(cx, top, cx + cw * 0.04, y0 + ch * 0.97)
    local n = cell == 3 and 22 or 12
    for k = 1, n do
      local t = (k - 0.5) / n
      local s = (k % 2 == 0) and 1 or -1
      local sx, sy = cx + cw * 0.04 * t, top + t * ch * 0.94
      local a = pi + s * (cell == 3 and 0.35 or 0.9) + R(-0.12, 0.12)
      local L = ch * (cell == 3 and 0.2 or 0.11) * (1 - 0.3 * t)
      drawLeaf(g, kind, sx, sy, a, L, cw * (cell == 3 and 0.14 or 0.2) * (1 - 0.3 * t), leafCol(R, cell == 3 and 0.06 or -0.03), R)
    end
  elseif cell == 4 then -- a fern frond: the rachis curving up, pinnae shrinking to the tip
    g.setLineWidth(cw * 0.016)
    local prevx, prevy = cx, by
    local n = 16
    for k = 1, n do
      local t = k / n
      local px, py = cx + sin(t * 1.4) * cw * 0.08, by - t * ch * 0.94
      g.setColor(0.3, 0.38, 0.18, 1); g.line(prevx, prevy, px, py); prevx, prevy = px, py
      local L = cw * 0.42 * (1 - t ^ 1.4) + cw * 0.04
      for s = -1, 1, 2 do drawLeaf(g, "lance", px, py, s * (1.25 - 0.4 * t), L, cw * 0.11, leafCol(R, 0.02), R) end
    end
  elseif cell == 6 then -- a conifer spray: a twig with needles fanned up and out
    g.setLineWidth(cw * 0.02); g.line(cx, by, cx, y0 + ch * 0.08)
    for k = 1, 130 do
      local t = R(0.04, 0.96)
      local sx, sy = cx, by - t * ch * 0.9
      local s = (k % 2 == 0) and 1 or -1
      drawLeaf(g, "needle", sx, sy, s * R(0.35, 1.05), ch * R(0.1, 0.16) * (1 - 0.4 * t), cw * 0.05, leafCol(R, -0.05), R)
    end
  elseif cell == 7 then -- the far cluster: a round mass of small leaves (dense, ragged edge)
    for k = 1, 90 do
      local a, r = R(0, 2 * pi), sqrt(R()) * 0.42
      local sx, sy = cx + cos(a) * r * cw, y0 + ch * 0.5 + sin(a) * r * ch * 0.9
      local sh = 0.75 + 0.25 * (1 - r / 0.42) - 0.18 * (sin(a) * 0.5 + 0.5) -- (lit from above)
      local c = leafCol(R); c = { c[1] * sh, c[2] * sh, c[3] * sh }
      drawLeaf(g, "ovate", sx, sy, R(0, 2 * pi), ch * R(0.09, 0.13), cw * 0.05, c, R)
    end
  end
end
function M.textures()
  if atlasImg ~= nil then return atlasImg or nil, barkImg end
  atlasImg = false
  local t0 = love.timer and love.timer.getTime() or 0
  local ok, e = pcall(function()
    local g = love.graphics
    local AW = M.LOW_TEX and 1024 or 2048
    local AH = AW / 2
    local cv = g.newCanvas(AW, AH)
    g.push("all")
    g.setCanvas(cv); g.origin(); g.setShader(); g.setScissor(); g.setBlendMode("alpha"); g.setDepthMode("always", false)
    g.clear(0.62, 0.74, 0.5, 0)
    local R = rng(9173)
    local cw, ch = AW / 4, AH / 2
    for cell = 1, 7 do drawCell(g, cell, (cell % 4) * cw, floor(cell / 4) * ch, cw, ch, R) end
    g.pop()
    local id = cv:newImageData()
    atlasImg = g.newImage(id, { mipmaps = true })
    atlasImg:setFilter("linear", "linear"); pcall(atlasImg.setMipmapFilter, atlasImg, "linear", 0)
    cv:release()
    -- the bark tile: vertical ridges and furrows with cross cracks (ridged noise; wraps both ways)
    local bd = love.image.newImageData(128, 256)
    local nz = love.math.noise
    bd:mapPixel(function(x, y)
      local u, v = x / 128, y / 256
      local cu, su = cos(u * 2 * pi), sin(u * 2 * pi)
      local cv2, sv = cos(v * 2 * pi), sin(v * 2 * pi)
      local n1 = nz(cu * 1.6 + 3, su * 1.6, cv2 * 0.6, sv * 0.6) -- (4d torus: a seamless tile)
      local warp = nz(cu * 0.8, su * 0.8, cv2 * 1.4 + 7, sv * 1.4) * 0.35
      local ridge = 1 - abs(sin((u * 9 + warp + n1 * 0.25) * pi))
      ridge = ridge ^ 1.6
      local crack = nz(cu * 4 + 11, su * 4, cv2 * 9, sv * 9)
      local l = 0.45 + 0.5 * ridge - (crack > 0.78 and 0.25 or 0) + (nz(cu * 6, su * 6, cv2 * 12 + 5, sv * 12) - 0.5) * 0.18
      l = max(0.12, min(1, l))
      return l * 1.02, l * 0.96, l * 0.88, 1
    end)
    barkImg = g.newImage(bd, { mipmaps = true })
    barkImg:setWrap("repeat", "repeat"); barkImg:setFilter("linear", "linear"); pcall(barkImg.setMipmapFilter, barkImg, "linear", 0)
  end)
  if not ok then M.stats.err = "tex: " .. tostring(e); atlasImg = false; barkImg = nil end
  M.stats.texMs = ((love.timer and love.timer.getTime() or 0) - t0) * 1000
  return atlasImg or nil, barkImg
end
local function cellUV(cell)
  local col, row = cell % 4, floor(cell / 4)
  local e = 0.004
  return col / 4 + e, row / 2 + e, (col + 1) / 4 - e, (row + 1) / 2 - e
end

-- ==== the builder ==================================================================================================
-- vertex: x y z  nx ny nz  u v  r g b a(sway)
local function newB() return { v = {}, i = {} } end
local function vert(B, p, n, u, v, c, sw)
  local t = B.v
  t[#t + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], u, v, min(1, c[1]), min(1, c[2]), min(1, c[3]), sw }
  return #t
end
-- a tube along pts (with radii); bark UVs (u >= 2 marks the bark texture), ridges = bark ridge amplitude, flare = root fn
local function tube(B, pts, rad, sides, col, sw0, sw1, ridges, flare, cap)
  local n = #pts
  if n < 2 then return end
  local first = #B.v + 1
  local d0 = norm(sub(pts[2], pts[1]))
  local N = perp(d0)
  local s = 0
  for i = 1, n do
    local d = i < n and norm(sub(pts[i + 1], pts[i])) or norm(sub(pts[i], pts[i - 1]))
    if i > 1 then d = norm(add(d, norm(sub(pts[i], pts[i - 1])))); s = s + sqrt(dot(sub(pts[i], pts[i - 1]), sub(pts[i], pts[i - 1]))) end
    N = norm(sub(N, mul(d, dot(N, d)))) -- parallel transport
    local Bn = cross(d, N)
    local t = (i - 1) / (n - 1)
    local r = rad[i]
    local swv = sw0 + (sw1 - sw0) * t
    for j = 0, sides do
      local a = j / sides * 2 * pi
      local rr = r
      if ridges and ridges > 0 then rr = rr * (1 + ridges * (sin(a * 7 + i * 0.4) * 0.6 + sin(a * 13 - i * 0.9) * 0.4)) end
      if flare then rr = rr * flare(a, t) end
      local dir = add(mul(N, cos(a)), mul(Bn, sin(a)))
      local shade = 0.86 + 0.14 * (dir[2] * 0.5 + 0.5)
      vert(B, add(pts[i], mul(dir, rr)), dir, 2 + j / sides * max(1, floor(r * 0.9 + 0.5)), s / max(2, r * 2.6), { col[1] * shade, col[2] * shade, col[3] * shade }, swv)
    end
  end
  local I = B.i
  local rowN = sides + 1
  for i = 0, n - 2 do
    for j = 0, sides - 1 do
      local a = first + i * rowN + j
      local b, c, d = a + rowN, a + rowN + 1, a + 1
      I[#I + 1] = a; I[#I + 1] = b; I[#I + 1] = c; I[#I + 1] = a; I[#I + 1] = c; I[#I + 1] = d
    end
  end
end
-- one leaf card: anchor c, outward normal nrm, growth direction up, size, atlas cell; crown = { centre, radius } for the
-- bent normals + depth occlusion; hang = the strand cells (anchored at the top, hanging down)
local function card(B, c, nrm, up, wdt, len, cell, crown, col, hang, swBase)
  local right = cross(up, nrm)
  if dot(right, right) < 1e-6 then right = perp(nrm) end
  right = norm(right)
  local upv = norm(cross(nrm, right))
  if hang then upv = { 0, -1, 0 }; right = norm(cross(upv, nrm)); if dot(right, right) < 1e-6 then right = perp(upv) end end
  local u0, v0, u1, v1 = cellUV(cell)
  local hw = wdt * 0.5
  local pA, pB = add(c, mul(right, -hw)), add(c, mul(right, hw))
  local pC, pD = add(pB, mul(upv, len)), add(pA, mul(upv, len))
  local function nv(p)
    local o = crown and norm(sub(p, crown[1])) or nrm
    return norm(add(add(mul(nrm, 0.45), mul(o, 0.75)), { 0, 0.15, 0 }))
  end
  local function cc(p)
    if not crown then return col end
    local d = sqrt(dot(sub(p, crown[1]), sub(p, crown[1]))) / crown[2]
    local ao = 0.5 + 0.5 * min(1, d) + 0.08 * (p[2] - crown[1][2]) / crown[2]
    ao = max(0.35, min(1.1, ao))
    return { col[1] * ao, col[2] * ao, col[3] * ao }
  end
  local sb = swBase or 0.3
  local first = #B.v + 1
  if hang then -- the strand's top at the anchor: the cell's top row (v0) at the top
    vert(B, pA, nv(pA), u0, v0, cc(pA), sb); vert(B, pB, nv(pB), u1, v0, cc(pB), sb)
    vert(B, pC, nv(pC), u1, v1, cc(pC), 1); vert(B, pD, nv(pD), u0, v1, cc(pD), 1)
  else
    vert(B, pA, nv(pA), u0, v1, cc(pA), sb); vert(B, pB, nv(pB), u1, v1, cc(pB), sb)
    vert(B, pC, nv(pC), u1, v0, cc(pC), 1); vert(B, pD, nv(pD), u0, v0, cc(pD), 1)
  end
  local I = B.i
  I[#I + 1] = first; I[#I + 1] = first + 1; I[#I + 1] = first + 2; I[#I + 1] = first; I[#I + 1] = first + 2; I[#I + 1] = first + 3
end

-- species: colours (bark, leaf), shape numbers; tiers scale the counts
M.SPECIES = {
  oak = { bark = { 0.34, 0.27, 0.2 }, leaf = { 0.26, 0.42, 0.15 }, leaf2 = { 0.33, 0.46, 0.13 }, trunkR = 4.6, crotch = 0.33, limbs = 6, limbLen = 36, limbUp = 0.6,
    sub = 4, twigs = 4, cell = 1, cards = 9, cardS = 10, crownY = 0.6, crownR = 34, ridge = 0.05, flare = 1.7, roots = 5 },
  ancient = { bark = { 0.36, 0.3, 0.24 }, leaf = { 0.22, 0.4, 0.14 }, leaf2 = { 0.3, 0.46, 0.13 }, trunkR = 8.5, crotch = 0.36, limbs = 8, limbLen = 46, limbUp = 0.55,
    sub = 4, twigs = 4, cell = 1, cards = 10, cardS = 12, crownY = 0.66, crownR = 46, ridge = 0.08, flare = 2.3, roots = 7, vines = true, moss = true },
  willow = { bark = { 0.33, 0.29, 0.22 }, leaf = { 0.36, 0.5, 0.19 }, leaf2 = { 0.42, 0.54, 0.2 }, trunkR = 4.4, crotch = 0.38, limbs = 7, limbLen = 30, limbUp = 0.95,
    sub = 3, twigs = 3, cell = 3, cards = 4, cardS = 7, crownY = 0.7, crownR = 32, ridge = 0.07, flare = 1.6, roots = 4, hang = true },
  bush = { bark = { 0.3, 0.25, 0.18 }, leaf = { 0.24, 0.42, 0.15 }, leaf2 = { 0.3, 0.46, 0.14 }, trunkR = 1.6, crotch = 0.06, limbs = 7, limbLen = 24, limbUp = 0.5,
    sub = 2, twigs = 3, cell = 2, cards = 7, cardS = 9, crownY = 0.22, crownR = 22, ridge = 0, flare = 1.2, roots = 0 },
  pine = { bark = { 0.32, 0.24, 0.19 }, leaf = { 0.17, 0.32, 0.18 }, leaf2 = { 0.2, 0.36, 0.2 }, trunkR = 3.4, conifer = true, whorls = 14, cell = 6, cardS = 17, ridge = 0.04, flare = 1.4, roots = 4 },
  snowpine = { bark = { 0.3, 0.24, 0.2 }, leaf = { 0.18, 0.3, 0.22 }, leaf2 = { 0.2, 0.33, 0.24 }, trunkR = 3.4, conifer = true, whorls = 14, cell = 6, cardS = 17, ridge = 0.04, flare = 1.4, roots = 4, snow = true },
}
M.TIER = { hero = { n = 1, s = 1, sides = 12 }, mid = { n = 0.55, s = 1.6, sides = 8 }, far = { n = 0, s = 1, sides = 5 } }

local function trunkFlare(sp, R)
  local ph = R(0, 2 * pi)
  return function(a, t)
    local f = 1 + (sp.flare - 1) * math.exp(-t / 0.07)
    local b = max(0, cos(a * sp.roots + ph)) ^ 4 * math.exp(-t / 0.05) * 0.55 * (sp.flare - 1)
    return f + b
  end
end
-- a curved limb path from p along d (bending toward bend), n segments
local function limbPath(p, d, len, n, bend, R, wob)
  local pts = { p }
  local cur, dir = p, d
  for i = 1, n do
    dir = norm(add(add(dir, mul(bend, 1 / n)), { R(-1, 1) * wob, R(-1, 1) * wob * 0.5, R(-1, 1) * wob }))
    cur = add(cur, mul(dir, len / n))
    pts[#pts + 1] = cur
  end
  return pts, dir
end

local function growBroad(B, sp, tier, R)
  local T = M.TIER[tier]
  local H = 100
  local crownC = { 0, H * sp.crownY, 0 }
  local crown = { crownC, sp.crownR }
  local sides = T.sides
  -- the trunk (a gentle S lean)
  local lean = { R(-1, 1) * 0.08, 1, R(-1, 1) * 0.08 }
  local tH = H * sp.crotch
  local tp, tr = {}, {}
  local nseg = tier == "far" and 3 or 9
  for i = 0, nseg do
    local t = i / nseg
    tp[#tp + 1] = { lean[1] * t * tH + sin(t * 3) * 1.2, t * tH, lean[3] * t * tH + cos(t * 2.4) * 0.8 }
    tr[#tr + 1] = sp.trunkR * (1 - 0.35 * t)
  end
  local trunkTop = tp[#tp]
  tube(B, { { 0, -3, 0 }, tp[1], tp[2] }, { sp.trunkR * 1.05, sp.trunkR, tr[2] }, sides, sp.bark, 0, 0, 0, nil)
  tube(B, tp, tr, tier == "far" and 6 or sides + 4, sp.bark, 0, 0.05, sp.ridge, trunkFlare(sp, R))
  if tier ~= "far" then -- surface roots running out into the ground
    for k = 1, sp.roots do
      local a = k / sp.roots * 2 * pi + R(-0.3, 0.3)
      local d = { cos(a), -0.12, sin(a) }
      local pts = limbPath({ cos(a) * sp.trunkR * 0.7, 2.5, sin(a) * sp.trunkR * 0.7 }, d, sp.trunkR * R(2.4, 3.6), 4, { 0, -0.5, 0 }, R, 0.12)
      local rr = {}; for i = 1, #pts do rr[i] = sp.trunkR * 0.42 * (1 - (i - 1) / #pts) + 0.3 end
      tube(B, pts, rr, 6, sp.bark, 0, 0, 0.04)
    end
  end
  local tips = {}
  -- limbs from the crotch, up and out; sub-limbs; twigs; tips get the leaf clusters
  local nl = tier == "far" and 0 or max(3, floor(sp.limbs * (tier == "hero" and 1 or 0.75) + 0.5))
  for li = 1, nl do
    local a = li / nl * 2 * pi + R(-0.35, 0.35)
    local d = norm({ cos(a), sp.limbUp + R(-0.15, 0.2), sin(a) })
    local base = lerp(tp[#tp - 2], trunkTop, R(0, 1))
    local L = sp.limbLen * R(0.85, 1.15)
    local pts, dEnd = limbPath(base, d, L, 5, { 0, sp.hang and -0.1 or 0.25, 0 }, R, 0.1)
    local r0 = tr[#tr] * R(0.55, 0.7)
    local rr = {}; for i = 1, #pts do rr[i] = r0 * (1 - 0.65 * (i - 1) / (#pts - 1)) end
    tube(B, pts, rr, max(5, sides - 4), sp.bark, 0.05, 0.25, sp.ridge * 0.6)
    local nsub = max(1, floor(sp.sub * T.n + 0.5))
    for si = 1, nsub do
      local at = R(0.45, 1.0)
      local ip = min(#pts, 1 + floor(at * (#pts - 1) + 0.5))
      local sd = norm(add(add(dEnd, mul(perp(dEnd), R(-0.9, 0.9))), { R(-0.5, 0.5), R(0.0, 0.5), R(-0.5, 0.5) }))
      local sl = L * R(0.45, 0.65)
      local sp2, sdEnd = limbPath(pts[ip], sd, sl, 3, { 0, sp.hang and -0.2 or 0.2, 0 }, R, 0.14)
      local sr = {}; for i = 1, #sp2 do sr[i] = rr[ip] * 0.6 * (1 - 0.7 * (i - 1) / (#sp2 - 1)) + 0.15 end
      tube(B, sp2, sr, 5, sp.bark, 0.25, 0.5, 0)
      local nt = max(1, floor(sp.twigs * (tier == "hero" and 1 or 0.67) + 0.5))
      for ti = 1, nt do
        local td = norm(add(sdEnd, { R(-0.8, 0.8), R(-0.2, 0.6), R(-0.8, 0.8) }))
        local tl = sl * R(0.35, 0.55)
        local base2 = lerp(sp2[max(1, #sp2 - 1)], sp2[#sp2], R(0, 1))
        local tw = { base2, add(base2, mul(td, tl)) }
        if tier == "hero" then tube(B, tw, { sr[#sr] * 0.8 + 0.1, 0.12 }, 3, sp.bark, 0.5, 0.75, 0) end
        tips[#tips + 1] = { tw[2], td }
      end
      tips[#tips + 1] = { sp2[#sp2], sdEnd }
      if tier == "hero" and #sp2 >= 3 then tips[#tips + 1] = { sp2[2], sd } end -- (leaves along the sub-limb too: a fuller crown)
    end
    tips[#tips + 1] = { pts[#pts], dEnd }
  end
  -- the leaves
  local function leafColAt(p)
    local k = R()
    return lerp(sp.leaf, sp.leaf2, k)
  end
  if tier == "far" then -- impostor-style: big dense cluster cards round the crown ellipsoid (crossed, outward)
    for k = 1, 26 do
      local a, y = R(0, 2 * pi), R(-0.7, 0.85)
      local rxz = sqrt(1 - y * y)
      local dir = norm({ cos(a) * rxz, y * 0.8, sin(a) * rxz })
      local p = add(crownC, { dir[1] * sp.crownR * 0.72, dir[2] * sp.crownR * 0.55, dir[3] * sp.crownR * 0.72 })
      local s = sp.crownR * R(0.75, 0.95)
      card(B, add(p, { 0, -s * 0.5, 0 }), dir, { 0, 1, 0 }, s, s, M.CELLS.dense, crown, leafColAt(p), false, 0.5)
    end
    return
  end
  local cpt = max(2, floor(sp.cards * (tier == "hero" and 1 or 0.8) + 0.5))
  for _, tp2 in ipairs(tips) do
    local p, d = tp2[1], tp2[2]
    if sp.hang then -- willow: strands hanging from the tip and along the twig
      for k = 1, cpt + 2 do
        local o = add(p, { R(-4, 4), R(-2, 1), R(-4, 4) })
        local out = norm({ o[1] - crownC[1] + R(-0.3, 0.3), 0, o[3] - crownC[3] + R(-0.3, 0.3) })
        local L = sp.cardS * T.s * R(2.4, 4.2)
        card(B, o, out, { 0, 1, 0 }, sp.cardS * T.s * R(0.9, 1.2), L, M.CELLS.willow, crown, leafColAt(o), true, 0.4)
      end
    else
      for k = 1, cpt do
        local o = add(p, { R(-1, 1) * sp.cardS * 0.45, R(-0.4, 0.8) * sp.cardS * 0.45, R(-1, 1) * sp.cardS * 0.45 })
        local out = norm(add(mul(norm(sub(o, crownC)), 1.0), { R(-0.6, 0.6), R(-0.2, 0.7), R(-0.6, 0.6) }))
        local up = norm(add(d, { 0, 0.6, 0 }))
        local s = sp.cardS * T.s * R(0.85, 1.2)
        card(B, o, out, up, s, s, (k % 3 == 0) and M.CELLS.broad or sp.cell, crown, leafColAt(o), false, 0.3)
      end
    end
  end
  if not sp.hang and tier ~= "far" then -- the crown's inner fill: cards inside the shell (the occlusion darkens them)
    for k = 1, (tier == "hero" and 70 or 46) do
      local a, y = R(0, 2 * pi), R(-0.5, 0.8)
      local rr = R(0.35, 0.8)
      local p = add(crownC, { cos(a) * sp.crownR * rr, y * sp.crownR * 0.45, sin(a) * sp.crownR * rr })
      local out = norm(add(sub(p, crownC), { 0, 4, 0 }))
      local s = sp.cardS * T.s * R(1.0, 1.3)
      card(B, p, out, { 0, 1, 0 }, s, s, M.CELLS.broad, crown, lerp(sp.leaf, sp.leaf2, R()), false, 0.3)
    end
  end
  if sp.vines and tier == "hero" then -- hanging ivy strands from the big limbs
    for k = 1, 18 do
      local tp3 = tips[1 + floor(R() * #tips)]
      local p = lerp(trunkTop, tp3[1], R(0.35, 0.8))
      local out = norm({ p[1] - crownC[1] + R(-0.3, 0.3), 0, p[3] - crownC[3] + R(-0.3, 0.3) })
      card(B, p, out, { 0, 1, 0 }, R(5, 7), R(18, 34), M.CELLS.ivy, nil, lerp(sp.leaf, { 0.3, 0.45, 0.2 }, 0.5), true, 0.2)
    end
  end
  if sp.moss and tier == "hero" then -- moss: the trunk's upward faces greened (the bark texture still shows through)
    for _, v in ipairs(B.v) do
      if v[12] <= 0.06 and v[5] > 0.25 and v[2] < 40 then local k = min(1, (v[5] - 0.25) * 1.6) * 0.7; v[9], v[10], v[11] = v[9] * (1 - k) + 0.24 * k, v[10] * (1 - k) + 0.36 * k, v[11] * (1 - k) + 0.12 * k end
    end
  end
end

local function growConifer(B, sp, tier, R)
  local T = M.TIER[tier]
  local H = 100
  local crownC, crown = { 0, 52, 0 }, { { 0, 52, 0 }, 34 }
  local tp, tr = {}, {}
  for i = 0, 8 do local t = i / 8; tp[#tp + 1] = { sin(t * 2) * 0.6, -2 + t * (H + 2), cos(t * 1.7) * 0.5 }; tr[#tr + 1] = sp.trunkR * (1 - 0.92 * t) + 0.12 end
  tube(B, tp, tr, tier == "far" and 5 or T.sides, sp.bark, 0, 0.1, sp.ridge, trunkFlare(sp, R))
  local nw = tier == "far" and 7 or floor(sp.whorls * (tier == "hero" and 1 or 0.75) + 0.5)
  for w = 1, nw do
    local t = (w - 0.5) / nw
    local y = H * (0.16 + 0.8 * t)
    local reach = (1 - t) ^ 0.9 * 30 + 4
    local nb = tier == "far" and 5 or (tier == "hero" and 8 or 6)
    for b = 1, nb do
      local a = b / nb * 2 * pi + w * 0.7 + R(-0.2, 0.2)
      local d = norm({ cos(a), 0.05 - 0.25 * (1 - t), sin(a) })
      local base = { 0, y, 0 }
      local pts, dEnd = limbPath(base, d, reach, 3, { 0, -0.25, 0 }, R, 0.06)
      if tier ~= "far" then tube(B, pts, { sp.trunkR * 0.3 * (1 - t) + 0.25, 0.3, 0.2, 0.1 }, 4, sp.bark, 0.1, 0.6, 0) end
      local nc = tier == "far" and 1 or (tier == "hero" and 5 or 3)
      for k = 1, nc * (tier == "far" and 1 or 2) do
        local kk = (k - 1) % nc + 1
        local q = lerp(base, pts[#pts], (kk - 0.3) / nc)
        local s = sp.cardS * (tier == "far" and 2.2 or T.s) * (0.7 + 0.5 * (1 - t))
        local side = perp(d)
        local out = k > nc and norm(add(side, { 0, 0.5, 0 })) or norm({ d[1] * 0.4, 1, d[3] * 0.4 }) -- (a flat spray + a crossed one: full from any side)
        local p = add(q, mul(d, -s * 0.15))
        local col = lerp(sp.leaf, sp.leaf2, R())
        local before = #B.v
        card(B, p, out, norm(add(d, { 0, -0.15, 0 })), s * 0.95, s * 1.15, M.CELLS.needle, crown, col, false, 0.35)
        if sp.snow then for vi = before + 1, #B.v do local v = B.v[vi]; local k2 = 0.55; v[9], v[10], v[11] = v[9] * (1 - k2) + 0.86 * k2, v[10] * (1 - k2) + 0.9 * k2, v[11] * (1 - k2) + 0.96 * k2 end end
      end
    end
  end
end

local function growFern(B, tier, R)
  local n = tier == "hero" and 14 or 8
  local col = { 0.3, 0.5, 0.18 }
  for k = 1, n do
    local a = k / n * 2 * pi + R(-0.2, 0.2)
    local d = { cos(a), 0, sin(a) }
    local L = R(9, 13)
    local segs = tier == "hero" and 3 or 2
    local p = { 0, 0, 0 }
    local up = norm({ d[1] * 0.45, 1, d[3] * 0.45 })
    local u0, v0, u1, v1 = cellUV(M.CELLS.fern)
    local side = norm(cross(up, d))
    local prevL, prevR
    for s = 0, segs do -- an arching strip (the frond bends over)
      local t = s / segs
      local dir = norm(lerp(up, { d[1], -0.35, d[3] }, t * 0.9))
      if s > 0 then p = add(p, mul(dir, L / segs)) end
      local w = 4.2 * (1 - 0.35 * t)
      local nrm = norm(cross(side, dir)); if nrm[2] < 0 then nrm = mul(nrm, -1) end
      local cv = v1 + (v0 - v1) * t
      local c = { col[1] * (0.7 + 0.3 * t), col[2] * (0.7 + 0.3 * t), col[3] * (0.7 + 0.3 * t) }
      local iL = vert(B, add(p, mul(side, -w)), norm(add(nrm, mul(side, -0.4))), u0, cv, c, 0.2 + 0.8 * t)
      local iR = vert(B, add(p, mul(side, w)), norm(add(nrm, mul(side, 0.4))), u1, cv, c, 0.2 + 0.8 * t)
      if prevL then local I = B.i; I[#I + 1] = prevL; I[#I + 1] = prevR; I[#I + 1] = iR; I[#I + 1] = prevL; I[#I + 1] = iR; I[#I + 1] = iL end
      prevL, prevR = iL, iR
    end
  end
end

-- a fallen mossy log along +x (length 60, centred), bark, a splintered end, branch stubs, moss on top, ferns sprouting;
-- or a cut stump (radius 4, flared roots, a pale cut face with rings)
local function growLog(B, tier, R, stump)
  local bark, moss = { 0.34, 0.27, 0.2 }, { 0.24, 0.36, 0.12 }
  local sides = tier == "hero" and 14 or 9
  if stump then
    local pts, rr = {}, {}
    for i = 0, 4 do local t = i / 4; pts[#pts + 1] = { 0, -1 + t * 4.2, 0 }; rr[#rr + 1] = 4 * (1 + 0.25 * (1 - t)) end
    tube(B, pts, rr, sides, bark, 0, 0, 0.06, trunkFlare({ flare = 1.6, roots = 5 }, R))
    local top, first = 3.2, #B.v + 1
    vert(B, { 0, top, 0 }, { 0, 1, 0 }, 2.5, 0.5, { 0.62, 0.5, 0.36 }, 0)
    for j = 0, sides do local a = j / sides * 2 * pi; local r = 4 * (1 + 0.25 * 0) * 0.98
      local ring = 0.55 + 0.12 * sin(j * 1.7)
      vert(B, { cos(a) * r, top + R(-0.2, 0.15), sin(a) * r }, { 0, 1, 0 }, 2 + j / sides, 0.0, { ring, ring * 0.8, ring * 0.58 }, 0) end
    for j = 1, sides do local I = B.i; I[#I + 1] = first; I[#I + 1] = first + j; I[#I + 1] = first + j + 1 end
    return
  end
  local pts, rr = {}, {}
  local n = tier == "hero" and 10 or 5
  for i = 0, n do local t = i / n; pts[#pts + 1] = { -30 + 60 * t, 3.2 + sin(t * 2.5) * 0.8 - t * 0.6, sin(t * 3.1) * 1.5 }; rr[#rr + 1] = 3.6 * (1 - 0.3 * t) end
  local before = #B.v
  tube(B, pts, rr, sides, bark, 0, 0, 0.07, function(a, t) return (t > 0.95) and (1 + 0.25 * sin(a * 9)) or 1 end)
  for vi = before + 1, #B.v do local v = B.v[vi]; if v[5] > 0.35 then local k = min(1, (v[5] - 0.35) * 1.7) * 0.8; v[9], v[10], v[11] = v[9] * (1 - k) + moss[1] * k, v[10] * (1 - k) + moss[2] * k, v[11] * (1 - k) + moss[3] * k end end
  for k = 1, (tier == "hero" and 4 or 2) do -- broken branch stubs
    local p = pts[1 + floor(R(0.2, 0.8) * n)]
    local d = norm({ R(-0.3, 0.3), R(0.3, 1), (k % 2 == 0) and 1 or -1 })
    local q = add(p, mul(d, R(4, 9)))
    tube(B, { add(p, mul(d, 2)), q }, { 1.1, 0.5 }, 5, bark, 0, 0, 0)
  end
  if tier == "hero" then -- ferns + ivy sprouting from the log's crown
    for k = 1, 6 do
      local p = pts[1 + floor(R(0.1, 0.9) * n)]
      local o = add(p, { R(-2, 2), 3, R(-2, 2) })
      local out = norm({ R(-1, 1), 0.6, R(-1, 1) })
      card(B, o, out, { 0, 1, 0 }, R(5, 7), R(6, 8), M.CELLS.fern, nil, { 0.32, 0.5, 0.18 }, false, 0.3)
    end
  end
end

local FMT = { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local meshCache = {}
-- the mesh for an id "fol5_<species>_<tier>_<variant>" (cached): { mesh, n (vertices), foliage = true } or nil
function M.mesh(id)
  local m = meshCache[id]
  if m ~= nil then return m or nil end
  meshCache[id] = false
  if not M.available() then return nil end
  local species, tier, var = id:match("^fol5_(%a+)_(%a+)_(%w+)$")
  if not species then return nil end
  local atlas, bark = M.textures()
  if not atlas then return nil end
  local t0 = love.timer.getTime()
  local ok, e = pcall(function()
    local B = newB()
    local R = rng(#id * 977 + (var:byte(1) or 97) * 131 + (tier:byte(1) or 0) * 17)
    if species == "fern" then growFern(B, tier, R)
    elseif species == "log" or species == "stump" then growLog(B, tier, R, species == "stump")
    else
      local sp = M.SPECIES[species]
      if not sp then return end
      if sp.conifer then growConifer(B, sp, tier, R) else growBroad(B, sp, tier, R) end
    end
    if #B.v == 0 then return end
    local verts = {}
    for i, v in ipairs(B.v) do verts[i] = { v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12] } end
    local mesh = love.graphics.newMesh(FMT, verts, "triangles", "static")
    mesh:setVertexMap(B.i)
    mesh:setTexture(atlas)
    m = { mesh = mesh, n = #B.v, tris = #B.i / 3, foliage = true, species = species, tier = tier }
  end)
  if not ok then M.stats.err = "mesh " .. id .. ": " .. tostring(e); return nil end
  if m then meshCache[id] = m; M.stats.built = M.stats.built + 1; M.stats.verts = M.stats.verts + m.n; M.stats.ms[id] = (love.timer.getTime() - t0) * 1000 end
  return m or nil
end

-- cpworld6: the REAL vertex / triangle count of a foliage id without a GPU (the same builders, no mesh / atlas): the tests and
-- CpcWorld.FOL_COUNT measure the montage places' real foliage path headless. { n = vertices, tris } or nil (cached).
local countCache = {}
function M.count(id)
  local c = countCache[id]
  if c ~= nil then return c or nil end
  countCache[id] = false
  local species, tier, var = tostring(id):match("^fol5_(%a+)_(%a+)_(%w+)$")
  if not species then return nil end
  local ok, res = pcall(function()
    local B = newB()
    local R = rng(#id * 977 + (var:byte(1) or 97) * 131 + (tier:byte(1) or 0) * 17)
    if species == "fern" then growFern(B, tier, R)
    elseif species == "log" or species == "stump" then growLog(B, tier, R, species == "stump")
    else
      local sp = M.SPECIES[species]
      if not sp then return nil end
      if sp.conifer then growConifer(B, sp, tier, R) else growBroad(B, sp, tier, R) end
    end
    if #B.v == 0 then return nil end
    return { n = #B.v, tris = #B.i / 3 }
  end)
  if ok and res then countCache[id] = res; return res end
  return nil
end -- cpworld6

-- ==== the shader ===================================================================================================
M.SRC = [[
varying vec3 vN; varying vec3 vW; varying vec4 vC; varying float vBark;
#ifdef VERTEX
uniform mat4 viewProj; uniform mat4 model; uniform float flipY; uniform float time; uniform float flutter;
attribute vec3 VertexNormal;
vec4 position(mat4 tp, vec4 vp) {
  vec4 w = model * vec4(vp.xyz, 1.0);
  float sw = VertexColor.a;
  float ph = dot(w.xyz, vec3(0.071, 0.053, 0.067));
  w.xyz += sw * sw * flutter * vec3(sin(time * 2.3 + ph), 0.5 * sin(time * 3.7 + ph * 1.3), cos(time * 1.9 + ph * 0.8));
  vW = w.xyz; vN = (model * vec4(VertexNormal, 0.0)).xyz; vC = VertexColor; vBark = step(1.5, VertexTexCoord.x);
  vec4 p = viewProj * w; p.y *= flipY; return p;
}
#endif
#ifdef PIXEL
uniform Image barkTex;
uniform vec3 sunDir; uniform vec3 sunCol; uniform vec3 ambTop; uniform vec3 ambBot; uniform vec3 eye;
uniform vec3 fogCol; uniform float fogDen; uniform vec3 pPos[4]; uniform vec3 pCol[4]; uniform float trans; uniform float clipY;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  if (vW.y < clipY) discard;
  vec4 t;
  if (vBark > 0.5) t = Texel(barkTex, uv); else t = Texel(tex, uv);
  if (t.a < 0.42) discard;
  vec3 n = normalize(vN);
  vec3 v = normalize(eye - vW);
  if (vBark > 0.5 && dot(n, v) < 0.0) n = -n;
  vec3 base = t.rgb * vC.rgb;
  vec3 L = -sunDir;
  float d = dot(n, L);
  float wrap = vBark > 0.5 ? max(d, 0.0) : max(d * 0.7 + 0.3, 0.0); // leaves: wrapped diffuse (soft crowns)
  vec3 amb = mix(ambBot, ambTop, n.y * 0.5 + 0.5);
  vec3 pl = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec3 dl = pPos[i] - vW; float dd = dot(dl, dl);
    pl += pCol[i] * max(dot(n, dl * inversesqrt(max(dd, 0.0001))), 0.0) / (1.0 + dd * 0.00035);
  }
  vec3 col = base * (amb + sunCol * wrap + pl);
  if (vBark < 0.5) { // translucency: light through the leaf from behind + the glow looking toward the sun
    float back = max(-d, 0.0) * 0.45 + pow(max(dot(-v, L), 0.0), 6.0) * 1.1;
    col += base * vec3(1.0, 1.08, 0.75) * sunCol * back * trans;
    vec3 h = normalize(v + L);
    col += sunCol * pow(max(dot(n, h), 0.0), 24.0) * 0.06; // a faint waxy sheen
  }
  float f = 1.0 - exp(-fogDen * length(eye - vW));
  col = mix(col, fogCol, clamp(f, 0.0, 1.0));
  return vec4(col, 1.0);
}
#endif
]]
local sh
local function shader()
  if sh == nil then
    local ok, s = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(M.SRC))
    if not ok then M.stats.err = "shader: " .. tostring(s); print("cpworld5 foliage shader: " .. tostring(s)); s = false end
    sh = s
  end
  return sh or nil
end
M.shader = shader
local function send(s, k, ...) pcall(s.send, s, k, ...) end
local sentFor, sentEye = nil, nil
-- draw one foliage instance (CpcWorld.drawInst); env from the player's shot state (R.S.env: vp / eye / sun after begin)
function M.draw(R, m, model, t)
  local env = R and R.S and R.S.env
  local s = env and env.vp and shader()
  if not (s and m and m.mesh) then return false end
  local g = love.graphics
  local ok, e = pcall(function()
    g.setShader(s)
    if sentFor ~= env.vp or sentEye ~= env.eye then
      sentFor, sentEye = env.vp, env.eye
      require("src.colosseum.plus.intro.CpiGfx").sendMat(s, "viewProj", env.vp)
      send(s, "flipY", env.flipY or -1)
      send(s, "sunDir", env.sunDir or { 0, -1, 0 }); send(s, "sunCol", env.sunCol or { 1, 1, 1 })
      send(s, "ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); send(s, "ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
      send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "fogCol", env.fogCol or { 0, 0, 0 }); send(s, "fogDen", env.fogDen or 0)
      local pp, pc = {}, {}
      for i = 1, 4 do local p = env.points and env.points[i]; pp[i] = p and p[1] or { 0, -9999, 0 }; pc[i] = p and p[2] or { 0, 0, 0 } end
      send(s, "pPos", unpack(pp)); send(s, "pCol", unpack(pc))
      send(s, "trans", M.TRANS or 0.42); send(s, "clipY", env.clipY or -1e9)
      local _, bark = M.textures(); if bark then send(s, "barkTex", bark) end
      send(s, "flutter", (R.low and 0.25) or 0.4)
    end
    send(s, "time", t or 0)
    require("src.colosseum.plus.intro.CpiGfx").sendMat(s, "model", model)
    g.draw(m.mesh)
  end)
  if R.litSh then g.setShader(R.litSh) else g.setShader() end
  if not ok then M.stats.err = "draw: " .. tostring(e); return false end
  M.stats.draws = M.stats.draws + 1
  return true
end
function M.resetFrame() sentFor, sentEye = nil, nil end

return M
