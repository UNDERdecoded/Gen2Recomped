-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7 (COLOSSEUM_PLUS.md 16.4): the FIELD OBSTACLES' and the
-- original rooms' geometry, built here from code in the clean-remaster
-- palette (15.9.2) - nothing from the disc. Each obstacle kind is a small
-- vertex-coloured mesh (CmdlFormat.build -> CmdlMesh) wrapped as a field
-- actor model ({ rec, mesh, clips, speeds }, the shape PlusModelImport gives
-- FieldActor), so obstacles draw, light and shade like any field actor.
--
--   crack   a chamfered red-rock lump with pale crack lines + chips (ROCK SMASH)
--   boulder a round granite boulder with lichen flecks (STRENGTH)
--   switch  a square stone plate with an inset ring (lit / unlit)
--   gate    a stone slab across a gap (sinks when opened)
--   climb   a strata wall with carved steps (ROCK CLIMB)
--   sign    a gym sign board on two posts, in the gym's colour
--   deep / water  flat water discs (dark blue / blue) for SURF / DIVE patches

local M = {}
M.stats = { built = 0 }

local sin, cos, sqrt, floor = math.sin, math.cos, math.sqrt, math.floor

-- the palette (8-bit sRGB), 16.4 / 15.9.2
M.PAL = {
  rock = { 178, 96, 62 }, rockDark = { 142, 74, 51 }, crack = { 232, 201, 160 }, crackShadow = { 110, 56, 38 },
  granite = { 142, 127, 114 }, graniteDark = { 112, 100, 92 }, lichen = { 156, 154, 90 },
  stone = { 205, 187, 155 }, stoneDark = { 168, 140, 108 }, ring = { 79, 163, 200 }, ringLit = { 159, 230, 255 },
  slab = { 201, 164, 124 }, ledge = { 217, 185, 138 }, riser = { 142, 74, 51 }, sand = { 217, 185, 138 },
  wood = { 138, 106, 76 }, white = { 232, 226, 212 }, water = { 62, 143, 160 }, deep = { 31, 78, 122 }, deepRim = { 46, 111, 160 },
}

-- ---- a vertex buffer (12 numbers per vertex: x y z, u v, r g b a, nx ny nz) -------------------
function M.buf() return { v = {}, n = 0 } end

local function vert(B, p, c, nx, ny, nz)
  local v, n = B.v, B.n
  v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
  if B.uv then v[n + 4], v[n + 5] = B.uv(p, nx, ny, nz) else v[n + 4], v[n + 5] = 0, 0 end -- round 7: kit textures (HmKit)
  v[n + 6], v[n + 7], v[n + 8], v[n + 9] = c[1], c[2], c[3], c[4] or 255
  v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
  B.n = n + 12
end

local function clampc(c, k)
  return { math.max(0, math.min(255, c[1] * k)), math.max(0, math.min(255, c[2] * k)), math.max(0, math.min(255, c[3] * k)), c[4] }
end

-- a quad p1..p4 (counter-clockwise seen from the normal side)
function M.quad(B, p1, p2, p3, p4, nx, ny, nz, c)
  if B.rect then
    -- round 7 (HmKit): each quad shows the kit texture's rectangle once (corners -> rect corners)
    local r = B.rect
    local save = B.uv
    local uvs = { { r[1], r[4] }, { r[2], r[4] }, { r[2], r[3] }, { r[1], r[3] } }
    local order = { 1, 2, 3, 1, 3, 4 }
    local pts = { p1, p2, p3, p4 }
    for _, k in ipairs(order) do
      B.uv = function() return uvs[k][1], uvs[k][2] end
      vert(B, pts[k], c, nx, ny, nz)
    end
    B.uv = save
    return
  end
  for _, p in ipairs({ p1, p2, p3, p1, p3, p4 }) do vert(B, p, c, nx, ny, nz) end
end

