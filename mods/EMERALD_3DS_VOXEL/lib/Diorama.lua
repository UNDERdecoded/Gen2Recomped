-- e3ds20: Emerald 3DS's picture post-pass over the voxel world (3ds_video.c,
-- video/voxel.inc), one full-screen pass on LOVE:
--
--   * the HD-2D tilt-shift ("3D BLUR", settings.txt voxel_blur 0..100, full by
--     default on every console): the top 100 and bottom 56 of the picture's
--     240 rows blurred, most at the screen's edge and none at the focus band
--     round the player.  Each band is two taps, each the average of the 2x2
--     pixels half a pixel off one way (+0.5,+0.5) or the other (-0.5,-0.5),
--     laid over the picture at 0.67 / 0.50 (top) and 0.60 / 0.45 (bottom) x
--     the strength x the band's ramp (VoxelDiorama / CtrVoxel_DioramaFused).
--     A pixel of the 400x240 picture is h/240 of ours.
--   * the bloom (VoxelBloomPrepare / Compose): the picture at a quarter of its
--     size (100x60 there, 60 rows here), keeping only (colour - 0.85) x 4,
--     stretched back with the linear filter and added at the light's bloom
--     (BaseLightFor: a clear day 0.07, SUN 0.10, RAIN 0.08 + 0.30 a bolt,
--     SAND / ASH / FOG towards 0.16 / 0.10 / 0.18, SNOW and SHADE 0.12, a cave
--     0.08 (none in its fog), indoors none; x the hour's with DAY/NIGHT, to at
--     most 0.6).  No option upstream: always on.
--   * the swoop's softening (SwoopBlur, lib/Swoop.lua): four taps round each
--     pixel at `blur` (0..1), four wider ones past 1.
-- Both of the first two go with the swoop's neutral light (DioramaAmount).
-- A/B switches: E3DS_BLUR20=<0..100> pins the blur, E3DS_BLOOM20=0 drops the bloom.
local V = ...

local Diorama = {}
local max, min, floor = math.max, math.min, math.floor

Diorama.KEY = "voxelblur"                -- the mod option: "0" | "10" .. "100"
Diorama.DEFAULT = "100"                  -- sBlur = COUNT(sBlurs) - 1 (3ds_settings.c), New and Old 3DS alike
Diorama.TOP, Diorama.BOTTOM, Diorama.ROWS = 100, 56, 240   -- DIORAMA_TOP / _BOTTOM, CTR_GAME_HEIGHT
Diorama.BLOOM_THRESHOLD = 0.85
Diorama.BLOOM_ROWS = 60                  -- BLOOM_H = CTR_GAME_HEIGHT / 4

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end

-- the 3D BLUR strength, 0..1 (CtrSettings_VoxelBlurStrength / 100)
function Diorama.strength()
  local env = tonumber(os.getenv("E3DS_BLUR20") or "")
  local pct = env
  if not pct then
    local options = V.mod and V.mod.options
    local value = options and options.get and options:get(Diorama.KEY)
    pct = tonumber(value or Diorama.DEFAULT) or 100
  end
  return clamp(pct, 0, 100) / 100
end

function Diorama.bloomOn() return os.getenv("E3DS_BLOOM20") ~= "0" end

-- LightFor's bloom: `wst` Weather3D's state (class, amount, fog, bolt) or nil,
-- `light` the hour's (lib/Night.lua, nil with DAY/NIGHT off), `caveFog` 0..1
function Diorama.bloomOf(outdoor, under, wst, light, caveFog)
  local b
  if under then
    b = 0.08 * (1 - clamp(caveFog or 0, 0, 1))                       -- VOXEL_CAVE_BLOOM; FogLight(cave) 0
  elseif not outdoor then
    return 0                                                         -- indoors: none
  else
    b = 0.07                                                         -- BaseLightFor's clear day
    local c = wst and wst.class or "clear"
    local amount = wst and wst.amount or 0
    if c == "sun" then b = 0.10
    elseif c == "rain" then b = 0.08 + 0.30 * (wst.bolt or 0)
    elseif c == "sand" then b = 0.07 + (0.16 - 0.07) * amount
    elseif c == "ash" then b = 0.07 + (0.10 - 0.07) * amount
    elseif c == "fog" then b = 0.07 + (0.18 - 0.07) * clamp(wst.fog or 0, 0, 1)
    elseif c == "particles" or c == "shade" then b = 0.12 end
  end
  if light and light.bloom then
    b = clamp(b * light.bloom, 0, max(0.6, b))
  end
  return b
