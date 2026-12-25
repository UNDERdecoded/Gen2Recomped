-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 7: THE ROAD'S SKY (user 2026-12-17: "SKYBOX on every road: a real sky (gradient,
-- clouds, sun/moon, stars at night, haze at the horizon) following the road's real-clock time and weather, with the
-- destination vista and far terrain blending into it").
--
-- Why an ORIGINAL sky: the disc's skies are not separate models - every outdoor room and battle stage carries its sky
-- as ordinary geometry of the room DAT (models/SkyFar: a textured dome r 2,310-13,534 inside S1_out_bf, M3_out_bf ...),
-- painted for that one place and baked into its mesh; there is no sky record a road could reuse without cutting a
-- room apart. So the road draws a dome of its own, coloured by the SAME light set the road already lights with
-- (road/RoadPatch.lightAt: the clock's phase - sky top / horizon colours, the sun's direction and colour - and the
-- weather's storm, plus/weather/Weather: dust in the sky, the wind moving the clouds). The horizon colour IS the
-- fog colour of the terrain and the destination town (light.fog), so the far land and the vista fade into the sky's
-- own haze band. One draw call, a procedural shader (no texture from the disc).
--   * gradient: the phase's sky top -> its horizon colour, a brighter haze band at the horizon (thicker in a storm);
--   * sun: a disc + glow along the light's direction by day / dawn / dusk; the MOON (a pale disc with a soft shadowed
--     side) opposite at night; STARS at night (hashed cells, twinkling), faded by dawn;
--   * clouds: two layers of the round-3 tileable noise projected on a flat cloud deck, drifting with the wind, lit on the
--     sun side, warm at dawn / dusk, grey and thicker in a storm, thinning to the horizon haze.

local M = {}
M.OFF = false
M.stats = { draws = 0, err = nil }
M.R = 60000

local SH = [[
varying vec3 vDir;
#ifdef VERTEX
// and1: the vertex-only uniforms inside VERTEX - declared for both stages they got highp (vertex) vs mediump (pixel) and
// OpenGL ES refuses to link ("precision mismatch between shaders for uniform"): no sky at all on GLES
uniform mat4 viewProj;
uniform float flipY;
uniform vec3 eye;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vDir = vertex_position.xyz / 60000.0; // and1: unit-sized (the dome is r 60,000): GLES pixel shaders are mediump (fp16, max 65504) and normalize() of the raw vector overflowed - the whole dome one flat haze colour (Android: a red / orange sky on the desert road)
    vec4 p = viewProj * vec4(vertex_position.xyz + eye, 1.0);
    p.y *= flipY;
    p.z = p.w * 0.99999; // on the far plane: everything else draws over it
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 skyTop;
uniform vec3 skyLow;
uniform vec3 sunDir;
uniform vec3 sunCol;
uniform float night;   // 0 day .. 1 night
uniform float warm;    // dawn / dusk
uniform float storm;   // 0 .. 1 (dust)
uniform float t;
uniform vec2 wind;
uniform Image noiseTex;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 d = normalize(vDir);
    float h = d.y;
    // gradient + the horizon haze band
    vec3 c = mix(skyLow, skyTop, smoothstep(-0.02, 0.42, h));
    float band = exp(-abs(h) * (14.0 - 8.0 * storm));
    vec3 haze = mix(skyLow * 1.08, vec3(0.80, 0.68, 0.50), storm * 0.8);
    c = mix(c, haze, clamp(band * (0.55 + 0.35 * storm), 0.0, 1.0));
    // stars at night
    if (night > 0.01 && h > 0.0) {
        vec2 q = d.xz / (h + 0.35) * 220.0;
        vec2 cell = floor(q);
        float s = hash(cell);
        float star = step(0.985, s) * smoothstep(0.5, 0.05, length(fract(q) - 0.5));
        star *= 0.6 + 0.4 * sin(t * 2.0 + s * 40.0);
        c += vec3(star) * night * smoothstep(0.02, 0.25, h) * (1.0 - storm);
    }
    // the sun (day) / the moon (night)
    vec3 sd = normalize(sunDir);
    float sdot = dot(d, sd);
    float day = 1.0 - night;
    c += sunCol * day * (pow(max(sdot, 0.0), 300.0) * 1.6 + pow(max(sdot, 0.0), 12.0) * (0.22 + 0.4 * warm)) * (1.0 - storm * 0.7);
    c = mix(c, vec3(1.0, 0.98, 0.9), day * smoothstep(0.9993, 0.9997, sdot) * (1.0 - storm * 0.6));
    vec3 md = normalize(vec3(-sd.x, abs(sd.y) + 0.25, -sd.z));
    float mdot = dot(d, md);
    float moon = smoothstep(0.99935, 0.9996, mdot);
    float shade = smoothstep(-0.2, 0.6, dot(normalize(d - md * mdot + vec3(0.0001)), normalize(vec3(sd.x, 0.0, sd.z) + vec3(0.0001))));
    c = mix(c, vec3(0.86, 0.88, 0.92) * (0.55 + 0.45 * shade), moon * night);
    c += vec3(0.5, 0.55, 0.65) * pow(max(mdot, 0.0), 60.0) * 0.25 * night;
    // clouds on a flat deck: two drifting layers of noise
    if (h > 0.0) {
        vec2 p = d.xz / (h + 0.08) * 0.55;
        vec2 w = wind * t * 0.004;
        float n1 = Texel(noiseTex, p * 0.35 + w).r;
        float n2 = Texel(noiseTex, p * 0.9 - w * 1.7 + vec2(0.31, 0.17)).r;
        float n = n1 * 0.65 + n2 * 0.35;
        float cover = 0.56 - 0.18 * storm;
        float a = smoothstep(cover, cover + 0.22, n) * smoothstep(0.0, 0.18, h);
        float lit = 0.75 + 0.35 * max(0.0, dot(normalize(vec3(d.x, 0.2, d.z)), normalize(vec3(sd.x, 0.2, sd.z))));
        vec3 cc = mix(vec3(1.0), vec3(1.0, 0.78, 0.6), warm) * lit * (0.35 + 0.65 * day) + vec3(0.04, 0.05, 0.09) * night;
        cc = mix(cc, vec3(0.78, 0.66, 0.5), storm * 0.7);
        c = mix(c, cc, a * (0.85 - 0.25 * night));
    }
    return vec4(c, 1.0);
}
#endif
]]
local shader, mesh
local function dome()
  if mesh then return mesh end
  local v = {}
  local NA, NB = 32, 14
  local R = M.R
  local function P(i, j)
    local a = i / NA * 2 * math.pi
    local e = -0.25 + (j / NB) * (math.pi / 2 + 0.25)
    return { math.cos(e) * math.sin(a) * R, math.sin(e) * R, math.cos(e) * math.cos(a) * R }
  end
  for j = 0, NB - 1 do
    for i = 0, NA - 1 do
      local a, b, c, d = P(i, j), P(i + 1, j), P(i, j + 1), P(i + 1, j + 1)
      v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c
      v[#v + 1] = b; v[#v + 1] = d; v[#v + 1] = c
    end
  end
  mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 } }, v, "triangles", "static")
  return mesh