function M.tri(B, p1, p2, p3, c)
  local ax, ay, az = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
  local bx, by, bz = p3[1] - p1[1], p3[2] - p1[2], p3[3] - p1[3]
  local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
  local l = sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-9 then return end
  nx, ny, nz = nx / l, ny / l, nz / l
  for _, p in ipairs({ p1, p2, p3 }) do vert(B, p, c, nx, ny, nz) end
end

-- an axis box (centre x, z; y0..y1; half sizes hw, hd), turned by yaw (radians) about its centre
function M.box(B, x, z, y0, y1, hw, hd, c, yaw, shade)
  yaw = yaw or 0
  local cs, sn = cos(yaw), sin(yaw)
  local function P(a, b, y) return { x + a * cs + b * sn, y, z - a * sn + b * cs } end
  local c00, c10, c11, c01 = P(-hw, -hd, 0), P(hw, -hd, 0), P(hw, hd, 0), P(-hw, hd, 0)
  local function at(p, y) return { p[1], y, p[3] } end
  local k = shade == false and { 1, 1, 1 } or { 0.86, 0.92, 1.04 }
  local function side(pa, pb, nx, nz, kk) M.quad(B, at(pa, y0), at(pb, y0), at(pb, y1), at(pa, y1), nx, 0, nz, clampc(c, kk)) end
  side(c00, c10, -sn, -cs, k[1])
  side(c10, c11, cs, -sn, k[2])
  side(c11, c01, sn, cs, k[1])
  side(c01, c00, -cs, sn, k[2])
  M.quad(B, at(c01, y1), at(c11, y1), at(c10, y1), at(c00, y1), 0, 1, 0, clampc(c, k[3]))
end

-- a tapered prism (radius r0 at y0 -> r1 at y1), `sides` faces, per-face shade
function M.prism(B, x, z, y0, y1, r0, r1, c, sides, phase)
  sides = sides or 8
  phase = phase or 0
  for i = 0, sides - 1 do
    local a0, a1 = phase + i / sides * 2 * math.pi, phase + (i + 1) / sides * 2 * math.pi
    local am = (a0 + a1) / 2
    local nx, nz = sin(am), cos(am)
    local ny = (r0 - r1) / math.max(1, y1 - y0)
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    local k = 0.84 + 0.14 * (0.5 + 0.5 * sin(am + 0.8))
    M.quad(B, { x + sin(a0) * r0, y0, z + cos(a0) * r0 }, { x + sin(a1) * r0, y0, z + cos(a1) * r0 },
      { x + sin(a1) * r1, y1, z + cos(a1) * r1 }, { x + sin(a0) * r1, y1, z + cos(a0) * r1 }, nx / l, ny / l, nz / l, clampc(c, k))
  end
  if r1 > 0.3 then
    for i = 0, sides - 1 do
      local a0, a1 = phase + i / sides * 2 * math.pi, phase + (i + 1) / sides * 2 * math.pi
      M.tri(B, { x, y1, z }, { x + sin(a1) * r1, y1, z + cos(a1) * r1 }, { x + sin(a0) * r1, y1, z + cos(a0) * r1 }, clampc(c, 1.05))
    end
  end
end

-- a lumpy sphere (lat x lon), radius r, centre (x, cy, z); colour per vertex band from fn(lat, lon)
function M.blob(B, x, cy, z, r, lat, lon, colourFn, squash, jitter)
  squash = squash or 1
  local pts = {}
  for i = 0, lat do
    pts[i] = {}
    local th = i / lat * math.pi
    for j = 0, lon do
      local ph = j / lon * 2 * math.pi
      local rr = r * (1 + (jitter or 0) * sin(j * 2.3 + i * 1.7) * sin(i * 0.9 + 0.4))
      pts[i][j] = { x + rr * sin(th) * sin(ph), cy + rr * cos(th) * squash, z + rr * sin(th) * cos(ph) }
    end
  end
  for i = 0, lat - 1 do
    for j = 0, lon - 1 do
      local c = colourFn(i, j)
      M.tri(B, pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], c)
      M.tri(B, pts[i][j], pts[i + 1][j + 1], pts[i][j + 1], c)
    end
  end
