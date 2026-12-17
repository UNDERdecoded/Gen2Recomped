-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SOUND EFFECTS THROUGH THE SYNTH'S VOICES (round 16). No love.* here.
--
-- Round 14 mixed an effect from a timeline of its macro (MusyX.timeline /
-- render): volume ramps only. A ONE-SHOT effect (no endless loop, no wait
-- for a key off) is now rendered offline by MusyXSynth's voices, so the
-- macro commands that change the sound over time are heard: vibrato 0x1C,
-- pitch sweeps 0x1D / 0x1E, the ADSR tables 0x0C / 0x16, envelopes / fade
-- ins in ms or ticks, play-macro children 0x08, keygroups, random notes -
-- with the game's volume law (squared table) and pan law. The result is the
-- same pre-mix shape round 14 keeps per effect (one SoundData, the Android
-- choice). Looping / held effects (and any still sounding at MAX_SECONDS)
-- keep round 14's path (head + loop).
--
-- render(bank, effectRow, getPcm, law) -> { pcm = 1-based numbers, n, rate,
-- voices, steps } | nil, why

local MusyX = require("src.colosseum.MusyX")
local Y = require("src.colosseum.MusyXSynth")

local F = {}

F.MAX_SECONDS = 6       -- one render's cap
F.TAIL_MS = 20          -- rendered after the last voice ends
F.GAIN = 0.9            -- round 14's effect gain (the game's master volumes are not read)
F.MONO = 0.7063         -- (L + R) x this = 1 for a centred voice (the pan table's 0.7079)

local infoCache = setmetatable({}, { __mode = "k" })

-- is the effect a one-shot? (the round-14 timeline: no endless loop, no key-off wait)
function F.oneShot(bank, e)
  local tl = MusyX.timeline(bank, e.macro, e.key, e.vel)
  return not tl.loop and not tl.sustain and not tl.gaveUp, tl
end

function F.render(bank, e, getPcm, law)
  if not bank or not bank.pool or not e then return nil, "no effect" end
  local info = infoCache[bank.pool]
  if not info then info = Y.music("", bank.pool); infoCache[bank.pool] = info end
  local b2 = { samples = bank.samples, pool = bank.pool, pcmOf = getPcm }
  local sy = Y.newSynth(b2, info, nil, nil, law)
  sy.effects = true
  sy.gain = F.GAIN
  local v = sy:macroOn(e.macro, e.key or 60, e.vel or 127, e.pan)
  if not v then return nil, "no macro" end
  local out, n = {}, 0
  local maxFrames = F.MAX_SECONDS * Y.RATE
  local tail = math.floor(F.TAIL_MS * Y.RATE / 1000)
  local after = nil
  local B = Y.BLOCK
  local mono = F.MONO
  for _ = 1, math.ceil(maxFrames / B) + 1 do
    if n >= maxFrames then break end
    sy:block(B)
    local L, R = sy.L, sy.R
    for i = 1, B do n = n + 1; out[n] = (L[i] + R[i]) * mono end
    if sy.nv == 0 then
      after = (after or 0) + B
      if after >= tail then break end
    end
  end
  -- still sounding at the cap (a held / looping sample the game would key off): round 14's path
  if sy.nv > 0 then return nil, "capped" end
  -- trim the silent end, round to 16-bit
  local last = 0
  for i = 1, n do
    local x = out[i]
    x = x - x % 1
    if x > 32767 then x = 32767 elseif x < -32768 then x = -32768 end
    out[i] = x
    if x ~= 0 then last = i end
  end
  if last == 0 then return nil, "silent" end
  for i = last + 1, n do out[i] = nil end
  return { pcm = out, n = last, rate = Y.RATE, voices = sy.stats.voices, children = sy.stats.children, capped = n >= maxFrames }
end

return F
