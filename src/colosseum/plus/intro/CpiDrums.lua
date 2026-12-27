-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro12): THE CHASES' PERCUSSION. A driving drum layer over the beasts' three chase
-- shots (CpiChase 1.4a0 / 1.4b0 / 1.4c0), synthesized here at run time (nothing recorded, nothing from the disc): a kick,
-- a low tom, a clap, a closed hat, a taiko hit and an impact boom, each a few hundred ms of 22 kHz mono built once (one
-- drum a frame during the opening's prewarm, CpiAudio.prewarmStep), then played as clones of one static source.
--   M.pattern(spec)   the cue list for one chase: an eighth-note groove on the tempo grid (hat off-beats, kick on the
--                     beats once the first cut lands, clap on 2 and 4, tom pickups before each cut), a taiko on every
--                     camera cut, an impact on every hit; no groove inside slow-mo windows (one taiko marks the drop);
--                     the groove stops at the brake, a taiko roll builds to the hard cut into the fight
--   M.build(name)     synthesize one drum (true when built); M.buildStep() builds the next missing one
--   M.play(name, g)   play a drum (gain 0..1 times ColosseumAudio.VOLUME; silent when audio is off)
-- Original code. -- cpintro12

local M = {}
M.OFF = false
M.RATE = 22050
-- cpintro14: the layer's level under the ducked song (an offline mixdown of the real chases through the app's own music path:
-- at 1.0 the drums ran 8-9 dB OVER the ducked song and the mix clipped on impacts; 0.28 (-11 dB) puts the groove ~3 dB under
-- the song, taiko/impact accents level with it, no clipping)
M.MIX = 0.28
M.NAMES = { "kick", "tom", "clap", "hat", "taiko", "impact" }
M.data = {} -- name -> SoundData
M.src = {}  -- name -> static Source
M.stats = { built = 0, played = 0, ms = 0 }

local sin, exp, pi, min, max, floor = math.sin, math.exp, math.pi, math.min, math.max, math.floor

