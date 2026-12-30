-- The frame: Emerald 3DS's CtrVoxel_Draw on LOVE.
--
--   * map instances: the current map at (0, 0) and the engine's own placed
--     neighbours, each built once (Builder) and translated by its origin;
--   * the camera (voxel_camera.c): pitch from the ANGLE rung, vertical FOV
--     35, eye south of the player at (8 + scale) * 100 / zoom cells, easing
--     0.15 a frame toward the player's tile corner, raised and shifted by the
--     relief under it;
--   * terrain, trees and buildings alpha-tested on a depth buffer, no culling;
--   * characters as upright cards turned to the camera, sized by
--     sqrt(cos pitch), feet on their tile's centre lifted by the relief;
--   * the player's silhouette where a wall hides them;
--   * the shading equation of voxel.v.pica: shade x sun/shade tint, the 1.30
--     saturation grade, and distance haze outdoors.

local V = ...
local Data = V.require("Data")
local Atlas = V.require("Atlas")
local Builder = V.require("Builder")
local Trees = V.require("Trees")
local Night = V.require("Night")                                     -- e3ds10
local Fly = V.require("Fly")                                         -- e3ds13
local Shadow = V.require("Shadow")                                   -- e3ds16
local NightFx = V.require("NightFx")                                 -- e3ds16
local Weather3D = V.require("Weather3D")                             -- e3ds18
local FlashLight = V.require("FlashLight")                           -- e3ds18
local WaterFx = V.require("WaterFx")                                 -- e3ds19
local Cave = V.require("Cave")                                       -- e3ds19
local Swoop = V.require("Swoop")                                     -- e3ds20
local LightFx = V.require("LightFx")                                 -- e3ds22
local NameTag3D = V.require("NameTag3D")                             -- e3ds28: online players' name tags
local Swaps = V.require("Swaps")                                     -- e3ds24
local CardPush = V.require("CardPush")                               -- e3ds24
local Clouds = V.require("Clouds")                                   -- e3ds23
-- e3ds19: voxel_world.c sEdgeFadeMaps: MAP_MT_CHIMNEY (24.12), every side,
-- from 5 tiles in to full at 1, the map's own colour x 0.45
local EDGE_FADE = { MAP_G24_N12 = { start = 5.0, full = 1.0, bright = 0.45 } }

local Render = {}

local floor, sqrt, rad = math.floor, math.sqrt, math.rad

Render.ANGLES = { 34, 37, 40, 43, 46 }
Render.zoom = 100

-- ------------------------------------------------------------- matrices --

local function mul(a, b)
  local r = {}
  for i = 0, 3 do
    for j = 0, 3 do
      local s = 0
      for k = 0, 3 do s = s + a[i * 4 + k + 1] * b[k * 4 + j + 1] end
      r[i * 4 + j + 1] = s
    end
  end
  return r
end

local function perspective(fovY, aspect, near, far)
  local f = 1 / math.tan(fovY / 2)
  local d = near - far
  return { f / aspect, 0, 0, 0,
           0, f, 0, 0,
           0, 0, (far + near) / d, 2 * far * near / d,
           0, 0, -1, 0 }
end

local function lookAt(ex, ey, ez, tx, ty, tz)
  local fx, fy, fz = tx - ex, ty - ey, tz - ez
  local fl = sqrt(fx * fx + fy * fy + fz * fz)
  fx, fy, fz = fx / fl, fy / fl, fz / fl
  -- s = f x up(0,1,0)
  local sx, sy, sz = -fz, 0, fx
  local sl = sqrt(sx * sx + sz * sz)
  sx, sz = sx / sl, sz / sl
  -- u = s x f
  local ux, uy, uz = sy * fz - sz * fy, sz * fx - sx * fz, sx * fy - sy * fx
  return { sx, sy, sz, -(sx * ex + sy * ey + sz * ez),
           ux, uy, uz, -(ux * ex + uy * ey + uz * ez),
           -fx, -fy, -fz, (fx * ex + fy * ey + fz * ez),
           0, 0, 0, 1 }
end

local function translate(x, y, z)
  return { 1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z, 0, 0, 0, 1 }
end

local function transform(m, x, y, z)
  local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
  local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
  local cz = m[9] * x + m[10] * y + m[11] * z + m[12]
  local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
  return cx, cy, cz, cw
end

-- --------------------------------------------------------------- shader --

local SHADER = [[
varying float vDist;
varying vec3 vLocal;      // e3ds10: the instance's own x, y, z (the pools' light map)
varying vec3 vShadow;     // e3ds16: the point on the shadow map (u, v, depth)
varying vec3 vWorld;      // e3ds19: the world point (the map edge's fade)
#ifdef VERTEX
uniform mat4 vp;
uniform mat4 model;
uniform mat4 view;
uniform mat4 shadowMtx;   // e3ds16: the sun's world -> the map
uniform float shadowLean;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 w = model * vertex_position;
  vDist = -(view * w).z;
  vLocal = vertex_position.xyz;
  vWorld = w.xyz;                                                                // e3ds19
  vShadow = (shadowMtx * vec4(w.x, w.y, w.z + shadowLean * w.y, 1.0)).xyz;   // e3ds16 (ShadowSunMtx)
  return vp * w;
}
#endif
#ifdef PIXEL
uniform vec3 sunTint;
uniform float gradeSat;         // e3ds23: the grade's saturation (voxel_grade.c 1.30)
uniform vec3 shadeTint;
uniform vec3 hazeRgb;
uniform vec3 haze;        // start, scale, max
uniform float silhouette;       // 1 = a silhouette: flat colour, the texel's alpha
uniform vec4 flatColor;
uniform float vertexAlpha;      // e3ds12: 1 = a silhouette faded by the vertex alpha (cast shadows)
uniform float glow;            // e3ds10: the night's glow on a page's window glass (0 = none)
uniform Image glassTex;
uniform vec3 glowRgb;
uniform float poolOn;           // e3ds10: 1 = the ground takes the pools' light map
uniform Image poolTex;
uniform vec4 poolRect;          // x0, z0, 1/width, 1/height (cells)
uniform vec3 poolGain;
uniform float sunWeak;          // e3ds16: 1 - the sun's strength (AmbientOf); 0 = full sun
uniform float shadowOn;         // e3ds16: 1 = SHADOW QUALITY HIGH's map shades this draw
uniform Image shadowMap;
uniform vec3 shadowK;           // ambient A, depth bias, texels a side
uniform float fadeOut;          // e3ds19: the alpha written is 1 - this (a reflection: 1 - 0x60/255)
uniform float dappleOn;         // e3ds22: the sun dapples (lib/LightFx.lua): the light x mix(low, high, pattern)
uniform Image dappleTex;
uniform vec4 dappleU;           //   u = dappleU.xyz . world + dappleU.w (along the sun)
uniform vec4 dappleV;
uniform vec2 dappleK;           //   low, high
uniform vec4 edgeMul;           // e3ds19: the map edge's fade (EdgeFadePlace): west, east by x;
uniform vec4 edgeAdd;           //   north, south by the row (z - (1 - lean) y)
uniform vec2 edgeK;             //   the most (0 = none), the lean
float shadowDepth(vec2 at) { vec4 p = Texel(shadowMap, at); return (p.r * 255.0 + p.g) / 255.0; }
// e3ds16: the comparison filtered over 2x2 texels (the PICA's shadow filter): 1 = lit
float shadowLit() {
  // a surface nearly along the sun moves its depth fast across a texel: the
  // margin grows with it (from the screen derivatives; at most 6 x the base)
  vec3 ddx = dFdx(vShadow), ddy = dFdy(vShadow);
  float det = ddx.x * ddy.y - ddx.y * ddy.x;
  float slope = 0.0;
  if (abs(det) > 1e-14) {
    float dzdu = (ddx.z * ddy.y - ddy.z * ddx.y) / det;
    float dzdv = (ddy.z * ddx.x - ddx.z * ddy.x) / det;
    slope = (abs(dzdu) + abs(dzdv)) / shadowK.z;
  }
  if (vShadow.x <= 0.0 || vShadow.y <= 0.0 || vShadow.x >= 1.0 || vShadow.y >= 1.0) return 1.0;
  float d = vShadow.z - shadowK.y - min(slope, 6.0 * shadowK.y);
  vec2 p = vShadow.xy * shadowK.z - 0.5;
  vec2 f = fract(p);
  vec2 b = (floor(p) + 0.5) / shadowK.z;
  float o = 1.0 / shadowK.z;
  float s00 = step(d, shadowDepth(b)), s10 = step(d, shadowDepth(b + vec2(o, 0.0)));
  float s01 = step(d, shadowDepth(b + vec2(0.0, o))), s11 = step(d, shadowDepth(b + vec2(o, o)));
  return mix(mix(s00, s10, f.x), mix(s01, s11, f.x), f.y);
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  vec4 t = Texel(tex, uv);
  if (t.a < 0.5) discard;
  if (silhouette > 0.5) {
    float a = flatColor.a * mix(1.0, color.a, vertexAlpha);   // e3ds12
    if (shadowOn > 0.5 && vertexAlpha > 0.5) a *= shadowLit();   // e3ds16: a walker's shadow by MIN with the map's
    return vec4(flatColor.rgb, a);
  }
  float y = dot(t.rgb, vec3(0.299, 0.587, 0.114));
  vec3 graded = clamp(vec3(y) + (t.rgb - vec3(y)) * gradeSat, 0.0, 1.0);   // e3ds23: 1.30, to 1 in the swoop's neutral light
  float shade = color.r;
  shade = 1.0 - (1.0 - shade) * (1.0 - sunWeak);                    // e3ds16: the bake's shade under a weaker sun
  if (shadowOn > 0.5) shade -= (1.0 - shadowLit()) * max(shade - shadowK.x, 0.0);   // e3ds16 (ShadowTexEnv)
  float lit = clamp((shade - 0.62) / (1.0 - 0.62), 0.0, 1.0);
  vec3 rgb = graded * shade * mix(shadeTint, sunTint, lit);
  if (dappleOn > 0.5) rgb *= mix(dappleK.x, dappleK.y, Texel(dappleTex, vec2(dot(dappleU.xyz, vWorld) + dappleU.w, dot(dappleV.xyz, vWorld) + dappleV.w)).r);   // e3ds22
  if (glow > 0.0) rgb = mix(rgb, glowRgb, Texel(glassTex, uv).r * glow);
  if (poolOn > 0.5) {
    // the light (r) on the ground it was laid on (a: that ground's height,
    // (y + 4) / 16): walls and models standing in a pool take none of it
    vec4 p = Texel(poolTex, (vLocal.xz - poolRect.xy) * poolRect.zw);
    if (abs(vLocal.y - (p.a * 16.0 - 4.0)) < 0.1) rgb = rgb * (vec3(1.0) + poolGain * p.r);
  }
  float h = clamp((vDist - haze.x) * haze.y, 0.0, haze.z);
  if (edgeK.x > 0.0) {                                // e3ds19: the more of the two hazes
    float row = vWorld.z - (1.0 - edgeK.y) * vWorld.y;
    float e = max(max(vWorld.x * edgeMul.x + edgeAdd.x, vWorld.x * edgeMul.y + edgeAdd.y),
                  max(row * edgeMul.z + edgeAdd.z, row * edgeMul.w + edgeAdd.w));
    h = max(h, clamp(e, 0.0, 1.0) * edgeK.x);
  }
  return vec4(mix(rgb, hazeRgb, h), 1.0 - fadeOut);   // e3ds19
}
#endif
]]

