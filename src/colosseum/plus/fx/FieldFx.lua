-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIELDFX (CPLUS-FXPOLISH-1, -- cpfxp1; USER 2026-12-28: "make them as polished and detailed as possible same with our fx"):
-- one small particle painter for Heart of Orre's own field effects. Before it, ROCK SMASH threw flat brown squares, every dust
-- cloud was a pale coin, FLASH was four white discs over the whole screen, and all of them were painted over the finished
-- picture (in front of walls and people). Now:
--   * ORIGINAL sprites (data/textures/fieldfx_cpfxp1.png, 8 x 3 cells made from noise and shapes: lit dust heaps, faceted stone
--     chips, drops, a splash crown, flames, a leaf, a crystal, bubbles, rings);
--   * drawn INSIDE the 3D pass (Gfx.finish, as MOLTRES's flames are), depth-tested, in every kind of room (disc, +, road);
--   * dust and smoke break up into lumps as they die (their alpha is worn away from the thin parts) instead of fading as a disc;
--   * a puff is depth-tested nearer the eye than it stands (`pull`): no straight cut where it meets the ground;
--   * NEAR THE EYE a sprite fades out (NEAR) and never grows past CAP of the picture: nothing can fill the screen;
--   * additive and covering sprites share one premultiplied draw: ONE draw call for all of it, no table made per frame.
-- Who draws through it: hm/HmAnim (ROCK SMASH, STRENGTH, FLASH, the smoke ball, the type puzzles, the rangers' calls, the
-- sand digs), jump/WesJump (landing dust), fishing/FishGear (drops, rings). M.OFF = true gives every one its old look back.

local M = {}
M.OFF = false
M.FILE = "src/colosseum/plus/data/textures/fieldfx_cpfxp1.png"
M.NEAR = { 14, 40 }    -- u from the eye's plane: gone .. full
M.CAP = 0.17           -- a sprite's half size at most this share of the picture's height
M.MAX = 700            -- sprites a frame
M.stats = { frames = 0, quads = 0, draws = 0, capped = 0, near = 0, live = 0, err = nil }

local sin, cos, sqrt, floor, min, max, abs, exp = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.exp

-- cells of the picture (row by row, from 0)
M.CELL = { puff1 = 0, puff2 = 1, puff3 = 2, smoke = 3, chip1 = 4, chip2 = 5, chip3 = 6, grit = 7, glow = 8, spark = 9, drop = 10, ring = 11, crown = 12,
  leaf = 13, crystal = 14, flame1 = 15, flame2 = 16, gust = 17, streak = 18, pellet = 19, star = 20, bubble = 21, ripple = 22, shock = 23 }
local C = M.CELL

-- a LOOK: cells (one per particle), k size, s0 -> s1 growth over its life, a alpha, add 0 covering .. 1 light, wear (how far the
-- alpha is worn away by the end), fi / fo share of the life fading in / out, spin (rad/s), along = lies along its flight
-- (length factor), flat = lies on the ground, pull = depth test this many half sizes nearer the eye, own = 0..1 of the
-- particle's own colour (the rest white), lit = takes the place's light
M.LOOK = {
  dust = { cells = { C.puff1, C.puff2, C.puff3 }, k = 1.25, s0 = 0.7, s1 = 2.1, a = 0.62, wear = 0.8, fi = 0.06, fo = 0.45, spin = 0.5, pull = 1, lit = true },
  smoke = { cells = { C.smoke, C.puff1, C.puff3 }, k = 1.35, s0 = 0.85, s1 = 1.25, a = 0.85, wear = 0.85, fi = 0.05, fo = 0.5, spin = 0.35, pull = 1, lit = true },
  chip = { cells = { C.chip1, C.grit, C.chip2, C.chip3, C.grit }, k = 0.74, s0 = 1, s1 = 1, a = 1, fo = 0.22, spin = 9, pull = 0.6, lit = true, stone = true, gain = 1.3 },
  fire = { cells = { C.flame1, C.flame2 }, k = 1.6, s0 = 0.8, s1 = 0.65, a = 0.72, add = 0.55, wear = 0.8, fi = 0.12, fo = 0.45, own = 0.8, sway = 0.25, gain = 1.12 },
  water = { cells = { C.drop }, k = 0.78, s0 = 1, s1 = 0.8, a = 1, add = 0.35, fo = 0.2, along = 1.25, own = 0.6, lit = true, lands = "crown" },
  spark = { cells = { C.spark }, k = 1.35, s0 = 1, s1 = 0.35, a = 1, add = 1, fo = 0.5, along = 1.05, thin = 0.7, own = 0.8 },
  steam = { cells = { C.puff1, C.smoke, C.puff2, C.puff3 }, k = 1.15, s0 = 0.8, s1 = 1.35, a = 0.42, wear = 0.8, fi = 0.18, fo = 0.6, spin = 0.25, pull = 1, lit = true },
  ember = { cells = { C.glow, C.star, C.glow }, k = 1.15, s0 = 1, s1 = 0.45, a = 1, add = 1, fi = 0.08, fo = 0.5 },
  hail = { cells = { C.pellet }, k = 1, s0 = 1, s1 = 0.55, a = 1, fo = 0.4, pull = 0.5, lit = true },
  spray = { cells = { C.puff1, C.puff2, C.puff3 }, k = 1, s0 = 0.6, s1 = 1.5, a = 0.10, fi = 0.35, fo = 0.6, pull = 1, lit = true },
  leaf = { cells = { C.leaf }, k = 0.95, s0 = 1, s1 = 1, a = 1, fo = 0.25, spin = 2.6, flutter = 5, lit = true },
  frost = { cells = { C.crystal, C.puff2, C.crystal, C.star }, k = 0.72, s0 = 0.8, s1 = 1.3, a = 0.7, add = 0.12, wear = 0.2, fi = 0.1, fo = 0.5, spin = 1.2, pull = 1 },
  psy = { cells = { C.glow, C.star, C.glow, C.star, C.ring }, k = 0.95, s0 = 0.5, s1 = 1.5, a = 0.34, add = 0.7, fi = 0.1, fo = 0.7, spin = 0.8 },
  ghost = { cells = { C.smoke, C.puff2 }, k = 1.4, s0 = 0.6, s1 = 1.7, a = 0.6, add = 0.35, wear = 0.9, fi = 0.2, fo = 0.5, spin = 0.8, pull = 1 },
  gust = { cells = { C.gust, C.gust, C.puff3 }, k = 1.7, s0 = 0.7, s1 = 1.6, a = 0.5, wear = 0.5, fi = 0.15, fo = 0.5, along = 1.3, pull = 1, lit = true, side = true },
  acid = { cells = { C.bubble, C.bubble, C.puff1 }, k = 0.9, s0 = 0.6, s1 = 1.2, a = 0.8, add = 0.1, wear = 0.2, fi = 0.1, fo = 0.15, pull = 1 },
  silk = { cells = { C.streak }, k = 1.6, s0 = 1, s1 = 1.3, a = 0.85, fo = 0.5, along = 2.2, thin = 0.4, lit = true },
  shadow = { cells = { C.smoke, C.puff1, C.puff3 }, k = 1.35, s0 = 0.6, s1 = 1.7, a = 0.85, wear = 0.9, fi = 0.12, fo = 0.5, spin = -0.7, pull = 1 },
  dragon = { cells = { C.smoke, C.glow, C.puff2, C.star }, k = 1.15, s0 = 0.5, s1 = 1.35, a = 0.42, add = 0.4, wear = 0.9, fi = 0.12, fo = 0.5, spin = 1.6, pull = 1 },
  mote = { cells = { C.glow, C.star }, k = 1, s0 = 1, s1 = 0.5, a = 0.9, add = 1, fi = 0.15, fo = 0.6 },
  shock = { cells = { C.shock }, k = 1, s0 = 0.35, s1 = 1.5, a = 0.5, wear = 0.8, fi = 0.02, fo = 0.7, flat = true, pull = 0.15, lit = true },
  ring = { cells = { C.ring }, k = 1, s0 = 0.2, s1 = 1.4, a = 0.5, add = 0.9, fi = 0.05, fo = 0.8, flat = true, pull = 0.05 },
  ripple = { cells = { C.ripple }, k = 1, s0 = 1, s1 = 1, a = 0.7, add = 0.25, fo = 0.85, flat = true, pull = 0.05, lit = true },
  crown = { cells = { C.crown }, k = 1, s0 = 0.55, s1 = 1.25, a = 0.85, add = 0.2, fi = 0.05, fo = 0.6, pull = 0.5, lit = true, foot = true },
  -- cpfxp2: a flash of a spark, a line of light from A to B (an electric arc's piece), a flame that stands on its spot, a fire's light
  blink = { cells = { C.star }, k = 1.5, s0 = 1, s1 = 0.6, a = 1, add = 1, fo = 0.6 }, -- cpfxp2
  seg = { cells = { C.spark }, k = 1, s0 = 1, s1 = 1, a = 1, add = 1, seg = true }, -- cpfxp2
  flame = { cells = { C.flame1, C.flame2 }, k = 1, s0 = 1, s1 = 0.45, a = 0.9, add = 0.6, wear = 0.75, fi = 0.18, fo = 0.5, own = 0.8, sway = 0.2, gain = 1.12 }, -- cpfxp2
  glow = { cells = { C.glow }, k = 1, s0 = 1, s1 = 1, a = 1, add = 1 }, -- cpfxp2
  ball = { cells = { C.pellet }, k = 1, s0 = 1, s1 = 1, a = 1, foot = true, lit = true }, -- cpfxp3: a thrown ball's two halves
  mist = { cells = { C.puff1, C.puff2, C.puff3 }, k = 1.3, s0 = 0.7, s1 = 1.5, a = 0.5, add = 0.4, wear = 0.6, fi = 0.2, fo = 0.6, spin = 0.25, pull = 1, lit = true, gain = 1.4 }, -- cpfxp3: a fall's spray (steam was grey)
  -- cpfxp3: a rocket's launch cloud, a film scene's dust / steam (their callers' own growth and fade)
  billow = { cells = { C.puff1, C.smoke, C.puff3 }, k = 1.15, s0 = 1, s1 = 1.1, a = 0.95, wear = 0.75, fi = 0.06, fo = 0.6, spin = 0.22, pull = 1, lit = true }, -- cpfxp3
  cine = { cells = { C.puff1, C.smoke, C.puff2, C.puff3 }, k = 1.3, s0 = 1, s1 = 1, a = 1, wear = 0.85, spin = 0.3, pull = 1, lit = true }, -- cpfxp3
  bubble = { cells = { C.bubble }, k = 1.1, s0 = 1, s1 = 1, a = 1, add = 0.75, fi = 0.06, fo = 0.12, foot = true }, -- cpfxp2 (foot: never turned, its light stays at the top left)
}
-- the type puzzles' kinds that share a look; a stone kind also raises dust (every third one)
M.KIND = { dirt = "stone", rock = "stone", impact = "stone", metal = "spark" }

-- ---- the GPU side ------------------------------------------------------------------------------------------------------
M.SHADER = [[
varying vec4 vC;      // colour, alpha
varying vec2 vK;      // add, wear
#ifdef VERTEX
attribute vec3 VFx;   // pull (u toward the eye), add, wear
uniform highp mat4 viewProj;
uniform highp vec3 toEye; // the view's back vector
uniform highp float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    highp vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    highp vec4 q = viewProj * vec4(vertex_position.xyz + toEye * VFx.x, 1.0);
    if (q.w > 1.0) p.z = q.z / q.w * p.w;
    p.y *= flipY;
    vC = VertexColor;
    vK = VFx.yz;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv);
    float a = c.a * mix(1.0, smoothstep(vK.y * 0.8, vK.y * 0.8 + 0.25, c.a), min(1.0, vK.y * 4.0)) * vC.a; // worn from the thin parts in
    if (a < 0.004) discard;
    return vec4(c.rgb * vC.rgb * a, a * (1.0 - vK.x));
}
#endif
]]
local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VFx", "float", 3 } }
local gpu, dead
M.PMAX = 1400 -- cpfxp3: sprites a M.paint (a film scene's pool)
local function newMesh(g, img, count) -- cpfxp3 (was inside M.kit)
    local map = {}
    for q = 0, count - 1 do local o, i = q * 4, q * 6; map[i + 1], map[i + 2], map[i + 3], map[i + 4], map[i + 5], map[i + 6] = o + 1, o + 2, o + 3, o + 1, o + 3, o + 4 end
    local mesh = g.newMesh(FORMAT, count * 4, "triangles", "stream") -- cpfxp3 (was M.MAX)
    mesh:setVertexMap(map); mesh:setTexture(img)
    return mesh
end
function M.kit()
  if gpu or dead then return gpu end
  local ok, r = pcall(function()
    local g = love.graphics
    local img = g.newImage(M.FILE, { mipmaps = true })
    img:setFilter("linear", "linear")
    local mesh = newMesh(g, img, M.MAX) -- cpfxp3
    return { sh = g.newShader(M.SHADER), mesh = mesh, img = img }
  end)
  if ok then gpu = r else dead = true; M.stats.err = tostring(r) end -- (no kit: the callers keep their old look)
  return gpu
end
function M.on() return not M.OFF and love and love.graphics and M.kit() ~= nil end

-- ---- the lists -----------------------------------------------------------------------------------------------------------
-- own particles (pooled): { x, y, z, vx, vy, vz, g, drag, s, look, r, g_, b, life, l0, id }
local own, free, nOwn = {}, {}, 0
local serial = 0
function M.id() serial = serial + 1; return serial end
function M.add(look, x, y, z, s, life, r, g, b, vx, vy, vz, grav, drag, floorY)
  if nOwn >= 260 then return end
  local p = free[#free]; if p then free[#free] = nil else p = {} end
  nOwn = nOwn + 1; own[nOwn] = p
  p.look, p.x, p.y, p.z, p.s, p.life, p.l0, p.r, p.g, p.b = look, x, y, z, s, life, life, r or 1, g or 1, b or 1
  p.vx, p.vy, p.vz, p.grav, p.drag, p.floor, p.id = vx or 0, vy or 0, vz or 0, grav or 0, drag or 0, floorY, M.id()
  return p
end
function M.clear() for i = nOwn, 1, -1 do free[#free + 1] = own[i]; own[i] = nil end; nOwn = 0 end
function M.live() return nOwn end

function M.tick(dt)
  local i = 1
  while i <= nOwn do
    local p = own[i]
    p.life = p.life - dt
    if p.life <= 0 then
      own[i] = own[nOwn]; own[nOwn] = nil; nOwn = nOwn - 1; free[#free + 1] = p
    else
      local d = p.drag > 0 and max(0, 1 - p.drag * dt) or 1
      p.vx, p.vz, p.vy = p.vx * d, p.vz * d, p.vy * d - p.grav * dt
      p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
      if p.floor and p.y < p.floor then p.y, p.vy, p.vx, p.vz = p.floor, 0, p.vx * 0.5, p.vz * 0.5 end
      i = i + 1
    end
  end
  M.stats.live = nOwn
end

-- one-frame sprites asked for by a caller that keeps its own particles (pooled): drawn at the end of this 3D pass
local Q, nQ = {}, 0
function M.sprite(look, x, y, z, s, u, r, g, b, a, id, vx, vy, vz, age) -- cpfxp2: age (s) = its turning / swaying clock
  if nQ >= M.MAX then return end
  nQ = nQ + 1
  local e = Q[nQ]; if not e then e = {}; Q[nQ] = e end
  e.look, e.x, e.y, e.z, e.s, e.u, e.r, e.g, e.b, e.a, e.id, e.vx, e.vy, e.vz = look, x, y, z, s, u, r, g, b, a or 1, id or 0, vx or 0, vy or 0, vz or 0
  e.age = age or u -- cpfxp2
end

-- cpfxp2: THE OLD LISTS of the outpost (machines, summoning) and the enemy camps: { x, y, z, vx, vy, vz, t, life, col, size, add, kind?,
-- grow?, faint?, g? } with their own physics; each was a soft dot with a draw call of its own. lookOf reads what it is meant to be
-- from its colour and motion, once per particle.
M.NONE = {} -- (an empty list for a caller's old loop)
function M.lookOf(e)
  local c = e.col or { 1, 1, 1 }
  local r, g, b = c[1], c[2], c[3]
  local thrown = e.kind == "chip" or e.g
  if e.add then
    if thrown then return (b > r and b > 0.9 and g > r and g < 0.85) and "water" or "spark" end
    if (e.life or 1) <= 0.25 then return "blink" end
    if (e.size or 3) >= 2 and r > 0.9 and b < 0.36 and g > 0.4 then return "fire" end
    return "mote"
  end
  if g > r * 1.15 and g > b * 1.15 then return "leaf" end
  if thrown then return "chip" end
  if max(r, g, b) - min(r, g, b) < 0.1 and r < 0.5 then return "smoke" end
  if b >= r then return "steam" end
  return "dust"
end
function M.list(fx)
  for i = 1, #fx do
    local e = fx[i]
    if e.col and e.x and e.kind ~= "text" and e.t < e.life then
      local k = e.fxLook
      if not k then k = M.lookOf(e); e.fxLook, e.fxId = k, M.id() end
      local c = e.col
      local soft = k == "dust" or k == "steam" -- (thin enough to see Wes through it, and paler than the ground)
      local w = soft and 0.12 or 0
      M.sprite(k, e.x, e.y, e.z, (e.size or 3) * (soft and 0.62 or e.add and 1 or 0.85), e.t / e.life, min(1, c[1] + w), min(1, c[2] + w), min(1, c[3] + w), (e.faint and min(1, e.faint * 2) or 1) * (soft and 0.7 or 1), e.fxId, e.vx, e.vy, e.vz, e.t)
    end
  end
end
-- an electric arc: jagged points -> a wide soft light and a white core, inside the picture (it was drawn over everything)
function M.arc(pts, col, k)
  for i = 1, #pts - 1 do
    local p, q = pts[i], pts[i + 1]
    local x, y, z = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2, (p[3] + q[3]) / 2
    local dx, dy, dz = (q[1] - p[1]) / 2, (q[2] - p[2]) / 2, (q[3] - p[3]) / 2
    M.sprite("seg", x, y, z, 3.2, 0.3, col[1], col[2], col[3], 0.6 * k, i, dx, dy, dz)
    M.sprite("seg", x, y, z, 1, 0.3, 1, 1, 1, k, i + 0.5, dx, dy, dz)
  end
end
-- a campfire at its foot: tongues that rise and tear off, the light on the ground, a few sparks, a thread of smoke (all from the
-- clock: nothing kept, nothing made per frame)
local function frac(v) return v - floor(v) end -- cpfxp2
function M.campfire(x, y, z, t, s)
  local fl = 0.86 + 0.09 * sin(t * 11.3) + 0.05 * sin(t * 23.7 + 1)
  M.sprite("glow", x, y + 5 * s, z, 15 * s, 0.5, 1, 0.5, 0.16, 0.34 * fl, 1)
  M.sprite("glow", x, y + 3 * s, z, 5.5 * s, 0.5, 1, 0.78, 0.4, 0.5 * fl, 2)
  for i = 1, 4 do -- (round the body of flame the model has: fx/FlameFx)
    local c = t * (1.25 + 0.12 * (i % 3)) + i / 4
    local n = floor(c); local u = c - n
    local h = frac(sin((n + i * 7.3) * 12.9898) * 43758.5453)
    local a = (h + i / 6) * 6.2832
    local r = (1.9 - 1.5 * u) * s
    M.sprite("flame", x + cos(a) * r, y + (2.6 + 5.6 * u) * s, z + sin(a) * r, (3.1 + 1.5 * h) * s, u, 1, 0.62 + 0.2 * h, 0.24, 1, n * 6 + i, 0, 0, 0, t)
  end
  for i = 1, 5 do
    local c = t * (0.62 + 0.09 * i) + i * 0.37
    local n = floor(c); local u = c - n
    local h = frac(sin((n + i * 3.1) * 78.233) * 24634.6345)
    local a = h * 6.2832
    M.sprite("spark", x + (cos(a) * 5 * u + sin(t * 3 + i) * 1.2) * s, y + (5 + (20 + 14 * h) * u) * s, z + sin(a) * 5 * u * s, 0.42 * s, u, 1, 0.66, 0.26, 1, n * 5 + i + 0.3, cos(a) * 6, 22, sin(a) * 6)
  end
  for i = 1, 4 do
    local c = t * 0.3 + i / 4
    local n = floor(c); local u = c - n
    local h = frac(sin((n + i * 5.7) * 12.9898) * 43758.5453)
    M.sprite("smoke", x + (7 * u + (h - 0.5) * 3) * s, y + (11 + 34 * u) * s, z + (h - 0.5) * 5 * u * s, (2.8 + 4.6 * u) * s, 0.12 + 0.88 * u, 0.44, 0.42, 0.4, 0.42 * (1 - u), n * 4 + i + 0.7, 0, 0, 0, u * 3)
  end
end

-- ---- one sprite -> four corners --------------------------------------------------------------------------------------------
local V, n = {}, 0
local most = M.MAX -- cpfxp3: the mesh's own limit (M.paint's is larger)
local vp1, vw                       -- this frame's view-projection / view
local rx, ry, rz, ux, uy, uz        -- camera right / up
local bx, by, bz                    -- toward the eye
local ex, ey, ez                    -- the eye
local focal, bright = 1, 1
local function corner(i, x, y, z, u, v, r, g, b, a, pull, add, wear)
  local p = V[i]; if not p then p = {}; V[i] = p end
  p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11], p[12] = x, y, z, u, v, r, g, b, a, pull, add, wear
end
local function frac(v) return v - floor(v) end

-- s = half size at rest, u = 0..1 of its life; capK widens the size cap for a soft light (FLASH's glow)
function M.emit(look, x, y, z, s, u, cr, cg, cb, ca, id, vx, vy, vz, age, still, capK)
  local L = M.LOOK[look] or M.LOOK.dust
  if n >= most or u >= 1 then return end -- cpfxp3 (was M.MAX)
  local w = vp1[13] * x + vp1[14] * y + vp1[15] * z + vp1[16]
  local N0, N1 = M.NEAR[1], M.NEAR[2]
  if w <= N0 then M.stats.near = M.stats.near + 1; return end
  local h1, h2 = frac(sin(id * 12.9898) * 43758.5453), frac(sin(id * 78.233) * 24634.6345)
  local ease = 1 - (1 - u) * (1 - u)
  local size = s * L.k * (L.s0 + (L.s1 - L.s0) * ease) * (0.85 + 0.3 * h1)
  local lim = M.CAP * (capK or (L.flat and 3) or 1) * 2 * w / focal -- (a ring on the floor is seen edge on: wider)
  if size > lim then size = lim; M.stats.capped = M.stats.capped + 1 end
  local a = L.a * ca
  if L.fi and u < L.fi then a = a * u / L.fi end
  if L.fo and u > 1 - L.fo then a = a * (1 - u) / L.fo end
  if w < N1 then a = a * (w - N0) / (N1 - N0) end
  if a < 0.008 then return end
  local add = L.add or 0
  local k = L.own or 1
  cr, cg, cb = 1 + (cr - 1) * k, 1 + (cg - 1) * k, 1 + (cb - 1) * k
  local gain = (L.gain or 1) * (L.lit and bright or 1)
  if gain ~= 1 then cr, cg, cb = min(1, cr * gain), min(1, cg * gain), min(1, cb * gain) end
  local cell = L.cells[1 + floor(h2 * #L.cells) % #L.cells]
  local u0, v0 = (cell % 8) / 8, floor(cell / 8) / 3
  local u1, v1 = u0 + 0.125, v0 + 1 / 3
  -- the two half axes A (across) and B (up the picture)
  local ax, ay, az, bx2, by2, bz2
  if L.seg then -- cpfxp2: v = half the way from A to B
    local px, py, pz = x - ex, y - ey, z - ez
    local cx, cy, cz = vy * pz - vz * py, vz * px - vx * pz, vx * py - vy * px
    local cl = max(1e-4, sqrt(cx * cx + cy * cy + cz * cz))
    ax, ay, az, bx2, by2, bz2 = cx / cl * size, cy / cl * size, cz / cl * size, vx * 1.12, vy * 1.12, vz * 1.12
  elseif L.flat then
    local r = h1 * 6.2832
    local c, q = cos(r) * size, sin(r) * size
    ax, ay, az, bx2, by2, bz2 = c, 0, q, -q, 0, c
  else
    local vl = sqrt(vx * vx + vy * vy + vz * vz)
    if L.along and vl > 2 then
      local len = size * L.along * (0.8 + min(1.4, vl / 60) * 0.5)
      local wd = size * (L.thin or 0.8)
      local dx, dy, dz = vx / vl, vy / vl, vz / vl
      local px, py, pz = x - ex, y - ey, z - ez
      local cx, cy, cz = dy * pz - dz * py, dz * px - dx * pz, dx * py - dy * px
      local cl = sqrt(cx * cx + cy * cy + cz * cz)
      if cl < 1e-4 then cx, cy, cz, cl = rx, ry, rz, 1 end
      cx, cy, cz = cx / cl * wd, cy / cl * wd, cz / cl * wd
      if L.side then ax, ay, az, bx2, by2, bz2 = dx * len, dy * len, dz * len, cx, cy, cz -- (the picture lies along the flight)
      else ax, ay, az, bx2, by2, bz2 = cx, cy, cz, -dx * len, -dy * len, -dz * len end    -- (its foot leads: a drop's round end)
      if L.side and by2 < 0 then bx2, by2, bz2 = -bx2, -by2, -bz2 end
      if look == "spark" or look == "silk" then bx2, by2, bz2 = -bx2, -by2, -bz2 end
    else
      local r
      if L.sway then r = sin(age * 9 + h1 * 6.28) * L.sway
      elseif L.foot then r = 0
      elseif L.stone then r = h1 * 6.2832 + (still and 0 or age * L.spin * (h2 - 0.5) * 2)
      else r = h1 * 6.2832 + age * (L.spin or 0) * (h2 > 0.5 and 1 or -1) end
      local c, q = cos(r), sin(r)
      local sx = size
      if L.flutter then sx = size * (0.25 + 0.75 * abs(cos(age * L.flutter + h2 * 6.28))) end
      ax, ay, az = (rx * c + ux * q) * sx, (ry * c + uy * q) * sx, (rz * c + uz * q) * sx
      bx2, by2, bz2 = (ux * c - rx * q) * size, (uy * c - ry * q) * size, (uz * c - rz * q) * size
      if L.foot then x, y, z = x + bx2 * 0.9, y + by2 * 0.9, z + bz2 * 0.9 end
    end
  end
  local pull, wear = (L.pull or 0) * size, (L.wear or 0) * u * u
  local o = n * 4
  n = n + 1
  corner(o + 1, x - ax - bx2, y - ay - by2, z - az - bz2, u0, v1, cr, cg, cb, a, pull, add, wear)
  corner(o + 2, x + ax - bx2, y + ay - by2, z + az - bz2, u1, v1, cr, cg, cb, a, pull, add, wear)
  corner(o + 3, x + ax + bx2, y + ay + by2, z + az + bz2, u1, v0, cr, cg, cb, a, pull, add, wear)
  corner(o + 4, x - ax + bx2, y - ay + by2, z - az + bz2, u0, v0, cr, cg, cb, a, pull, add, wear)
end

-- hm/HmAnim's list: { x, y, z, vx, vy, vz, s, c, life, dust?, smoke?, look? } (its own physics)
function M.parts(a, floorY)
  for _, p in ipairs(a.parts) do
    if p.life > 0 then
      if not p.id then
        p.id, p.l0 = M.id(), p.life
        local k = p.look and (M.KIND[p.look] or p.look) or (p.smoke and "smoke") or (p.dust and "dust") or "chip"
        if k == "stone" then k = (p.id % 5 == 0) and "dust" or "chip" end
        p.kindFx = k
      end
      local low = p.y <= floorY + 0.05 and p.vy == 0
      if p.kindFx == "water" and low then -- a drop that lands: a little crown, once
        p.life = 0
        M.add("crown", p.x, floorY + 0.2, p.z, p.s * 0.9, 0.24, p.c[1], p.c[2], p.c[3])
      else
        M.emit(p.kindFx, p.x, low and p.y + p.s * 0.25 or p.y, p.z, p.s * (p.kindFx == "smoke" and 0.85 or 1), 1 - p.life / p.l0, p.c[1], p.c[2], p.c[3], 1, p.id, p.vx, p.vy, p.vz, p.l0 - p.life, low)
      end
    end
  end
end

-- FLASH: a warm bloom round the POKeMON, a ring of light running out over the floor, motes rising - bright, never a white screen
function M.pulse(at, t, len)
  local u = t / len
  if u >= 1 or u < 0 then return end
  local inK = min(1, t / 0.14); inK = inK * inK * (3 - 2 * inK)
  local k = inK * (1 - u) * sqrt(1 - u)
  local x, y, z = at[1], at[2] + 14, at[3]
  M.emit("mote", x, y, z, 46 + 34 * u, 0.3, 1, 0.93, 0.74, 0.62 * k, 2, 0, 0, 0, t, true, 3)
  M.emit("mote", x, y, z, 19, 0.3, 1, 0.98, 0.9, 0.9 * k, 2, 0, 0, 0, t, true, 1.6)
  M.emit("ring", x, at[2] + 0.8, z, 50, min(0.98, u * 1.1), 1, 0.93, 0.75, 0.9, 3, 0, 0, 0, t, true, 6)
end

-- the light of the place on dust and stone (1 in a disc room: the disc's own rooms are painted, not lit by a clock)
function M.lightOf(owner)
  local l
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  if RP and RP.state and RP.state.f == owner then l = RP.state.light end
  if not l then local G = package.loaded["src.colosseum.plus.hm.HmGround"]; if G and G.state and G.state.f == owner then l = G.state.light end end
  local amb = l and l.lights and l.lights.amb
  if not amb then return 1 end
  local low = l.low
  return max(0.3, min(1, 0.22 + (amb[1] + amb[2] + amb[3]) / 3 * 0.75 + (low and (low[1] + low[2] + low[3]) / 3 or 0.6) * 0.35))
end

-- THE NEAR GUARD for the other effects' camera-facing glows (the LEAGUE PLAZA's "yellow flash", FlameFx, was one): the share of a
-- sprite of half size s at a point that is still drawn - full from ~1.3 sizes away, gone where it would cover the picture. The
-- view is the last 3D pass's (one frame old: nothing at these distances).
local v9, v10, v11, v12
function M.nearK(x, y, z, s)
  if not v9 or M.OFF then return 1 end
  local d = -(v9 * x + v10 * y + v11 * z + v12)
  local d0, d1 = 8 + s * 0.35, 26 + s * 1.3
  if d >= d1 then return 1 elseif d <= d0 then return 0 end
  local t = (d - d0) / (d1 - d0)
  return t * t * (3 - 2 * t)
end

-- ---- the draw (inside the 3D pass, before the post chain) --------------------------------------------------------------------
function M.flush(owner, vp, view)
  if view then v9, v10, v11, v12 = view[9], view[10], view[11], view[12] end
  local A = package.loaded["src.colosseum.plus.hm.HmAnim"]
  local J = package.loaded["src.colosseum.plus.jump.WesJump"]
  local a = A and A.cur
  if a and a.f ~= owner then a = nil end
  local room = owner and owner.rec
  if room ~= M._room then M._room = room; M.clear() end -- (nothing carried into the next room)
  local jp = J and J.parts
  do -- cpfxp2: fishing in a disc room, the bubbles under water
    local FI, UW = package.loaded["src.colosseum.plus.fishing.Fishing"], package.loaded["src.colosseum.plus.hm.HmUnderwater"]
    if FI and FI.cur and vp and view and love.graphics.getCanvas() and M.on() then FI.disc3d(owner, vp, view) end
    if UW and UW.isUnder(owner) and M.on() then UW.bubbles3d(owner, M) end
  end
  if not a and nOwn == 0 and nQ == 0 and not (jp and #jp > 0) then return end
  if not (vp and view) or not M.on() then nQ = 0; return end
  n = 0
  vp1, vw = vp, view
  rx, ry, rz, ux, uy, uz, bx, by, bz = view[1], view[2], view[3], view[5], view[6], view[7], view[9], view[10], view[11]
  local tx, ty, tz = view[4], view[8], view[12]
  ex, ey, ez = -(rx * tx + ux * ty + bx * tz), -(ry * tx + uy * ty + by * tz), -(rz * tx + uz * ty + bz * tz)
  focal = max(0.2, sqrt(vp[5] * vp[5] + vp[6] * vp[6] + vp[7] * vp[7]))
  bright = M.lightOf(owner)
  if a then
    M.parts(a, a.at and a.at[2] or 0)
    if a.pulse and a.t >= A.HIT_AT then M.pulse(a.at, a.t - A.HIT_AT, A.DURATION + 0.4 - A.HIT_AT) end
    a.drawn3d = true
  end
  if jp then
    local d = J.DUST
    local r, g, b = d and d[1] or 0.84, d and d[2] or 0.76, d and d[3] or 0.62
    for _, q in ipairs(jp) do
      if not q.id then q.id = M.id() end
      M.emit("dust", q.x, q.y + q.size * 0.5, q.z, q.size * 1.25, q.age / q.life, r, g, b, 1, q.id, q.vx, q.vy, q.vz, q.age)
    end
    M.jumpFrame = true
  end
  for i = 1, nOwn do local p = own[i]; M.emit(p.look, p.x, p.y, p.z, p.s, 1 - p.life / p.l0, p.r, p.g, p.b, 1, p.id, p.vx, p.vy, p.vz, p.l0 - p.life) end
  for i = 1, nQ do local e = Q[i]; M.emit(e.look, e.x, e.y, e.z, e.s, e.u, e.r, e.g, e.b, e.a, e.id, e.vx, e.vy, e.vz, e.age) end -- cpfxp2: (e.age, was e.u)
  nQ = 0
  M.stats.frames, M.stats.quads = M.stats.frames + 1, n
  if n == 0 then return end
  local g = love.graphics
  gpu.mesh:setVertices(V, 1, n * 4)
  gpu.mesh:setDrawRange(1, n * 6)
  g.push("all")
  g.setShader(gpu.sh)
  gpu.sh:send("viewProj", vp)
  M._eye = M._eye or {}; M._eye[1], M._eye[2], M._eye[3] = bx, by, bz
  gpu.sh:send("toEye", M._eye)
  gpu.sh:send("flipY", g.getCanvas() and -1 or 1)
  g.setDepthMode("lequal", false)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.draw(gpu.mesh)
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

-- cpfxp3: sprites that must lie UNDER something the same pass still draws (a launch's smoke under its fire), or in a picture that is not
-- the field's (a film scene): fn(arg) calls M.emit, all of it is drawn at once, here and now. view = nil: right / up / eye are given.
local FR = {} -- cpfxp3
function M.paint(vp, view, light, fn, arg, r, u, eye) -- cpfxp3
  if not M.on() then return false end
  if not gpu.mesh2 then gpu.mesh2 = newMesh(love.graphics, gpu.img, M.PMAX) end
  vp1, vw = vp, view
  if view then
    rx, ry, rz, ux, uy, uz, bx, by, bz = view[1], view[2], view[3], view[5], view[6], view[7], view[9], view[10], view[11]
    local tx, ty, tz = view[4], view[8], view[12]
    ex, ey, ez = -(rx * tx + ux * ty + bx * tz), -(ry * tx + uy * ty + by * tz), -(rz * tx + uz * ty + bz * tz)
  else
    rx, ry, rz, ux, uy, uz = r[1], r[2], r[3], u[1], u[2], u[3]
    bx, by, bz = ry * uz - rz * uy, rz * ux - rx * uz, rx * uy - ry * ux
    ex, ey, ez = eye[1], eye[2], eye[3]
  end
  focal = max(0.2, sqrt(vp[5] * vp[5] + vp[6] * vp[6] + vp[7] * vp[7]))
  bright, n, most = light or 1, 0, M.PMAX -- (light = a number)
  local ok, e = pcall(fn, arg)
  most = M.MAX
  if not ok then M.stats.err = tostring(e) end
  if n > 0 then
    local g = love.graphics
    gpu.mesh2:setVertices(V, 1, n * 4)
    gpu.mesh2:setDrawRange(1, n * 6)
    g.push("all")
    g.setShader(gpu.sh)
    gpu.sh:send("viewProj", vp)
    FR[1], FR[2], FR[3] = bx, by, bz
    gpu.sh:send("toEye", FR)
    gpu.sh:send("flipY", g.getCanvas() and -1 or 1)
    g.setDepthMode("lequal", false)
    g.setMeshCullMode("none")
    g.setBlendMode("alpha", "premultiplied")
    g.setColor(1, 1, 1, 1)
    g.draw(gpu.mesh2)
    g.pop()
    M.stats.painted = n
  end
  n = 0
  return true
end
-- cpfxp3: a film scene's pool (plus/intro/CpiGfx: { pos, vel, life, age, size, grow, col, add, stretch, fadeIn }): dust and steam that break
-- up, sparks drawn out along their flight, embers - they were round white balls. pool.field = { r, g, b }: the light on the dust.
local function poolSprites(pool) -- cpfxp3
  local list, l = pool.list, pool.field
  local lr, lg, lb = l[1], l[2], l[3]
  for pass = 1, 2 do
    for i = 1, #list do
      local p = list[i]
      if (p.add and 2 or 1) == pass then
        local k, q, v, c = p.age / p.life, p.pos, p.vel, p.col
        local a = (c[4] or 1) * (p.fadeIn and min(1, p.age / p.fadeIn) or 1)
        if not p.fxId then p.fxId = M.id() end
        if p.stretch then M.emit("spark", q[1], q[2], q[3], p.size * 1.5, k, c[1], c[2], c[3], a, p.fxId, v[1], v[2], v[3], p.age, nil, 2)
        elseif p.add then M.emit("ember", q[1], q[2], q[3], p.size * 1.7, k, c[1], c[2], c[3], a, p.fxId, 0, 0, 0, p.age, nil, 2)
        else M.emit("cine", q[1], q[2], q[3], p.size * (1 + (p.grow or 0) * k), k, c[1] * lr, c[2] * lg, c[3] * lb, min(1, a * 1.9) * (1 - k * k), p.fxId, 0, 0, 0, p.age, nil, 1.7) end
      end
    end
  end
end
function M.pool(pool, vp, r, u, eye) return M.paint(vp, nil, 1, poolSprites, pool, r, u, eye) end -- cpfxp3

function M.install()
  if M._installed then return end
  M._installed = true
  local Gx = require("src.colosseum.render.gfx.Gfx")
  local oFinish = Gx.finish
  Gx.finish = function(owner, vp, view, ...)
    if not M.OFF then
      local ok, e = pcall(M.flush, owner, vp, view)
      if not ok then M.stats.err = tostring(e); nQ = 0 end
    end
    return oFinish(owner, vp, view, ...)
  end
end

return M
