-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CPLUS-PLACES-2 (-- cpplaces2): LegendLook's falling SNOW, RAIN streaks and rising EMBERS on the GPU. The phone
-- proxy (LOW preset, JIT off) spent ~5 ms a frame of a LegendLook room on them: every flake / drop / spark was a Lua table moved
-- each frame (table.remove in the loop) and four fresh vertex tables a frame, streamed into a mesh. Here each kind is ONE static
-- mesh built once per room (four corners a particle, a random seed per particle in the vertex data) and the vertex shader moves
-- it: the fall / rise is a function of time (wrapped), the snow's sway and the embers' flicker are the CPU version's own curves,
-- the drops are streaks along their velocity, the box follows the camera like the CPU spawn window did (world-stable: a
-- particle's place repeats every window width, so nothing slides when the camera moves), particles outside the room's box are
-- collapsed. Same counts as the CPU version's steady state (LOW: its 0.4 rate), same colours, sizes, textures and blending -
-- the effects stay ON, the per-frame CPU work is a handful of uniform sends. LegendLook falls back to its CPU particles when
-- the shader does not compile (M.ok == false) or M.OFF is set.
local M = {}
M.OFF = os.getenv("WEATHERGPU") == "0"
M.stats = { builds = 0, draws = 0, particles = 0 }
M.WIN = { 170, 170, 200, 140 } -- the camera window (x -170..+170, z -200..+140 round the camera target), as LegendLook's spawns

local SRC = [[
varying vec2 vUv;
varying vec4 vCol;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float t;
uniform float mode;      // 0 snow, 1 rain, 2 embers
uniform vec3 camC;       // the camera target
uniform vec3 camR;       // the view's right / up vectors
uniform vec3 camU;
uniform vec4 box;        // x0, z0, x1, z1 (the effect's box in the room)
uniform vec4 prm;        // snow: top, floor, wind, - ; rain: top, floor, slant, - ; embers: y0, top, -, -
uniform vec4 win;        // the camera window: -x, +x, -z, +z
float h1(float n) { return fract(sin(n) * 43758.5453); }
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    float bx = vertex_position.x, bz = vertex_position.y, ph = vertex_position.z;
    vec2 cn = VertexTexCoord.xy;
    vec4 r = VertexColor;
    vec3 p;
    float W = win.x + win.y, D = win.z + win.w;
    float cx0 = camC.x - win.x, cz0 = camC.z - win.z;
    vec3 off;
    if (mode < 0.5) {
        // SNOW: falls 9..17 u/s from the top, sways (wind + sin), wraps in the camera window
        float vy = 9.0 + r.r * 8.0;
        float H = max(1.0, prm.x - prm.y);
        float y = prm.y + mod(ph * H - t * vy, H);
        float dx = prm.z * t - cos(t * 1.3 + ph * 6.0) * 2.3;
        float dz = sin(t * 0.9 + ph * 6.0) * 2.2;
        p = vec3(cx0 + mod(bx * W + dx - cx0, W), y, cz0 + mod(bz * D + dz - cz0, D));
        float s = 0.35 + r.g * 0.45;
        off = camR * s * (cn.x * 2.0 - 1.0) + camU * s * (1.0 - cn.y * 2.0);
        vUv = cn;
        vCol = vec4(1.0, 1.0, 1.0, 0.85);
    } else if (mode < 1.5) {
        // RAIN: a streak along the fall (150..210 u/s, slanted), head bright, tail clear
        float vy = 150.0 + r.r * 60.0;
        float H = max(1.0, prm.x + camC.y - prm.y);
        float y = prm.y + mod(ph * H - t * vy, H);
        float dx = prm.z * t;
        p = vec3(cx0 + mod(bx * W + dx - cx0, W), y, cz0 + mod(bz * D - cz0, D));
        float L = 0.055;
        p += vec3(prm.z * L, vy * L, 0.0) * cn.y;          // the tail (cn.y = 1) up the velocity
        off = camR * 0.18 * (cn.x * 2.0 - 1.0);
        vUv = vec2(cn.x, 0.5);
        vCol = vec4(200.0 / 255.0, 214.0 / 255.0, 235.0 / 255.0, (1.0 - cn.y) * 120.0 / 255.0);
    } else {
        // EMBERS: born on the box's floor, rise 10..24 u/s for 1.2..2.8 s, flicker, fade; a new spot each life
        float life = 1.2 + r.r * 1.6;
        float tt = t + ph * life * 7.0;
        float a = mod(tt, life);
        float n = floor(tt / life);
        float k = 1.0 - a / life;
        float px = box.x + (box.z - box.x) * h1(n * 12.9898 + bx * 78.233);
        float pz = box.y + (box.w - box.y) * h1(n * 39.3468 + bz * 11.135);
        float y = prm.x + r.b * 2.0 + (10.0 + r.g * 14.0) * a;
        p = vec3(px - cos(t * 3.0 + ph * 6.0) * 1.3, y, pz + sin(t * 2.3 + ph * 6.0) * 1.3);
        float s = (0.5 + r.a * 0.7) * (0.6 + 0.4 * k);
        off = camR * s * (cn.x * 2.0 - 1.0) + camU * s * (1.0 - cn.y * 2.0);
        vUv = cn;
        float al = k * (0.7 + 0.3 * sin(t * 17.0 + ph * 6.0));
        if (y > prm.y) al = 0.0;
        vCol = vec4(1.0, 0.55 + 0.3 * k, 0.15, al);
    }
    // outside the effect's box (the room's weather area): collapsed
    if (mode < 1.5 && (p.x < box.x || p.x > box.z || p.z < box.y || p.z > box.w)) { off = vec3(0.0); vCol.a = 0.0; }
    vec4 q = viewProj * vec4(p + off, 1.0);
    q.y *= flipY;
    return q;
}
#endif
#ifdef PIXEL
uniform vec3 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, vUv) * vCol;
    c.rgb *= tint;
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]

