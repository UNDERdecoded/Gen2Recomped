-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MUSYX RUNTIME'S LAWS (round 16). No love.* here (the music thread
-- uses it). FORMATS.md "Sound: the synth's laws" has the addresses.
--
-- Read from the MusyX runtime linked into start.dol (USA):
--   * the volume table (0x8036984C, 129 floats): a voice's volume 0..1 is
--     looked up (index vol * 127, linear between rows) before it reaches the
--     DSP - the table is (i / 127)^2, so the law is SQUARED. The voice's
--     volume = its macro volume (velocity, scale / envelope / fade commands)
--     x the volume input (below) x the studio volume (1 here), clamped to 1
--     (salCalcVolume 0x8015D7D0, the voice update 0x8014B788).
--   * the pan table (the 4 floats after the DLS volume table, 0x80369C6C):
--     pan p (0..127) -> f = max(0, p - 1) / 63 in 0..2; right = table at f,
--     left = table at 2 - f (linear between rows): centre = 0.7079 each
--     (-3 dB), hard sides 1 / 0.
--   * the volume input (0x80161A9C sets it up, 0x80161134 mixes it): CC 7
--     (14-bit), then x CC 11 in the BIPOLAR form ((a - 0x2000) * (b - 0x2000)
--     >> 13) + 0x2000, clamped 0..0x3FFF; / 16383.
--   * the ADSR from controllers (macro 0x16, 0x801534CC): attack / decay /
--     release = the MIDI-to-time table (0x80368A9C, 128 u32 ms) at the
--     controller's 7-bit value; sustain = the volume table at the sustain
--     controller, kept in half-dB steps (193 - round(-40 log10(x * 1023 /
--     1023)), the byte table at 0x8036944C) - the DSP's DLS-style envelope
--     (mode 2). A pool ADSR table (macro 0x0C, 0x80153274) is mode 0: the
--     times in ms, sustain = value / 0x1000 (x8 for the DSP, 0x7FFF max).
--   * the pitch wheel range: 2 semitones per channel (0x80160ED4 resets it).
--   * the vibrato is a sine (a 4096-step phase, 0x8014B0A8); the pitch sweep
--     (0x1D / 0x1E) ramps the pitch for `times` steps of 16 ms (the counter
--     times << 16 falls by elapsed ms << 12) then snaps back to 0 and runs
--     again (0x8014B198); the macro then waits the command's own time.
--   * time: macro waits / periods in ms are ms << 8 in the runtime; ticks
--     convert through the voice's tempo.
-- RECONSTRUCTED (not read): the envelope SHAPES the DSP plays (mode 0:
-- linear attack / decay / release; mode 2: linear attack, decay / release
-- linear in dB over a 96.5 dB range - the DLS convention the sustain's half-dB
-- steps belong to), the sweep's amount scale (cents per 16 ms step), the
-- reverb (the game's aux effect and its parameters are not read: a small
-- Schroeder reverb stands in, fed by CC 91 through the volume table).

local L = {}

local byte, floor = string.byte, math.floor

-- fallbacks (an older cache without the law): the same shapes, values from
-- the formulas the tables were checked against
L.DEFAULT = {
  vol = nil,                         -- nil -> (i / 127)^2
  pan = { 0, 0.7079, 1, 1 },
  midiTime = nil,                    -- nil -> the round-15 curve
  bendRange = 2,
}

local function be32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

local function f32(s, o)
  local v = be32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 / 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
L.f32 = f32

