-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ORIGINAL BATTLE STAGES (CPLUS-SNOWSTAGE, 2026-12-23, tag "-- snow1"; COLOSSEUM_PLUS.md "CPLUS-SNOWSTAGE").
-- The disc's 29 battle fields have no snow / ice one; the user asked for an ORIGINAL snow stage for the ice road (R15 THE
-- FROSTLINE ROAD, RIMEFANG's camp) and a decision for R1 (made: R1 gets its own original desert / rail stage, green where R1
-- itself is green). A + stage is one composite drawn where the disc stage mesh would be:
--   * the stage's ORIGINAL parts (data/models/library_snow1.lua, make_library_models_snow1.py) through PlusModelImport;
--   * library / disc PIECES placed by reference (Pieces.fieldModel: the snow pines and rocks the road itself uses, Outskirt
--     Stand's freight car, the ranch wind pump, scrub) with their own transform;
--   * a GPU SNOW FALL (one mesh, one draw: the flakes fall and drift in the vertex shader, round the battle camera, depth
--     tested and written so a flake in front of a POKeMON stays in front);
--   * its LIGHT: the base disc stage's light set (GfxLights) tinted cold / warm.
-- Same centre, scale and floor height as the disc stages (flat inside r 235 at y 0, the battlers' feet) so every battle
-- camera path, the singles / doubles layout (battle/fx/Layout4, its stage scale too) and the send-out / snag / move shots
-- work unchanged. The battle row still names a disc field (the stage's `base`, by reference) for everything that reads it
-- (music, lights, logs); only the drawn stage changes.
-- WHICH battles: a battle on a road whose rule is listed in M.ROOMS - wild (any table), trainers, camps, summons, raids, the
-- fishing hole - unless its own data names a different stage than the road's generic ones (a trainer's own choice stays).
-- The rule picks by WHERE Wes stands on the road (road z): the ice road's Agate pine-forest start keeps Agate's own (green,
-- disc) battle field, the snowfield from the snowline on; R1's green start by Outskirt Stand the grass floor, its dunes the
-- sand floor.

local M = {}
M.OFF = false
M.stats = { begun = 0, taken = 0, attached = 0, failed = 0, pieces = 0, flakes = 0 }

-- ---- the stages ---------------------------------------------------------------------------------------------------------
-- pieces: { ref, x, z, yaw (deg), scale, y } in battle units (port: +z = the player's side, -z = the foe's)
-- snow2: y nil on a stage with `ground` = stood on the stage's ANALYTIC ground (M.groundY, minus `sink` 3)
-- snow2: 14 pines (was 20: the draws), in clumps on the foothills where the battle cameras look (behind the foe / the player)
local SNOW_PINES = {
  { -760, -620, 10, 1.35 }, { -640, -820, 70, 1.6 }, { -980, -540, 140, 1.25 }, { -420, -980, 30, 1.5 },
  { 820, -560, 250, 1.45 }, { 660, -860, 300, 1.3 }, { 980, -760, 95, 1.4 }, { 380, -1060, 160, 1.55 },
  { -900, 520, 60, 1.4 }, { -720, 760, 120, 1.55 }, { 860, 600, 210, 1.35 }, { 700, 880, 280, 1.6 },
  { -180, -1250, 75, 1.7 }, { 200, 1200, 180, 1.5 },
}
local SNOW_ROCKS = { { -470, -420, 30, 1.2 }, { 520, -380, 160, 1.0 }, { -560, 300, 250, 1.15 }, { 600, 420, 80, 1.3 }, { 80, -660, 300, 1.1 }, { -120, 700, 200, 1.0 } }

local function list(src, ref)
  local o = {}
  for _, p in ipairs(src) do o[#o + 1] = { ref, p[1], p[2], p[3], p[4], p[5] } end
  return o
end
local function cat(...)
  local o = {}
  for _, t in ipairs({ ... }) do for _, v in ipairs(t) do o[#o + 1] = v end end
  return o
end

local SABLE_PIECES = cat(
  { { "legends.boxcar_a", -170, -560, 90, 1.0, 34 }, { "legends.boxcar_b", 40, -560, 90, 1.0, 34 } },  -- a freight car standing on the far track (snow3: on the level bank, RAIL_TOP + 2)
  { { "legends.wind_pump", -400, -470, 30, 1.0 }, { "legends.wind_pump", 430, 700, 210, 1.0 } },      -- snow3: a ranch wind pump in the command shot's view (foe side) + the one behind the player
  list({ { -330, -300, 20, 1.0 }, { 360, -260, 110, 1.1 }, { -420, 260, 200, 0.9 }, { 300, 380, 300, 1.0 }, { -150, -420, 60, 1.0 },
    { 520, 40, 150, 1.2 }, { -560, -60, 240, 1.1 }, { 140, 470, 330, 0.9 } }, "offroad1.scrub_patch"),
  list({ { -290, -360, 0, 1.4 }, { 270, -330, 90, 1.2 }, { -360, 340, 180, 1.3 }, { 420, 300, 270, 1.5 }, { 600, -200, 45, 1.3 },
    { -640, 180, 135, 1.2 } }, "original.desert_shrub"),
  -- snow3: the mesa spurs smaller and sunk into the swells (on the ground they loomed as flat pink wedges): { ref, x, z, yaw, scale, y, sink }
  { { "legends.mesa_spur", -1050, -760, 30, 1.1, nil, 18 }, { "legends.mesa_spur", 1150, -860, 200, 1.2, nil, 18 },
    { "legends.mesa_spur", -1150, 700, 120, 1.2, nil, 18 }, { "legends.mesa_spur", 900, 1000, 300, 1.1, nil, 18 } })

M.STAGES = {
  snowfield = {
    title = "THE NORTHREACH SNOWFIELD", base = "D2_cloud_1_bf",
    models = { "lib_bst1_snow_sky", "lib_bst1_snow_far", "lib_bst1_snow_peaks", "lib_bst1_snow_floor", "lib_bst1_snow_icepatch", "lib_bst1_snow_drifts", "lib_bst1_snow_ice" }, -- snow2: + the far side, the ice patches
    pieces = cat(list(SNOW_PINES, "offroad1.snow_pine"), list(SNOW_ROCKS, "offroad1.snow_rock")),
    ground = "snow", -- snow2: the pieces stand on the analytic ground (foothills past r 720)
    glint = { count = 520, r = { 30, 660 }, size = { 0.45, 0.95 } }, -- snow2: the snow's SPARKLE (one draw, twinkling with time and the eye)
    snow = { count = 900, box = { 700, 320, 700 }, size = { 0.55, 1.25 }, fall = { 12, 22 }, drift = 7 },
    light = { amb = { 0.86, 0.92, 1.08 }, key = { 0.88, 0.94, 1.06 }, fog = { start = 1400, stop = 9000, 0.9, 0.93, 0.96 } },  -- the base light set tinted cold; a light haze (the base field's fog would bury the range / sky)
    clear = { 0.84, 0.88, 0.93 },
  },
  sable = {
    title = "THE SABLE FLATS", base = "S1_out_bf",
    models = { "lib_bst1_sable_sky", "lib_bst1_sable_mesas", "lib_bst1_sable_floor", "lib_bst1_sable_dunes", "lib_bst1_sable_rocks", "lib_bst1_sable_rail" }, -- snow3: + the rocks near the ring
    pieces = SABLE_PIECES,
    ground = "sable", -- snow3
    light = { amb = { 1.0, 0.98, 0.92 }, key = { 1.06, 1.0, 0.9 }, fog = { start = 3200, stop = 16000, 0.8, 0.87, 0.94 } }, -- snow3: clearer, a blue distance haze
    clear = { 0.94, 0.88, 0.78 },
  },
  sable_grass = {
    title = "THE SABLE FLATS (grass)", base = "S1_out_bf",
    models = { "lib_bst1_sable_sky", "lib_bst1_sable_mesas", "lib_bst1_sable_grass", "lib_bst1_sable_dunes", "lib_bst1_sable_rocks", "lib_bst1_sable_rail" }, -- snow3
    pieces = SABLE_PIECES,
    ground = "sable", -- snow3
    light = { amb = { 0.98, 1.0, 0.93 }, key = { 1.04, 1.02, 0.92 }, fog = { start = 3200, stop = 16000, 0.8, 0.87, 0.94 } }, -- snow3
    clear = { 0.9, 0.9, 0.82 },
  },
}

-- the roads: generic = the stages a battle there may name that the rule replaces (the road's own default, the room's
-- default "<base>_bf", the fishing hole's); region = the road region that is "the other look" (inside it: `inside`,
-- else `outside`); a name with "_bf" is a disc stage (by reference), else a + stage
M.ROOMS = {
  ["plus:ice_road"] = { generic = { D2_cloud_1_bf = true, M3_out_bf = true }, region = "ice_forest", inside = "M3_out_bf", outside = "snowfield", edge = 0.5 },
  ["plus:road_r1"] = { generic = { S1_out_bf = true }, region = "r1_stand_grass", inside = "sable_grass", outside = "sable", edge = 0.5 },
}

-- ---- the pick (pure: tests) ----------------------------------------------------------------------------------------------
-- rule = M.ROOMS[room]; spec.stage = what the battle names; roadZ = Wes's road z; regions = the segment's regions
-- -> name (a + stage or a disc stage "<x>_bf") or nil (keep the battle's own)
function M.pick(rule, specStage, roadZ, regions)
  if not rule then return nil end
  if specStage ~= nil and not rule.generic[specStage] then return nil end
  local inside = false
  if roadZ and rule.region then
    for _, rg in ipairs(regions or {}) do
      if rg.id == rule.region then
        local blend = (rg.blend or 0) * (rule.edge or 0.5)
        inside = roadZ >= (rg.z0 or -1e9) - blend and roadZ <= (rg.z1 or 1e9) + blend
      end
    end
  end
  return inside and rule.inside or rule.outside
end

function M.isPlus(name) return name ~= nil and M.STAGES[name] ~= nil end

-- ---- the hand-off: PlusBattle.start (begin) -> PlusBattle.inject (take) -----------------------------------------------------
M.pending = nil
-- the + content when the battle's caller passed none: the running session's (the modules that keep it)
local function sessionContent()
  for _, mod in ipairs({ "daynight.DayNight", "enemycamp.EnemyCamp", "ice.IceRegion", "desert.DesertStorm" }) do
    local m = package.loaded["src.colosseum.plus." .. mod]
    local s = m and m.session
    local pf = s and s.field
    if pf and pf.content then local ok, c = pcall(pf.content, pf); if ok and type(c) == "table" and c.models then return c end end
  end
  return nil
end
M.sessionContent = sessionContent
function M.begin(f, spec, content)
  M.pending = nil
  if M.OFF or not (f and spec and f.rec) then return nil end
  M.install()
  local room = f.rec.name
  local rule = M.ROOMS[room]
  if not rule then return nil end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local roadZ, regions
  if st and st.f == f and st.frame and f.player then
    local _, lz = st.frame:toLocal(f.player.x, f.player.z)
    roadZ = lz
    regions = st.segDef and st.segDef.regions
  end
  local name = M.pick(rule, spec.stage, roadZ, regions)
  M.stats.begun = M.stats.begun + 1
  M.pending = { spec = spec, name = name, content = content, room = room, roadZ = roadZ }
  M.last = { room = room, roadZ = roadZ, asked = spec.stage, name = name }
  return name
end

-- inject's side: -> plus stage name or nil, the field index to use or nil (keep inject's own)
function M.take(b18, spec, fieldIndex)
  local p = M.pending
  if not (p and p.spec == spec and p.name) then return nil, nil end
  M.pending = nil
  local stg = M.STAGES[p.name]
  local disc = stg and stg.base or p.name
  local ix = fieldIndex(b18, disc)
  if not ix then return nil, nil end
  M.stats.taken = M.stats.taken + 1
  M.content = p.content or sessionContent() or M.content
  return stg and p.name or nil, ix
end

-- ---- snow2: the stage's ANALYTIC ground (pure: tests) ------------------------------------------------------------------------
-- the same sines as make_library_models_snow1.py (wav / snow_h / snow_hills / snow_ground): KEEP THE TWO IN STEP. Blender X = port
-- x, Blender Y = -port z. Flat inside r 200, the floor's rise to its rim (r 720), then the foothills.
local sin, cos, sqrt, atan2 = math.sin, math.cos, math.sqrt, math.atan2 or math.atan
local function smooth(t) if t < 0 then t = 0 elseif t > 1 then t = 1 end; return t * t * (3 - 2 * t) end
local function wav(x, y, k) return sin(x * 0.011 * k + 1.3) * cos(y * 0.009 * k + 0.4) * 0.6 + sin((x + y) * 0.006 * k + 0.8) * 0.4 end
M.GROUND = {
  snow = {
    floor = function(x, y, r, a)
      if r <= 200 then return 0 end
      local t = smooth((r - 200) / 520)
      return t ^ 1.4 * 28 + wav(x, y, 1.0) * 7 * t + 8 * math.max(0, sin(a * 3 + 0.7)) * smooth((r - 380) / 300)
    end,
    hills = function(a) return 38 + 16 * sin(3 * a + 1.1) + 12 * sin(7 * a + 0.3) + 6 * sin(13 * a + 2.0) end,
    out = 930,
  },
  sable = { -- snow3: the Sable Flats (sable_h / sable_hills / sable_ground)
    floor = function(x, y, r, a)
      if r <= 200 then return 0 end
      local t = smooth((r - 200) / 520)
      return t ^ 1.6 * 22 + wav(x, y, 0.75) * 10 * t
    end,
    hills = function(a) return 30 + 14 * sin(2 * a + 0.4) + 9 * sin(5 * a + 1.7) + 5 * sin(11 * a + 0.2) end,
    out = 1000,
  },
}
M.RAIL_TOP = 32 -- snow3: the Flats' railway bank top (make_library_models_snow1.py RAIL_TOP; the freight cars stand on it)
function M.groundY(kind, x, z)
  local G = M.GROUND[kind]
  if not G then return 0 end
  local X, Y = x, -z
  local r, a = sqrt(X * X + Y * Y), atan2(Y, X)
  if r <= 720 then return G.floor(X, Y, r, a) end
  local rim = G.floor(720 * cos(a), 720 * sin(a), 720, a)
  return rim + smooth((r - 720) / G.out) * G.hills(a)
end

-- ---- the composite ---------------------------------------------------------------------------------------------------------
local MM -- render/ModelMesh (row-major 4 x 4 helpers)
-- cpsalv5 (SALVAGE-5 GC pass): the stage draw's per-piece options + matrices in tables kept on the piece (mesh:draw reads
-- them at once and keeps none; were four new tables a piece a pass)
local function c5opts(it, opts) -- cpsalv5
  local o = it._c5o
  if not o then o = {}; it._c5o = o else for k in pairs(o) do o[k] = nil end end
  for k, v in pairs(opts) do o[k] = v end
  return o
end
local function c5mul(it, slot, a, b) -- cpsalv5: MM.mul4(a, b) into it[slot]
  local o = it[slot]
  if not o then o = {}; it[slot] = o end
  for r = 0, 3 do
    local a1, a2, a3, a4 = a[r * 4 + 1], a[r * 4 + 2], a[r * 4 + 3], a[r * 4 + 4]
    for c = 1, 4 do o[r * 4 + c] = a1 * b[c] + a2 * b[4 + c] + a3 * b[8 + c] + a4 * b[12 + c] end
  end
  return o
end
M._c5mul = c5mul -- cpsalv5 (tests)
local function placeMatrix(x, y, z, yawDeg, s)
  local a = math.rad(yawDeg or 0)
  local c, sn = math.cos(a) * s, math.sin(a) * s
  return { c, 0, sn, x, 0, s, 0, y, -sn, 0, c, z, 0, 0, 0, 1 }
end
M.placeMatrix = placeMatrix

local SNOW_SRC = [[
varying float vA;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float time;
uniform vec3 box;
uniform vec3 center;
uniform vec3 camRight;
uniform vec3 camUp;
uniform vec2 fall;
uniform vec2 size;
uniform float drift;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    float seed = VertexColor.r;
    float sz = mix(size.x, size.y, VertexColor.g);
    vec3 p = vertex_position.xyz;
    p.y = mod(p.y - time * mix(fall.x, fall.y, seed), box.y);
    p.x = mod(p.x + time * drift * 0.6 + sin(time * 0.9 + seed * 31.0) * drift - center.x, box.x);
    p.z = mod(p.z + cos(time * 0.7 + seed * 17.0) * drift - center.z, box.z);
    vec3 w = vec3(center.x + p.x - box.x * 0.5, p.y - 8.0, center.z + p.z - box.z * 0.5);
    vec2 c = VertexTexCoord.xy * 2.0 - 1.0;
    w += camRight * c.x * sz + camUp * c.y * sz;
    vA = 1.0 - dot(c, c);
    vec4 o = viewProj * vec4(w, 1.0);
    o.y *= flipY;
    return o;
}
#endif
#ifdef PIXEL
uniform vec3 tint;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec2 c = uv * 2.0 - 1.0;
    float r = dot(c, c);
    if (r > 1.0) { discard; }
    return vec4(tint * (0.92 + 0.08 * (1.0 - r)), 1.0);
}
#endif
]]

-- snow2: the snow's SPARKLE - tiny camera-facing glints lying on the ground; each twinkles on its own clock and with the eye's
-- place (a glint catches the light as the camera moves), additive, depth tested (not written)
local GLINT_SRC = [[
varying float vB;
varying vec2 vC;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float time;
uniform vec3 eye;
uniform vec3 camRight;
uniform vec3 camUp;
uniform vec2 size;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    float seed = VertexColor.r;
    vec3 w = vertex_position.xyz;
    vec2 c = VertexTexCoord.xy * 2.0 - 1.0;
    float d = length(w - eye);
    float sz = mix(size.x, size.y, VertexColor.g) * clamp(d / 160.0, 1.0, 3.0);
    w += camRight * c.x * sz + camUp * c.y * sz;
    float ph = time * (1.3 + seed * 2.1) + seed * 61.0 + dot(eye.xz, vec2(0.031, 0.027)) * (0.5 + seed);
    vB = pow(max(0.0, sin(ph)), 14.0);
    vC = c;
    vec4 o = viewProj * vec4(w, 1.0);
    o.y *= flipY;
    return o;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    float r = abs(vC.x * vC.y) * 6.0 + dot(vC, vC) * 1.2;   // a little four-point star
    float k = vB * max(0.0, 1.0 - r);
    if (k < 0.01) { discard; }
    return vec4(vec3(0.95, 0.98, 1.0) * k, 1.0);
}
#endif
]]
local glintShader
local function shaderGlint()
  if glintShader == nil then
    local ok, made = pcall(function() return love.graphics.newShader(require("src.render.ClipSpaceCompat").shader(GLINT_SRC)) end)
    glintShader = ok and made or false
    if not ok then M.stats.lastError = tostring(made) end
  end
  return glintShader or nil
end
-- the glints' corners (pure: tests): count quads on the ground between r[1] and r[2] (off the battle axis' middle), y = ground + 0.6
function M.glintMesh(def, groundKind, rand)
  rand = rand or math.random
  local n = def.count or 400
  local r0, r1 = (def.r or { 30, 600 })[1], (def.r or { 30, 600 })[2]
  local verts, map = {}, {}
  for i = 0, n - 1 do
    local a = rand() * math.pi * 2
    local r = r0 + (r1 - r0) * math.sqrt(rand())
    local x, z = r * cos(a), r * sin(a)
    local y = M.groundY(groundKind, x, z) + 0.6
    local sd, sz = rand(), rand()
    local b = #verts
    verts[b + 1] = { x, y, z, 0, 0, sd, sz, 0, 1 }
    verts[b + 2] = { x, y, z, 1, 0, sd, sz, 0, 1 }
    verts[b + 3] = { x, y, z, 1, 1, sd, sz, 0, 1 }
    verts[b + 4] = { x, y, z, 0, 1, sd, sz, 0, 1 }
    local v = i * 4
    map[#map + 1] = v + 1; map[#map + 1] = v + 2; map[#map + 1] = v + 3
    map[#map + 1] = v + 1; map[#map + 1] = v + 3; map[#map + 1] = v + 4
  end
  return verts, map, n
end

local snowShader
local function shaderSnow()
  if snowShader == nil then
    local ok, made = pcall(function() return love.graphics.newShader(require("src.render.ClipSpaceCompat").shader(SNOW_SRC)) end)
    snowShader = ok and made or false
    if not ok then M.stats.lastError = tostring(made) end
  end
  return snowShader or nil
end

-- the flakes: count quads, each 4 corners of one random spot in the box; colour r = speed seed, g = size seed
function M.snowMesh(def, rand)
  rand = rand or math.random
  local n = def.count or 600
  local box = def.box or { 600, 300, 600 }
  local verts, map = {}, {}
  for i = 0, n - 1 do
    local x, y, z = rand() * box[1], rand() * box[2], rand() * box[3]
    local sd, sz = rand(), rand()
    local b = #verts
    verts[b + 1] = { x, y, z, 0, 0, sd, sz, 0, 1 }
    verts[b + 2] = { x, y, z, 1, 0, sd, sz, 0, 1 }
    verts[b + 3] = { x, y, z, 1, 1, sd, sz, 0, 1 }
    verts[b + 4] = { x, y, z, 0, 1, sd, sz, 0, 1 }
    local v = i * 4
    map[#map + 1] = v + 1; map[#map + 1] = v + 2; map[#map + 1] = v + 3
    map[#map + 1] = v + 1; map[#map + 1] = v + 3; map[#map + 1] = v + 4
  end
  return verts, map, n
end

local function eyeOf(view)
  local t1, t2, t3 = view[4], view[8], view[12]
  return -(view[1] * t1 + view[5] * t2 + view[9] * t3), -(view[2] * t1 + view[6] * t2 + view[10] * t3), -(view[3] * t1 + view[7] * t2 + view[11] * t3)
end
M.eyeOf = eyeOf

local function drawSnow(S, vp, opts)
  local sn = S.snow
  local sh = sn and shaderSnow()
  local view = opts and opts.view
  if not (sh and sn.mesh and view) then return end
  local g = love.graphics
  local ex, _, ez = eyeOf(view)
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", opts.flipY or 1)
  sh:send("time", S.time or 0)
  sh:send("box", sn.def.box)
  sh:send("center", { ex, 0, ez })
  sh:send("camRight", { view[1], view[2], view[3] })
  sh:send("camUp", { view[5], view[6], view[7] })
  sh:send("fall", sn.def.fall or { 12, 20 })
  sh:send("size", sn.def.size or { 0.6, 1.2 })
  sh:send("drift", sn.def.drift or 6)
  pcall(sh.send, sh, "tint", { 0.97, 0.98, 1.0 })
  g.setDepthMode("lequal", true)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  g.draw(sn.mesh)
  g.setDepthMode()
  g.setShader()
  M.stats.flakes = sn.count
end

local function drawGlint(S, vp, opts) -- snow2
  local gl = S.glint
  local sh = gl and shaderGlint()
  local view = opts and opts.view
  if not (sh and gl.mesh and view) then return end
  local g = love.graphics
  local ex, ey, ez = eyeOf(view)
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", opts.flipY or 1)
  sh:send("time", S.time or 0)
  sh:send("eye", { ex, ey, ez })
  sh:send("camRight", { view[1], view[2], view[3] })
  sh:send("camUp", { view[5], view[6], view[7] })
  sh:send("size", gl.def.size or { 0.5, 1.0 })
  g.setDepthMode("lequal", false)
  g.setMeshCullMode("none")
  g.setBlendMode("add")
  g.setColor(1, 1, 1, 1)
  g.draw(gl.mesh)
  g.setBlendMode("alpha")
  g.setDepthMode()
  g.setShader()
  M.stats.glints = gl.count
end

-- the composite for a battle owner ba (BattleApp); -> stage object | nil, why
function M.build(ba, name)
  local def = M.STAGES[name]
  if not def then return nil, "no + stage " .. tostring(name) end
  MM = MM or require("src.colosseum.render.ModelMesh")
  local f = ba.f
  local content = M.content or require("src.colosseum.plus.assets.Pieces").content
  local MI = require("src.colosseum.plus.PlusModelImport")
  local S = { plusStage = name, def = def, parts = {}, inst = {}, time = 0, errors = {},
    info = { bmin = { -3400, -60, -3400 }, bmax = { 3400, 1200, 3400 } } }
  for _, id in ipairs(def.models or {}) do
    local ok, m, why = pcall(MI.fieldModel, f, "plus:" .. id, content)
    if ok and m and m.mesh then S.parts[#S.parts + 1] = m.mesh
    else S.errors[#S.errors + 1] = id .. ": " .. tostring(ok and why or m) end
  end
  if #S.parts == 0 then return nil, table.concat(S.errors, "; ") end
  local P = require("src.colosseum.plus.assets.Pieces")
  for _, pc in ipairs(def.pieces or {}) do
    local ok, m, why = pcall(P.fieldModel, f, pc[1], 1, content)
    if ok and m and m.mesh then
      local y = pc[6] or (def.ground and M.groundY(def.ground, pc[2], pc[3]) - (pc[7] or 3)) or 0 -- snow2: on the analytic ground
      S.inst[#S.inst + 1] = { mesh = m.mesh, ref = pc[1], M = placeMatrix(pc[2], y, pc[3], pc[4], pc[5] or 1) }
    else S.errors[#S.errors + 1] = tostring(pc[1]) .. ": " .. tostring(ok and why or m) end
  end
  M.stats.pieces = #S.inst
  if def.snow and love and love.graphics then
    local verts, map, n = M.snowMesh(def.snow)
    local okM, mesh = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }, verts, "triangles", "static")
    if okM and mesh then mesh:setVertexMap(map); S.snow = { mesh = mesh, def = def.snow, count = n } end
  end
  if def.glint and love and love.graphics then -- snow2
    local verts, map, n = M.glintMesh(def.glint, def.ground)
    local okM, mesh = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }, verts, "triangles", "static")
    if okM and mesh then mesh:setVertexMap(map); S.glint = { mesh = mesh, def = def.glint, count = n } end
  end
  S.draw = function(me, vp, opts)
    opts = opts or {}
    local calls = 0
    for _, mesh in ipairs(me.parts) do calls = calls + (mesh:draw(vp, opts) or 0) end
    local B1 = package.loaded["src.colosseum.plus.render.Batch1"] or select(2, pcall(require, "src.colosseum.plus.render.Batch1")) -- batch2: the placed pieces in batches (one draw per material)
    if type(B1) == "table" and not B1.OFF then -- batch2
      if me.b2 == nil then local okI, bs, sg = pcall(B1.bakeInstances, me.inst); if okI then me.b2, me.b2single = bs, sg else me.b2 = false end end -- batch2
    end -- batch2
    local useB2 = type(B1) == "table" and not B1.OFF and me.b2 -- batch2
    if useB2 then -- batch2
      for _, b in ipairs(me.b2) do -- batch2
        local o = c5opts(b, opts) -- cpsalv5 (was a new table per batch per pass)
        if opts.view then o.view = b.rot and c5mul(b, "_c5v", opts.view, b.rot) or opts.view end; o.noSort = true -- batch2; cpsalv5: in place
        calls = calls + (b.obj:draw(vp, o) or 0) -- batch2
      end -- batch2
    end -- batch2
    for _, it in ipairs(useB2 and me.b2single or me.inst) do -- batch2: (B1.OFF / no batches: every piece as before)
      local o = c5opts(it, opts) -- cpsalv5 (was {} + a copy: with the two mul4s, four new tables a piece a pass)
      if opts.view then o.view = c5mul(it, "_c5v", opts.view, it.M) end -- cpsalv5 (was MM.mul4)
      calls = calls + (it.mesh:draw(c5mul(it, "_c5p", vp, it.M), o) or 0) -- cpsalv5 (was MM.mul4)
    end
    pcall(drawGlint, me, vp, opts) -- snow2
    pcall(drawSnow, me, vp, opts)
    return calls
  end
  S.release = function(me)
    -- the parts / pieces belong to the field (field.models, released with the room); only the flakes are the stage's own
    if me.snow and me.snow.mesh then pcall(me.snow.mesh.release, me.snow.mesh); me.snow = nil end
    if me.glint and me.glint.mesh then pcall(me.glint.mesh.release, me.glint.mesh); me.glint = nil end -- snow2
    for _, b in ipairs(me.b2 or {}) do if b.obj and b.obj.mesh then pcall(b.obj.mesh.release, b.obj.mesh); b.obj.mesh = nil end end; me.b2 = nil -- batch2
  end
  S.update = function(me, dt) me.time = (me.time or 0) + (dt or 0) end
  return S
end

-- swap the disc stage BattleApp loaded for the + composite (the base disc rec stays for the lights / music / logs)
function M.attach(ba, name)
  local S, why = M.build(ba, name)
  if not S then M.stats.failed = M.stats.failed + 1; M.lastError = why; return false, why end
  pcall(function() require("src.colosseum.models.StageAnim").release(ba) end) -- the disc stage's sky / ambient sets go with it
  if ba.stage then pcall(ba.stage.release, ba.stage) end
  ba.stage = S
  ba.plusStage = name
  ba.plusStageDef = M.STAGES[name]
  M.stats.attached = M.stats.attached + 1
  M.lastErrors = S.errors
  return true
end

-- the light set a + stage draws its battlers with: the base disc stage's, tinted
function M.tint(rec, light)
  if type(rec) ~= "table" or not light then return rec end
  local o = {}
  for k, v in pairs(rec) do o[k] = v end
  local a = rec.amb or { 0.5, 0.5, 0.5 }
  local ta = light.amb or { 1, 1, 1 }
  o.amb = { a[1] * ta[1], a[2] * ta[2], a[3] * ta[3] }
  o.inf = {}
  local tk = light.key or { 1, 1, 1 }
  for i, l in ipairs(rec.inf or {}) do
    local c = {}
    for k, v in pairs(l) do c[k] = v end
    c[4], c[5], c[6] = (l[4] or 0) * tk[1], (l[5] or 0) * tk[2], (l[6] or 0) * tk[3]
    o.inf[i] = c
  end
  if light.fog ~= nil then o.fog = light.fog or nil end -- the stage's own haze (false: none)
  o.plusStage = true
  return o
end

-- ---- install (once): BattleApp.loadScene / update, GfxLights.forOwner, ClearColour ---------------------------------------------
function M.install()
  if M.installed then return end
  M.installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oLoad, oUpdate = BA.loadScene, BA.update
  BA.loadScene = function(self, ...)
    local r = oLoad(self, ...)
    local name = self.row and self.row.plusStage
    if name and M.STAGES[name] and not M.OFF then
      local ok, e = pcall(M.attach, self, name)
      if not ok then M.stats.failed = M.stats.failed + 1; M.lastError = tostring(e) end
    end
    return r
  end
  BA.update = function(self, dt, ...)
    local st = self.plusStage and self.stage
    if st and st.update then pcall(st.update, st, dt) end
    return oUpdate(self, dt, ...)
  end
  local okL, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  if okL and GL and GL.forOwner then
    local oFor = GL.forOwner
    GL.forOwner = function(owner, kind, ...)
      local rec = oFor(owner, kind, ...)
      if kind == "battle" and type(owner) == "table" and owner.plusStageDef then
        local cache = owner._plusLightRec
        if cache and cache.src == rec then return cache.rec end
        local t = M.tint(rec, owner.plusStageDef.light)
        owner._plusLightRec = { src = rec, rec = t }
        return t
      end
      return rec
    end
  end
end

return M
