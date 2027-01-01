-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 1: ROCK FACES over an assembled room's flat walls (COLOSSEUM_PLUS.md 19 / 17.17).
--
-- hm/HmDress draws a canyon's / cave's perimeter and its inner `walls` as plain axis boxes: a flat textured face and
-- a straight top line - next to the disc's own rooms (Agate's mossy cliffs, Pyrite's canyon, the Relic Cave) they
-- read as cardboard. A room's `ground.polish` record adds, at build time, to the same dressed mesh (the field's light
-- set lights it):
--
--   polish = {
--     rock = <dress record>?,     -- the face picture BY REFERENCE (hm/HmDress.resolve); default ground.dress.wall
--     faces = {                   -- a displaced rock skin in front of every inner wall face that stands >= minH
--       inset = u?,               -- how far the skin stands out from the flat face (mean, default 3)
--       peaks = u?,               -- the jagged top: up to u above the wall top (default 14, 0 = flat top)
--       south = bool?,            -- the camera-side perimeter too (default false: it would hide the room)
--       minH = u?,                -- lower walls are left alone (default 8: lips, curbs, hedges)
--       skip = { { x0, z0, x1, z1 } }?, -- leave these spans flat (a door, a tunnel mouth)
--       tint = { r, g, b }?,      -- the skin's base vertex colour (default a warm grey, the disc's baked light)
--     },
--     scree = { n = per 100 u?, r = u?, h = u? }?,   -- loose rock mounds at the faces' feet (planar-mapped rock)
--     surfaces = { name = <dress record> }?,         -- pictures for trails / patches (else ground.terrain.surfaces)
--     trails = { { pts = { { x, z } }, w, s?, tint? } }?,  -- winding walkways, the picture running ALONG the line
--     patches = { { x, z, r, s, tint?, y? } }?,      -- SOFT ground patches (smooth outlines)
--     fit = bool?,                                   -- polish4: patches keep to their own tier - a cell is dropped where
--                                                    -- the room's levels / ramps / plates put the ground at another
--                                                    -- height than the patch's y, or over the room's lava (a terraced
--                                                    -- town: Cinderstep), so no patch hangs over a drop
--   }                                                 -- faces = false: trails / patches only
--
-- Everything is original geometry; the picture is a disc atlas sub-rectangle named by room / material / texels -
-- nothing from the disc is stored. Pure helpers (segments, displacement) are exported for the tests.

