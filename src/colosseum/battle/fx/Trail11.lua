-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DRAIN MOVES' RAINBOW BEAM (move fx round 11): GPT1 particle TRAILS (program opcode 0xE8 / kind bit 0x100000)
-- and direction-aligned particles (0xE6 / kind 0x200000), and the TORNADO shape's orbit kept in the particle's
-- velocity slots - all FROM CODE (start.dol, USA).
--
-- 1. The tornado's orbit IS the velocity (0x8017424C shape 2 -> 0x801723C4): a shape-2 particle keeps its angle,
--    its scale and its height in the velocity slots +0x2C / +0x30 / +0x34; each frame height += the generator's
--    speed (+0x54), angle += its spin (+0x38), r = (height x tan|angle| + |radius|) x scale. The program's set /
--    add velocity opcodes 0x90 / 0x98 (0x8016F9FC / 0x8016FA84: on a tornado particle - kind bit 4 - the values go
--    in raw, not turned by the generator) therefore move the particle ALONG the tornado: GIGA DRAIN's damage
--    generator 5 (speed 0) adds (0.019, 0.001, 0.8) every frame for 112 frames - the particles climb 0.8 a frame
--    up the generator's axis (the target's facing: toward the user), widening with tan 20 degrees, each dropping
--    sparkles (0xF1 children) on its way: the rainbow beam from the target to the user (Dolphin fx5 movie f3
--    q0035). Ps35 kept the orbit in a table of its own and let those opcodes change an unused velocity: the beam's
--    particles never left the target (the "white blobs at the target", fx r10).
-- 2. A TRAIL (0xE8 f: f >= 0 sets kind bit 0x100000 and the particle's +0x88 = f; f < 0 clears the bit; a new
--    particle's +0x88 = 1.0, 0x80169D84) is drawn by 0x8016BA18 -> 0x8016C150: the tail = the position minus the
--    velocity (a tornado particle: its orbit point at height - speed, angle - spin); on the screen the angle
--    theta = atan2(dx, dy) of head - tail (+-pi/2 when dy = 0; plus the particle's rotation when kind 0x200000
--    is set too; the rotation alone when only 0x200000 is set); the billboard's right / down axes are turned by
--    theta when |theta| > 0.01 (0x800A3244 about their cross product); a textured particle's down axis is
--    stretched by k = |head - tail| / size (k >= 1) - the picture runs from one step ahead of the particle to
--    its tail; vertex alpha = 255 - v x 255 x (1 - trail) (v = 0 at the head), the vertex colour = the primary
--    colour's RGB (white with the opcode 0xAD's PRIM / ENV stage); the TEV (0x8016EC1C, kind & 0x80100480):
--    0x100400 = texel x vertex colour (GXSetTevOp MODULATE), 0x100480 = mix(env, prim, texel) with its alpha x the
--    vertex alpha. Texture flips (kind 0x40000 / 0x80000) flip the texture coordinates only.
-- RECONSTRUCTED / port: drawn in the screen (the billboard's axes projected: the head's pixel size), untextured
-- trails stay GX points; the 0x100400 case's vertex colour replaces the primary alpha as the code does.

local M = {}
M.OFF = false
M.TORNADO = true
M.TRAILS = true
M.MAX_PARTICLES = 1000
M.stats = { tornado = 0, trails = 0, dirVec = 0, stretched = 0 }

local sqrt, sin, cos, atan2, pi = math.sqrt, math.sin, math.cos, math.atan2 or math.atan, math.pi

local function band(a, b) return math.floor((tonumber(a) or 0) / b) % 2 == 1 end