local shaderObj
M.ok = nil
function M.shader()
  if M.ok == nil then
    local ok, sh = pcall(love.graphics.newShader, SRC)
    M.ok = ok and true or false
    shaderObj = ok and sh or nil
    if not ok then M.lastError = tostring(sh) end
  end
  return shaderObj
end

local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
-- pure: how many particles the CPU version holds in its steady state (rate x life, capped) - the GPU mesh's count
function M.count(kind, def, low)
  local mul = low and 0.4 or 1
  if kind == "snow" then
    local rate = (def.rate or def[1] or 40) * mul
    local life = (def.top or 110) * 0.8 / 13
    return math.max(8, math.min(low and 160 or 420, math.ceil(rate * life)))
  elseif kind == "rain" then
    local rate = (def.rate or 160) * mul
    local life = ((def.top or 160) * 0.75 + 20) / 180
    return math.max(8, math.min(low and 220 or 600, math.ceil(rate * life * 1.6))) -- (x1.6: the window covers more than the spawn band)
  else
    local rate = (def.rate or 30) * mul
    return math.max(4, math.min(low and 60 or 180, math.ceil(rate * 2.0)))
  end
end
-- pure: the vertex list + map of n particles (4 corners each; seeds from a fixed LCG so a room looks the same each visit)
function M.verts(n, seed)
  local v, map = {}, {}
  local s = seed or 12345
  local function rnd() s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 end
  for i = 0, n - 1 do
    local bx, bz, ph = rnd(), rnd(), rnd()
    local c1, c2, c3, c4 = math.floor(rnd() * 255), math.floor(rnd() * 255), math.floor(rnd() * 255), math.floor(rnd() * 255)
    for _, cn in ipairs({ { 0, 1 }, { 1, 1 }, { 1, 0 }, { 0, 0 } }) do v[#v + 1] = { bx, bz, ph, cn[1], cn[2], c1, c2, c3, c4 } end
    local b = i * 4
    map[#map + 1] = b + 1; map[#map + 1] = b + 2; map[#map + 1] = b + 3
    map[#map + 1] = b + 1; map[#map + 1] = b + 3; map[#map + 1] = b + 4
  end
  return v, map
end

-- one room's GPU weather: { snow = obj?, rain = obj?, embers = obj? } (nil when off / the shader is unavailable)
function M.setup(look, low)
  if M.OFF or not (love and love.graphics and love.graphics.newMesh) then return nil end
  if not (look.snow or look.rain or look.embers) then return nil end
  if not M.shader() then return nil end
  local out = {}
  for _, kind in ipairs({ "snow", "rain", "embers" }) do
    local def = look[kind]
    if def then
      local n = M.count(kind, def, low)
      local v, map = M.verts(n, kind == "snow" and 101 or kind == "rain" and 202 or 303)
      local ok, mesh = pcall(love.graphics.newMesh, FMT, v, "triangles", "static")
      if not ok then M.lastError = tostring(mesh); return nil end
      mesh:setVertexMap(map)
      out[kind] = { mesh = mesh, n = n, def = def }
      M.stats.particles = M.stats.particles + n
    end
  end
  M.stats.builds = M.stats.builds + 1
  return out
end

local MODE = { snow = 0, rain = 1, embers = 2 }
-- draw one kind (the caller's blend / depth modes stand): vp = the view-projection (16, row-major), view = the view matrix
-- (its right / up rows), cam = the camera target, tint = the light tint, tex = the particle texture
function M.draw(g, kind, vp, view, t, cam, tint, tex)
  local o = g and g[kind]
  local sh = shaderObj
  if not (o and sh) then return false end
  local W2 = require("src.colosseum.plus.legends.WeatherGpu2") -- cpfxp2: the second look (crystals, streaks on their path, curling embers; after the anti-aliasing)
  if W2.on() and W2.draw(o, kind, vp, view, t, cam, tint) then return true end -- cpfxp2
  local d = o.def
  local G = love.graphics
  G.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  sh:send("t", t)
  sh:send("mode", MODE[kind])
  sh:send("camC", { cam[1] or 0, cam[2] or 0, cam[3] or 0 })
  sh:send("camR", { view[1], view[2], view[3] })
  sh:send("camU", { view[5], view[6], view[7] })
  sh:send("win", M.WIN)
  sh:send("tint", tint or { 1, 1, 1 })
  if kind == "snow" then
    sh:send("box", { d.x0 or -200, d.z0 or -300, d.x1 or 200, d.z1 or 300 })
    sh:send("prm", { d.top or 110, d.floor or 0, d.wind or 4, 0 })
  elseif kind == "rain" then
    sh:send("box", { d.x0 or -300, d.z0 or -400, d.x1 or 300, d.z1 or 400 })
    sh:send("prm", { d.top or 160, d.floor or -20, d.slant or 18, 0 })
  else
    sh:send("box", { d.x0 or -10, d.z0 or -10, d.x1 or 10, d.z1 or 10 })
    sh:send("prm", { d.y or 0, d.top or 200, 0, 0 })
  end
  o.mesh:setTexture(tex)
  G.draw(o.mesh)
  M.stats.draws = M.stats.draws + 1
  return true
end

return M
