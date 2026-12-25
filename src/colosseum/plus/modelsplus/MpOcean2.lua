-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 2: the OCEAN steel rebuilt (LQ05, plus/ocean/OceanLook's manifold WHEELS and SONAR BUOYS) -
-- PROVIDED for its owner (OceanLook belongs to KYOGRE): nothing changes until the owner adds
--   pcall(function() require("src.colosseum.plus.modelsplus.MpOcean2").install(M) end) -- modelsplus2
-- at the end of plus/ocean/OceanLook.lua (before `return M`). install wraps OceanLook.draw3d: the original pass runs with
-- OceanLook.boxVerts muted (it draws only the wheels' and buoys' boxes; restored right after, whatever happens; the records
-- stay, so the sonar's ping rings still read the buoys) and the pieces are drawn here:
--   WHEEL  a bolted foot, a bevelled pedestal, a flanged valve body with a bonnet, a knurled yellow hand wheel (turned by
--          the original's easing, the same quarter turn), the status lamp in a cage (green on the good outlet, as before)
--   BUOY   a rounded drum float (orange, a white band, a fender ring), a mast cage with the sonar lamp (blinking as before),
--          a ballast tail and its tether
-- The meshes are built once (MpKit) and drawn with a transform per frame (the spin / the bob); the lamps per frame.
-- MpKit.OFF / OceanLook.OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { builds = 0, frames = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local bbox, lathe, tube, torus, cyl = K.bbox, K.lathe, K.tube, K.torus, K.cyl

local DARK, STEEL, STEEL_L = { 0.16, 0.2, 0.22, 1 }, { 0.42, 0.46, 0.48, 1 }, { 0.6, 0.63, 0.64, 1 }
local YEL = { 0.8, 0.62, 0.12, 1 }

-- ---- pure builders (local coordinates) ----------------------------------------------------------------------------------------
-- the wheel's stand: origin = the stand's foot (x, y, z of the record), facing +z
function M.wheelStand(v)
  local n0 = #v
  K.begin(0, { seed = 3, grime = 0.14, aoH = 12, aoK = 0.25 })
  bbox(v, -6, 0, -6, 6, 1.4, 6, DARK, 0.4)
  for _, q in ipairs({ { -4.6, -4.6 }, { 4.6, -4.6 }, { 4.6, 4.6 }, { -4.6, 4.6 } }) do K.bolt(v, q[1], 1.4, q[2], "y", 0.55, STEEL_L) end
  bbox(v, -3.2, 1.4, -3.2, 3.2, 14, 3.2, DARK, 0.8)
  -- the valve body (a drum across x), its flanges and the bonnet up to the wheel's stem
  tube(v, { { -7, 16, 0 }, { 7, 16, 0 } }, 3.2, 12, STEEL, { caps = true })
  for _, s in ipairs({ -1, 1 }) do
    torus(v, s * 7, 16, 0, 3.4, 0.9, "x", 12, 4, STEEL_L)
    K.cyl(v, s * 8.4, 0, 1.2, 13.5, 18.5, 6, DARK, 0.2)
  end
  lathe(v, 0, 0, { { 3.4, 18 }, { 3.4, 19.4 }, { 2.2, 20.4 }, { 1.4, 22 } }, 10, STEEL, { sharp = true, cap0 = STEEL })
  tube(v, { { 0, 22, 0 }, { 0, 26, 0 }, { 0, 26, 2.2 } }, 1.0, 8, STEEL_L)
  -- the lamp's mast and cage (the lamp's glow is per frame at (0, 38, 0))
  tube(v, { { 2.6, 14, -2.6 }, { 2.6, 34.6, -2.6 }, { 0, 35.6, 0 } }, 0.45, 5, DARK)
  cyl(v, 0, 0, 2.6, 35.4, 36, 10, DARK, 0.2)
  for k = 0, 3 do local a = k * pi / 2 + pi / 4; tube(v, { { cos(a) * 2.4, 36, sin(a) * 2.4 }, { cos(a) * 2.4, 40, sin(a) * 2.4 } }, 0.25, 4, DARK) end
  lathe(v, 0, 0, { { 2.8, 40 }, { 2.6, 40.8 }, { 0.01, 41.4 } }, 10, DARK, { cap0 = DARK })
  K.note("ocean_wheel", v, n0)
  return v
end
-- the hand wheel: centre at the origin, facing +z (spun about z by the draw)
function M.wheelRim(v)
  K.begin(-10, { seed = 5, grime = 0.05, aoK = 0 })
  K.wheel(v, 0, 0, 0, 8, 0, YEL, { 0.3, 0.3, 0.32, 1 }, { seg = 18, knurl = 8, rim = 1.0, spokes = 4 })
  return v
end
-- the buoy: origin = its float's foot (y + 20 of the record), the tether separately
function M.buoyFloat(v)
  local n0 = #v
  K.begin(-4, { seed = 7, grime = 0.08, aoH = 10, aoK = 0.15 })
  local OR, WH = { 0.85, 0.5, 0.1, 1 }, { 0.9, 0.88, 0.84, 1 }
  -- the ballast tail under the float (hides the tether's top through the bob)
  lathe(v, 0, 0, { { 0.01, -4 }, { 1.2, -3.6 }, { 1.6, -1 }, { 3.4, 0 } }, 10, DARK)
  lathe(v, 0, 0, { { 3.4, 0 }, { 5.8, 1.2 }, { 6.4, 3.4 }, { 6.4, 4.6 }, { 6.4, 6.0 }, { 5.6, 8.6 }, { 3.2, 10 } }, 16, OR,
    { cols = { OR, OR, WH, WH, OR, OR } })
  torus(v, 0, 3.4, 0, 6.6, 0.8, "y", 16, 5, { 0.14, 0.14, 0.15, 1 })
  -- the mast cage: three legs to a ring, the lamp housing (the lens per frame at (0, 13, 0))
  for k = 0, 2 do local a = k / 3 * 2 * pi; tube(v, { { cos(a) * 3, 9.6, sin(a) * 3 }, { cos(a) * 1.6, 15.6, sin(a) * 1.6 } }, 0.3, 4, DARK) end
  torus(v, 0, 15.6, 0, 1.8, 0.3, "y", 10, 4, DARK)
  cyl(v, 0, 0, 1.6, 10, 11, 10, DARK, 0.2)
  lathe(v, 0, 0, { { 1.9, 15.4 }, { 0.6, 16.4 }, { 0.3, 18.4 } }, 8, DARK, { cap0 = DARK })
  K.note("ocean_buoy", v, n0)
  return v
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
-- OceanLook's own solid look (its tint), with the same vertex stage: alpha 1 = lit, alpha < 0.999 = glowing
local SRC = [[
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 amb;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 lit = color.rgb * (amb * 1.3 + vec3(0.18, 0.24, 0.30));
    vec3 c = mix(color.rgb, lit, step(0.999, color.a));
    return vec4(c, 1.0);
}
#endif
]]
local meshes
local function meshOf(v)
  if #v == 0 then return nil end
  local ok, m = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
  return ok and m or nil
end
local function built()
  if meshes then return meshes end
  K.LOW = K.lowGfx()
  meshes = { stand = meshOf(M.wheelStand({})), rim = meshOf(M.wheelRim({})), buoy = meshOf(M.buoyFloat({})) }
  M.stats.builds = M.stats.builds + 1
  return meshes
end
-- a row-major transform: turn f degrees about y (boxVerts' sense), spin `rz` about z, then move to (x, y, z)
local function T(x, y, z, f, rz, ox, oy, oz)
  local a = math.rad(f or 0)
  local ca, sa = cos(a), sin(a)
  local cz, sz = cos(rz or 0), sin(rz or 0)
  ox, oy, oz = ox or 0, oy or 0, oz or 0
  -- R = Ry * Rz ; p' = R * (p + o) + t
  local r11, r12, r13 = ca * cz, -ca * sz, sa
  local r21, r22, r23 = sz, cz, 0
  local r31, r32, r33 = -sa * cz, sa * sz, ca
  -- the offset o is in the stand's frame (applied after the spin): t' = t + Ry * o
  local tx, ty, tz = x + ca * ox + sa * oz, y + oy, z - sa * ox + ca * oz
  return { r11, r12, r13, tx, r21, r22, r23, ty, r31, r32, r33, tz, 0, 0, 0, 1 }
end
function M.draw(OL, st, f, vp, s, oc, wheels, buoys)
  local LL = require("src.colosseum.plus.lava.LavaLook")
  local kit = LL.kit()
  local ss = kit.shader("mp2_ocean_solid", SRC)
  if not ss then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local m = built()
  local a = (st and st.light and st.light.lights and st.light.lights.amb) or { 0.3, 0.36, 0.42 }
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  g.setShader(ss); kit.sendVP(ss, vp); ss:send("amb", { a[1], a[2], a[3] })
  g.setDepthMode("lequal", true); g.setBlendMode("alpha")
  local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]
  local se = OF and OF.session
  local stv = se and se.store
  local t = s.t or 0
  local v = {}
  for _, w in ipairs(wheels or {}) do
    local on = 0
    if stv and w.var then local ok, x = pcall(stv.var, stv, w.var); on = ok and x or 0 end
    s.wheelRot = s.wheelRot or {}
    local want = (on ~= 0 and on ~= nil) and pi / 2 or 0
    local cur = s.wheelRot[w.id] or want
    cur = cur + (want - cur) * 0.08
    s.wheelRot[w.id] = cur
    local x, z, y = w.x, w.z, w.y or 0
    if m.stand then kit.sendVP(ss, MM.mul4(vp, T(x, y, z, w.f, 0))); g.draw(m.stand) end
    if m.rim then kit.sendVP(ss, MM.mul4(vp, T(x, y + 26, z, w.f, cur, 0, 0, 3.4))); g.draw(m.rim) end
    local lit = w.good and s.outlet == w.good
    local col = lit and { 0.3, 1.0, 0.55, 0.5 } or { 0.9, 0.35, 0.15, 0.5 }
    K.begin(0, { grime = 0, aoK = 0 })
    local n0 = #v
    K.lathe(v, x, z, { { 0.01, y + 36 }, { 1.9, y + 36.4 }, { 1.9, y + 39.4 }, { 0.01, y + 39.8 } }, 8, col)
    for i = n0 + 1, #v do v[i][9] = 0.5; v[i][6], v[i][7], v[i][8] = col[1], col[2], col[3] end
  end
  for _, b in ipairs(buoys or {}) do
    local bob = sin(t * 1.4 + b.x * 0.01) * 1.5
    local y = (b.y or 0) + bob
    if m.buoy then kit.sendVP(ss, MM.mul4(vp, T(b.x, y + 20, b.z, 0, 0))); g.draw(m.buoy) end
    local since = s.ping and s.ping[b.line] and (t - s.ping[b.line]) or nil
    local blink = (since and since < 9) and 1 or ((sin(t * 3 + b.x) > 0.6) and 0.8 or 0.15)
    local col = { 0.3 * blink, 0.9 * blink, 1.0 * blink, 0.5 }
    local n0 = #v
    K.lathe(v, b.x, b.z, { { 0.01, y + 31 }, { 1.4, y + 31.4 }, { 1.4, y + 34 }, { 0.01, y + 34.6 } }, 8, col)
    for i = n0 + 1, #v do v[i][9] = 0.5; v[i][6], v[i][7], v[i][8] = col[1], col[2], col[3] end
    -- the tether (per frame: it follows the bob)
    n0 = #v
    K.begin(0, { grime = 0, aoK = 0 })
    tube(v, { { b.x, 0, b.z }, { b.x + 0.6, y * 0.5 + 8, b.z + 0.4 }, { b.x, y + 16.5, b.z } }, 0.5, 5, { 0.3, 0.32, 0.34, 1 })
  end
  kit.sendVP(ss, vp)
  if #v > 0 then kit.drawVerts(v, nil) end
  g.pop()
  M.stats.frames = M.stats.frames + 1
end

function M.install(OL)
  if not OL or OL._mp2 then return end
  local orig = OL.draw3d
  OL._mp2 = { orig = orig }
  OL.draw3d = function(st, f, vp, view, ...)
    if K.OFF or OL.OFF then return orig(st, f, vp, view, ...) end
    local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]
    local oc = OF and OF.def and OF.def(f)
    local s = OF and OF.state
    if not (oc and s and s.f == f) or not (oc.wheels or (oc.sonar and oc.sonar.buoys)) then return orig(st, f, vp, view, ...) end
    local wheels, buoys = oc.wheels, oc.sonar and oc.sonar.buoys
    -- the original pass keeps the records (the sonar's ping rings read the buoys); only its boxes are left out
    -- (OceanLook.boxVerts draws nothing but the wheels and buoys, within draw3d)
    local bv = OL.boxVerts
    OL.boxVerts = function(v) return v end
    local ok, err = pcall(orig, st, f, vp, view, ...)
    OL.boxVerts = bv
    if not ok then error(err, 0) end
    local okD, eD = pcall(M.draw, OL, st, f, vp, s, oc, wheels, buoys)
    if not okD then M.lastError = tostring(eD) end
  end
end
return M