-- ---- 1. the tornado's orbit in the velocity slots ------------------------------------------------------------
function M.installTornado()
  local Ps = require("src.colosseum.Ps35")
  if Ps._fx11tornado then return end
  Ps._fx11tornado = true
  local probe = Ps.new({ s = "", rows = {}, first = 0, n = 0 })
  local Sys = getmetatable(probe)
  if not (Sys and Sys.emit and Sys.particle) then return end
  local oEmit = Sys.emit
  function Sys:emit(g, ...)
    if M.OFF or not M.TORNADO or not g or g.type ~= 2 then return oEmit(self, g, ...) end
    local d = g.d
    local sp = sqrt(g.vx * g.vx + g.vy * g.vy + g.vz * g.vz)
    local t = Ps.tornadoStart(g, sp, self.rand)
    t.sync = true -- fx r11: the orbit lives in the velocity slots (angle, scale, height)
    self._tor = t
    M.stats.tornado = M.stats.tornado + 1
    return self:particle(d, d.prog, g.x, g.y, g.z, t.th, t.scale, t.h, g, 4)
  end
  local oTor = Ps.tornado
  Ps.tornado = function(p, ...)
    local t = p and p.tor
    if t and t.sync then t.th, t.scale, t.h = p.vx or t.th, p.vy or t.scale, p.vz or t.h end
    local r = oTor(p, ...)
    if t and t.sync then p.vx, p.vy, p.vz = t.th, t.scale, t.h end
    return r
  end
end

