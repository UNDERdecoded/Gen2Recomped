-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SCRIPTS' SOUND NATIVES, ROUND 15 (installed by FieldSound14).
--
-- Read from start.dol's natives table (the functions they call):
--   105 (id, fade ms, volume)  the music call 0x80165A44 with its second
--       slot: an effect row (flags 0x40: a room's ambient loop - fountains,
--       wind, machines) starts and loops; a song row there (a second song
--       under the music) is logged, not played (one song at a time)
--   106 (id, fade ms)  stop that id: the music (r13 - 0x5774), the last
--       ambient (r13 - 0x5778, written by 105's path only) or a sound
--       (0x801669E4 fades it, 0x80166B18 stops it)
--   153 (fade ms)      106 with r13 - 0x5778: stop the last AMBIENT sound
--       (not the music)
-- Every install (= every room load) stops the last room's looping effects;
-- the music carries on (the next room's 104 keeps or changes it).

local Audio = require("src.colosseum.ColosseumAudio")
local Music = require("src.colosseum.ColosseumMusic")

local S15 = {}

S15.AMBIENT, S15.STOP, S15.STOP_AMBIENT = 105, 106, 153
S15.counts = { ambient = 0, stop = 0, stopAmbient = 0, loopsStopped = 0, ambientSongs = 0 }

local function num(v) return type(v) == "number" and v or nil end

function S15.install(scripts, t)
  local f = scripts.f
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  S15.counts.loopsStopped = S15.counts.loopsStopped + (Audio.stopLoops() or 0)
  local cache = f and f.cache
  h(S15.AMBIENT, function(_, _, a)
    local id, vol = num(a[2]), num(a[4])
    S15.counts.ambient = S15.counts.ambient + 1
    if not id then return 0 end
    Music.attach(cache)
    local d = Music.index()
    local row = d and d.rows and d.rows[id]
    if row and not row.fx then
      S15.counts.ambientSongs = S15.counts.ambientSongs + 1
      print(("colosseum sound: ambient 0x%x is a song row (%s): not played (one song at a time)"):format(id, tostring(row.file)))
      return 0
    end
    S15.lastAmbient = id
    pcall(function() require("src.colosseum.ColoAmbience").noteAmbient(id, vol, f) end) -- audio1: the raw volume (0x7F mask) + the field for the duck
    if not Audio.isPlaying(id) then pcall(Audio.play, id, cache) end
    if vol then Audio.setVolume(id, math.min(127, vol) / 127) end
    return 0
  end)
  h(S15.STOP, function(_, _, a)
    local id = num(a[2])
    S15.counts.stop = S15.counts.stop + 1
    if not id then return 0 end
    if Music.currentId == id then Music.stop() else Audio.stop(id) end
    return 0
  end)
  local prev153 = t[S15.STOP_AMBIENT]
  h(S15.STOP_AMBIENT, function(vm, th, a)
    S15.counts.stopAmbient = S15.counts.stopAmbient + 1
    if S15.lastAmbient then Audio.stop(S15.lastAmbient); S15.lastAmbient = nil end
    if prev153 then return prev153(vm, th, a) end
    return 0
  end)
end

return S15