local M = {}
M.stats = { builds = 0, faces = 0, scree = 0, tris = 0, ms = 0 }
M.TUCK = 0.4 -- zfight1: how far behind the flat face a skin's tucked end sits (u)
M.STRATA6 = true -- cpsalv6: rock skins carry the room's sandstone beds (ground.sculpt.strata; PolishSculpt.strataOf)
M.SOFT = 0.38 -- polish2: patches / trails fade out over this share of their radius / width (false = round 1's hard outlines)
local floor, min, max, abs, sqrt, cos, sin = math.floor, math.min, math.max, math.abs, math.sqrt, math.cos, math.sin
local EPS = 0.01

local function TT() return require("src.colosseum.plus.town.TownTerrain") end

-- the inner faces of the room's walls: { axis = "x" | "z", c, a0, a1, h, out = +-1 (toward the open floor) }
function M.segments(def, opts)
  opts = opts or {}
  local G = require("src.colosseum.plus.hm.HmGround")
  local h = def.wallH or G.WALL_H[def.kind or "hall"] or 34
  local minH = opts.minH or 8
  local out = {}
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  local function add(sg) if sg.h >= minH and sg.a1 - sg.a0 >= 6 then out[#out + 1] = sg end end
  -- the perimeter (inner faces)
  add({ axis = "z", c = z0, a0 = x0, a1 = x1, h = h, out = 1, perim = "n" })
  if opts.south and not G.south(def) then add({ axis = "z", c = z1, a0 = x0, a1 = x1, h = def.southH or h, out = -1, perim = "s" }) end -- polish7: southH
  add({ axis = "x", c = x0, a0 = z0, a1 = z1, h = h, out = 1, perim = "w" })
  add({ axis = "x", c = x1, a0 = z0, a1 = z1, h = h, out = -1, perim = "e" })
  -- the inner walls: every side that faces the room (not a side flush with the perimeter)
  for _, w in ipairs(require("src.colosseum.plus.polish.PolishEdge").drawWalls(def, true)) do -- polish8: the camera cut (polish/PolishEdge)
    local wh = w[5] or h
    if w[2] > z0 + EPS then add({ axis = "z", c = w[2], a0 = max(x0, w[1]), a1 = min(x1, w[3]), h = wh, out = -1, low = w.cut8 }) end
    if w[4] < z1 - EPS and (opts.south or w[4] < z1 - 30) then add({ axis = "z", c = w[4], a0 = max(x0, w[1]), a1 = min(x1, w[3]), h = wh, out = 1, low = w.cut8 }) end
    if w[1] > x0 + EPS then add({ axis = "x", c = w[1], a0 = max(z0, w[2]), a1 = min(z1, w[4]), h = wh, out = -1, low = w.cut8 }) end
    if w[3] < x1 - EPS then add({ axis = "x", c = w[3], a0 = max(z0, w[2]), a1 = min(z1, w[4]), h = wh, out = 1, low = w.cut8 }) end
  end
  -- spans left flat (doors, mouths): cut out of the segments
  if opts.skip and #opts.skip > 0 then
    local cut = {}
    for _, sg in ipairs(out) do
      local list = {}
      for _, s in ipairs(opts.skip) do
        if sg.axis == "z" and sg.c >= s[2] - EPS and sg.c <= s[4] + EPS then list[#list + 1] = { s[1], s[3] } end
        if sg.axis == "x" and sg.c >= s[1] - EPS and sg.c <= s[3] + EPS then list[#list + 1] = { s[2], s[4] } end
      end
      for _, piece in ipairs(TT().subtract(sg.a0, sg.a1, list, 6)) do
        local n = {}
        for k, v in pairs(sg) do n[k] = v end
        n.a0, n.a1 = piece[1], piece[2]
        cut[#cut + 1] = n
      end
    end
    out = cut
  end
  return out
end

-- the displacement of a face point (a along the face, b up it, L its length, H its height) -> d (out from the
-- flat face), dy (the top's rise); ends tucked back so the skin meets the flat face with no floating edge
function M.displace(a, b, L, H, seed, inset, peaks)
  local vn = TT().vnoise
  local n1 = vn(a / 11, b / 9, seed)
  local n2 = vn(a / 29, b / 21, seed + 3)
  local n3 = vn(a / 4.5, b / 4.5, seed + 9)
  local d = inset * (0.25 + 0.9 * n1 + 0.7 * n2) + 1.3 * n3
  local t = H > 0 and b / H or 0
  d = d + 3.5 * max(0, 1 - t * 3.5) ^ 2 -- a scree flare at the foot
  local endK = min(1, a / 4, (L - a) / 4)
  d = d * max(0, endK)
  local dy = 0
  if b >= H - EPS then
    -- the broken top line: big slow bumps + small teeth
    dy = (peaks * (0.15 + 0.85 * vn(a / 37, 3, seed + 5) ^ 1.4) + peaks * 0.18 * vn(a / 6, 7, seed + 13)) * max(0, endK)
  end
  return d, dy
end

local function put(B, p, u, v, c, n)
  local t, k = B.v, B.n
  t[k + 1], t[k + 2], t[k + 3] = p[1], p[2], p[3]
  t[k + 4], t[k + 5] = u, v
  t[k + 6], t[k + 7], t[k + 8], t[k + 9] = c[1], c[2], c[3], c[4] or 255 -- (polish2: c[4] = a soft edge's alpha)
  t[k + 10], t[k + 11], t[k + 12] = n[1], n[2], n[3]
  B.n = k + 12
end
local function nrm(ax, ay, az, bx, by, bz, want)
  local x, y, z = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
  local l = sqrt(x * x + y * y + z * z)
  if l < 1e-9 then return { 0, 1, 0 } end
  x, y, z = x / l, y / l, z / l
  if want and x * want[1] + y * want[2] + z * want[3] < 0 then x, y, z = -x, -y, -z end
  return { x, y, z }
end
local function ruv(r, fa, fb) return r[1] + (r[2] - r[1]) * fa, r[4] - (r[4] - r[3]) * fb end

-- one rock skin over a segment: a grid of cells that never straddle a picture tile; each quad's own normal
-- (so the field's light picks out the relief), vertex colour = base x noise x foot darkening (the disc's baked AO)
local function skin(B, S, sg, seed, o, stS, stSeed) -- cpsalv6: stS / stSeed = the room's sandstone beds (PolishSculpt.strataOf)
  local L, H = sg.a1 - sg.a0, sg.h
  local SM = stS and require("src.colosseum.plus.polish.PolishSculpt").strataMul -- cpsalv6
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  local cuts = TT().cuts
  local as, bs = cuts(L, max(3, tu / 4), tu), cuts(H, max(3, min(tv / 3, H / 2)), tv)
  local base = o.tint or { 214, 206, 198 }
  local pts, col = {}, {}
  -- polish9: a face running TOWARD the camera (axis x: the side walls, seen edge-on from the field camera) or a camera-cut
  -- shelf stands right beside / in front of Wes's walk - a skin bulging 10-16 u off it crossed him as a thin sliver (the
  -- coordinator's pairs8 critique). Its relief there is scaled to keep within `sideOut` (default 2.5 u) of the collision face.
  local kOut = 1
  if sg.axis == "x" or sg.low then
    local inset = o.inset or 3
    kOut = min(1, (o.sideOut or 2.5) / (inset * 1.85 + 1.3 + 3.5))
  end
  for i = 1, #as do
    pts[i], col[i] = {}, {}
    for j = 1, #bs do
      local a, b = as[i], bs[j]
      local d, dy = M.displace(sg.a0 + a, b, L, H, seed, o.inset or 3, sg.low and min(o.peaks or 14, H * 0.3) or o.peaks or 14) -- polish8: a camera-cut shelf keeps a low broken top
      d = d * kOut -- polish9
      if M.TUCK > 0 then d = d - M.TUCK * max(0, 1 - d / (2 * M.TUCK)) end -- zfight1: the tucked ends go just BEHIND the flat face (they lay ON it: the skin and the wall flickered there)
      -- a tucked end must meet the flat face exactly
      local y = b + dy
      if sg.axis == "z" then pts[i][j] = { sg.a0 + a, y, sg.c + sg.out * d } else pts[i][j] = { sg.c + sg.out * d, y, sg.a0 + a } end
      -- light and dark masses + strata bands (the disc's cliffs carry strong baked light, 17.16's LoD study)
      local k = 0.6 + 0.5 * TT().vnoise((sg.a0 + a) / 13, b / 11, seed + 11)
      k = k * (0.9 + 0.14 * math.sin(b / 4.5 + 2.5 * TT().vnoise((sg.a0 + a) / 40, 1, seed + 19)))
      local foot = 0.72 + 0.28 * min(1, b / 10)
      local sr, sgc, sb = 1, 1, 1 -- cpsalv6: the sandstone beds (world y, the face up = 0: full share)
      if SM then local pp = pts[i][j]; sr, sgc, sb = SM(stS, pp[1], pp[2], pp[3], 0, stSeed) end
      col[i][j] = { min(255, floor(base[1] * k * foot * sr)), min(255, floor(base[2] * k * foot * sgc)), min(255, floor(base[3] * k * foot * sb)) } -- cpsalv6: * beds
    end
  end
  local want = sg.axis == "z" and { 0, 0, sg.out } or { sg.out, 0, 0 }
  local r = S.rect
  local n = 0
  for i = 1, #as - 1 do
    local ta = floor(as[i] / tu + EPS) * tu
    for j = 1, #bs - 1 do
      local tb = floor(bs[j] / tv + EPS) * tv
      local fa0, fa1 = (as[i] - ta) / tu, (as[i + 1] - ta) / tu
      local fb0, fb1 = (bs[j] - tb) / tv, (bs[j + 1] - tb) / tv
      local p1, p2, p3, p4 = pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]
      local nn = nrm(p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3], p4[1] - p1[1], p4[2] - p1[2], p4[3] - p1[3], want)
      local u1, v1 = ruv(r, fa0, fb0); local u2, v2 = ruv(r, fa1, fb0); local u3, v3 = ruv(r, fa1, fb1); local u4, v4 = ruv(r, fa0, fb1)
      put(B, p1, u1, v1, col[i][j], nn); put(B, p2, u2, v2, col[i + 1][j], nn); put(B, p3, u3, v3, col[i + 1][j + 1], nn)
      put(B, p1, u1, v1, col[i][j], nn); put(B, p3, u3, v3, col[i + 1][j + 1], nn); put(B, p4, u4, v4, col[i][j + 1], nn)
      n = n + 2
    end
  end
  -- the cap: from the skin's broken top line back over the wall (away from the room), down to the wall top,
  -- so the peaks read as a ridge from above and from the side
  local P = 18
  if (o.peaks or 14) > 0 then
    local j = #bs
    for i = 1, #as - 1 do
      local p1, p2 = pts[i][j], pts[i + 1][j]
      local function back(p, a)
        local b = 0.5 + 0.5 * TT().vnoise((sg.a0 + a) / 9, 5, seed + 17)
        if sg.axis == "z" then return { p[1], H - 0.2, sg.c - sg.out * P * b } end
        return { sg.c - sg.out * P * b, H - 0.2, p[3] }
      end
      local q1, q2 = back(p1, as[i]), back(p2, as[i + 1])
      local nn = nrm(p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3], q1[1] - p1[1], q1[2] - p1[2], q1[3] - p1[3], { 0, 1, 0 })
      local fa0 = (as[i] - floor(as[i] / tu + EPS) * tu) / tu
      local fa1 = (as[i + 1] - floor(as[i] / tu + EPS) * tu) / tu
      local u1, v1 = ruv(r, fa0, 1); local u2, v2 = ruv(r, fa1, 1); local u3, v3 = ruv(r, fa1, 0.6); local u4, v4 = ruv(r, fa0, 0.6)
      local c1, c2 = col[i][j], col[i + 1][j]
      local cd = { floor(c1[1] * 0.8), floor(c1[2] * 0.8), floor(c1[3] * 0.8) }
      put(B, p1, u1, v1, c1, nn); put(B, p2, u2, v2, c2, nn); put(B, q2, u3, v3, cd, nn)
      put(B, p1, u1, v1, c1, nn); put(B, q2, u3, v3, cd, nn); put(B, q1, u4, v4, cd, nn)
      n = n + 2
    end
  end
  return n
end

-- a loose rock (a low displaced cone, planar-mapped)
local function rock(B, S, k, seed)
  local hash2 = TT().hash2
  local N = 7
  local r, h = k.r, k.h
  local ring, top = {}, {}
  for i = 0, N - 1 do
    local a = i / N * math.pi * 2
    local rr = r * (0.7 + 0.5 * hash2(i, seed, 3))
    ring[i] = { k.x + cos(a) * rr, (k.y or 0) - 0.3, k.z + sin(a) * rr } -- (polish9: k.y = a rock on a shelf top)
    local tr = rr * (0.4 + 0.3 * hash2(i, seed, 5))
    top[i] = { k.x + cos(a + 0.4) * tr, (k.y or 0) + h * (0.6 + 0.4 * hash2(i, seed, 7)), k.z + sin(a + 0.4) * tr }
  end
  local apex = { k.x, (k.y or 0) + h, k.z }
  local rect = S.rect
  local function uv(p) return ruv(rect, max(0, min(1, (p[1] - k.x) / (2.4 * r) + 0.5)), max(0, min(1, (p[2] - (k.y or 0)) / (h * 1.5) * 0.5 + (p[3] - k.z) / (4.8 * r) + 0.25))) end
  local c = k.tint or { 186, 178, 170 }
  local ct = { min(255, c[1] + 22), min(255, c[2] + 22), min(255, c[3] + 22) }
  local n = 0
  for i = 0, N - 1 do
    local j = (i + 1) % N
    local p1, p2, p3, p4 = ring[i], ring[j], top[j], top[i]
    local nn = nrm(p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3], p4[1] - p1[1], p4[2] - p1[2], p4[3] - p1[3], { (p1[1] + p2[1]) / 2 - k.x, 0.3, (p1[3] + p2[3]) / 2 - k.z })
    local a1, b1 = uv(p1); local a2, b2 = uv(p2); local a3, b3 = uv(p3); local a4, b4 = uv(p4)
    put(B, p1, a1, b1, c, nn); put(B, p2, a2, b2, c, nn); put(B, p3, a3, b3, ct, nn)
    put(B, p1, a1, b1, c, nn); put(B, p3, a3, b3, ct, nn); put(B, p4, a4, b4, ct, nn)
    local nt = nrm(p3[1] - p4[1], p3[2] - p4[2], p3[3] - p4[3], apex[1] - p4[1], apex[2] - p4[2], apex[3] - p4[3], { 0, 1, 0 })
    local ax, ay = uv(apex)
    put(B, p4, a4, b4, ct, nt); put(B, p3, a3, b3, ct, nt); put(B, apex, ax, ay, ct, nt)
    n = n + 3
  end
  return n
end

-- the scree positions along the segments (pure, seeded): { x, z, r, h }
function M.screeList(segs, sc)
  local hash2 = TT().hash2
  local per = (sc.n or 3) / 100
  local out = {}
  for si, sg in ipairs(segs) do
    local L = sg.a1 - sg.a0
    local cnt = floor(L * per + 0.5)
    for i = 1, cnt do
      local a = sg.a0 + L * (i - 0.5) / cnt + (hash2(si, i, 1) - 0.5) * 18
      a = max(sg.a0 + 4, min(sg.a1 - 4, a))
      local d = 4 + 6 * hash2(si, i, 2)
      local r = (sc.r or 5) * (0.6 + 0.8 * hash2(si, i, 3))
      local h = (sc.h or 4) * (0.6 + 0.8 * hash2(si, i, 4))
      if sg.axis == "z" then out[#out + 1] = { a, sg.c + sg.out * d, r, h } else out[#out + 1] = { sg.c + sg.out * d, a, r, h } end
    end
  end
  return out
end

-- polish9: RUBBLE on the camera-cut shelves (polish/PolishEdge.cutWalls): a block dropped to a low shelf read as a box
-- sawn off with a ruler (the coordinator's pairs8 critique). The disc cuts a camera-side wall as broken rock: loose
-- stones on the shelf top (small near its open north edge, where Wes's line of sight passes) and a fall of bigger
-- blocks against the step where the kept tall part rises. Pure, seeded: { x, z, r, h, y }.
function M.rubbleList(def, opts)
  opts = opts or {}
  local okE, E = pcall(require, "src.colosseum.plus.polish.PolishEdge")
  if not okE or type(def.camCut) ~= "table" then return {} end
  local want = def.camCut.rubble
  if want == nil then want = def.kind == "cave" or def.kind == "canyon" end -- (a built hall gets a coping instead: PolishEdge.apply)
  if not want then return {} end
  local hash2 = TT().hash2
  local list = E.drawWalls(def, true) -- (polish12: not the sculpted rock)
  local out = {}
  local tall = {}
  for _, w in ipairs(list) do if not w.cut8 then tall[#tall + 1] = w end end
  for wi, w in ipairs(list) do
    if w.cut8 then
      local x0, z0, x1, z1, h = w[1], w[2], w[3], w[4], w[5] or 12
      local L, Dd = x1 - x0, z1 - z0
      -- loose stones on the top: small in the north third, larger to the south
      local n = math.max(1, floor(L / 16))
      for i = 1, n do
        local a = x0 + L * (i - 0.5) / n + (hash2(wi, i, 31) - 0.5) * 10
        local t = 0.3 + 0.65 * hash2(wi, i, 32)
        local r = (2.5 + 3 * t) * (0.8 + 0.4 * hash2(wi, i, 33))
        out[#out + 1] = { max(x0 + r, min(x1 - r, a)), z0 + Dd * t, r, (1.5 + 3 * t) * (0.7 + 0.5 * hash2(wi, i, 34)), h }
      end
      -- the fall against the step (a tall part starting at this shelf's south edge)
      for _, b in ipairs(tall) do
        if math.abs(b[2] - z1) < 0.5 and b[1] < x1 and b[3] > x0 then
          local a0, a1 = max(x0, b[1]), min(x1, b[3])
          local m = math.max(1, floor((a1 - a0) / 12))
          for i = 1, m do
            local a = a0 + (a1 - a0) * (i - 0.5) / m + (hash2(wi, i, 41) - 0.5) * 6
            local r = 5 + 3 * hash2(wi, i, 42)
            out[#out + 1] = { max(a0 + 3, min(a1 - 3, a)), z1 - r * 0.6, r, 6 + 5 * hash2(wi, i, 43), h }
          end
        end
      end
    end
  end
  return out
end

-- a TRAIL along a polyline: the picture runs ALONG the trail (a disc path texture whose path runs down the image,
-- e.g. Agate's dirt path) - u across the width, v along the length - with ragged, noisy edges and a soft lift
-- { pts = { { x, z, y? } ... }, w = u, s = surface, y?, lift?, tint? } -> tris
function M.trailWidth(w, s, seed)
  local vn = TT().vnoise
  return w * (0.82 + 0.3 * vn(s / 17, 2, seed) + 0.1 * vn(s / 5, 4, seed + 1))
end
local function trail(B, S, p, seed)
  local w = p.w or 16
  local tw = S.tile                              -- u across: one picture width per tile (the trail's width)
  local tl = S.tile / max(0.05, S.aspect)        -- v along: the picture's own aspect
  local y0 = (p.y or 0) + (p.lift or 0.14)
  local c0 = p.tint or { 236, 236, 236 }
  local r = S.rect
  local n, run = 0, 0
  for i = 1, #p.pts - 1 do
    local a, b = p.pts[i], p.pts[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local L = sqrt(dx * dx + dz * dz)
    if L > 0.5 then
      local ux, uz = dx / L, dz / L
      local px, pz = -uz, ux
      local ext = (i < #p.pts - 1) and w * 0.4 or 0
      local steps = max(1, math.ceil((L + ext) / 6))
      local ya, yb = (a[3] or 0) + y0 - (p.y or 0), (b[3] or 0) + y0 - (p.y or 0)
      for k = 0, steps - 1 do
        local s0, s1 = (L + ext) * k / steps, (L + ext) * (k + 1) / steps
        local w0, w1 = M.trailWidth(w, run + s0, seed), M.trailWidth(w, run + s1, seed)
        local off0 = (TT().vnoise((run + s0) / 23, 9, seed + 2) - 0.5) * w * 0.3
        local off1 = (TT().vnoise((run + s1) / 23, 9, seed + 2) - 0.5) * w * 0.3
        local yy0 = ya + (yb - ya) * min(1, s0 / L)
        local yy1 = ya + (yb - ya) * min(1, s1 / L)
        local function P(s, t, ww, off, yy) return { a[1] + ux * s + px * (t * ww - ww / 2 + off), yy, a[2] + uz * s + pz * (t * ww - ww / 2 + off) } end
        local q1, q2 = P(s0, 0, w0, off0, yy0), P(s0, 1, w0, off0, yy0)
        local q3, q4 = P(s1, 1, w1, off1, yy1), P(s1, 0, w1, off1, yy1)
        -- v along the length (wrapped per tile: one quad never straddles a tile edge closer than a step)
        local v0 = ((run + s0) % tl) / tl
        local v1 = v0 + (s1 - s0) / tl
        if v1 > 1 + EPS then v0, v1 = 0, (s1 - s0) / tl end
        local fu0, fu1 = 0, min(1, w / tw)
        local k1 = 0.9 + 0.16 * TT().vnoise((run + s0) / 9, 1, seed + 5)
        local c = { min(255, floor(c0[1] * k1)), min(255, floor(c0[2] * k1)), min(255, floor(c0[3] * k1)) }
        local nn = { 0, 1, 0 }
        -- polish2: three strips across - the edges fade out (alpha 0 at the rim) instead of a hard outline
        local cols = M.SOFT and { 0, 0.2, 0.8, 1 } or { 0, 1 }
        for ci = 1, #cols - 1 do
          local ta, tb = cols[ci], cols[ci + 1]
          local aa = (M.SOFT and (ci == 1)) and 0 or 255
          local ab = (M.SOFT and (ci == #cols - 1)) and 0 or 255
          local ca, cb = { c[1], c[2], c[3], aa }, { c[1], c[2], c[3], ab }
          local qa0, qb0 = { q1[1] + (q2[1] - q1[1]) * ta, q1[2], q1[3] + (q2[3] - q1[3]) * ta }, { q1[1] + (q2[1] - q1[1]) * tb, q1[2], q1[3] + (q2[3] - q1[3]) * tb }
          local qa1, qb1 = { q4[1] + (q3[1] - q4[1]) * ta, q4[2], q4[3] + (q3[3] - q4[3]) * ta }, { q4[1] + (q3[1] - q4[1]) * tb, q4[2], q4[3] + (q3[3] - q4[3]) * tb }
          local ua, ub = fu0 + (fu1 - fu0) * ta, fu0 + (fu1 - fu0) * tb
          local u1, w1v = ruv(r, ua, v0); local u2, w2v = ruv(r, ub, v0); local u3, w3v = ruv(r, ub, v1); local u4, w4v = ruv(r, ua, v1)
          put(B, qa0, u1, w1v, ca, nn); put(B, qb0, u2, w2v, cb, nn); put(B, qb1, u3, w3v, cb, nn)
          put(B, qa0, u1, w1v, ca, nn); put(B, qb1, u3, w3v, cb, nn); put(B, qa1, u4, w4v, ca, nn)
          n = n + 2
        end
      end
      run = run + L
    end
  end
  return n
end

-- a SOFT PATCH: ground cover with a smooth, irregular outline (town/TownTerrain's patches are whole grid cells, so
-- their outline steps in 6 u squares). Cells of the surface's tile (no cell straddles a picture tile); a cell with a
-- corner inside the outline is kept and its outside corners are pulled in along the radius onto the outline; its
-- uvs follow the moved corners. { x, z, r, y?, s, tint?, seed?, lift? } -> tris
function M.outline(p, seed, ang)
  return p.r * (0.66 + 0.34 * TT().vnoise(cos(ang) * 1.6 + 5, sin(ang) * 1.6 + 5, seed))
end
-- polish4 (pure): the ground height of a terraced room at (x, z) from its levels / plates (the highest that holds the
-- point; nil on a ramp - a slope, never flat cover)
function M.groundAt(def, x, z)
  for _, r in ipairs(def.ramps or {}) do
    if x >= min(r[1], r[3]) and x <= max(r[1], r[3]) and z >= min(r[2], r[4]) and z <= max(r[2], r[4]) then return nil end
  end
  local h = 0
  for _, l in ipairs(def.levels or {}) do
    if x >= min(l[1], l[3]) and x <= max(l[1], l[3]) and z >= min(l[2], l[4]) and z <= max(l[2], l[4]) and (l[5] or 0) > h then h = l[5] or 0 end
  end
  for _, l in ipairs(def.plates or {}) do
    if x >= min(l[1], l[3]) and x <= max(l[1], l[3]) and z >= min(l[2], l[4]) and z <= max(l[2], l[4]) and (l[5] or 0) > h then h = l[5] or 0 end
  end
  return h
end

-- grasslip1 (pure): a raised patch without `fit` ran out past its terrace as a flat sheet over the drop: -> the rectangle of the
-- one level that carries it, a hand inside its edge (nil: on the floor, or no such level; second value true: a terrace made of
-- several levels, so the patch keeps to their sum cell by cell)
function M.tierRect(def, p)
  local y = p.y or 0
  if y <= 3 then return nil end
  for _, l in ipairs(def.levels or {}) do
    local x0, z0, x1, z1 = min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4])
    if abs((l[5] or 0) - y) <= 0.6 and p.x > x0 + 1 and p.x < x1 - 1 and p.z > z0 + 1 and p.z < z1 - 1 then 
      for _, m in ipairs(def.levels) do
        if m ~= l and abs((m[5] or 0) - y) <= 0.6 and min(m[1], m[3]) <= x1 + 1 and max(m[1], m[3]) >= x0 - 1 and min(m[2], m[4]) <= z1 + 1 and max(m[2], m[4]) >= z0 - 1 then return nil, true end
      end
      return { x0 + 0.5, z0 + 0.5, x1 - 0.5, z1 - 0.5 }
    end
  end
end

local function softPatch(B, S, p, seed)
  local r = p.r
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect)
  -- cell sizes that divide the tile exactly, the grid aligned to world multiples (no cell straddles a tile)
  local su, sv = tu / math.ceil(tu / 4.5), tv / math.ceil(tv / 4.5)
  local y = (p.y or 0) + (p.lift or 0.1)
  local c0 = p.tint or { 236, 236, 236 }
  local rect = S.rect
  local function inside(x, z)
    local dx, dz = x - p.x, z - p.z
    return sqrt(dx * dx + dz * dz) <= M.outline(p, seed, math.atan2(dz, dx))
  end
  local tr = p.rect
  local function pull(x, z)
    if tr then x, z = max(tr[1], min(tr[3], x)), max(tr[2], min(tr[4], z)) end -- grasslip1
    local dx, dz = x - p.x, z - p.z
    local a = math.atan2(dz, dx)
    local R = M.outline(p, seed, a)
    local d = sqrt(dx * dx + dz * dz)
    if d <= R then return x, z end
    return p.x + dx / d * R, p.z + dz / d * R
  end
  local n = 0
  local gx0, gz0 = floor((p.x - r) / su) * su, floor((p.z - r) / sv) * sv
  local nx, nz = math.ceil((p.x + r - gx0) / su), math.ceil((p.z + r - gz0) / sv)
  for i = 0, nx - 1 do
    for j = 0, nz - 1 do
      local ax, az = gx0 + i * su, gz0 + j * sv
      local bx, bz = ax + su, az + sv
      local cs = { { ax, az }, { bx, az }, { bx, bz }, { ax, bz } }
      local any = false
      for _, q in ipairs(cs) do if inside(q[1], q[2]) then any = true end end
      if any and p.keep then -- polish4: a fitted patch keeps to its tier (every corner on ground at its y, none over lava)
        for _, q in ipairs(cs) do
          local x, z = pull(q[1], q[2])
          if not p.keep(x, z) then any = false; break end
        end
      end
      if any then
        -- the tile this cell belongs to (by its first corner)
        local t0u, t0v = floor((ax + su / 2) / tu) * tu, floor((az + sv / 2) / tv) * tv
        local pts, uvs, cols = {}, {}, {}
        for k, q in ipairs(cs) do
          local x, z = pull(q[1], q[2])
          pts[k] = { x, y, z }
          local fu = max(0, min(1, (x - t0u) / tu))
          local fv = max(0, min(1, (z - t0v) / tv))
          uvs[k] = { ruv(rect, fu, fv) }
          -- the rim a little darker / lighter than the middle (it blends into the ground around it)
          local dx, dz = x - p.x, z - p.z
          local e = sqrt(dx * dx + dz * dz) / max(1, M.outline(p, seed, math.atan2(dz, dx)))
          local k2 = 1 - 0.08 * e
          -- polish2: the outline FADES (alpha falloff over the outer third) instead of a hard decal edge
          local al = M.SOFT and floor(255 * max(0, min(1, (1 - e) / M.SOFT))) or 255
          cols[k] = { min(255, floor(c0[1] * k2)), min(255, floor(c0[2] * k2)), min(255, floor(c0[3] * k2)), al }
        end
        local nn = { 0, 1, 0 }
        put(B, pts[1], uvs[1][1], uvs[1][2], cols[1], nn); put(B, pts[2], uvs[2][1], uvs[2][2], cols[2], nn); put(B, pts[3], uvs[3][1], uvs[3][2], cols[3], nn)
        put(B, pts[1], uvs[1][1], uvs[1][2], cols[1], nn); put(B, pts[3], uvs[3][1], uvs[3][2], cols[3], nn); put(B, pts[4], uvs[4][1], uvs[4][2], cols[4], nn)
        n = n + 2
      end
    end
  end
  return n
end

-- HmGround.dressParts (one "-- polish1" line): add the rock skins to the dressed parts
function M.extend(f, def, parts)
  local P = def and def.polish
  if type(P) ~= "table" or type(parts) ~= "table" then return parts end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  -- the trails (their own surfaces)
  local TS, TB = {}, {}
  for name, rec in pairs(P.surfaces or {}) do
    local r = D.resolve(f, rec)
    if r then TS[name], TB[name] = r, Models.buf() end
  end
  for i, tr in ipairs(P.trails or {}) do
    local s = TS[tr.s or "trail"]
    if s then trail(TB[tr.s or "trail"], s, tr, tr.seed or i * 5); M.stats.trails = (M.stats.trails or 0) + 1 end
  end
  -- soft patches: surfaces from polish.surfaces, else the room's terrain.surfaces
  for name, rec in pairs((def.terrain and def.terrain.surfaces) or {}) do
    if not TS[name] then
      local r = D.resolve(f, rec)
      if r then TS[name], TB[name] = r, Models.buf() end
    end
  end
  -- polish4: `fit` - each patch keeps to its own tier and off the lava (a terraced town)
  local room = f and f.rec and f.rec.plusRoom
  local okF, TF = pcall(require, "src.colosseum.plus.town.TownFx")
  for i, pa in ipairs(P.patches or {}) do
    local s = TS[pa.s or "grass"]
    if s then
      local p2 = pa
      if P.fit then
        p2 = setmetatable({}, { __index = pa })
        local y0 = pa.y or 0
        p2.keep = function(x, z)
          local h = M.groundAt(def, x, z)
          if not h or abs(h - y0) > 0.3 then return false end
          if okF and room and room.fx and TF.overLava(room.fx, x, z, 3) then return false end
          return true
        end
      else
        local tr, many = M.tierRect(def, pa) -- grasslip1
        if tr then p2 = setmetatable({ rect = tr }, { __index = pa })
        elseif many then p2 = setmetatable({ keep = function(x, z) local h = M.groundAt(def, x, z); return h == nil or h >= (pa.y or 0) - 0.6 end }, { __index = pa }) end
      end
      softPatch(TB[pa.s or "grass"], s, p2, pa.seed or i * 7); M.stats.patches = (M.stats.patches or 0) + 1
    end
  end
  for name, buf in pairs(TB) do
    if buf.n > 0 then parts[#parts + 1] = { verts = buf.v, tex = TS[name].tex, surface = "polish_" .. name, translucent = M.SOFT and true or nil } end -- (polish2: soft edges)
  end
  local rec = P.rock or (def.dress and def.dress.wall)
  local S, why = D.resolve(f, rec)
  if not S or P.faces == false then M.stats.missing = S and nil or tostring(why); return parts end
  local B = Models.buf()
  local o = P.faces or {}
  local tris = 0
  local segs = M.segments(def, o)
  local stS, stSeed -- cpsalv6: the sculpt's beds carried onto the skins (M.STRATA6 = false: the SALVAGE-5 look)
  if M.STRATA6 then local okS, a, b = pcall(require("src.colosseum.plus.polish.PolishSculpt").strataOf, def); if okS then stS, stSeed = a, b end end
  for i, sg in ipairs(segs) do
    tris = tris + skin(B, S, sg, i * 7 + 3, o, stS, stSeed) -- cpsalv6: + beds
    M.stats.faces = M.stats.faces + 1
  end
  if P.scree then
    for i, k in ipairs(M.screeList(segs, P.scree)) do
      tris = tris + rock(B, S, { x = k[1], z = k[2], r = k[3], h = k[4], tint = o.tint }, i * 11)
      M.stats.scree = M.stats.scree + 1
    end
  end
  for i, k in ipairs(M.rubbleList(def)) do -- polish9: rubble on the camera-cut shelves
    tris = tris + rock(B, S, { x = k[1], z = k[2], r = k[3], h = k[4], y = k[5], tint = o.tint }, i * 13 + 5)
    M.stats.rubble = (M.stats.rubble or 0) + 1
  end
  if B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S.tex, surface = "polish_rock" } end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return parts
end

return M
