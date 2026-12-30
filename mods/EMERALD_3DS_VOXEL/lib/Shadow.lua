-- e3ds16: Emerald 3DS's SHADOW QUALITY and the sun's strength by the hour.
--
--   * LOW is the lighting as it always was: the bake casts every shadow with
--     rays toward the fixed north-west sun (lib/Builder.lua).
--   * HIGH (voxel_lighting.c sHigh, ctr_voxel.c "Shadow map"): the bake casts
--     no ray and lights a face turned from the sun at HIGH's ambient (0.62);
--     the shadows come from a shadow map drawn from the sun around the
--     camera's target each time its window moves (ShadowMapRender): every
--     pixel compares its depth along the sun with what the sun meets first,
--     filtered over 2x2 texels, so a shadow has its caster's own outline
--     wherever it falls.  The casters are the ground, the models and of the
--     trees only their crowns turned across the sun (TreeShadowCards, built
--     with the trees: Builder's treeShadow mesh); the walkers keep their decal
--     shadows, which take the map's shadow by MIN (no doubled dark).
--   * the sun's strength (3ds_daynight.c CtrDayNight_SunAt): with DAY/NIGHT on
--     CLOCK the sun climbs from 04:00 to its noon and sets by 20:00, the moon
--     casting faintly (0.30) at night; what the bake shaded fades with it
--     (AmbientOf: 1 - (1 - ambient) x strength) and so do the walkers' shadows
--     (EmitCastShadow: alpha 0.36 x strength).  The map and the walkers keep
--     upstream's fixed sun direction (VOXEL_SUN_DX/DZ) as upstream does.
--
-- Upstream starts on HIGH on a New 3DS and LOW on an Old one; here HIGH on a
-- computer and LOW on a phone (the options row changes it).

local V = ...
local Night = V.require("Night")

local Shadow = {}

local floor, min, max, sqrt, sin, pi = math.floor, math.min, math.max, math.sqrt, math.sin, math.pi

Shadow.KEY = "shadows"            -- the mod option: "low" | "high"
Shadow.AMBIENT_HIGH = 0.62        -- VOXEL_SHADOW_MAP_DARK
Shadow.AMBIENT_LOW = 0.70         -- VOXEL_AMBIENT
Shadow.SUN_DX, Shadow.SUN_DZ = 0.85, 0.55   -- VOXEL_SUN_DX / DZ
Shadow.DIM = 512                  -- texels a side (upstream 256 + a screen blur)
local HALF_MAX, HALF_MIN, DEPTH = 20, 6, 64
local FIT_BELOW, FIT_ABOVE, FIT_MARGIN, FIT_REACH = 3, 4, 1.5, 60
local KEEP_ACROSS, KEEP_DEPTH = 1.0, 8.0
local SAMPLE_BIAS = 0.03

-- ------------------------------------------------------------- setting --

local function phone()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return ok and (os_ == "Android" or os_ == "iOS")
end

function Shadow.default() return phone() and "low" or "high" end

-- "low" | "high"; E3DS_SHADOWS / Shadow.forced pin it (tests, A/B runs)
function Shadow.quality()
  local q = Shadow.forced or os.getenv("E3DS_SHADOWS")
  if q ~= "low" and q ~= "high" then
    local options = V.mod and V.mod.options
    q = options and options.get and options:get(Shadow.KEY)
  end
  if q ~= "low" and q ~= "high" then q = Shadow.default() end
  return q
end

function Shadow.high() return Shadow.quality() == "high" end

-- ------------------------------------------------- the sun by the hour --

local function smooth(t)
  if t <= 0 then return 0 elseif t >= 1 then return 1 end
  return t * t * (3 - 2 * t)
end

-- MoonAmount: 0 from 04:00 to 20:15
local function moonAmount(m)
  if m < 240 then return 1 - smooth((m - 150) / 90) end
  if m >= 1200 then return smooth((m - 1215) / 90) end
  return 0
end
Shadow.moonAmount = moonAmount

-- CtrDayNight_SunAt's strength at a minute of the day: the sun in steps of a
-- quarter of an hour (its key), min(1, 2 x altitude); the moon 0.30 x the
-- lower of its curve at the quarter's two ends
function Shadow.sunAt(minute)
  local m = floor(minute % 1440)
  local start = floor(m / 15) * 15
  if m >= 240 and m < 1200 then
    local progress = (start - 240) / 960
    return min(1, sin(progress * pi) * 2)
  end
  return 0.30 * min(moonAmount(start), moonAmount(start + 15))
end

-- this frame's strength outdoors: 1 with DAY/NIGHT off
function Shadow.strength()
  local light = Night.light()
  if not light then return 1 end
  return Shadow.sunAt(light.minute or 720)
end

-- AmbientOf: the light of a shaded point under a sun this strong
function Shadow.ambientOf(strength, high)
  local a = high and Shadow.AMBIENT_HIGH or Shadow.AMBIENT_LOW
  return 1 - (1 - a) * strength
end

-- ----------------------------------------------------- the turned crown --

-- TreeShadowCards for one crown card: its 4 corners {x, y, z, u, v} and the
-- tree's foot {x, y, z}, all as built (before the lean); returns the 4
-- corners of the card turned across the sun about the foot, 0.4 north of it,
-- the lean over the foot taken off (the map puts it back for every vertex)
local across, up
local function axes()
  if across then return end
  local dx, dz = Shadow.SUN_DX, Shadow.SUN_DZ
  local n = sqrt(dx * dx + 1 + dz * dz)
  local l = { dx / n, -1 / n, dz / n }
  local len = sqrt(l[3] * l[3] + l[1] * l[1])
  across = len < 1e-4 and { 1, 0, 0 } or { l[3] / len, 0, -l[1] / len }
  up = { l[2] * across[3] - l[3] * across[2], l[3] * across[1] - l[1] * across[3], l[1] * across[2] - l[2] * across[1] }
  if up[2] < 0 then up = { -up[1], -up[2], -up[3] } end
end

function Shadow.turnCard(c, foot, lean)
  axes()
  local w = { c[2][1] - c[1][1], c[2][2] - c[1][2], c[2][3] - c[1][3] }
  local h = { c[1][1] - c[4][1], c[1][2] - c[4][2], c[1][3] - c[4][3] }
  local wl = sqrt(w[1] * w[1] + w[2] * w[2] + w[3] * w[3])
  local hl = sqrt(h[1] * h[1] + h[2] * h[2] + h[3] * h[3])
  if wl < 1e-4 or hl < 1e-4 then return nil end
  local side = (across[1] * w[1] + across[3] * w[3] < 0) and -1 or 1
  local out = {}
  for j = 1, 4 do
    local d = { c[j][1] - foot[1], c[j][2] - foot[2], c[j][3] - foot[3] }
    local a = (d[1] * w[1] + d[2] * w[2] + d[3] * w[3]) / wl * side
    local b = (d[1] * h[1] + d[2] * h[2] + d[3] * h[3]) / hl
    local x = foot[1] + across[1] * a + up[1] * b
    local y = foot[2] + across[2] * a + up[2] * b
    local z = foot[3] - 0.4 + across[3] * a + up[3] * b
    z = z - (lean or 0) * (y - foot[2])
    out[j] = { x, y, z, c[j][4], c[j][5] }
  end
  return out
end

-- ------------------------------------------------------- the shadow map --

local CAST = [[
varying float vDepth;
#ifdef VERTEX
uniform mat4 sunClip;
uniform mat4 model;
uniform float lean;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 w = model * vertex_position;
  w.z += lean * w.y;
  vec4 c = sunClip * w;
  vDepth = c.z;
  return vec4(c.x, c.y, c.z * 2.0 - 1.0, 1.0);
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  if (Texel(tex, uv).a < 0.5) discard;
  float d = clamp(vDepth, 0.0, 1.0) * 255.0;
  float hi = floor(d);
  return vec4(hi / 255.0, d - hi, 0.0, 1.0);
}
#endif
]]

