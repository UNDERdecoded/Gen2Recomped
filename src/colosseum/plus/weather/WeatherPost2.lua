-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER round 2: the screen-space passes over the road's finished 3D image (plus/weather/Weather2 runs them
-- from road/RoadBiomeFx.drawScreen, wrapped: the road's canvas is still bound there, after the scene and the gfx post):
--   * the MIRAGE (EXTREME HEAT): heat SHIMMER - the image refracted by a small, rising wobble that is strongest at the
--     horizon (the distant ground) and fades toward the near ground and a little way up the sky line; Wes is kept out
--     of it (his projected box). Plus now and then a MIRAGE POOL: in the thin band of far ground under the horizon, slow
--     noise blobs show the sky mirrored about the horizon (the hot air bends it: "water" on the flats that is never
--     reached). A faint bleached haze at the horizon. Subtle by design (2-3 px at 1024 wide); OPTIONS > GRAPHICS > HEAT
--     SHIMMER switches the pass off, LOW / phones never run it.
--   * WET GROUND (RAIN, NEXT-GEN on): the ground under the horizon a little darker, and a glancing-angle SHEEN - the sky /
--     lights mirrored about the horizon, smeared down a few taps, strongest far off (fresnel) - the look of a wet road.
-- ORIGINAL shader code; the noise is plus/weather/Ambience's original tileable noise. One copy + one full-screen pass.

local M = {}
M.OFF = false
M.AMP = 0.0019          -- the shimmer's uv offset at full heat at the horizon
M.stats = { runs = 0, ms = 0, skipped = 0 }

local shader, copy, noise
local SRC = [[
uniform Image noiseTex;
uniform float time;
uniform float heat;
uniform float pool;
uniform float horizon;
uniform vec4 protect;
uniform float wet;
uniform float darken;
uniform float amp;
uniform vec3 haze;
uniform vec3 skyLow;
uniform vec3 skyTop;
float skyLike(vec3 k)
{
    float dd = min(length(k - skyLow), length(k - skyTop));
    return 1.0 - smoothstep(0.07, 0.16, dd);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float d = uv.y - horizon;
    // Wes's box: no shimmer / pool / sheen on him (a soft edge)
    float px = smoothstep(0.0, 0.025, min(uv.x - protect.x, protect.z - uv.x));
    float py = smoothstep(0.0, 0.025, min(uv.y - protect.y, protect.w - uv.y));
    float keep = 1.0 - px * py;
    vec2 off = vec2(0.0);
    vec2 suv = uv;
    vec4 c;
    if (heat > 0.0) {
        float w = (d >= 0.0) ? exp(-d * 8.0) : exp(d * 26.0);
        float s = heat * w * keep;
        float n = Texel(noiseTex, vec2(uv.x * 3.0 + time * 0.021, uv.y * 7.0 + time * 0.31)).a - 0.5;
        off = vec2(sin(uv.y * 170.0 + time * 5.0) * 0.55 + n * 1.1, sin(uv.x * 60.0 + uv.y * 140.0 + time * 4.0) * 0.3) * amp * s;
        suv = uv + off;
    }
    c = Texel(tex, suv);
    if (heat > 0.0) {
        // the bleached haze over the far ground and the horizon line
        float hb = exp(-abs(d) * 14.0) * heat;
        c.rgb = mix(c.rgb, haze, hb * 0.16);
    }
    if (pool > 0.0 && d > -0.3 && d < 0.08) {
        // MIRAGE POOLS sit on the far ground just under the skyline (the terrain's own: dunes rise above the eye's horizon):
        // a ground pixel with sky a little above it; lens-shaped by slow noise; the sky above mirrored into it
        float m = Texel(noiseTex, vec2(uv.x * 0.9 + time * 0.0045, 0.37 + time * 0.0017)).a;
        float m2 = Texel(noiseTex, vec2(uv.x * 2.3 - time * 0.003, 0.71)).a;
        float lens = smoothstep(0.36, 0.68, m);
        float th = 0.008 + 0.042 * lens * (0.6 + 0.4 * m2);
        float here = skyLike(c.rgb);
        float s1 = skyLike(Texel(tex, uv - vec2(0.0, th * 0.4)).rgb);
        float s2 = skyLike(Texel(tex, uv - vec2(0.0, th)).rgb);
        float near = max(s1, s2 * 0.85) * (1.0 - here);
        float a = pool * near * lens * keep;
        vec3 r = Texel(tex, vec2(suv.x + off.x * 2.5, uv.y - th * 2.2)).rgb;
        c.rgb = mix(c.rgb, r * 1.06, a * 0.92);
    }
    if (wet > 0.0 && d > 0.0) {
        float fres = exp(-d * 5.0);
        vec2 ruv = vec2(uv.x, clamp(horizon - d * 0.85, 0.0, 1.0));
        vec3 r = (Texel(tex, ruv).rgb + Texel(tex, clamp(ruv + vec2(0.0, 0.012), 0.0, 1.0)).rgb + Texel(tex, clamp(ruv - vec2(0.0, 0.014), 0.0, 1.0)).rgb) / 3.0;
        c.rgb = c.rgb * (1.0 - 0.15 * darken * keep) + r * wet * fres * 0.32 * keep;
    }
    return c * color;
}
]]

