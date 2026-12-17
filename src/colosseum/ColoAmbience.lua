-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE AMBIENCE BUS (audio round 1). The looping background effects - a
-- room's ambient loops (native 105: fountains, wind, machines, lava, crowds),
-- an effect row in the music's slot (native 104) and the COLOSSEUM+ loops
-- (RoadFalls' water, the storms' wind song) - at the game's own level.
--
-- READ FROM start.dol (USA):
--   * the sound call 0x80166AB8 -> 0x8016758C: an effect starts through
--     sndFXStartEx (0x8014D7FC -> 0x8014C5E8) with the row's runtime record's
--     volume byte as the VELOCITY (0xFF = the table's default; the game never
--     passes 0xFF: the record's byte is 0..127) and its pan byte, then
--     sndFXCtrl (0x8014D75C) sets CONTROLLER 7 to the same volume byte.
--   * the record's defaults (0x80167AF0): volume 0x7F, pan 0x40.
--   * the sound system's start (0x80166E88 -> 0x80166D48): every MUSIC record
--     and the music faders get 127 (0x80166FE4), every EFFECT record and the
--     effects' fader (sndVolume 0x8014D8C8, groups 0xFE) get 100 (0x80166FF8).
--     So a plain sound plays at velocity 100, CC 7 100, fader 100.
--   * native 105 (0x80165A44, an effect row): 0x80167408 writes the script's
--     volume AND 0x7F into the record (227 -> 99, 255 -> 127), then plays it
--     (0x80166A50): velocity = CC 7 = that volume, the fader stays 100.
--   * the voice's volume = velocity x the CC 7 volume select (every effect
--     macro selects CC 7 with op 0x40) x the faders (0x8014B948: group x
--     master), then the SQUARED volume table (MusyXLaw, 0x8036984C).
--   => relative to the music (velocity / CC 7 / fader 127 = 1):
--        a plain effect     ((100/127)^2 x 100/127)^2 = 0.238  (-12.5 dB)
--        an ambient at 127  (100/127)^2               = 0.620  ( -4.2 dB)
--        an ambient at V    ((V/127)^2 x 100/127)^2
--   RECONSTRUCTED: the faders are taken BEFORE the volume table (they are
--   part of the voice volume product read at 0x8014B948-0x8014B9B0; where
--   the DSP update applies the product was not traced to the end).
--
-- WHAT THE PORT DID (the user's bug, 2026-12-17: "sounds overwhelmed by
-- background sound effects that loop"):
--   * a looping effect was mixed by round 14's MusyX.render: volume LINEAR,
--     not through the squared table (one-shots use the synth's squared law);
--   * at ColosseumAudio.VOLUME 0.8 with the render gain 0.9, while the music
--     plays at MASTER 0.75 with the synth gain 0.6 - so a loop sat at 1.6x
--     the music's scale instead of 0.62x (and the 105 volume's 0x7F mask was
--     lost: 227 played as 127). Measured (scratch audio1/levels): Phenac's
--     fountain 15.6 dB over its music, Mt. Battle's lava 22 dB over.
--
-- WHAT THIS DOES (install(), once; ColoOptionsSettings.apply / FieldSound15):
--   * MusyX.volumeLaw: round 14's mixer puts each voice through the squared
--     volume table too (one "-- audio1" block in MusyX.render);
--   * ColosseumAudio.play / setVolume / stop / update are wrapped: a LOOPING
--     effect plays at levelFor() on the AMBIENCE bus (the OPTIONS row
--     AMBIENCE, default 1 = the game's mix); one-shots are untouched;
--   * native 105 tells noteAmbient(id, vol) its raw volume (one "-- audio1"
--     line in FieldSound15);
--   * COLOSSEUM+ (original rules, not the disc's): at most MAX_LOOPS loops
--     sound at once (the loudest first - a positional loop's level already
--     carries its distance, so that is the nearest first); the ambience ducks
--     under dialogue / menus (DUCK.talk) and battles (DUCK.battle), ramped;
--     a storm's wind SONG (the disc's atmos bank, group 1) asked for through
--     ColosseumMusic.request plays at ATMOS_SONG x AMBIENCE (vanilla never
--     requests an atmos song through 104: checked over every room script);
--   * meter(): per source level / rendered RMS / dBFS, per category (music,
--     ambience, effects) - the harnesses log it.
--
-- Plain Lua apart from the love.* Source calls (tests run the pure parts).

local M = {}

M.ENABLED = true
M.GAME = { fxVol = 100, fxFader = 100, top = 127 } -- 0x80166FF8 / 0x80166FE4, the record default 0x80167B48
M.MUSIC_MASTER = 0.75     -- ColosseumMusic.MASTER's default (the music's scale this bus is relative to)
M.MUSIC_GAIN = 0.6        -- MusyXSynth.GAIN: the songs' render gain
M.RENDER_GAIN = 0.9       -- MusyX.GAIN / MusyXEffect.GAIN: an effect's render gain
M.MAX_LOOPS = 3           -- + : loops sounding at once (the loudest first)
M.DUCK = { talk = 0.6, battle = 0.3 } -- + : the ambience under dialogue / menus and battles
M.DUCK_RATE = 3           -- + : the duck's ramp (full swing per 1 / DUCK_RATE s)
M.ATMOS_GROUP = 1         -- snd_music_atmos (SoundImport: the sound table's group)
M.ATMOS_SONG = 0.5        -- + : an atmos song asked for as music (a storm's wind) x this
-- + : one-shots the COLOSSEUM+ field repeats as a background (outside battles): the storms' gust (Weather / IceRegion
-- play the battle sandstorm's whoosh every few seconds). In a battle the id is the battle's own effect (untouched).
M.AMBIENT_IDS = { [1136] = true }

M.stats = { loops = 0, sets = 0, notes = 0, capped = 0, atmos = 0, maxLive = 0 }

local function opt(id)
  local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
  if not ok or not S.get then return nil end
  local okL, doc = pcall(S.load)
  return S.get(okL and doc or nil, id)
end

-- ---- the game's rules (pure) -----------------------------------------------------------------

-- the squared volume table (MusyXLaw: (i / 127)^2), clamped
function M.law(x)
  if x <= 0 then return 0 end
  if x >= 1 then return 1 end
  return x * x
end

-- an effect's amplitude relative to the music: velocity, CC 7 (the macros' volume select) and
-- the effects' fader, all 0..127, through the squared table
function M.gameLevel(vel, cc7, fader)
  return M.law((vel or 127) / 127 * (cc7 or 127) / 127 * (fader or 127) / 127)
end

-- native 105's volume byte as the game keeps it (0x80167468: AND 0x7F); nil -> the record's 127
function M.vol7(v)
  if type(v) ~= "number" then return M.GAME.top end
  v = math.floor(v) % 128
  return v
end

-- the port's effect render scale -> the music's scale (an effect rendered at RENDER_GAIN plays
-- through a Source; the songs are rendered at MUSIC_GAIN and played at MUSIC_MASTER)
function M.musicScale()
  return M.MUSIC_MASTER * M.MUSIC_GAIN / M.RENDER_GAIN
end

-- a looping effect's Source volume: the game's level for an ambient at vol105 (nil: a plain
-- loop through the sound call, the record at 127 as native 105 / 104 leave it) x `v` (a
-- caller's own 0..1, e.g. RoadFalls' distance) x the AMBIENCE option x the duck
function M.loopVolume(vol105, v, amb, duck)
  local V = M.vol7(vol105)
  local g = M.musicScale() * M.gameLevel(V, V, M.GAME.fxFader)
  g = g * math.max(0, math.min(1, v or 1)) * (amb or 1) * (duck or 1)
  return math.max(0, math.min(1, g))
end

-- the port's volume for a sound id (the offline levels tool): loops on this bus, one-shots as
-- ColosseumAudio plays them
function M.levelFor(id, loops, vol105, tl)
  if loops or vol105 ~= nil then return M.loopVolume(vol105, 1, opt("ambVol") or 1, 1) end
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  return okA and A.VOLUME or 0.8
end
function M.musicGain()
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  return okM and Mu.MASTER or M.MUSIC_MASTER
end

-- + : which loops sound: { [id] = level } -> { [id] = true } for the MAX_LOOPS loudest
function M.pick(levels, max)
  local ids = {}
  for id, l in pairs(levels) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b)
    if levels[a] ~= levels[b] then return levels[a] > levels[b] end
    return a < b
  end)
  local on = {}
  for i = 1, math.min(#ids, max or M.MAX_LOOPS) do on[ids[i]] = true end
  return on, #ids
end

-- + : the duck target for a field (talk / menus / battle)
function M.duckTarget(f)
  if type(f) ~= "table" then return 1 end
  if f.battle then return M.DUCK.battle end
  local busy = false
  pcall(function() busy = (f.events and f.events.busy and f.events:busy()) or (f.bag and f.bag.ui ~= nil) or false end)
  return busy and M.DUCK.talk or 1
end

-- a ramp toward a target (per update)
function M.ramp(cur, target, dt, rate)
  local step = (rate or M.DUCK_RATE) * (dt or 0)
  if cur < target then return math.min(target, cur + step) end
  return math.max(target, cur - step)
end

-- ---- run time ------------------------------------------------------------------------------------
local live = {}      -- [id] = { rec, v = caller's 0..1, vol105, level, muted }
local tracked = {}   -- the meter with the bus off: [id] = rec (its Sources' own volumes)
local notes = {}     -- [id] = the last native-105 volume for it
M.duck = 1
M.field = nil        -- the field the duck reads (FieldSound15's note / install)

local function apply(id, L)
  local rec = L.rec
  local vol = 0
  if not L.muted then vol = M.loopVolume(L.vol105, L.v, opt("ambVol") or 1, M.duck) end
  L.level = vol
  if rec.head then pcall(rec.head.setVolume, rec.head, vol) end
  if rec.loop then pcall(rec.loop.setVolume, rec.loop, vol) end
end

-- native 105's raw volume for an id (FieldSound15's "-- audio1" line), before its setVolume
function M.noteAmbient(id, vol, f)
  M.install()
  M.stats.notes = M.stats.notes + 1
  if f then M.field = f end
  if type(id) ~= "number" then return end
  local L = live[id]
  if L then L.vol105 = type(vol) == "number" and vol or M.GAME.top; L.v = 1; apply(id, L); return end
  notes[id] = { vol = type(vol) == "number" and vol or M.GAME.top, t = love and love.timer and love.timer.getTime() or os.clock() }
end

function M.isLoop(id)
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  if not okA then return false end
  local ok, rec = pcall(A.effect, id)
  return ok and type(rec) == "table" and rec.loops == true, ok and rec or nil
end

-- the cap: the MAX_LOOPS loudest (unducked, before the cap) sound, the rest are muted
local function enforceCap()
  local levels = {}
  for id, L in pairs(live) do levels[id] = M.loopVolume(L.vol105, L.v, 1, 1) end
  local on, n = M.pick(levels, M.MAX_LOOPS)
  if n > M.stats.maxLive then M.stats.maxLive = n end
  for id, L in pairs(live) do
    local m = not on[id]
    if m ~= (L.muted or false) then
      L.muted = m
      if m then M.stats.capped = M.stats.capped + 1 end
      apply(id, L)
    end
  end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local MusyX = require("src.colosseum.MusyX")
  MusyX.volumeLaw = M.law -- audio1: round 14's mixer through the squared table (MusyX.render's "-- audio1" block)
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  if okA and A then
    local oPlay, oSet, oStop, oUpdate, oEffect = A.play, A.setVolume, A.stop, A.update, A.effect
    A.effect = function(id, ...)
      local r1, r2 = oEffect(id, ...)
      if M.METER and type(r1) == "table" and r1.rms == nil then r1.rms = M._lastRms; M._lastRms = nil end
      return r1, r2
    end
    A.play = function(id, cache, ...)
      local r1, r2 = oPlay(id, cache, ...)
      if not M.ENABLED or not r1 then
        if r1 and M.METER then
          local isL0, rec0 = M.isLoop(id)
          if isL0 then tracked[id] = rec0 else M.oneShot(id) end
        end
        return r1, r2
      end
      local isL, rec = M.isLoop(id)
      local n = notes[id]
      local now = love and love.timer and love.timer.getTime() or os.clock()
      local n105 = n and now - n.t < 1 and n.vol or nil
      notes[id] = nil
      -- a loop, or any effect native 105 started (the game's ambient slot: its level is the 105 volume's)
      local bg = M.AMBIENT_IDS[id] and not (type(M.field) == "table" and M.field.battle)
      if isL or ((n105 ~= nil or bg) and type(rec) == "table") then
        M.stats.loops = M.stats.loops + 1
        live[id] = { rec = rec, v = 1, vol105 = n105, oneShot = not isL }
        apply(id, live[id])
        enforceCap()
      elseif M.METER then M.oneShot(id) end
      return r1, r2
    end
    A.setVolume = function(id, v, ...)
      local L = M.ENABLED and live[id]
      if not L then return oSet(id, v, ...) end
      M.stats.sets = M.stats.sets + 1
      if L.vol105 == nil then L.v = v end -- a 105 loop's volume is its noted byte (the caller passed min(127, vol) / 127)
      apply(id, L)
      enforceCap()
      return A.isPlaying(id)
    end
    A.stop = function(id, ...)
      tracked[id] = nil
      if live[id] then live[id] = nil; enforceCap() end
      return oStop(id, ...)
    end
    A.update = function(...)
      local r = oUpdate(...)
      if M.ENABLED and next(live) then
        local dt = love and love.timer and love.timer.getDelta() or 1 / 60
        local t = M.duckTarget(M.field)
        if t ~= M.duck then
          M.duck = M.ramp(M.duck, t, dt)
          for id, L in pairs(live) do apply(id, L) end
        end
        -- a 105 one-shot that ended leaves the bus
        for id, L in pairs(live) do if L.oneShot and not A.isPlaying(id) then live[id] = nil end end
        -- loops that ended elsewhere (stopAll / stopLoops call A.stop: kept in step there)
      end
      return r
    end
  end
  -- every room load (FieldSound15.install, from FieldSound14): the field the duck reads
  local okS, S15 = pcall(require, "src.colosseum.field.FieldSound15")
  if okS and S15 and S15.install then
    local oIns = S15.install
    S15.install = function(scripts, t, ...)
      if type(scripts) == "table" and scripts.f then M.field = scripts.f end
      return oIns(scripts, t, ...)
    end
  end
  -- + : the disc's atmos songs asked for as music (a storm's wind song) sit on the ambience bus
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if okM and Mu then
    local oReq = Mu.request
    Mu.request = function(id, fadeMs, v, cache, ...)
      if M.ENABLED and type(id) == "number" then
        if cache then Mu.attach(cache) end
        local d = Mu.index()
        local row = d and d.rows and d.rows[id]
        if row and not row.fx and row.group == M.ATMOS_GROUP then
          M.stats.atmos = M.stats.atmos + 1
          local base = (type(v) == "number" and v > 0) and math.min(127, v) or 127
          v = math.max(1, math.floor(base * M.ATMOS_SONG * (opt("ambVol") or 1) + 0.5))
        end
      end
      return oReq(id, fadeMs, v, cache, ...)
    end
  end
end

-- ---- the meter (harnesses) -------------------------------------------------------------------------
M.METER = false
local recent = {}
function M.meterOn()
  M.install()
  if M.METER then return end
  M.METER = true
  local MusyX = require("src.colosseum.MusyX")
  local oR = MusyX.render
  MusyX.render = function(...)
    local out = oR(...)
    if out and out.pcm then M._lastRms = M.rmsOf(out.pcm, out.loopFrom and out.loopFrom + 1 or 1, out.n, not out.loopFrom) end
    return out
  end
  local okE, Ef = pcall(require, "src.colosseum.MusyXEffect")
  if okE then
    local oE = Ef.render
    Ef.render = function(...)
      local out, why = oE(...)
      if out and out.pcm then M._lastRms = M.rmsOf(out.pcm, 1, out.n, true) end
      return out, why
    end
  end
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if okM and Mu then
    local prev = Mu.mixHook
    M.musicRms = 0
    Mu.mixHook = function(sd)
      if prev then sd = prev(sd) or sd end
      pcall(function()
        local n, s = sd:getSampleCount(), 0
        local ok, ffi = pcall(require, "ffi")
        if ok and sd.getFFIPointer and sd:getBitDepth() == 16 then
          local p = ffi.cast("int16_t*", sd:getFFIPointer())
          for i = 0, 2 * n - 1, 4 do local x = p[i]; s = s + x * x end
          M.musicRms = 0.8 * M.musicRms + 0.2 * math.sqrt(s / math.max(1, n / 2))
        end
      end)
      return sd
    end
  end
end

-- RMS of a 1-based pcm array; peak = the loudest 100 ms window (a one-shot), else the whole span
function M.rmsOf(p, i0, i1, peak)
  local function r(a, b) local s = 0; for i = a, b do local x = p[i] or 0; s = s + x * x end; return math.sqrt(s / math.max(1, b - a + 1)) end
  if not peak then return r(i0, i1) end
  local w, best = 3200, 0
  for a = i0, math.max(i0, i1 - w), 1600 do best = math.max(best, r(a, math.min(i1, a + w - 1))) end
  return best
end

function M.oneShot(id)
  local okA, A = pcall(require, "src.colosseum.ColosseumAudio")
  local rec = okA and A.effect(id)
  recent[#recent + 1] = { id = id, t = love and love.timer and love.timer.getTime() or 0, rms = type(rec) == "table" and rec.rms or nil, vol = okA and A.VOLUME or 0.8 }
  if #recent > 64 then table.remove(recent, 1) end
end

local function db(x) return (x and x > 0) and 20 * math.log10(x / 32768) or -999 end
M.db = db

-- a snapshot: { music = {rms, vol, dbfs}, loops = { {id, level, rms, dbfs, muted} }, ambDbfs, oneShots = {...}, duck }
function M.meter()
  local snap = { duck = M.duck, loops = {}, oneShots = {} }
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if okM and Mu then
    local st = Mu.debugState and Mu.debugState() or {}
    local v = st.volume or 0
    snap.music = { id = Mu.currentId, file = Mu.current, rms = M.musicRms, vol = v, dbfs = db((M.musicRms or 0) * v),
      chunks = Mu.stats and Mu.stats.chunks, playing = st.playing }
  end
  local sum = 0
  for id, L in pairs(live) do
    local playing = false
    pcall(function() playing = require("src.colosseum.ColosseumAudio").isPlaying(id) end)
    local rms = L.rec.rms
    local e = rms and rms * (L.level or 0) or nil
    if e and playing then sum = sum + e * e end
    snap.loops[#snap.loops + 1] = { id = id, level = L.level, rms = rms, dbfs = db(e), muted = L.muted, playing = playing, vol105 = L.vol105, v = L.v, oneShot = L.oneShot }
  end
  for id, rec in pairs(tracked) do
    if not live[id] then
      local playing, lvl = false, 0
      pcall(function() playing = require("src.colosseum.ColosseumAudio").isPlaying(id) end)
      pcall(function() lvl = (rec.loop or rec.head):getVolume() end)
      local e = rec.rms and rec.rms * lvl or nil
      if e and playing then sum = sum + e * e end
      if playing then snap.loops[#snap.loops + 1] = { id = id, level = lvl, rms = rec.rms, dbfs = db(e), playing = playing, v = 1, off = true } end
    end
  end
  table.sort(snap.loops, function(a, b) return a.id < b.id end)
  snap.ambDbfs = db(math.sqrt(sum))
  local now = love and love.timer and love.timer.getTime() or 0
  for _, r in ipairs(recent) do
    if now - r.t < 3 then snap.oneShots[#snap.oneShots + 1] = { id = r.id, dbfs = db(r.rms and r.rms * r.vol) } end
  end
  return snap
end

function M.meterLine(snap)
  snap = snap or M.meter()
  local parts = {}
  local mu = snap.music
  parts[#parts + 1] = ("music %s %.1f dBFS (vol %.2f, chunks %s%s)"):format(tostring(mu and mu.file), mu and mu.dbfs or -999, mu and mu.vol or 0,
    tostring(mu and mu.chunks), mu and mu.playing == false and ", not playing" or "")
  parts[#parts + 1] = ("ambience %.1f dBFS duck %.2f"):format(snap.ambDbfs, snap.duck or 1)
  for _, l in ipairs(snap.loops) do
    parts[#parts + 1] = ((l.oneShot and "bus" or "loop") .. " 0x%x lvl %.3f %s %.1f dBFS%s%s"):format(l.id, l.level or 0, l.vol105 and ("v105 " .. l.vol105) or ("v " .. string.format("%.2f", l.v or 1)),
      l.dbfs or -999, l.muted and " MUTED" or "", l.playing and "" or " (stopped)")
  end
  for _, o in ipairs(snap.oneShots) do parts[#parts + 1] = ("one 0x%x %.1f dBFS"):format(o.id, o.dbfs or -999) end
  return table.concat(parts, " | ")
end

function M.live() return live end

-- the options changed (AMBIENCE): every loop on the bus at its new level
function M.refresh()
  for id, L in pairs(live) do apply(id, L) end
end

-- tests
function M._reset()
  live, notes, recent, tracked = {}, {}, {}, {}
  M.duck, M.field = 1, nil
  M.stats = { loops = 0, sets = 0, notes = 0, capped = 0, atmos = 0, maxLive = 0 }
end

return M