end

-- ---- the kinds ---------------------------------------------------------------------------------
local K = {}

-- ROCK SMASH: a chamfered rock lump (two stacked tapered prisms), pale crack lines in a Y on
-- three faces (thin strips standing just proud of the surface), chips at its foot
function K.crack(B)
  local P = M.PAL
  M.prism(B, 0, 0, 0, 6, 10.5, 10, P.rock, 7, 0.2)
  M.prism(B, 0, 0, 6, 11, 10, 7.5, P.rock, 7, 0.2)
  M.prism(B, 0, 0, 11, 14, 7.5, 3.5, P.rockDark, 7, 0.2)
  -- cracks: polylines over the surface (angle, height) pairs, drawn as narrow quads offset outward
  local function rAt(y) if y < 6 then return 10.6 elseif y < 11 then return 10.1 - (y - 6) * 0.5 else return 7.6 - (y - 11) * 1.3 end end
  local function strip(pts, w, c)
    for i = 1, #pts - 1 do
      local a0, y0 = pts[i][1], pts[i][2]
      local a1, y1 = pts[i + 1][1], pts[i + 1][2]
      local r0, r1 = rAt(y0) + 0.35, rAt(y1) + 0.35
      local nx0, nz0, nx1, nz1 = sin(a0), cos(a0), sin(a1), cos(a1)
      local tx, tz = cos(a0), -sin(a0)
      M.quad(B, { nx0 * r0 - tx * w, y0, nz0 * r0 - tz * w }, { nx0 * r0 + tx * w, y0, nz0 * r0 + tz * w },
        { nx1 * r1 + tx * w, y1, nz1 * r1 + tz * w }, { nx1 * r1 - tx * w, y1, nz1 * r1 - tz * w }, nx0, 0.2, nz0, c)
    end
  end
  for _, base in ipairs({ 0.3, 2.4, 4.4 }) do
    strip({ { base, 1 }, { base + 0.08, 5 }, { base - 0.05, 8.5 } }, 0.55, P.crackShadow)
    strip({ { base, 1.1 }, { base + 0.08, 5.1 }, { base - 0.05, 8.6 } }, 0.32, P.crack)
    strip({ { base - 0.05, 8.5 }, { base - 0.3, 12.2 } }, 0.3, P.crack)
    strip({ { base - 0.05, 8.5 }, { base + 0.25, 12.4 } }, 0.3, P.crack)
  end
  -- chips
  for i = 1, 5 do
    local a = i * 1.3
    M.box(B, sin(a) * 13, cos(a) * 13, 0, 1.3 + (i % 2), 1.2, 0.9, P.rockDark, a)
  end
end

-- STRENGTH: a round granite boulder (radius 11), lichen flecks
function K.boulder(B)
  local P = M.PAL
  M.blob(B, 0, 10, 0, 11, 7, 12, function(i, j)
    local lich = (i == 2 and j % 5 == 1) or (i == 3 and j % 7 == 4)
    local base = lich and P.lichen or ((i + j) % 3 == 0 and P.graniteDark or P.granite)
    return clampc(base, 0.9 + 0.12 * (1 - i / 7))
  end, 0.95, 0.06)
end

-- a switch plate (cell 24 u): stone square + inset ring (lit colour when pressed)
local function switch(B, lit)
  local P = M.PAL
  M.box(B, 0, 0, 0, 1.2, 11, 11, P.stoneDark)
  M.box(B, 0, 0, 1.2, 1.6, 9.5, 9.5, P.stone)
  local c = lit and P.ringLit or P.ring
  for _, s in ipairs({ { 0, 6, 7, 1 }, { 0, -6, 7, 1 }, { 6, 0, 1, 7 }, { -6, 0, 1, 7 } }) do
    M.box(B, s[1], s[2], 1.6, 2.0, s[3], s[4], c, 0, false)
  end
  M.box(B, 0, 0, 1.6, 2.1, 2, 2, c, 0, false)
