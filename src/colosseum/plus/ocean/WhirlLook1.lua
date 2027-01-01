-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ocean1 (OCEAN-SURFACE, 2026-12-31; user: "revamp the whirlpools as well making them look better"): THE WHIRLPOOLS, remade.
-- Before: five flat rings of ever darker blue lying on the sea and thin additive strips over them. Now:
--   * a REAL FUNNEL sunk into the sea. The sea bed lies right under the water, so a sunk mesh would be hidden by it: the pool is one flat
--     piece at the water's level whose pixels look INTO the funnel (the eye's ray is walked down to its wall) - the near lip hides the near
--     wall, the far wall stands up, the bottom goes black, right from every side and height;
--   * foam arms that wind inward and turn with the water (the way OceanWhirl.flow carries Wes), broken by grain; a second, finer set;
--     a white, ragged lip at the reach r (where the pull begins); faint curved streaks outside it lead the eye in;
--   * spray and mist off the lip and a low cloud over the middle (fx/FieldFx), planks, weed and a cask going round (solid, turning);
--   * a low roar (the disc's fountain loop by id, by distance).
-- The rules (pull, spin, core, where he is thrown out) are OceanWhirl's and untouched. M.calm(id, s) lets one die down: it fills up, slows
-- and its foam spreads out over s seconds (and M.wake(id) brings it back). No field move in the game stills a whirlpool today; the call is
-- there for one. M.OFF = true: the old rings.

local M = {}
M.OFF = false
M.stats = { draws = 0, debris = 0, mist = 0, err = nil }
M.DEEP = 0.46      -- the funnel's depth as a share of its reach
M.OUT = 1.32       -- the piece reaches this far past the reach (streaks, foam scraps)
M.SOUND_ID, M.SOUND_NEAR = 0x2C, 420
local sin, cos, pi, floor, sqrt, max, min, atan2 = math.sin, math.cos, math.pi, math.floor, math.sqrt, math.max, math.min, math.atan2
local SG = require("src.colosseum.plus.water.SeaGlsl1")

M.SHADER = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
varying LOVE_HIGHP_OR_MEDIUMP vec4 vPool; // xy = place in the pool (1 = its reach), z = reach u, w = strength
varying LOVE_HIGHP_OR_MEDIUMP vec2 vSeed;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vPool = vec4(VertexTexCoord.xy, VertexColor.r * 512.0, VertexColor.a);
    vSeed = vec2(VertexColor.g, VertexColor.b * 4.0);
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
]] .. SG.PRECISION .. SG.GLSL .. [[
uniform vec3 eye;
uniform float deepK;
#ifdef SEA_LOW
#define SEA_STEP 0.85
#else
#define SEA_STEP 0.62
#endif
float wall(float r, float k) { float u = clamp(1.0 - r, 0.0, 1.0); return -deepK * k * (u * u * (0.35 + 0.65 * u) + 0.30 * smoothstep(0.80, 1.0, u)); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 q = vPool.xy;
    float r0 = length(q);
    if (r0 > 1.32) discard;
    float k = vPool.w;
    vec3 toEye = eye - vWorld;
    float dist = length(toEye / 1024.0) * 1024.0;
    vec3 V = toEye / max(dist, 0.001);
    // down the eye's ray to the funnel's wall
    vec3 p = vec3(q.x, 0.0, q.y);
    vec3 dir = -V;
    dir.y = min(dir.y, -0.02);
#ifdef SEA_LOW
    for (int i = 0; i < 6; i++) {
#else
    for (int i = 0; i < 18; i++) {
#endif
        float gap = p.y - wall(length(p.xz), k);
        p += dir * max(gap * SEA_STEP, 0.0);
    }
    float r = length(p.xz);
    float down = clamp(-p.y / max(deepK * k, 0.001), 0.0, 1.0);   // 0 at the lip .. 1 at the bottom
    float ang = atan(p.z, p.x);
    float lr = log(r + 0.045);
    float spin = vSeed.y;
    float turn = t * spin * 0.80;
    // the water's grain, dragged round and in
    vec2 g1 = vec2((ang - turn) * 0.4774648, lr * 0.55 + t * 0.10);
    vec2 g2 = vec2((ang - turn * 1.35) * 0.7957747 + lr * 0.9, lr * 0.9 + t * 0.16);
    vec4 n1 = Texel(waveTex, g1 + vSeed.x);
    vec4 n2 = Texel(waveTex, g2 + vSeed.x * 3.1);
    float grain = n1.a * 0.55 + n2.a * 0.45;
    // the arms: 5 broad ones wound inward, 11 thin threads between
    float ph = 5.0 * (ang - turn) - 6.4 * lr + (n1.b - 0.5) * 2.4;
    float arm = smoothstep(0.46, 1.04, sin(ph) * 0.5 + 0.5 + (grain - 0.5) * 0.65);
    float ph2 = 11.0 * (ang - turn * 1.2) - 12.0 * lr + (n2.b - 0.5) * 2.0;
    float thr = smoothstep(0.74, 1.05, sin(ph2) * 0.5 + 0.5 + (grain - 0.5) * 0.7);

    // the wall's slope, for light
    float u = clamp(1.0 - r, 0.0, 1.0);
    float sl = deepK * k * (2.0 * u * 0.35 + 1.95 * u * u) * step(r, 1.0);
    vec2 rad = p.xz / max(r, 0.001);
    vec2 bump = (n1.rg - 0.5) * 0.9 + vec2(cos(ph) * 0.10, 0.0);
    vec3 N = normalize(vec3(-rad.x * sl * 1.6 + bump.x * 0.5, 1.0, -rad.y * sl * 1.6 + bump.y * 0.5));
    vec3 lit = amb + sunCol * max(0.0, dot(N, sunDir)) * 0.8;

    vec3 lip = vec3(0.10, 0.46, 0.55);
    vec3 midc = vec3(0.03, 0.22, 0.35);
    vec3 pit = vec3(0.004, 0.020, 0.045);
    vec3 col = mix(lip, midc, smoothstep(0.02, 0.38, down));
    col = mix(col, pit, smoothstep(0.35, 0.92, down));
    col += vec3(0.03, 0.12, 0.12) * (n1.b - 0.5) * (1.0 - down);
    col *= lit;
    vec3 R = reflect(-V, N); R.y = abs(R.y);
    float F = 0.03 + 0.55 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 5.0);
    col = mix(col, mix(horizon, skyTop, clamp(R.y * 1.5, 0.0, 1.0)), F * (1.0 - down));
    col += sunCol * pow(max(dot(R, sunDir), 0.0), 40.0) * 0.45 * (1.0 - down);

    float inK = smoothstep(0.03, 0.22, r);
    float foam = arm * (0.30 + 0.62 * smoothstep(0.10, 0.75, r)) * inK;
    foam = max(foam, thr * 0.55 * inK);
    foam *= smoothstep(1.02, 0.90, r) + 0.55 * step(0.90, r);
    // the ragged white lip
    float lipR = r0 + (n1.a - 0.5) * 0.10 + (n2.b - 0.5) * 0.05;
    float rim = smoothstep(0.84, 0.95, lipR) * smoothstep(1.10, 0.99, lipR);
    foam = max(foam, rim * smoothstep(0.24, 0.66, grain + rim * 0.30));
    // churned froth low in the pit, where it is swallowed
    foam = max(foam, smoothstep(0.17, 0.09, r) * smoothstep(0.45, 0.75, n2.a) * 0.45);
    foam = clamp(foam * (0.35 + 0.65 * k), 0.0, 0.96);
    vec3 fc = vec3(0.93, 0.97, 0.98) * (amb * 1.05 + sunCol * 0.7) * (1.0 - 0.72 * smoothstep(0.15, 0.95, down));
    col = mix(col, fc, foam);
    // outside the lip only scraps of foam, streaming in, lie on the sea
    float a = smoothstep(1.06, 0.92, lipR);
    float out1 = smoothstep(1.32, 1.02, r0) * arm * smoothstep(0.40, 0.70, grain) * 0.75;
    a = max(a, max(foam * smoothstep(1.32, 1.05, r0), out1)) * smoothstep(0.0, 0.25, k);
    if (r0 > 1.0) col = mix(col, fc, 0.6);
    return vec4(col, a);
}
#endif
]]