end

-- the sky parameters of a light set (pure: tests)
function M.params(light, wind)
  local ph = light and light.phase or "day"
  local night = (ph == "night") and 1 or 0
  local warm = (ph == "dawn" or ph == "dusk") and 1 or 0
  local inf = light and light.lights and light.lights.inf and light.lights.inf[1] or { 0.3, 0.86, 0.42, 1, 1, 0.95 }
  local sd = { inf[1], math.max(0.06, inf[2]), inf[3] }
  return { top = light and light.sky or { 0.4, 0.6, 0.9 }, low = light and light.low or { 0.8, 0.85, 0.9 }, sun = sd,
    sunCol = { inf[4], inf[5], inf[6] }, night = night, warm = warm, storm = math.max(0, math.min(1, light and light.storm or 0)),
    wind = wind and { wind.x * (wind.strength or 10), wind.z * (wind.strength or 10) } or { 6, 3 } }
end

function M.draw(st, f, view, vw, vh)
  if M.OFF or not (love and love.graphics) then return end
  if st and (st.seg and st.seg.seabed) then return end -- (under the sea: the water above)
  if not shader then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.stats.err = tostring(sh) end
  end
  if not shader then return end
  local MM = require("src.colosseum.render.ModelMesh")
  local BF = require("src.colosseum.plus.road.RoadBiomeFx")
  local kit = BF.fxKit()
  local vpFar = MM.mul4(MM.perspective(math.rad(st.fov or 45), vw / vh, 40, M.R * 2), view)
  local ex, ey, ez = BF.eyeOf(f)
  local WX = package.loaded["src.colosseum.plus.weather.Weather"]
  local wind = WX and WX.state and WX.state.wind
  local p = M.params(st.light, wind)
  local g = love.graphics
  g.push("all")
  g.setDepthMode("always", false)
  g.setMeshCullMode("none")
  g.setBlendMode("replace")
  g.setShader(shader)
  kit.sendVP(shader, vpFar, -1)
  shader:send("eye", { ex, ey, ez })
  shader:send("skyTop", p.top); shader:send("skyLow", p.low)
  shader:send("sunDir", p.sun); shader:send("sunCol", p.sunCol)
  shader:send("night", p.night); shader:send("warm", p.warm); shader:send("storm", p.storm)
  M.t = (M.t or 0) + (love.timer.getDelta() or 0)
  shader:send("t", M.t)
  shader:send("wind", p.wind)
  shader:send("noiseTex", kit.noise())
  g.setColor(1, 1, 1, 1)
  g.draw(dome())
  g.setShader()
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

return M