end
function K.switch(B) switch(B, false) end
function K.switch_on(B) switch(B, true) end

-- a stone gate slab across a gap of width w (default 40)
function K.gate(B, w)
  local P = M.PAL
  w = w or 40
  M.box(B, 0, 0, 0, 22, w / 2, 3.5, P.slab)
  M.box(B, 0, 0, 22, 24, w / 2 + 1, 4.2, P.stoneDark)
  for i = -1, 1 do M.box(B, i * w / 4, 0, 6, 16, 1.2, 3.8, P.stoneDark, 0, false) end
end

-- ROCK CLIMB: a strata wall face (w wide) with carved steps up its middle
function K.climb(B, w)
  local P = M.PAL
  local h = 60
  if type(w) == "table" then w, h = w[1], w[2] end -- round 9: a face as high as its ledge ({ w, h })
  w = w or 48
  local bands = math.max(2, math.floor(h / 10 + 0.5))
  for i = 0, bands - 1 do
    local y0, y1 = i * h / bands, (i + 1) * h / bands
    M.box(B, 0, -6, y0, y1, w / 2 + 6 - (i % 2) * 2, 6, i % 2 == 0 and P.rock or P.rockDark)
  end
  local steps = math.max(2, math.floor(h / 6))
  for i = 0, steps - 1 do
    local y = i * h / steps
    M.box(B, (i % 2 == 0 and -4 or 4), 1.5, y, y + 1.8, 7, 2.2, P.ledge)
    M.box(B, (i % 2 == 0 and -4 or 4), 0.5, y + 1.8, y + h / steps, 6, 1.2, P.riser)
  end
end

-- a gym sign: two posts, a board, the gym's colour stripe
function K.sign(B, accent)
  local P = M.PAL
  accent = accent or { 196, 120, 60 }
  for _, s in ipairs({ -14, 14 }) do M.box(B, s, 0, 0, 30, 1.6, 1.6, P.wood) end
  M.box(B, 0, 0, 18, 32, 17, 1.4, P.white)
  M.box(B, 0, 0.6, 27, 31, 16, 1.2, accent, 0, false)
  M.box(B, 0, 0.6, 20, 21.5, 12, 1.2, P.stoneDark, 0, false)
end

-- SURF / DIVE patches: a flat disc of radius r (water or deep), a rim ring
local function disc(B, r, c, rim)
  -- polish12: a SHAPED pool (polish/PolishWater: an irregular shore inside r) - arg { r, signature }
  if type(r) == "table" then
    local W = require("src.colosseum.plus.polish.PolishWater")
    local def = W.REG[r[2]]
    if def then
      W.fan(def, function(o, a, b2) M.tri(B, { o[1], 0.4, o[2] }, { b2[1], 0.4, b2[2] }, { a[1], 0.4, a[2] }, c) end)
      -- the shore: a wet rim at the waterline, then foam fading onto the ground
      local foam = { math.min(255, rim[1] + 40), math.min(255, rim[2] + 40), math.min(255, rim[3] + 40), 150 }
      W.shore(def, 3, function(i1, i2, o2, o1) M.quad(B, { i1[1], 0.5, i1[2] }, { o1[1], 0.3, o1[2] }, { o2[1], 0.3, o2[2] }, { i2[1], 0.5, i2[2] }, 0, 1, 0, rim) end)
      return
    end
    r = r[1]
  end
  local n = 24
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    M.tri(B, { 0, 0.4, 0 }, { sin(a0) * r, 0.4, cos(a0) * r }, { sin(a1) * r, 0.4, cos(a1) * r }, c)
    M.quad(B, { sin(a0) * r, 0.5, cos(a0) * r }, { sin(a1) * r, 0.5, cos(a1) * r },
      { sin(a1) * (r + 3), 0.3, cos(a1) * (r + 3) }, { sin(a0) * (r + 3), 0.3, cos(a0) * (r + 3) }, 0, 1, 0, rim)
  end