local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local shaders = {}
local function getShader(low)
  local k = low and 1 or 2
  if shaders[k] == nil then
    local ok, sh = pcall(love.graphics.newShader, (low and "#define SEA_LOW 1\n" or "") .. M.SHADER)
    shaders[k] = ok and sh or false
    if not ok then M.stats.err = tostring(sh) end
  end
  return shaders[k] or nil
end
function M.lowNow() return require("src.colosseum.plus.water.WakeMap1").isLow() end -- waterspeed
function M.on() return not M.OFF and not SG.OFF and love and love.graphics and getShader(M.lowNow()) ~= nil end

-- ---- strength (pure): 1 = as the rules have it; a calmed one falls to 0 over s seconds, a woken one comes back ------------
M.calmed = {}
function M.calm(id, now, s) M.calmed[id] = { t = now or 0, s = s or 4, to = 0, from = M.strength(id, now) } end
function M.wake(id, now, s) if M.calmed[id] then M.calmed[id] = { t = now or 0, s = s or 3, to = 1, from = M.strength(id, now) } end end
function M.strength(id, now)
  local c = M.calmed[id]
  if not c then return 1 end
  local u = max(0, min(1, ((now or 0) - c.t) / max(0.01, c.s)))
  u = u * u * (3 - 2 * u)
  return c.from + (c.to - c.from) * u