local castShader, canvas
local kept = {}
Shadow.redrawn, Shadow.frames = 0, 0

local function getCast()
  if castShader == nil then
    local ok, made = pcall(love.graphics.newShader, CAST)
    castShader = ok and made or false
    if not ok then V.log("shadow map shader failed: %s", tostring(made)) end
  end
  return castShader or nil
end

local function getCanvas()
  if canvas == nil then
    local ok, made = pcall(love.graphics.newCanvas, Shadow.DIM, Shadow.DIM, { dpiscale = 1 })
    canvas = ok and made or false
    if canvas then canvas:setFilter("nearest", "nearest") canvas:setWrap("clamp", "clamp")
    else V.log("shadow map canvas failed: %s", tostring(made)) end
  end
  return canvas or nil
end

function Shadow.free()
  if canvas == nil then return end
  if canvas then pcall(canvas.release, canvas) end
  canvas, kept = nil, {}
end

local function dot(a, x, y, z) return a[1] * x + a[2] * y + a[3] * z end

-- ShadowMapFit: the middle camera's corner rays to the ground a little below
-- and above the target, across the sun; the halves grow at once and shrink
-- by whole tiles past two; the window slides to keep the near side in
local halfU, halfV = HALF_MAX, HALF_MAX
local function fit(cam, aspect, fovY, U, Vv, lean)
  local ex, ey, ez = cam.ex, cam.ey, cam.ez
  local tx, ty, tz = cam.tx + (cam.panX or 0), cam.ground, cam.tz + (cam.panZ or 0)
  local f = { tx - ex, ty - ey, tz - ez }
  local length = sqrt(f[1] * f[1] + f[2] * f[2] + f[3] * f[3])
  local tSunZ = tz + lean * ty
  if length < 1e-3 then
    halfU, halfV = HALF_MAX, HALF_MAX
    return dot(U, tx, ty, tSunZ), dot(Vv, tx, ty, tSunZ), { 0, 0 }
  end
  for i = 1, 3 do f[i] = f[i] / length end
  local r = { -f[3], 0, f[1] }
  local rl = sqrt(r[1] * r[1] + r[3] * r[3])
  if rl < 1e-3 then r, rl = { 1, 0, 0 }, 1 end
  r[1], r[3] = r[1] / rl, r[3] / rl
  local u = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
  local tanY = math.tan(fovY / 2)
  local tanX = tanY * aspect
  local minU, maxU, minV, maxV = 1e9, -1e9, 1e9, -1e9
  local nearMin, nearMax = { 1e9, 1e9 }, { -1e9, -1e9 }
  for corner = 0, 3 do
    local sx, sy = (corner % 2 == 1) and 1 or -1, (corner >= 2) and 1 or -1
    local d = {}
    for i = 1, 3 do d[i] = f[i] + sx * tanX * r[i] + sy * tanY * u[i] end
    for k = 0, 1 do
      local y = ty + (k == 1 and FIT_ABOVE or -FIT_BELOW)
      local s = FIT_REACH
      if d[2] < -1e-4 and y < ey then s = min(FIT_REACH, (y - ey) / d[2]) end
      local px, py, pz = ex + d[1] * s, ey + d[2] * s, ez + d[3] * s
      pz = pz + lean * py
      local pu, pv = dot(U, px, py, pz), dot(Vv, px, py, pz)
      minU, maxU, minV, maxV = min(minU, pu), max(maxU, pu), min(minV, pv), max(maxV, pv)
      -- the screen's bottom edge (the camera's own down): the near side
      if sy < 0 then
        nearMin[1], nearMax[1] = min(nearMin[1], pu), max(nearMax[1], pu)
        nearMin[2], nearMax[2] = min(nearMin[2], pv), max(nearMax[2], pv)
      end
    end
  end
  local tu, tv = dot(U, tx, ty, tSunZ), dot(Vv, tx, ty, tSunZ)
  nearMin[1], nearMax[1] = min(nearMin[1], tu), max(nearMax[1], tu)
  nearMin[2], nearMax[2] = min(nearMin[2], tv), max(nearMax[2], tv)
  local centre = { (minU + maxU) * 0.5, (minV + maxV) * 0.5 }
  local halves = { (maxU - minU) * 0.5 + FIT_MARGIN, (maxV - minV) * 0.5 + FIT_MARGIN }
  for a = 1, 2 do
    local need = math.ceil(halves[a])
    need = max(HALF_MIN, min(HALF_MAX, need))
    local cur = a == 1 and halfU or halfV
    if need > cur or need < cur - 2 then
      if a == 1 then halfU = need else halfV = need end
    end
  end
  for a = 1, 2 do
    local half = (a == 1 and halfU or halfV) - FIT_MARGIN
    local lo, hi = nearMax[a] - half, nearMin[a] + half
    if lo > hi then centre[a] = (nearMin[a] + nearMax[a]) * 0.5
    elseif centre[a] < lo then centre[a] = lo
    elseif centre[a] > hi then centre[a] = hi end
  end
  return centre[1], centre[2], { halves[1] * 2, halves[2] * 2 }