local function compat(source)
  local major = love.getVersion and love.getVersion() or 11
  if major < 12 then return source end
  -- the engine's answer knows the backend (Metal has no flip to cancel)
  local okCore, core = pcall(require, "src.render.ClipSpaceCompat")
  if okCore and core and core.shader then return core.shader(source) end
  local count
  source, count = source:gsub("vec4%s+position%s*%(", "vec4 legacyPosition(")
  if count == 0 then return source end
  return source .. [[
#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 clip = legacyPosition(transform_projection, vertex_position);
  clip.y *= love_ClipSpaceParams.x;
  return clip;
}
#endif
]]
end

local shader
local function getShader()
  if shader == nil then
    local ok, made = pcall(love.graphics.newShader, compat(SHADER))
    shader = ok and made or false
    if ok then pcall(made.send, made, "gradeSat", 1.30) end            -- e3ds23: every pass starts graded
    if not ok then
      V.log("shader failed: %s", tostring(made))
      if V.problem then V.problem("this GPU could not compile the 3D shader: " .. tostring(made)) end   -- e3ds2
    end
  end
  return shader or nil
end

function Render.available()
  return love.graphics and love.graphics.newCanvas and love.graphics.setDepthMode
    and getShader() ~= nil
end

-- --------------------------------------------------------- render target --

local targets = {}
local DEPTH_FORMATS = { "depth24", "depth24stencil8", "depth32f", "depth16" }
local function releaseTarget(t)
  pcall(t.color.release, t.color)
  if t.depth then pcall(t.depth.release, t.depth) end
end
-- a colour + depth pair the size of the window; `slot` keeps the battle's
-- apart from the field's
--
-- e3ds2: SIZED IN FRAMEBUFFER PIXELS, dpiscale 1.  ctx.width/height are the
-- window's PIXELS (OverworldController hands over getPixelDimensions), and
-- love.graphics.newCanvas defaults its dpiscale to the display's -- the
-- density on a phone (2-3.5, conf.lua sets highdpi there) -- so this pair
-- came out density x density times too big: 2400x1080 at 2.75 asked the GPU
-- for two 6600x2970 targets (~160 MB, twice with the battle's slot), past
-- many phones' texture limit (4096/8192) and fill rate.  That was the Android
-- black screen once the voxels were built.  A target the GPU still refuses is
-- tried at half size (the engine fits whatever it is handed), and failing
-- that the error says so instead of drawing nothing.
local function newTarget(w, h)
  local color, depth
  local ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1 })
  if not ok then return nil, made end
  color = made
  for _, f in ipairs(DEPTH_FORMATS) do
    local okD, madeD = pcall(love.graphics.newCanvas, w, h, { format = f, dpiscale = 1 })
    if okD then depth = madeD break end
  end
  return color, depth
end

local function targetFor(w, h, slot)
  slot = slot or "field"
  local target = targets[slot]
  if target and target.w == w and target.h == h then return target end
  if target then releaseTarget(target) end
  targets[slot] = nil
  local lim = love.graphics.getSystemLimits and love.graphics.getSystemLimits()
  local maxSide = lim and lim.texturesize or 4096
  local cw, ch = w, h
  -- never ask past the GPU's texture limit: fit inside it, keeping the aspect
  if cw > maxSide or ch > maxSide then
    local k = maxSide / math.max(cw, ch)
    cw, ch = math.max(1, floor(cw * k)), math.max(1, floor(ch * k))
  end
  local color, depth = newTarget(cw, ch)
  if not color and (cw > 2 or ch > 2) then
    cw, ch = math.max(1, floor(cw / 2)), math.max(1, floor(ch / 2))
    color, depth = newTarget(cw, ch)
  end
  if not color then
    error(("no %dx%d render target on this GPU: %s"):format(w, h, tostring(depth)), 0)
  end
  if cw ~= w or ch ~= h then V.log("render target %dx%d drawn at %dx%d (GPU limit %s)", w, h, cw, ch, tostring(maxSide)) end
  target = { w = w, h = h, cw = cw, ch = ch, color = color, depth = depth }   -- e3ds2: cw/ch its real size
  targets[slot] = target
  return target
end

function Render.invalidate()
  for _, t in pairs(targets) do releaseTarget(t) end
  targets = {}
end

-- ------------------------------------------------------------ instances --

local built = setmetatable({}, { __mode = "k" })   -- map -> instance
local failed = setmetatable({}, { __mode = "k" })

-- Is a sheet record's picture still there?  The engine frees the sheets of
-- the tileset pairs it has not drawn lately (TileRenderer gen3Evict).
local function alive(record)
  if not (record and record.bottom and record.top) then return false end
  return pcall(record.bottom.getWidth, record.bottom) and pcall(record.top.getWidth, record.top)
end
Render.alive = alive

local function instanceOf(map)
  local inst = built[map]
  -- built from a sheet the engine has since replaced: build it again
  if inst and (inst.atlas.record ~= (map.renderer and map.renderer.gen3) or not alive(inst.atlas.record)) then
    built[map], inst = nil, nil
  end
  -- e3ds11: built with another FACE LEAN than the setting's now: build it again
  if inst and inst.lean ~= (Render.leanNow or inst.lean) then built[map], inst = nil, nil end
  -- e3ds16: built for the other SHADOW QUALITY (outdoors): build it again
  if inst and inst.outdoor and Render.highNow ~= nil and (inst.high or false) ~= Render.highNow then built[map], inst = nil, nil end
  -- e3dsaud1: a script swapped the map's layout (setmaplayoutindex) since: build it again
  if inst and inst.layout ~= Builder.layoutOf(map) then built[map], inst = nil, nil end
  if inst or failed[map] then return inst end
  if not alive(map.renderer and map.renderer.gen3) then return nil end
  local t0 = love.timer and love.timer.getTime() or os.clock()
  local ok, made = pcall(Builder.build, map)
  if ok and made then
    built[map] = made
    if os.getenv("E3DS_TIMING") then
      V.log("built %s (layout %s) in %.0f ms", tostring(map.def and map.def.id), tostring(made.layout),   -- e3dsaud1: + layout
            ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000)
    end
    return made
  end
  failed[map] = true
  V.log("could not build %s: %s", tostring(map and map.def and map.def.id), tostring(made))
  return nil
end

function Render.drop()
  built = setmetatable({}, { __mode = "k" })
  failed = setmetatable({}, { __mode = "k" })
  Render.beltKey, Render.beltMesh = nil, nil
end

-- A cell's lift and shift on its own map (no deck), cells.
local function cellRelief(inst, x, y)
  local g, d = Data.reliefCell(inst.layout, x, y)
  local z = y + 0.5
  local h, dz = 0, 0
  if g then h, dz = g[12] / 16, d[12] / 16 end
  return inst.base + h, Data.stretchZ(inst.layout, z + dz) + inst.base - z
    - (inst.lean or 0) * (inst.base + h)                             -- e3ds11: leant as its ground is
end

-- THE SEAMS.  Every map's relief is solved on its own, and the bake does
-- not always agree with itself across a connection: Route 119's top is a
-- plateau four levels up while Fortree, which stands on it, has no relief
-- and so stands at 0.  Drawn as baked, the route floats four cells above
-- the town and, by the 45-degree rule, four cells south of it too.  So a
-- neighbour is moved, as a whole, by the difference its edge and the
-- current map's edge most often show across the seam: up/down by the lift
-- and north/south by the shift, which keeps the paths across it lined up.
local seams = setmetatable({}, { __mode = "k" })
local function mostCommon(counts)
  local best, n = 0, -1
  for v, c in pairs(counts) do
    if c > n or (c == n and math.abs(v) < math.abs(best)) then best, n = v, c end
  end
  return best
