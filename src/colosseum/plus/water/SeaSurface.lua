-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ (ROAD round 5): THE OPEN SEA'S SURFACE - read as real, moving water from the default camera and while
-- surfing (user, 2026-12-16: "the open sea shows flat hexagonal tiles in the distance").
--
-- Round 2's sea was a grid of 512 u quads wearing the disc's POOL water (Phenac's material: two layers of one ripple
-- texture, ADDED over what lies under it - plus/water/DiscWater). That is right for a 30 u pool over a painted floor,
-- but over open sea the additive layer has nothing of its own: what showed was the seabed terrain 60 u down (its LOD
-- triangles lit flat) brightened by a 24 u ripple tile that, with no mip levels, aliased into a regular cell pattern
-- toward the horizon - "flat hexagonal tiles".
--
-- This module draws the sea as one water BODY with its own shader:
--   * the DISC'S RIPPLE, by reference: the same DiscWater "pool" source (Phenac's material copied from the player's
--     cache at run time) is built as a tiny CmdlMesh that is never drawn - only its material animation runs (the
--     disc's own TObj tracks at the source floor's clock, models/MatAnim + GfxLayers), and each frame its texture
--     and both layers' current texture matrices are handed to this shader: the two layers cross exactly as the
--     disc's do, multiplied (the TObj MODULATE) - the shimmer pattern the disc draws, now ON a water colour and
--     faded out with distance before it can alias;
--   * the BODY: a depth map of the sea floor under the surface (road/RoadSea heights, sampled once at the room's
--     enter) colours the water - clear turquoise over the shelves (the sand shows through), deep blue offshore,
--     opaque past ~40 u of water;
--   * WAVES: four slow swells (analytic normals, no geometry: the surface Wes surfs on stays at the level) + the
--     disc ripple's slope for the fine detail; both flatten with distance;
--   * SKY REFLECTION (reconstructed: the disc's water has no environment map - DiscWater's notes): a Fresnel blend
--     toward the clock's sky / horizon colours (road/RoadPatch light set) and a sun glint, so the far sea meets the
--     sky gradient at the horizon instead of ending in tiles;
--   * FOAM along every shore: bands where the water is shallower than FOAM u, rolling in with time;
--   * DISTANCE: the road's fog (the clock's fog start / end and colour) and a skirt of water out past the far plane:
--     no edge anywhere.
-- One draw call. Without the cache (tests) the ripple is skipped and the body still draws; without love.graphics
-- (pure tests) only the pure helpers work.

local SG = require("src.colosseum.plus.water.SeaGlsl1") -- ocean1
local M = {}
M.stats = { builds = 0, draws = 0, depthMs = 0, depthSamples = 0, failed = 0, rippleLive = false }
M.OFF = false
M.FOAM = 7            -- u of water under which the shore foam shows
M.DT, M.DT_LOW = 32, 48 -- the depth map's sample spacing (u)
M.RIP_FAR, M.RIP_GAIN = 700, 0.22 -- the disc ripple: faded out by RIP_FAR u (before it can alias), its added share
M.SHORE = 2.8        -- cpfloor2: u of water over which the sea thins out onto a beach (0 = off)
M.HORIZON_LOW = 0.3  -- the horizon colour: the sky's top colour this far toward its low colour
M.SKIRT = 26000       -- u of plain water beyond the room's edge (past the road's far plane, 16,000)
M.COL = {
  shallow = { 0.30, 0.78, 0.74 },
  deep = { 0.04, 0.24, 0.40 },
  foam = { 0.96, 0.98, 1.0 },
}

local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

-- ---- pure: the depth map ----------------------------------------------------------------------------------------
-- does any island / ring of the sea reach this road point? (else the floor is the open bed: no height call)
local function nearLand(S, x, z, pad)
  for _, i in ipairs(S.islands or {}) do
    local reach = i.r * 1.14 * max(i.sx or 1, i.sz or 1) + (S.shelf or 260) + pad
    if (x - i.x) ^ 2 + (z - i.z) ^ 2 < reach * reach then return true end
  end
  for _, g in ipairs(S.rings or {}) do
    local reach = g.outer + (S.shelf or 260) + pad
    if (x - g.x) ^ 2 + (z - g.z) ^ 2 < reach * reach then return true end
  end
  return false
end
M.nearLand = nearLand