end
-- round 8: an underwater LIGHT SHAFT: a pale column rising from a bright pool of light on the sea floor
function K.shaft(B, r)
  r = r or 14
  local n = 16
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    M.tri(B, { 0, 0.6, 0 }, { sin(a0) * r, 0.6, cos(a0) * r }, { sin(a1) * r, 0.6, cos(a1) * r }, { 210, 240, 255, 150 })
    M.quad(B, { sin(a0) * r, 0.6, cos(a0) * r }, { sin(a1) * r, 0.6, cos(a1) * r },
      { sin(a1) * r * 1.6, 160, cos(a1) * r * 1.6 }, { sin(a0) * r * 1.6, 160, cos(a0) * r * 1.6 }, 0, 0, 1, { 200, 235, 255, 70 })
  end
end
function K.water(B, r) disc(B, r or 30, M.PAL.water, { 159, 211, 208 }) end
function K.deep(B, r) disc(B, r or 30, M.PAL.deep, M.PAL.deepRim) end

-- round 9 (gym 2, the rail yard): a RAIL SWITCH LEVER (a stand with a tall throw bar; the bar leans
-- the other way once thrown) and a TURNTABLE (a round pit ring with a short rail section across it that
-- turns a quarter turn when its lever is thrown). Original geometry in the 16.4 palette.
local function lever(B, thrown)
  local P = M.PAL
  M.box(B, 0, 0, 0, 3, 5, 4, P.graniteDark)
  M.box(B, 0, 0, 3, 6, 3.5, 2.6, { 90, 100, 112 })
  local lean = thrown and -0.5 or 0.5
  for i = 0, 7 do
    local y = 6 + i * 2.2
    M.box(B, math.sin(lean) * i * 2.2, 0, y, y + 2.3, 0.7, 0.7, { 70, 76, 86 }, 0, false)
  end
  M.box(B, math.sin(lean) * 17.6, 0, 22.5, 25.5, 1.6, 1.6, thrown and M.PAL.ringLit or { 200, 70, 50 })
end
function K.lever(B) lever(B, false) end
function K.lever_on(B) lever(B, true) end

function K.turn(B, w)
  local P = M.PAL
  w = w or 40
  local r = w / 2 + 2
  local n = 24
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    M.tri(B, { 0, 0.3, 0 }, { sin(a0) * r, 0.3, cos(a0) * r }, { sin(a1) * r, 0.3, cos(a1) * r }, { 96, 88, 80 })
    M.quad(B, { sin(a0) * r, 0.6, cos(a0) * r }, { sin(a1) * r, 0.6, cos(a1) * r },
      { sin(a1) * (r + 2.5), 0.6, cos(a1) * (r + 2.5) }, { sin(a0) * (r + 2.5), 0.6, cos(a0) * (r + 2.5) }, 0, 1, 0, { 120, 126, 134 })
  end
  -- the bridge across the pit: a steel deck, sleepers, two rails, and a buffer stop at each end
  M.box(B, 0, 0, 0.6, 9, w / 2, 4, { 92, 100, 110 })
  for i = -3, 3 do M.box(B, i * w / 7.5, 0, 9, 10.2, 1.4, 4.6, P.wood, 0, false) end
  for _, s in ipairs({ -2.2, 2.2 }) do M.box(B, 0, s, 10.2, 11.6, w / 2, 0.6, { 178, 182, 190 }, 0, false) end
  for _, e in ipairs({ -1, 1 }) do M.box(B, e * (w / 2 - 1.5), 0, 9, 20, 1.5, 4.5, { 200, 70, 50 }, 0, false) end
end

-- round 9 (gym 3): a LANTERN POST (an iron post, a glass lamp box; lit = a warm glow inside)
local function lantern(B, lit)
  local P = M.PAL
  M.box(B, 0, 0, 0, 2, 3.2, 3.2, { 60, 62, 70 })
  M.box(B, 0, 0, 2, 26, 0.9, 0.9, { 52, 54, 62 })
  M.box(B, 0, 0, 26, 27, 3.4, 3.4, { 52, 54, 62 })
  M.box(B, 0, 0, 27, 33, 2.6, 2.6, lit and { 255, 214, 120 } or { 70, 78, 86 })
  M.box(B, 0, 0, 33, 34.5, 3.6, 3.6, { 52, 54, 62 })
  M.box(B, 0, 0, 34.5, 36, 1.4, 1.4, { 52, 54, 62 })
