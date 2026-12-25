-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 8: THE DEEP DESERT SEEN FROM OUTSIDE (COLOSSEUM_PLUS.md 15.22 "gaps": "from OUTSIDE the
-- haze ring nothing on screen marks the zone ... a far dust curtain would let the player see the wall from the road").
--
-- Every storm zone plus/desert/DesertLink joined to the road (segment.deserts: ellipses in road units, e = 1 the wall)
-- gets a DUST CURTAIN: a tall band of blowing sand standing on the wall's ellipse, two wind-scrolled layers of original
-- noise (weather/Ambience's noise image) rising off the ground, thick at the foot and thinning upward into the sky, lit
-- by the clock and tinted with the storm's haze colour. It reads from the road like a weather front on the horizon.
-- Close up the screen storm (desert/DesertStorm, from e = haze) takes over: the curtain fades out as Wes nears the haze
-- ring and is gone inside it. One draw call per zone; the ground height under the ring is sampled once (the road's
-- land's height function) when the road state first draws it. Original code + original noise; no disc data.

local M = {}
M.OFF = false
M.H = 560            -- u: the curtain's height over the ground
M.SEGS = 96          -- quads round the ellipse
M.E = 1.04           -- the curtain stands just outside the wall
M.NEAR_FADE = { 1.25, 1.7 } -- the player's metric e: gone at 1.25 (the screen storm is up), full from 1.7
M.stats = { builds = 0, draws = 0, zones = 0, failed = 0 }
local sin, cos, sqrt, min, max, pi = math.sin, math.cos, math.sqrt, math.min, math.max, math.pi

-- ---- pure: the ring of a zone (road units) ------------------------------------------------------------------------
-- { { lx, lz, s } } round the ellipse at metric e, s = arc length (u) from the first point
function M.ring(z, e, n)
  e, n = e or M.E, n or M.SEGS
  local pts, s = {}, 0
  for i = 0, n do
    local a = i / n * 2 * pi
    local x, zz = z.x + z.rx * e * cos(a), z.z + z.rz * e * sin(a)
    if i > 0 then local p = pts[#pts]; s = s + sqrt((x - p[1]) ^ 2 + (zz - p[2]) ^ 2) end
    pts[#pts + 1] = { x, zz, s }
  end
  return pts
end

-- the curtain's strength for the player's metric e (0 inside the haze ring .. 1 well outside)
function M.fade(e)
  local a, b = M.NEAR_FADE[1], M.NEAR_FADE[2]
  local t = (e - a) / (b - a)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end

-- ---- the shader ---------------------------------------------------------------------------------------------------
M.SHADER = [[
varying vec3 vWorld;
#ifdef VERTEX
// and1: vertex-only uniforms inside VERTEX (shared ones are highp vs mediump: OpenGL ES refuses to link)
uniform mat4 viewProj;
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
uniform float t;
uniform Image noiseTex;
uniform vec3 col;
uniform vec3 eye;
uniform float strength;
uniform vec2 fogRange;
uniform vec3 fogCol;
uniform float farD;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    // uv.x = arc length / 600 u round the ring, uv.y = 0 at the ground .. 1 at the top
    float n1 = Texel(noiseTex, vec2(uv.x * 1.0 - t * 0.045, uv.y * 0.55 - t * 0.02)).a;
    float n2 = Texel(noiseTex, vec2(uv.x * 2.3 + 0.41 - t * 0.09, uv.y * 1.1 + t * 0.015)).a;
    float n3 = Texel(noiseTex, vec2(uv.x * 5.0 + 0.17 - t * 0.16, uv.y * 2.4 - t * 0.05)).a;
    float body = pow(1.0 - uv.y, 1.1);                // thick at the foot, thinning upward
    float billow = n1 * 0.55 + n2 * 0.35 + n3 * 0.2;
    float a = body * (0.62 + 0.85 * billow);
    a *= smoothstep(1.0, 0.5, uv.y + (n1 - 0.5) * 0.45 + (n2 - 0.5) * 0.2); // a ragged, billowing top dissolving into the sky
    a = clamp(a, 0.0, 0.95) * strength * color.a;
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and1: GLES mediump (fp16): the squared distance overflowed past 256 u
    a *= smoothstep(120.0, 700.0, d);                 // no flat band across the camera close up
    a *= smoothstep(farD, farD * 0.72, d);            // faded out before the far plane (no hard clipped edge)
    vec3 c = col * (0.72 + 0.42 * billow) * mix(0.72, 1.06, uv.y);
    float fg = clamp((d - fogRange.x) / max(1.0, fogRange.y - fogRange.x), 0.0, 1.0);
    c = mix(c, fogCol, fg * 0.6);
    if (a < 0.004) discard;
    return vec4(c, a);
}
#endif
]]

local shader
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shader or nil
end

local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 } }

-- the zone's curtain mesh (world space; the ground under the ring from the road's collision)
local function build(st, z)
  local fr = st.frame
  local pts = M.ring(z, M.E, M.SEGS)
  local v = {}
  -- the land's own height function (road units, whole segment): the collision only knows the streamed chunks near Wes
  -- (a far quad sampled from it sank under the land - a hard edge in the curtain)
  local function ground(lx, lz)
    local hf = st.seg and st.seg.heightL
    local ok, y = false, nil
    if hf then ok, y = pcall(hf, lx, lz) end
    return (ok and type(y) == "number" and y > -5000) and y or (st.y or 0)
  end
  local prev
  for _, p in ipairs(pts) do
    local wx, wz = fr:toWorld(p[1], p[2])
    local y = ground(p[1], p[2]) - 30 -- (sunk a little: no gap under the foot on a slope)
    local u = p[3] / 600
    local cur = { wx, y, wz, u }
    if prev then
      local a, b = prev, cur
      v[#v + 1] = { a[1], a[2], a[3], a[4], 0 }; v[#v + 1] = { b[1], b[2], b[3], b[4], 0 }; v[#v + 1] = { a[1], a[2] + M.H, a[3], a[4], 1 }
      v[#v + 1] = { b[1], b[2], b[3], b[4], 0 }; v[#v + 1] = { b[1], b[2] + M.H, b[3], b[4], 1 }; v[#v + 1] = { a[1], a[2] + M.H, a[3], a[4], 1 }
    end
    prev = cur
  end
  local ok, mesh = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
  if not ok then M.stats.failed = M.stats.failed + 1; M.lastError = tostring(mesh); return nil end
  M.stats.builds = M.stats.builds + 1
  return mesh
end

local function noise()
  if M._noise == nil then
    local ok, img = pcall(function() return require("src.colosseum.plus.weather.Ambience").makeNoise() end)
    M._noise = ok and img or false
  end
  return M._noise or nil
end

-- the player's metric to a zone (road units)
local function playerE(st, z)
  local p = st.f and st.f.player
  local x, zz = st.x, st.z
  if st.mode ~= "ride" and p then x, zz = p.x, p.z end
  if not (x and zz and st.frame) then return 99 end
  local lx, lz = st.frame:toLocal(x, zz)
  local dx, dz = (lx - z.x) / z.rx, (lz - z.z) / z.rz
  return sqrt(dx * dx + dz * dz)
end

-- draw (RoadPatch.draw3d, one "-- road8" line, after the falls): -> draw calls
function M.draw3d(st, f, vp, view)
  local list = st and st.isSegment and st.segDef and st.segDef.deserts
  if M.OFF or not (list and #list > 0 and love and love.graphics) then return 0 end
  local sh = getShader()
  local nz = noise()
  if not (sh and nz) then return 0 end
  local C = st.dustCurtain
  if not C or C.st ~= st then C = { st = st, meshes = {}, t0 = love.timer.getTime() }; st.dustCurtain = C end
  local light = st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0, 1, 0, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1]
  local H = { 0.80, 0.66, 0.46 }
  local okA, Amb = pcall(require, "src.colosseum.plus.weather.Ambience")
  if okA and Amb and Amb.HAZE then H = Amb.HAZE end
  local col = { H[1] * min(1, Ls.amb[1] + sun[4] * 0.8), H[2] * min(1, Ls.amb[2] + sun[5] * 0.8), H[3] * min(1, Ls.amb[3] + sun[6] * 0.8) }
  local fog = light.fog or { 2600, 7400, (light.low or col)[1], (light.low or col)[2], (light.low or col)[3] }
  local BF = package.loaded["src.colosseum.plus.road.RoadBiomeFx"]
  local ex, ey, ez = 0, 0, 0
  if BF and BF.eyeOf then ex, ey, ez = BF.eyeOf(f) end
  local g = love.graphics
  local calls = 0
  local depth0 = g.getStackDepth()
  g.push("all")
  local ok, err = pcall(function()
    g.setShader(sh)
    sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
    sh:send("flipY", -1)
    sh:send("t", love.timer.getTime() - C.t0)
    sh:send("noiseTex", nz)
    sh:send("col", col)
    sh:send("eye", { ex, ey, ez })
    sh:send("fogRange", { fog[1], fog[2] })
    sh:send("fogCol", { fog[3], fog[4], fog[5] })
    sh:send("farD", (f and f.far) or 4000)
    g.setDepthMode("lequal", false)
    g.setBlendMode("alpha")
    g.setMeshCullMode("none")
    g.setColor(1, 1, 1, 1)
    for i, z in ipairs(list) do
      local k = M.fade(playerE(st, z))
      if k > 0.01 then
        local m = C.meshes[i]
        if m == nil then m = build(st, z) or false; C.meshes[i] = m end
        if m then
          sh:send("strength", k)
          g.draw(m)
          calls = calls + 1
        end
      end
    end
  end)
  while g.getStackDepth() > depth0 do g.pop() end
  if not ok then M.stats.failed = M.stats.failed + 1; M.lastError = tostring(err); return 0 end
  M.stats.draws = M.stats.draws + calls
  M.stats.zones = #list
  return calls
end

-- the road state leaves (RoadPatch.exit, one "-- road8" line)
function M.release(st)
  local C = st and st.dustCurtain
  if not C then return end
  for _, m in pairs(C.meshes) do if m then pcall(m.release, m) end end
  st.dustCurtain = nil
end

return M