end

-- ── shaders ──────────────────────────────────────────────────────────────
local POST = [[
extern vec2 L;           // one pixel of the 400x240 picture, in uv
extern float dio;        // the tilt-shift's strength
extern float topEnd;     // the top band's inner edge, uv y
extern float botStart;   // the bottom band's inner edge, uv y
extern float sblur;      // the swoop's softening
extern float bloomK;     // the bloom's strength
extern Image bloomTex;
vec3 tap(Image tex, vec2 uv, vec2 d) { return Texel(tex, uv + L * d).rgb; }
vec4 effect(vec4 col, Image tex, vec2 uv, vec2 sc) {
  vec3 base = Texel(tex, uv).rgb;
  vec3 c = base;
  if (dio > 0.0) {
    float g = 0.0;
    vec2 w = vec2(0.0);
    if (uv.y < topEnd) { g = 1.0 - uv.y / topEnd; w = vec2(0.67, 0.50); }
    else if (uv.y > botStart) { g = (uv.y - botStart) / (1.0 - botStart); w = vec2(0.60, 0.45); }
    if (g > 0.0) {
      vec3 a = (base + tap(tex, uv, vec2(1.0, 0.0)) + tap(tex, uv, vec2(0.0, 1.0)) + tap(tex, uv, vec2(1.0, 1.0))) * 0.25;
      vec3 b = (base + tap(tex, uv, vec2(-1.0, 0.0)) + tap(tex, uv, vec2(0.0, -1.0)) + tap(tex, uv, vec2(-1.0, -1.0))) * 0.25;
      c = mix(c, a, w.x * dio * g);
      c = mix(c, b, w.y * dio * g);
    }
  }
  if (sblur > 0.0) {
    float s = min(sblur, 1.0);
    float wide = max(sblur - 1.0, 0.0);
    c = mix(c, tap(tex, uv, vec2(0.5, 0.5)), 0.55 * s);
    c = mix(c, tap(tex, uv, vec2(-0.5, -0.5)), 0.45 * s);
    c = mix(c, tap(tex, uv, vec2(1.5, -0.5)), 0.35 * s);
    c = mix(c, tap(tex, uv, vec2(-1.5, 0.5)), 0.30 * s);
    if (wide > 0.0) {
      c = mix(c, tap(tex, uv, vec2(2.5, 1.5)), 0.35 * wide);
      c = mix(c, tap(tex, uv, vec2(-2.5, -1.5)), 0.35 * wide);
      c = mix(c, tap(tex, uv, vec2(1.5, -2.5)), 0.30 * wide);
      c = mix(c, tap(tex, uv, vec2(-1.5, 2.5)), 0.30 * wide);
    }
  }
  if (bloomK > 0.0) c += Texel(bloomTex, uv).rgb * bloomK;
  return vec4(c, col.a);
}
]]

-- the bloom's quarter picture: each of its pixels the mean of 16 taps over
-- the source pixels it stands for, each (colour - threshold) x 4
local PREP = [[
extern vec2 F;           // one bloom pixel's footprint, in source uv
extern float thr;
vec4 effect(vec4 col, Image tex, vec2 uv, vec2 sc) {
  vec3 s = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j < 4; j++) {
      vec2 o = (vec2(float(i), float(j)) - 1.5) * 0.25 * F;
      s += max(Texel(tex, uv + o).rgb - vec3(thr), vec3(0.0));
    }
  }
  return vec4(s * 0.25, 1.0);
}
]]

local post, prep, failed
local targets = {}
local blackTex

local function shaders()
  if failed then return nil end
  if not post then
    local okA, a = pcall(love.graphics.newShader, POST)
    local okB, b = pcall(love.graphics.newShader, PREP)
    if not (okA and okB) then
      failed = true
      V.log("diorama shaders failed: %s", tostring(okA and b or a))
      return nil
    end
    post, prep = a, b
  end
  return post, prep
end
Diorama.shaders = shaders

local function canvas(slot, w, h, filter)
  local c = targets[slot]
  if c and c.w == w and c.h == h then return c.canvas end
  if c then pcall(c.canvas.release, c.canvas) end
  local ok, made = pcall(love.graphics.newCanvas, w, h, { dpiscale = 1 })
  if not ok then targets[slot] = nil return nil end
  made:setFilter(filter or "linear", filter or "linear")
  targets[slot] = { w = w, h = h, canvas = made }
  return made