end

local function seamOffset(cur, nb, ox, oy)
  local byCur = seams[cur]
  if not byCur then byCur = setmetatable({}, { __mode = "k" }); seams[cur] = byCur end
  local key = ox .. "," .. oy
  local hit = byCur[nb] and byCur[nb][key]
  if hit then return hit[1], hit[2] end
  local pairs_ = {}
  local W, H = cur.width, cur.height
  if ox >= W or ox + nb.width <= 0 then
    -- east or west: a column of cells each side
    local cx = ox >= W and W - 1 or 0
    local nx = ox >= W and 0 or nb.width - 1
    for y = math.max(0, oy), math.min(H, oy + nb.height) - 1 do
      pairs_[#pairs_ + 1] = { cx, y, nx, y - oy }
    end
  elseif oy >= H or oy + nb.height <= 0 then
    local cy = oy >= H and H - 1 or 0
    local ny = oy >= H and 0 or nb.height - 1
    for x = math.max(0, ox), math.min(W, ox + nb.width) - 1 do
      pairs_[#pairs_ + 1] = { x, cy, x - ox, ny }
    end
  end
  -- e3ds17: VoxelRelief_SeamStep (voxel_relief.c 1044-1176): the lift is
  -- the commonest difference of the edge both maps share -- per cell the mean
  -- of its 5 lattice points, base and relief, to the nearest 4 pixels -- and
  -- only where three cells in four agree on it (a seam whose maps differ in
  -- places only, an island or a ledge, asks none).  The depth shift is the
  -- commonest among the cells that agree.  E3DS_SEAM17=0: the old count.
  if os.getenv("E3DS_SEAM17") ~= "0" and #pairs_ > 0 then
    local ew = ox >= W or ox + nb.width <= 0
    local diffs, lastD, best, step = {}, {}, 0, 0
    for k, p in ipairs(pairs_) do
      local ga = Data.reliefCell(cur.layout, p[1], p[2])
      local gb = Data.reliefCell(nb.layout, p[3], p[4])
      local sum = 0
      for q = 0, 4 do
        local ka, kb
        if ew then
          local ai = (ox >= W) and 4 or 0
          ka, kb = q * 5 + ai, q * 5 + (4 - ai)
        else
          local aj = (oy >= H) and 4 or 0
          ka, kb = aj * 5 + q, (4 - aj) * 5 + q
        end
        sum = sum + (cur.base or 0) * 16 + (ga and ga[ka] or 0) - (nb.base or 0) * 16 - (gb and gb[kb] or 0)
      end
      diffs[k] = floor(sum / (4 * 5) + 0.5) * 4
    end
    local counts = {}
    for k = 1, #diffs do counts[diffs[k]] = (counts[diffs[k]] or 0) + 1 end
    for k = 1, #diffs do
      local c = counts[diffs[k]]
      if c > best then best, step = c, diffs[k] end
    end
    if 4 * best < 3 * #diffs then step = nil end
    local shifts = {}
    if step then
      for k, p in ipairs(pairs_) do
        if diffs[k] == step then
          local _, sa = cellRelief(cur, p[1], p[2])
          local _, sb = cellRelief(nb, p[3], p[4])
          local ds = floor((sa - sb) * 16 + 0.5) / 16
          shifts[ds] = (shifts[ds] or 0) + 1
        end
      end
    end
    local dy, dz = (step or 0) / 16, step and mostCommon(shifts) or 0
    byCur[nb] = byCur[nb] or {}
    byCur[nb][key] = { dy, dz }
    return dy, dz
  end
  local lifts, shifts = {}, {}
  for _, p in ipairs(pairs_) do
    local la, sa = cellRelief(cur, p[1], p[2])
    local lb, sb = cellRelief(nb, p[3], p[4])
    local dl = floor((la - lb) * 16 + 0.5) / 16
    local ds = floor((sa - sb) * 16 + 0.5) / 16
    lifts[dl] = (lifts[dl] or 0) + 1
    shifts[ds] = (shifts[ds] or 0) + 1
  end
  local dy, dz = mostCommon(lifts), mostCommon(shifts)
  byCur[nb] = byCur[nb] or {}
  byCur[nb][key] = { dy, dz }
  return dy, dz
end

-- the instances on screen: { inst, ox, oy, dy, dz } in cells, current map
-- first; dy/dz are the seam's vertical and depth corrections (see above).
-- The current map is built at once (it is what the player stands on); its
-- neighbours stream in one a frame, so arriving in a town costs one map's
-- build and not five.  A neighbour not built yet is simply not drawn.
local function instances(state)
  local list = {}
  local cur = state.map and instanceOf(state.map)
  if cur then list[1] = { inst = cur, ox = 0, oy = 0, dy = 0, dz = 0 } end
  local budget = 1
  for _, nb0 in ipairs(state.neighbors or {}) do
    local sw = nb0.map and Swaps.neighbour(nb0.map)                  -- e3ds24: a script's layout swap (lib/Swaps.lua)
    local nb = (sw ~= nb0.map) and { map = sw, ox = nb0.ox, oy = nb0.oy } or nb0   -- e3ds24
    local inst = nb.map and built[nb.map]
    if inst and (inst.atlas.record ~= (nb.map.renderer and nb.map.renderer.gen3) or not alive(inst.atlas.record)
                 or inst.lean ~= (Render.leanNow or inst.lean)        -- e3ds11
                 or (inst.outdoor and Render.highNow ~= nil and (inst.high or false) ~= Render.highNow)) then   -- e3ds16
      built[nb.map], inst = nil, nil
    end
    if not inst and nb.map and not failed[nb.map] and budget > 0 then
      budget = budget - 1
      inst = instanceOf(nb.map)
    end
    if inst and cur then
      local ox, oy = (nb.ox or 0) / 16, (nb.oy or 0) / 16
      local dy, dz = seamOffset(cur, inst, ox, oy)
      list[#list + 1] = { inst = inst, ox = ox, oy = oy, dy = dy, dz = dz }
    end
  end
  return list
end

-- The engine keeps a tileset pair's sheet only while something draws it,
-- and with this mode on the engine itself draws none of the maps on screen:
-- say they are in use, or a neighbour's sheet is freed under the mod.
local function touch(list)
  local ok, TileRenderer = pcall(require, "src.render.TileRenderer")
  if not (ok and TileRenderer.touchGen3) then return end
  for _, e in ipairs(list) do
    local r = e.inst.map and e.inst.map.renderer
    if r and r.gen3Key then TileRenderer.touchGen3(r.gen3Key) end
  end
end

local function instanceAt(list, wx, wz)
  for _, e in ipairs(list) do
    local lx, lz = wx - e.ox, wz - e.oy
    if lx >= 0 and lz >= 0 and lx < e.inst.width and lz < e.inst.height then return e, lx, lz end
  end
  return nil
end

-- VoxelRelief_LiftAt / ShiftAt at a world point, plus a bridge deck
local function reliefAt(list, wx, wz, elevation)
  local e, lx, lz = instanceAt(list, wx, wz)
  if not e then
    local first = list[1]
    return first and first.inst.base or 0, 0
  end
  local inst = e.inst
  local cx, cz = floor(lx), floor(lz)
  local lift, shift = inst.base + (e.dy or 0), e.dz or 0
  local g, d = Data.reliefCell(inst.layout, cx, cz)
  if g then
    local fx, fy = (lx - cx) * 4, (lz - cz) * 4
    local i, j = math.min(3, floor(fx)), math.min(3, floor(fy))
    fx, fy = fx - i, fy - j
    local function s(t)
      local a = t[j * 5 + i] * (1 - fx) + t[j * 5 + i + 1] * fx
      local b = t[(j + 1) * 5 + i] * (1 - fx) + t[(j + 1) * 5 + i + 1] * fx
      return (a * (1 - fy) + b * fy) / 16
    end
    lift, shift = lift + s(g), shift + s(d)
  end
  -- drawn as far south as the map's base is high, and through its seam's
  -- ease (VoxelRelief_ShiftAt)
  shift = shift + Data.stretchZ(inst.layout, lz + shift - (e.dz or 0)) - (lz + shift - (e.dz or 0)) + inst.base
  -- e3ds11: less the lean of the ground there (VoxelRelief_ShiftAt: lean x (base + lift))
  local lean = inst.lean or 0
  shift = shift - lean * (lift - (e.dy or 0))
  -- e3ds11: on stairs drawn as steps the feet stand on the treads (voxel_relief.c
  -- LiftAt/GroundAt: the mean over STEP_EASE just north); the shift keeps the slope
  local mask = lean > 0 and g and Data.stepMask(inst.layout, cx, cz)
  if mask and mask ~= 0 and Builder.plainFace and Builder.plainFace(g) then
    local nR = 0
    for r = 0, 15 do if floor(mask / 2 ^ r) % 2 == 1 then nR = nR + 1 end end
    if nR > 0 and nR < 16 then
      local sum = 0
      for k = 0, 3 do
        local z = lz - 0.15 * k / 3
        local at, rc, tc = (math.max(z, cz) - cz) * (16 - nR), 0, 0
        for r = 0, 15 do
          if floor(mask / 2 ^ r) % 2 == 1 then rc = rc + 1
          else tc = tc + 1; if tc > at then break end end
        end
        sum = sum + (g[0] - (g[0] - g[20]) * rc / nR) / 16
      end
      lift = inst.base + (e.dy or 0) + sum / 4
    end
  end
  local deck = Data.deckAt(inst.layout, cx, cz)
  if deck and (deck.elevation == 0 or elevation == nil or deck.elevation == elevation) then
    local up = (deck.top + (deck.bottom - deck.top) * (lz - cz)) / 16
    -- (a deck under the ground, a cave's bridge: drawn only (1 - lean) of it south, voxel_entities.c)
    lift, shift = lift + up, shift + (up < 0 and up * (1 - lean) or up)   -- e3ds11
  end
  return lift, shift
end

-- -------------------------------------------------------------- camera --

local cam = { tx = nil, tz = nil, ground = 0 }
Render.cam = cam

-- The 3DS's 3D ZOOM (90-120 %) is the engine's own survey zoom here: the
-- wheel, '=' / '-', the hotkey and the OPTIONS row all move Zoom.offset, and
-- its scale over the fit scale is how much closer the eye comes.  Zooming
-- out past FIT pulls the eye back instead of shrinking a flat picture.
local zoomEase = nil
function Render.zoomPercent(ctx)
  local want = Render.zoom
  local okG, Game = pcall(require, "src.core.Game")
  local renderer = okG and Game and Game.renderer
  if ctx and ctx.scale and renderer and renderer.fitScale then
    local okS, S = pcall(renderer.fitScale, renderer)
    if okS and S and S > 0 then
      want = Render.zoom * math.max(0.3, math.min(2.5, ctx.scale / S))
      if os.getenv("E3DS_TIMING") and Render.saidZoom ~= ctx.scale .. "/" .. S then
        Render.saidZoom = ctx.scale .. "/" .. S
        V.log("zoom: scale %s fit %s", tostring(ctx.scale), tostring(S))
      end
    end
  end
  zoomEase = zoomEase and zoomEase + (want - zoomEase) * 0.2 or want
  if math.abs(zoomEase - want) < 0.05 then zoomEase = want end
  return zoomEase
end

local function placeCamera(state, list, dt, level, ctx)
  local p = state.player
  if not p then return end
  local px, pz = (p.px or 0) / 16, (p.py or 0) / 16
  local lift, shift = reliefAt(list, px + 0.5, pz + 0.5, p.elevation)
  pz = pz + shift
  -- a map change: walking over a connection shifts the camera by the new
  -- origin (VoxelCamera_Shift), a warp snaps it
  if cam.map ~= state.map then
    local moved = false
    if cam.map and cam.tx then
      for _, nb in ipairs(cam.neighbours or {}) do
        if nb.map == state.map then
          cam.tx, cam.tz = cam.tx - nb.ox, cam.tz - nb.oy - nb.dz
          cam.ground = cam.ground - nb.dy
          moved = true
          break
        end
      end
    end
    if not moved then cam.tx, cam.tz, cam.ground = px, pz, lift end
    cam.map = state.map
  end
  cam.neighbours = {}
  for i = 2, #list do
    local e = list[i]
    cam.neighbours[#cam.neighbours + 1] = { map = e.inst.map.e3ds24Of or e.inst.map, ox = e.ox, oy = e.oy, dy = e.dy, dz = e.dz }   -- e3ds24: + e3ds24Of
  end
  local k = 1 - (1 - 0.15) ^ math.min(4, (dt or 1 / 60) * 60)
  cam.tx = (cam.tx or px) + (px - (cam.tx or px)) * k
  cam.tz = (cam.tz or pz) + (pz - (cam.tz or pz)) * k
  cam.ground = cam.ground + (lift - cam.ground) * k
  local def = state.map.def
  local scale = 5
  local connected = def.connections and next(def.connections) ~= nil
  if not connected then
    scale = math.min(5, math.max(def.width or 0, def.height or 0) * 0.2)
  end
  cam.distance = (8 + scale) * 100 / Render.zoomPercent(ctx)
  cam.pitch = rad(Render.ANGLES[level] or 40)
  cam.ex = cam.tx
  cam.ey = cam.ground + math.tan(cam.pitch) * cam.distance
  cam.ez = cam.tz + cam.distance
  -- e3ds12: a script's shake of the field (VoxelCamera_Pan, ctr_voxel.c: last
  -- and unsmoothed): the 2D view's pan in GBA pixels (ShakeCamera, the orb's
  -- rocking -- the shifted camera the engine hands over), moved as as much
  -- ground as those pixels span at the target, so the world shakes as far as
  -- the GBA picture does.  Not kept in the smoothed target.
  cam.panX, cam.panZ = Render.panOf(ctx, state, cam.pitch, cam.distance)
  cam.ex, cam.ez = cam.ex + cam.panX, cam.ez + cam.panZ
  -- e3ds13: the Fly cinematic's high pose (ctr_voxel.c FlyCamera) on top of
  -- this frame's: pitch steepened and the eye dollied out by `lift`, the view
  -- led along the way (a shift outside the smoothed target, as upstream's
  -- swoop shift), and the eye lifted straight up into the deck by `rise`
  local fr = Fly.frameNow()
  if fr.active then
    local lift = math.max(0, math.min(1, fr.lift))
    local pitch = cam.pitch + (rad(Fly.PITCH) - cam.pitch) * lift
    local distance = cam.distance + (Fly.DISTANCE - cam.distance) * lift
    if fr.lift < 0 then distance = cam.distance * (1 + math.max(-1, math.min(0, fr.lift))) end
    local along = Fly.TRAVEL * math.max(-1, math.min(1, fr.travel)) * lift
    cam.pitch, cam.distance = pitch, distance
    cam.panX, cam.panZ = cam.panX + fr.dirX * along, cam.panZ + fr.dirZ * along
    cam.ex = cam.tx + cam.panX
    cam.ey = cam.ground + math.tan(pitch) * distance + Fly.RISE * math.max(0, math.min(1, fr.rise))
    cam.ez = cam.tz + cam.panZ + distance
  end
  -- e3ds20: the swoop's camera (VoxelCamera_Swoop, lib/Swoop.lua), last: up
  -- to 45 degrees at the 2D field's framing, aimed at its middle
  cam.lay = 0
  Render.swoopFlat = nil
  local sw = Swoop.frameNow()
  if sw.camera > 0 then
    local okF, flat = pcall(Swoop.flatFrame, state, list, reliefAt)
    Render.swoopFlat = okF and flat or nil
    if not okF then V.log("swoop framing failed: %s", tostring(flat)) end
    Swoop.camera(cam, sw.camera, Render.FOV, Render.swoopFlat)
  end
end

-- e3ds12: (pixels right, pixels down) of the 2D view -> ground (x, z); yaw 0
Render.FOV = 35
function Render.panOf(ctx, state, pitch, distance)
  local c, base = ctx and ctx.cam, state and state.camera
  if not (c and base and c ~= base) then return 0, 0 end
  local px, py = (c.x or 0) - (base.x or 0), (c.y or 0) - (base.y or 0)
  if px == 0 and py == 0 then return 0, 0 end
  if math.abs(px) > 64 or math.abs(py) > 64 then return 0, 0 end    -- not a shake
  local picture = (ctx.vh and ctx.vh > 0) and ctx.vh or 160          -- the 2D view's height, GBA pixels
  local sight = distance / math.cos(pitch)
  local across = 2 * sight * math.tan(rad(Render.FOV) * 0.5) / picture
  local along = across / math.max(math.sin(pitch), 0.1)
  return px * across, py * along
end

function Render.update(dt, level, state)
  Render.dt = (Render.dt or 0) + (dt or 0)
end

-- -------------------------------------------------------------- sprites --

local cardMesh
local function card()
  if not cardMesh then
    cardMesh = love.graphics.newMesh(Builder.FORMAT, {
      { 0, 0, 0, 0, 0, 1, 1, 1, 1 }, { 0, 0, 0, 0, 0, 1, 1, 1, 1 },
      { 0, 0, 0, 0, 0, 1, 1, 1, 1 }, { 0, 0, 0, 0, 0, 1, 1, 1, 1 } }, "fan", "stream")
  end
  return cardMesh
end

local function frameOf(sprite, facing, phase, flip)
  local def = sprite.def or {}
  if (def.frames or 1) <= 1 then return 0, false end
  if def.monIcon then return floor((love.timer.getTime() or 0) * 4) % 2, false end
  if sprite.poseFrame then
    local ok, f, m = pcall(sprite.poseFrame, sprite, facing, phase, flip)
    if ok and f then return f, m end
  end
  return 0, false
end

-- the cards of everybody on screen, each a table the draw below consumes
local function cardsOf(state, list)
  local cards = {}
  local narrow = sqrt(math.cos(cam.pitch or rad(40)))
  -- e3ds20: lying back with the swoop's camera (sLay): unnarrowed, the top
  -- swung north and squatted to stay the sprite's size (Swoop.cardLay)
  local layY, layZ = 1, 0
  if (cam.lay or 0) > 0 then narrow, layY, layZ = Swoop.cardLay(cam.pitch or rad(40), cam.lay) end
  for _, e in ipairs(state.entities or {}) do
    if not (state.flyAnim and e == state.player) and e.pose then
      local ok, sprite, vx, vy, facing, phase, flip = pcall(e.pose, e)
      if ok and sprite and sprite.frames then
        local okImg, img = pcall(sprite.resolveImage, sprite)
        local frame, mirror = frameOf(sprite, facing, phase, flip)
        local q = sprite.frames[frame] or sprite.frames[0]
        if okImg and img and q then
          local qx, qy, qw, qh = q:getViewport()
          local iw, ih = img:getDimensions()
          local cx, cz = (vx or e.px or 0) / 16 + 0.5, (e.py or 0) / 16 + 0.5
          local lift, shift = reliefAt(list, cx, cz, e.elevation)
          local hop = ((e.py or 0) - (vy or e.py or 0)) / 16
          local halfW = qw / 16 * 0.5 * narrow
          local height = qh / 16 / narrow
          local u0, u1 = qx / iw, (qx + qw) / iw
          if mirror then u0, u1 = u1, u0 end
          -- e3ds13: the player's card comes VOXEL_CARD_CLEAR (1/16 tile) towards
          -- the camera along the line of sight (voxel_entities.c CardPush: same
          -- place on screen, only what hides what changes).  A card on the same
          -- row as the player's - the moving truck at Littleroot - stood in its
          -- plane, and the depth test's rounding picked the winner: the truck
          -- on a phone's 844x390 target, the player on 960x640.  The GBA draws
          -- the player over it.
          local ly, lz = 0, 0
          if e == state.player then
            local p = cam.pitch or rad(40)
            ly, lz = math.sin(p) / 16, math.cos(p) / 16
          end
          local okP, mp = pcall(CardPush.model, list, cx, cz, halfW)  -- e3ds24: in front of furniture (lib/CardPush.lua)
          if okP and mp > 0 then ly, lz = math.max(ly, mp), math.max(lz, mp) end   -- e3ds24
          cards[#cards + 1] = {
            img = img, x = cx, y = lift + hop * (1 / narrow) + ly, z = cz + shift + lz,
            halfW = halfW, height = height, u0 = u0, u1 = u1, v0 = qy / ih, v1 = (qy + qh) / ih,
            player = e == state.player,
            ent = e, wz = cz, ground = lift,                         -- e3ds12: for the cast shadow
            reflW = qw / 16 * 0.5,                                   -- e3ds19: EmitReflection's half width (the slot's, unnarrowed)
            layY = layY, layZ = layZ,                                -- e3ds20
          }
          local okD, dk = pcall(CardPush.doorLight, list, cx, cz)    -- e3ds24: DoorLight (through a doorway: gone)
          if okD and dk <= 0 then cards[#cards] = nil elseif okD and dk < 1 then cards[#cards].dusk = dk end   -- e3ds24
        end
      end
    end
  end
  return cards
end

-- e3ds12: each walker's cast-shadow light, kept while it stands (CastMemo)
local castMemo = setmetatable({}, { __mode = "k" })

local function drawCard(sh, c, shade)
  local m = card()
  local s = shade or 1
  m:setVertices({
    { c.x - c.halfW, c.y, c.z, c.u0, c.v1, s, s, s, 1 },
    { c.x + c.halfW, c.y, c.z, c.u1, c.v1, s, s, s, 1 },
    { c.x + c.halfW, c.y + c.height * (c.layY or 1), c.z + c.height * (c.layZ or 0), c.u1, c.v0, s, s, s, 1 },   -- e3ds20: layY/Z
    { c.x - c.halfW, c.y + c.height * (c.layY or 1), c.z + c.height * (c.layZ or 0), c.u0, c.v0, s, s, s, 1 } })
  m:setTexture(c.img)
  love.graphics.draw(m)
end

-- ----------------------------------------------------------------- draw --

local IDENTITY = translate(0, 0, 0)

local function covered(list)
  return function(wx, wy)
    for i = 2, #list do
      local e = list[i]
      local lx, ly = wx - e.ox, wy - e.oy
      if lx >= 0 and ly >= 0 and lx < e.inst.width and ly < e.inst.height then return true end
    end
    return false
  end
end

local function beltFor(list)
  local key = {}
  for _, e in ipairs(list) do key[#key + 1] = tostring(e.inst) .. "@" .. e.ox .. "," .. e.oy .. "," .. e.dy .. "," .. e.dz .. "," .. tostring(e.inst.lean) end   -- e3ds11
  key[#key + 1] = tostring(list[1] and list[1].inst.high)          -- e3ds17: rebuilt when SHADOW QUALITY changes
  key = table.concat(key, ";")
  if Render.beltKey ~= key then
    Render.beltKey = key
    local ok, made = pcall(Builder.belt, list[1].inst, covered(list), 14, list)   -- e3ds28: + the list (lib/Belt.lua)
    Render.beltMesh = ok and made or nil
    if not ok then V.log("belt failed: %s", tostring(made)) end
  end
  return Render.beltMesh
end

-- The shader's frame constants, the target bound and cleared, the state
-- every pass below starts from.  Leaves a push("all") open for the caller.
local function sceneBegin(t, sh, vp, view, eyeDist, outdoor, wl, under)   -- e3ds18: wl = the weather's light (Weather3D.light)
  sh:send("vp", "row", vp)
  sh:send("view", "row", view)
  local clear = { 210 / 255, 230 / 255, 250 / 255 }                  -- e3ds10
  local light = outdoor and not under and Night.light() or nil      -- e3ds10: nil = day (setting off); e3ds19: none under the ground (CaveLight)
  Render.light = light
  if outdoor or under then                                           -- e3ds19: a cave takes its light (wl) too
    local sun, shade, hazeRgb = { 1.00, 0.99, 0.95 }, { 0.93, 0.97, 1.05 }, clear
    local start, ramp, hmax = eyeDist * 1.05, eyeDist * 0.60, 0.14
    if wl then                                                       -- e3ds18: BaseLightFor's weather, then the hour's
      sun, shade, clear = wl.sun, wl.shade, wl.hazeRgb
      hazeRgb = clear
      start, ramp, hmax = eyeDist * wl.start, eyeDist * wl.ramp, wl.haze
    end
    if light then                                                    -- e3ds10: the hour's light (CtrDayNight_At)
      sun = { sun[1] * light.sun[1], sun[2] * light.sun[2], sun[3] * light.sun[3] }
      shade = { shade[1] * light.shade[1], shade[2] * light.shade[2], shade[3] * light.shade[3] }
      hazeRgb = { clear[1] * light.haze[1], clear[2] * light.haze[2], clear[3] * light.haze[3] }
      hmax = math.min(0.5, hmax * light.hazeAmount)
      clear = hazeRgb
    end
    local edge = Render.edgeNow                                      -- e3ds19: EdgeFadeLight: the haze (and the
    if edge then                                                     -- backdrop) the edge's colour, lit as the ground
      hazeRgb = {}
      for c = 1, 3 do hazeRgb[c] = math.min(1, edge.rgb[c] * 0.5 * (sun[c] + shade[c])) end
      clear = hazeRgb
    end
    local nk = Render.neutralNow or 0                                -- e3ds20: the swoop's light towards neutral
    if nk > 0 then                                                   -- (CtrVoxel_SwoopNeutral: no grade, no haze)
      sun = { sun[1] + (1 - sun[1]) * nk, sun[2] + (1 - sun[2]) * nk, sun[3] + (1 - sun[3]) * nk }
      shade = { shade[1] + (1 - shade[1]) * nk, shade[2] + (1 - shade[2]) * nk, shade[3] + (1 - shade[3]) * nk }
      hmax = hmax * (1 - nk)
    end
    sh:send("sunTint", sun)
    sh:send("shadeTint", shade)
    sh:send("hazeRgb", hazeRgb)
    sh:send("haze", { start, hmax / ramp, hmax })
    Render.hazeNow, Render.hazeRgbNow = { start, hmax / ramp, hmax }, hazeRgb   -- e3ds13: the Fly's wisps
  else
    sh:send("sunTint", { 1, 1, 1 })
    sh:send("shadeTint", { 1, 1, 1 })
    sh:send("hazeRgb", { 0, 0, 0 })
    sh:send("haze", { 0, 0, 0 })
  end
  sh:send("gradeSat", 1.30 - 0.30 * math.min(1, math.max(0, Render.neutralNow or 0)))   -- e3ds23: the swoop's neutral light, ungraded
  sh:send("silhouette", 0)
  sh:send("flatColor", { 1, 1, 1, 1 })
  sh:send("glow", 0)                                                 -- e3ds10
  sh:send("poolOn", 0)
  sh:send("shadowOn", 0)                                             -- e3ds16: off unless drawWorld says
  sh:send("sunWeak", 0)
  sh:send("fadeOut", 0)                                              -- e3ds19
  sh:send("dappleOn", 0)                                             -- e3ds22: on only in drawWorld (LightFx.begin)
  local edgeNow = outdoor and Render.edgeNow or nil                  -- e3ds19: the map edge's fade (EdgeFadePlace)
  if edgeNow then
    sh:send("edgeMul", edgeNow.mul)
    sh:send("edgeAdd", edgeNow.add)
    sh:send("edgeK", { edgeNow.most, edgeNow.lean })
  else
    sh:send("edgeK", { 0, 0 })
  end

  love.graphics.push("all")
  love.graphics.origin()
  if t.depth then
    love.graphics.setCanvas({ t.color, depthstencil = t.depth })
  else
    love.graphics.setCanvas({ t.color, depth = true })
  end
  if outdoor and Render.wideClear then                               -- e3ds13: the map's ground under the Fly's wide view
    local g, hz, k = Render.wideClear, Render.hazeRgbNow or clear, Render.hazeNow and Render.hazeNow[3] or 0
    love.graphics.clear(g[1] + (hz[1] - g[1]) * k, g[2] + (hz[2] - g[2]) * k, g[3] + (hz[3] - g[3]) * k, 1, true, 1)
  elseif outdoor then
    love.graphics.clear(clear[1], clear[2], clear[3], 1, true, 1)   -- e3ds10: the hour's haze
  else
    love.graphics.clear(0, 0, 0, 1, true, 1)
  end
  love.graphics.setDepthMode("lequal", true)
  love.graphics.setMeshCullMode("none")
  love.graphics.setBlendMode("replace")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setShader(sh)
end

-- Every instance's ground, trees and buildings, and the border belt.
-- e3ds10: an instance's night pieces (Builder.night), made the first time
-- the glow is up outdoors; false when it has none
local function nightOf(inst)
  if inst.night == nil then
    local ok, made = pcall(Builder.night, inst)
    inst.night = ok and made or false
    if not ok then V.log("night pieces failed: %s", tostring(made)) end
  end
  return inst.night
end

local function drawTerrain(sh, list, cur)
  local treeImg = Trees.image()
  local light = Render.light                                         -- e3ds10
  local glow = light and light.glow >= Night.GLOW_MIN and light.glow or 0
  if glow > 0 then
    sh:send("glowRgb", Night.WINDOW_GLOW)
    local k = glow * Night.POOL_GAIN
    sh:send("poolGain", { k * Night.POOL_RGB[1], k * Night.POOL_RGB[2], k * Night.POOL_RGB[3] })
  end
  local function drawSet(ground, trees, buildings, page, atlasCanvas, ox, oy, dy, dz, inst)
    sh:send("model", "row", translate(ox, dy or 0, oy + (dz or 0)))
    -- e3ds10: at night the ground takes its pools' light map
    local night = glow > 0 and inst and inst.outdoor and nightOf(inst) or nil
    local pools = night and night.pool
    if pools then sh:send("poolTex", pools); sh:send("poolRect", night.rect); sh:send("poolOn", 1) end
    if ground then ground:setTexture(atlasCanvas); love.graphics.draw(ground) end
    if inst and inst.patchGround then inst.patchGround:setTexture(atlasCanvas); love.graphics.draw(inst.patchGround) end   -- e3ds10
    if pools then sh:send("poolOn", 0) end
    if trees and treeImg then trees:setTexture(treeImg); love.graphics.draw(trees) end
    if inst and inst.patchTrees and treeImg then inst.patchTrees:setTexture(treeImg); love.graphics.draw(inst.patchTrees) end   -- e3ds10
    if buildings and page then
      -- e3ds10: and its page's window glass glows (BuildingGlowEnv); the
      -- models' own ground patches (in front of their doors) take the pools
      local mask = glow > 0 and inst and inst.outdoor and inst.pageNumber and Data.glassImage(inst.pageNumber)
      if mask then sh:send("glassTex", mask); sh:send("glow", glow) end
      if pools then sh:send("poolOn", 1) end
      buildings:setTexture(page); love.graphics.draw(buildings)
      if mask then sh:send("glow", 0) end
      if pools then sh:send("poolOn", 0) end
    end
  end
  for _, e in ipairs(list) do
    local inst = e.inst
    drawSet(inst.ground, inst.trees, inst.buildings, inst.page, inst.atlas.canvas, e.ox, e.oy, e.dy, e.dz, inst)
  end
  local belt = beltFor(list)
  if belt then drawSet(belt.ground, belt.trees, nil, nil, cur.atlas.canvas, 0, 0) end
end

-- e3ds10: the lamps' lantern glass, their warm colour laid over the lantern
-- (LampTexEnv glass: alpha strength x 220/255), after the world, tested
-- against its depth and writing none
local whiteImage
local function drawLampGlass(sh, list)
  local light = Render.light
  local glow = light and light.glow or 0
  if glow < Night.GLOW_MIN then return end
  for _, e in ipairs(list) do
    local night = e.inst.outdoor and nightOf(e.inst)
    if night and night.glass then
      if not whiteImage then
        local d = love.image.newImageData(1, 1)
        d:setPixel(0, 0, 1, 1, 1, 1)
        whiteImage = love.graphics.newImage(d)
      end
      love.graphics.setDepthMode("lequal", false)
      love.graphics.setBlendMode("alpha")
      sh:send("silhouette", 1)
      local c = Night.LAMP_GLASS
      sh:send("flatColor", { c[1], c[2], c[3], glow * 220 / 255 })
      sh:send("model", "row", translate(e.ox, e.dy or 0, e.oy + (e.dz or 0)))
      night.glass:setTexture(whiteImage)
      love.graphics.draw(night.glass)
      sh:send("silhouette", 0)
      love.graphics.setDepthMode("lequal", true)
      love.graphics.setBlendMode("replace")
    end
  end
end

-- e3ds10: a script's setmetatile since the instance was built: rebuild the
-- touched cells only (Builder.patch); a few table lookups a frame otherwise
local function livePatch(list)
  for _, e in ipairs(list) do
    local cells = Builder.changedCells(e.inst)
    if cells then
      local t0 = love.timer and love.timer.getTime() or os.clock()
      local ok, err = pcall(Builder.patch, e.inst, cells)
      if not ok then V.log("live patch failed: %s", tostring(err))
      elseif os.getenv("E3DS_TIMING") then
        V.log("patched %s: %d cells changed, %s rebuilt, %s flipped in %.1f ms", tostring(e.inst.map.def and e.inst.map.def.id),
              #cells, tostring(e.inst.patchCells), tostring(e.inst.flipped),
              ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000)
      end
    end
  end
end
Render.livePatch = livePatch

-- e3ds13: a map's ground colour for the Fly's wide view (ctr_voxel.c
-- UpdateMapFill): the mean of its border block's metatile at (x, z), as the
-- atlas has it, opaque texels only; nil indoors or without a border
function Render.mapFill(inst, x, z)
  local border = inst and inst.outdoor and inst.map and inst.map.def and inst.map.def.border
  local atlas = inst and inst.atlas
  if not (type(border) == "string" and #border >= 8 and atlas and atlas.canvas) then return nil end
  local i = (floor(x) % 2) + 2 * (floor(z) % 2)
  local m = (border:byte(i * 2 + 1) + border:byte(i * 2 + 2) * 256) % 1024
  inst.fills = inst.fills or {}
  local hit = inst.fills[m]
  if hit ~= nil then return hit or nil end
  local c = atlas.cols
  local sx, sy = (m % c) * 16, floor(m / c) * 16
  local fill = false
  if sy + 16 <= atlas.height then
    local okD, d = pcall(atlas.canvas.newImageData, atlas.canvas, 1, 1, sx, sy, 16, 16)
    if okD and d then
      local r, g, b, n = 0, 0, 0, 0
      for py = 0, 15 do
        for px = 0, 15 do
          local pr, pg, pb, pa = d:getPixel(px, py)
          if pa > 0.5 then r, g, b, n = r + pr, g + pg, b + pb, n + 1 end
        end
      end
      d:release()
      if n > 0 then fill = { r / n, g / n, b / n } end
    end
  end
  inst.fills[m] = fill
  return fill or nil
end

function Render.drawWorld(ctx, dt, level)
  local state = ctx.state
  if not (state and state.map and state.player) then return nil end
  local sh = getShader()
  if not sh then return nil end
  Render.leanNow = Builder.leanValue()                               -- e3ds11: the FACE LEAN setting, once a frame
  Render.highNow = Shadow.high()                                     -- e3ds16: SHADOW QUALITY, once a frame
  if not Render.highNow then Shadow.free() end                       -- e3ds16: LOW keeps no map
  local list = instances(state)
  if not list[1] then return nil end
  local cur = list[1].inst
  touch(list)

  placeCamera(state, list, dt, level, ctx)

  local w, h = math.max(1, floor(ctx.width or 1)), math.max(1, floor(ctx.height or 1))
  local t = targetFor(w, h)
  w, h = t.cw or w, t.ch or h   -- e3ds2: a target fitted to the GPU's limit
  local proj = perspective(rad(Render.FOV), w / h, 1.0, 200.0)          -- e3ds12 (35)
  -- e3ds20: the swoop's projection blended into the 2D field's orthographic
  -- one (CameraMatrices), its ground framing the flat view's
  local swNow = Swoop.frameNow()
  if (cam.lay or 0) > 0 and Render.swoopFlat then
    proj = Swoop.blendProjection(proj, cam.lay, Render.swoopFlat.halfH * w / h, Render.swoopFlat.halfH, 1.0, 200.0)
  end
  -- canvases run Y down: flip clip-space Y, as every pipeline here does
  proj = mul({ 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }, proj)
  local view = lookAt(cam.ex, cam.ey, cam.ez, cam.tx + (cam.panX or 0), cam.ground, cam.tz + (cam.panZ or 0))   -- e3ds12
  view = Swoop.squash(view, swNow.height, cam.ground, mul)           -- e3ds20: the height squash (pop-up book)
  Render.neutralNow = Swoop.neutralOf(swNow)                         -- e3ds20 (sceneBegin)
  local vp = mul(proj, view)
  Render.vp, Render.w, Render.h = vp, w, h

  for _, e in ipairs(list) do Atlas.animate(e.inst.atlas, e.inst.map) end

  local outdoor = cur.outdoor
  -- e3ds19: a cave (MAP_TYPE_UNDERGROUND; the instance is built as not
  -- outdoor) takes the cave's light (lib/Cave.lua), but one under the open
  -- sky (relief_fixes.json "open_air") is lit as any map outdoors
  local caveType = Cave.enabled() and Cave.isCaveType(cur.map and cur.map.def)
  local under = caveType and Cave.underground(cur.map.def, cur.layout) or false
  if caveType and not under then outdoor = true end
  local eyeDist = cam.distance / math.cos(cam.pitch)
  livePatch(list)                                                    -- e3ds10
  -- e3ds13: under the Fly's wide camera the world is cleared to the map's
  -- own ground (UpdateMapFill: the border block's mean at the camera's
  -- target, read once per instance and metatile), not the sky
  Render.wideClear = nil
  local flyNow = Fly.frameNow()
  if ((flyNow.active and flyNow.lift > 0.05) or swNow.camera > 0) and outdoor then   -- e3ds20: the swoop's wide camera too (CameraHigh)
    local okW, fill = pcall(Render.mapFill, cur, cam.tx, cam.tz)
    Render.wideClear = okW and fill or nil
  end
  -- e3ds16: the sun's strength by the hour, and on HIGH this frame's shadow
  -- map (drawn again only when its window or its casters change)
  local strength = outdoor and Shadow.strength() or 1
  local shadow = nil
  if outdoor and not under and Render.highNow and cur.high and (Render.neutralNow or 0) <= 0 then   -- e3ds22: no map under the ground nor in the swoop's neutral light
    local key = {}
    for _, e in ipairs(list) do
      key[#key + 1] = tostring(e.inst) .. "@" .. e.ox .. "," .. e.oy .. "," .. e.dy .. "," .. e.dz .. "," .. tostring(e.inst.patchGround)
    end
    local okS, made = pcall(Shadow.render, cam, w / h, rad(Render.FOV), cur.lean or 0, list, table.concat(key, ";"),
                            Trees.image(), translate, strength)
    if okS then shadow = made else V.log("shadow map failed: %s", tostring(made)) end
  end
  Render.shadowNow = shadow
  -- e3ds18: the weather (lib/Weather3D.lua): its light, and what the flat
  -- picture leaves out this frame; none indoors (BaseLightFor)
  local wdef = cur.map and cur.map.def or {}
  local wcave = wdef.mapType == "UNDERGROUND" or wdef.mapType == "MAP_TYPE_UNDERGROUND"
  -- e3ds19: under the open sky (relief_fixes.json "open_air") a cave is lit
  -- and weathered as outdoors (VoxelWorld_Underground, lib/Cave.lua)
  if Cave.enabled() then wcave = under and true or false end
  Render.underNow = under and true or false
  local wst, wlight = nil, nil
  Weather3D.owned = nil
  if outdoor and Weather3D.enabled() then
    local okW, made = pcall(Weather3D.update, state, dt, wcave)
    if okW then
      wst = made
      wlight = Weather3D.light(wst)
      Weather3D.install(state)
      local mode = Weather3D.owns(wst.name, wcave)
      if mode then
        Weather3D.owned = { state = state, mode = mode, name = wst.name, raw = wst.raw, frame = wst.frame, stage = wst.stage }
      end
    else
      V.log("weather failed: %s", tostring(made))
    end
  end
  Render.weatherNow = wst
  -- e3ds19: the cave's own light (CaveLight; 0.35 of it under Flash's dark),
  -- mixed towards a fog cave's as its fog comes in
  local flashDark = under and Cave.flashDark() or false
  local caveFog = (under and wst and wst.class == "fog") and (wst.fog or 0) or 0
  if under then wlight = Cave.light(flashDark, caveFog) end
  -- e3ds19: a map with nothing worth seeing past its sides fades into one
  -- colour towards them (VoxelWorld_EdgeFade, EdgeFadePlace): Mt Chimney's
  -- summit, all four sides from 5 tiles in to full at 1, its own ground's
  -- colour at 0.45; not under the Fly's high camera
  Render.edgeNow = nil
  local edgeDef = EDGE_FADE[wdef.id or ""]
  if edgeDef and outdoor and not under and os.getenv("E3DS_EDGE19") ~= "0" and not (flyNow.active and flyNow.lift > 0.05) then
    local okE, fill = pcall(Render.mapFill, cur, cam.tx, cam.tz)
    if okE and fill then
      local span = math.max(0.25, edgeDef.start - edgeDef.full)
      local W, H = cur.width, cur.height
      Render.edgeNow = {
        rgb = { fill[1] * edgeDef.bright, fill[2] * edgeDef.bright, fill[3] * edgeDef.bright },
        mul = { -1 / span, 1 / span, -1 / span, 1 / span },
        add = { edgeDef.start / span, (edgeDef.start - W) / span, edgeDef.start / span, (edgeDef.start - H) / span },
        most = 1 - math.min(1, Render.neutralNow or 0), lean = cur.lean or 0,   -- e3ds23: EdgeFadePlace 1 - CtrVoxel_SwoopNeutral()
      }
    end
  end
  pcall(NameTag3D.prepare)                                           -- e3ds28: online players' tag canvases, outside the pass
  sceneBegin(t, sh, vp, view, eyeDist, outdoor, wlight, under)        -- e3ds18; e3ds19: under
  pcall(LightFx.begin, sh, { outdoor = outdoor, under = under, weather = wst, night = Render.light, neutral = Render.neutralNow,   -- e3ds22: dapples
    caveVeil = Cave.veilOn(), caveFog = caveFog, list = list })
  Render.neutralNow = nil                                            -- e3ds20 (the battle's scene never takes it)
  Render.outdoorNow, Render.caveFogNow = outdoor, caveFog            -- e3ds20: the bloom's light (lib/Diorama.lua)
  Render.edgeNow = nil                                               -- e3ds19 (the battle's scene never takes it)
  Render.wideClear = nil                                             -- e3ds13 (the battle's scene never takes it)
  if outdoor then sh:send("sunWeak", 1 - strength) end               -- e3ds16
  if shadow then                                                     -- e3ds16
    sh:send("shadowMap", shadow.map)
    sh:send("shadowMtx", "row", shadow.mtx)
    sh:send("shadowLean", shadow.lean)
    sh:send("shadowK", shadow.k)
    sh:send("shadowOn", 1)
  end
  drawTerrain(sh, list, cur)
  drawLampGlass(sh, list)                                            -- e3ds10

  -- characters
  sh:send("model", "row", IDENTITY)
  local cards = cardsOf(state, list)
  do local okSF, eSF = pcall(V.require("SpriteFilter").apply, cards) if not okSF then V.log("sprite filter failed: %s", tostring(eSF)) end end   -- e3ds25: SPRITE FILTER
  -- e3ds19: the sun's glitter on open water (outdoors, not under the ground
  -- nor during the Fly), then the walkers' reflections: over the pools,
  -- under the cast shadows and the sprites (CtrVoxel_Draw's order)
  local wfx = { list = list, instanceAt = instanceAt, reliefAt = reliefAt, state = state, format = Builder.FORMAT,
                patch = cur.patchGround }
  Render.glitterNow, Render.reflectionsNow = 0, 0
  if outdoor and not under and Render.hazeNow then
    local keyParts = {}
    for _, e in ipairs(list) do keyParts[#keyParts + 1] = tostring(e.inst) .. "@" .. e.ox .. "," .. e.oy .. "," .. e.dy .. "," .. e.dz end
    wfx.listKey = table.concat(keyParts, ";")
    wfx.compat, wfx.vp, wfx.view, wfx.tx, wfx.tz = compat, vp, view, cam.tx, cam.tz
    wfx.haze, wfx.light = Render.hazeNow, Render.light
    wfx.weather = wst and wst.class or "clear"
    wfx.flying = Fly.frameNow().active
    local okG, nG = pcall(WaterFx.drawGlitter, wfx)
    if okG then Render.glitterNow = nG else V.log("glitter failed: %s", tostring(nG)) end
    love.graphics.setShader(sh)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(1, 1, 1, 1)
  end
  do
    local okR, nR = pcall(WaterFx.drawReflections, sh, wfx, cards)
    if okR then Render.reflectionsNow = nR
    else
      V.log("reflections failed: %s", tostring(nR))
      sh:send("fadeOut", 0)
      love.graphics.setDepthMode("lequal", true)
      love.graphics.setBlendMode("replace")
    end
    if outdoor and not under then local okC, eC = pcall(Clouds.draw, sh, wfx, cam.tx, cam.tz, wst, dt) if not okC then V.log("clouds failed: %s", tostring(eC)); sh:send("fadeOut", 0); love.graphics.setDepthMode("lequal", true); love.graphics.setBlendMode("replace") end end   -- e3ds23: SUNNY_CLOUDS on the water
    if shadow then sh:send("shadowOn", 1) end                        -- (the reflections drew without the map)
  end
  -- their cast shadows (outdoors): the sprite's own picture laid on the
  -- ground and sheared away from the north-west sun, a translucent decal
  if outdoor and strength > 0 and swNow.shadows then                 -- e3ds16: no sun, no shadow; e3ds20: none past the swoop's 0.3
    love.graphics.setDepthMode("lequal", false)
    love.graphics.setBlendMode("alpha")
    sh:send("silhouette", 1)
    sh:send("flatColor", { 8 / 255, 20 / 255, 40 / 255, 0.36 * strength })   -- e3ds16 (EmitCastShadow x strength)
    sh:send("vertexAlpha", 1)                                        -- e3ds12
    local m = card()
    local sunLit = cur.sunLit
    for _, c in ipairs(cards) do
      local fx, fz = 0.85 * c.height, 0.55 * c.height
      -- e3ds12 (voxel_entities.c EmitCastShadow): each end casts as much as
      -- the ground there is in the sun (none in the scenery's shade, which
      -- already darkens it), and every corner lies on the ground under it
      local feet, tip = 1, 1
      if sunLit then
        local memo = castMemo[c.ent]
        local key = c.x * 4096 + c.wz
        if not (memo and memo.key == key and memo.h == c.height) then
          local function lit(x, z)
            if x < 0 or z < 0 or x >= cur.width or z >= cur.height then return 1 end
            local gl = reliefAt(list, x, z)
            return sunLit(x, gl + 0.02, z) and 1 or 0
          end
          memo = { key = key, h = c.height, feet = lit(c.x, c.wz), tip = lit(c.x + fx, c.wz + fz) }
          castMemo[c.ent] = memo
        end
        feet, tip = memo.feet, memo.tip
      end
      if feet > 0 or tip > 0 then
        local function corner(x, z, u, v, a)
          local gl, gs = reliefAt(list, x, z)
          return { x, gl + 0.03, z + gs, u, v, 1, 1, 1, a }
        end
        m:setVertices({
          corner(c.x - c.halfW, c.wz, c.u0, c.v1, feet),
          corner(c.x + c.halfW, c.wz, c.u1, c.v1, feet),
          corner(c.x + c.halfW + fx, c.wz + fz, c.u1, c.v0, tip),
          corner(c.x - c.halfW + fx, c.wz + fz, c.u0, c.v0, tip) })
        m:setTexture(c.img)
        love.graphics.draw(m)
      end
    end
    sh:send("vertexAlpha", 0)                                        -- e3ds12
    sh:send("silhouette", 0)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setBlendMode("replace")
  end
  if shadow then sh:send("shadowOn", 0) end                          -- e3ds16: the walkers take their own light
  for _, c in ipairs(cards) do drawCard(sh, c, c.dusk or 1) end      -- e3ds24: c.dusk (DoorLight)
  -- the player where a wall hides them: a light silhouette, colour only
  for _, c in ipairs(cards) do
    if c.player then
      love.graphics.setDepthMode("greater", false)
      love.graphics.setBlendMode("alpha")
      sh:send("silhouette", 1)
      sh:send("flatColor", { 240 / 255, 232 / 255, 216 / 255, 0.627 })
      drawCard(sh, c, 1)
      sh:send("silhouette", 0)
      love.graphics.setDepthMode("lequal", true)
      love.graphics.setBlendMode("replace")
    end
  end
  do local okT, tags = pcall(NameTag3D.cards, cards, state)          -- e3ds28: online players' name tags over their heads
    if okT and tags then pcall(NameTag3D.draw, sh, drawCard, tags) end end

  -- e3ds18: the fog's banks, the sand's dust and the rain / sand / ash
  -- particles, after the sprites (CtrVoxel_Draw's order)
  Render.weatherDrawn = 0
  if wst and Render.hazeNow then
    local okD, n = pcall(Weather3D.draw, { compat = compat, translate = translate, vp = vp, view = view, tx = cam.tx,
      tz = cam.tz, ground = cam.ground, haze = Render.hazeNow, hazeRgb = Render.hazeRgbNow,
      cam = { tx = cam.tx, tz = cam.tz, ground = cam.ground, ex = cam.ex, ey = cam.ey, ez = cam.ez } }, wst)
    if okD then Render.weatherDrawn = n else V.log("weather draw failed: %s", tostring(n)); Weather3D.owned = nil end
    love.graphics.setShader(sh)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setBlendMode("replace")
  end

  -- e3ds13: the Fly cinematic's cloud wisps, high over the world (outdoors)
  local fr = Fly.frameNow()
  if fr.active and outdoor and fr.wisps > 0.005 and Render.hazeNow then
    pcall(Fly.drawWisps, { compat = compat, translate = translate, vp = vp, view = view, tx = cam.tx,
      tz = cam.tz, ground = cam.ground, haze = Render.hazeNow, hazeRgb = Render.hazeRgbNow },
      math.max(0, math.min(1, fr.wisps)))
  end
  Fly.drewClock = Fly.clock                                          -- e3ds13: the voxel world is up

  -- e3ds16: the fireflies, then the night's veil over the world (DAY/NIGHT on
  -- CLOCK, outdoors; lib/NightFx.lua)
  local nightLight = outdoor and Render.light or nil
  Render.firefliesNow, Render.veilNow = 0, false
  if nightLight then
    love.graphics.setShader(sh)                                      -- (the wisps may have their own)
    sh:send("model", "row", IDENTITY)
    local okF, nF = pcall(NightFx.drawFireflies, sh, view, cam.tx, cam.ground, cam.tz,
                          NightFx.gain(nightLight, NightFx.weatherNow(cur.map and cur.map.def)),
                          love.timer and love.timer.getTime() or 0)
    Render.firefliesNow = okF and nF or 0
  end
  love.graphics.setShader(sh); pcall(LightFx.drawAir, sh, view, cam, w, h, compat)   -- e3ds22: dust + sun rays; dapples off
  sh:send("sunWeak", 0)                                              -- e3ds16: the battle's scene shares the shader
  love.graphics.setShader()
  love.graphics.setDepthMode()
  love.graphics.setBlendMode("alpha")
  if nightLight then                                                 -- e3ds16
    local okV, drew = pcall(NightFx.drawVeil, w, h, NightFx.veilAmount(nightLight, math.max(fr.active and math.min(1, fr.lift or 0) or 0, Swoop.neutralOf(swNow))))   -- e3ds20: neutral
    Render.veilNow = okV and drew or false
  end
  -- the field effects (dust, emotes, the heal flash...) the engine owns,
  -- anchored where their ground point projects
  if ctx.drawFx then
    local function project(wx, wy)
      local x, z = wx / 16, wy / 16
      local lift, shift = reliefAt(list, x, z)
      local cx, cy, _, cw = transform(vp, x, lift, z + shift)
      if cw <= 0 then return nil end
      return (cx / cw * 0.5 + 0.5) * w, (cy / cw * 0.5 + 0.5) * h
    end
    local ax, ay = project(state.player.px or 0, state.player.py or 0)
    local bx = project((state.player.px or 0) + 16, state.player.py or 0)
    local scale = (ax and bx) and math.abs(bx - ax) / 16 or nil
    love.graphics.setCanvas(t.color)
    pcall(ctx.drawFx, project, scale)
  end
  -- e3ds18: a dark cave's circle of light (lib/FlashLight.lua), last over the
  -- world as the flat field's drawGen3Flash: placed on the player's tile
  -- half a tile up, sized by the ground two tiles across (PlayerLightSpot)
  -- e3ds19: a cave's veil round the player (lib/Cave.lua): placed on the
  -- body's middle, half a tile over the camera's ground (PlaceCaveVeil),
  -- sized as the 400x240 picture's 16 pixels a tile; none under Flash's dark
  Render.caveVeilNow = false
  if under and state.player then
    local amount = Cave.veilAmount(flashDark, caveFog)
    if amount > 0.004 then
      local okV, drew = pcall(function()
        local px, pz = (state.player.px or 0) / 16 + 0.5, (state.player.py or 0) / 16 + 0.5
        local _, gs = reliefAt(list, px, pz)
        local cx, cy, _, cw = transform(vp, px, cam.ground + 0.5, pz + gs)
        local ax, _, _, aw = transform(vp, px - 1, cam.ground, pz + gs)
        local bx, _, _, bw = transform(vp, px + 1, cam.ground, pz + gs)
        if cw <= 0.0001 or aw <= 0.0001 or bw <= 0.0001 then return false end
        local sx = math.abs((bx / bw - ax / aw) * 0.5 * w) / 32
        love.graphics.setCanvas(t.color)
        return Cave.drawVeil(w, h, (cx / cw * 0.5 + 0.5) * w, (cy / cw * 0.5 + 0.5) * h, sx, amount,
                             Cave.breath(love.timer and love.timer.getTime() or 0))
      end)
      Render.caveVeilNow = okV and drew or false
      if not okV then V.log("cave veil failed: %s", tostring(drew)) end
    end
  end
  Render.flashNow = false
  if state.player then
    local okL, drew = pcall(function()
      local px, py = (state.player.px or 0) / 16 + 0.5, (state.player.py or 0) / 16 + 0.5
      local gl, gs = reliefAt(list, px, py)
      local function at(x, y, z)
        local cx, cy, _, cw = transform(vp, x, y, z + gs)
        if cw <= 0.0001 then return nil end
        return (cx / cw * 0.5 + 0.5) * w, (cy / cw * 0.5 + 0.5) * h
      end
      local x, y = at(px, gl + 0.5, py)
      local ax = at(px - 1, gl, py)
      local bx = at(px + 1, gl, py)
      local _, ay = at(px, gl, py - 1)
      local _, by = at(px, gl, py + 1)
      if not (x and ax and bx and ay and by) then FlashLight.set(false, 0, dt) return false end
      local sx, sy = math.abs(bx - ax) / 32, math.abs(by - ay) / 32
      if sx <= 0.01 or sy <= 0.01 then FlashLight.set(false, 0, dt) return false end
      local radius = FlashLight.radius(w / sx, h / sy)
      FlashLight.set(radius ~= nil, radius or 0, dt)
      if radius == nil then return false end
      love.graphics.setCanvas(t.color)
      return FlashLight.draw(w, h, x, y, sx, sy)
    end)
    Render.flashNow = okL and drew or false
    if not okL then V.log("flash light failed: %s", tostring(drew)) end
  end
  love.graphics.pop()
  return t.color
end

-- what the battle view (Battle.lua) shares with the field's
Render.internal = {
  mul = mul, perspective = perspective, lookAt = lookAt, transform = transform,
  getShader = getShader, targetFor = targetFor, instances = instances,
  reliefAt = reliefAt, sceneBegin = sceneBegin, drawTerrain = drawTerrain,
  instanceAt = instanceAt, touch = touch, nightOf = nightOf,         -- e3ds10
  seamOffset = seamOffset,                                           -- e3ds17
}

return Render
