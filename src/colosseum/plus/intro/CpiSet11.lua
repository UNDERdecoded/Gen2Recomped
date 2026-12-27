-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro11): THE CONTAINMENT CAPSULES, detailed (original geometry, built in code).
-- The two tubes were a plain glass cylinder between two steel collars. Now each is a capsule:
--   * fittings (into the hall's opaque `dais` mesh): a flanged plinth with bolts, clamp rings over both glass edges, four
--     slim struts on the far side, a domed top cap with a rim, the injector hub and its collar, two coolant conduits
--     that bend down off the plinth and run across the dais to the floor toward the concentrate tanks;
--   * status lights (`tlights`, white emissive: CpiShots tints them by state - calm green, amber/violet under the
--     conversion, red blinking after the breakout): a plinth panel facing the consoles and a lamp ring round the cap;
--   * glass (`tglass`): the cylinder; `tfrost`: frosted bands at the foot and the top with condensation streaks and
--     drops running down; `thigh`: two vertical specular strips + rim glints (additive);
--   * after the burst (`tstump`): jagged glass teeth left in both clamp rings, glass pieces strewn on the dais, and
--     (`tpuddle`) the spilled concentrate round each plinth.
-- The tube radius / heights are the hall's (CpiSet.TUBE_R / Y0 / Y1): the Pokemon fit (CpiShots.inTube) is unchanged.
-- cpintro11

local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Cam = require("src.colosseum.plus.intro.CpiCam")
local M = {}
local sin, cos, pi, sqrt, floor = math.sin, math.cos, math.pi, math.sqrt, math.floor
M.stats = { verts = 0 }

-- a deterministic hash in 0..1 (the same capsule every play)
local function h01(i, k) local s = sin(i * 12.9898 + k * 78.233) * 43758.5453; return s - floor(s) end
M.h01 = h01

-- a round pipe from p to q (radius r, n sides), smooth normals
function M.pipe(geo, p, q, r, n, col, e)
  local d = { q[1] - p[1], q[2] - p[2], q[3] - p[3] }
  local L = sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
  if L < 1e-4 then return end
  d = { d[1] / L, d[2] / L, d[3] / L }
  local up = math.abs(d[2]) > 0.9 and { 1, 0, 0 } or { 0, 1, 0 }
  local s = Cam.norm(Cam.cross(d, up))
  local t = Cam.cross(s, d)
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
    local n0 = { s[1] * cos(a0) + t[1] * sin(a0), s[2] * cos(a0) + t[2] * sin(a0), s[3] * cos(a0) + t[3] * sin(a0) }
    local n1 = { s[1] * cos(a1) + t[1] * sin(a1), s[2] * cos(a1) + t[2] * sin(a1), s[3] * cos(a1) + t[3] * sin(a1) }
    local A = { p[1] + n0[1] * r, p[2] + n0[2] * r, p[3] + n0[3] * r }
    local B = { p[1] + n1[1] * r, p[2] + n1[2] * r, p[3] + n1[3] * r }
    local C = { q[1] + n1[1] * r, q[2] + n1[2] * r, q[3] + n1[3] * r }
    local D = { q[1] + n0[1] * r, q[2] + n0[2] * r, q[3] + n0[3] * r }
    geo:vert(A, n0, col, e); geo:vert(D, n0, col, e); geo:vert(C, n1, col, e)
    geo:vert(A, n0, col, e); geo:vert(C, n1, col, e); geo:vert(B, n1, col, e)
  end
end
-- a polyline of pipes with ball joints
local function run(geo, pts, r, n, col, low)
  for i = 1, #pts - 1 do M.pipe(geo, pts[i], pts[i + 1], r, n, col, 0) end
  if not low then for i = 2, #pts - 1 do geo:sphere(pts[i][1], pts[i][2], pts[i][3], r * 1.18, n, 3, col, 0) end end
end
-- a vertical band of a cylinder between angles a0..a1 (outward normals)
function M.arcBand(geo, cx, cz, r, a0, a1, y0, y1, seg, col, e)
  for i = 0, seg - 1 do
    local b0, b1 = a0 + (a1 - a0) * i / seg, a0 + (a1 - a0) * (i + 1) / seg
    local c0, s0, c1, s1 = cos(b0), sin(b0), cos(b1), sin(b1)
    local p00, p10 = { cx + c0 * r, y0, cz + s0 * r }, { cx + c1 * r, y0, cz + s1 * r }
    local p01, p11 = { cx + c0 * r, y1, cz + s0 * r }, { cx + c1 * r, y1, cz + s1 * r }
    local n0, n1 = { c0, 0, s0 }, { c1, 0, s1 }
    geo:vert(p00, n0, col, e); geo:vert(p01, n0, col, e); geo:vert(p11, n1, col, e)
    geo:vert(p00, n0, col, e); geo:vert(p11, n1, col, e); geo:vert(p10, n1, col, e)
  end
end
local arcBand = M.arcBand

-- g = { dais = geo }, T = { tubes, r, y0, y1, H }, C = CpiSet.C. Returns { tglass, tfrost, thigh, tlights, tstump, tpuddle }
function M.tubes(g, T, C, low)
  local dais = g.dais
  local TR, Y0, Y1, H = T.r, T.y0, T.y1, T.H
  local seg = low and 28 or 44
  local glass, frost, high, lights, stump, puddle = Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo(), Gfx.geo()
  local struts, stubs = Gfx.geo(), Gfx.geo()
  local steel, gun, dark, pearl = C.steel, C.gunmetal, C.dark, C.pearl
  local WHITE = { 1, 1, 1 }
  for ti, t in ipairs(T.tubes) do
    local x, z = t[1], t[2]
    -- ---- fittings
    dais:torus(x, 5.3, z, TR + 3.3, 0.75, seg, low and 4 or 6, gun, 0)            -- the plinth's foot flange
    dais:cyl(x, z, TR + 3.6, TR + 3.6, 5, 5.6, seg, dark, 0)                      -- (its dark skirt on the dais)
    for b = 0, (low and 11 or 23) do                                              -- bolts round the collar
      local a = (b + 0.5) / (low and 12 or 24) * 2 * pi
      local bx, bz = x + cos(a) * (TR + 3.0), z + sin(a) * (TR + 3.0)
      dais:cyl(bx, bz, 0.36, 0.36, 6.0, 6.7, 6, steel, 0, true)
    end
    dais:torus(x, Y0 + 0.55, z, TR + 0.75, 0.85, seg, low and 4 or 8, steel, 0)  -- the lower clamp ring over the glass edge
    dais:torus(x, Y0 + 1.7, z, TR + 0.55, 0.28, seg, 4, gun, 0)                  -- (a thin seal line above it)
    dais:torus(x, Y1 - 0.55, z, TR + 0.75, 0.85, seg, low and 4 or 8, steel, 0)  -- the upper clamp ring
    dais:torus(x, Y1 - 1.7, z, TR + 0.55, 0.28, seg, 4, gun, 0)
    for si, deg in ipairs({ 8, 62, 118, 172 }) do                                 -- four struts on the far side (+z)
      local a = math.rad(deg)
      local sx, sz = x + cos(a) * (TR + 1.25), z + sin(a) * (TR + 1.25)
      struts:cyl(sx, sz, 0.62, 0.62, Y0 + 1.3, Y1 - 1.3, 8, steel, 0)           -- (intact until the burst: CpiShots draws `tstruts`)
      if not low then for _, yy in ipairs({ Y0 + 9, (Y0 + Y1) / 2, Y1 - 9 }) do struts:cyl(sx, sz, 0.85, 0.85, yy - 0.5, yy + 0.5, 8, gun, 0, true) end end
      -- after the burst: torn stubs, bent outward (the 3.1 camera looks through the far side)
      local la, lb = 2.5 + 3 * h01(si, ti + 40), 2 + 2.5 * h01(si, ti + 41)
      local ox, oz = cos(a) * 1.6, sin(a) * 1.6
      M.pipe(stubs, { sx, Y0 + 1.3, sz }, { sx + ox, Y0 + 1.3 + la, sz + oz }, 0.62, 8, steel, 0)
      M.pipe(stubs, { sx, Y1 - 1.3, sz }, { sx + ox * 1.3, Y1 - 1.3 - lb, sz + oz * 1.3 }, 0.62, 8, steel, 0)
    end
    -- the domed top cap, its rim and the injector hub
    dais:sphere(x, Y1 + 5, z, TR + 3, seg, low and 3 or 5, gun, 0, 0, pi / 2, 0.24)
    dais:torus(x, Y1 + 5, z, TR + 3, 0.6, seg, 4, pearl, 0)
    dais:cyl(x, z, 4.2, 3.4, Y1 + 8.5, Y1 + 12.5, 16, steel, 0, true)
    dais:torus(x, Y1 + 9.2, z, 4.4, 0.45, 16, 4, gun, 0)
    -- two coolant conduits: off the plinth toward the concentrate tanks, across the dais, down its steps to the floor
    local dx, dz = 52 * (x < 0 and -1 or 1) - x, 58 - z
    local dl = sqrt(dx * dx + dz * dz); dx, dz = dx / dl, dz / dl
    local sx, sz = -dz, dx
    for _, off in ipairs({ -2.3, 2.3 }) do
      local function P(r, y) return { x + dx * r + sx * off, y, z + dz * r + sz * off } end
      -- (the dais top: y 5 inside r 50 of the hall's centre; the step y 2.5 to r 58) - along the conduit's bearing
      local rEdge = 0
      for rr = TR + 4, 60, 0.5 do local q = P(rr, 0); if q[1] * q[1] + q[3] * q[3] > 49 * 49 then rEdge = rr; break end end
      if rEdge == 0 then rEdge = TR + 20 end
      run(dais, { P(TR + 2.4, 7.1), P(TR + 5, 5.75), P(rEdge - 0.6, 5.75), P(rEdge + 0.6, 3.25), P(rEdge + 7, 3.25), P(rEdge + 8.4, 0.7), P(rEdge + 14, 0.7) },
        0.72, low and 6 or 10, ti == 1 and { 0.3, 0.33, 0.38 } or { 0.34, 0.31, 0.36 }, low)
      if not low then for _, rr in ipairs({ TR + 9, rEdge - 3 }) do local q = P(rr, 5.75); dais:box(q[1] - 1.1, 5, q[3] - 1.1, q[1] + 1.1, 6.6, q[3] + 1.1, gun, 0) end end -- clamps
    end
    -- ---- status lights (white: tinted by state when drawn)
    local fa = -pi / 2 -- the console side (-z): local x = outward from the tube axis
    local fc, fs = cos(fa), sin(fa)
    local fp = function(p) return { x + p[1] * fc - p[3] * fs, p[2], z + p[1] * fs + p[3] * fc } end
    dais:box(TR + 3.0, 5, -3.2, TR + 4.4, 7.9, 3.2, gun, 0, fp)                     -- the plinth panel
    dais:box(TR + 4.4, 5.4, -2.8, TR + 4.55, 7.6, 2.8, dark, 0, fp)
    for k = 0, 4 do lights:box(TR + 4.55, 6.9, -2.3 + k * 1.05, TR + 4.7, 7.35, -1.6 + k * 1.05, WHITE, 1, fp) end
    lights:box(TR + 4.55, 5.9, -2.3, TR + 4.7, 6.2, 2.3, WHITE, 1, fp)               -- the level strip
    local nL = low and 8 or 16
    for k = 0, nL - 1 do                                                             -- the cap's lamp ring
      local a = (k + 0.5) / nL * 2 * pi
      local lx, lz = x + cos(a) * (TR + 3.05), z + sin(a) * (TR + 3.05)
      lights:sphere(lx, Y1 + 2.6, lz, 0.42, 6, 3, WHITE, 1)
    end
    lights:torus(x, Y0 + 0.08, z, TR + 0.25, 0.18, seg, 3, WHITE, 1)                -- a thin underglow inside the lower ring
    -- ---- glass, frost, condensation, highlights
    glass:cyl(x, z, TR, TR, Y0, Y1, seg + 4, C.glass, 0.1)
    local FW, FT = { 0.86, 0.94, 1.0 }, { 0.66, 0.86, 0.98 }
    frost:cyl(x, z, TR + 0.05, TR + 0.05, Y0, Y0 + 1.3, seg, FW, 0.2)
    frost:cyl(x, z, TR + 0.05, TR + 0.05, Y0 + 1.3, Y0 + 2.8, seg, FT, 0.1)
    frost:cyl(x, z, TR + 0.05, TR + 0.05, Y1 - 1.0, Y1, seg, FW, 0.2)
    frost:cyl(x, z, TR + 0.05, TR + 0.05, Y1 - 2.4, Y1 - 1.0, seg, FT, 0.1)
    local nS = low and 14 or 30
    for k = 1, nS do                                                                 -- condensation streaks + drops
      local a = h01(k, ti) * 2 * pi
      local len = 2 + h01(k, ti + 7) * 11
      local w = 0.0045 + h01(k, ti + 3) * 0.006
      local y1 = Y1 - 1.2 - h01(k, ti + 11) * 3
      arcBand(frost, x, z, TR + 0.07, a, a + w * 2 * pi, y1 - len, y1, 1, FT, 0.15) -- (0.5-1.1 u wide)
      if not low then local dy = y1 - len; frost:sphere(x + cos(a + w * 0.5) * (TR + 0.1), dy, z + sin(a + w * 0.5) * (TR + 0.1), 0.2, 5, 3, FW, 0.3) end
    end
    for _, sp in ipairs({ { 243, 0.7 }, { 254, 0.3 }, { 300, 0.35 } }) do              -- vertical specular strips (front-left)
      local a = math.rad(sp[1]); local w = sp[2] / TR
      arcBand(high, x, z, TR + 0.12, a, a + w, Y0 + 2.2, Y1 - 2.0, 1, WHITE, 1)
    end
    high:torus(x, Y1 - 1.25, z, TR + 0.1, 0.1, seg, 3, WHITE, 1)
    high:torus(x, Y0 + 1.25, z, TR + 0.1, 0.1, seg, 3, WHITE, 1)
    -- ---- after the burst: jagged teeth in both rings, pieces on the dais, the spilled concentrate
    local nT = low and 22 or 40
    local function teeth(yb, dir, hMin, hMax, k0)
      for k = 0, nT - 1 do
        local a0, a1 = k / nT * 2 * pi, (k + 1) / nT * 2 * pi
        local am = (a0 + a1) / 2
        local hA = hMin + (hMax - hMin) * h01(k + k0, ti) ^ 2
        local hB = hMin + (hMax - hMin) * h01((k + 1) % nT + k0, ti) ^ 2
        local hM = math.max(hA, hB) * (0.6 + 0.9 * h01(k + k0, ti + 5))
        local function Pp(a, hh) return { x + cos(a) * TR, yb + dir * hh, z + sin(a) * TR } end
        local nA, nB = { cos(a0), 0, sin(a0) }, { cos(a1), 0, sin(a1) }
        local col = C.glass
        stump:vert(Pp(a0, 0), nA, col, 0.1); stump:vert(Pp(a0, hA), nA, col, 0.1); stump:vert(Pp(am, hM), { cos(am), 0, sin(am) }, col, 0.1)
        stump:vert(Pp(a0, 0), nA, col, 0.1); stump:vert(Pp(am, hM), { cos(am), 0, sin(am) }, col, 0.1); stump:vert(Pp(a1, 0), nB, col, 0.1)
        stump:vert(Pp(a1, 0), nB, col, 0.1); stump:vert(Pp(am, hM), { cos(am), 0, sin(am) }, col, 0.1); stump:vert(Pp(a1, hB), nB, col, 0.1)
      end
    end
    teeth(Y0 + 1.0, 1, 0.4, 6.5, 0)
    teeth(Y1 - 1.0, -1, 0.3, 4.5, 50)
    for k = 1, (low and 40 or 90) do                                                -- glass pieces on the dais (flat, lying)
      local a = h01(k, ti + 20) * 2 * pi
      local r = TR + 1 + h01(k, ti + 21) ^ 1.6 * 24
      local px, pz = x + cos(a) * r, z + sin(a) * r
      if px * px + pz * pz < 49.5 * 49.5 then
        local s = 0.35 + h01(k, ti + 22) * 1.3
        local b = h01(k, ti + 23) * 2 * pi
        local y = 5.06 + h01(k, ti + 24) * 0.05
        stump:tri({ px + cos(b) * s, y, pz + sin(b) * s }, { px + cos(b + 2.3) * s * 0.7, y, pz + sin(b + 2.3) * s * 0.7 }, { px + cos(b + 4.1) * s * 0.9, y, pz + sin(b + 4.1) * s * 0.9 }, FW, 0.25, { 0, 1, 0 })
      end
    end
    -- the spill: a ragged disc (radius varies round it) just above the dais top
    local nP = low and 20 or 36
    for k = 0, nP - 1 do
      local a0, a1 = k / nP * 2 * pi, (k + 1) / nP * 2 * pi
      local r0 = TR + 4 + 7 * h01(k, ti + 30)
      local r1 = TR + 4 + 7 * h01((k + 1) % nP, ti + 30)
      puddle:tri({ x, 5.04, z }, { x + cos(a1) * r1, 5.04, z + sin(a1) * r1 }, { x + cos(a0) * r0, 5.04, z + sin(a0) * r0 }, { 0.3, 0.1, 0.45 }, 0.15, { 0, 1, 0 })
    end
  end
  M.stats.verts = glass:count() + frost:count() + high:count() + lights:count() + stump:count() + puddle:count()
  return { tglass = glass:mesh(), tfrost = frost:mesh(), thigh = high:mesh(), tlights = lights:mesh(), tstump = stump:mesh(), tpuddle = puddle:mesh(),
    tstruts = struts:mesh(), tstubs = stubs:mesh() }
end

-- the status lights' colour and level for a state (conv 0..1, burst 0/1, t seconds) -> { r, g, b }, emit
function M.lightState(conv, burst, t)
  if (burst or 0) >= 1 then
    local on = (sin(t * 9) > -0.2) and 1 or 0.15
    return { 1.0, 0.16, 0.1 }, 0.95 * on
  end
  conv = conv or 0
  if conv > 0.02 then
    local c = conv < 0.5 and Cam.lerp3({ 0.35, 1.0, 0.5 }, { 1.0, 0.62, 0.15 }, conv * 2) or Cam.lerp3({ 1.0, 0.62, 0.15 }, { 0.75, 0.3, 1.0 }, (conv - 0.5) * 2)
    return c, 0.75 + 0.25 * sin(t * (4 + conv * 8))
  end
  return { 0.35, 1.0, 0.55 }, 0.8 + 0.1 * sin(t * 1.3)
end

return M
