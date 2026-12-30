-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SANDSTORM ON SCREEN (CPLUS-FXPOLISH-3, -- cpfxp3). weather/Ambience.drawHaze (a storm on a road) and desert/DesertStorm.draw3d
-- (the deep desert's wall) laid seven flat layers over the whole picture (rectangles and a stretched noise tile): an even orange
-- tint in which nothing moved, and with the next-gen anti-aliasing on the little that did was averaged away. Both now only say how
-- strong the storm is (M.put); ONE pass over the finished picture (M.late, after the anti-aliasing) paints it:
--   * the air thickens with the DISTANCE of what stands behind it (the frame's own depth): the far land goes under, the ground at
--     Wes's feet stays readable;
--   * three curtains of driven sand at 45, 130 and 380 u, each moving at the speed its distance asks for, each only in front of what
--     is farther away than itself;
--   * snakes of sand crawling over the ground with the wind; gusts that pass through all of it, dark and light;
--   * Wes and what he holds keep a clearer patch: at most BODY of him is ever covered.
-- No table is made per frame. M.OFF = true (or FieldFx.OFF) gives the old layers back.

local M = {}
M.OFF = false
M.BODY = 0.42 -- the most of Wes that is covered
M.stats = { draws = 0, err = nil }

local sqrt, sin, cos, min, max, abs = math.sqrt, math.sin, math.cos, math.min, math.max, math.abs

M.SHADER = [[
uniform Image noiseTex;
uniform highp sampler2D depthTex;
uniform highp vec4 lens;     // depth -> distance (a, b), the half view's tangents
uniform highp vec3 eye;
uniform highp vec3 camR;
uniform highp vec3 camU;
uniform highp vec3 camF;
uniform highp vec4 blow;     // the wind on the ground (x, z), the way blown so far (u), the clock
uniform highp vec4 roll;     // the three curtains' way across the view (tiles), the gusts' phase
uniform vec3 dust;
uniform vec4 power;          // the storm, the wall, the eye's height over the ground (0: the depth picture is there), low
uniform vec4 body;           // Wes on the picture: centre, half size
vec4 effect(vec4 color, Image tex, vec2 tuv, vec2 sc)
{
    highp vec2 uv = tuv;
    highp vec2 q = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0) * lens.zw; // tangents: the same at every picture size
    float k = power.x, th = power.y;
    highp float w;
    if (power.z < 0.5) { highp float z = Texel(depthTex, uv).r * 2.0 - 1.0; w = clamp(abs(lens.y) / max(0.000001, abs(z - lens.x)), 1.0, 6000.0); }
    else { highp float down = -(camF.y + camR.y * q.x + camU.y * q.y); w = down > 0.01 ? min(6000.0, power.z / down) : 6000.0; }
    highp vec3 ray = camF + camR * q.x + camU * q.y;
    highp vec3 p = eye + ray * w;

    // gusts: long soft fronts that travel over the picture
    float gust = Texel(noiseTex, vec2(q.x * 0.21 - roll.w, q.y * 0.13 + roll.w * 0.21)).a;
    float front = 0.62 + 0.76 * gust;

    // the air between the eye and what stands there
    float reach = mix(620.0, 150.0, max(k * 0.45, th));
    float air = 1.0 - exp(-w / reach * front);
    float a = air * min(0.96, 0.80 * k + 0.97 * th);
    vec3 c = dust * (0.90 + 0.14 * gust);

    // the far curtain, the middle one, the near one: long rags of sand, stretched along the wind
    highp float lean = q.y + q.x * 0.10;
    float s3 = Texel(noiseTex, vec2(q.x * 1.10 - roll.z, lean * 4.6 + 0.31 + sin(q.x * 2.1 + blow.w * 0.6) * 0.05)).a;
    float s2 = Texel(noiseTex, vec2(q.x * 0.52 - roll.y, lean * 2.5 + 0.77 + sin(q.x * 1.3 - blow.w * 0.9) * 0.06)).a;
    float s1 = Texel(noiseTex, vec2(q.x * 0.24 - roll.x, lean * 1.25 + 0.13 + sin(q.x * 0.9 + blow.w * 1.3) * 0.05)).a;
    float pw = clamp(k * 0.75 + th, 0.0, 1.0) * front;
    float t3 = smoothstep(0.34, 0.86, s3) * smoothstep(240.0, 520.0, w) * 0.70 * pw;
    float t2 = smoothstep(0.38, 0.90, s2) * smoothstep(92.0, 190.0, w) * 0.62 * pw;
    float t1 = smoothstep(0.46, 0.95, s1 * 0.75 + s3 * 0.25) * smoothstep(30.0, 62.0, w) * 0.50 * pw;
    vec3 light = min(vec3(1.0), dust * vec3(1.26, 1.24, 1.18)), dark = dust * vec3(0.78, 0.73, 0.68);
    c = mix(c, light, t3 / max(0.001, t3 + a * (1.0 - t3))); a = a + t3 * (1.0 - a);
    c = mix(c, mix(dark, light, s3), t2 / max(0.001, t2 + a * (1.0 - t2))); a = a + t2 * (1.0 - a);
    c = mix(c, light, t1 / max(0.001, t1 + a * (1.0 - t1))); a = a + t1 * (1.0 - a);

    // snakes of sand over the ground (what lies below the eye), gone where one would be thinner than a pixel
    if (power.w < 0.5 && ray.y < -0.02) {
        highp vec2 g = vec2(dot(p.xz, blow.xy) - blow.z, dot(p.xz, vec2(-blow.y, blow.x)));
        float n1 = Texel(noiseTex, vec2(g.x * 0.0016, g.y * 0.0105 + sin(g.x * 0.011) * 0.035)).a;
        float n2 = Texel(noiseTex, vec2(g.x * 0.0041 + 0.4, g.y * 0.0270 + sin(g.x * 0.017 + 2.0) * 0.05)).a;
        float s = smoothstep(0.50, 0.80, n1 * 0.62 + n2 * 0.38) * (1.0 - smoothstep(260.0, 620.0, w)) * smoothstep(24.0, 60.0, w);
        s *= 0.55 * clamp(k + th, 0.0, 1.0) * front;
        c = mix(c, light, s / max(0.001, s + a * (1.0 - s))); a = a + s * (1.0 - a);
    }
    // the clearer patch round Wes
    vec2 o = (uv - body.xy) / max(vec2(0.001), body.zw);
    float on = 1.0 - smoothstep(0.55, 1.15, length(o));
    a = mix(a, min(a, body.w > 0.0 ? BODY : 1.0), on);
    a = clamp(a, 0.0, 0.97);
    return vec4(c * a, a);
}
]]

local gpu, dead
local wait = { on = false, k = 0, th = 0, side = 0, fwd = 0, wx = 1, wz = 0, r = 1, g = 1, b = 1, mask = nil }
local run = { x1 = 0, x2 = 0, x3 = 0, g = 0, way = 0, t = 0 }

function M.kit()
  if gpu or dead then return gpu end
  local ok, r = pcall(function()
    local g = love.graphics
    return { sh = g.newShader((M.SHADER:gsub("BODY", ("%.3f"):format(M.BODY)))), noise = require("src.colosseum.plus.weather.Ambience").makeNoise(),
      px = g.newImage(love.image.newImageData(1, 1)),
      lens = { 0, 0, 1, 1 }, eye = { 0, 0, 0 }, r = { 0, 0, 0 }, u = { 0, 0, 0 }, f = { 0, 0, 0 }, blow = { 1, 0, 0, 0 }, roll = { 0, 0, 0, 0 },
      dust = { 1, 1, 1 }, power = { 0, 0, 0, 0 }, body = { -9, -9, 0.001, 0 } }
  end)
  if ok then gpu = r else dead = true; M.stats.err = tostring(r) end
  return gpu
end
function M.on()
  local K = package.loaded["src.colosseum.plus.fx.FieldFx"]
  return not M.OFF and not (K and K.OFF) and love and love.graphics and M.kit() ~= nil
end

-- a storm asks to be painted this frame: k = the road's storm 0..1, th = the deep desert's wall 0..1 (either may be nil), the wind's
-- share across the view and its way on the ground, the dust's colour in the light of the hour, mask(vw, vh) = drawn over it (goggles)
function M.put(k, th, side, wx, wz, r, g, b, mask)
  local w = wait
  if not w.on then
    w.k, w.th, w.mask = 0, 0, nil
    local Gx = package.loaded["src.colosseum.render.gfx.Gfx"] -- (kept now: the frame's record is gone once the 3D pass is finished)
    local fr = Gx and Gx.frame
    w.depth, w.owner = fr and fr.ng and fr.depth or nil, fr and fr.owner or nil
  end
  w.on = true
  w.k, w.th = max(w.k, k or 0), max(w.th, th or 0)
  w.side, w.wx, w.wz, w.r, w.g, w.b, w.mask = side, wx, wz, r, g, b, mask or w.mask
end

-- the depth texture's value -> distance: clip z = a * w + b
function M.lensOf(vp, out)
  local r3, r4 = vp[13], 13
  if abs(vp[14]) > abs(r3) then r3, r4 = vp[14], 14 end
  if abs(vp[15]) > abs(r3) then r3, r4 = vp[15], 15 end
  local a = vp[r4 - 4] / r3
  out[1], out[2] = a, vp[12] - a * vp[16]
  out[3] = 1 / max(0.05, sqrt(vp[1] * vp[1] + vp[2] * vp[2] + vp[3] * vp[3]))
  out[4] = 1 / max(0.05, sqrt(vp[5] * vp[5] + vp[6] * vp[6] + vp[7] * vp[7]))
  return out
end

local function project(vp, x, y, z)
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw < 1 then return nil end
  return (vp[1] * x + vp[2] * y + vp[3] * z + vp[4]) / cw * 0.5 + 0.5, 0.5 - (vp[5] * x + vp[6] * y + vp[7] * z + vp[8]) / cw * 0.5
end

-- over the finished picture (Weather2's drawScreen wrap), the room's canvas bound
function M.late(field, vw, vh)
  local w = wait
  if not w.on then return false end
  w.on = false
  local G = M.kit()
  local vp = field and field.viewProj
  local c = field and field.camTarget
  if not (G and vp and c and field.camYaw) then return false end
  local dt = min(0.05, love.timer.getDelta())
  local K = min(1, w.k + w.th)
  -- the curtains cross the view as fast as sand at their distance would (tiles / s), a slow drift even with the wind in the eye
  local s = w.side
  if abs(s) < 0.25 then s = s < 0 and -0.25 or 0.25 end
  run.x1 = (run.x1 + s * dt * (0.55 + 0.5 * K)) % 64
  run.x2 = (run.x2 + s * dt * (0.62 + 0.5 * K)) % 64
  run.x3 = (run.x3 + s * dt * (0.50 + 0.4 * K)) % 64
  run.g = (run.g + s * dt * 0.085) % 64
  run.way = (run.way + dt * (120 + 170 * K)) % 100000
  run.t = (run.t + dt) % 6283.18
  local g = love.graphics
  local yaw, pit, dist = field.camYaw, field.camPitch or 0, field.camDistEff or field.camDist or 95
  local cp, sp, cy, sy = cos(pit), sin(pit), cos(yaw), sin(yaw)
  G.eye[1], G.eye[2], G.eye[3] = c[1] + sy * cp * dist, c[2] + sp * dist, c[3] + cy * cp * dist
  G.r[1], G.r[2], G.r[3] = cy, 0, -sy
  G.f[1], G.f[2], G.f[3] = -sy * cp, -sp, -cy * cp
  G.u[1], G.u[2], G.u[3] = -sy * sp, cp, -cy * sp
  M.lensOf(vp, G.lens)
  G.blow[1], G.blow[2], G.blow[3], G.blow[4] = w.wx, w.wz, run.way, run.t
  G.roll[1], G.roll[2], G.roll[3], G.roll[4] = run.x1, run.x2, run.x3, run.g
  G.dust[1], G.dust[2], G.dust[3] = w.r, w.g, w.b
  local depth = w.owner == field and w.depth or nil
  w.depth, w.owner = nil, nil
  M.stats.depth = depth and (M.stats.depth or 0) + 1 or 0
  local low = false
  do local W = package.loaded["src.colosseum.plus.weather.Weather"]; low = W and W.quality and W.quality() == "low" or false end
  G.power[1], G.power[2], G.power[3], G.power[4] = w.k, w.th, depth and 0 or max(12, G.eye[2] - (field.player and field.player.y or c[2] - 9)), low and 1 or 0 -- (no next-gen: no depth to read, the land is taken as level)
  local p = field.player
  local bo = G.body
  bo[1], bo[2], bo[3], bo[4] = -9, -9, 0.001, 0
  if p and not field.playerHidden then
    local u1, v1 = project(vp, p.x, p.y, p.z)
    local u2, v2 = project(vp, p.x, p.y + 21, p.z)
    if u1 and u2 then local h = abs(v1 - v2) * 0.5; bo[1], bo[2], bo[3], bo[4] = (u1 + u2) / 2, (v1 + v2) / 2, max(0.012, h * 0.62 * vh / vw), max(0.02, h * 1.12) end
  end
  g.push("all")
  g.origin()
  g.setDepthMode("always", false)
  g.setBlendMode("alpha", "premultiplied")
  g.setColor(1, 1, 1, 1)
  local sh = G.sh
  g.setShader(sh)
  sh:send("noiseTex", G.noise)
  sh:send("depthTex", depth or G.px)
  sh:send("lens", G.lens); sh:send("eye", G.eye); sh:send("camR", G.r); sh:send("camU", G.u); sh:send("camF", G.f)
  sh:send("blow", G.blow); sh:send("roll", G.roll); sh:send("dust", G.dust); sh:send("power", G.power); sh:send("body", bo)
  g.draw(G.px, 0, 0, 0, vw, vh)
  g.pop()
  if w.mask then w.mask(vw, vh) end
  M.stats.draws = M.stats.draws + 1
  return true
end

return M