end

-- ShadowMapRender. `draws` = list of { inst, ox, oy, dy, dz } (Render's);
-- `casterKey` a string that changes whenever what casts changes. Returns the
-- receive record { mtx (row-major 4x4, sun world -> u, v, depth), lean, k =
-- {ambient, bias, dim} } or nil (nothing to shade with).
function Shadow.render(cam, aspect, fovY, lean, draws, casterKey, treeImage, translate, strength)
  Shadow.frames = Shadow.frames + 1
  if strength <= 0 then return nil end
  local sh, map = getCast(), getCanvas()
  if not (sh and map) then return nil end
  local dx, dz = Shadow.SUN_DX, Shadow.SUN_DZ
  local n, hh = sqrt(dx * dx + 1 + dz * dz), sqrt(dx * dx + dz * dz)
  local D = { dx / n, -1 / n, dz / n }
  local U = { -dz / hh, 0, dx / hh }
  local Vv = { D[2] * U[3] - D[3] * U[2], D[3] * U[1] - D[1] * U[3], D[1] * U[2] - D[2] * U[1] }
  local wu, wv, wanted = fit(cam, aspect, fovY, U, Vv, lean)
  local texelU, texelV = 2 * halfU / Shadow.DIM, 2 * halfV / Shadow.DIM
  local slope = max(hh, 1)
  if 1 / hh > slope then slope = 1 / hh end
  slope = min(slope, 2)
  local bias = slope * max(texelU, texelV) * 1.05 + 0.02
  local tU, tV = floor(wu / texelU + 0.5), floor(wv / texelV + 0.5)
  local ty, tz = cam.ground, cam.tz + (cam.panZ or 0)
  local depth = D[1] * (cam.tx + (cam.panX or 0)) + D[2] * ty + D[3] * (tz + lean * ty)
  local roomU = min(KEEP_ACROSS, halfU - 0.5 * wanted[1] - FIT_MARGIN)
  local roomV = min(KEEP_ACROSS, halfV - 0.5 * wanted[2] - FIT_MARGIN)
  local keep = kept.valid and kept.casters == casterKey and os.getenv("E3DS_SHADOW_REDRAW") ~= "1"   -- (A/B: every frame) and kept.halfU == halfU and kept.halfV == halfV
    and kept.lean == lean and math.abs(tU - kept.tU) * texelU <= max(roomU, 0)
    and math.abs(tV - kept.tV) * texelV <= max(roomV, 0) and math.abs(depth - kept.depth) <= KEEP_DEPTH
  if not keep then
    kept = { valid = true, casters = casterKey, halfU = halfU, halfV = halfV, lean = lean,
             tU = tU, tV = tV, depth = depth }
  end
  local cu, cv, cd = kept.tU * texelU, kept.tV * texelV, kept.depth
  -- clip x, y = across / half; z = depth along the sun, 0..1 (0.5 = the target's)
  local clip = { U[1] / halfU, U[2] / halfU, U[3] / halfU, -cu / halfU,
                 Vv[1] / halfV, Vv[2] / halfV, Vv[3] / halfV, -cv / halfV,
                 D[1] / DEPTH, D[2] / DEPTH, D[3] / DEPTH, -cd / DEPTH + 0.5,
                 0, 0, 0, 1 }
  local mtx = { clip[1] * 0.5, clip[2] * 0.5, clip[3] * 0.5, clip[4] * 0.5 + 0.5,
                clip[5] * 0.5, clip[6] * 0.5, clip[7] * 0.5, clip[8] * 0.5 + 0.5,
                clip[9], clip[10], clip[11], clip[12],
                0, 0, 0, 1 }
  if not keep then
    Shadow.redrawn = Shadow.redrawn + 1
    love.graphics.push("all")
    love.graphics.origin()
    love.graphics.setCanvas({ map, depth = true })
    love.graphics.clear(1, 1, 0, 1, true, 1)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setMeshCullMode("none")
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setShader(sh)
    sh:send("sunClip", "row", clip)
    sh:send("lean", lean)
    for _, e in ipairs(draws) do
      local inst = e.inst
      sh:send("model", "row", translate(e.ox, e.dy or 0, e.oy + (e.dz or 0)))
      local atlasCanvas = inst.atlas and inst.atlas.canvas
      if inst.ground and atlasCanvas then inst.ground:setTexture(atlasCanvas); love.graphics.draw(inst.ground) end
      if inst.patchGround and atlasCanvas then inst.patchGround:setTexture(atlasCanvas); love.graphics.draw(inst.patchGround) end
      if inst.buildings and inst.page then inst.buildings:setTexture(inst.page); love.graphics.draw(inst.buildings) end
      if inst.treeShadow and treeImage then inst.treeShadow:setTexture(treeImage); love.graphics.draw(inst.treeShadow) end
      if inst.patchShadow and treeImage then inst.patchShadow:setTexture(treeImage); love.graphics.draw(inst.patchShadow) end   -- e3ds17: live cells' crowns
    end
    love.graphics.pop()
  end
  return { map = map, mtx = mtx, lean = lean,
           -- ambient A, the depth bias (tiles -> the map's 0..1 depth), texels a side
           k = { Shadow.ambientOf(strength, true), (bias + SAMPLE_BIAS) / DEPTH, Shadow.DIM } }
end

return Shadow
