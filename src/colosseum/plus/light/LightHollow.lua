-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 2: THE RELIC HOLLOW'S LOOK - the NEW CARVINGS, light shafts and Light motes (COLOSSEUM_PLUS.md
-- 9 #7 "shrine + Agate cave kit; new carvings"). The rooms' walls, floors and pieces are the disc's by reference (the Agate
-- cave's and the Relic Stone sanctuary's own textures); the carvings are ORIGINAL line art cut into those walls - drawn
-- here as grooves (a dark incision with a lit lower lip, so they read as cut stone under the room's light) and a warm gold
-- glow along the cut that wakes when its condition holds (the chapter's progress), pulsing slowly.
--
--   look = {
--     carvings = { { x, y, z, f, s, g = <glyph>, lit = <cond>?, glow = 0..1?, frame = bool?, col = { r, g, b }? } },
--                  -- f = the way the carved face looks (0 = +z, toward the field's camera), s = half size (units)
--     shafts   = { { x, z, r, top, a?, c? } },   -- soft light shafts falling from an opening above
--     motes    = { x0, z0, x1, z1, n, top, c? },  -- slow golden motes drifting up (the Light's own)
--   }
-- Drawn after LegendLook's pass (its draw3d is wrapped once, from LightField.install: no file of LegendLook / HmGround is
-- edited; a room without these keys costs nothing). Glyphs (original): sun, heart, eye, bird, wave, rings, pair, spiral,
-- stone, hands, star.

local M = {}
M.stats = { draws = 0, carvings = 0, segs = 0 }
local sin, cos, pi, sqrt, floor = math.sin, math.cos, math.pi, math.sqrt, math.floor

-- ---- the glyphs (pure: polylines in -1..1, y up) -------------------------------------------------
local function circle(cx, cy, r, n, a0, a1)
  local pts = {}
  n = n or 24
  a0, a1 = a0 or 0, a1 or 2 * pi
  for i = 0, n do local a = a0 + (a1 - a0) * i / n; pts[#pts + 1] = { cx + cos(a) * r, cy + sin(a) * r } end
  return pts
end
local function line(...) local a = { ... }; local pts = {}; for i = 1, #a, 2 do pts[#pts + 1] = { a[i], a[i + 1] } end; return pts end

M.GLYPHS = {}
M.GLYPHS.sun = function()
  local out = { circle(0, 0, 0.34, 28), circle(0, 0, 0.18, 18) }
  for i = 0, 11 do local a = i / 12 * 2 * pi; local r0, r1 = 0.46, (i % 2 == 0) and 0.88 or 0.7; out[#out + 1] = line(cos(a) * r0, sin(a) * r0, cos(a) * r1, sin(a) * r1) end
  return out
end
M.GLYPHS.heart = function()
  -- an OPENED heart: the outline broken at the top, light rising out of the gap
  local pts = {}
  for i = 0, 40 do
    local t = pi * 0.08 + (2 * pi - pi * 0.16) * i / 40
    local x = 16 * sin(t) ^ 3
    local y = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
    pts[#pts + 1] = { x / 22, y / 22 - 0.05 }
  end
  local out = { pts }
  for i = -2, 2 do out[#out + 1] = line(i * 0.09, 0.42, i * 0.2, 0.86) end
  return out
end
M.GLYPHS.eye = function()
  local out = { circle(0, -0.55, 0.85, 20, pi * 0.28, pi * 0.72), circle(0, 0.55, 0.85, 20, -pi * 0.72, -pi * 0.28), circle(0, 0, 0.2, 16) }
  for i = -2, 2 do out[#out + 1] = line(i * 0.22, 0.42, i * 0.3, 0.62) end
  return out
end
M.GLYPHS.bird = function()
  -- a small round bird with a ringed eye and a hooked beak (the Hollow's watcher)
  return { circle(-0.05, -0.05, 0.52, 30), circle(0.16, 0.14, 0.13, 12), line(0.44, 0.06, 0.74, -0.02, 0.46, -0.14),
    circle(-0.12, -0.12, 0.28, 12, pi * 0.6, pi * 1.4), line(-0.18, -0.57, -0.22, -0.8), line(0.1, -0.57, 0.14, -0.8),
    line(-0.3, 0.42, -0.38, 0.64), line(-0.12, 0.47, -0.12, 0.7), line(0.06, 0.45, 0.14, 0.66) }
end
M.GLYPHS.wave = function()
  local out = {}
  for k = -1, 1 do
    local pts = {}
    for i = 0, 24 do local x = -0.85 + 1.7 * i / 24; pts[#pts + 1] = { x, k * 0.42 + sin(x * 7.5 + k) * 0.12 } end
    out[#out + 1] = pts
  end
  return out
end
M.GLYPHS.rings = function() return { circle(0, 0, 0.28, 20), circle(0, 0, 0.55, 30), circle(0, 0, 0.82, 40) } end
M.GLYPHS.spiral = function()
  local pts = {}
  for i = 0, 70 do local t = i / 70; local a = t * 5.2 * pi; pts[#pts + 1] = { cos(a) * t * 0.85, sin(a) * t * 0.85 } end
  return { pts }
end
M.GLYPHS.pair = function()
  -- a TRAVELLER IN A LONG COAT and a girl beside him (the archive's old story; E10 closes it), a star over them
  return {
    circle(-0.36, 0.52, 0.11, 12), line(-0.36, 0.41, -0.36, 0.0), line(-0.36, 0.3, -0.58, -0.82, -0.14, -0.82, -0.36, 0.3),
    line(-0.36, 0.22, -0.54, 0.02), line(-0.36, 0.22, -0.16, 0.06),
    circle(0.3, 0.3, 0.09, 12), line(0.3, 0.21, 0.3, -0.18), line(0.3, -0.06, 0.16, -0.5, 0.44, -0.5, 0.3, -0.06),
    line(0.24, -0.5, 0.22, -0.82), line(0.36, -0.5, 0.38, -0.82), line(0.3, 0.1, 0.1, 0.02),
    line(-0.03, 0.92, 0.0, 0.8, 0.03, 0.92), line(-0.08, 0.84, 0.08, 0.84),
  }
end
M.GLYPHS.stone = function()
  -- the Relic Stone on its plinth, light rising from it
  local out = { circle(0, 0.08, 0.36, 26), line(-0.5, -0.36, 0.5, -0.36), line(-0.62, -0.56, 0.62, -0.56), line(-0.28, -0.28, -0.36, -0.36), line(0.28, -0.28, 0.36, -0.36) }
  for i = 0, 6 do local a = pi * (0.15 + 0.7 * i / 6); out[#out + 1] = line(cos(a) * 0.48, 0.08 + sin(a) * 0.48, cos(a) * 0.78, 0.08 + sin(a) * 0.78) end
  return out
end
M.GLYPHS.hands = function()
  -- two cupped hands holding a small light
  return { circle(-0.15, -0.1, 0.55, 18, pi * 1.05, pi * 1.75), circle(0.15, -0.1, 0.55, 18, -pi * 0.75, -pi * 0.05), circle(0, 0.18, 0.14, 12),
    line(0, 0.38, 0, 0.6), line(-0.16, 0.34, -0.3, 0.52), line(0.16, 0.34, 0.3, 0.52) }
end
M.GLYPHS.star = function()
  local pts = {}
  for i = 0, 10 do local a = pi / 2 + i * pi / 5; local r = (i % 2 == 0) and 0.8 or 0.34; pts[#pts + 1] = { cos(a) * r, sin(a) * r } end
  return { pts, circle(0, 0, 0.12, 10) }
end
-- LIGHT r4: the TIME GROVE's sign - a single LEAF inside a ring of hour marks (E9's end door; E10)
M.GLYPHS.leaf = function()
  local L, Rr = {}, {}
  for i = 0, 24 do
    local t = i / 24
    local y = -0.62 + 1.24 * t
    local w = 0.36 * math.sin(t * pi) ^ 0.8
    L[#L + 1] = { -w, y }; Rr[#Rr + 1] = { w, y }
  end
  local out = { L, Rr, line(0, -0.72, 0, 0.6) }
  for k = 1, 3 do local y = -0.4 + k * 0.24; out[#out + 1] = line(0, y - 0.1, -0.22, y + 0.06); out[#out + 1] = line(0, y - 0.1, 0.22, y + 0.06) end
  for i = 0, 11 do local a = i / 12 * 2 * pi; out[#out + 1] = line(cos(a) * 0.84, sin(a) * 0.84, cos(a) * 0.96, sin(a) * 0.96) end
  out[#out + 1] = circle(0, 0, 0.78, 40)
  return out
end

-- the strokes of a glyph (cached) - { { {x, y}, ... }, ... }
local cacheG = {}
function M.strokes(name)
  if cacheG[name] then return cacheG[name] end
  local fn = M.GLYPHS[name]
  local s = fn and fn() or {}
  cacheG[name] = s
  return s
end

-- a glyph point on the carved face -> world
function M.place(c, gx, gy, push)
  local f = math.rad(c.f or c[4] or 0)
  local s = c.s or c[5] or 10
  local rx, rz = cos(f), -sin(f)
  local nx, nz = sin(f), cos(f)
  push = push or 0.35
  return (c.x or c[1]) + rx * gx * s + nx * push, (c.y or c[2]) + gy * s, (c.z or c[3]) + rz * gx * s + nz * push
end

-- ---- drawing ----------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local VS = [[
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]
local sh, imgs = nil, {}
local function shader()
  if sh == nil then local ok, s = pcall(love.graphics.newShader, VS); sh = ok and s or false; if not ok then M.lastError = tostring(s) end end
  return sh or nil
end
local function lineImage(hard)
  local k = hard and "hard" or "soft"
  if imgs[k] then return imgs[k] end
  local d = love.image.newImageData(4, 32)
  for y = 0, 31 do
    local v = math.abs((y + 0.5) / 32 * 2 - 1)
    local a = hard and math.max(0, math.min(1, (1 - v) * 3)) or (math.max(0, 1 - v) ^ 2)
    for x = 0, 3 do d:setPixel(x, y, 1, 1, 1, a) end
  end
  imgs[k] = love.graphics.newImage(d)
  imgs[k]:setFilter("linear", "linear")
  return imgs[k]
end
local function puff()
  if imgs.puff then return imgs.puff end
  local N = 32
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y) local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1; local a = math.max(0, 1 - sqrt(dx * dx + dy * dy)) ^ 1.8; return 1, 1, 1, a end)
  imgs.puff = love.graphics.newImage(d); imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end

local function quad(v, a, b, c, d) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c; v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d end

-- the stroke quads of one carving: w = the groove's width (glyph units), dy = an offset (glyph units, along up)
function M.carveVerts(v, c, w, dy, col, push)
  col = { col[1] / 255, col[2] / 255, col[3] / 255, col[4] / 255 } -- (LOVE 11: a byte attribute's table value is 0..1)
  local s = c.s or 10
  local n = 0
  local list = M.strokes(c.g or "sun")
  if c.frame then list = { unpack(list) }; list[#list + 1] = line(-1, -1, 1, -1, 1, 1, -1, 1, -1, -1) end
  for _, pts in ipairs(list) do
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local dx, dyy = b[1] - a[1], b[2] - a[2]
      local L = sqrt(dx * dx + dyy * dyy)
      if L > 1e-5 then
        local ox, oy = -dyy / L * w / 2, dx / L * w / 2
        -- extend each segment a little so the joints close
        local ex, ey = dx / L * w * 0.35, dyy / L * w * 0.35
        local x1, y1, z1 = M.place(c, a[1] - ex - ox, a[2] - ey - oy + dy, push)
        local x2, y2, z2 = M.place(c, b[1] + ex - ox, b[2] + ey - oy + dy, push)
        local x3, y3, z3 = M.place(c, b[1] + ex + ox, b[2] + ey + oy + dy, push)
        local x4, y4, z4 = M.place(c, a[1] - ex + ox, a[2] - ey + oy + dy, push)
        quad(v, { x1, y1, z1, 0, 1, col[1], col[2], col[3], col[4] }, { x2, y2, z2, 1, 1, col[1], col[2], col[3], col[4] },
          { x3, y3, z3, 1, 0, col[1], col[2], col[3], col[4] }, { x4, y4, z4, 0, 0, col[1], col[2], col[3], col[4] })
        n = n + 1
      end
    end
  end
  return n
end

local function cond(session, f, w)
  if w == nil then return true end
  local ok, on = pcall(function() return session and session.field and session.field:cond(w, f) end)
  return ok and on and true or false
end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local lk = pr and pr.look
  if type(lk) ~= "table" or not (lk.carvings or lk.shafts or lk.motes or lk.stones or lk.flies or lk.beam) then return nil end
  return lk
end

local stream, streamN
local function drawVerts(v, tex)
  if #v == 0 then return end
  if not stream or streamN < #v then
    if stream then pcall(stream.release, stream) end
    streamN = math.max(#v, 3000)
    stream = love.graphics.newMesh(FMT, streamN, "triangles", "stream")
  end
  stream:setVertices(v, 1, #v)
  stream:setDrawRange(1, #v)
  stream:setTexture(tex)
  love.graphics.draw(stream)
end

function M.draw3d(st, f, vp, view)
  if M.OFF then return end
  local look = M.def(f)
  if not look then return end
  local s = shader()
  if not s then return end
  local session = st and st.session or (package.loaded["src.colosseum.plus.light.LightField"] and package.loaded["src.colosseum.plus.light.LightField"].session)
  local t = love.timer.getTime()
  -- light3: the standing stones' glyphs (plus/light/LightCave) join the carvings (cached per room look)
  if look.stones and look._carvAll == nil then
    local LC = require("src.colosseum.plus.light.LightCave")
    local all = {}
    for _, c in ipairs(look.carvings or {}) do all[#all + 1] = c end
    for _, stn in ipairs(look.stones) do local c = LC.stoneCarving(stn); if c then all[#all + 1] = c end end
    look._carvAll = all
  end
  local carvings = look._carvAll or look.carvings or {}
  -- the conditions are read twice a second
  M.condT = M.condT or {}
  if not M.condAt or t - M.condAt > 0.5 or M.condRoom ~= f.rec then
    M.condAt, M.condRoom = t, f.rec
    for i, c in ipairs(carvings) do M.condT[i] = cond(session, f, c.lit) end
  end
  local g = love.graphics
  g.push("all")
  g.setShader(s)
  s:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  s:send("flipY", -1)
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  g.setColor(1, 1, 1, 1)
  -- the grooves: a dark cut, its lit lower lip
  local dark, lip, glow = {}, {}, {}
  for i, c in ipairs(carvings) do
    local w = (c.w or 0.07)
    M.stats.segs = M.carveVerts(dark, c, w, 0, { 28, 22, 16, 200 }, 0.3)
    M.carveVerts(lip, c, w * 0.6, -w * 0.7, c.lip or { 235, 225, 200, 90 }, 0.32)
    local on = M.condT[i]
    local k = c.glow or 1
    if on and k > 0 then
      local pulse = 0.72 + 0.28 * sin(t * (c.pulse or 1.3) + i * 1.7)
      local cc = c.col or { 255, 206, 110 }
      M.carveVerts(glow, c, w * 4.0, 0, { cc[1], cc[2], cc[3], floor(120 * k * pulse) }, 0.45)
      M.carveVerts(glow, c, w * 1.1, 0, { 255, 226, 150, floor(170 * k * pulse) }, 0.46)
    end
  end
  g.setBlendMode("alpha")
  drawVerts(dark, lineImage(true))
  drawVerts(lip, lineImage(true))
  if #glow > 0 then g.setBlendMode("add", "alphamultiply"); drawVerts(glow, lineImage(false)) end
  -- light shafts: crossed vertical sheets from the opening above, fading down
  local v = {}
  for _, sh2 in ipairs(look.shafts or {}) do
    local x, z, r, top = sh2[1], sh2[2], sh2[3], sh2[4]
    local c0 = sh2.c or { 255, 236, 180 }
    local c = { c0[1] / 255, c0[2] / 255, c0[3] / 255 }
    local a = (sh2.a or 0.22) * (0.85 + 0.15 * sin(t * 0.7 + x))
    for k = 0, 2 do
      local ang = k * pi / 3 + t * 0.03
      local dx, dz = cos(ang) * r, sin(ang) * r
      quad(v, { x - dx, top, z - dz, 0, 0, c[1], c[2], c[3], a }, { x + dx, top, z + dz, 1, 0, c[1], c[2], c[3], a },
        { x + dx * 1.25, 0, z + dz * 1.25, 1, 1, c[1], c[2], c[3], 0 }, { x - dx * 1.25, 0, z - dz * 1.25, 0, 1, c[1], c[2], c[3], 0 })
    end
  end
  if #v > 0 then g.setBlendMode("add", "alphamultiply"); drawVerts(v, M.vGrad()) end
  -- motes
  local mo = look.motes
  if mo and view then
    v = {}
    local rx, ry, rz, ux, uy, uz = view[1], view[2], view[3], view[5], view[6], view[7]
    local n = mo[5] or 30
    local c0 = mo.c or { 255, 220, 140 }
    local c = { c0[1] / 255, c0[2] / 255, c0[3] / 255 }
    for i = 1, n do
      local ph = (t * 0.06 + i * 0.6180339) % 1
      local x = mo[1] + (mo[3] - mo[1]) * ((i * 0.7548776) % 1) + sin(t * 0.5 + i) * 6
      local z = mo[2] + (mo[4] - mo[2]) * ((i * 0.5698403) % 1) + cos(t * 0.4 + i * 1.3) * 6
      local y = 4 + ph * (mo[6] or 60)
      local a = sin(ph * pi) * 0.9
      local sz = 0.9 + (i % 3) * 0.4
      quad(v, { x - rx * sz - ux * sz, y - ry * sz - uy * sz, z - rz * sz - uz * sz, 0, 1, c[1], c[2], c[3], a },
        { x + rx * sz - ux * sz, y + ry * sz - uy * sz, z + rz * sz - uz * sz, 1, 1, c[1], c[2], c[3], a },
        { x + rx * sz + ux * sz, y + ry * sz + uy * sz, z + rz * sz + uz * sz, 1, 0, c[1], c[2], c[3], a },
        { x - rx * sz + ux * sz, y - ry * sz + uy * sz, z - rz * sz + uz * sz, 0, 0, c[1], c[2], c[3], a })
    end
    g.setBlendMode("add", "alphamultiply")
    drawVerts(v, puff())
  end
  -- LIGHT r4: AMBIENT LIFE - glow-moths / fireflies wandering low over the floor in loose figure-eights, blinking
  -- (look.flies = { { x0, z0, x1, z1, n, y0?, y1?, c? } }); the room feels lived in, not a set
  if look.flies and view then
    v = {}
    local rx, ry, rz, ux, uy, uz = view[1], view[2], view[3], view[5], view[6], view[7]
    for fi, fl in ipairs(look.flies) do
      local n = fl[5] or 10
      local c0 = fl.c or { 210, 255, 150 }
      local c = { c0[1] / 255, c0[2] / 255, c0[3] / 255 }
      for i = 1, n do
        local s1, s2 = 0.13 + (i % 5) * 0.031, 0.17 + (i % 7) * 0.023
        local hx = fl[1] + (fl[3] - fl[1]) * ((i * 0.7548776 + fi * 0.31) % 1)
        local hz = fl[2] + (fl[4] - fl[2]) * ((i * 0.5698403 + fi * 0.17) % 1)
        local x = hx + sin(t * s1 + i * 2.1) * 14 + sin(t * s1 * 2.7 + i) * 4
        local z = hz + sin(t * s2 * 2 + i * 1.3) * 9
        local y = (fl[6] or 6) + ((fl[7] or 22) - (fl[6] or 6)) * (0.5 + 0.5 * sin(t * 0.37 + i * 0.9))
        local blink = 0.5 + 0.5 * sin(t * (1.7 + (i % 4) * 0.4) + i * 2.3)
        local a = 0.25 + 0.75 * blink * blink
        local sz = 0.8 + 0.5 * blink
        quad(v, { x - rx * sz - ux * sz, y - ry * sz - uy * sz, z - rz * sz - uz * sz, 0, 1, c[1], c[2], c[3], a },
          { x + rx * sz - ux * sz, y + ry * sz - uy * sz, z + rz * sz - uz * sz, 1, 1, c[1], c[2], c[3], a },
          { x + rx * sz + ux * sz, y + ry * sz + uy * sz, z + rz * sz + uz * sz, 1, 0, c[1], c[2], c[3], a },
          { x - rx * sz + ux * sz, y - ry * sz + uy * sz, z - rz * sz + uz * sz, 0, 0, c[1], c[2], c[3], a })
      end
    end
    g.setBlendMode("add", "alphamultiply")
    drawVerts(v, puff())
    M.stats.flies = #v / 6
  end
  -- LIGHT r4: the BEAM HALL's light beam (plus/light/LightDepths: traced from the + vars each frame), drawn as a crossed
  -- pair of glowing ribbons at the stones' glyph height; each mirror's facing as a short dim stub; the crystal flares lit
  if look.beam and session and session.store then
    local okB, segs, stubs, tr = pcall(function() return require("src.colosseum.plus.light.LightDepths").drawList(session.store) end)
    if okB and segs then
      v = {}
      local y = look.beam.y or 14
      local pulse = 0.8 + 0.2 * sin(t * 3.1)
      local function ribbon(x0, z0, x1, z1, w, c, a)
        local dx, dz = x1 - x0, z1 - z0
        local l = sqrt(dx * dx + dz * dz)
        if l < 1e-3 then return end
        local sx, sz = -dz / l * w, dx / l * w
        quad(v, { x0 - sx, y, z0 - sz, 0, 0, c[1], c[2], c[3], a }, { x1 - sx, y, z1 - sz, 1, 0, c[1], c[2], c[3], a },
          { x1 + sx, y, z1 + sz, 1, 1, c[1], c[2], c[3], a }, { x0 + sx, y, z0 + sz, 0, 1, c[1], c[2], c[3], a })
        quad(v, { x0, y - w, z0, 0, 0, c[1], c[2], c[3], a }, { x1, y - w, z1, 1, 0, c[1], c[2], c[3], a },
          { x1, y + w, z1, 1, 1, c[1], c[2], c[3], a }, { x0, y + w, z0, 0, 1, c[1], c[2], c[3], a })
      end
      for _, sg in ipairs(segs) do
        ribbon(sg[1], sg[2], sg[3], sg[4], 3.2, { 1.0, 0.86, 0.5 }, 0.45 * pulse)
        ribbon(sg[1], sg[2], sg[3], sg[4], 1.0, { 1.0, 0.97, 0.85 }, 0.9 * pulse)
      end
      for _, sb in ipairs(stubs or {}) do ribbon(sb[1], sb[2], sb[3], sb[4], 1.4, { 0.95, 0.8, 0.45 }, 0.35) end
      if tr and tr.lit then
        local c = look.beam.crystal or { 0, -110 }
        for k = 0, 2 do
          local ang = k * pi / 3 + t * 0.4
          ribbon(c[1] - cos(ang) * 16, c[2] - sin(ang) * 16, c[1] + cos(ang) * 16, c[2] + sin(ang) * 16, 5, { 0.8, 0.95, 1.0 }, 0.35 * pulse)
        end
      end
      g.setBlendMode("add", "alphamultiply")
      drawVerts(v, M.vGrad())
      M.stats.beamSegs = #segs
    end
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.carvings = #carvings
end

-- a vertical gradient (shafts: bright at the top edge of the sheet, soft sides)
function M.vGrad()
  if imgs.vgrad then return imgs.vgrad end
  local d = love.image.newImageData(32, 32)
  d:mapPixel(function(x, y) local u = math.abs((x + 0.5) / 32 * 2 - 1); local a = (1 - u * u) * (1 - (y / 31) * 0.2); return 1, 1, 1, math.max(0, a) end)
  imgs.vgrad = love.graphics.newImage(d); imgs.vgrad:setFilter("linear", "linear")
  return imgs.vgrad
end

-- wrap LegendLook.draw3d once (HmGround calls it through require each frame: the wrapper is picked up at once)
function M.install()
  pcall(function() require("src.colosseum.plus.light.LightCave").install() end) -- light3: the sculpted rock, dais, stones, rims
  local ok, LL = pcall(require, "src.colosseum.plus.legends.LegendLook")
  if not ok or LL._light2 then return false end
  LL._light2 = true
  local o = LL.draw3d
  LL.draw3d = function(st, f, vp, view, vw, vh)
    o(st, f, vp, view, vw, vh)
    local okD, err = pcall(M.draw3d, st, f, vp, view)
    if not okD then M.lastError = tostring(err) end
  end
  return true
end

return M
