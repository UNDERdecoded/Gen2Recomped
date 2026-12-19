-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SCRIPTS' SOUND NATIVES (round 14), for field/FieldScripts.
--
--   95 (sound, ?)   a sound effect: the game's sound id -> ColosseumAudio
--   104 (?, song)   the room's music: logged with its sound-table row (the
--                   song sequencer is round 15's; the note keeps the host's
--                   "music" note of round 6)
-- Round 8 made 95 quiet (FieldScene8.QUIET); this install runs after it.

local Audio = require("src.colosseum.ColosseumAudio")

local S14 = {}

S14.SOUND, S14.MUSIC = 95, 104
S14.MUSIC_VOLUME = 109 -- round 15

local function num(v) return type(v) == "number" and v or nil end

function S14.install(scripts, t)
  local f = scripts.f
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  S14.counts = S14.counts or { sound = 0, music = 0 }
  h(S14.SOUND, function(_, _, a)
    local id = num(a[2])
    S14.counts.sound = S14.counts.sound + 1
    if id then pcall(Audio.play, id, f and f.cache) end
    return 0
  end)
  local prev = t[S14.MUSIC]
  h(S14.MUSIC, function(vm, th, a)
    S14.counts.music = S14.counts.music + 1
    local id62 = num(a[2]) -- story62: an effect row asked for by 104 (FOLLY's 0x44A, the Realgam domes' 0x44) is not the room's music: lastMusic keeps the song (Colo48.after's restore, 104 again)
    local okR, isFx = pcall(function() local d = require("src.colosseum.ColosseumMusic").index(); local r = d and d.rows and d.rows[id62]; return r and r.fx and true or false end)
    if not (okR and isFx) then S14.lastMusic = id62 end
    if id62 then pcall(Audio.song, id62, f and f.cache) end
    -- round 15: played (id, fade-in ms, volume)
    if id62 then pcall(require("src.colosseum.ColosseumMusic").request, id62, num(a[3]), num(a[4]), f and f.cache) end
    if prev then return prev(vm, th, a) end
    return 0
  end)
  -- round 15: 109 (volume, ms) the music's volume
  local prev109 = t[S14.MUSIC_VOLUME]
  h(S14.MUSIC_VOLUME, function(vm, th, a)
    S14.counts.volume = (S14.counts.volume or 0) + 1
    pcall(require("src.colosseum.ColosseumMusic").volume, num(a[2]), num(a[3]))
    if prev109 then return prev109(vm, th, a) end
    return 0
  end)
  require("src.colosseum.field.FieldSound15").install(scripts, t) -- round 15: 105 / 106 / 153
end

return S14
