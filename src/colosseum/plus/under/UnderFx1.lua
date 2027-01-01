-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- under1: THE WORLD BELOW THE WATER, drawn (settings: under/UnderLook1, one line per room; the swim, breath and vents: hm/HmUnderwater).
--   * THE WATER PASS (a frame with a readable depth picture): light that moves over floor AND walls in the world (it was glued to the
--     screen), beams from above, a haze that goes from clear turquoise to dark blue with distance and depth, nothing black outside a room;
--   * no depth picture (LOW, phones, old GPUs): the moving light as one additive skin on the floor round Wes and a soft colour wash;
--   * PLANTS that sway and bend away from Wes: the library's weeds and kelp (UnderLook1.SWAY) baked per cell into one mesh, and a meadow
--     of small sea grass grown here (no pictures, no disc data);
--   * FISH: small shoals that dart away when he comes; THE WAY UP: a bright column of light with rising bubbles over every shaft;
--   * the music is muffled down here (ColosseumMusic.muffle).
-- M.OFF = true: everything as before under1. Env UNDER1=0 too.
local Look = require("src.colosseum.plus.under.UnderLook1")
local M = { OFF = false, NO_DEPTH = false }
if os and os.getenv and os.getenv("UNDER1") == "0" then M.OFF = true end
M.stats = { frames = 0, pass = 0, skin = 0, plants = 0, plantDraws = 0, grass = 0, cells = 0, fish = 0, darts = 0, beams = 0, err = nil }
local sin, cos, floor, sqrt, min, max, abs, pi = math.sin, math.cos, math.floor, math.sqrt, math.min, math.max, math.abs, math.pi
local function hs(a, b) local n = sin(a * 12.9898 + b * 78.233) * 43758.5453; return n - floor(n) end
M.hash = hs

local function HU() return require("src.colosseum.plus.hm.HmUnderwater") end
function M.on(f) return not M.OFF and f and HU().isUnder(f) or false end
local lowT, lowV = -1e9, false
function M.low()
  local t = love.timer and love.timer.getTime() or 0
  if t - lowT > 1 or t < lowT then
    lowT = t
    lowV = false
    pcall(function() local e = require("src.colosseum.GfxSettings").eff(); lowV = e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6 end)
    local okP, P = pcall(require, "src.core.Platform")
    if okP and P and P.isMobile and P.isMobile() then lowV = true end
  end
  return lowV
end