-- the orbit point at (height, angle) of a tornado particle (0x801723C4's formula)
function M.orbitPoint(p, h, th)
  local t, g, d = p.tor, p.gen, p.d
  local r = (h * math.tan(math.abs(d.angle or 0)) + math.abs(d.radius or 0)) * t.scale
  local X, Y = r * cos(th), r * sin(th)
  local sa, ca, sb, cb = sin(t.a), cos(t.a), sin(t.b), cos(t.b)
  local gx, gy, gz = g and g.x or 0, g and g.y or 0, g and g.z or 0
  return gx + X * cb + h * sb, gy + Y * ca - X * sa * sb + h * sa * cb, gz - X * ca * sb - Y * sa + h * ca * cb
end

-- the tail point (the simulation's units): position - velocity, or the orbit one step back
function M.tail(p)
  if p.tor then
    local t = p.tor
    return M.orbitPoint(p, t.h - (t.speed or 0), t.th - (t.spin or 0))
  end
  return p.x - (p.vx or 0), p.y - (p.vy or 0), p.z - (p.vz or 0)
end

-- is the particle a trail / direction-aligned one (kind bits 0x100000 / 0x200000)
function M.modes(p)
  local kind = tonumber(p.kind) or 0
  local trail = p.trail
  if trail == nil and band(kind, 0x100000) then trail = 1 end
  local dir = p.dirVec
  if dir == nil then dir = band(kind, 0x200000) end
  return trail, dir and true or false
end

-- the screen angle of head - tail (0x8016BF5C: atan2(dx, dy) with dy up; +-pi/2 when dy is 0)
function M.angle(dxs, dys)
  local dy = -dys -- the view's y is up, the screen's down
  if math.abs(dy) < 1.1754944e-38 then return dxs >= 0 and pi / 2 or -pi / 2 end
  return atan2(dxs, dy)
end

-- the 4 corners of the drawn picture: centre (cx, cy), half width w, half length h, angle r, mirror / flips;
-- returns { x, y, u, v, alphaV } x 4 (v before any flip, for the vertex alpha)
function M.corners(cx, cy, w, h, r, mir, flipS, flipT)
  local cr, sr = cos(r), sin(r)
  local out = {}
  local us = (mir % 2 == 1) and 2 or 1
  local vs, vo = (mir >= 2) and 2 or 1, (mir >= 2 and mir < 4) and 1 or 0 -- xd40b18: mir 6 / 7 (XD rows' T 0..2) start at 0; 0..3 unchanged
  for i, uv in ipairs({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }) do
    local u, v = uv[1], uv[2]
    local ox, oy = w * (2 * u - 1), h * (2 * v - 1)
    local tu, tv = flipS and (1 - u) or u, flipT and (1 - v) or v
    out[i] = { cx + ox * cr - oy * sr, cy + ox * sr + oy * cr, tu * us, tv * vs + vo, v }
  end
  return out
end

local mesh = nil
local function getMesh()
  if mesh == nil then
    local ok, m = pcall(love.graphics.newMesh, 4, "fan", "stream")
    mesh = ok and m or false
  end
  return mesh or nil
end

-- the ParticleDraw1 hook: draws p as a trail / direction-aligned picture; true when drawn
-- (g = love.graphics, e = the projected entry, img = the frame's picture, mir = mirror 0..3, project / world = the
-- draw's own; penv = the PRIM / ENV stage is on)
function M.draw(g, e, p, img, mir, fs, ft, project, world, penv)
  if M.OFF or not M.TRAILS then return false end
  local trail, dir = M.modes(p)
  if trail == nil and not dir then return false end
  local m = getMesh()
  if not m then return false end
  -- the tail on the screen
  local tx, ty, tz = M.tail(p)
  local wx, wy, wz
  if world then wx, wy, wz = world({ x = tx, y = ty, z = tz }) else wx, wy, wz = tx, ty, tz end
  local hx, hy, hz
  if world then hx, hy, hz = world(p) else hx, hy, hz = p.x, p.y, p.z end
  local r = p.rot or 0
  local k = 1
  if trail ~= nil then
    local sx, sy = project(wx, wy, wz)
    if sx then r = M.angle(e.sx - sx, e.sy - sy) + (dir and (p.rot or 0) or 0) end
    local L = sqrt((hx - wx) ^ 2 + (hy - wy) ^ 2 + (hz - wz) ^ 2)
    local size = math.max(1e-6, p.size or 1)
    k = math.max(1, L / size)
    if k > 1 then M.stats.stretched = M.stats.stretched + 1 end
    M.stats.trails = M.stats.trails + 1
  else
    M.stats.dirVec = M.stats.dirVec + 1
  end
  if math.abs(r) <= 0.01 then r = 0 end
  local w, h = img:getWidth(), img:getHeight()
  if mir > 0 then
    local ws, wt = (mir % 2 == 1) and "mirroredrepeat" or "clamp", (mir >= 2) and "mirroredrepeat" or "clamp"
    pcall(img.setWrap, img, ws, wt)
  end
  local cs = M.corners(e.sx, e.sy, e.px, e.px * k, r, mir, fs < 0, ft < 0)
  -- the vertex colour: alpha from v (trail), RGB white (0xAD's stage) or the primary RGB with the prim alpha
  -- replaced (0x100400: texel x vertex colour)
  local cr, cg, cb, ca = g.getColor()
  local vr, vg, vb = 1, 1, 1
  if not penv then vr, vg, vb = cr, cg, cb; g.setColor(1, 1, 1, trail ~= nil and 1 or ca) end
  local tr = trail or 1
  for i, c in ipairs(cs) do
    local a = trail ~= nil and math.max(0, math.min(1, 1 - c[5] * (1 - tr))) or 1
    m:setVertex(i, c[1], c[2], c[3], c[4], vr, vg, vb, a)
  end
  m:setTexture(img)
  g.draw(m)
  if not penv then g.setColor(cr, cg, cb, ca) end
  if mir > 0 then pcall(img.setWrap, img, "clamp", "clamp") end
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  M.installTornado()
  -- the game allocates particles from a heap pool (0x80169B40 -> 0x80168DAC -> 0x801A6928: no count cap); GIGA
  -- DRAIN's beam keeps ~790 alive in one system, past Ps35's 600 guard (new sparkles were dropped: gaps)
  -- (LOW / phones - the graphics settings' particle density below 1 - keep the 600 guard: the simulation is not
  -- thinned by the density, and the beam's extra particles cost ~4 ms a frame with the JIT off)
  local Ps = require("src.colosseum.Ps35")
  local okD, dens = pcall(function() return require("src.colosseum.battle.fx.ParticleDraw1").density() end)
  if (not okD or (dens or 1) >= 0.999) and (Ps.MAX_PARTICLES or 0) < M.MAX_PARTICLES then Ps.MAX_PARTICLES = M.MAX_PARTICLES end
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  PD.trailHook = function(...) local ok, r = pcall(M.draw, ...); if not ok then M.lastError = tostring(r); return false end; return r end
end

return M