-- the horizon's and a point's place on screen (uv, top = 0) through the view-projection (row-major, as BattleApp:project)
function M.project(vp, x, y, z)
  if not vp then return nil end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 1e-6 then return nil end
  return cx / cw * 0.5 + 0.5, 0.5 - cy / cw * 0.5
end

-- the horizon: a point far along the camera's level forward from the eye
function M.horizon(field)
  local c = field and field.camTarget
  if not (c and field.camYaw and field.viewProj) then return -1 end
  local p, dist = field.camPitch or 0, field.camDistEff or field.camDist or 95
  local ex, ey, ez = c[1] + math.sin(field.camYaw) * math.cos(p) * dist, c[2] + math.sin(p) * dist, c[3] + math.cos(field.camYaw) * math.cos(p) * dist
  local fx, fz = -math.sin(field.camYaw), -math.cos(field.camYaw)
  local _, v = M.project(field.viewProj, ex + fx * 30000, ey, ez + fz * 30000)
  return v or -1
end

-- Wes's box on screen (uv): feet to head, a margin
function M.protect(field)
  local pl = field and field.player
  local vp = field and field.viewProj
  if not (pl and vp) then return { -1, -1, -1, -1 } end
  local u1, v1 = M.project(vp, pl.x, pl.y, pl.z)
  local u2, v2 = M.project(vp, pl.x, pl.y + 26, pl.z)
  if not (u1 and u2) then return { -1, -1, -1, -1 } end
  local h = math.abs(v1 - v2)
  local w = math.max(0.03, h * 0.9)
  return { math.min(u1, u2) - w, math.min(v1, v2) - h * 0.35, math.max(u1, u2) + w, math.max(v1, v2) + h * 0.15 }
end

-- o = { heat 0..1, pool 0..1, wet 0..1, darken 0..1, haze = { r, g, b }, t }
function M.run(field, vw, vh, o)
  if M.OFF then return false end
  if (o.heat or 0) <= 0.01 and (o.pool or 0) <= 0.01 and (o.wet or 0) <= 0.01 and (o.darken or 0) <= 0.01 then return false end
  local g = love.graphics
  local cur = g.getCanvas()
  if type(cur) == "table" then cur = cur[1] and (cur[1].texture or cur[1]) or nil end
  if not cur or type(cur) ~= "userdata" then M.stats.skipped = M.stats.skipped + 1; return false end
  local t0 = love.timer.getTime()
  if not shader then
    local ok, sh = pcall(g.newShader, SRC)
    shader = ok and sh or false
    if not ok then M.lastError = tostring(sh) end
  end
  if not shader then return false end
  if not noise then noise = require("src.colosseum.plus.weather.Ambience").makeNoise() end
  local w, h = cur:getDimensions()
  if not copy or copy:getWidth() ~= w or copy:getHeight() ~= h then
    if copy then copy:release() end
    copy = g.newCanvas(w, h, { dpiscale = 1 })
    copy:setFilter("linear", "linear")
  end
  g.push("all")
  g.origin()
  g.setShader()
  g.setDepthMode("always", false)
  g.setBlendMode("replace", "premultiplied")
  g.setCanvas(copy)
  g.setColor(1, 1, 1, 1)
  g.draw(cur, 0, 0)
  g.setCanvas(cur)
  g.setShader(shader)
  shader:send("noiseTex", noise)
  shader:send("time", o.t or love.timer.getTime())
  shader:send("heat", o.heat or 0)
  shader:send("pool", o.pool or 0)
  shader:send("horizon", M.horizon(field))
  shader:send("protect", M.protect(field))
  shader:send("wet", o.wet or 0)
  shader:send("darken", o.darken or 0)
  shader:send("amp", M.AMP * (w >= 1600 and 1.0 or 1.0))
  shader:send("haze", o.haze or { 1, 0.97, 0.9 })
  shader:send("skyLow", o.skyLow or o.haze or { 0.95, 0.93, 0.85 })
  shader:send("skyTop", o.skyTop or { 0.7, 0.78, 0.86 })
  g.draw(copy, 0, 0)
  g.pop()
  M.stats.runs = M.stats.runs + 1
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  return true
end

return M