-- a deterministic noise (the same drums every run; love.math.random would draw from the cinematic's own stream)
local seed = 22695477
local function noise() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 1073741824 - 1 end

-- each drum: length (s) and a sample function of t (s) -> -1..1 (state kept in upvalues per build)
local function kick(t) return sin(2 * pi * (45 * t + 95 * (1 - exp(-t * 28)) / 28)) * exp(-t * 9) * (t < 0.004 and t / 0.004 or 1) end -- (pitch 140 -> 45 Hz)
local function tom(t) return (0.85 * sin(2 * pi * (88 * t + 70 * (1 - exp(-t * 14)) / 14)) + 0.25 * noise() * exp(-t * 40)) * exp(-t * 8) end
local function taiko(t) return (0.9 * sin(2 * pi * (62 * t + 60 * (1 - exp(-t * 10)) / 10)) + 0.35 * sin(2 * pi * 131 * t) * exp(-t * 14) + 0.5 * noise() * exp(-t * 55)) * exp(-t * 4.5) end
local function impact(t) return (0.8 * sin(2 * pi * (32 * t + 40 * (1 - exp(-t * 5)) / 5)) * exp(-t * 2.4) + 0.6 * noise() * exp(-t * 7)) * (t < 0.01 and t / 0.01 or 1) end
local DRUM = {
  kick = { len = 0.32, f = kick, gain = 0.95 },
  tom = { len = 0.36, f = tom, gain = 0.8 },
  clap = { len = 0.2, gain = 0.55, make = function() -- noise bursts (three quick ones then a tail), a little low-cut
    local prev = 0
    return function(t)
      local n = noise()
      local hp = n - prev; prev = n
      local env = 0
      for k = 0, 2 do local u = t - k * 0.011; if u >= 0 and u < 0.011 then env = max(env, 1 - u / 0.011) end end
      env = max(env, exp(-max(0, t - 0.033) * 26) * (t >= 0.033 and 1 or 0))
      return hp * 0.6 * env
    end
  end },
  hat = { len = 0.06, gain = 0.32, make = function() -- high-passed noise, very short
    local p1, p2 = 0, 0
    return function(t) local n = noise(); local hp = n - 2 * p1 + p2; p2, p1 = p1, n; return hp * 0.3 * exp(-t * 70) end
  end },
  taiko = { len = 0.7, f = taiko, gain = 1.0 },
  impact = { len = 1.5, f = impact, gain = 1.0 },
}
M.DRUM = DRUM

-- the samples as a plain table (tests: no LOVE needed)
function M.samples(name)
  local d = DRUM[name]
  if not d then return nil end
  local f = d.f or d.make()
  local n = floor(d.len * M.RATE)
  local out = {}
  local fade = floor(0.006 * M.RATE) -- (a short fade-out: no click at the end)
  for i = 0, n - 1 do
    local v = f(i / M.RATE) * d.gain
    if i > n - fade then v = v * (n - i) / fade end
    out[i + 1] = max(-1, min(1, v))
  end
  return out
end

function M.build(name)
  if M.data[name] then return true end
  if not (love and love.sound and love.sound.newSoundData) then return false end
  local t0 = love.timer and love.timer.getTime() or os.clock()
  local s = M.samples(name)
  if not s then return false end
  local ok = pcall(function()
    local sd = love.sound.newSoundData(#s, M.RATE, 16, 1)
    for i = 1, #s do sd:setSample(i - 1, s[i]) end
    M.data[name] = sd
    if love.audio and love.audio.newSource then M.src[name] = love.audio.newSource(sd, "static") end
  end)
  M.stats.built = M.stats.built + (ok and 1 or 0)
  M.stats.ms = M.stats.ms + ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return ok
end

-- builds the next missing drum; true when all are built (or there is nothing to build with)
function M.buildStep()
  if M.OFF then return true end
  for _, nm in ipairs(M.NAMES) do
    if not M.data[nm] then
      if not M.build(nm) then M.data[nm] = M.data[nm] or false end
      return false
    end
  end
  return true
end

function M.play(name, gain)
  if M.OFF or not DRUM[name] then return false end
  if M.data[name] == nil then M.build(name) end
  local src = M.src[name]
  if not src then return false end
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  if okA and A and A.ENABLED == false then return false end
  local vol = ((okA and A and A.VOLUME) or 1) * max(0, min(1, gain or 1)) * (M.MIX or 1) -- cpintro14: * MIX
  local ok = pcall(function() local c = src:clone(); c:setVolume(vol); c:play() end)
  if ok then M.stats.played = M.stats.played + 1 end
  return ok
end

-- ---- the pattern --------------------------------------------------------------------------------------------------------------
-- spec = { dur, bpm, cuts = { t... }, hits = { t... }, slow = { { a, b }... }, brake = t, start = t (groove start) }
local function inSlow(spec, t) for _, w in ipairs(spec.slow or {}) do if t >= w[1] - 0.02 and t < w[2] then return true end end; return false end
local function near(list, t, d) for _, x in ipairs(list or {}) do if math.abs(x - t) < d then return true end end; return false end
function M.pattern(spec)
  local cues = {}
  local function add(t, drum, g) if t >= 0 and t < spec.dur - 0.01 then cues[#cues + 1] = { t = t, drum = drum, gain = g } end end
  local beat = 60 / (spec.bpm or 150)
  local e8 = beat / 2
  local firstCut = (spec.cuts and spec.cuts[1]) or 2
  local stop = spec.brake or spec.dur
  local t0 = spec.start or 0.3
  local i = 0
  while true do
    local t = t0 + i * e8
    if t >= stop then break end
    if not inSlow(spec, t) and not near(spec.hits, t, 0.06) then
      local onBeat = i % 2 == 0
      local bar = floor(i / 2) % 4 -- beat in the bar
      local build = min(1, (t - t0) / max(0.1, firstCut - t0)) -- the opening bars come up
      if onBeat then
        if t >= firstCut - 0.01 or bar == 0 then add(t, "kick", 0.55 * (0.5 + 0.5 * build)) end
        if (bar == 1 or bar == 3) and t >= firstCut - 0.01 then add(t, "clap", 0.45) end
      else
        add(t, "hat", 0.28 + 0.12 * build)
      end
      -- tom pickups: the two eighths before each cut
      for _, c in ipairs(spec.cuts or {}) do
        if t > c - 2 * e8 - 0.01 and t < c - 0.01 then add(t, "tom", 0.5) end
      end
    end
    i = i + 1
  end
  for _, c in ipairs(spec.cuts or {}) do if not inSlow(spec, c) then add(c, "taiko", 0.6) end end
  for _, w in ipairs(spec.slow or {}) do add(w[1], "taiko", 0.75) end -- (the slow-mo drop)
  for _, h in ipairs(spec.hits or {}) do add(h, "impact", 0.55) end
  -- the brake: a taiko roll building to the hard cut into the fight
  local n = 6
  for k = 0, n - 1 do add(stop + 0.1 + k * (spec.dur - 0.25 - stop - 0.1) / (n - 1), "taiko", 0.3 + 0.5 * k / (n - 1)) end
  table.sort(cues, function(a, b) return a.t < b.t end)
  return cues
end

return M