-- ---- shaders ------------------------------------------------------------------------------------------------------------------
local VS = [[
varying vec3 vWorld;
#ifdef VERTEX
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
]]
M.SH_WATER = [[
uniform Image depthTex;
uniform Image causTex;
uniform mat4 invVP;
uniform vec3 eye;
uniform vec3 nearC;
uniform vec3 deepC;
uniform vec3 keep;
uniform float t;
uniform float focus;
uniform float dens;
uniform float caus;
uniform float beams;
uniform float cool;
uniform float fore;
uniform float wesY;
uniform float surfY;
uniform float baseY;
float web(vec2 p) {
    vec2 q = p + vec2(sin(p.y * 0.021 + t * 0.23), cos(p.x * 0.018 - t * 0.19)) * 9.0; // (bent: no honeycomb)
    float a = Texel(causTex, q / 138.0 + vec2(t * 0.014, t * 0.009), 0.8).r;
    float b = Texel(causTex, q.yx / 97.0 - vec2(t * 0.011, -t * 0.014), 0.8).r;
    float cloud = Texel(causTex, p / 760.0 + vec2(t * 0.003, -t * 0.002), 2.0).r;
    return (min(a, b) * 0.6 + a * b * 0.8) * (0.25 + 1.6 * smoothstep(0.10, 0.45, cloud));
}
vec4 effect(vec4 col, Image tex, vec2 uv, vec2 sc) {
    vec2 q = uv + vec2(sin(uv.y * 34.0 + t * 1.5), cos(uv.x * 28.0 + t * 1.2)) * 0.0013;
    vec3 c = Texel(tex, q).rgb;
    float z = Texel(depthTex, q).r;
    vec4 h = invVP * vec4(q.x * 2.0 - 1.0, 1.0 - q.y * 2.0, z * 2.0 - 1.0, 1.0);
    vec3 P = h.xyz / h.w;
    vec3 ray = P - eye;
    float dist = length(ray / 256.0) * 256.0;
    vec3 dir = ray / max(dist, 0.001);
    float open = step(0.99999, z);
    float k = clamp((P.y - baseY) / (surfY - baseY), 0.0, 1.0);
    k = mix(k, clamp(0.45 + dir.y * 1.6, 0.0, 1.0), open);
    vec3 water = mix(deepC, nearC, k * k * (3.0 - 2.0 * k));
    // the light that falls through the waves: on whatever stands there, fading with distance and depth
    float w = web(P.xz + P.y * vec2(0.42, 0.27));
    w = min(w * (0.45 + 0.55 * w) * 0.95 * caus, 0.34) * (1.0 - smoothstep(focus + 100.0, focus + 760.0, dist)) * (1.0 - open) * (0.25 + 0.75 * k * k);
    // under water the yellow goes first: sand turns pale and cool, coral keeps its red
    float yel = clamp((min(c.r, c.g) - c.b) * 3.2, 0.0, 1.0);
    c = mix(c, vec3(dot(c, vec3(0.34, 0.50, 0.16))) * vec3(0.90, 1.0, 1.06), yel * cool);
    vec3 lit = c * keep;
    lit += lit * w * 0.95 + nearC * w * 0.12;
    lit += water * 0.16 * (1.0 - clamp(dot(lit, vec3(0.4, 0.5, 0.3)) * 2.2, 0.0, 1.0)); // (the water's own light: no black rock down here)
    // the surface from below: bright moving panes
    float up = smoothstep(surfY - 26.0, surfY - 6.0, P.y) * (1.0 - open);
    lit = mix(lit, nearC * (0.75 + 1.5 * web(P.xz * 0.45)), up * 0.8);
    // CUT WALLS: rock that stands above the walk between the camera and Wes was a black jagged paper cut; it goes soft and blue, as things
    // close to the eye do in murky water (every underwater room has it; nothing in the room itself changes)
    float nearRock = fore * (1.0 - open) * (1.0 - smoothstep(focus * 0.72, focus * 0.97, dist)) * smoothstep(wesY + 16.0, wesY + 44.0, P.y);
    if (nearRock > 0.003) { // (still stone: its own picture lifted out of the black, with a grain of patches and cracks, in the water's light)
        vec2 rp = P.xz + P.y * vec2(0.7, -0.5);
        float gr = Texel(causTex, rp / 210.0).r * 0.7 + Texel(causTex, rp.yx / 61.0, 0.6).r * 0.5;
        float crack = 1.0 - 0.45 * smoothstep(0.55, 0.9, Texel(causTex, rp / 128.0 + vec2(0.3, 0.1)).r);
        vec3 stone = (vec3(0.105, 0.125, 0.125) + water * 0.20) * (0.55 + 0.95 * gr) * crack + c * vec3(1.5, 1.75, 1.8);
        lit = mix(lit, stone, nearRock);
    }
    float haze = 1.0 - exp(-max(0.0, dist - focus * 0.92) * dens);
    haze = max(haze, open * 0.985);
    lit = mix(lit, water, haze);
    // beams: the same waves' light hanging in the water between here and there
    if (beams > 0.001) {
        float far = min(mix(dist, 900.0, open), 900.0);
        float j = fract(sin(dot(floor(sc), vec2(12.9898, 78.233))) * 43758.5453);
        float acc = 0.0;
        for (int i = 0; i < 6; i++) {
            float s = far * (float(i) + 0.3 + 0.6 * j) / 6.0;
            vec3 R = eye + dir * s;
            vec2 g = R.xz + (R.y - surfY) * vec2(0.34, 0.22);
            float l = Texel(causTex, g / 640.0 + vec2(t * 0.006, -t * 0.004)).r;
            acc += smoothstep(0.30, 0.85, l) * clamp((R.y - baseY) / (surfY - baseY), 0.12, 1.0) * step(R.y, surfY);
        }
        lit += nearC * acc / 6.0 * beams * smoothstep(60.0, 420.0, far);
    }
    return vec4(lit, 1.0) * col;
}
]]
-- the floor's skin of light (no depth picture)
M.SH_SKIN = VS .. [[
#ifdef PIXEL
uniform Image causTex;
uniform float t;
uniform vec3 mid;
uniform vec3 nearC;
uniform float caus;
uniform float reach;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vWorld.xz + vWorld.y * vec2(0.42, 0.27);
    float a = Texel(causTex, p / 138.0 + vec2(t * 0.014, t * 0.009)).r;
    float b = Texel(causTex, p.yx / 97.0 - vec2(t * 0.011, -t * 0.014)).r;
    float w = min(a, b);
    float d = distance(vWorld.xz / 256.0, mid.xz / 256.0) * 256.0;
    return vec4((nearC * 0.6 + vec3(0.12)) * min(w * (0.45 + 0.55 * w) * 0.55 * caus, 0.22) * color.a * (1.0 - smoothstep(reach * 0.6, reach, d)), 1.0);
}
#endif
]]
M.SH_PLANT = [[
varying vec3 vWorld;
varying float vH;
#ifdef VERTEX
attribute vec3 UwSway; // height over the root, phase, how far it goes
uniform mat4 viewProj;
uniform float flipY;
uniform float t;
uniform vec3 wes;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec3 w = vertex_position.xyz;
    float h = UwSway.x;
    float k = UwSway.z * h * (h / (h + 16.0));
    float a = t * 0.85 + UwSway.y;
    w.x += k * (sin(a + h * 0.035) + 0.35 * sin(a * 2.3 + h * 0.08));
    w.z += k * 0.7 * cos(a * 0.8 + h * 0.03 + 1.3);
    vec2 d = w.xz - wes.xz;
    float r = length(d);
    float p = (1.0 - smoothstep(5.0, 24.0, r)) * (1.0 - smoothstep(26.0, 44.0, abs(w.y - wes.y))) * min(h, 20.0) * 0.42 * step(0.02, UwSway.z);
    w.xz += d / max(r, 0.6) * p;
    vWorld = w;
    vH = h;
    vec4 q = viewProj * vec4(w, 1.0);
    q.y *= flipY;
    return q;
}
#endif
#ifdef PIXEL
uniform vec3 light;
uniform vec3 fogC;
uniform vec2 fogR;
uniform vec3 eye;
uniform float glow;
uniform float t;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    if (c.a < 0.35) discard;
    float shine = glow * smoothstep(0.55, 0.80, max(c.r, max(c.g, c.b)));
    vec3 l = c.rgb * light * (0.86 + 0.14 * clamp(vH / 40.0, 0.0, 1.0));
    l = mix(l, c.rgb * (1.15 + 0.25 * sin(t * 1.3 + vWorld.x * 0.07 + vWorld.z * 0.05)), shine);
    float d = distance(vWorld / 256.0, eye / 256.0) * 256.0;
    return vec4(mix(l, fogC, clamp((d - fogR.x) / max(1.0, fogR.y - fogR.x), 0.0, 1.0) * (1.0 - 0.5 * shine)), 1.0);
}
#endif
]]
M.FISH_MAX = 14
M.SH_FISH = [[
varying float vD;
#ifdef VERTEX
attribute float UwId;
uniform mat4 viewProj;
uniform float flipY;
uniform float t;
uniform vec4 at[14];   // x, y, z, heading
uniform vec4 how[14];  // size, tail beat, pitch, -
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    int i = int(UwId + 0.5);
    vec4 A = at[i];
    vec4 B = how[i];
    vec3 v = vertex_position.xyz * B.x;
    float back = clamp(0.35 - vertex_position.x, 0.0, 1.4);
    v.z += sin(B.y + vertex_position.x * 2.2) * back * back * 0.34 * B.x;
    float cp = cos(B.z), sp = sin(B.z);
    v = vec3(v.x * cp - v.y * sp, v.x * sp + v.y * cp, v.z);
    float c = cos(A.w), s = sin(A.w);
    vec3 w = vec3(v.x * s + v.z * c, v.y, v.x * c - v.z * s) + A.xyz;
    vec4 q = viewProj * vec4(w, 1.0);
    vD = q.w;
    q.y *= flipY;
    return q;
}
#endif
#ifdef PIXEL
uniform vec3 light;
uniform vec3 fogC;
uniform vec2 fogR;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    return vec4(mix(color.rgb * light, fogC, clamp((vD - fogR.x) / max(1.0, fogR.y - fogR.x), 0.0, 1.0)), 1.0);
}
#endif
]]
-- the way up: a column of light, streaks sliding down it, soft where the floor or a rock cuts it (when the depth picture is there)
M.SH_BEAM = [[
varying vec3 vWorld;
varying vec4 vClip;
varying vec3 vN;
#ifdef VERTEX
attribute vec3 UwSway;
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vN = UwSway;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    vClip = p;
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform Image depthTex;
uniform float depthOn;
uniform vec3 eye;
uniform float t;
uniform vec3 tone;
uniform vec4 zk; // m33, m34 of the projection rows: clip z from clip w
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 v = normalize((eye - vWorld) / 256.0);
    float face = abs(dot(v.xz, vN.xz)) / max(0.001, length(v.xz));
    float s = 0.55 + 0.45 * sin(uv.x * 25.13 + sin(uv.y * 3.0 - t * 0.55) * 1.6 + t * 0.35);
    float s2 = 0.6 + 0.4 * sin(uv.x * 56.5 - t * 0.6 + uv.y * 5.0);
    float a = pow(face, 1.4) * (0.10 + 0.16 * s * s2) * smoothstep(0.0, 0.05, uv.y) * (1.0 - smoothstep(0.55, 1.0, uv.y));
    if (depthOn > 0.5) {
        vec2 n = vClip.xy / vClip.w;
        float z = Texel(depthTex, vec2(n.x * 0.5 + 0.5, 0.5 - n.y * 0.5)).r * 2.0 - 1.0;
        float there = zk.y / (z + zk.x); // view depth of what is drawn there
        a *= clamp((there - vClip.w) / 26.0, 0.0, 1.0);
    }
    return vec4(tone * a * color.a, 1.0);
}
#endif
]]
local shaders = {}
local function shader(name)
  local s = shaders[name]
  if s == nil then
    local ok, r = pcall(love.graphics.newShader, M["SH_" .. name])
    s = ok and r or false
    if not ok then M.stats.err = name .. ": " .. tostring(r):sub(1, 300); pcall(function() require("src.core.Logger").info("under1 shader %s", M.stats.err) end) end
    shaders[name] = s
  end
  return s or nil
end
M.shader = shader
local function snd(sh, k, ...) if sh:hasUniform(k) then sh:send(k, ...) end end
local function rows(m) return { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } } end

-- ---- pictures (made here): a tiling web of light --------------------------------------------------------------------------------
-- pure: the web's brightness at (u, v) in 0..1, tiling: bright where two cells of a scattered grid meet
function M.webAt(u, v)
  local N = 5
  local x, y = u * N, v * N
  local cx, cy = floor(x), floor(y)
  local d1, d2 = 9, 9
  for j = -1, 1 do for i = -1, 1 do
    local gx, gy = (cx + i) % N, (cy + j) % N
    local px, py = cx + i + 0.12 + 0.76 * hs(gx + 1, gy + 3), cy + j + 0.12 + 0.76 * hs(gx + 7, gy + 1)
    local d = sqrt((x - px) ^ 2 + (y - py) ^ 2)
    if d < d1 then d1, d2 = d, d1 elseif d < d2 then d2 = d end
  end end
  local e = max(0, 1 - (d2 - d1) / 0.62)
  return min(1, e * e * (0.55 + 0.45 * e) * 0.95 + 0.06 * (1 - min(1, d1)))