end
function K.lantern(B) lantern(B, false) end
function K.lantern_on(B) lantern(B, true) end

-- round 9 (verticality): a LIFT platform (w x d): a steel deck, hazard edges, corner posts and a rail
function K.lift(B, a)
  local w, d = 30, 30
  if type(a) == "table" then w, d = a[1], a[2] end
  M.box(B, 0, 0, -3, 0, w / 2, d / 2, { 104, 110, 120 })
  M.box(B, 0, 0, 0, 0.3, w / 2 - 2, d / 2 - 2, { 140, 146, 154 }, 0, false)
  for _, e in ipairs({ { 0, d / 2 - 1, w / 2, 1 }, { 0, -d / 2 + 1, w / 2, 1 } }) do M.box(B, e[1], e[2], 0, 0.5, e[3], e[4], { 230, 190, 40 }, 0, false) end
  for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do M.box(B, c[1] * (w / 2 - 1), c[2] * (d / 2 - 1), 0, 10, 0.8, 0.8, { 80, 86, 96 }) end
  M.box(B, 0, -d / 2 + 1, 9, 10, w / 2, 0.6, { 200, 70, 50 })
end

M.KINDS = K

-- round 8: a gate barrier in a dressed room (HmGround sets M.GATE_SKIN = a resolved HmDress surface)
M.GATE_SKIN = nil
function M.skinnedGate(field, w)
  local D = require("src.colosseum.plus.hm.HmDress")
  local S = M.GATE_SKIN
  local W = M.buf()
  D.box({ wall = W, trim = W }, { wall = S, trim = S }, -w / 2, -3.5, w / 2, 3.5, 0, 22)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = W.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = S.tex, wrapS = 0, wrapT = 0 } } } },
    function(t) return t and t.name or nil end)
  return require("src.colosseum.render.CmdlMesh").fromBytes(bytes, field.texCache)
end

-- round 8: the water skin (a disc room's material by reference; its texture is the player's cache)
M.WATER_SKIN = { room = "M1_out", mat = 3, tile = 22 }
function M.skinnedWater(field, B, r, kind)
  local D = require("src.colosseum.plus.hm.HmDress")
  local tex
  for _, m in ipairs(D.materials(field, M.WATER_SKIN.room, true) or {}) do if m.index == M.WATER_SKIN.mat then tex = m.tex end end
  if not tex then return nil end
  local W = M.buf()
  local tile = M.WATER_SKIN.tile
  W.uv = function(p) return p[1] / tile, p[3] / tile end
  local c = kind == "deep" and { 90, 130, 200, 200 } or { 230, 245, 255, 170 }
  local n = 24
  if type(r) == "table" then -- polish12: a shaped pool's skin follows its outline (polish/PolishWater)
    local def = require("src.colosseum.plus.polish.PolishWater").REG[r[2]]
    if def then
      require("src.colosseum.plus.polish.PolishWater").fan(def, function(o, a, b2) M.tri(W, { o[1], 0.8, o[2] }, { b2[1], 0.8, b2[2] }, { a[1], 0.8, a[2] }, c) end)
      n = 0
    else r = r[1] end
  end
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
    M.tri(W, { 0, 0.8, 0 }, { sin(a0) * r, 0.8, cos(a0) * r }, { sin(a1) * r, 0.8, cos(a1) * r }, c)
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = {
    { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 },
    { verts = W.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = true, texture = { name = tex, wrapS = 1, wrapT = 1 } },
  } }, function(t) return t and t.name or nil end)
  return require("src.colosseum.render.CmdlMesh").fromBytes(bytes, field.texCache)
end

