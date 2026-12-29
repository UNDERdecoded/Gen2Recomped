-- FireRed's transient field-rain script, scoped to the Adventure Red ROM.
-- The art, emitter cadence, sprite callback and fade task are extracted from
-- the patched ROM; this is intentionally separate from Rain Dance and from
-- the persistent overworld weather renderer.

local Rain = {}

local HOLDS = { 2, 2, 2, 6, 2, 2, 2 }
local FADE_SHADER = [[
extern number coefficient;
vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screen) {
  vec4 pixel = Texel(texture, uv) * color;
  vec3 nativeRGB = floor(pixel.rgb * 31.0 + 0.5);
  pixel.rgb = floor(nativeRGB * (16.0 - coefficient) / 16.0) / 31.0;
  return pixel;
}
]]
local fadeShader
local artCache = {}

local function contentRecord(battle)
  local manifest = battle and battle.data and battle.data.adventureRedContent
  if not manifest then return nil end
  local okContent, Content = pcall(require, "src.import.AdventureRedContent")
  if not okContent then return nil end
  local okRecord, record = pcall(Content.resolve, manifest,
                                 "battle_effects", "weather.rain")
  return okRecord and record or nil
end

local function nativeMapRain(battle)
  if require("src.core.GameVersion").get() ~= "adventure_red" then return false end
  return require("src.battle.Weather").nativeVisualWeather(battle) == "RAIN"
end

function Rain.new(battle)
  local generator = love.math.newRandomGenerator and love.math.newRandomGenerator()
  local seed = ((battle.frame or 0) % 2147483646) + 1
  local function randomWord()
    if generator then return generator:random(0,65535) end
    -- Headless fallback is private to presentation, never combat randomness.
    seed = (seed * 48271) % 2147483647
    return seed % 65536
  end
  return setmetatable({ battle = battle, age = 0, active = false,
                        emitted = 0, drops = {}, fade = 0,
                        randomWord = randomWord,
                        reverseFadeStarted = false }, { __index = Rain })
end

function Rain.beginBattle(battle)
  if not nativeMapRain(battle) then return false end
  if not battle.nativeRain or not battle.nativeRain.active then
    battle.nativeRain = Rain.new(battle)
  end
  if not battle.nativeRain.active then
    battle.nativeRain.active = true
    local record = contentRecord(battle)
    local source = record and require("src.core.Sound")
      .playId(battle.data, record.sound_effect)
    -- PlaySEWithPan's extracted pan is in the cartridge's -64..63 scale;
    -- LÖVE's positional panner maps -1 to the full left channel.
    if source and source.setPosition then
      local pan = math.max(-64, math.min(63, tonumber(record.sound_pan) or 0))
      pcall(source.setPosition, source, pan / 64, 0, 0)
    end
  end
  return true
end

function Rain:begin()
  if not nativeMapRain(self.battle) then return false end
  local wasActive = self.active
  self.active = true
  self.battle.nativeRain = self
  if not wasActive then
    local record = contentRecord(self.battle)
    local source = record and require("src.core.Sound")
      .playId(self.battle.data, record.sound_effect)
    if source and source.setPosition then
      local pan = math.max(-64, math.min(63, tonumber(record.sound_pan) or 0))
      pcall(source.setPosition, source, pan / 64, 0, 0)
    end
  end
  return true
end

function Rain.updateBattle(battle)
  if battle and battle.nativeRain then battle.nativeRain:update() end
end

function Rain.withFade(battle, draw)
  local effect = battle and battle.nativeRain
  if not effect or not effect.active or effect.fade <= 0 then return draw() end
  local g = love.graphics
  if type(g.newShader) ~= "function" or type(g.setShader) ~= "function" then
    return draw()
  end
  if not fadeShader then
    local ok, value = pcall(g.newShader, FADE_SHADER)
    if ok then fadeShader = value end
  end
  if not fadeShader then return draw() end
  local prior = g.getShader and g.getShader() or nil
  local priorCoefficient
  if fadeShader.send then
    pcall(fadeShader.send, fadeShader, "coefficient", effect.fade)
  end
  g.setShader(fadeShader)
  local ok, result = pcall(draw)
  g.setShader(prior)
  if not ok then error(result) end
  return result
end

function Rain:isActive()
  return self.active
end