end
local web, white
local function webImage()
  if not web then
    local S = 128
    local d = love.image.newImageData(S, S)
    d:mapPixel(function(x, y) local b = M.webAt(((x + 0.5) / S + 0.018 * sin((y + 0.5) / S * 2 * pi * 2)) % 1, ((y + 0.5) / S + 0.018 * sin((x + 0.5) / S * 2 * pi * 2)) % 1); return b, b, b, 1 end)
    local ok, im = pcall(love.graphics.newImage, d, { mipmaps = true })
    web = ok and im or love.graphics.newImage(d)
    web:setWrap("repeat", "repeat"); web:setFilter("linear", "linear")
    pcall(web.setMipmapFilter, web, "linear")
  end
  return web
end
local function whiteImage()
  if not white then local d = love.image.newImageData(2, 2); d:mapPixel(function() return 1, 1, 1, 1 end); white = love.graphics.newImage(d) end
  return white
end

-- ---- the state of the place we are in ---------------------------------------------------------------------------------------------
local function release(S)
  if not S then return end
  for _, c in pairs(S.cells or {}) do if type(c) == "table" and c.mesh then pcall(c.mesh.release, c.mesh) end end
  for _, p in ipairs(S.plantSets or {}) do pcall(p.mesh.release, p.mesh) end
  if S.skin then pcall(S.skin.release, S.skin) end
  if S.back then pcall(S.back.release, S.back) end
  for _, b in ipairs(S.beams or {}) do pcall(b.mesh.release, b.mesh) end
end
local function segOf(f)
  local R = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = R and R.state
  if st and st.f == f and st.seg and st.seg.seabed then return st.seg, st end
  return nil
end
local pending = setmetatable({}, { __mode = "k" }) -- [room record] = { plants }: placed while the room is being built
function M.state(f)
  local S = M.cur
  if S and S.f == f and S.rec == f.rec then return S end
  release(S)
  local room = f.rec and f.rec.plusRoom or {}
  S = { f = f, rec = f.rec, room = room, look = Look.of(room), cells = {}, plantSets = {}, plants = pending[f.rec] or {}, shoals = {}, t = 0 }
  M.cur = S
  return S
end

-- ---- the floor under a point (the room's own collision, or the seabed's height) --------------------------------------------------------
local function floorY(S, x, z, from)
  if S.seg then return S.seg.height(x, z) end
  local c = S.f.coll
  if not (c and c.floorAt) then return nil end
  local ok, y = pcall(c.floorAt, c, x, z, from or 400, 0)
  return ok and tonumber(y) or nil
end
local function free(S, x, z, y, r)
  if S.seg then
    local lx, lz = S.seg.frame:toLocal(x, z)
    return not require("src.colosseum.plus.road.RoadSeabed").solid(S.seg.seabed, lx, lz, r)
  end
  local c = S.f.coll
  if not (c and c.pushWalls) then return true end
  local ok, px, pz = pcall(c.pushWalls, c, x, y, z, r, 12)
  return not ok or (abs(px - x) + abs(pz - z) < 0.6)
end

