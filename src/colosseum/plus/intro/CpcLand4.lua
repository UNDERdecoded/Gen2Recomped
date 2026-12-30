-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Original code. -- cpworld4
--
-- THE MONTAGE'S LANDSCAPE PASS (CPLUS-WORLD-4, 2026-12-26). USER: "Some landscapes still loook low poly and ice and other
-- things that should have reflections don't". Used by CpcWorld when W.LAND4 is on (off -> the old faceted polar terrain):
--   * terrain(): the polar height field again, but LOD rings - twice the angular density inside the hero radius (where every
--     beat's camera works), half outside - shared vertices with SMOOTH normals (area-weighted face sums), noise normal detail
--     baked into them (wind ripples on snow / sand, strata bands on steep rock, grit everywhere, fading with distance) and
--     per-vertex slope / height / noise material blends (rock, snow, sand, ash, moss) instead of one flat colour per facet.
--     Gloss (CpcGfx4: wet rock, snow sheen, obsidian ground) per place in the vertex alpha.
--   * detail(): multi-octave height on top of the recipe - erosion gullies and cliff strata where the skyline rises, a fine
--     grit relief past the stage (the stage itself stays flat: perches / landings unchanged).
--   * massif(): the far ranges as ridged, layered silhouettes (a noisy ridge grid with snow / glow on top) instead of one
--     faceted cone each; the shot's fog hazes them.
--   * glossOf(id) / glossPass(g): material codes for the kit models (ice spires, obsidian, containers, hulls, vault gear)
--     and the code-built ice (the old ice prisms carry emissive 0.02..0.06 on blue colours -> glossy ice).
local M = {}
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor
local function noise(x, z)
  local lm = love and love.math and love.math.noise
  if lm then return lm(x, z) * 2 - 1 end
  return sin(x * 1.7 + cos(z * 1.3)) * cos(z * 1.9 - sin(x * 0.7))
end
local function smooth(e0, e1, x) local t = max(0, min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t) end
local function mix(a, b, t) t = max(0, min(1, t)); return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
M.stats = { verts = 0, massifs = 0, glossKit = 0, glossIce = 0 }

-- per-place extras on top of CpcWorld.TERRAIN: strata (cliff band height), ripple ("snow" | "sand" | nil), mat2 (a patch
-- material by noise), gloss (dielectric gloss of the ground), res (ring density factor: the sea beds under water need less)
M.PLACE = {
  rime = { ripple = "snow", gloss = 0.22, res = 0.62, mat2 = { 0.62, 0.68, 0.78 } },
  icevault = { gloss = 0.5 },
  thunder = { strata = 14, gloss = 0.32, mat2 = { 0.16, 0.17, 0.2 } },
  emberrim = { strata = 12, gloss = 0.18, mat2 = { 0.07, 0.05, 0.06 } },
  caldera = { strata = 16, gloss = 0.14, mat2 = { 0.1, 0.07, 0.07 } },
  summit = { strata = 18, mat2 = { 0.3, 0.27, 0.24 } },
  spire = { strata = 20, ripple = "sand", mat2 = { 0.52, 0.42, 0.3 } },
  observatory = { strata = 16, mat2 = { 0.22, 0.2, 0.2 } },
  starfall = { strata = 12, mat2 = { 0.14, 0.11, 0.14 } },
  steppe = { mat2 = { 0.38, 0.36, 0.2 }, ripple = "grass" },
  ashen = { mat2 = { 0.3, 0.29, 0.28 }, ripple = "sand" },
  grove = { mat2 = { 0.12, 0.22, 0.08 }, gloss = 0.08, res = 0.5 },
  mirrorlake = { mat2 = { 0.16, 0.24, 0.14 }, gloss = 0.12 },
  vaults = { strata = 22, gloss = 0.1 },
  deep = { gloss = 0.2, res = 0.8 },
  isles = { res = 0.55 }, shoals = { res = 0.55 }, reef = { res = 0.55 },
}

-- extra height (added inside CpcWorld's heightAt): gullies + strata where the skyline rises, grit relief past the stage
function M.detail(T, x, z, r, h, flat)
  local P = M.PLACE[T.place or ""] or {}
  if (T.rise or 0) == 0 and (T.base or 0) < -10 then return h end -- (sea beds: under the water sheet)
  local ra = T.riseAt or 380
  local wr = smooth(ra * 0.8, ra * 1.35, r)
  if wr > 0 then
    local q = 1 - abs(noise(x * 0.0105 + 3.1, z * 0.0105 - 7.7))
    h = h - q * q * q * q * abs(T.rise or 200) * 0.09 * wr -- erosion gullies cut into the rise
    if P.strata then
      local s = P.strata
      local qq = h / s
      local f = qq - floor(qq)
      local terr = (floor(qq) + smooth(0.3, 0.7, f)) * s
      h = h + (terr - h) * 0.55 * wr -- cliff strata: benches and risers
    end
  end
  local grit = noise(x * 0.045 + 11.3, z * 0.045 - 4.1) * 0.6 + noise(x * 0.11, z * 0.11) * 0.25
  return h + grit * (T.amp or 8) * 0.14 * (flat or 1)
end

-- the polar height field with LOD rings, smooth normals, normal detail, per-vertex materials
function M.terrain(g, T, low, H)
  local P = M.PLACE[T.place or ""] or {}
  local res = P.res or 1
  local nr = low and 16 or 30
  local nsOut = max(16, floor((low and 32 or 40) * res))
  local nsIn = low and max(nsOut, floor(40 * res)) or nsOut * 2
  local R = T.radius or 1900
  local rIn = low and 380 or 480
  local rings = {}
  local Wm = package.loaded["src.colosseum.plus.intro.CpcWorld"] -- cpworld4: spread builds pause between rings (W.tick)
  local tick = (Wm and Wm._co and Wm.tick) or function() end
  for i = 0, nr do
    tick()
    local t = i / nr
    local rr = (t ^ 1.9) * R
    local ns = (i == 0) and 1 or ((rr < rIn) and nsIn or nsOut)
    local ring = {}
    for j = 0, ns - 1 do
      local a = j / ns * 2 * pi
      local x, z = cos(a) * rr, sin(a) * rr
      ring[j] = { x, H(T, x, z), z, 0, 0, 0 }
    end
    ring.n = ns
    rings[i] = ring
  end
  local tris = {}
  local function face(a, b, c)
    local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
    for _, p in ipairs({ a, b, c }) do p[4], p[5], p[6] = p[4] + nx, p[5] + ny, p[6] + nz end
    tris[#tris + 1] = { a, b, c }
  end
  for i = 0, nr - 1 do
    local A, B = rings[i], rings[i + 1]
    if A.n == 1 then
      for j = 0, B.n - 1 do face(A[0], B[j], B[(j + 1) % B.n]) end
    elseif A.n == B.n then
      for j = 0, A.n - 1 do
        local j1 = (j + 1) % A.n
        if (i + j) % 2 == 0 then face(A[j], B[j], B[j1]); face(A[j], B[j1], A[j1])
        else face(A[j], B[j], A[j1]); face(A[j1], B[j], B[j1]) end
      end
    else -- A (inner) has twice B's points: stitch
      for j = 0, B.n - 1 do
        local o0, o1 = B[j], B[(j + 1) % B.n]
        local i0, i1, i2 = A[(2 * j) % A.n], A[(2 * j + 1) % A.n], A[(2 * j + 2) % A.n]
        face(i0, o0, i1); face(i1, o0, o1); face(i1, o1, i2)
      end
    end
  end
  -- materials + normal detail, once per shared vertex
  local hiRef = max(10, abs(T.rise or 200) * 0.6)
  local gloss = P.gloss or 0
  local done = {}
  local function finish(p)
    if done[p] then return end
    done[p] = true
    local x, y, z = p[1], p[2], p[3]
    local l = sqrt(p[4] * p[4] + p[5] * p[5] + p[6] * p[6])
    local nx, ny, nz = 0, 1, 0
    if l > 1e-9 then nx, ny, nz = p[4] / l, p[5] / l, p[6] / l end
    local r = sqrt(x * x + z * z)
    local fade = 1 - smooth(500, 1100, r)
    if fade > 0 and not low then -- the baked normal detail
      local k = 0.16 * fade
      local dx, dz = noise(x * 0.09 + 5.3, z * 0.09) * k, noise(x * 0.09, z * 0.09 - 8.1) * k
      if P.ripple == "snow" or P.ripple == "sand" then
        local w = sin(x * 0.32 + z * 0.11 + noise(x * 0.01, z * 0.01) * 4) * (P.ripple == "snow" and 0.12 or 0.18) * fade
        dx, dz = dx + w * 0.94, dz + w * 0.33
      elseif P.ripple == "grass" then
        dx, dz = dx * 1.5, dz * 1.5
      end
      if P.strata and ny < 0.85 then -- strata bands on the steep faces
        local b = sin(y * (2 * pi / P.strata) * 3 + noise(x * 0.02, z * 0.02) * 2) * 0.22 * fade
        ny = ny + b
      end
      nx, nz = nx + dx, nz + dz
      local l2 = sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / l2, ny / l2, nz / l2
    end
    p.n = { nx, ny, nz }
    local sy = abs(ny)
    local cc = mix(T.low, T.high, (y - (T.base or 0)) / hiRef + noise(x * 0.02, z * 0.02) * 0.15)
    if P.mat2 then cc = mix(cc, P.mat2, smooth(0.15, 0.6, noise(x * 0.012 + 40, z * 0.012 - 13))) end
    if T.steep then cc = mix(cc, T.steep, (0.86 - sy) * 3.2) end
    if T.cap and y > (T.capY or 1e9) then cc = mix(cc, T.cap, ((y - T.capY) / 40 + 0.4) * smooth(0.4, 0.7, sy)) end
    local k2 = 0.9 + 0.12 * noise(x * 0.05, z * 0.05) + 0.06 * noise(x * 0.21, z * 0.21)
    p.c = { cc[1] * k2, cc[2] * k2, cc[3] * k2 }
    local gl = gloss
    if gl > 0 and T.steep and sy < 0.8 then gl = gl * 1.4 end -- wet / glassy faces read glossier than the flats
    p.e = gl > 0 and -min(0.49, gl * 0.5) or 0
  end
  local v = g.v
  tick()
  for ti, t in ipairs(tris) do
    if ti % 1500 == 0 then tick() end -- cpworld4
    for i = 1, 3 do
      local p = t[i]
      finish(p)
      v[#v + 1] = { p[1], p[2], p[3], p.n[1], p.n[2], p.n[3], p.c[1], p.c[2], p.c[3], p.e }
    end
  end
  M.stats.verts = #tris * 3
  return true
end

-- a far range: a ridged noisy grid along the tangent at (x, z) (radial angle a), w wide, h high, base y
function M.massif(g, e, x, z, y, h, w, col, cap, glow, low, seedk)
  do local Wm = package.loaded["src.colosseum.plus.intro.CpcWorld"]; if Wm and Wm._co then Wm.tick() end end -- cpworld4: spread builds
  local a = math.atan2(z, x)
  local tx, tz = -sin(a), cos(a)          -- along the range
  local rx, rz = cos(a), sin(a)           -- away from the stage
  local nu, nv = low and 6 or 12, low and 3 or 5
  local L, Dp = w * 2.4, w * 1.1
  local s = seedk or 0
  local P = {}
  for i = 0, nu do
    P[i] = {}
    local u = i / nu * 2 - 1
    for j = 0, nv do
      local vv = j / nv * 2 - 1
      local env = max(0, 1 - abs(u)) ^ 1.3 * max(0, 1 - (vv * 0.9) ^ 2) -- (peaked: a broad plateau read as a grey wall in the fog)
      local ridge = 1 - abs(noise(u * 2.3 + s, vv * 1.7 - s))
      local hh = h * env * (0.55 + 0.6 * ridge * ridge) + h * 0.12 * noise(u * 6 + s, vv * 5)
      if i == 0 or i == nu or j == 0 or j == nv then hh = -20 end
      P[i][j] = { x + tx * u * L * 0.5 + rx * vv * Dp * 0.5, y + hh, z + tz * u * L * 0.5 + rz * vv * Dp * 0.5, 0, 0, 0 }
    end
  end
  local tris = {}
  local function face(p, q, r)
    local ux, uy, uz = q[1] - p[1], q[2] - p[2], q[3] - p[3]
    local vx, vy, vz = r[1] - p[1], r[2] - p[2], r[3] - p[3]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
    for _, o in ipairs({ p, q, r }) do o[4], o[5], o[6] = o[4] + nx, o[5] + ny, o[6] + nz end
    tris[#tris + 1] = { p, q, r }
  end
  for i = 0, nu - 1 do for j = 0, nv - 1 do face(P[i][j], P[i + 1][j], P[i + 1][j + 1]); face(P[i][j], P[i + 1][j + 1], P[i][j + 1]) end end
  local v = g.v
  for _, t in ipairs(tris) do
    for k = 1, 3 do
      local p = t[k]
      local l = sqrt(p[4] ^ 2 + p[5] ^ 2 + p[6] ^ 2); if l < 1e-9 then l = 1 end
      local ht = (p[2] - y) / max(1, h)
      local c = { col[1] * (0.8 + 0.4 * ht), col[2] * (0.8 + 0.4 * ht), col[3] * (0.8 + 0.4 * ht) }
      if cap and ht > 0.66 and p[5] / l > 0.45 then c = mix(c, cap, (ht - 0.66) * 4) end
      v[#v + 1] = { p[1], p[2], p[3], p[4] / l, p[5] / l, p[6] / l, c[1], c[2], c[3], 0 }
    end
  end
  if glow and e then -- a glowing summit vent on the tallest column
    local best = P[floor(nu / 2)][floor(nv / 2)]
    e:cyl(best[1], best[3], w * 0.06, w * 0.05, best[2] - 2, best[2] + 1, 6, glow, 0.9, true)
  end
  M.stats.massifs = M.stats.massifs + 1
  return true
end

-- material codes for the kit models (CpcGfx4: negative alpha = gloss; <= -0.5 = metal)
M.GLOSS = {
  { "icespire", -0.44 }, { "drift", -0.12 }, { "obsidian", -0.46 }, { "perch_snow", -0.1 },
  { "container", -0.82 }, { "tanker", -0.76 }, { "wreck_", -0.72 }, { "sub_", -0.86 }, { "lifeboat", -0.2 }, { "boat", -0.3 },
  { "gantry", -0.84 }, { "desk", -0.8 }, { "generator", -0.78 }, { "crawler", -0.74 }, { "floodrig", -0.8 },
  { "mast", -0.78 }, { "radiomast", -0.78 }, { "dish", -0.8 }, { "telescope", -0.3 }, { "buoy", -0.3 }, { "lamppost", -0.76 },
  { "fence", -0.76 }, { "lighthouse", -0.18 }, { "thunderspike", -0.3 },
  { "seacan", -0.7 }, { "freighter", -0.6 }, { "seastack", -0.16 }, { "meteor", -0.3 }, { "obsdome", -0.3 }, { "springstone", -0.3 }, -- cpcmod2
  { "icefall", -0.43 }, { "icecrate", -0.2 }, { "steelpanel", -0.16 },{ "basalt", -0.12 }, -- cpcmod3
}
function M.glossOf(id)
  for _, q in ipairs(M.GLOSS) do if id:find(q[1], 1, true) then M.stats.glossKit = M.stats.glossKit + 1; return q[2] end end
  return 0
end
-- the code-built ice (old prisms / cylinders: blue colours with a faint emissive 0.02..0.06) -> glossy ice
function M.glossPass(g)
  local n = 0
  for _, v in ipairs(g.v) do
    local em = v[10] or 0
    if em > 0.015 and em < 0.065 and v[9] > v[7] * 1.15 and v[9] > 0.3 then v[10] = -0.43; n = n + 1 end
  end
  M.stats.glossIce = M.stats.glossIce + n
  return n
end

-- THE GROVE WATERFALL (USER 2026-12-26: "Add a waterfall to the celebi cutscene"): a mossy cliff of sculpted kit boulders at the
-- stream's head, the fall (a bulging strip drawn by CpcGfx4's fallMode: scrolling streaks, a white foam lip), a pool (water
-- mode: ripples + sky reflection) with a foam ring, wet glossy rim stones, ferns + moss on the ledges. Spray / mist particles
-- come from CpcShots.placeFx (PL.waterfall). FALL = the layout (shots + tests read it). Returns the fall + pool geos.
-- (the beat's camera keys sit at +z looking toward -z: the falls stand beyond the shrine at -z, facing the lens; the chase's
-- -z leg passes it.) dir = the way the water faces; local (fwd, across) -> world through WP.
M.FALL = { x = -95, z = -135, dir = { 0.45, 0.89 }, top = 74, w = 36, poolFwd = 30, poolR = 28 }
do local F = M.FALL
  function M.WP(fwd, across) return F.x + fwd * F.dir[1] - across * F.dir[2], F.z + fwd * F.dir[2] + across * F.dir[1] end
  local px, pz = M.WP(F.poolFwd, 0); F.pool = { px, pz, F.poolR }
  local fx, fz = M.WP(11, 0); F.foot = { fx, fz }
  local lx, lz = M.WP(4, 0); F.lip = { lx, lz }
end
function M.waterfall(g, e, T, H, low, W, Gfx)
  local F = M.FALL
  local WP = M.WP
  local gy = H(T, F.pool[1], F.pool[2])
  local base = gy - 0.6
  local top = base + F.top
  -- the cliff: stacked hero boulders, mossy tops, framing the notch the water pours through
  local rocks = {
    { -14, -6, 30, 1.25 }, { 16, -4, 28, 1.2 }, { -30, 8, 24, 1.1 }, { 32, 10, 24, 1.0 }, { -10, -12, 22, 2.2 }, { 12, -12, 22, 2.25 },
    { 0, -22, 26, 2.6 },
  }
  if low then rocks = { rocks[1], rocks[2], rocks[7] } end
  for k, q in ipairs(rocks) do
    local x, z = WP(q[2] - 8, q[1])
    local y = base + (q[4] - 1) * 28
    local id = (k == 1 or k == #rocks) and "lib_rock_hero_cpw2" or ((k % 3 == 0) and "lib_rock_moss_cpw2" or ({ "lib_rock_a_cpw2", "lib_rock_b_cpw2", "lib_rock_c_cpw2" })[k % 3 + 1])
    W.libBake(g, id, x, y - q[3] * 0.15, z, k * 1.3, q[3] * 1.05, q[3] * 1.25, { 0.36, 0.34, 0.3 }, -0.06)
  end
  for k = 1, (low and 2 or 7) do -- moss + ferns on the ledges either side of the notch
    local s = (k % 2 == 0) and 1 or -1
    local x, z = WP(-4 + (k % 3) * 4, s * (14 + k * 3))
    local y = base + 14 + (k % 4) * 11
    if k % 2 == 0 and W.FOL5 and W.libInst("fol5_fern_" .. (low and "mid" or "hero") .. "_b", x, y, z, k * 0.9, 0.9 + (k % 3) * 0.15, 0) then -- cpworld5: leaf-card ferns on the ledges
      local L = W._instList and W._instList(); if L and L[#L] then L[#L].keep = true end
    else W.libBake(g, (k % 2 == 0) and "lib_fern_cpw2" or "lib_moss_cpw2", x, y, z, k * 0.9, 1.6 + (k % 3) * 0.3, 1.3) end
  end
  -- wet rim stones round the pool (glossy dielectric)
  local px, pz, pr = F.pool[1], F.pool[2], F.pool[3]
  for k = 1, (low and 3 or 5) do
    local a = k / (low and 3 or 5) * 2 * pi + 0.4
    if not (cos(a) * F.dir[1] + sin(a) * F.dir[2] > 0.82) then -- (leave the outlet into the brook open)
      local x, z = px + cos(a) * pr, pz + sin(a) * pr
      W.libBake(g, ({ "lib_rock_a_cpw2", "lib_rock_b_cpw2", "lib_rock_c_cpw2" })[k % 3 + 1], x, gy - 1.2, z, a * 2, 4 + (k % 3) * 1.5, 3.5, { 0.42, 0.4, 0.38 }, -0.36)
    end
  end
  -- cpworld6 (USER: "The waterfall needs work should look like the ones in agate"): AN AGATE-STYLE ESCARPMENT behind the sheet - Agate
  -- Village's falls slide down a tall mossy cliff from a grassy ledge (the old fall stood free above the boulders, the dark forest
  -- showing round its upper half). A horseshoe face (the sides come forward round the pool), the crest dipping to a notch where
  -- the water leaves, rock streaked with moss, wet dark rock beside the water, a grass cap running back and the feeding stream
  -- on top. Paid for by a smoother sheet (Agate's sheets are flat planes: fewer rows, no wobble - see below).
  -- cpworld7: AGATE'S TIERS - Agate's falls are tiered: a thin upper fall from the crest -> a ledge pool -> a wider lower fall. The
  -- escarpment's lower half juts forward round the notch (a shelf LD deep at ledgeY), the ledge pool lies on it, and the sheet is two
  -- falls (M.TIERS7 = false -> the single fall). The side lobes get grass ledge strips, cap rocks and ledge ferns (they read as two
  -- dark mounds in the wide shot).
  local T7 = M.TIERS7 ~= false and M.CLIFF6 ~= false -- cpworld7
  local ledgeY, LD = base + F.top * 0.5, 7 -- cpworld7
  local function jut7(a, y) -- cpworld7: how far the lower cliff stands forward of the upper (0 above the ledge, LD below it, round the notch)
    if not T7 then return 0 end
    return LD * (1 - smooth(13, 25, math.abs(a))) * (1 - smooth(ledgeY - 0.4, ledgeY + 0.4, y))
  end
  if M.CLIFF6 ~= false then
    local na, nr = low and 6 or (T7 and 16 or 12), low and 4 or 8 -- cpworld7: (16 columns high: the ledge's corners)
    local A0 = 58
    local function crestAt(a)
      local s = math.abs(a) / A0
      local c = top - 0.6 + 10 * math.min(1, math.max(0, (s - 0.14) / 0.3)) + 2 * sin(a * 0.21) * s
      if s > 0.8 then c = c - (s - 0.8) / 0.2 * (c - base) * 0.8 end -- (the ends sink into the forest floor)
      return c
    end
    local function FP(a, t) -- a across, t 0 (foot) .. 1 (crest)
      local s = math.abs(a) / A0
      local y = base - 2 + (crestAt(a) - base + 2) * t
      local fwd = -2.5 + 20 * math.max(0, (math.abs(a) - 12) / (A0 - 12)) ^ 1.7
      fwd = fwd - (1.4 * sin(y * 0.29 + a * 0.17) + 1.0 * sin(a * 0.47 - y * 0.13)) * (0.35 + 0.65 * t) * math.min(1, s * 4 + 0.25)
      fwd = fwd + jut7(a, y) -- cpworld7: the ledge shelf
      local x, z = WP(fwd, a)
      return { x, y, z }
    end
    local function NV(a, t) -- a smooth vertex: analytic normal (central differences, facing out), colour by moss / wet bands
      local p = FP(a, t)
      local pa1, pa0 = FP(a + 1, t), FP(a - 1, t)
      local pt1, pt0 = FP(a, math.min(1, t + 0.02)), FP(a, math.max(0, t - 0.02))
      local da = { pa1[1] - pa0[1], pa1[2] - pa0[2], pa1[3] - pa0[3] }
      local dt = { pt1[1] - pt0[1], pt1[2] - pt0[2], pt1[3] - pt0[3] }
      local n = { dt[2] * da[3] - dt[3] * da[2], dt[3] * da[1] - dt[1] * da[3], dt[1] * da[2] - dt[2] * da[1] }
      local l = sqrt(n[1] * n[1] + n[2] * n[2] + n[3] * n[3]); if l < 1e-6 then l = 1 end
      n = { n[1] / l, n[2] / l, n[3] / l }
      if n[1] * F.dir[1] + n[3] * F.dir[2] < 0 then n = { -n[1], -n[2], -n[3] } end
      local wetK = math.max(0, 1 - math.abs(a) / 18)
      local moss = math.min(1, math.max(0, 0.45 + 0.4 * sin(a * 0.13 + t * 5.1) + 0.25 * sin(a * 0.41 - t * 3.3) + 0.35 * t))
      local r = 0.27 + (0.16 - 0.27) * moss
      local gg = 0.24 + (0.27 - 0.24) * moss
      local b = 0.2 + (0.09 - 0.2) * moss
      local streak = 0.9 + 0.1 * sin(a * 1.7 + t * 2)
      local c = { (r + (0.14 - r) * wetK) * streak, (gg + (0.15 - gg) * wetK) * streak, (b + (0.14 - b) * wetK) * streak }
      if T7 then -- cpworld7: a lighter, greener face (the wide shot read two dark mounds) and a mossy shelf under the ledge pool
        local lift = 1.22 + 0.1 * t
        c = { c[1] * lift, c[2] * (lift + 0.08), c[3] * lift }
        local shelf = (1 - smooth(13, 25, math.abs(a))) * (1 - smooth(0.6, 1.6, math.abs(p[2] - ledgeY)))
        if shelf > 0 then c = mix(c, { 0.17, 0.3, 0.12 }, shelf) end
      end
      return p, n, c, -0.2 * wetK
    end
    local rows = {} -- cpworld7: the row heights (t); with tiers two rows hug the ledge so the shelf is a real step
    if T7 then
      local span = (top - 0.6) - (base - 2)
      local tL, d = (ledgeY - (base - 2)) / span, 0.45 / span
      rows = low and { 0, tL - d, tL + d, 1 } or { 0, tL * 0.3, tL * 0.62, tL * 0.86, tL - d, tL + d, tL + (1 - tL) * 0.3, tL + (1 - tL) * 0.62, tL + (1 - tL) * 0.86, 1 }
    else for j = 0, nr do rows[#rows + 1] = j / nr end end
    for i = 0, na - 1 do
      local a0, a1 = -A0 + 2 * A0 * i / na, -A0 + 2 * A0 * (i + 1) / na
      for j = 1, #rows - 1 do -- cpworld7: (was j = 0, nr - 1 at j / nr)
        local t0, t1 = rows[j], rows[j + 1]
        local A = { NV(a0, t0) }; local B = { NV(a0, t1) }; local C = { NV(a1, t1) }; local D = { NV(a1, t0) }
        for _, q in ipairs({ A, B, C, A, C, D }) do g:vert(q[1], q[2], q[3], q[4]) end
      end
      -- the grass cap, running back from the crest
      local c0, c1 = FP(a0, 1), FP(a1, 1)
      local function back(p, d, dy) return { p[1] - F.dir[1] * d, p[2] + dy, p[3] - F.dir[2] * d } end
      g:quad(c0, back(c0, 9, 1.2), back(c1, 9, 1.2), c1, { 0.2, 0.33, 0.11 }, 0)
      g:quad(back(c0, 9, 1.2), back(c0, 28, 0.6), back(c1, 28, 0.6), back(c1, 9, 1.2), { 0.18, 0.3, 0.1 }, 0)
    end
    if T7 then -- cpworld7: grass ledge strips across the side lobes (break up the dark mounds), cap rocks, ledge rocks + ferns
      local function tAt(a, y) return (y - (base - 2)) / (crestAt(a) - (base - 2)) end
      for _, hk in ipairs(low and { 0.34 } or { 0.3, 0.7 }) do
        local hy = base + F.top * hk
        for i = 0, na - 1 do
          local a0, a1 = -A0 + 2 * A0 * i / na, -A0 + 2 * A0 * (i + 1) / na
          local am = math.abs((a0 + a1) * 0.5)
          if am > 17 and am < A0 * 0.8 and crestAt(a0) > hy + 4 and crestAt(a1) > hy + 4 then
            local p0, n0 = NV(a0, tAt(a0, hy)); local p1, n1 = NV(a1, tAt(a1, hy))
            local function o(p, n, d, dy) local l = sqrt(n[1] * n[1] + n[3] * n[3]); if l < 1e-6 then l = 1 end; return { p[1] + n[1] / l * d, p[2] + dy, p[3] + n[3] / l * d } end
            g:quad(o(p0, n0, -0.5, 0.3), o(p0, n0, 2.8, 0.2), o(p1, n1, 2.8, 0.2), o(p1, n1, -0.5, 0.3), { 0.2, 0.35, 0.13 }, 0)
            g:quad(o(p0, n0, 2.8, 0.2), o(p0, n0, 2.4, -1.4), o(p1, n1, 2.4, -1.4), o(p1, n1, 2.8, 0.2), { 0.3, 0.29, 0.24 }, 0)
          end
        end
      end
      if not low then
        for _, a in ipairs({ -40, -24, 24, 40 }) do -- cap rocks on the crest of the lobes
          local p = FP(a, 1)
          local bx, bz = p[1] - F.dir[1] * 3, p[3] - F.dir[2] * 3
          W.libBake(g, (a > 0) and "lib_rock_moss_cpw2" or "lib_rock_b_cpw2", bx, p[2] - 1.2, bz, a * 0.37, 5 + math.abs(a) * 0.04, 3.6, { 0.38, 0.36, 0.31 }, -0.06)
        end
        for _, s in ipairs({ -1, 1 }) do -- boulders holding the ledge pool's sides; a fern on each lower ledge strip
          local x, z = WP(1.5, s * 12.5)
          W.libBake(g, (s > 0) and "lib_rock_a_cpw2" or "lib_rock_c_cpw2", x, ledgeY - 0.8, z, s * 1.7, 3.6, 3.0, { 0.3, 0.3, 0.27 }, -0.3)
          local fp = FP(s * 30, tAt(s * 30, base + F.top * 0.3))
          if W.FOL5 and W.libInst("fol5_fern_hero_" .. (s > 0 and "a" or "b"), fp[1] + F.dir[1] * 1.5, fp[2] + 0.2, fp[3] + F.dir[2] * 1.5, s * 0.8, 0.9, 0) then
            local IL = W._instList and W._instList(); if IL and IL[#IL] then IL[#IL].keep = true end
          end
        end
      end
    end
    -- the feeding stream on the ledge (to the notch)
    local hw = F.w * 0.22
    local s0x, s0z = WP(-26, 0); local s1x, s1z = WP(2, 0)
    local rx, rz = -F.dir[2], F.dir[1]
    e:quad({ s0x - rx * hw, top + 1.0, s0z - rz * hw }, { s1x - rx * hw, top + 0.2, s1z - rz * hw }, { s1x + rx * hw, top + 0.2, s1z + rz * hw }, { s0x + rx * hw, top + 1.0, s0z + rz * hw }, { 0.3, 0.5, 0.6 }, 0.35)
  end
  -- the fall: a strip from the lip (x = F.x + 4) down to the pool, bulging out as it drops (+x), wider at the foot
  local fg = Gfx.geo()
  local nu, nv = low and 6 or 10, low and 8 or 12 -- cpworld6: (was 12 x 18: Agate's sheets are smooth planes)
  local function P(u, v) -- u -1..1 across, v 0 (lip) .. 1 (pool)
    local drop = v * F.top
    local out = 6 * sqrt(v) + 3 * v * v
    local wdt = F.w * (0.42 + 0.14 * v)
    local wob = sin(u * 5 + v * 7) * (M.CLIFF6 ~= false and 0.15 or 0.6) * v -- cpworld6: (a calm sheet)
    local x, z = WP(2 + out + wob, u * wdt)
    return { x, top - drop, z }
  end
  local function sheet7(Pf, cu, cv, fa, fb, du0, du1) -- cpworld7: one fall strip (cu x cv cells over u du0..du1), foam rows near its ends
    for i = 0, cu - 1 do
      for j = 0, cv - 1 do
        local u0, u1, v0, v1 = du0 + (du1 - du0) * i / cu, du0 + (du1 - du0) * (i + 1) / cu, j / cv, (j + 1) / cv
        local a, b, c, d = Pf(u0, v0), Pf(u0, v1), Pf(u1, v1), Pf(u1, v0)
        fg:quad(a, b, c, d, (v0 < fa or v0 > fb) and { 0.92, 0.96, 1.0 } or { 0.5, 0.66, 0.74 }, 0.12)
      end
    end
  end
  if T7 then -- cpworld7: AGATE'S TIERS - a thin upper fall to the ledge pool, then a wider lower fall from the shelf's lip to the pool
    local ledgeW = ledgeY + 0.5 -- the ledge pool's surface
    local function PU(u, v) -- the upper fall: thin, hugging the rock (little bulge)
      local out = 1.2 * sqrt(v) + 0.6 * v * v
      local x, z = WP(0.9 + out + sin(u * 5 + v * 7) * 0.1 * v, u * F.w * (0.17 + 0.05 * v)) -- (first frames: 2 u out / 0.14 read as floating + too thin)
      return { x, top - v * (top - ledgeW), z }
    end
    local function PL(u, v) -- the lower fall: wider, bulging out from the shelf's lip
      local out = 4.5 * sqrt(v) + 2.5 * v * v
      local x, z = WP(LD - 1.8 + out + sin(u * 5 + v * 7) * 0.15 * v, u * F.w * (0.34 + 0.18 * v))
      return { x, ledgeW - v * (ledgeW - base), z }
    end
    sheet7(PU, low and 3 or 4, low and 4 or 6, 0.1, 0.85, -1, 1)
    sheet7(PL, low and 5 or 8, low and 6 or 9, 0.08, 0.88, -1, 1)
    if not low then -- the thinner veil in front of the lower fall (parallax depth)
      sheet7(function(u, v) local p = PL(u, v); return { p[1] + 2.2 * F.dir[1], p[2], p[3] + 2.2 * F.dir[2] } end, 4, 5, -1, 2, -0.7, 0.7)
    end
    -- the ledge pool on the shelf (the stream look, as the feeding stream), a foam patch where the upper fall lands
    local function LP(fwd, across, y) local x, z = WP(fwd, across); return { x, y, z } end
    e:quad(LP(-2.2, -11, ledgeW), LP(LD - 1.8, -12, ledgeW), LP(LD - 1.8, 12, ledgeW), LP(-2.2, 11, ledgeW), { 0.3, 0.5, 0.6 }, 0.35)
    local nf = low and 6 or 10
    for k = 0, nf - 1 do
      local a0, a1 = k / nf * 2 * pi, (k + 1) / nf * 2 * pi
      local function FR(a, r) return LP(3.2 + cos(a) * r * 0.45, sin(a) * r, ledgeW + 0.12) end
      e:quad(FR(a0, 2.5), FR(a0, 7 + sin(k * 2.1)), FR(a1, 7 + sin(k * 2.1 + 2.1)), FR(a1, 2.5), { 0.85, 0.92, 0.95 }, 0.35)
    end
    M.stats.tiers = { ledgeY = ledgeW, upperH = top - ledgeW, lowerH = ledgeW - base, upperW = F.w * 0.44, lowerW = F.w * 1.04 }
  else
    sheet7(P, nu, nv, 0.08, 0.9, -1, 1) -- (the single fall; was the same loop inline)
  end
  -- a second, thinner veil in front (parallax depth in the falling water)
  if not low and not T7 then -- cpworld7: (the tiers draw their own veil)
    for i = 0, 3 do -- cpworld6: (was 6 x 10)
      local u0, u1 = i / 4 * 1.4 - 0.7, (i + 1) / 4 * 1.4 - 0.7
      for j = 0, 5 do
        local v0, v1 = j / 6, (j + 1) / 6
        local a, b, c, d = P(u0, v0), P(u0, v1), P(u1, v1), P(u1, v0)
        for _, p in ipairs({ a, b, c, d }) do p[1], p[3] = p[1] + 2.2 * F.dir[1], p[3] + 2.2 * F.dir[2] end
        fg:quad(a, b, c, d, { 0.7, 0.82, 0.88 }, 0.1)
      end
    end
  end
  -- the pool sheet (water mode) and its foam ring where the fall lands
  local pg = Gfx.geo()
  local ns = low and 16 or 28
  for k = 0, ns - 1 do
    local a0, a1 = k / ns * 2 * pi, (k + 1) / ns * 2 * pi
    pg:tri({ px, gy + 0.4, pz }, { px + cos(a1) * pr, gy + 0.4, pz + sin(a1) * pr }, { px + cos(a0) * pr, gy + 0.4, pz + sin(a0) * pr }, { 0.06, 0.16, 0.16 }, 0.03)
  end
  local function RP(a, r, y) local x, z = WP(11 + cos(a) * r, sin(a) * r * 1.6); return { x, y, z } end
  for k = 0, (low and 8 or 16) - 1 do -- the foam ring where the fall lands
    local n = low and 8 or 16
    local a0, a1 = k / n * 2 * pi, (k + 1) / n * 2 * pi
    local r0, r1 = 5, 11 + 2 * sin(k * 1.7)
    e:quad(RP(a0, r0, gy + 0.7), RP(a0, r1, gy + 0.6), RP(a1, r1, gy + 0.6), RP(a1, r0, gy + 0.7), { 0.85, 0.92, 0.95 }, 0.35)
  end
  -- the brook: out of the pool's outlet, winding round the stage's east side into the forest stream (z ~ 120)
  local pts = { { F.pool[1] + F.dir[1] * pr, F.pool[2] + F.dir[2] * pr }, { 120, -120 }, { 190, -80 }, { 215, -10 }, { 212, 30 }, { 203, 84 } }
  local p0
  local casc = {} -- cpworld7: the brook's cascades (each its own small sheet + frame: CpcGfx4 draws Agate's stream material on them)
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    for s = 0, (low and 1 or 3) do
      local t = s / (low and 2 or 4)
      local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
      local p = { x, H(T, x, z) + 0.35, z }
      if p0 then
        local dx, dz = p[1] - p0[1], p[3] - p0[3]; local l = sqrt(dx * dx + dz * dz); if l < 1e-6 then l = 1 end
        local nx, nz = -dz / l * 4.5, dx / l * 4.5
        local drop = p0[2] - p[2]
        if T7 and drop > 1.0 then -- cpworld7: a CASCADE - the run stays level to 62 %, then the water tips over a rock lip
          local m = { p0[1] + dx * 0.62, p0[2], p0[3] + dz * 0.62 }
          local q = { p0[1] + dx * 0.8, p[2], p0[3] + dz * 0.8 }
          e:quad({ p0[1] - nx, p0[2], p0[3] - nz }, { m[1] - nx, m[2], m[3] - nz }, { m[1] + nx, m[2], m[3] + nz }, { p0[1] + nx, p0[2], p0[3] + nz }, { 0.3, 0.5, 0.6 }, 0.35)
          e:quad({ m[1] - nx, m[2], m[3] - nz }, { q[1] - nx, q[2], q[3] - nz }, { q[1] + nx, q[2], q[3] + nz }, { m[1] + nx, m[2], m[3] + nz }, { 0.36, 0.56, 0.66 }, 0.35)
          e:quad({ q[1] - nx, q[2], q[3] - nz }, { p[1] - nx, p[2], p[3] - nz }, { p[1] + nx, p[2], p[3] + nz }, { q[1] + nx, q[2], q[3] + nz }, { 0.3, 0.5, 0.6 }, 0.35)
          local f1 = { q[1] + dx * 0.08, q[2] + 0.1, q[3] + dz * 0.08 } -- the white churn at the cascade's foot
          e:quad({ q[1] - nx * 1.1, q[2] + 0.12, q[3] - nz * 1.1 }, { f1[1] - nx, f1[2], f1[3] - nz }, { f1[1] + nx, f1[2], f1[3] + nz }, { q[1] + nx * 1.1, q[2] + 0.12, q[3] + nz * 1.1 }, { 0.85, 0.92, 0.95 }, 0.35)
          local cg = Gfx.geo() -- the overlay sheet (a hair above the run; the stream material)
          local up = 0.06
          cg:quad({ m[1] - nx, m[2] + up, m[3] - nz }, { q[1] - nx, q[2] + up, q[3] - nz }, { q[1] + nx, q[2] + up, q[3] + nz }, { m[1] + nx, m[2] + up, m[3] + nz }, { 0.5, 0.66, 0.74 }, 0.12)
          casc[#casc + 1] = { geo = cg, fo = { m[1], m[3] }, fr = { nx / 4.5, nz / 4.5 }, top = m[2] + up, drop = drop }
          if not low and drop > 2.0 then -- rock lips either side of the bigger cascades
            for _, sg in ipairs({ -1, 1 }) do
              W.libBake(g, (sg > 0) and "lib_rock_b_cpw2" or "lib_rock_moss_cpw2", m[1] + nx * 1.25 * sg, m[2] - 1.2, m[3] + nz * 1.25 * sg, sg + i, 2.6, 2.2, { 0.32, 0.32, 0.29 }, -0.3)
            end
          end
        else
        e:quad({ p0[1] - nx, p0[2], p0[3] - nz }, { p[1] - nx, p[2], p[3] - nz }, { p[1] + nx, p[2], p[3] + nz }, { p0[1] + nx, p0[2], p0[3] + nz }, { 0.3, 0.5, 0.6 }, 0.35)
        end -- cpworld7
      end
      p0 = p
    end
  end
  M._casc = casc -- cpworld7: picked up by M.fallExtras (-> CpcWorld out.fallEx.casc meshes)
  M.stats.fall = { base = base, top = top, fall = fg:count(), pool = pg:count(), casc = #casc } -- cpworld7: + casc
  return fg, pg, base
end

-- cpworld5 (the waterfall extras): GOD RAYS - soft shafts slanting down through the canopy onto the pool (crossed strips whose
-- brightness fades to black at both ends: drawn additive by CpcGfx4.drawGlow), and a MIST RAINBOW - a 7-band arc in the spray
-- in front of the fall's foot (CpcGfx4 shows it only when the sun is behind the camera, as a real bow). Returns
-- { rays = geo, bow = geo, foot = {x, y, z}, bowC = centre }.
function M.fallExtras(T, H, low, Gfx)
  local F = M.FALL
  local gy = H(T, F.pool[1], F.pool[2])
  local foot = { F.foot[1], gy + 1, F.foot[2] }
  local rays = Gfx.geo()
  local slant = { 0.55, 0, -0.35 }
  local function push(g, p, n, c) g.v[#g.v + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], c[1], c[2], c[3], 0 } end
  for k = 1, (low and 2 or 4) do -- cpworld5: (4 shafts x 3 segments: the grove's 60k high budget)
    local ox, oz = M.WP(8 + k * 6 - 14, (k % 2 == 0 and 1 or -1) * (6 + k * 5))
    local b0 = { ox, gy + 0.5, oz }
    local top = { ox + slant[1] * 160, gy + 160, oz + slant[3] * 160 }
    local axis = { top[1] - b0[1], top[2] - b0[2], top[3] - b0[3] }
    local al = sqrt(axis[1] ^ 2 + axis[2] ^ 2 + axis[3] ^ 2); axis = { axis[1] / al, axis[2] / al, axis[3] / al }
    local w0, w1 = 9 + k % 3 * 3, 4 + k % 2 * 2
    for pass = 1, 2 do -- two crossed strips
      local side = pass == 1 and { axis[3], 0, -axis[1] } or { -axis[2] * axis[1], axis[1] * axis[1] + axis[3] * axis[3], -axis[2] * axis[3] }
      local sl = sqrt(side[1] ^ 2 + side[2] ^ 2 + side[3] ^ 2); side = { side[1] / sl, side[2] / sl, side[3] / sl }
      local nrm = { axis[2] * side[3] - axis[3] * side[2], axis[3] * side[1] - axis[1] * side[3], axis[1] * side[2] - axis[2] * side[1] }
      local n = 3
      for s = 0, n - 1 do
        local t0, t1 = s / n, (s + 1) / n
        local function P(t, sgn) local w = (w0 + (w1 - w0) * t) * 0.5; return { b0[1] + (top[1] - b0[1]) * t + side[1] * w * sgn, b0[2] + (top[2] - b0[2]) * t + side[2] * w * sgn, b0[3] + (top[3] - b0[3]) * t + side[3] * w * sgn } end
        local i0, i1 = sin(pi * t0) ^ 1.3 * 0.1, sin(pi * t1) ^ 1.3 * 0.1
        local c0, c1 = { 0.95 * i0, 1.0 * i0, 0.7 * i0 }, { 0.95 * i1, 1.0 * i1, 0.7 * i1 }
        local z = { 0, 0, 0 }
        for _, sg in ipairs({ -1, 1 }) do -- (bright down the middle, black at the edges: a soft shaft, no hard bar)
          local a, b, c, d = P(t0, 0), P(t1, 0), P(t1, sg), P(t0, sg)
          push(rays, a, nrm, c0); push(rays, b, nrm, c1); push(rays, c, nrm, z)
          push(rays, a, nrm, c0); push(rays, c, nrm, z); push(rays, d, nrm, z)
        end
      end
    end
  end
  local bow = Gfx.geo()
  local cx, cz = M.WP(24, 0)
  local bc = { cx, gy + 1, cz }
  local dir = { F.dir[1], 0, F.dir[2] } -- (the bow faces down the brook, toward the beat's lens)
  local right = { -F.dir[2], 0, F.dir[1] }
  local rows = { { 0, 0, 0 }, { 0.3, 0.15, 0.85 }, { 0.15, 0.8, 0.3 }, { 0.95, 0.85, 0.15 }, { 0.95, 0.2, 0.1 }, { 0, 0, 0 } } -- cpworld5: colour rows, blended across each band (6 rows -> 5 bands: violet / green / gold / red, black edges)
  local R0, bw, ns = 20, 1.3, low and 8 or 10
  for b = 1, #rows - 1 do
    local r0, r1 = R0 + (b - 1) * bw, R0 + b * bw
    local cA, cB = rows[b], rows[b + 1]
    for s = 0, ns - 1 do
      local a0, a1 = pi * (0.1 + 0.8 * s / ns), pi * (0.1 + 0.8 * (s + 1) / ns)
      local f0, f1 = sin(pi * s / ns) ^ 0.6, sin(pi * (s + 1) / ns) ^ 0.6
      local function P(a, r) return { bc[1] + right[1] * cos(a) * r, bc[2] + sin(a) * r, bc[3] + right[3] * cos(a) * r } end
      local k0, k1 = 0.6 * f0, 0.6 * f1
      local function C(c, k) return { c[1] * k, c[2] * k, c[3] * k } end
      local q = { P(a0, r0), P(a0, r1), P(a1, r1), P(a1, r0) }
      local cc = { C(cA, k0), C(cB, k0), C(cB, k1), C(cA, k1) }
      for _, ix in ipairs({ 1, 2, 3, 1, 3, 4 }) do push(bow, q[ix], dir, cc[ix]) end
    end
  end
  local casc = M._casc; M._casc = nil -- cpworld7: the brook cascades built by M.waterfall (geos + their sheet frames)
  return { rays = rays, bow = bow, foot = foot, bowC = bc, casc = casc }
end

return M