-- dol bytes -> { vol = {129 floats, [0..128]}, pan = {4 floats}, midiTime = {[0..127] ms}, found = {...} } | nil
-- Found by shape (no addresses): the volume table is the 129-float run that
-- equals (i/127)^2; the DLS table follows it at +0x21C; the pan table
-- follows the DLS table. The MIDI-to-time table is the 128-u32 run that
-- starts 0, rises to > 100000 by row 126 and ends with 0.
function L.read(dol)
  if type(dol) ~= "string" or #dol < 0x1000 then return nil end
  local law = { found = {} }
  local n = #dol
  -- volume table: look for (1/127)^2, (2/127)^2 as floats
  for o = 0, n - 129 * 4, 4 do
    local a = byte(dol, o + 5)
    if a == 0x38 and be32(dol, o) == 0 and math.abs((f32(dol, o + 4) or 0) - 1 / 16129) < 1e-7 then  -- row 1 = (1/127)^2
      local ok = true
      for i = 0, 127 do
        local v = f32(dol, o + 4 * i)
        if not v or math.abs(v - (i / 127) ^ 2) > 1e-5 then ok = false; break end
      end
      if ok then
        local t = {}
        for i = 0, 128 do t[i] = f32(dol, o + 4 * i) end
        law.vol = t
        law.found.vol = o
        -- the DLS table (0, then rising) and the pan table after it
        local d = o + 0x21C
        local d1 = f32(dol, d + 4)
        if f32(dol, d) == 0 and d1 and d1 > 0 and d1 < 1e-3 and f32(dol, d + 128 * 4) == 1 then
          local p = {}
          for i = 1, 4 do p[i] = f32(dol, d + 129 * 4 + 4 * (i - 1)) end
          if p[1] == 0 and p[2] > 0.5 and p[2] < 0.8 and p[3] == 1 then law.pan = p; law.found.pan = d + 129 * 4 end
        end
        break
      end
    end
  end
  -- MIDI-to-time
  for o = 0, n - 128 * 4, 4 do
    if be32(dol, o) == 0 and be32(dol, o + 4) == 10 and be32(dol, o + 8) == 20 then
      local ok, prev = true, 0
      local t = {}
      for i = 0, 126 do
        local v = be32(dol, o + 4 * i)
        if not v or v < prev then ok = false; break end
        t[i] = v; prev = v
      end
      if ok and prev > 100000 and be32(dol, o + 127 * 4) == 0 then
        t[127] = t[126]  -- the last row is 0 in the table; the code clamps below it
        law.midiTime = t
        law.found.midiTime = o
        break
      end
    end
  end
  if not law.vol and not law.midiTime then return nil end
  return law
end

-- ---- run-time helpers (law may be nil) -------------------------------------------------
-- the volume table at x (0..1), linear between rows
function L.volume(law, x)
  if x <= 0 then return 0 end
  if x >= 1 then x = 1 end
  local t = law and law.vol
  if not t then return x * x end
  local f = x * 127
  local i = f - f % 1
  local a = t[i] or 1
  return a + ((t[i + 1] or a) - a) * (f - i)
end

-- pan 0..127 -> left, right gains
function L.pan(law, p)
  local P = law and law.pan or L.DEFAULT.pan
  if p < 0 then p = 0 elseif p > 127 then p = 127 end
  local f = (p - 1) / 63
  if f < 0 then f = 0 elseif f > 2 then f = 2 end
  local function at(x)
    local i = x - x % 1
    local a = P[i + 1]
    if i >= 3 then return a end
    return a + (P[i + 2] - a) * (x - i)
  end
  return at(2 - f), at(f)
end

-- the volume input: CC 7 and CC 11 (7-bit) -> 0..1
function L.inputVolume(cc7, cc11)
  local a = (cc7 or 127) * 128
  local b = (cc11 or 127) * 128
  local m = floor((a - 0x2000) * (b - 0x2000) / 8192)
  if m < -0x2000 then m = -0x2000 elseif m > 0x1FFF then m = 0x1FFF end
  return (m + 0x2000) / 16383
end

-- controller value (7-bit) -> ms (the ADSR-from-controllers times)
function L.ctrlMs(law, v)
  v = v or 0
  if v < 0 then v = 0 elseif v > 127 then v = 127 end
  v = v - v % 1
  local t = law and law.midiTime
  if t then return t[v] or 0 end
  if v <= 0 then return 0 end
  return 1000 * 2 ^ ((v - 64) / 12)
end

-- the sustain controller -> amplitude (half-dB steps)
function L.ctrlSustain(law, v)
  local x = L.volume(law, (v or 127) / 127)
  if x <= 0 then return 0 end
  local idx = floor(x * 1023)
  if idx <= 0 then return 0 end
  local atten = math.min(193, floor(-40 * math.log10(idx / 1023) + 0.5))
  return 10 ^ (-atten / 40)
end

L.DB_RANGE = 96.5   -- 193 half-dB steps

return L