-- ---- plants --------------------------------------------------------------------------------------------------------------------------
local PFMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "UwSway", "float", 3 } }
-- assets/PiecesField.place and road/RoadDecor.place (through foliage/FieldFoliage.attach): a plant of the library in an underwater
-- place is drawn here. -> true when taken
function M.attach(f, a, ref, id)
  local sway = Look.SWAY[tostring(ref)]
  if not sway or M.OFF or not (f and f.rec and f.rec.plusRoom and f.rec.plusRoom.underwater == true) then return false end
  if not (a.m and a.m.mesh and a.m.mesh.mesh and a.m.mesh.parts and not a.m.mesh.skin) then return false end
  local l = pending[f.rec]
  if not l then l = {}; pending[f.rec] = l end
  -- (the same place loaded again - a dive, a battle, a warp home: the piece on this spot takes the old one's place, whose pictures are gone)
  local k = ("%s:%.0f:%.0f:%.0f"):format(ref, a.x or 0, a.y or 0, a.z or 0)
  l.at = l.at or {}
  local i = l.at[k] or #l + 1
  l.at[k] = i
  l[i] = { a = a, ref = ref, sway = sway }
  a.noMerge = true
  a.under1 = true
  rawset(a, "draw", function() return 0 end)
  if M.cur and M.cur.rec == f.rec then M.cur.plants = l; M.cur.baked = nil end
  M.stats.plants = M.stats.plants + 1
  return true
end
local function source(cm)
  if cm._uwSrc == nil then
    local ok, src = pcall(function()
      local n, map = cm.mesh:getVertexCount(), cm.mesh:getVertexMap()
      if not map then map = {}; for i = 1, n do map[i] = i end end
      local v = {}
      for i = 1, n do v[i] = { cm.mesh:getVertex(i) } end
      return { v = v, map = map }
    end)
    cm._uwSrc = ok and src or false
  end
  return cm._uwSrc or nil
end
-- Plants are baked per cell and material as Wes comes near (rooms: one cell, the whole floor), points shared through an index list and
-- written straight into memory (no table a point): a whole sea bed at once was 120 MB. A cell left behind is given back.
M.PCELL = 700
M.PREACH, M.PREACH_LOW = 1500, 850
M.STRIDE = 36 -- 3 floats place, 2 uv, 4 bytes colour, 3 floats sway
local function sortPlants(S)
  for _, c in pairs(S.pcells or {}) do for _, g in ipairs(c.sets or {}) do pcall(g.mesh.release, g.mesh) end end
  S.plantSets, S.baked, S.pcells = {}, #S.plants, {}
  for _, pl in ipairs(S.plants) do
    local a = pl.a
    if not a.gone then
      local cx, cz = 0, 0
      if S.seg then cx, cz = floor(a.x / M.PCELL), floor(a.z / M.PCELL) end
      local k = cx .. ":" .. cz
      local c = S.pcells[k]
      if not c then c = { cx = cx, cz = cz, plants = {} }; S.pcells[k] = c end
      c.plants[#c.plants + 1] = pl
    end
  end
end
local function lodOf(pl) -- (LOW: the far version, on about a third of the triangles)
  local a = pl.a
  local q = a.pieceLod
  local m = q and (M.low() and q.far or q.near) or a.m
  return m and m.mesh
end
local function bakeCell(S, c)
  local ffi = require("ffi")
  local groups, order = {}, {}
  c.sets = {}
  for _, pl in ipairs(c.plants) do
    local cm = lodOf(pl)
    local src = cm and source(cm)
    if src then
      for _, p in ipairs(cm.parts) do
        local key = tostring(p.image) .. "|" .. tostring(Look.GLOWS[pl.ref] or 0)
        local g = groups[key]
        if not g then g = { image = p.image, glow = Look.GLOWS[pl.ref] or 0, items = {}, nv = 0, ni = 0 }; groups[key] = g; order[#order + 1] = g end
        -- the part's own points, once a model
        p._uwIdx = p._uwIdx or (function()
          local at, list, idx = {}, {}, {}
          for j = p.first, p.first + p.count - 1 do local v = src.map[j]; if not at[v] then list[#list + 1] = v; at[v] = #list - 1 end; idx[#idx + 1] = at[v] end
          return { list = list, idx = idx }
        end)()
        g.items[#g.items + 1] = { pl = pl, p = p, src = src, q = p._uwIdx, v0 = g.nv }
        g.nv, g.ni = g.nv + #p._uwIdx.list, g.ni + #p._uwIdx.idx
      end
    end
  end
  for _, g in ipairs(order) do
    if g.ni > 0 then
      local vd, id = love.data.newByteData(g.nv * M.STRIDE), love.data.newByteData(g.ni * 4)
      local fp, bp, ip = ffi.cast("float*", vd:getFFIPointer()), ffi.cast("uint8_t*", vd:getFFIPointer()), ffi.cast("uint32_t*", id:getFFIPointer())
      local o, w = 0, 0
      local function byte(x) x = floor(x * 255 + 0.5); return x < 0 and 0 or x > 255 and 255 or x end
      for _, it in ipairs(g.items) do
        local a, src = it.pl.a, it.src
        local m = a:world()
        local ph = hs(a.x * 0.013, a.z * 0.017) * 6.28
        local d = it.p.diffuse or { 1, 1, 1, 1 }
        local y0 = a.y or 0
        for _, vi in ipairs(it.q.list) do
          local s = src.v[vi]
          local x, y, z = s[1], s[2], s[3]
          local wy = m[5] * x + m[6] * y + m[7] * z + m[8]
          local f = o * 9
          fp[f], fp[f + 1], fp[f + 2] = m[1] * x + m[2] * y + m[3] * z + m[4], wy, m[9] * x + m[10] * y + m[11] * z + m[12]
          fp[f + 3], fp[f + 4] = s[4] or 0, s[5] or 0
          local b = f * 4 + 20
          bp[b], bp[b + 1], bp[b + 2], bp[b + 3] = byte((s[6] or 1) * d[1]), byte((s[7] or 1) * d[2]), byte((s[8] or 1) * d[3]), byte((s[9] or 1) * (d[4] or 1))
          fp[f + 6], fp[f + 7], fp[f + 8] = max(0, wy - y0), ph, it.pl.sway
          o = o + 1
        end
        for _, q in ipairs(it.q.idx) do ip[w] = q + it.v0; w = w + 1 end
      end
      local ok, mesh = pcall(love.graphics.newMesh, PFMT, g.nv, "triangles", "static")
      if ok then
        mesh:setVertices(vd); mesh:setVertexMap(id, "uint32")
        -- (a picture already given back: the room is being changed under us - asked again shortly, see draw3d)
        if pcall(mesh.setTexture, mesh, g.image or whiteImage()) then c.sets[#c.sets + 1] = { mesh = mesh, n = g.nv, glow = g.glow, cell = c } else S.again = S.t + 0.5; pcall(mesh.release, mesh) end
      else M.stats.err = tostring(mesh) end
      vd:release(); id:release()
    end
  end
end
-- one cell a frame, the nearest first; what lies far behind is given back
local function plantsNear(S, px, pz)
  local R = M.low() and M.PREACH_LOW or M.PREACH
  local bd, bc
  local changed = false
  for _, c in pairs(S.pcells) do
    local x0, z0 = c.cx * M.PCELL, c.cz * M.PCELL
    local dx, dz = max(x0 - px, 0, px - x0 - M.PCELL), max(z0 - pz, 0, pz - z0 - M.PCELL)
    local d = S.seg and sqrt(dx * dx + dz * dz) or 0
    c.d = d
    if not c.sets and d < R and (not bd or d < bd) then bd, bc = d, c
    elseif c.sets and d > R + 400 then for _, g in ipairs(c.sets) do pcall(g.mesh.release, g.mesh) end; c.sets = nil; changed = true end
  end
  if bc then local ok, e = pcall(bakeCell, S, bc); if not ok then M.stats.err = tostring(e); bc.sets = bc.sets or {} end; changed = true end
  if changed then S.plantSets = {}; for _, c in pairs(S.pcells) do for _, g in ipairs(c.sets or {}) do S.plantSets[#S.plantSets + 1] = g end end end
end

-- the meadow: tufts of sea grass in patches, a cell at a time (rooms: the whole floor; a seabed: the cells near Wes)
M.GRASS = {
  green = { { 0.10, 0.30, 0.17 }, { 0.42, 0.72, 0.30 }, { 0.55, 0.30, 0.22 } }, olive = { { 0.16, 0.24, 0.10 }, { 0.58, 0.62, 0.26 }, { 0.40, 0.24, 0.16 } },
  glow = { { 0.05, 0.13, 0.26 }, { 0.25, 0.72, 0.86 }, { 0.62, 0.40, 0.92 } } }
M.GCELL = 260
M.TUFTS = 52
-- pure: one tuft's blades appended to v (three leaves crossing, three joints each, pointed)
function M.tuft(v, x, y, z, h, kit, seed)
  local K = M.GRASS[kit] or M.GRASS.green
  local n = 4 + floor(hs(seed, 1) * 3)
  local ph = hs(seed, 2) * 6.28
  local tip = hs(seed, 3) < 0.18 and K[3] or K[2]
  for i = 1, n do
    local a = i * 2.4 + ph
    local hh = h * (0.55 + 0.45 * hs(seed + i, 4))
    local w = h * 0.055 * (0.7 + 0.6 * hs(seed + i, 5))
    local lean = h * (0.10 + 0.30 * hs(seed + i, 6))
    local dx, dz = cos(a), sin(a)
    local sx, sz = -dz * w, dx * w
    local r = h * 0.07
    local function P(t, s) local k = r + lean * t * t; return x + dx * k + sx * s, y - 0.4 + hh * t, z + dz * k + sz * s, hh * t end
    local function V(t, s, k)
      local px, py, pz, up = P(t, s * k)
      v[#v + 1] = { px, py, pz, 0.5, 0.5, K[1][1] + (tip[1] - K[1][1]) * t, K[1][2] + (tip[2] - K[1][2]) * t, K[1][3] + (tip[3] - K[1][3]) * t, 1, up, ph, 0.20 }
    end
    V(0, -1, 0.7); V(0, 1, 0.7); V(0.5, 1, 1); V(0, -1, 0.7); V(0.5, 1, 1); V(0.5, -1, 1)
    V(0.5, -1, 1); V(0.5, 1, 1); V(1, 0, 0)
  end
  return v
end
local function keepClear(S)
  if S.avoid then return S.avoid end
  local A = {}
  local fr = S.seg and S.seg.frame
  local function add(l, r)
    for _, o in ipairs(l or {}) do
      local x, z = o.x or o[1], o.z or o[3]
      if type(x) == "number" and type(z) == "number" then if fr then x, z = fr:toWorld(x, z) end; A[#A + 1] = { x, z, (type(o.r) == "number" and o.r or 6) + r } end
    end
  end
  add(S.room.doors, 10); add(S.room.obstacles, 8); add(S.room.npcs, 12); add(S.room.finds, 9); add(S.room.entries, 10); add(S.room.triggers, 6)
  S.avoid = A
  return A
end
local function growCell(S, gx, gz)
  local c, v = M.GCELL, {}
  local look = S.region and Look.of(S.room, S.region) or S.look
  if S.seg then local lx, lz = S.seg.frame:toLocal((gx + 0.5) * c, (gz + 0.5) * c); local r = S.seg.regionAt and S.seg.regionAt(lx, lz); if r then look = Look.of(S.room, r.id) end end
  local want = floor(M.TUFTS * (look.grass or 0) * (M.low() and 0.4 or 1))
  local A = keepClear(S)
  local vn = require("src.colosseum.plus.road.RoadBiome").vnoise
  for i = 1, want do
    local s = gx * 131 + gz * 57 + i * 1.37
    local x, z = (gx + hs(s, 11)) * c, (gz + hs(s, 12)) * c
    if vn(x, z, 90, 21) > 0.46 then
      local clear = true
      for _, a in ipairs(A) do if (x - a[1]) ^ 2 + (z - a[2]) ^ 2 < a[3] * a[3] then clear = false; break end end
      local y = clear and floorY(S, x, z) or nil
      if y and free(S, x, z, y, 5) then
        for k = 0, 2 do -- (a clump: one tall, two low beside it)
          local a2, r2 = s * 3 + k * 2.1, k * 4.5
          local x2, z2 = x + cos(a2) * r2, z + sin(a2) * r2
          local y2 = k == 0 and y or floorY(S, x2, z2)
          if y2 and abs(y2 - y) < 4 then M.tuft(v, x2, y2, z2, (6 + 9 * hs(s, 13)) * (k == 0 and 1 or 0.6), look.grassKit, s + k) end
        end
      end
    end
  end
  M.stats.cells = M.stats.cells + 1
  if #v == 0 then return { n = 0 } end
  local ok, m = pcall(love.graphics.newMesh, PFMT, v, "triangles", "static")
  if not ok then M.stats.err = tostring(m); return { n = 0 } end
  m:setTexture(whiteImage())
  M.stats.grass = M.stats.grass + #v / 3
  return { n = #v, mesh = m, glow = look.grassKit == "glow" and 1 or 0 }
end
local function growNear(S, px, pz)
  local c = M.GCELL
  local R = M.low() and 1 or (S.seg and 3 or 2)
  if M.low() and S.grown and (S.gfx or 0) % 3 ~= 0 then S.gfx = S.gfx + 1; return end
  S.gfx, S.grown = (S.gfx or 0) + 1, true
  local cx, cz = floor(px / c), floor(pz / c)
  local bd, bx, bz
  for gz = cz - R, cz + R do for gx = cx - R, cx + R do
    local k = gx * 4096 + gz
    if S.cells[k] == nil then local d = (gx - cx) ^ 2 + (gz - cz) ^ 2; if not bd or d < bd then bd, bx, bz = d, gx, gz end end
  end end
  if bd then S.cells[bx * 4096 + bz] = growCell(S, bx, bz) end -- (one a frame)
  if S.seg then for k, cell in pairs(S.cells) do local gx = floor((k + 2048) / 4096); local gz = k - gx * 4096; if abs(gx - cx) > R + 2 or abs(gz - cz) > R + 2 then if cell.mesh then pcall(cell.mesh.release, cell.mesh) end; S.cells[k] = nil end end end
end

-- ---- fish ------------------------------------------------------------------------------------------------------------------------------
M.FISH = {
  silver = { { 0.20, 0.42, 0.58 }, { 0.82, 0.93, 0.98 }, { 0.95, 0.80, 0.30 } }, gold = { { 0.86, 0.42, 0.12 }, { 1.0, 0.86, 0.46 }, { 0.20, 0.30, 0.52 } },
  deep = { { 0.10, 0.12, 0.30 }, { 0.34, 0.62, 0.86 }, { 0.60, 0.95, 1.0 } } }
local fishMesh = {}
-- pure: a fish (nose at x = 1, tail at -1.25): a six-sided spindle with a stripe, a forked tail, back and belly fins
function M.fishVerts(kit, n)
  local K = M.FISH[kit] or M.FISH.silver
  local v = {}
  local R = { { 1.0, 0, 0, 0 }, { 0.62, 0.21, 0.13, 0.02 }, { 0.12, 0.33, 0.17, 0.02 }, { -0.42, 0.20, 0.10, 0 }, { -0.88, 0.06, 0.03, 0 } }
  local function P(i, k) local r = R[i]; local a = k / 6 * 2 * pi; return r[1], cos(a) * r[2] + r[4], sin(a) * r[3], cos(a) end
  for id = 0, n - 1 do
    local function put(x, y, z, c, s) v[#v + 1] = { x, y, z, 0.5, 0.5, c[1] * s, c[2] * s, c[3] * s, 1, id } end
    for i = 1, #R - 1 do for k = 0, 5 do
      local q = { { P(i, k) }, { P(i, k + 1) }, { P(i + 1, k + 1) }, { P(i + 1, k) } }
      local up = (q[1][4] + q[2][4]) / 2
      local c = up > 0.6 and K[1] or (up > -0.2 and (i == 2 or i == 3) and k % 3 == 1) and K[3] or up > -0.2 and { (K[1][1] + K[2][1]) / 2, (K[1][2] + K[2][2]) / 2, (K[1][3] + K[2][3]) / 2 } or K[2]
      for _, j in ipairs({ 1, 2, 3, 1, 3, 4 }) do put(q[j][1], q[j][2], q[j][3], c, 0.92 + 0.12 * up) end
    end end
    for _, tr in ipairs({ { -0.80, 0, -1.28, 0.32, -1.08, 0.02 }, { -0.80, 0, -1.08, -0.02, -1.24, -0.28 }, { 0.30, 0.30, -0.36, 0.52, -0.42, 0.18 }, { 0.10, -0.30, -0.22, -0.48, -0.36, -0.16 } }) do
      put(tr[1], tr[2], 0, K[3], 0.9); put(tr[3], tr[4], 0, K[3], 1); put(tr[5], tr[6], 0, K[3], 0.95)
    end
  end
  return v
end
local function fishOf(kit)
  if fishMesh[kit] == nil then
    local ok, m = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "UwId", "float", 1 } }, M.fishVerts(kit, M.FISH_MAX), "triangles", "static")
    fishMesh[kit] = ok and m or false
    if ok then m:setTexture(whiteImage()) else M.stats.err = tostring(m) end
  end
  return fishMesh[kit] or nil
end
local function homeNear(S, px, pz, salt)
  for try = 1, 14 do
    local a, d = hs(salt, try) * 6.28, S.seg and (150 + 420 * hs(salt + 3, try)) or (40 + 200 * hs(salt + 3, try))
    local x, z = px + cos(a) * d, pz + sin(a) * d
    local y = floorY(S, x, z)
    if y and free(S, x, z, y, 22) then
      local ok = true
      for k = 0, 3 do local y2 = floorY(S, x + cos(k * pi / 2) * 30, z + sin(k * pi / 2) * 30); if not y2 or abs(y2 - y) > 30 or not free(S, x + cos(k * pi / 2) * 30, z + sin(k * pi / 2) * 30, y2, 6) then ok = false; break end end
      if ok then return x, y, z end
    end
  end
end
local function newShoal(S, i, px, pz)
  S.salt = (S.salt or 0) + 1
  local x, y, z = homeNear(S, px, pz, S.salt * 7.3 + i)
  if not x then return nil end
  local n = M.low() and 7 or (9 + floor(hs(S.salt, 9) * 6))
  local sh = { x = x, z = z, y = y + 16 + 22 * hs(S.salt, 4), hx = x, hz = z, hy = y, w = 0.25 + 0.2 * hs(S.salt, 5), ph = hs(S.salt, 6) * 6, kit = S.look.fishKit, scare = 0, fish = {}, at = {}, how = {} }
  local s0 = S.seg and 3.6 or 3.0
  for k = 1, min(n, M.FISH_MAX) do
    local ox, oy, oz = (hs(k, S.salt) - 0.5) * 34, (hs(k, S.salt + 2) - 0.5) * 15, (hs(k, S.salt + 4) - 0.5) * 34
    sh.fish[k] = { ox = ox, oy = oy, oz = oz, x = x + ox, y = sh.y + oy, z = z + oz, vx = 0, vy = 0, vz = 0, s = s0 * (0.75 + 0.5 * hs(k, 8)), b = k * 1.7, h = 0 }
  end
  for k = 1, M.FISH_MAX do sh.at[k], sh.how[k] = { 0, -9999, 0, 0 }, { 0.001, 0, 0, 0 } end
  return sh
end
local function swimShoal(sh, t, dt, px, py, pz)
  local a = t * sh.w + sh.ph
  local cx, cz, cy = sh.hx + sin(a) * 26, sh.hz + cos(a * 0.7) * 26, sh.y + sin(a * 1.3) * 5
  local d = sqrt((cx - px) ^ 2 + (cz - pz) ^ 2)
  if d < 46 and sh.scare <= 0.05 then sh.scare = 1; M.stats.darts = M.stats.darts + 1 end
  sh.scare = max(0, sh.scare - dt * 0.4)
  local k = sh.scare
  for i, q in ipairs(sh.fish) do
    local tx, ty, tz = cx + q.ox * (1 + 0.8 * k), cy + q.oy * (1 + 0.8 * k), cz + q.oz * (1 + 0.8 * k)
    local ax, ay, az = (tx - q.x) * 1.1, (ty - q.y) * 1.6, (tz - q.z) * 1.1
    if k > 0.35 then -- away from Wes, each its own way
      local dx, dz = q.x - px, q.z - pz
      local l = sqrt(dx * dx + dz * dz); if l < 1 then dx, dz, l = 1, i % 3 - 1, 1.4 end
      local e = (k - 0.35) * 420
      ax, az, ay = ax + dx / l * e + (i % 3 - 1) * e * 0.35, az + dz / l * e + ((i + 1) % 3 - 1) * e * 0.35, ay + e * 0.12
    end
    local drag = 1 - min(1, dt * 1.9)
    q.vx, q.vy, q.vz = (q.vx + ax * dt) * drag, (q.vy + ay * dt) * drag, (q.vz + az * dt) * drag
    local v = sqrt(q.vx * q.vx + q.vz * q.vz)
    if v > 95 then q.vx, q.vz, v = q.vx / v * 95, q.vz / v * 95, 95 end
    q.x, q.y, q.z = q.x + q.vx * dt, max(sh.hy + 5, q.y + q.vy * dt), q.z + q.vz * dt
    if v > 1 then
      local want = math.atan2(q.vx, q.vz)
      local dh = (want - q.h + pi) % (2 * pi) - pi
      q.h = q.h + dh * min(1, dt * 7)
    end
    q.b = q.b - dt * (5 + v * 0.22)
    local A, B = sh.at[i], sh.how[i]
    A[1], A[2], A[3], A[4] = q.x, q.y, q.z, q.h
    B[1], B[2], B[3] = q.s, q.b, math.atan2(q.vy, v + 8) * 0.6
  end
end
M._swimShoal, M._newShoal = swimShoal, newShoal -- (tests)
function M._plantsOf(f) return pending[f.rec] end

-- ---- the way up ---------------------------------------------------------------------------------------------------------------------------
M.UP = 190
local function shafts(S)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hsS = HO and HO.state
  if not (hsS and hsS.f == S.f and hsS.list) then return nil end
  local out = {}
  for _, o in ipairs(hsS.list) do if o.kind == "shaft" and o.def then out[#out + 1] = o end end
  return out
end
local function buildBeams(S)
  local l = shafts(S)
  if not l then return end
  S.beams = {}
  for _, o in ipairs(l) do
    local y0 = floorY(S, o.x, o.z, (o.y or 0) + 60) or o.y or 0
    local r, H = (o.def.r or 14) * 1.05, S.seg and max(60, (S.seg.seabed.level or 0) - y0 + 6) or M.UP
    local v, n = {}, 24
    for ring, k in ipairs({ 1, 0.55 }) do
      for i = 0, n - 1 do
        local function P(j, t) local a = j / n * 2 * pi; local rr = r * k * (1 + 0.55 * t); return { o.x + cos(a) * rr + t * H * 0.10, y0 + 0.5 + t * H, o.z + sin(a) * rr + t * H * 0.05, j / n * (ring == 1 and 1 or 2), t, 1, 1, 1, ring == 1 and 1 or 0.7, cos(a), 0, sin(a) } end
        local q = { P(i, 0), P(i + 1, 0), P(i + 1, 1), P(i, 1) }
        for _, j in ipairs({ 1, 2, 3, 1, 3, 4 }) do v[#v + 1] = q[j] end
      end
    end
    local ok, m = pcall(love.graphics.newMesh, PFMT, v, "triangles", "static")
    if ok then m:setTexture(whiteImage()); S.beams[#S.beams + 1] = { mesh = m, x = o.x, y = y0, z = o.z, r = r, H = H, o = o } end
  end
end
local function drawBeams(S, vp, view, ex, ey, ez, depth, proj)
  if not S.beams or #S.beams == 0 then return end
  local sh = shader("BEAM")
  if not sh then return end
  local g = love.graphics
  g.setShader(sh)
  g.setMeshCullMode("none")
  g.setBlendMode("add")
  g.setColor(1, 1, 1, 1)
  snd(sh, "viewProj", "row", rows(vp)); snd(sh, "flipY", -1); snd(sh, "eye", { ex, ey, ez }); snd(sh, "t", S.t)
  local n = S.look.near
  snd(sh, "tone", { 0.45 + n[1] * 0.5, 0.62 + n[2] * 0.5, 0.62 + n[3] * 0.5 })
  snd(sh, "depthOn", depth and 1 or 0)
  snd(sh, "depthTex", depth or whiteImage())
  snd(sh, "zk", { proj and proj[1] or 0, proj and proj[2] or 0, 0, 0 })
  for _, b in ipairs(S.beams) do
    if (b.x - ex) ^ 2 + (b.z - ez) ^ 2 < (M.low() and 1100 * 1100 or 2600 * 2600) and b.o.alive ~= false then g.draw(b.mesh); M.stats.beams = M.stats.beams + 1 end
  end
  g.setBlendMode("alpha")
  g.setShader()
end

-- ---- per frame (hm/HmUnderwater.tick) ----------------------------------------------------------------------------------------------------------
local muffled = false
local function muffle(on)
  if on == muffled then return end
  muffled = on
  pcall(function() require("src.colosseum.ColosseumMusic").muffle(on) end)
end
function M.tick(f, dt)
  if not M.on(f) then
    if M.cur and (M.cur.f ~= f or M.cur.rec ~= f.rec or M.OFF) then release(M.cur); M.cur = nil end
    muffle(false)
    return
  end
  muffle(true)
  local S = M.state(f)
  S.t = S.t + dt
  local p = f.player
  if not p then return end
  S.wy = S.wy and S.wy + ((p.y or 0) - S.wy) * min(1, dt * 4) or p.y or 0 -- (his height, eased: the faded rock does not jump on a step)
  local seg = segOf(f)
  if seg ~= S.seg then S.seg = seg; S.baked, S.avoid, S.skin, S.skinAt = nil, nil, nil, nil; S.beams, S.back = nil, nil; S.shoals = {}; S.cells = {} end
  if seg then -- the look of the region he swims over
    S.look.surface, S.look.base = S.look.surface, S.look.base
    local lx, lz = seg.frame:toLocal(p.x, p.z)
    local r = seg.regionAt and seg.regionAt(lx, lz)
    if r and r.id ~= S.region then S.region = r.id; S.want = Look.of(S.room, r.id); if not S.lit then S.look = Look.of(S.room, r.id); S.lit = true end end
    if S.want then Look.toward(S.look, S.want, min(1, dt * 0.7)) end
  end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  if HO and HO.state ~= S.hs then S.hs = HO.state; S.beams = nil end
  if not S.beams then buildBeams(S) end
  for _, b in ipairs(S.beams or {}) do if b.o.actor then b.o.actor.hidden = true end end -- (its round glass column: the light is drawn here instead)
  -- fish: the shoals near him; one left far behind finds a new home ahead
  local want = M.low() and min(1, S.look.fish) or S.look.fish
  for i = 1, max(want, #S.shoals) do
    local sh = S.shoals[i]
    if i > want then S.shoals[i] = nil
    elseif not sh or (S.seg and (sh.hx - p.x) ^ 2 + (sh.hz - p.z) ^ 2 > 760 * 760) then
      if not S.nextFish or S.t > S.nextFish then S.nextFish = S.t + 0.25; S.shoals[i] = newShoal(S, i, p.x, p.z) end
    else swimShoal(sh, S.t, min(dt, 0.05), p.x, p.y or 0, p.z) end
  end
end

-- the skin of light: a sheet laid on the floor round him (rebuilt when he has gone far)
M.SKIN_R, M.SKIN_C = 300, 24
local SFMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local function buildSkin(S, px, pz)
  local c, n = M.SKIN_C, floor(M.SKIN_R / M.SKIN_C)
  local cx, cz = floor(px / c + 0.5), floor(pz / c + 0.5)
  local Y, v = {}, {}
  local W = 2 * n + 2
  local last = S.skinY or {}
  local now = {}
  for j = -n, n + 1 do for i = -n, n + 1 do
    local gx, gz = cx + i, cz + j
    local k = gx * 65536 + gz
    local y = last[k]
    if y == nil then y = floorY(S, gx * c, gz * c) or false end
    now[k] = y; Y[(j + n) * W + i + n] = y
  end end
  S.skinY = now
  for j = -n, n do for i = -n, n do
    local b = (j + n) * W + i + n
    local a1, a2, a3, a4 = Y[b], Y[b + 1], Y[b + W], Y[b + W + 1]
    if a1 and a2 and a3 and a4 and max(a1, a2, a3, a4) - min(a1, a2, a3, a4) < 14 then
      local x0, z0 = (cx + i) * c, (cz + j) * c
      local L = 1.3
      local p1, p2, p3, p4 = { x0, a1 + L, z0, 0, 0, 1, 1, 1, 1 }, { x0 + c, a2 + L, z0, 0, 0, 1, 1, 1, 1 }, { x0, a3 + L, z0 + c, 0, 0, 1, 1, 1, 1 }, { x0 + c, a4 + L, z0 + c, 0, 0, 1, 1, 1, 1 }
      local q = #v
      v[q + 1], v[q + 2], v[q + 3], v[q + 4], v[q + 5], v[q + 6] = p1, p2, p3, p2, p4, p3
    end
  end end
  S.skinAt = { cx * c, cz * c }
  local cap = (2 * n + 1) ^ 2 * 6
  if not S.skin then local ok, m = pcall(love.graphics.newMesh, SFMT, cap, "triangles", "dynamic"); if not ok then S.noSkin = true; return end; S.skin = m; m:setTexture(whiteImage()) end
  S.skinN = #v
  if #v > 0 then S.skin:setVertices(v); S.skin:setDrawRange(1, #v) end
end

-- THE BACKING (rooms): a rough rock ground a little under the lowest floor, out past every wall: where two rock pieces do not meet the
-- eye finds stone in the gloom, not a hole into nothing
local function buildBack(S)
  S.back = false
  local g = S.room.ground
  if S.seg or type(g) ~= "table" or not g.x0 or S.room.underBack == false then return end
  local low = 0
  for _, e in ipairs(S.room.entries or {}) do local y = floorY(S, e[1], e[3]); if y then low = min(low, y) end end
  local n, v = 34, {}
  local x0, z0, x1, z1 = g.x0 - 420, g.z0 - 420, g.x1 + 420, g.z1 + 420
  local l = S.look
  local function P(i, j)
    local x, z = x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * j / n
    local h = hs(i * 1.7, j * 2.3)
    local out = max(g.x0 - x, x - g.x1, g.z0 - z, z - g.z1, 0) / 420
    local k = (0.07 + 0.17 * h * h + 0.05 * hs(j * 3.1, i * 1.3)) * (1 - 0.4 * out)
    return { x, low - 5 - 9 * h + 34 * out * out, z, 0.5, 0.5, k * 1.05, k, k * 0.86, 1, 0, 0, 0 }
  end
  for j = 0, n - 1 do for i = 0, n - 1 do local a, b, c, d = P(i, j), P(i + 1, j), P(i, j + 1), P(i + 1, j + 1); for _, q in ipairs({ a, b, c, b, d, c }) do v[#v + 1] = q end end end
  local ok, m = pcall(love.graphics.newMesh, PFMT, v, "triangles", "static")
  if ok then m:setTexture(whiteImage()); S.back = m else M.stats.err = tostring(m) end
end

-- in the scene, after the people (road/RoadBiomeFx.draw3d on a seabed, hm/HmGround.draw3d in a room): the plants, grass, fish
function M.draw3d(f, vp, view, light)
  if not M.on(f) or not (vp and view) then return end
  local S = M.state(f)
  local g = love.graphics
  local p = f.player or { x = 0, y = 0, z = 0 }
  local rx, ry, rz, ux, uy, uz, bx, by, bz = view[1], view[2], view[3], view[5], view[6], view[7], view[9], view[10], view[11]
  local tx, ty, tz = view[4], view[8], view[12]
  local ex, ey, ez = -(rx * tx + ux * ty + bx * tz), -(ry * tx + uy * ty + by * tz), -(rz * tx + uz * ty + bz * tz)
  S.ex, S.ey, S.ez = ex, ey, ez
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local fr = Gfx and Gfx.frame
  S.depth = not M.NO_DEPTH and not M.low() and fr and fr.owner == f and fr.depth or nil
  S.vp, S.view = vp, view
  if S.again and S.t > S.again then S.again, S.baked = nil, nil end
  if S.baked ~= #S.plants then sortPlants(S) end
  plantsNear(S, p.x, p.z)
  growNear(S, p.x, p.z)
  local L = light and light.lights or { amb = S.look.amb, inf = { { 0, 1, 0, S.look.key[1], S.look.key[2], S.look.key[3] } } }
  local k = L.inf and L.inf[1] or { 0, 1, 0, 0.3, 0.4, 0.5 }
  local lt = { min(1.25, L.amb[1] * 1.15 + (k[4] or 0) * 0.85), min(1.25, L.amb[2] * 1.15 + (k[5] or 0) * 0.85), min(1.25, L.amb[3] * 1.15 + (k[6] or 0) * 0.85) }
  local fog = light and light.fog or nil
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  if not fog and G and G.state and G.state.f == f and type(G.state.gfx) == "table" then local q = G.state.gfx.fog; if q then fog = { q.start, q.stop, q[1], q[2], q[3] } end end
  fog = fog or { 260, 1500, S.look.deep[1], S.look.deep[2], S.look.deep[3] }
  local R = M.low() and M.PREACH_LOW or M.PREACH
  g.push("all")
  local okD, eD = pcall(function()
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", true)
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local sh = shader("PLANT")
  if sh then
    g.setShader(sh)
    snd(sh, "viewProj", "row", rows(vp)); snd(sh, "flipY", -1); snd(sh, "t", S.t)
    snd(sh, "wes", { p.x, (p.y or 0) + 10, p.z }); snd(sh, "eye", { ex, ey, ez }); snd(sh, "light", lt)
    snd(sh, "fogC", { fog[3], fog[4], fog[5] }); snd(sh, "fogR", { fog[1], fog[2] })
    local gl = -1
    local function one(m, w) if w ~= gl then gl = w; snd(sh, "glow", w) end; g.draw(m); M.stats.plantDraws = M.stats.plantDraws + 1 end
    if S.back == nil then buildBack(S) end
    if S.back then one(S.back, 0) end
    for _, q in ipairs(S.plantSets) do
      local c = q.cell
      local h = M.PCELL * 0.5
      local along = -(bx * ((c.cx + 0.5) * M.PCELL - ex) + by * ((p.y or 0) - ey) + bz * ((c.cz + 0.5) * M.PCELL - ez))
      if not S.seg or (c.d < R and along > -h * 1.5) then one(q.mesh, q.glow) end
    end
    local c = M.GCELL
    for key, cell in pairs(S.cells) do
      if cell.mesh then
        local gx = floor((key + 2048) / 4096); local gz = key - gx * 4096
        local mx, mz = (gx + 0.5) * c, (gz + 0.5) * c
        local along = -(bx * (mx - ex) + by * ((p.y or 0) - ey) + bz * (mz - ez)) -- (behind the camera: not drawn)
        if along > -c then one(cell.mesh, cell.glow) end
      end
    end
  end
  local fs = #S.shoals > 0 and shader("FISH")
  if fs then
    g.setShader(fs)
    snd(fs, "viewProj", "row", rows(vp)); snd(fs, "flipY", -1); snd(fs, "light", { lt[1] * 1.1, lt[2] * 1.1, lt[3] * 1.1 }); snd(fs, "fogC", { fog[3], fog[4], fog[5] }); snd(fs, "fogR", { fog[1], fog[2] })
    for _, sh1 in pairs(S.shoals) do
      local m = fishOf(sh1.kit)
      if m then snd(fs, "at", unpack(sh1.at)); snd(fs, "how", unpack(sh1.how)); m:setDrawRange(1, m:getVertexCount() / M.FISH_MAX * #sh1.fish); g.draw(m); M.stats.fish = M.stats.fish + 1 end
    end
  end
  if not S.depth then -- no depth picture: the skin of light and the columns here
    if (S.look.caus or 0) > 0.02 and not S.noSkin then
      if not S.skinAt or (S.skinAt[1] - p.x) ^ 2 + (S.skinAt[2] - p.z) ^ 2 > 60 * 60 then local ok, e = pcall(buildSkin, S, p.x, p.z); if not ok then M.stats.err = tostring(e); S.noSkin = true end end
      local ss = S.skin and (S.skinN or 0) > 0 and shader("SKIN")
      if ss then
        g.setShader(ss)
        snd(ss, "viewProj", "row", rows(vp)); snd(ss, "flipY", -1); snd(ss, "t", S.t); snd(ss, "causTex", webImage()); snd(ss, "mid", { p.x, 0, p.z })
        snd(ss, "nearC", S.look.near); snd(ss, "caus", S.look.caus); snd(ss, "reach", M.SKIN_R)
        g.setDepthMode("lequal", false)
        g.setBlendMode("add")
        g.draw(S.skin)
        M.stats.skin = M.stats.skin + 1
      end
    end
    g.setDepthMode("lequal", false)
    drawBeams(S, vp, view, ex, ey, ez, nil)
  end
  end)
  if not okD then M.stats.err = tostring(eD); S.again = S.t + 0.5 end
  g.setShader()
  g.pop()
end

-- after the 3D (hm/HmUnderwater.drawFx, instead of its own pass): -> true when the water is drawn
local wash
function M.drawWater(f, canvas, vw, vh)
  if not M.on(f) then return false end
  local S = M.cur
  if not (S and S.f == f and S.vp) then return false end
  M.stats.frames = M.stats.frames + 1
  local g = love.graphics
  local l = S.look
  local depth = S.depth
  local sh = depth and shader("WATER")
  if sh then
    local ok, e = pcall(function()
      M.copy = (M.copy and M.copy:getWidth() == vw and M.copy:getHeight() == vh) and M.copy or g.newCanvas(vw, vh, { dpiscale = 1 })
      local GM = require("src.colosseum.render.gfx.GfxMath")
      g.push("all")
      g.setCanvas(M.copy); g.origin(); g.setShader(); g.setBlendMode("none"); g.setColor(1, 1, 1, 1); g.draw(canvas, 0, 0)
      g.setCanvas(canvas)
      local y0 = S.seg and 0 or 0
      local surf, base = l.surface + y0, l.base + y0
      if S.seg then surf, base = (S.seg.seabed.level or 0), (S.seg.seabed.floor or -170) - 110 end
      snd(sh, "depthTex", depth); snd(sh, "causTex", webImage()); snd(sh, "invVP", "row", rows(GM.inverse(S.vp)))
      snd(sh, "eye", { S.ex, S.ey, S.ez }); snd(sh, "nearC", l.near); snd(sh, "deepC", l.deep); snd(sh, "keep", l.keep); snd(sh, "t", S.t)
      local p = f.player
      local foc = p and sqrt((p.x - S.ex) ^ 2 + ((p.y or 0) + 10 - S.ey) ^ 2 + (p.z - S.ez) ^ 2) or (f.camDist or 200)
      snd(sh, "focus", min(520, foc)); snd(sh, "dens", l.dens); snd(sh, "caus", l.caus); snd(sh, "cool", l.cool or 0.55); snd(sh, "fore", S.seg and 0 or (l.fore or 0.85)); snd(sh, "wesY", S.wy or p and p.y or 0); snd(sh, "beams", l.beams); snd(sh, "surfY", surf); snd(sh, "baseY", base)
      g.setShader(sh); g.draw(M.copy, 0, 0); g.setShader()
      -- clip z / w of the projection, for the columns' soft edge: rows 3 and 4 of vp against the view's forward row
      local vp, vw3 = S.vp, S.view
      local d2 = vw3[9] ^ 2 + vw3[10] ^ 2 + vw3[11] ^ 2
      local A = (vp[9] * vw3[9] + vp[10] * vw3[10] + vp[11] * vw3[11]) / d2
      local B = vp[12] - A * vw3[12]
      g.setDepthMode()
      drawBeams(S, S.vp, S.view, S.ex, S.ey, S.ez, depth, { A, B })
      g.pop()
    end)
    if ok then M.stats.pass = M.stats.pass + 1; return true end
    M.stats.err = tostring(e); M.NO_DEPTH = true
    return true
  end
  -- the soft wash: turquoise from above, dark blue below, thin enough to keep the colours
  g.push("all")
  g.setCanvas(canvas); g.origin(); g.setShader(); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
  if not wash then wash = g.newMesh({ { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }, 4, "fan", "dynamic") end
  local n, d = l.near, l.deep
  wash:setVertex(1, 0, 0, 0, 0, n[1] * 0.8, n[2] * 0.8, n[3] * 0.85, 0.36); wash:setVertex(2, vw, 0, 0, 0, n[1] * 0.8, n[2] * 0.8, n[3] * 0.85, 0.36)
  wash:setVertex(3, vw, vh, 0, 0, d[1], d[2] * 1.3, d[3] * 1.3, 0.20); wash:setVertex(4, 0, vh, 0, 0, d[1], d[2] * 1.3, d[3] * 1.3, 0.20)
  g.draw(wash)
  g.pop()
  return true
end

-- the bubbles that rise in every way up (hm/HmUnderwater.bubbles3d: K = fx/FieldFx)
function M.bubbles(f, K, Z)
  local S = M.cur
  if not (S and S.f == f and S.beams) then return end
  local p = f.player
  local n = M.low() and 7 or 14
  local ex, ey, ez = S.ex or 0, S.ey or 0, S.ez or 0
  for bi, b in ipairs(S.beams) do
    if (b.x - p.x) ^ 2 + (b.z - p.z) ^ 2 < 900 * 900 and b.o.alive ~= false then
      for i = 1, n do
        local c = S.t * (0.13 + 0.05 * hs(i, bi)) + i / n
        local k = floor(c); local u = c - k
        local a, r = hs(k, i) * 6.28 + u * 2, b.r * (0.25 + 0.6 * hs(i, k + 5))
        local x, y, z = b.x + cos(a) * r + u * b.H * 0.08, b.y + 2 + u * min(b.H, 150), b.z + sin(a) * r + u * b.H * 0.04
        local d2 = (x - ex) ^ 2 + (y - ey) ^ 2 + (z - ez) ^ 2
        if d2 > 75 * 75 then K.sprite("bubble", x, y, z, (0.6 + 0.8 * hs(i, 3)) * (0.8 + 0.5 * u) * min(Z, 1.6), u, 1, 1, 1, 0.95 * min(1, (1 - u) * 5), i + bi * 40) end -- (none against the lens)
      end
    end
  end
end
-- the places in a room where bubbles come out of the ground for a reason (vent chimneys, clams): { x, y, z, how many } (world)
M.VENTS = { ["reef1.vent_chimney"] = { { 0, 47, -1 }, { 9.5, 33, 3 }, { -8.5, 21, 4 } } }
function M.release() release(M.cur); M.cur = nil end
return M