-- ---- meshes / actor models ----------------------------------------------------------------------
-- a CmdlMesh from a buffer (nil + why without love.graphics)
function M.mesh(B, translucent)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = translucent or nil } } }, function() return nil end)
  local okM, CmdlMesh = pcall(require, "src.colosseum.render.CmdlMesh")
  if not okM then return nil, "no CmdlMesh" end
  local ok, mesh = pcall(CmdlMesh.fromBytes, bytes)
  if not ok then return nil, tostring(mesh) end
  return mesh, nil, bytes
end

-- the bounds of a buffer
function M.bounds(B)
  local v = B.v
  local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
  for i = 1, B.n, 12 do
    for k = 1, 3 do
      local x = v[i + k - 1]
      if x < lo[k] then lo[k] = x end
      if x > hi[k] then hi[k] = x end
    end
  end
  return lo, hi
end

-- the lights an obstacle model is drawn with outside the gfx pipeline (as PlusModelImport's)
M.LIGHTS = { amb = { 0.5, 0.48, 0.45 }, inf = { { 0.35, 0.8, 0.45, 0.62, 0.6, 0.55 } } }

-- a field actor model for kind (+ size args); cached per field and key
function M.model(field, kind, a1)
  do local ok, alt = pcall(function() return require("src.colosseum.plus.hm.SmashRock").kind(field, kind, a1) end); if ok and alt then return alt end end -- smash2: the climbing face, rock falls, drifts
  local fn = K[kind]
  if not fn then return nil, "no obstacle kind " .. tostring(kind) end
  field = field or {}
  -- round 9 (crash fix): a room load (even of the room Wes already stands in) releases the textures the skinned
  -- models drew with; the cache belongs to one loaded room object, a new one starts empty
  if field.hmModelsRoom ~= field.room then field.hmModels = nil; field.hmModelsRoom = field.room end
  field.hmModels = field.hmModels or {}
  local key = kind .. "/" .. tostring(a1 and (type(a1) == "table" and table.concat(a1, ",") or a1) or "") .. ((kind == "gate" and M.GATE_SKIN) and ("/" .. M.GATE_SKIN.tex) or "")
    -- round 8: a skinned model holds the room's texture images: one per TexCache (a room load releases them)
    .. (((kind == "gate" and M.GATE_SKIN) or ((kind == "water" or kind == "deep") and M.WATER_SKIN)) and ("@" .. tostring(field.texCache)) or "")
  local m = field.hmModels[key]
  if m then return m end
  local B = M.buf()
  fn(B, a1)
  local lo, hi = M.bounds(B)
  if kind ~= "shaft" and kind ~= "fogbank" then pcall(function() require("src.colosseum.plus.zfight.ZFlat").apply({ { surface = kind, verts = B.v } }) end) end -- cpzf2
  local mesh, why = M.mesh(B, kind == "shaft" or kind == "fogbank")
  -- round 8 (ORRE LOOK): in a dressed room a gate barrier wears the room's own plate / wall sub-texture
  if kind == "gate" and field.texCache and M.GATE_SKIN then
    local okG, m2 = pcall(M.skinnedGate, field, a1 or 40)
    if okG and m2 then mesh = m2 end
  end
  -- round 8 (ORRE LOOK): water / deep patches wear the game's own water surface - Phenac's water material
  -- (a disc room's translucent ripple texture, BY REFERENCE: M.WATER_SKIN) tiled over the colour disc
  if (kind == "water" or kind == "deep") and field.texCache and M.WATER_SKIN then
    local okW, m2 = pcall(M.skinnedWater, field, B, a1 or 30, kind)
    if okW and m2 then mesh = m2 end
  end
  M.stats.built = M.stats.built + 1
  m = { rec = { file = "plus_hm:" .. key, name = "plus_hm:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = M.LIGHTS },
    mesh = mesh, err = why, clips = {}, speeds = {}, tris = B.n / 36 }
  field.hmModels[key] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2: over the bare floor it is let into (a climb's landing, a lift)
  return m
end

return M