-- Native visual-task barriers exclude ordinary emitter-created sprites.
-- The reverse-fade task completes independently of the remaining drop tail.
function Rain:isScriptActive()
  return self.active and (not self.reverseFadeStarted or self.fade > 0)
end

local function makeDrop(self)
  self.drops[#self.drops + 1] = {
    x = self.randomWord() % 240, y = self.randomWord() % 80, born = self.age,
    frame = 1,
  }
  self.emitted = self.emitted + 1
end

function Rain:update()
  if not self.active then return end
  self.age = self.age + 1

  -- The native script waits for the 0->4 fade task before creating its two
  -- 60-invocation emitters. The next task pass is their local tick one.
  local emitterTick = self.age - 13
  if emitterTick >= 1 and emitterTick <= 58 and emitterTick % 3 == 1 then
    makeDrop(self)
    makeDrop(self)
  end

  -- The first fade task overlaps the emitters. The reverse task starts only
  -- after their completion barrier and the script's 50-tick delay (tick 60).
  if self.age <= 12 and self.age % 3 == 0 then
    self.fade = math.min(4, self.fade + 1)
  elseif self.age >= 73 then
    if not self.reverseFadeStarted then
      self.reverseFadeStarted = true
      self.reverseFadeTicks = 0
    else
      self.reverseFadeTicks = self.reverseFadeTicks + 1
      if self.reverseFadeTicks % 3 == 0 then
        self.fade = math.max(0, self.fade - 1)
      end
    end
  end

  local kept = {}
  for _, drop in ipairs(self.drops) do
    local elapsed = self.age - drop.born
    if elapsed < 20 then
      -- Initializer installs its step callback one invocation after spawn.
      local steps = math.min(13, math.max(0, elapsed - 1))
      drop.x = drop.initialX or drop.x
      drop.y = drop.initialY or drop.y
      if not drop.initialX then drop.initialX, drop.initialY = drop.x, drop.y end
      drop.x = drop.initialX + steps
      drop.y = drop.initialY + steps * 4

      local animTick = math.max(1, elapsed)
      local consumed, frame = 0, 1
      for i, hold in ipairs(HOLDS) do
        consumed = consumed + hold
        if animTick <= consumed then frame = i break end
        frame = i
      end
      drop.frame = frame
      kept[#kept + 1] = drop
    end
  end
  self.drops = kept
  if self.age >= 72 and #self.drops == 0 then self.active = false end
end

local function nativeArt(battle)
  local record = contentRecord(battle)
  local path = record and record.image
  if not path or path == "" then return nil end
  local cached = artCache[path]
  if cached then return cached.image, cached.quads end
  local ok, Assets = pcall(require, "src.render.Assets")
  if not ok or not Assets then return nil end
  local loaded, image = pcall(Assets.image, path)
  if not loaded or not image then return nil end
  local quads = {}
  local iw, ih = image:getDimensions()
  for i = 0, 6 do
    quads[i + 1] = love.graphics.newQuad(i * 16, 0, 16, 32, iw, ih)
  end
  artCache[path] = { image = image, quads = quads }
  return image, quads
end

function Rain.draw(battle)
  local effect = battle and battle.nativeRain
  if not effect or not effect.active or #effect.drops == 0 then return end
  local image, quads = nativeArt(battle)
  if not image then return end
  local g = love.graphics
  local offset = require("src.battle.Gen3Battle").fieldOffset(battle)
  local width = require("src.battle.Gen3Battle").width(battle)
  g.setColor(1, 1, 1, 1)
  for _, drop in ipairs(effect.drops) do
    local x = drop.x - 8 + offset
    -- Keep native positions within the centered 240x160 hardware field.
    local elapsed = effect.age - drop.born
    if elapsed >= 1 and elapsed < 20 and x + 16 >= 0 and x < width then
      g.draw(image, quads[drop.frame], x, drop.y - 16)
    end
  end
  g.setColor(1, 1, 1, 1)
end

function Rain.snapshot(effect)
  local drops = {}
  for i, drop in ipairs(effect.drops) do
    drops[i] = { x = drop.x, y = drop.y, frame = drop.frame,
                 born = drop.born }
  end
  return { age = effect.age, emitted = effect.emitted, dropCount = #drops,
           drops = drops, fade = effect.fade,
           reverseFadeStarted = effect.reverseFadeStarted,
           active = effect.active }
end

function Rain:state()
  return Rain.snapshot(self)
end

return Rain