end

-- the pools' piece (pure): { x y z, u v, reach / 512, seed, spin / 4, strength } - a fan of 28 with a ring more for the outside
function M.verts(whirls, y, now)
  local v = {}
  for i, w in ipairs(whirls or {}) do
    local R, S = w.r, 28
    local k = M.strength(w.id, now)
    local c = { R / 512, (i * 0.37) % 1, (w.spin or 1.6) / 4 * (0.35 + 0.65 * k), k }
    if k > 0.01 then
      local function P(u, z) return { w.x + u * R, y, w.z + z * R, u, z, c[1], c[2], c[3], c[4] } end
      local E = M.OUT / cos(pi / S)
      for s = 0, S - 1 do
        local a, b = s / S * 2 * pi, (s + 1) / S * 2 * pi
        v[#v + 1] = P(0, 0); v[#v + 1] = P(cos(a) * E, sin(a) * E); v[#v + 1] = P(cos(b) * E, sin(b) * E)
      end
    end
  end
  return v
end

-- what goes round in it (pure): { x, y, z, yaw, tip, kind, s } - planks, weed, a cask; the near ones faster, riding the lip's inner slope
function M.debris(whirls, t, y, low)
  local out = {}
  for i, w in ipairs(whirls or {}) do
    local k = M.strength(w.id, t)
    for n = 1, low and 2 or 5 do
      local h = (sin(i * 12.9898 + n * 78.233) * 43758.5453) % 1
      local rr = 0.80 + 0.15 * h
      local a = n / 5 * 2 * pi + h * 1.1 + t * (w.spin or 1.6) * (0.55 - 0.30 * h) * (0.3 + 0.7 * k)
      local bob = sin(t * 2.1 + n * 1.9 + i) * 0.5
      out[#out + 1] = { w.x + cos(a) * w.r * rr, y + 0.5 + bob, w.z + sin(a) * w.r * rr, a, 0.16 * sin(t * 1.7 + n), (n + i) % 3, 0.8 + 0.5 * h }
    end
  end
  return out
end

local mesh, meshN, meshKey
-- waterspeed: the points of what goes round are kept from frame to frame (they were 180 KB of new tables a frame at the shoals)
local DV, dvN = {}, 0
local CX, CY, CZ = {}, {}, {}
local FACES = { -- four corners (1 + (x > 0) + 2 (y > 0) + 4 (z > 0)) and how light the first and last two are
  { 3, 4, 8, 7, 1, 1 }, { 5, 6, 8, 7, 0.7, 0.8 }, { 1, 2, 4, 3, 0.6, 0.7 }, { 2, 6, 8, 4, 0.65, 0.75 }, { 1, 5, 7, 3, 0.65, 0.75 },
}
local ORDER = { 1, 2, 3, 1, 3, 4 }
local function box(x, y, z, hx, hy, hz, yaw, tip, c)
  local cy, sy, ct, st = cos(yaw), sin(yaw), cos(tip), sin(tip)
  for i = 0, 7 do
    local a, b, d = i % 2 * 2 - 1, floor(i / 2) % 2 * 2 - 1, floor(i / 4) * 2 - 1
    local X, Z = a * hx * ct, d * hz
    CX[i + 1], CY[i + 1], CZ[i + 1] = x + X * cy - Z * sy, y + b * hy + a * hx * st, z + X * sy + Z * cy
  end
  for f = 1, 5 do
    local F = FACES[f]
    for o = 1, 6 do
      local m = ORDER[o]
      local i, k = F[m], m < 3 and F[5] or F[6]
      dvN = dvN + 1
      local q = DV[dvN]; if not q then q = { 0, 0, 0, 0, 0, 0, 0, 0, 1 }; DV[dvN] = q end
      q[1], q[2], q[3], q[6], q[7], q[8] = CX[i], CY[i], CZ[i], c[1] * k, c[2] * k, c[3] * k
    end
  end
end
local WOOD, WET, WEED, CASK, IRON = { 0.52, 0.38, 0.25 }, { 0.36, 0.27, 0.19 }, { 0.20, 0.33, 0.14 }, { 0.46, 0.30, 0.17 }, { 0.25, 0.24, 0.23 }
function M.debrisVerts(whirls, t, y, low)
  dvN = 0
  for _, d in ipairs(M.debris(whirls, t, y, low)) do
    local x, yy, z, a, tip, kind, s = d[1], d[2], d[3], d[4] + pi / 2, d[5], d[6], d[7]
    if kind == 0 then box(x, yy, z, 6.5 * s, 0.5, 1.5 * s, a, tip, WOOD)
    elseif kind == 1 then -- a cask: three staggered boxes, near enough round from the saddle
      box(x, yy + 0.6, z, 3.4 * s, 1.0 * s, 2.3 * s, a, tip, CASK); box(x, yy + 0.6, z, 3.1 * s, 2.0 * s, 1.5 * s, a, tip, CASK); box(x, yy + 0.6, z, 1.0 * s, 2.15 * s, 1.7 * s, a, tip, IRON)
    else
      box(x, yy, z, 4.4 * s, 0.35, 0.8 * s, a, tip, WET); box(x + 1.5, yy + 0.1, z + 1.0, 3.0 * s, 0.3, 0.7 * s, a + 0.7, -tip, WEED); box(x - 1.0, yy + 0.1, z - 1.2, 3.4 * s, 0.3, 0.6 * s, a - 0.5, tip, WEED)
    end
  end
  for i = #DV, dvN + 1, -1 do DV[i] = nil end
  return DV -- (the same list every time)
end

-- the draw (ocean/OceanLook.draw3d, after the lake): -> true when it has drawn them
function M.draw(st, f, oc, vp, t, y, solid) -- solid(verts): OceanLook's lit solid pass
  local ws = oc.whirls
  if not ws or #ws == 0 then return true end
  if not M.on() then return false end
  local low = M.lowNow()
  local sh = getShader(low)
  local g = love.graphics
  local key = tostring(ws) .. y
  local moving = false
  for _, w in ipairs(ws) do local c = M.calmed[w.id]; if c and t - c.t < c.s + 0.2 then moving = true end end
  if key ~= meshKey or moving or not mesh then
    local v = M.verts(ws, y + 0.5, t)
    if mesh then pcall(mesh.release, mesh); mesh = nil end
    meshN = #v; meshKey = key
    if #v > 0 then mesh = g.newMesh(FMT, v, "triangles", "static") end
  end
  if mesh then
    g.setShader(sh)
    sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
    sh:send("flipY", -1)
    SG.sendLight(sh, st and st.light or {}, oc, t, 0.3)
    local ex, ey, ez = SG.eyeOf(f)
    SG.send(sh, "eye", { ex or 0, ey or 300, ez or 0 })
    SG.send(sh, "deepK", M.DEEP)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
    g.draw(mesh)
  end
  local dv = M.debrisVerts(ws, t, y, low)
  M.stats.debris = #dv
  if #dv > 0 and solid then solid(dv) end
  M.mist(ws, t, y, low)
  M.stats.draws = M.stats.draws + 1
  return true
end

-- spray off the lip, a low cloud over the pit
function M.mist(ws, t, y, low)
  local K = require("src.colosseum.plus.fx.FieldFx")
  if not K.on() then return end
  local n = 0
  for i, w in ipairs(ws) do
    local k = M.strength(w.id, t)
    local N = low and 3 or 12
    if k > 0.05 then
      for q = 1, N do
        local h = (sin(i * 37.7 + q * 12.9898) * 43758.5453) % 1
        local life = 1.6 + h
        local u = (t / life + h * 7) % 1
        local a = q / N * 2 * pi + h * 0.8 + t * (w.spin or 1.6) * 0.42
        local R = w.r * (0.97 + 0.07 * u)
        K.sprite("mist", w.x + cos(a) * R, y + 2 + u * 9, w.z + sin(a) * R, (9 + 6 * h) * (w.r / 100), u, 0.93, 0.97, 1, 0.72 * k, q + i * 40, 0, 0, 0, u * life)
        if not low and q % 2 == 0 then
          local tx, tz = -sin(a), cos(a)
          K.sprite("water", w.x + cos(a) * R + tx * 14 * u, y + 1 + 26 * u * (1 - u), w.z + sin(a) * R + tz * 14 * u, 0.7 + 0.5 * h, u, 0.92, 0.97, 1, 0.9 * k, q + i * 90, tx * 16, 26 * (1 - 2 * u), tz * 16)
        end
        n = n + 1
      end
      for q = 1, low and 1 or 3 do
        local h = (sin(i * 17.3 + q * 5.17) * 43758.5453) % 1
        local u = (t / (3.4 + h) + h) % 1
        K.sprite("mist", w.x + (h - 0.5) * w.r * 0.5, y + 4 + u * 26, w.z + (0.5 - h) * w.r * 0.4, w.r * (0.20 + 0.10 * h), u, 0.80, 0.90, 0.96, 0.42 * k, q + i * 140, 0, 0, 0, u * 3)
      end
    end
  end
  M.stats.mist = n
end

-- the roar (ocean/OceanField's tick through OceanWhirl): louder the nearer the lip
function M.sound(f, oc, now)
  if M.OFF or not (f and f.player) then return M.hush() end
  local best = 1e9
  local kk = 0
  for _, w in ipairs(oc and oc.whirls or {}) do
    local d = sqrt((f.player.x - w.x) ^ 2 + (f.player.z - w.z) ^ 2) - w.r
    if d < best then best = d; kk = M.strength(w.id, now) end
  end
  local vol = (1 - max(0, min(1, best / M.SOUND_NEAR))) ^ 1.5 * kk
  pcall(function()
    local A = require("src.colosseum.ColosseumAudio")
    if vol > 0.01 then
      if not M.soundOn or not A.isPlaying(M.SOUND_ID) then M.soundOn = A.play(M.SOUND_ID, f.cache) and true or false end
      if M.soundOn then A.setVolume(M.SOUND_ID, vol * 0.55) --[[ water2: was 0.85: as loud as Phenac's fountain at one's feet ]] end
    else M.hush() end
  end)
  M.stats.vol = vol
end
function M.hush()
  if M.soundOn then pcall(function() require("src.colosseum.ColosseumAudio").stop(M.SOUND_ID) end); M.soundOn = false end
end

return M