-- the water depth (u, >= 0) at a road point of a prepared sea (road/RoadSea.prep)
function M.depthAt(S, x, z, pad)
  if not nearLand(S, x, z, pad or 0) then return S.bed end
  local h = require("src.colosseum.plus.road.RoadSea").height(S, x, z)
  return max(0, S.level - h)
end

-- the depth grid over the segment's water rectangle (road units): { x0, z0, dt, w, h, data = { depth per sample } }
function M.depthGrid(seg, dt)
  local S = seg.sea
  local x0, z0 = seg.lx0 - 2048, seg.lz0 - 2048
  local x1, z1 = seg.lx1 + 2048, seg.lz1 + 2048
  local w, h = floor((x1 - x0) / dt) + 1, floor((z1 - z0) / dt) + 1
  local data = {}
  -- cpfloor2: how far the land stands OVER the water beside it: the shader finds the true waterline between two samples and
  -- thins the water out before it (it ended on the land's 32 u triangles: a stepped white border). M.SHORE = 0: as before
  local land = M.SHORE > 0 and {} or nil
  local pad = dt
  for j = 0, h - 1 do
    local z = z0 + j * dt
    for i = 0, w - 1 do
      local d = M.depthAt(S, x0 + i * dt, z, pad)
      data[j * w + i + 1] = d
      if land and d <= 0 then land[j * w + i + 1] = max(0, require("src.colosseum.plus.road.RoadSea").height(S, x0 + i * dt, z) - S.level) end -- cpfloor2
    end
  end
  M.stats.depthSamples = w * h
  return { x0 = x0, z0 = z0, dt = dt, w = w, h = h, data = data, bed = S.bed, land = land }
end

-- world -> road-local as an affine map { a, b, c, d, e, f }: lx = a x + b z + c, lz = d x + e z + f
function M.affine(frame)
  local ox, oz = frame:toLocal(0, 0)
  local ax, az = frame:toLocal(1, 0)
  local bx, bz = frame:toLocal(0, 1)
  return { ax - ox, bx - ox, ox, az - oz, bz - oz, oz }
end

-- the surface's own geometry: one flat grid over the room + a skirt out past the far plane (world x y z per vertex)
function M.verts(seg, step)
  local S = seg.sea
  local fr = seg.frame
  step = step or 1024
  local y = S.level + 0.3
  local v = {}
  local function put(lx, lz) local x, z = fr:toWorld(lx, lz); v[#v + 1] = { x, y, z } end
  local x0, z0 = seg.lx0 - 2048, seg.lz0 - 2048
  local x1, z1 = seg.lx1 + 2048, seg.lz1 + 2048
  local K = M.SKIRT
  -- the skirt rings are coarser: the grid spans x0-K .. x1+K with the inner rectangle at `step`
  local xs, zs = { x0 - K }, { z0 - K }
  for x = x0, x1, step do xs[#xs + 1] = x end
  if xs[#xs] < x1 then xs[#xs + 1] = x1 end
  xs[#xs + 1] = x1 + K
  for z = z0, z1, step do zs[#zs + 1] = z end
  if zs[#zs] < z1 then zs[#zs + 1] = z1 end
  zs[#zs + 1] = z1 + K
  for j = 1, #zs - 1 do
    for i = 1, #xs - 1 do
      local a, b, c, d = xs[i], xs[i + 1], zs[j], zs[j + 1]
      put(a, c); put(a, d); put(b, c)
      put(b, c); put(a, d); put(b, d)
    end
  end
  return v
end

-- ---- the shader ---------------------------------------------------------------------------------------------------
M.SHADER = [[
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
uniform vec3 eye;
uniform float t;
uniform vec3 skyTop;
uniform vec3 skyLow;
uniform vec3 amb;
uniform vec3 sunDir;
uniform vec3 sunCol;
uniform vec3 fogCol;
uniform vec2 fogRange;
uniform vec3 colShallow;
uniform vec3 colDeep;
uniform float foamDepth;
uniform float shore;  // cpfloor2: u of water over which the sea thins out onto a beach (0 = off)
// the depth map: road-local = affine(world); uv = (local - origin) / size
uniform Image depthTex;
uniform vec4 aff1;   // a b c (lx = a x + b z + c), -
uniform vec4 aff2;   // d e f (lz = d x + e z + f), -
uniform vec4 depthRect; // x0 z0 1/width(u) 1/height(u)
uniform float bedDepth;
// the disc's ripple (DiscWater "pool"): base map + layer 2, their texture matrices as the disc's tracks leave them
uniform Image ripTex;
uniform vec4 ripMat0;  // us ut offS offT (base)
uniform vec4 ripMat1;  // (layer 2)
uniform float ripTile; // u per texture tile
uniform float ripOn;
uniform float ripFar;  // u where the ripple has faded out
uniform float ripGain; // its share (Phenac's pool adds it at full strength over a dark floor; over open water a softer share)
uniform vec3 horizon;  // the sky just above the horizon (the sky gradient's colour there)

float swell(vec2 p, vec2 dir, float k, float w, float a, inout vec2 grad)
{
    float ph = dot(p, dir) * k + t * w;
    grad += dir * (a * k * cos(ph));
    return a * sin(ph);
}

vec4 effect(vec4 color, Image tex, vec2 uv0, vec2 sc)
{
    vec2 p = vWorld.xz;
    vec3 toEye = eye - vWorld;
    float dist = length(toEye / 1024.0) * 1024.0; // and2: GLES mediump (fp16): length() of the raw vector overflowed past 256 u (V = 0, no fog)
    vec3 V = toEye / max(dist, 0.001);
    // the sea floor under this point
    vec2 loc = vec2(dot(aff1.xy, p) + aff1.z, dot(aff2.xy, p) + aff2.z);
    vec2 duv = (loc - depthRect.xy) * depthRect.zw;
    float depth = bedDepth;
    float edge = 1.0; // cpfloor2
    if (duv.x > 0.0 && duv.y > 0.0 && duv.x < 1.0 && duv.y < 1.0) {
        vec4 dm = Texel(depthTex, duv);
        depth = dm.r * 64.0;
        if (shore > 0.0) {
            // the wash creeps up and back, not everywhere at once
            float wash = 0.5 * sin(t * 0.9 + p.x * 0.021 + p.y * 0.017) + 0.45 * sin(p.x * 0.083 - p.y * 0.061 + t * 0.35) + 0.3 * sin(p.x * 0.19 + p.y * 0.23);
            depth = max(0.0, depth - dm.g * 64.0);
            edge = smoothstep(0.0, shore, depth + (wash - 0.7) * step(0.01, depth));
        }
    }
    // waves: four slow swells (analytic slopes), flattening with distance
    vec2 grad = vec2(0.0);
    swell(p, normalize(vec2(0.8, 0.6)), 6.2832 / 380.0, 0.55, 2.2, grad);
    swell(p, normalize(vec2(-0.4, 0.9)), 6.2832 / 210.0, 0.80, 1.2, grad);
    swell(p, normalize(vec2(0.95, -0.3)), 6.2832 / 120.0, 1.15, 0.55, grad);
    swell(p, normalize(vec2(-0.7, -0.7)), 6.2832 / 70.0, 1.60, 0.25, grad);
    float nearK = clamp(1.0 - dist / ripFar, 0.0, 1.0);
    nearK *= nearK;
    float rip = 0.0;
    if (ripOn > 0.5 && nearK > 0.0) {
        vec2 q = p / ripTile;
        vec2 u0 = q * ripMat0.xy + ripMat0.zw;
        vec2 u1 = q * ripMat1.xy + ripMat1.zw;
        float a0 = Texel(ripTex, u0).r;
        float a1 = Texel(ripTex, u1).r;
        rip = a0 * a1;   // the TObj MODULATE of the disc's two layers
        float a0x = Texel(ripTex, u0 + vec2(0.02, 0.0)).r;
        float a0z = Texel(ripTex, u0 + vec2(0.0, 0.02)).r;
        grad += vec2(a0x - a0, a0z - a0) * 0.35 * nearK;
    }
    float flatK = 1.0 / (1.0 + dist / 900.0);
    vec3 N = normalize(vec3(-grad.x * flatK, 1.0, -grad.y * flatK));
    // the body: clear over the shelves, deep blue offshore
    float dk = smoothstep(2.0, 46.0, depth);
    vec3 lit = amb + sunCol * max(0.0, dot(N, sunDir)) * 0.7;
    vec3 body = mix(colShallow, colDeep, dk) * lit;
    float alpha = mix(0.42, 0.96, dk);
    // the sky in the water (Fresnel), the sun's glint
    vec3 R = reflect(-V, N);
    vec3 sky = mix(horizon, skyTop, clamp(R.y * 1.6, 0.0, 1.0));
    float cosT = clamp(dot(N, V), 0.0, 1.0);
    float F = 0.03 + 0.97 * pow(1.0 - cosT, 5.0);
    vec3 c = mix(body, sky, F);
    alpha = max(alpha, F);
    float glint = pow(max(dot(R, sunDir), 0.0), 220.0);
    c += sunCol * glint * 1.6;
    alpha = max(alpha, glint);
    // the disc's ripple: its interference added on top (Phenac adds it at alpha 128), near the camera only
    c += vec3(rip) * ripGain * nearK * (lit * 0.6 + 0.4);
    // foam where the water runs shallow onto a shore, rolling in
    if (depth < foamDepth) {
        float s = 1.0 - depth / foamDepth;
        float band = 0.5 + 0.5 * sin(depth * 1.3 - t * 1.7 + rip * 3.0);
        float fm = s * smoothstep(0.35, 0.85, band * 0.7 + rip * 0.6 + s * 0.35);
        c = mix(c, vec3(0.96, 0.98, 1.0) * (amb + sunCol * 0.8), clamp(fm, 0.0, 0.9));
        alpha = max(alpha, fm);
    }
    // distance: the road's fog toward the horizon colour
    float fg = clamp((dist - fogRange.x) / max(1.0, fogRange.y - fogRange.x), 0.0, 1.0);
    c = mix(c, mix(fogCol, horizon, 0.7), fg);
    alpha = mix(alpha, 1.0, fg);
    return vec4(c, alpha * edge * color.a); // cpfloor2: * edge
}
#endif
]]

-- ocean1: the sea remade - the same depth map, waterline, ripple and fog; the water itself by water/SeaGlsl1 (shared with OceanLook's lake)
M.SHADER2 = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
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
#ifdef PIXEL
]] .. SG.PRECISION .. SG.GLSL .. [[
uniform vec3 eye;
uniform vec3 fogCol;
uniform vec2 fogRange;
uniform float shore;
uniform Image depthTex;
uniform vec4 aff1;
uniform vec4 aff2;
uniform vec4 depthRect;
uniform float bedDepth;
uniform Image ripTex;
uniform vec4 ripMat0;
uniform vec4 ripMat1;
uniform float ripTile;
uniform float ripOn;
uniform float ripFar;
uniform float ripGain;

vec4 effect(vec4 color, Image tex, vec2 uv0, vec2 sc)
{
    vec2 p = vWorld.xz;
    vec3 toEye = eye - vWorld;
    float dist = length(toEye / 1024.0) * 1024.0;
    vec3 V = toEye / max(dist, 0.001);
    vec2 loc = vec2(dot(aff1.xy, p) + aff1.z, dot(aff2.xy, p) + aff2.z);
    vec2 duv = (loc - depthRect.xy) * depthRect.zw;
    float depth = bedDepth;
    float edge = 1.0;
    float fg = clamp((dist - fogRange.x) / max(1.0, fogRange.y - fogRange.x), 0.0, 1.0);
    if (duv.x > 0.0 && duv.y > 0.0 && duv.x < 1.0 && duv.y < 1.0) {
        vec4 dm = Texel(depthTex, duv);
        depth = dm.r * 64.0;
        if (shore > 0.0) {
            // the wash creeps up and back, not everywhere at once
            float wash = 0.5 * sin(t * 0.9 + p.x * 0.021 + p.y * 0.017) + 0.45 * sin(p.x * 0.083 - p.y * 0.061 + t * 0.35) + 0.3 * sin(p.x * 0.19 + p.y * 0.23);
            depth = max(0.0, depth - dm.g * 64.0);
            edge = smoothstep(0.0, shore, depth + (wash - 0.7) * step(0.01, depth));
        }
    }
    if (fg >= 1.0) return vec4(mix(fogCol, horizon, 0.7), edge * color.a); // waterspeed: the fog hides it: no waves worked out
    vec4 c = seaLook(p, V, dist, depth, depth * 2.7, 1.0);
#ifndef SEA_LOW // water2: (LOW: two more reads a pixel for a glimmer)
    if (ripOn > 0.5 && dist < ripFar) {
        // the disc's ripple (Phenac's two layers multiplied), near the eye only
        float nearK = 1.0 - dist / ripFar;
        vec2 q = p / ripTile;
        float rip = Texel(ripTex, q * ripMat0.xy + ripMat0.zw).r * Texel(ripTex, q * ripMat1.xy + ripMat1.zw).r;
        c.rgb += vec3(rip) * ripGain * nearK * nearK * (amb * 0.6 + 0.3);
    }
#endif
    c.rgb = mix(c.rgb, mix(fogCol, horizon, 0.7), fg);
    float al = mix(c.a, 1.0, fg);
    return vec4(c.rgb, al * edge * color.a);
}
#endif
]]

-- ---- build / draw / release ---------------------------------------------------------------------------------------
local shader
local sh2 = {} -- ocean1: [low] = shader | false
local function getShader2(low) -- ocean1 (nil = the old shader draws)
  if SG.OFF then return nil end
  local k = low and 1 or 2
  if sh2[k] == nil then
    local ok, sh = pcall(love.graphics.newShader, (low and "#define SEA_LOW 1\n" or "") .. M.SHADER2)
    sh2[k] = ok and sh or false
    if not ok then M.lastShaderError = "sea2: " .. tostring(sh) end
  end
  return sh2[k] or nil
end
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shader or nil
end

M.CLIFF = 14 -- ocean1: ground this far over the water right beside it is a cliff, not a beach: no thinning out there (between two 32 u samples of a steep wall the thin water ended up to 16 u before the rock: a dry strip at the foot of the crater ring and the stacks)
local function depthImage(grid)
  local d = love.image.newImageData(grid.w, grid.h)
  local data = grid.data
  for j = 0, grid.h - 1 do
    for i = 0, grid.w - 1 do
      local v = min(1, (data[j * grid.w + i + 1] or grid.bed) / 64)
      local over = grid.land and (grid.land[j * grid.w + i + 1] or 0) or 0 -- ocean1
      if over > M.CLIFF and not SG.OFF then over = 0 end -- ocean1
      d:setPixel(i, j, v, grid.land and min(1, over / 64) or v, v, 1) -- cpfloor2: g = the land over the water
    end
  end
  local img = love.graphics.newImage(d)
  img:setFilter("linear", "linear")
  img:setWrap("clamp", "clamp")
  d:release()
  return img
end

M.depthImage = depthImage -- polish3: the harbours' sea builds its own depth map (polish/PolishSea)

-- build the sea's surface object for a segment with `sea` (nil, why when it cannot)
function M.build(f, seg, opts)
  if M.OFF then return nil, "off" end
  if not (seg and seg.sea and love and love.graphics) then return nil, "no sea" end
  local sh = getShader()
  if not sh then M.stats.failed = M.stats.failed + 1; return nil, "shader: " .. tostring(M.lastShaderError) end
  local t0 = love.timer.getTime()
  local low = opts and opts.low
  local grid = M.depthGrid(seg, low and M.DT_LOW or M.DT)
  local obj = { seg = seg, grid = grid, f = f, t = 0, aff = M.affine(seg.frame), low = low }
  obj.depth = depthImage(grid)
  M.stats.depthMs = (love.timer.getTime() - t0) * 1000
  local v = M.verts(seg)
  obj.mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 } }, v, "triangles", "static")
  -- the disc's ripple: a one-quad DiscWater build whose material animation runs (never drawn)
  M.ripple(obj, f) -- road8: the ripple remembers the TexCache its image lives in
  M.stats.builds = M.stats.builds + 1
  return obj
end

-- road8: the disc's ripple of an object (built here or in polish/PolishSea): a one-quad DiscWater build whose material
-- animation runs. Its IMAGE belongs to the field's TexCache (render/TexCache, through f.texCache): a room load releases
-- that cache (field/Field.unloadRoom), so the ripple records the cache it was built in (obj.ripTC) and M.draw builds it
-- again from the live cache when the field's cache is another one (the Saltwind crash: Driftwood's sea drawn for a
-- frame after the load, its ripple image released - "Cannot use object after it has been released").
function M.ripple(obj, f)
  if obj.rip then local cm = obj.rip; obj.rip = nil; pcall(cm.release, cm) end -- (the mesh only: the images are the cache's)
  obj.ripTC = f and f.texCache or false
  if not (f and f.texCache) then obj.ripWhy = "no TexCache"; return nil end
  local DW = require("src.colosseum.plus.water.DiscWater")
  local okR, cm = pcall(DW.build, f, { { verts = DW.discVerts(8, 0, DW.SPECS.pool.tile, nil, 4), water = "pool" } })
  if okR and cm then obj.rip = cm; obj.ripTile = DW.SPECS.pool.tile; obj.ripWhy = nil else obj.ripWhy = tostring(cm) end
  M.stats.ripples = (M.stats.ripples or 0) + 1
  return obj.rip
end

-- road8: is the ripple still in the field's live TexCache? (else rebuild it there, or drop it without a cache)
function M.rippleLive(obj)
  local f = obj and obj.f
  if not obj or obj.ripTC == nil then return obj and obj.rip ~= nil end -- (an object built without the record: as before)
  if f and obj.ripTC ~= f.texCache then
    M.stats.rippleRebuilds = (M.stats.rippleRebuilds or 0) + 1
    M.ripple(obj, f)
  end
  return obj.rip ~= nil
end

-- the ripple's live state: image, base matrix, layer-2 matrix (nil when the disc's water is not there)
function M.rippleState(obj)
  if obj and not M.rippleLive(obj) then return nil end -- road8
  local cm = obj and obj.rip
  if not cm then return nil end
  local MA = package.loaded["src.colosseum.models.MatAnim"]
  if MA and cm.matAnim then pcall(MA.ambient, cm) end
  local p = cm.parts and cm.parts[1]
  if not (p and p.image) then return nil end
  local us, ut = p.uvScale and p.uvScale[1] or 1, p.uvScale and p.uvScale[2] or 1
  local m0 = { us, ut, p.uvOffset and p.uvOffset[1] or 0, p.uvOffset and p.uvOffset[2] or 0 }
  local lay = p.layers and p.layers[1]
  local m1 = lay and lay.mat and { lay.mat[1], lay.mat[2], lay.mat[3], lay.mat[4] } or { 1, 1, 0.5, 0.5 }
  return p.image, m0, m1
end

-- a uniform the compiler dropped (unused in this build of the shader) is skipped, not an error
local function send(sh, name, ...)
  if sh:hasUniform(name) then sh:send(name, ...) end
end

local function sendVP(sh, vp)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end

local function eyeOf(f)
  if not SG.OFF then local x, y, z = SG.eyeOf(f); if x then return x, y, z end end -- ocean1: the eye that really looks (a scene's / the editor's / the glider's camera: fog and sky were worked out for the orbit's)
  local c = f.camTarget or { 0, 0, 0 }
  local cp = math.cos(f.camPitch or 0.3)
  local dist = f.camDistEff or f.camDist or 95
  return c[1] + math.sin(f.camYaw or 0) * cp * dist, c[2] + math.sin(f.camPitch or 0.3) * dist, c[3] + math.cos(f.camYaw or 0) * cp * dist
end

-- draw (CmdlMesh:draw's shape: (self, vp, opts) -> draw calls); light = road/RoadPatch's light set
function M.draw(obj, vp, opts)
  if M.OFF or not obj or not obj.mesh then return 0 end
  local sh = getShader2(obj.low) or getShader() -- ocean1
  if not sh then return 0 end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local light = (opts and opts.light) or (st and st.light) or (RP and RP.lightAt and RP.lightAt(720)) -- polish3: a town room passes its clock light (polish/PolishSea)
  if not light then return 0 end
  local f = obj.f
  local ex, ey, ez = eyeOf(f)
  obj.t0 = obj.t0 or love.timer.getTime()
  obj.t = love.timer.getTime() - obj.t0
  local g = love.graphics
  -- road8: whatever fails inside (a released object, a shader error), the pop runs: a push left open kept the field's
  -- canvas bound and the next frame stopped on "Cannot render a Canvas to itself"
  local depth0 = g.getStackDepth()
  g.push("all")
  local okD, errD = pcall(M._drawBody, obj, vp, sh, light, ex, ey, ez)
  while g.getStackDepth() > depth0 do g.pop() end
  if not okD then
    M.stats.failed = M.stats.failed + 1
    M.lastDrawError = tostring(errD)
    error(errD, 0)
  end
  M.stats.draws = M.stats.draws + 1
  return 1
end

function M._drawBody(obj, vp, sh, light, ex, ey, ez) -- road8: M.draw's body, between its push and its pop
  local g = love.graphics
  g.setShader(sh)
  sendVP(sh, vp)
  send(sh, "eye", { ex, ey, ez })
  send(sh, "t", obj.t)
  send(sh, "skyTop", light.sky)
  send(sh, "skyLow", light.low)
  if not SG.OFF then SG.sendLight(sh, light, obj.oc, obj.t, M.HORIZON_LOW) end -- ocean1
  local Ls = light.lights
  local sun = Ls.inf[1]
  send(sh, "amb", { min(1, Ls.amb[1] + 0.15), min(1, Ls.amb[2] + 0.15), min(1, Ls.amb[3] + 0.15) })
  if SG.OFF then send(sh, "sunDir", { sun[1], sun[2], sun[3] }) end -- ocean1: (sent by SG with length 1)
  send(sh, "sunCol", { sun[4], sun[5], sun[6] })
  local fog = light.fog or { 2600, 7400, light.low[1], light.low[2], light.low[3] }
  send(sh, "fogCol", { fog[3], fog[4], fog[5] })
  send(sh, "fogRange", { fog[1], fog[2] })
  send(sh, "colShallow", M.COL.shallow)
  send(sh, "colDeep", M.COL.deep)
  send(sh, "foamDepth", M.FOAM)
  local a = obj.aff
  send(sh, "aff1", { a[1], a[2], a[3], 0 })
  send(sh, "aff2", { a[4], a[5], a[6], 0 })
  local G = obj.grid
  send(sh, "depthRect", { G.x0, G.z0, 1 / (G.dt * (G.w - 1)), 1 / (G.dt * (G.h - 1)) })
  send(sh, "shore", G.land and M.SHORE or 0) -- cpfloor2 (a harbour's own depth map has no land heights)
  send(sh, "bedDepth", G.bed)
  send(sh, "depthTex", obj.depth)
  local img, m0, m1 = M.rippleState(obj)
  if img then
    pcall(img.setWrap, img, "repeat", "repeat")
    send(sh, "ripTex", img)
    send(sh, "ripMat0", m0)
    send(sh, "ripMat1", m1)
    send(sh, "ripTile", obj.ripTile or 24)
    send(sh, "ripOn", 1)
    M.stats.rippleLive = true
  else
    send(sh, "ripTex", obj.depth)
    send(sh, "ripOn", 0)
  end
  send(sh, "ripFar", SG.OFF and (obj.low and 420 or M.RIP_FAR) or (obj.low and 240 or 420)) -- ocean1
  send(sh, "ripGain", SG.OFF and M.RIP_GAIN or 0.12) -- ocean1
  -- the sky gradient (road/RoadPatch.draw3d) is the top colour down to 55 % of the view, then the low colour: just over
  -- the horizon it is mostly the top colour - the far sea meets that, not the desert haze
  local hk = M.HORIZON_LOW
  send(sh, "horizon", { light.sky[1] + (light.low[1] - light.sky[1]) * hk, light.sky[2] + (light.low[2] - light.sky[2]) * hk, light.sky[3] + (light.low[3] - light.sky[3]) * hk })
  g.setDepthMode("lequal", true)
  g.setBlendMode("alpha")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  g.draw(obj.mesh)
end

function M.release(obj)
  if not obj then return end
  if obj.mesh then pcall(obj.mesh.release, obj.mesh); obj.mesh = nil end
  if obj.depth then pcall(obj.depth.release, obj.depth); obj.depth = nil end
  if obj.rip then pcall(obj.rip.release, obj.rip); obj.rip = nil end
  obj.ripTC = nil -- road8
end

-- polish3: draw an object built elsewhere (polish/PolishSea) with a given light set
function M.drawWith(obj, vp, light) return M.draw(obj, vp, { light = light }) end

-- a CmdlMesh-like wrapper for road/RoadRiver's water list (:draw(vp, opts), :release())
function M.wrap(obj)
  return { sea = obj, draw = function(self, vp, opts) return M.draw(self.sea, vp, opts) end, release = function(self) M.release(self.sea) end }
end

return M