end

function Diorama.release()
  for _, c in pairs(targets) do pcall(c.canvas.release, c.canvas) end
  targets = {}
end

local function black()
  if not blackTex then
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 0, 0, 0, 1)
    blackTex = love.graphics.newImage(d)
  end
  return blackTex
end

-- send the post shader's constants for a w x h picture
local function sendPost(sh, w, h, dio, sblur, bloomK, bloomTex)
  local unit = h / Diorama.ROWS                                      -- our pixels a 400x240 pixel
  sh:send("L", { unit / w, unit / h })
  sh:send("dio", dio)
  sh:send("topEnd", Diorama.TOP / Diorama.ROWS)
  sh:send("botStart", 1 - Diorama.BOTTOM / Diorama.ROWS)
  sh:send("sblur", sblur)
  sh:send("bloomK", bloomK)
  sh:send("bloomTex", bloomTex or black())
end

Diorama.last = { dio = 0, bloom = 0, blur = 0, ms = 0 }

-- The voxel picture `src` (a canvas, framebuffer pixels) with the tilt-shift
-- at `dio`, the bloom at `bloom` and the swoop's softening at `blur`; the
-- picture itself when all three are off (no pass, no cost).  `slot` keeps
-- the field's target apart from the swoop's composite.
function Diorama.apply(src, dio, bloom, blur, slot)
  dio, bloom, blur = dio or 0, bloom or 0, blur or 0
  if dio <= 0.005 then dio = 0 end
  if bloom <= 0.005 then bloom = 0 end
  if blur <= 0.005 then blur = 0 end
  Diorama.last.dio, Diorama.last.bloom, Diorama.last.blur = dio, bloom, blur
  if dio == 0 and bloom == 0 and blur == 0 then return src end
  local sh, pr = shaders()
  if not sh then return src end
  local t0 = love.timer.getTime()
  local w, h = src:getDimensions()
  local out = canvas((slot or "field") .. ":out", w, h)
  if not out then return src end
  local oldMin, oldMag = src:getFilter()
  love.graphics.push("all")
  love.graphics.origin()
  src:setFilter("linear", "linear")
  local bloomTex = nil
  if bloom > 0 then
    local bh = Diorama.BLOOM_ROWS
    local bw = max(1, floor(bh * w / h + 0.5))
    bloomTex = canvas((slot or "field") .. ":bloom", bw, bh)
    if bloomTex then
      love.graphics.setCanvas(bloomTex)
      love.graphics.setShader(pr)
      pr:send("F", { 1 / bw, 1 / bh })
      pr:send("thr", Diorama.BLOOM_THRESHOLD)
      love.graphics.setBlendMode("replace")
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(src, 0, 0, 0, bw / w, bh / h)
    else
      bloom = 0
    end
  end
  love.graphics.setCanvas(out)
  love.graphics.setShader(sh)
  sendPost(sh, w, h, dio, blur, bloom, bloomTex)
  love.graphics.setBlendMode("replace")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(src, 0, 0)
  love.graphics.pop()
  src:setFilter(oldMin, oldMag)
  Diorama.last.ms = (love.timer.getTime() - t0) * 1000
  return out
end

-- Draws `img` (the 2D field) at x, y, scale sx, sy over whatever is bound,
-- at `alpha`, softened by `blur` in its own pixels (Field2DOver: the 2D
-- field laid over the voxel picture and softened likewise).
function Diorama.drawSoft(img, x, y, sx, sy, alpha, blur)
  local sh = blur > 0.005 and shaders() or nil
  love.graphics.setColor(1, 1, 1, alpha)
  if sh then
    local w, h = img:getDimensions()
    love.graphics.setShader(sh)
    sh:send("L", { 1 / w, 1 / h })
    sh:send("dio", 0)
    sh:send("topEnd", 0)
    sh:send("botStart", 1)
    sh:send("sblur", blur)
    sh:send("bloomK", 0)
    sh:send("bloomTex", black())
    local oldMin, oldMag = img:getFilter()
    img:setFilter("linear", "linear")
    love.graphics.draw(img, x, y, 0, sx, sy)
    img:setFilter(oldMin, oldMag)
    love.graphics.setShader()
  else
    love.graphics.draw(img, x, y, 0, sx, sy)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Diorama
