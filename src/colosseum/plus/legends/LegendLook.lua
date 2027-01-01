-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 2: the COLD LOOK of the legendary quests' rooms (Frostline Trail, Frostvein Hollow, the
-- cold-plant; reused by the storm mesa and the kiln yard). Round 1's rooms drew ice as a stepped terrain patch and the
-- frost as square-cell tints; this module draws the cold things as their own surfaces, after the room and the actors
-- (hm/HmGround's TownFx hook points, "-- legends r2" lines):
--
--   look = {
--     ice      = { { x0, z0, x1, z1, y?, r? } },     -- GLOSSY ICE SHEETS: rounded, ragged soft rims (alpha falls off over
--                                                    -- the last few units), a cold-ice shader (depth tint from noise,
--                                                    -- fine cracks, view-angle fresnel, the key light's highlight)
--     frost    = { { x, z, r, a? } },                -- soft FROST decals on the floor (radial, speckled, no cell steps)
--     drifts   = { { x, z, rx, rz, h } },            -- SNOW DRIFTS: smooth lit mounds
--     icicles  = { { x0, z0, x1, z1, y, n, len } },  -- rows of ICICLES hanging under a ledge / the cave's top edge
--     crystals = { { x, z, h, n?, tilt? } },         -- ice CRYSTAL clusters (hexagonal, pointed, faintly glowing)
--     chains   = { { a = { x, y, z }, b = { x, y, z }, sag? } }, -- heavy CHAINS (the legendary's tethers)
--     glows    = { { x, y, z, r, c = { r, g, b }, pulse? } },    -- additive glows (the bird's frost aura, lamps)
--     snow     = { rate, x0, z0, x1, z1, top, wind? },           -- falling SNOW (a box over the room)
--     rain     = { rate, x0, z0, x1, z1, top, slant? },          -- RAIN streaks (the storm mesa's cloud seeding)
--     storm    = { every, at = { x, y, z }?, r? },               -- LIGHTNING: a white screen flash every ~n s, a
--                                                                -- crackle of light at `at` (the mast's top)
--     roof     = { x0, z0, x1, z1, y, depth, droop?, sides? },   -- a cave ROOF: jagged overhang along n / w / e
--     mist     = { { x, z, r, y? } },                -- low drifting MIST banks
--     sparkle  = n?,                                 -- glints twinkling on the ice (per second)
--     grade    = { r, g, b, a, vignette? },          -- the screen's cold grade + vignette (the cave's mood)
--     cam      = { dist, pitch, zone = { x0, z0, x1, z1 }? },    -- a framing camera eased in while Wes is in the zone
--     hideIce  = true?,                              -- hide hm/HmGym11's flat ice boxes (the glossy sheet replaces them)
--     -- legends r4 (the freight line, LQ03):
--     rails    = { { ax, az, bx, bz, gauge?, y? } }, railTex = <dress record>?,  -- STEEL RAILS over the disc sleepers
--     embers   = { rate, x0, z0, x1, z1, y?, top?, when? },  -- rising sparks (the kiln car's roof vents)
--     mist entries may carry c = { r, g, b } (smoke / steam), a, rise = u/s + top (a rising column), when = <cond>;
--     glows may carry when = <cond> (read twice a second from the + state)
--   }
-- Everything here is ORIGINAL geometry / shaders / particles (the disc has no ice, snow or frost surface); the walls,
-- floor and rock pieces of these rooms stay the disc's by reference. LOW / phones: fewer particles, no sparkle.
-- Pure helpers (outline, rims, drift heights) are exported for the tests.

local M = {}
M.stats = { builds = 0, ice = 0, tris = 0, snow = 0, drawMs = 0 }
local sqrt, sin, cos, floor, min, max, abs, pi = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi

-- ---- pure helpers (tests) -----------------------------------------------------------------------------------
local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
M.hash = hash

-- the outline of a rounded, slightly ragged sheet: a closed list of { x, z } (counter-clockwise seen from above)
function M.outline(s, seg, rag)
  local x0, z0, x1, z1 = min(s[1], s[3]), min(s[2], s[4]), max(s[1], s[3]), max(s[2], s[4])
  local r = min(s.r or 14, (x1 - x0) / 2 - 0.5, (z1 - z0) / 2 - 0.5)
  r = max(r, 1)
  seg = seg or 8
  rag = rag or (s.rag or 2.2)
  local pts = {}
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local function add(x, z)
    local n = hash(floor(x * 0.37), floor(z * 0.37), 11) - 0.5
    local dx, dz = x - cx, z - cz
    local d = sqrt(dx * dx + dz * dz)
    if d > 0 then x, z = x + dx / d * n * rag, z + dz / d * n * rag end
    pts[#pts + 1] = { x, z }
  end
  -- corner centres and their quarter turns (degrees), in order round the sheet
  local C = { { x1 - r, z1 - r, 0 }, { x0 + r, z1 - r, 90 }, { x0 + r, z0 + r, 180 }, { x1 - r, z0 + r, 270 } }
  for ci, c in ipairs(C) do
    for k = 0, seg do
      local a = math.rad(c[3] + 90 * k / seg)
      add(c[1] + cos(a) * r, c[2] + sin(a) * r)
    end
    -- the straight edge on to the next corner (extra points so the rag shows along it)
    local nc = C[ci % 4 + 1]
    local a2 = math.rad(nc[3])
    local ex, ez = c[1] + cos(math.rad(c[3] + 90)) * r, c[2] + sin(math.rad(c[3] + 90)) * r
    local tx, tz = nc[1] + cos(a2) * r, nc[2] + sin(a2) * r
    local L = sqrt((tx - ex) ^ 2 + (tz - ez) ^ 2)
    local n = floor(L / 10)
    for k = 1, n - 1 do add(ex + (tx - ex) * k / n, ez + (tz - ez) * k / n) end
  end
  return pts
end

-- the rim falloff: the sheet's alpha at d units in from its edge (0 at the rim, 1 past `soft`)
function M.rimAlpha(d, soft)
  soft = soft or 6
  if d <= 0 then return 0 end
  if d >= soft then return 1 end
  local t = d / soft
  return t * t * (3 - 2 * t)
end

-- a drift's height at (x, z) (0 outside its ellipse)
function M.driftHeight(dr, x, z)
  local u, v = (x - dr[1]) / dr[3], (z - dr[2]) / dr[4]
  local q = 1 - (u * u + v * v)
  if q <= 0 then return 0 end
  return dr[5] * q ^ 0.75
end

-- ---- shaders ------------------------------------------------------------------------------------------------
local VS = [[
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
]]
local SH_TEX = VS .. [[
#ifdef PIXEL
uniform vec3 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    c.rgb *= tint;
    if (c.a < 0.004) discard;
    return c;
}
#endif
]]
-- the ICE: colour from layered noise (clear deep blue under milky white), fine cracks, fresnel sky reflection, the key
-- light's specular, a frosted rim; vertex alpha = the soft rim
local SH_ICE = VS .. [[
#ifdef PIXEL
uniform Image noiseTex;
uniform vec3 eye;
uniform vec3 keyDir;
uniform vec3 keyCol;
uniform vec3 amb;
uniform vec3 deep;
uniform vec3 milk;
uniform vec3 sky;
uniform float t;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 q = vWorld.xz / 90.0;
    float n1 = Texel(noiseTex, q).r;
    float n2 = Texel(noiseTex, q * 2.3 + vec2(0.31, 0.17)).r;
    float n3 = Texel(noiseTex, vWorld.xz / 9.0 + vec2(0.71, 0.53)).r;
    // milky, frosted ice with clearer (bluer) depths in places
    float cloud = smoothstep(0.25, 0.8, n1 * 0.65 + n2 * 0.35);
    vec3 base = mix(deep, milk, 0.35 + cloud * 0.6) * (0.96 + 0.08 * n3);
    // FRACTURES: the edges of large irregular cells, hair-thin and faint (sheet ice, not water)
    vec2 g = vWorld.xz / 34.0 + vec2(n2 - 0.5, n1 - 0.5) * 0.6;
    vec2 ig = floor(g); vec2 fg = fract(g);
    float f1 = 8.0; float f2 = 8.0;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 o = vec2(float(i), float(j));
        float d = length(o + h2(ig + o) - fg);
        if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
    float crack = (1.0 - smoothstep(0.0, 0.035, f2 - f1)) * smoothstep(0.35, 0.65, n2);
    // skate SCRATCHES: long faint streaks along one way
    float s = sin((vWorld.x * 0.93 + vWorld.z * 0.37) * 1.7 + n3 * 5.0);
    float scratch = smoothstep(0.985, 1.0, s) * (0.4 + 0.6 * n1);
    vec3 nrm = normalize(vec3((n3 - 0.5) * 0.08, 1.0, (n2 - 0.5) * 0.08));
    vec3 V = eye - vWorld; // and2: scaled by its largest component first - GLES mediump (fp16) overflowed normalize() past ~256 u
    V = normalize(V / max(max(abs(V.x), abs(V.y)), max(abs(V.z), 1e-3)));
    vec3 L = normalize(keyDir);
    float diff = max(0.0, dot(nrm, L));
    vec3 col = base * (amb + keyCol * diff * 0.5);
    float fres = pow(1.0 - max(0.0, dot(nrm, V)), 4.0);
    col = mix(col, sky, clamp(0.12 + fres * 0.8, 0.0, 0.85));
    vec3 H = normalize(L + V);
    float nh = max(0.0, dot(nrm, H));
    col += keyCol * (pow(nh, 90.0) * 1.4 + pow(nh, 14.0) * 0.1);
    col += vec3(0.95, 0.98, 1.0) * (crack * 0.22 + scratch * 0.12);
    float a = color.a;
    float rim = 1.0 - smoothstep(0.25, 0.95, a);
    col = mix(col, vec3(0.94, 0.97, 1.0), rim * 0.65);
    return vec4(col, a * mix(0.86, 0.98, fres));
}
#endif
]]
-- simple lit surfaces with a baked shade in the vertex colour (drifts, icicles, crystals, chains)
local SH_LIT = VS .. [[
#ifdef PIXEL
uniform vec3 tint;
uniform Image noiseTex;
uniform float grain;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float n = Texel(noiseTex, vWorld.xz / 23.0 + vWorld.y / 41.0).r;
    vec3 c = color.rgb * tint * (1.0 - grain * 0.5 + grain * n);
    return vec4(c, color.a);
}
#endif
]]
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shaders[name] or nil
end
local function sendVP(sh, vp)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
end

-- ---- original textures --------------------------------------------------------------------------------------
local imgs = {}
local function noiseImage()
  if imgs.noise then return imgs.noise end
  local N = 128
  local d = love.image.newImageData(N, N)
  local function tile(x, y, cell, seed)
    local P = N / cell
    local fx, fy = x / cell, y / cell
    local ix, iy = floor(fx), floor(fy)
    local tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    local function h(a, b) return hash(a % P, b % P, seed) end
    local a, b, c, e = h(ix, iy), h(ix + 1, iy), h(ix, iy + 1), h(ix + 1, iy + 1)
    return (a + (b - a) * tx) + ((c + (e - c) * tx) - (a + (b - a) * tx)) * ty
  end
  d:mapPixel(function(x, y)
    local v = tile(x, y, 32, 3) * 0.5 + tile(x, y, 16, 5) * 0.3 + tile(x, y, 8, 7) * 0.2
    return v, v, v, 1
  end)
  local im = love.graphics.newImage(d)
  im:setWrap("repeat", "repeat")
  im:setFilter("linear", "linear")
  imgs.noise = im
  return im
end
local function puffImage()
  if imgs.puff then return imgs.puff end
  local N = 64
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local a = max(0, 1 - sqrt(dx * dx + dy * dy)) ^ 1.6
    return 1, 1, 1, a
  end)
  imgs.puff = love.graphics.newImage(d)
  imgs.puff:setFilter("linear", "linear")
  return imgs.puff
end
-- frost: a soft round patch broken into rime speckles and feathery streaks
local function frostImage()
  if imgs.frost then return imgs.frost end
  local N = 128
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local r = sqrt(dx * dx + dy * dy)
    local ang = math.atan2(dy, dx)
    local feather = 0.5 + 0.5 * sin(ang * 23 + hash(floor(ang * 9), 1, 3) * 6 + r * 9)
    local speck = hash(x, y, 9)
    local body = max(0, 1 - r) ^ 0.9
    local a = body * (0.45 + 0.35 * feather) * (0.6 + 0.4 * speck)
    a = a + (speck > 0.93 and body * 0.5 or 0)
    return 1, 1, 1, min(1, a)
  end)
  imgs.frost = love.graphics.newImage(d)
  imgs.frost:setFilter("linear", "linear")
  return imgs.frost
end
-- a four-point glint
local function starImage()
  if imgs.star then return imgs.star end
  local N = 32
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(x, y)
    local dx, dy = abs((x + 0.5) / N * 2 - 1), abs((y + 0.5) / N * 2 - 1)
    local a = max(0, 1 - dx * 8) * max(0, 1 - dy) + max(0, 1 - dy * 8) * max(0, 1 - dx) + max(0, 1 - sqrt(dx * dx + dy * dy) * 2.4) ^ 2
    return 1, 1, 1, min(1, a)
  end)
  imgs.star = love.graphics.newImage(d)
  imgs.star:setFilter("linear", "linear")
  return imgs.star
end

-- ---- geometry -----------------------------------------------------------------------------------------------
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }
local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
local function quad(v, a, b, c, d) tri(v, a, b, c); tri(v, a, c, d) end
-- STRENGTH r4 (coordinator: icicles / crystals / roofs rendered pure white): love.graphics.newMesh from tables takes
-- colour components 0..1 (also for a "byte" attribute), but the builders below write 0..255, so every one clamped to 1.
-- Each vertex with a component > 1 is copied with r, g, b, a / 255 (copied: quads share vertex tables); vertices already
-- in 0..1 (polish/SnowB's drifts) pass as they are.
function M.unitColours(verts)
  local out = {}
  for i, v in ipairs(verts) do
    if (v[6] or 0) > 1 or (v[7] or 0) > 1 or (v[8] or 0) > 1 or (v[9] or 0) > 1 then
      out[i] = { v[1], v[2], v[3], v[4], v[5], v[6] and v[6] / 255, v[7] and v[7] / 255, v[8] and v[8] / 255, v[9] and v[9] / 255 }
    else out[i] = v end
  end
  return out
end
local function mesh(verts)
  if #verts == 0 then return nil end
  verts = M.unitColours(verts) -- STRENGTH r4
  local ok, m = pcall(love.graphics.newMesh, FMT, verts, "triangles", "static")
  return ok and m or nil
end
-- a light term for baked shading: the key direction (normalised) . n, plus ambient
local KEY = { 0.25, 0.85, 0.46 }
local function shade(nx, ny, nz, ambK)
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L == 0 then return 1 end
  local d = (nx * KEY[1] + ny * KEY[2] + nz * KEY[3]) / L
  return (ambK or 0.55) + (1 - (ambK or 0.55)) * max(0, d)
end

-- the ice sheets: rings inset from the outline (alpha = the soft rim), a fan in the middle
-- legends r3: the floor's own height where a room has TERRAIN RELIEF (polish/PolishRelief): the decals, drifts and
-- rocks follow it (set by M.bindGround for the room being built; nil = the flat floor at y 0)
M.groundH = nil
function M.bindGround(f)
  local pr = f and f.rec and f.rec.plusRoom
  local R = pr and pr.ground and pr.ground._relief
  if R then
    local PR = require("src.colosseum.plus.polish.PolishRelief")
    M.groundH = function(x, z) return PR.floorH(R, x, z) end
  else M.groundH = nil end
  return M.groundH
end
local function gy(x, z) local g = M.groundH; return g and g(x, z) or 0 end
M.gy = gy

function M.iceVerts(look, off)
  local v = {}
  for _, s in ipairs(look.ice or {}) do
   if not (off and off[s]) then -- legends r4: a sheet with `when` (the ICE type puzzle's walkway once frozen)
    local y = (s.y or s[5] or gy((s[1] + s[3]) / 2, (s[2] + s[4]) / 2)) + 0.32 -- legends r3: on relief, the pad's own height
    local pts = M.outline(s)
    local cx, cz = 0, 0
    for _, p in ipairs(pts) do cx, cz = cx + p[1], cz + p[2] end
    cx, cz = cx / #pts, cz / #pts
    local soft = s.soft or 6
    local rings = { 0, soft * 0.35, soft, soft * 2.2 }
    local R = {}
    for ri, d in ipairs(rings) do
      R[ri] = {}
      for i, p in ipairs(pts) do
        local dx, dz = cx - p[1], cz - p[2]
        local L = sqrt(dx * dx + dz * dz)
        local k = L > 0 and min(d, L * 0.8) / L or 0
        R[ri][i] = { p[1] + dx * k, y, p[2] + dz * k, 0, 0, 255, 255, 255, floor(255 * M.rimAlpha(d, soft) + 0.5) }
      end
    end
    local n = #pts
    for ri = 1, #rings - 1 do
      for i = 1, n do
        local j = i % n + 1
        quad(v, R[ri][i], R[ri][j], R[ri + 1][j], R[ri + 1][i])
      end
    end
    local c = { cx, y, cz, 0, 0, 255, 255, 255, 255 }
    local last = R[#rings]
    for i = 1, n do tri(v, c, last[i], last[i % n + 1]) end
    M.stats.ice = M.stats.ice + 1
  end
   end
  return v
end


-- the frost decals: textured quads on the floor, turned by a hash (legends r3: a 3 x 3 grid that follows the relief)
function M.frostVerts(look)
  local v = {}
  for i, fr in ipairs(look.frost or {}) do
    local x, z, r = fr[1], fr[2], fr[3]
    local y = (fr.y or 0) + 0.18 + i * 0.004
    local a = floor(255 * (fr[4] or fr.a or 0.6))
    local ang = hash(x, z, 4) * pi * 2
    local c, s = cos(ang) * r, sin(ang) * r
    if not M.groundH or fr.y then
      quad(v, { x - c + s, y, z - s - c, 0, 0, 236, 244, 255, a }, { x + c + s, y, z + s - c, 1, 0, 236, 244, 255, a },
        { x + c - s, y, z + s + c, 1, 1, 236, 244, 255, a }, { x - c - s, y, z - s + c, 0, 1, 236, 244, 255, a })
    else
      local N = 4
      local P = {}
      for j = 0, N do
        P[j] = {}
        for i = 0, N do
          local u, w = i / N, j / N
          local px, pz = x + (2 * u - 1) * c - (2 * w - 1) * s, z + (2 * u - 1) * s + (2 * w - 1) * c
          P[j][i] = { px, gy(px, pz) + y, pz, u, w, 236, 244, 255, a }
        end
      end
      for j = 0, N - 1 do for i = 0, N - 1 do quad(v, P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]) end end
    end
  end
  return v
end

-- snow drifts: elliptical mounds (rings x spokes), shade baked from the slope
function M.driftVerts(look)
  local v = {}
  local RINGS, SPOKES = 6, 18
  local list = {}
  for _, dr in ipairs(look.drifts or {}) do list[#list + 1] = dr end
  for _, dr in ipairs(M.capsOf and M.capsOf(look) or {}) do list[#list + 1] = dr end
  for _, dr in ipairs(list) do
    local base = dr.y or 0
    local follow = M.groundH and not dr.y -- legends r3: on relief the drift sits on the ground
    local P = {}
    for ri = 0, RINGS do
      P[ri] = {}
      local u = ri / RINGS
      for si = 0, SPOKES - 1 do
        local a = si / SPOKES * pi * 2
        local wob = 1 + (hash(si, floor(dr[1] + dr[2]), 5) - 0.5) * 0.22
        local x, z = dr[1] + cos(a) * dr[3] * u * wob, dr[2] + sin(a) * dr[4] * u * wob
        local h = dr[5] * max(0, 1 - u * u) ^ 0.75
        -- slope normal (radial) for the shade
        local dh = dr[5] * 1.5 * u
        local nx, nz = cos(a) * dh / max(1, dr[3]), sin(a) * dh / max(1, dr[4])
        local sh = shade(nx, 1, nz, 0.62)
        local cc = floor(min(255, 238 * sh + 10))
        P[ri][si] = { x, (follow and gy(x, z) or base) + h - (ri == RINGS and 0.4 or 0), z, 0, 0, floor(cc * 0.93), floor(cc * 0.96), min(255, cc + 8), 255 }
      end
    end
    for ri = 0, RINGS - 1 do
      for si = 0, SPOKES - 1 do
        local sj = (si + 1) % SPOKES
        quad(v, P[ri][si], P[ri][sj], P[ri + 1][sj], P[ri + 1][si])
      end
    end
  end
  return v
end

pcall(function() require("src.colosseum.plus.polish.SnowB").wrap(M) end) -- polishB r2: the drifts shaded as packed snow (polish/SnowB)

-- a cone pointing down from (x, y, z): an icicle (6 sides)
local function icicle(v, x, y, z, r, len, a)
  local tip = { x, y - len, z, 0, 0, 230, 246, 255, a }
  local ring = {}
  for k = 0, 5 do
    local ang = k / 6 * pi * 2
    local nx, nz = cos(ang), sin(ang)
    local sh = shade(nx, 0.3, nz, 0.6)
    ring[k] = { x + nx * r, y, z + nz * r, 0, 0, floor(170 * sh + 60), floor(205 * sh + 45), 255, a }
  end
  for k = 0, 5 do tri(v, ring[k], ring[(k + 1) % 6], tip) end
end
function M.icicleVerts(look)
  local v = {}
  for _, row in ipairs(look.icicles or {}) do
    local n = row[6] or 8
    for i = 1, n do
      local t = (i - 0.5) / n + (hash(i, row[1], 2) - 0.5) / n * 0.8
      local x = row[1] + (row[3] - row[1]) * t
      local z = row[2] + (row[4] - row[2]) * t
      local len = (row[7] or 10) * (0.45 + 0.75 * hash(i, row[2], 8))
      icicle(v, x, row[5], z, 0.7 + len * 0.09, len, 225)
      if hash(i, row[3], 6) > 0.5 then icicle(v, x + 1.6, row[5], z + 0.8, 0.5, len * 0.45, 215) end
    end
  end
  return v
end

-- a crystal: a hexagonal prism with a pointed cap, leaning
local function crystal(v, x, y, z, r, h, lx, lz, glow)
  local top = { x + lx * h, y + h, z + lz * h }
  local cap = { x + lx * h * 1.3, y + h * 1.3, z + lz * h * 1.3, 0, 0, 240, 252, 255, 235 }
  local lo, hi = {}, {}
  for k = 0, 5 do
    local ang = k / 6 * pi * 2 + 0.3
    local nx, nz = cos(ang), sin(ang)
    local sh = shade(nx, 0.2, nz, 0.5)
    local cr, cg, cb = floor(110 * sh + 70 * glow), floor(180 * sh + 50 * glow), floor(min(255, 225 * sh + 40))
    lo[k] = { x + nx * r, y - 1, z + nz * r, 0, 0, cr, cg, cb, 220 }
    hi[k] = { top[1] + nx * r, top[2], top[3] + nz * r, 0, 0, min(255, cr + 40), min(255, cg + 40), 255, 230 }
  end
  for k = 0, 5 do
    local j = (k + 1) % 6
    quad(v, lo[k], lo[j], hi[j], hi[k])
    tri(v, hi[k], hi[j], cap)
  end
end
function M.crystalVerts(look)
  local v = {}
  for ci, c in ipairs(look.crystals or {}) do
    local n = c.n or c[4] or 5
    for i = 1, n do
      local a = hash(i, ci, 3) * pi * 2
      local d = (i == 1) and 0 or (1.5 + hash(i, ci, 4) * c[3] * 0.25)
      local h = c[3] * ((i == 1) and 1 or (0.35 + 0.5 * hash(i, ci, 5)))
      local tilt = (c.tilt or 0.35) * ((i == 1) and 0.2 or 1)
      crystal(v, c[1] + cos(a) * d, c.y or 0, c[2] + sin(a) * d, max(0.8, h * 0.12), h, cos(a) * tilt, sin(a) * tilt, c.glow or 0.4)
    end
  end
  return v
end

-- a chain: alternating flat links along a sagging curve
function M.chainVerts(look)
  local v = {}
  for _, ch in ipairs(look.chains or {}) do
    local a, b = ch.a, ch.b
    local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
    local n = max(2, floor(L / 3.2))
    local sag = ch.sag or L * 0.12
    local function at(t)
      return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - sag * 4 * t * (1 - t), a[3] + (b[3] - a[3]) * t
    end
    for i = 0, n - 1 do
      local x0, y0, z0 = at(i / n)
      local x1, y1, z1 = at((i + 1) / n)
      local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
      local dl = sqrt(dx * dx + dy * dy + dz * dz)
      if dl > 0 then dx, dy, dz = dx / dl, dy / dl, dz / dl end
      -- a side vector: alternate between "up-ish" and "sideways" for the interlocked look
      local sx, sy, sz
      if i % 2 == 0 then sx, sy, sz = -dz, 0, dx else sx, sy, sz = dy * dx, -(dx * dx + dz * dz), dy * dz end
      local sl = sqrt(sx * sx + sy * sy + sz * sz)
      if sl < 1e-4 then sx, sy, sz, sl = 1, 0, 0, 1 end
      local w = 0.85
      sx, sy, sz = sx / sl * w, sy / sl * w, sz / sl * w
      local sh = (i % 2 == 0) and 150 or 110
      local col = { 0, 0, sh, sh, floor(sh * 1.08), 255 }
      local function V(x, y, z) return { x, y, z, col[1], col[2], col[3], col[4], col[5], col[6] } end
      local e0x, e0y, e0z = x0 - dx * 0.4, y0 - dy * 0.4, z0 - dz * 0.4
      local e1x, e1y, e1z = x1 + dx * 0.4, y1 + dy * 0.4, z1 + dz * 0.4
      -- an open link: two rails and two end bars (a flat ring)
      local r = 0.32
      for _, sgn in ipairs({ -1, 1 }) do
        local ox, oy, oz = sx * sgn, sy * sgn, sz * sgn
        quad(v, V(e0x + ox, e0y + oy - r, e0z + oz), V(e1x + ox, e1y + oy - r, e1z + oz), V(e1x + ox, e1y + oy + r, e1z + oz), V(e0x + ox, e0y + oy + r, e0z + oz))
      end
      quad(v, V(e0x - sx, e0y - sy - r, e0z - sz), V(e0x + sx, e0y + sy - r, e0z + sz), V(e0x + sx, e0y + sy + r, e0z + sz), V(e0x - sx, e0y - sy + r, e0z - sz))
      quad(v, V(e1x - sx, e1y - sy - r, e1z - sz), V(e1x + sx, e1y + sy - r, e1z + sz), V(e1x + sx, e1y + sy + r, e1z + sz), V(e1x - sx, e1y - sy + r, e1z - sz))
    end
  end
  return v
end

-- the cave ROOF: a jagged rock overhang along the north / west / east walls (the camera side stays open), sloping
-- down into the room - the cave's ceiling read without hiding the floor; `roof = { x0, z0, x1, z1, y, depth, droop?, sides? }`
function M.roofVerts(look)
  local v = {}
  local R = look.roof
  if type(R) ~= "table" then return v end
  local x0, z0, x1, z1, y = R[1], R[2], R[3], R[4], R[5]
  local depth, droop = R[6] or 30, R.droop or 14
  local sides = R.sides or "nwe"
  local function strip(ax, az, bx, bz, ix, iz, seed)
    local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local n = max(2, floor(L / 9))
    local prevO, prevI
    for k = 0, n do
      local t = k / n
      local x, z = ax + (bx - ax) * t, az + (bz - az) * t
      local j = hash(k, seed, 13)
      local d = depth * (0.55 + 0.7 * j)
      local dy = droop * (0.6 + 0.8 * hash(k, seed, 17))
      local o = { x - ix * 2, y + 4, z - iz * 2, 0, 0, 34, 38, 48, 255 }
      local mid = { x + ix * d * 0.55, y - dy * 0.45, z + iz * d * 0.55, 0, 0, 62, 68, 82, 255 }
      local i = { x + ix * d, y - dy, z + iz * d, 0, 0, 92, 100, 118, 255 }
      if prevO then
        quad(v, prevO[1], o, mid, prevO[2])
        quad(v, prevO[2], mid, i, prevO[3])
      end
      prevO = { o, mid, i }
    end
  end
  if sides:find("n") then strip(x0, z0, x1, z0, 0, 1, 1) end
  if sides:find("w") then strip(x0, z0, x0, z1 - (R.openSouth or 40), 1, 0, 2) end
  if sides:find("e") then strip(x1, z0, x1, z1 - (R.openSouth or 40), -1, 0, 3) end
  return v
end

-- ---- ROCKS in the room's own disc rock (built into the dressed mesh: the room's light set lights them) -----------------
--   look.rocks = { { x, z, r, h, y?, lean?, snow = true? } }, look.rockTex = <dress record>? (default ground.dress.wall)
-- Irregular lumps (rings x spokes, jittered by a hash), the picture the room's rock sheet BY REFERENCE (hm/HmDress), a
-- baked foot shadow in the vertex colour. `snow` adds a cap (a LegendLook drift on top).
function M.rockMesh(k, rect, seed)
  local out = {}
  local N, rings = 11, { { 0, 1.0 }, { 0.3, 1.04 }, { 0.62, 0.86 }, { 0.86, 0.55 }, { 1.0, 0.18 } }
  local x, z, r, h, y0 = k[1], k[2], k[3], k[4], k.y or (gy(k[1], k[2]) - 1) -- legends r3: on relief, sunk 1 u into the ground
  local lean = k.lean or 0
  local P = {}
  for ri, rg in ipairs(rings) do
    P[ri] = {}
    for i = 0, N - 1 do
      local a = i / N * pi * 2
      local j = 0.72 + 0.5 * hash(i, ri + seed, 7)
      local rr = r * rg[2] * j
      local yy = y0 + h * rg[1] * (ri == 1 and 1 or (0.85 + 0.3 * hash(i, ri + seed, 9))) - (ri == 1 and 0.4 or 0)
      P[ri][i] = { x + cos(a) * rr + lean * rg[1] * h * 0.3, yy, z + sin(a) * rr }
    end
  end
  local apex = { x + lean * h * 0.3, y0 + h * (0.95 + 0.15 * hash(seed, 1, 3)), z }
  local function uv(i, ri) return rect[1] + (rect[2] - rect[1]) * (i / N), rect[4] - (rect[4] - rect[3]) * ((ri - 1) / #rings) end
  local function col(ri) local c = floor(150 + 105 * (ri - 1) / (#rings - 1)); return c end
  local function put(p, u, v, c, n)
    out[#out + 1] = p[1]; out[#out + 1] = p[2]; out[#out + 1] = p[3]; out[#out + 1] = u; out[#out + 1] = v
    out[#out + 1] = c; out[#out + 1] = c; out[#out + 1] = min(255, c + 6); out[#out + 1] = 255
    out[#out + 1] = n[1]; out[#out + 1] = n[2]; out[#out + 1] = n[3]
  end
  local function nrm(a, b, c, want)
    local ax, ay, az = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local bx, by, bz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    if l < 1e-9 then return { 0, 1, 0 } end
    nx, ny, nz = nx / l, ny / l, nz / l
    if want and nx * want[1] + ny * want[2] + nz * want[3] < 0 then nx, ny, nz = -nx, -ny, -nz end
    return { nx, ny, nz }
  end
  for ri = 1, #rings - 1 do
    for i = 0, N - 1 do
      local j = (i + 1) % N
      local a, b, c, d = P[ri][i], P[ri][j], P[ri + 1][j], P[ri + 1][i]
      local n = nrm(a, b, d, { (a[1] + b[1]) / 2 - x, 0.4, (a[3] + b[3]) / 2 - z })
      local u0, v0 = uv(i, ri); local u1, v1 = uv(i + 1, ri + 1)
      put(a, u0, v0, col(ri), n); put(b, u1, v0, col(ri), n); put(c, u1, v1, col(ri + 1), n)
      put(a, u0, v0, col(ri), n); put(c, u1, v1, col(ri + 1), n); put(d, u0, v1, col(ri + 1), n)
    end
  end
  local top = #rings
  for i = 0, N - 1 do
    local j = (i + 1) % N
    local a, b = P[top][i], P[top][j]
    local n = nrm(a, b, apex, { 0, 1, 0 })
    local u0, v0 = uv(i, top); local u1 = uv(i + 1, top)
    put(a, u0, v0, 255, n); put(b, u1, v0, 255, n); put(apex, (u0 + u1) / 2, rect[3], 255, n)
  end
  return out
end
-- legends r4: STEEL RAILS over a track bed (the freight line's yards and tunnels):
--   look.rails = { { ax, az, bx, bz, gauge = u?, y = u?, h = u?, w = u? } }, look.railTex = <dress record>
-- Two bars per track (head + web read as one rounded bar: a lit top face, two sides, a darker foot strip), tiled with
-- the picture every `tile` u along the run so nothing stretches. The sleepers under them are the disc's own
-- (assets/catalog/legends `track_ties`, placed as props). Pure (tested).
function M.railVerts(look, rect, tile)
  local out = {}
  rect = rect or { 0, 1, 0, 1 }
  tile = tile or 24
  local function put(p, u, v, c, n)
    out[#out + 1] = p[1]; out[#out + 1] = p[2]; out[#out + 1] = p[3]; out[#out + 1] = u; out[#out + 1] = v
    out[#out + 1] = c; out[#out + 1] = c; out[#out + 1] = min(255, c + 8); out[#out + 1] = 255
    out[#out + 1] = n[1]; out[#out + 1] = n[2]; out[#out + 1] = n[3]
  end
  for _, r in ipairs(look.rails or {}) do
    local ax, az, bx, bz = r[1], r[2], r[3], r[4]
    local dx, dz = bx - ax, bz - az
    local L = sqrt(dx * dx + dz * dz)
    if L > 1 then
      local tx, tz = dx / L, dz / L
      local nx, nz = -tz, tx                       -- across the track
      local g2 = (r.gauge or 12) / 2
      local y0 = r.y or 1
      local h, w = r.h or 1.5, (r.w or 1.4) / 2
      local n = max(1, floor(L / tile + 0.5))
      for side = -1, 1, 2 do
        local ox, oz = nx * g2 * side, nz * g2 * side
        for k = 0, n - 1 do
          local s0, s1 = L * k / n, L * (k + 1) / n
          local x0, z0 = ax + tx * s0 + ox, az + tz * s0 + oz
          local x1, z1 = ax + tx * s1 + ox, az + tz * s1 + oz
          local u0, u1, v0, v1 = rect[1], rect[2], rect[3], rect[4]
          local yb, yt = y0 + gy(x0, z0), y0 + gy(x0, z0) + h
          local yb1, yt1 = y0 + gy(x1, z1), y0 + gy(x1, z1) + h
          -- the top (the polished head: bright)
          local a, b = { x0 - nx * w, yt, z0 - nz * w }, { x1 - nx * w, yt1, z1 - nz * w }
          local c, d = { x1 + nx * w, yt1, z1 + nz * w }, { x0 + nx * w, yt, z0 + nz * w }
          local up = { 0, 1, 0 }
          put(a, u0, v0, 250, up); put(b, u1, v0, 250, up); put(c, u1, v1, 250, up)
          put(a, u0, v0, 250, up); put(c, u1, v1, 250, up); put(d, u0, v1, 250, up)
          -- the two sides (the web, darker toward the foot)
          for s2 = -1, 1, 2 do
            local sx, sz = nx * w * s2, nz * w * s2
            local p, q = { x0 + sx, yt, z0 + sz }, { x1 + sx, yt1, z1 + sz }
            local r2, t2 = { x1 + sx * 1.6, yb1, z1 + sz * 1.6 }, { x0 + sx * 1.6, yb, z0 + sz * 1.6 }
            local nn = { nx * s2, 0.2, nz * s2 }
            put(p, u0, v0, 200, nn); put(q, u1, v0, 200, nn); put(r2, u1, v1, 120, nn)
            put(p, u0, v0, 200, nn); put(r2, u1, v1, 120, nn); put(t2, u0, v1, 120, nn)
          end
        end
      end
    end
  end
  return out
end

function M.extend(f, def, parts)
  local look = M.def(f)
  if look and look.rails and #look.rails > 0 and type(parts) == "table" then -- legends r4: rails in the room's light
    local D = require("src.colosseum.plus.hm.HmDress")
    local S = D.resolve(f, look.railTex or (def.dress and def.dress.trim))
    if S then
      M.bindGround(f)
      local v = M.railVerts(look, S.rect, look.railTile or 24)
      if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "legend_rail" } end
      M.stats.rails = #look.rails
    end
  end
  if not (look and look.rocks and #look.rocks > 0) or type(parts) ~= "table" then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local S = D.resolve(f, look.rockTex or (def.dress and def.dress.wall))
  if not S then return parts end
  M.bindGround(f) -- legends r3
  local v = {}
  for i, k in ipairs(look.rocks) do
    for _, x in ipairs(M.rockMesh(k, S.rect, i * 13)) do v[#v + 1] = x end
  end
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "legend_rock" } end
  M.stats.rocks = #look.rocks
  return parts
end
-- the snow caps of the rocks (drifts on top)
function M.capsOf(look)
  local out = {}
  for _, k in ipairs(look.rocks or {}) do
    if k.snow then out[#out + 1] = { k[1] + (k.lean or 0) * k[4] * 0.25, k[2], k[3] * 0.55, k[3] * 0.5, k[3] * 0.22, y = (k.y or (gy(k[1], k[2]) - 1)) + k[4] * 0.8 } end -- legends r3: on relief
  end
  return out
end

-- ---- build / release -----------------------------------------------------------------------------------------
local function lowGfx()
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end

function M.def(f)
  local pr = f and f.rec and f.rec.plusRoom
  local lk = pr and pr.look
  return type(lk) == "table" and lk or nil
end

function M.build(st, f)
  if M.OFF then return nil end
  local look = M.def(f)
  if not look or not (love and love.graphics) then return nil end
  local lk = { t = 0, def = look, low = lowGfx(), snow = {}, mist = {}, glints = {} }
  if M.GPU ~= false then pcall(function() lk.gpu = require("src.colosseum.plus.legends.WeatherGpu").setup(look, lk.low) end) end -- cpplaces2: snow / rain / embers on the GPU (legends/WeatherGpu; nil = the CPU particles below)
  M.bindGround(f) -- legends r3: relief
  -- legends r4: ice sheets with `when` (read now; update() rebuilds the sheets when one turns on / off)
  lk.iceOff = {}
  for _, e in ipairs(look.ice or {}) do
    if e.when then
      local ok, on = pcall(function() return st.session and st.session.field and st.session.field:cond(e.when, f) end)
      if not (ok and on) then lk.iceOff[e] = true end
    end
  end
  lk.ice = mesh(M.iceVerts(look, lk.iceOff))
  lk.frost = mesh(M.frostVerts(look))
  local solid = {}
  for _, fn in ipairs({ M.driftVerts, M.roofVerts }) do for _, x in ipairs(fn(look)) do solid[#solid + 1] = x end end
  lk.solid = mesh(solid)
  local clear = {}
  for _, fn in ipairs({ M.icicleVerts, M.crystalVerts }) do for _, x in ipairs(fn(look)) do clear[#clear + 1] = x end end
  lk.clear = mesh(clear)
  lk.chains = mesh(M.chainVerts(look))
  lk.tris = (#solid + #clear) / 3
  for _, m in ipairs(look.mist or {}) do
    if m[1] == nil and m.x then m = setmetatable({ m.x, m.z, m.r }, { __index = m }) end -- weather2: a named mist { x, z, r, y, c, a } (WHIRL SHOALS) - the build failed on it (nil arithmetic) and the room's storm look (rain, lightning, grade) never showed
    for k = 1, (lk.low and 2 or 4) do
      lk.mist[#lk.mist + 1] = { x = m[1] + (math.random() - 0.5) * m[3], y = (m.y or gy(m[1], m[2])) + 3 + math.random() * 4, z = m[2] + (math.random() - 0.5) * m[3],
        s = m[3] * (0.35 + math.random() * 0.25), ph = math.random() * 6, cx = m[1], cz = m[2], r = m[3], src = m, rise = m.rise } -- legends r4: src (its `when` / colour `c`)
    end
  end
  pcall(require("src.colosseum.plus.legends.LegendLife").build, lk, look, M.U) -- legends r11: room life (decals, light pools, birds, dust, flags)
  st.legendLook = lk
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = lk.tris
  return lk
end

function M.release(st)
  local lk = st and st.legendLook
  if not lk then return end
  pcall(require("src.colosseum.plus.legends.LegendLife").release, lk) -- legends r11
  for _, k in ipairs({ "ice", "frost", "solid", "clear", "chains", "stream" }) do if lk[k] and lk[k].release then pcall(lk[k].release, lk[k]) end; lk[k] = nil end
  st.legendLook = nil
end

-- ---- per frame -----------------------------------------------------------------------------------------------
local function inZone(z, x, zz) return x >= z[1] and x <= z[3] and zz >= z[2] and zz <= z[4] end

function M.update(st, f, dt)
  local lk = st and st.legendLook
  if not lk then return end
  lk.t = lk.t + dt
  local look = lk.def
  -- the flat ice boxes of hm/HmGym11 give way to the glossy sheets
  if look.hideIce then
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local os_ = HO and HO.state
    for _, o in ipairs(os_ and os_.list or {}) do if o.kind == "ice" and o.actor then o.actor.hidden = true end end
  end
  -- falling snow in a box over the room, near the camera
  local sn = not (lk.gpu and lk.gpu.snow) and look.snow -- cpplaces2: (the GPU moves its own snow)
  if sn then
    local rate = (sn.rate or sn[1] or 40) * (lk.low and 0.4 or 1)
    lk.sAcc = (lk.sAcc or 0) + dt * rate
    local cap = lk.low and 160 or 420
    while lk.sAcc >= 1 do
      lk.sAcc = lk.sAcc - 1
      if #lk.snow < cap then
        local c = f.camTarget or { 0, 0, 0 }
        local x0, z0, x1, z1 = max(sn.x0 or -200, c[1] - 170), max(sn.z0 or -300, c[3] - 200), min(sn.x1 or 200, c[1] + 170), min(sn.z1 or 300, c[3] + 140)
        if x1 > x0 and z1 > z0 then
          lk.snow[#lk.snow + 1] = { x = x0 + (x1 - x0) * math.random(), y = (sn.top or 110) * (0.6 + 0.4 * math.random()), z = z0 + (z1 - z0) * math.random(),
            vy = -(9 + math.random() * 8), ph = math.random() * 6, s = 0.35 + math.random() * 0.45 }
          M.stats.snow = M.stats.snow + 1
        end
      end
    end
    local wind = sn.wind or 4
    for i = #lk.snow, 1, -1 do
      local p = lk.snow[i]
      p.x = p.x + (wind + sin(lk.t * 1.3 + p.ph) * 3) * dt
      p.z = p.z + cos(lk.t * 0.9 + p.ph) * 2 * dt
      p.y = p.y + p.vy * dt
      if p.y < (sn.floor or 0) then table.remove(lk.snow, i) end
    end
  end
  -- rain streaks
  local rn = not (lk.gpu and lk.gpu.rain) and look.rain -- cpplaces2: (the GPU moves its own rain)
  if rn then
    local rate = (rn.rate or 160) * (lk.low and 0.4 or 1)
    lk.rAcc = (lk.rAcc or 0) + dt * rate
    lk.rain = lk.rain or {}
    local cap = lk.low and 220 or 600
    while lk.rAcc >= 1 do
      lk.rAcc = lk.rAcc - 1
      if #lk.rain < cap then
        local c = f.camTarget or { 0, 0, 0 }
        local x0, z0, x1, z1 = max(rn.x0 or -300, c[1] - 170), max(rn.z0 or -400, c[3] - 200), min(rn.x1 or 300, c[1] + 170), min(rn.z1 or 400, c[3] + 140)
        if x1 > x0 and z1 > z0 then
          lk.rain[#lk.rain + 1] = { x = x0 + (x1 - x0) * math.random(), y = (rn.top or 160) * (0.5 + 0.5 * math.random()) + c[2], z = z0 + (z1 - z0) * math.random(),
            vy = -(150 + math.random() * 60), vx = rn.slant or 18 }
        end
      end
    end
    for i = #lk.rain, 1, -1 do
      local p = lk.rain[i]
      p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
      if p.y < (rn.floor or -20) then table.remove(lk.rain, i) end
    end
  end
  local sm = look.storm
  if sm then
    lk.nextBolt = lk.nextBolt or (2 + math.random() * (sm.every or 7))
    -- polish15: a STRIKE, not a fog - the flash dies in ~0.15 s with one flicker after it (round 2's 0.4 s alpha fade, caught
    -- by any still frame, read as a white haze over the whole view: the coordinator's lq02_mesa critique)
    lk.bolt = max(0, (lk.bolt or 0) - dt * (sm.decay or 7))
    if lk.flick and lk.t >= lk.flick then lk.bolt = max(lk.bolt, 0.6); lk.flick = nil end
    if lk.t >= lk.nextBolt then
      lk.bolt = 1
      lk.flick = lk.t + 0.09 + 0.06 * math.random()
      lk.nextBolt = lk.t + (sm.every or 7) * (0.5 + math.random())
      lk.boltSeed = math.random(1000)
      pcall(function() require("src.colosseum.ColosseumAudio").play(sm.sound or 0x44, f.cache) end)
    end
  end
  -- legends r4: conditions on glows / embers / mist (`when`), read twice a second from the + state
  lk.whenT = (lk.whenT or 0) - dt
  if lk.whenT <= 0 then
    lk.whenT = 0.5
    lk.off = {}
    local ses = st.session
    for _, list in ipairs({ look.glows or {}, look.embers and { look.embers } or {}, look.mist or {}, look.pools or {} }) do -- legends r11: + pools
      for _, e in ipairs(list) do
        if e.when then
          local ok, on = pcall(function() return ses and ses.field and ses.field:cond(e.when, f) end)
          if not (ok and on) then lk.off[e] = true end
        end
      end
    end
    local changed = false
    for _, e in ipairs(look.ice or {}) do
      if e.when then
        local ok, on = pcall(function() return ses and ses.field and ses.field:cond(e.when, f) end)
        local wasOff = lk.iceOff and lk.iceOff[e] or false
        if (ok and on) == wasOff then changed = true; lk.iceOff[e] = not (ok and on) or nil end
      end
    end
    if changed then
      if lk.ice and lk.ice.release then pcall(lk.ice.release, lk.ice) end
      M.bindGround(f)
      lk.ice = mesh(M.iceVerts(look, lk.iceOff))
    end
  end
  -- legends r4: EMBERS rising from a fire (the kiln car's roof vents): orange sparks that drift up, flicker and die
  local em = look.embers
  if em and not (lk.off and lk.off[em]) and not (lk.gpu and lk.gpu.embers) then -- cpplaces2: (the GPU's own embers)
    lk.embers = lk.embers or {}
    lk.eAcc = (lk.eAcc or 0) + dt * (em.rate or 30) * (lk.low and 0.4 or 1)
    while lk.eAcc >= 1 do
      lk.eAcc = lk.eAcc - 1
      if #lk.embers < (lk.low and 60 or 180) then
        local x0, z0, x1, z1 = em.x0 or -10, em.z0 or -10, em.x1 or 10, em.z1 or 10
        lk.embers[#lk.embers + 1] = { x = x0 + (x1 - x0) * math.random(), y = (em.y or 0) + math.random() * 2, z = z0 + (z1 - z0) * math.random(),
          vy = 10 + math.random() * 14, ph = math.random() * 6, age = 0, life = 1.2 + math.random() * 1.6, s = 0.5 + math.random() * 0.7 }
      end
    end
  end
  for i = #(lk.embers or {}), 1, -1 do
    local p = lk.embers[i]
    p.age = p.age + dt
    p.x = p.x + sin(lk.t * 3 + p.ph) * 4 * dt
    p.y = p.y + p.vy * dt
    p.z = p.z + cos(lk.t * 2.3 + p.ph) * 3 * dt
    if p.age > p.life or p.y > ((em and em.top) or 200) then table.remove(lk.embers, i) end
  end
  -- glints on the ice
  if (look.sparkle or 0) > 0 and not lk.low and look.ice and #look.ice > 0 then
    lk.gAcc = (lk.gAcc or 0) + dt * look.sparkle
    while lk.gAcc >= 1 do
      lk.gAcc = lk.gAcc - 1
      local s = look.ice[math.random(#look.ice)]
      local x0, z0, x1, z1 = min(s[1], s[3]) + 6, min(s[2], s[4]) + 6, max(s[1], s[3]) - 6, max(s[2], s[4]) - 6
      if x1 > x0 and z1 > z0 and #lk.glints < 40 then
        lk.glints[#lk.glints + 1] = { x = x0 + (x1 - x0) * math.random(), y = (s.y or 0) + 0.6, z = z0 + (z1 - z0) * math.random(), age = 0, life = 0.5 + math.random() * 0.5, s = 0.9 + math.random() * 1.2 }
      end
    end
    for i = #lk.glints, 1, -1 do local g = lk.glints[i]; g.age = g.age + dt; if g.age > g.life then table.remove(lk.glints, i) end end
  end
  if lk.life then pcall(require("src.colosseum.plus.legends.LegendLife").update, lk, look, f, dt, M.U) end -- legends r11: dust
  -- mist drifts slowly round its bank
  for _, m in ipairs(lk.mist) do
    m.x = m.x + sin(lk.t * 0.13 + m.ph) * 3 * dt
    m.z = m.z + cos(lk.t * 0.11 + m.ph) * 2 * dt
  end
  -- the framing camera (eased in / out; the player's own zoom comes back when he leaves the zone)
  local cam = look.cam
  local p = f.player
  if cam and p then
    -- cpmap5: cam.spots = { { x0, z0, x1, z1, dist?, pitch? }, ... }: places where the room's own framing puts something between the
    -- eye and Wes (a captive over his head, spikes at the rim): framed for themselves while he stands there
    local spot
    if cam.spots then for i = 1, #cam.spots do local s = cam.spots[i]; if inZone(s, p.x, p.z) then spot = s; break end end end
    local inside = spot ~= nil or ((cam.dist or cam.pitch) and (not cam.zone or inZone(cam.zone, p.x, p.z)))
    local k = min(1, dt * 1.6)
    if inside then
      if not lk.camSaved then lk.camSaved = { f.camDist, f.camPitch } end
      local wd, wp = spot and spot.dist or cam.dist, spot and spot.pitch or cam.pitch
      -- roomcam1 (user: "inside the radio tower it's super zoomed out and I can't zoom in and control my camera like normal"): the framing
      -- pulled the camera back every frame against his zoom and tilt. What he turned since the last frame stays as his own offset over it
      local own = M.camOwn
      if not own or own.dist ~= cam.dist or own.pitch ~= cam.pitch then own = { dist = cam.dist, pitch = cam.pitch, zoom = 1, tilt = 0 }; M.camOwn = own end -- (kept from floor to floor)
      local was = lk.camSet
      if was then
        local r, d = f.camDist / math.max(1, was[1]), f.camPitch - was[2]
        if abs(r - 1) > 1e-6 and r > 0.8 and r < 1.25 then own.zoom = max(0.2, min(2.5, own.zoom * r)) end -- (a bigger jump is a scene's or a door's, not his)
        if abs(d) > 1e-6 and abs(d) < 0.2 then own.tilt = max(-1.2, min(1.2, own.tilt + d)) end
      end
      if wd then wd = max(25, min(600, wd * own.zoom)) end
      if wp then wp = max(0.12, min(1.35, wp + own.tilt)); own.tilt = wp - (spot and spot.pitch or cam.pitch) end
      local kz = (was and abs(own.zoom - 1) + abs(own.tilt) > 1e-6) and min(1, dt * 8) or k
      if wd then f.camDist = f.camDist + (wd - f.camDist) * kz end
      if wp then f.camPitch = f.camPitch + (wp - f.camPitch) * kz end
      lk.camSet = { f.camDist, f.camPitch }
    elseif lk.camSaved then
      lk.camSet = nil
      f.camDist = f.camDist + (lk.camSaved[1] - f.camDist) * k
      f.camPitch = f.camPitch + (lk.camSaved[2] - f.camPitch) * k
      if abs(f.camDist - lk.camSaved[1]) < 0.5 then lk.camSaved = nil end
    end
  end
  -- cpplaces2: GRADE ZONES (look.zones = { { x0, z0, x1, z1, grade = { r, g, b, a, vignette? } } }): the zone's grade eased in
  -- over the room's while Wes stands in it (THE THREE CROWNS: the THUNDERHEAD's night-storm dark, as in the montage)
  if look.zones and p then
    local want
    for _, zn in ipairs(look.zones) do if inZone(zn, p.x, p.z) then want = zn; break end end
    lk.zoneK = (lk.zoneK or 0) + ((want and 1 or 0) - (lk.zoneK or 0)) * min(1, dt * 1.2)
    if want then lk.zoneDef = want end
  end
end

-- ---- drawing -----------------------------------------------------------------------------------------------------
local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp1
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  a = (a or 1) * FX9.nearK(x, y, z, s) -- cpfxp1: never over the whole picture when the camera is close
  if a <= 0 then return end -- cpfxp1
  quad(v, { x - rx * s - ux * s, y - ry * s - uy * s, z - rz * s - uz * s, 0, 1, r, g, b, a },
    { x + rx * s - ux * s, y + ry * s - uy * s, z + rz * s - uz * s, 1, 1, r, g, b, a },
    { x + rx * s + ux * s, y + ry * s + uy * s, z + rz * s + uz * s, 1, 0, r, g, b, a },
    { x - rx * s + ux * s, y - ry * s + uy * s, z - rz * s + uz * s, 0, 0, r, g, b, a })
end
local function drawStream(lk, verts, tex)
  if #verts == 0 then return end
  local g = love.graphics
  local need = #verts
  if not lk.stream or lk.streamN < need then
    if lk.stream then pcall(lk.stream.release, lk.stream) end
    lk.streamN = max(need, 1536)
    lk.stream = g.newMesh(FMT, lk.streamN, "triangles", "stream")
  end
  lk.stream:setVertices(verts, 1, need)
  lk.stream:setDrawRange(1, need)
  lk.stream:setTexture(tex)
  g.draw(lk.stream)
end
local function eyeOf(f)
  local c = f.camTarget or { 0, 0, 0 }
  local cp = cos(f.camPitch or 0.3)
  local dist = f.camDistEff or f.camDist or 95
  return c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.3) * dist, c[3] + cos(f.camYaw or 0) * cp * dist
end
local function lightOf(st)
  local light = st and st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.55, 0.65 }, inf = { { 0.25, 0.85, 0.46, 0.7, 0.75, 0.85 } } }
  local sun = Ls.inf and Ls.inf[1] or { 0.25, 0.85, 0.46, 0.7, 0.75, 0.85 }
  return Ls.amb or { 0.5, 0.55, 0.65 }, sun
end

-- in the scene (depth-tested), after the actors
function M.draw3d(st, f, vp, view, vw, vh)
  local lk = st and st.legendLook
  if M.OFF or not lk then return end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local look = lk.def
  local amb, sun = lightOf(st)
  local noise = noiseImage()
  g.push("all")
  g.setMeshCullMode("none")
  g.setColor(1, 1, 1, 1)
  -- frost decals (under everything that stands on the floor; no depth write)
  local tex = shader("tex", SH_TEX)
  if lk.frost and tex then
    g.setShader(tex); sendVP(tex, vp)
    tex:send("tint", { min(1.15, amb[1] + sun[4] * 0.6), min(1.15, amb[2] + sun[5] * 0.6), min(1.2, amb[3] + sun[6] * 0.6) })
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    lk.frost:setTexture(frostImage())
    g.draw(lk.frost)
  end
  -- legends r11: room life (ground wear, light pools, flags, birds, dust) - its own blend / depth modes
  if lk.life and tex then
    g.setShader(tex); sendVP(tex, vp)
    pcall(require("src.colosseum.plus.legends.LegendLife").draw, lk, look, M.U, tex, view, amb, sun)
    g.setColor(1, 1, 1, 1)
  end
  -- the ice sheets
  local shI = shader("ice", SH_ICE)
  if lk.ice and shI then
    local ex, ey, ez = eyeOf(f)
    local ic = look.iceColor or {}
    g.setShader(shI); sendVP(shI, vp)
    shI:send("noiseTex", noise)
    shI:send("eye", { ex, ey, ez })
    shI:send("keyDir", { sun[1], sun[2], sun[3] })
    shI:send("keyCol", { sun[4], sun[5], sun[6] })
    shI:send("amb", { amb[1] + 0.25, amb[2] + 0.25, amb[3] + 0.25 })
    shI:send("deep", ic.deep or { 0.58, 0.74, 0.86 })
    shI:send("milk", ic.milk or { 0.9, 0.95, 0.98 })
    shI:send("sky", ic.sky or { 0.86, 0.92, 0.98 })
    pcall(shI.send, shI, "t", lk.t)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    g.draw(lk.ice)
  end
  -- drifts (opaque), icicles / crystals (translucent), chains
  local shL = shader("lit", SH_LIT)
  if shL then
    g.setShader(shL); sendVP(shL, vp)
    shL:send("noiseTex", noise)
    local k = { min(1.2, amb[1] + sun[4] * 0.55 + 0.15), min(1.2, amb[2] + sun[5] * 0.55 + 0.15), min(1.25, amb[3] + sun[6] * 0.55 + 0.18) }
    shL:send("tint", k)
    if lk.solid then shL:send("grain", 0.18); g.setDepthMode("lequal", true); g.setBlendMode("alpha"); g.draw(lk.solid) end
    if lk.chains then shL:send("grain", 0.5); g.setDepthMode("lequal", true); g.setBlendMode("alpha"); g.draw(lk.chains) end
    if lk.clear then shL:send("grain", 0.1); g.setDepthMode("lequal", false); g.setBlendMode("alpha"); g.draw(lk.clear) end
  end
  -- particles and glows
  if tex then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    g.setShader(tex); sendVP(tex, vp)
    g.setDepthMode("lequal", false)
    -- mist (alpha)
    tex:send("tint", { min(1.1, amb[1] + sun[4] * 0.5), min(1.1, amb[2] + sun[5] * 0.5), min(1.15, amb[3] + sun[6] * 0.5) })
    local v = {}
    for _, m in ipairs(lk.mist) do
      if not (lk.off and m.src and lk.off[m.src]) then -- legends r4: `when`, a colour (smoke / steam), a rising column
        local a = (m.src and m.src.a or 0.16) + 0.06 * sin(lk.t * 0.4 + m.ph)
        local c = m.src and m.src.c or { 0.88, 0.93, 1.0 }
        local yy = m.y
        if m.rise then yy = m.y + ((lk.t * m.rise + m.ph * 7) % (m.src.top or 40)) end
        bill(v, m.x, yy, m.z, rx, ry * 0.4, rz, ux, uy * 0.4, uz, m.s, c[1], c[2], c[3], a)
      end
    end
    for _, p in ipairs(lk.snow) do bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s, 1, 1, 1, 0.85) end
    g.setBlendMode("alpha")
    drawStream(lk, v, puffImage())
    if lk.gpu then -- cpplaces2: the GPU's snow + rain (legends/WeatherGpu), the same tint / blend / texture as the CPU particles
      local WG = require("src.colosseum.plus.legends.WeatherGpu")
      local wt = { min(1.1, amb[1] + sun[4] * 0.5), min(1.1, amb[2] + sun[5] * 0.5), min(1.15, amb[3] + sun[6] * 0.5) }
      pcall(WG.draw, lk.gpu, "snow", vp, view, lk.t, f.camTarget or { 0, 0, 0 }, wt, puffImage())
      pcall(WG.draw, lk.gpu, "rain", vp, view, lk.t, f.camTarget or { 0, 0, 0 }, wt, puffImage())
      g.setShader(tex); sendVP(tex, vp)
    end -- cpplaces2
    if lk.rain and #lk.rain > 0 then
      -- a streak: a thin quad along the fall (velocity), its width along the view's right vector
      v = {}
      local w = 0.18
      for _, p in ipairs(lk.rain) do
        local L = 0.055
        local x1, y1, z1 = p.x - p.vx * L, p.y - p.vy * L, p.z
        quad(v, { p.x - rx * w, p.y - ry * w, p.z - rz * w, 0, 0.5, 200, 214, 235, 120 }, { p.x + rx * w, p.y + ry * w, p.z + rz * w, 1, 0.5, 200, 214, 235, 120 },
          { x1 + rx * w, y1 + ry * w, z1 + rz * w, 1, 0.5, 200, 214, 235, 0 }, { x1 - rx * w, y1 - ry * w, z1 - rz * w, 0, 0.5, 200, 214, 235, 0 })
      end
      drawStream(lk, v, puffImage())
    end
    -- additive glows (the bird's aura, cold lamps)
    tex:send("tint", { 1, 1, 1 })
    v = {}
    for _, gl in ipairs(look.glows or {}) do
      if not (lk.off and lk.off[gl]) then -- legends r4: `when`
        local c = gl.c or { 0.55, 0.8, 1.0 }
        local pulse = gl.pulse and (0.75 + 0.25 * sin(lk.t * gl.pulse)) or 1
        bill(v, gl[1], gl[2], gl[3], rx, ry, rz, ux, uy, uz, gl[4] * (0.95 + 0.05 * pulse), c[1], c[2], c[3], (gl.a or 0.5) * pulse)
      end
    end
    for _, p in ipairs(lk.embers or {}) do -- legends r4: embers (hot core, fading)
      local k = 1 - p.age / p.life
      bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s * (0.6 + 0.4 * k), 1.0, 0.55 + 0.3 * k, 0.15, k * (0.7 + 0.3 * sin(lk.t * 17 + p.ph)))
    end
    local sm = look.storm
    if sm and sm.at and (lk.bolt or 0) > 0.05 then
      local a = sm.at
      bill(v, a[1], a[2], a[3], rx, ry, rz, ux, uy, uz, (sm.r or 40) * (0.6 + 0.4 * lk.bolt), 0.75, 0.85, 1.0, lk.bolt)
      bill(v, a[1], a[2], a[3], rx, ry, rz, ux, uy, uz, (sm.r or 40) * 0.3, 1, 1, 1, lk.bolt)
    end
    g.setBlendMode("add")
    drawStream(lk, v, puffImage())
    if lk.gpu and lk.gpu.embers and not (lk.off and look.embers and lk.off[look.embers]) then -- cpplaces2: the GPU's embers (additive)
      pcall(require("src.colosseum.plus.legends.WeatherGpu").draw, lk.gpu, "embers", vp, view, lk.t, f.camTarget or { 0, 0, 0 }, { 1, 1, 1 }, puffImage())
      g.setShader(tex); sendVP(tex, vp); tex:send("tint", { 1, 1, 1 })
    end -- cpplaces2
    if #lk.glints > 0 then
      v = {}
      for _, gl in ipairs(lk.glints) do
        local k = gl.age / gl.life
        local a = sin(k * pi)
        bill(v, gl.x, gl.y, gl.z, rx, ry, rz, ux, uy, uz, gl.s * a, 0.9, 0.97, 1, a)
      end
      drawStream(lk, v, starImage())
    end
  end
  g.setShader()
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
end

-- after the post chain: the cold grade and the cave's vignette (the canvas bound by the caller)
local vignette
local function vignetteImage()
  if vignette then return vignette end
  local W, H = 64, 48
  local d = love.image.newImageData(W, H)
  d:mapPixel(function(x, y)
    local u, v = (x + 0.5) / W * 2 - 1, (y + 0.5) / H * 2 - 1
    local r = sqrt(u * u * 0.8 + v * v)
    local a = max(0, r - 0.55) / 0.75
    local top = max(0, -v - 0.35) * 0.9 -- the dark overhead (the cave roof)
    return 1, 1, 1, min(1, a * a + top * top)
  end)
  vignette = love.graphics.newImage(d)
  vignette:setFilter("linear", "linear")
  return vignette
end
function M.drawScreen(st, f, vw, vh)
  do local W2 = package.loaded["src.colosseum.plus.legends.WeatherGpu2"]; if W2 then local ok, e = pcall(W2.late, vw, vh); if not ok then W2.stats.err = tostring(e) end end end -- cpfxp2: snow / rain / embers after the anti-aliasing (under the grade)
  -- legends12: the cutscene letterbox (plus/space/SpaceScene's bars) in the legends rooms (SpaceLook draws them only in its own)
  do local SS, SL = package.loaded["src.colosseum.plus.space.SpaceScene"], package.loaded["src.colosseum.plus.space.SpaceLook"]
    if SS and SS.drawScreen and not (SL and SL.state) then pcall(SS.drawScreen, nil, f, vw, vh) end end
  local lk = st and st.legendLook
  local gr = lk and lk.def.grade
  if M.OFF or not gr then return end
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  g.setColor(gr[1], gr[2], gr[3], gr[4] or 0.08)
  g.rectangle("fill", 0, 0, vw, vh)
  local zg = lk.zoneDef and lk.zoneDef.grade -- cpplaces2: a grade zone's own overlay on top, eased by lk.zoneK
  if zg and (lk.zoneK or 0) > 0.01 then -- cpplaces2
    g.setColor(zg[1], zg[2], zg[3], (zg[4] or 0.1) * lk.zoneK) -- cpplaces2
    g.rectangle("fill", 0, 0, vw, vh) -- cpplaces2
    if zg.vignette and zg.vignette > 0 then local im = vignetteImage(); g.setColor(0.0, 0.01, 0.03, zg.vignette * lk.zoneK); g.draw(im, 0, 0, 0, vw / im:getWidth(), vh / im:getHeight()) end -- cpplaces2
  end -- cpplaces2
  if (lk.bolt or 0) > 0.02 then
    -- polish15: the strike LIGHTS the scene (additive, the sky side brightest) instead of an alpha whitewash that flattened
    -- every contrast into a pale haze
    local b = lk.bolt * lk.bolt
    g.setBlendMode("add")
    g.setColor(0.26 * b, 0.28 * b, 0.34 * b, 1)
    g.rectangle("fill", 0, 0, vw, vh)
    g.setBlendMode("alpha")
  end
  if gr.vignette and gr.vignette > 0 then
    local im = vignetteImage()
    g.setColor(gr.vr or 0.01, gr.vg or 0.02, gr.vb or 0.05, gr.vignette)
    g.draw(im, 0, 0, 0, vw / im:getWidth(), vh / im:getHeight())
  end
  g.pop()
  g.setColor(1, 1, 1, 1)
end

-- legends r11: the helpers legends/LegendLife draws with (looked up at call time)
M.U = { mesh = mesh, gy = function(x, z) return gy(x, z) end, stream = drawStream, puff = puffImage }

return M
