-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S SOUND EFFECTS AT RUN TIME (round 14).
--
-- play(id): the game's sound id (what the code passes to 0x80166A28) ->
-- common_rel's sound table row (SoundImport `ids`: flags 0x80 = an effect,
-- the MusyX group, the effect id) -> the group's bank (cache .bnk) -> the
-- effect's macro (MusyX.timeline) -> mixed once (MusyX.render, 32 kHz mono
-- 16-bit) into a SoundData -> a static Source, kept. A sample's ADPCM is
-- decoded the first time an effect needs it. A looping effect (a looping
-- sample, an endless macro loop) plays its head, then its loop until stop().
--
-- Every call is counted and logged (A.log, A.stats; "colosseum sound" lines
-- on stdout, capped) so harnesses and the real app can say what played.
-- Songs (group 0 rows): logged only (the sequencer is round 15's).

local MusyX = require("src.colosseum.MusyX")
local SoundImport = require("src.colosseum.SoundImport")

local A = {}

A.INDEX = SoundImport.PATH
A.VOLUME = 0.8
A.PRINT_CAP = 400
A.ENABLED = true

A.log = {}
A.stats = { played = 0, failed = 0, songs = 0, byId = {}, renders = 0, renderMs = 0, decodes = 0, decodeMs = 0, firstMs = {} }

local cacheRef, doc, docTried
local banks, rendered, playing, pending = {}, {}, {}, {}
local printed = 0

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

local function say(line)
  if printed < A.PRINT_CAP then printed = printed + 1; print("colosseum sound: " .. line) end
end

-- the cache to read from (the field's); safe to call often
function A.attach(cache)
  if cache and cache ~= cacheRef then
    cacheRef, doc, docTried = cache, nil, false
    banks, rendered = {}, {}
  end
end

function A.index()
  if doc ~= nil or docTried or not cacheRef then return doc or nil end
  docTried = true
  local ok, d = pcall(cacheRef.loadLua, cacheRef, A.INDEX)
  doc = ok and type(d) == "table" and d or nil
  return doc
end

-- a bank by MusyX group: { samples, pool, groups, samp, pcm = {} }
function A.bank(g)
  local d = A.index()
  if not d then return nil, "no sound index (re-import)" end
  local name = d.banks and d.banks[g]
  if type(name) ~= "string" then return nil, "no bank for group " .. tostring(g) end
  if banks[name] ~= nil then return banks[name] or nil end
  local rec = d.banks[name]
  local blob = rec and cacheRef:read(rec.file)
  local sdir, proj, pool, samp = SoundImport.unpack(blob)
  if not sdir then banks[name] = false; return nil, "missing " .. tostring(rec and rec.file) end
  local b = { name = name, samples = MusyX.sdir(sdir), groups = MusyX.proj(proj), pool = MusyX.pool(pool), samp = samp, pcm = {}, fx = {} }
  for _, gr in ipairs(b.groups) do
    if gr.sfx then for id, e in pairs(gr.sfx) do b.fx[id] = e end end
  end
  banks[name] = b
  return b
end

local function pcmOf(b, sid)
  local c = b.pcm[sid]
  if c then return c[1], c[2] end
  local r = b.samples[sid]
  if not r then return nil end
  local t0 = now()
  local p, n = MusyX.decode(b.samp, r)
  b.pcm[sid] = { p, n }
  A.stats.decodes = A.stats.decodes + 1
  A.stats.decodeMs = A.stats.decodeMs + (now() - t0) * 1000
  return p, n
end

local function soundData(pcm, i0, i1, rate)
  local n = math.max(1, i1 - i0 + 1)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  local ok, ffi = pcall(require, "ffi")
  if ok and sd.getFFIPointer then
    local ptr = ffi.cast("int16_t*", sd:getFFIPointer())
    for i = 0, n - 1 do ptr[i] = pcm[i0 + i] or 0 end
  else
    for i = 0, n - 1 do sd:setSample(i, (pcm[i0 + i] or 0) / 32768) end
  end
  return sd
end

-- the effect rendered: { head = Source, loop = Source | nil, ms, fx, bank }
function A.effect(id)
  local hit = rendered[id]
  if hit ~= nil then return hit or nil end
  local d = A.index()
  local row = d and d.ids and d.ids[id]
  if not row then rendered[id] = false; return nil, "no row" end
  if row.f < 0x80 then return nil, "a song row" end
  local b, why = A.bank(row.g)
  if not b then return nil, why end
  local e = b.fx[row.id]
  if not e then rendered[id] = false; return nil, ("no effect 0x%x in %s"):format(row.id, b.name) end
  local t0 = now()
  local tl = MusyX.timeline(b, e.macro, e.key, e.vel)
  local out
  -- round 16: one-shot effects through the synth's voices (vibrato, sweeps, ADSR); loops keep round 14's mix
  if A.SYNTH_FX ~= false and not tl.loop and not tl.sustain and not tl.gaveUp then
    local okF, o = pcall(function()
      local okM, md = pcall(function() return require("src.colosseum.ColosseumMusic").index() end)
      return require("src.colosseum.MusyXEffect").render(b, e, function(sid) return pcmOf(b, sid) end, okM and md and md.law or nil)
    end)
    if okF and o then out = o; A.stats.synthFx = (A.stats.synthFx or 0) + 1 end
  end
  out = out or MusyX.render(b, tl, function(sid) return pcmOf(b, sid) end)
  local rec = { fx = row.id, bank = b.name, ms = out.n / out.rate * 1000, voices = #tl.voices, loops = out.loopFrom ~= nil }
  if love and love.sound and love.audio then
    if out.loopFrom and out.loopFrom > 0 then
      rec.head = love.audio.newSource(soundData(out.pcm, 1, out.loopFrom, out.rate), "static")
      rec.loop = love.audio.newSource(soundData(out.pcm, out.loopFrom + 1, out.n, out.rate), "static")
      rec.loop:setLooping(true)
    else
      rec.head = love.audio.newSource(soundData(out.pcm, 1, out.n, out.rate), "static")
      if out.loopFrom then rec.head:setLooping(true) end
    end
  end
  local ms = (now() - t0) * 1000
  A.stats.renders = A.stats.renders + 1
  A.stats.renderMs = A.stats.renderMs + ms
  A.stats.firstMs[id] = ms
  rendered[id] = rec
  return rec
end

-- play the game's sound id; returns true or false, why
-- xdaud4: optional gain (0..1, times A.VOLUME): the game's per-call volume over 0x7F (XD's battle hit sounds: 0x64)
function A.play(id, cache, gain)
  if cache then A.attach(cache) end
  if type(id) ~= "number" then return false, "no id" end
  local d = A.index()
  local row = d and d.ids and d.ids[id]
  if row and row.f < 0x80 then
    A.stats.songs = A.stats.songs + 1
    A.log[#A.log + 1] = { t = now(), id = id, song = row.id }
    say(("0x%x -> song %d (a song row: ColosseumMusic plays it via native 104)"):format(id, row.id))
    return false, "song"
  end
  local rec, why = A.effect(id)
  A.stats.byId[id] = (A.stats.byId[id] or 0) + 1
  if not rec then
    A.stats.failed = A.stats.failed + 1
    A.log[#A.log + 1] = { t = now(), id = id, err = why }
    say(("0x%x failed: %s"):format(id, tostring(why)))
    return false, why
  end
  if A.ENABLED and rec.head then
    if rec.loop then rec.loop:stop() end
    rec.head:stop()
    local vol = A.VOLUME * (type(gain) == "number" and math.max(0, math.min(1, gain)) or 1) -- xdaud4
    rec.head:setVolume(vol)
    rec.head:play()
    if rec.loop then
      rec.loop:setVolume(vol)
      pending[id] = rec
    end
    playing[id] = rec
  end
  A.stats.played = A.stats.played + 1
  A.log[#A.log + 1] = { t = now(), id = id, fx = rec.fx, bank = rec.bank, ms = rec.ms, gain = gain } -- xdaud4: + gain
  say(("0x%x -> %s fx 0x%x (%d voice%s, %.0f ms%s)"):format(id, rec.bank, rec.fx, rec.voices,
    rec.voices == 1 and "" or "s", rec.ms, rec.loops and ", loops" or ""))
  return true
end

-- a song request (native 104): logged with its sound-table row
function A.song(id, cache)
  if cache then A.attach(cache) end
  local d = A.index()
  local row = d and d.ids and d.ids[id]
  A.stats.songs = A.stats.songs + 1
  A.log[#A.log + 1] = { t = now(), id = id, song = row and row.id, kind = row and (row.f < 0x80 and "song" or "effect") }
  say(("music 0x%x -> %s"):format(id, row and (row.f < 0x80 and ("song row, song %d"):format(row.id) or "an effect row?") or "no row"))
end

function A.stop(id)
  local rec = playing[id]
  if rec then
    if rec.head then rec.head:stop() end
    if rec.loop then rec.loop:stop() end
    playing[id], pending[id] = nil, nil
  end
end

function A.stopAll()
  for id in pairs(playing) do A.stop(id) end
end

-- round 15: the looping effects (a room's ambient loops) stop; one-shots finish
function A.stopLoops()
  local n = 0
  for id, rec in pairs(playing) do
    if rec.loops then A.stop(id); n = n + 1 end
  end
  return n
end

-- round 15: a playing effect's volume (0..1, times A.VOLUME); true when it plays
function A.setVolume(id, v)
  local rec = playing[id]
  if not rec then return false end
  v = math.max(0, math.min(1, v or 1)) * A.VOLUME
  if rec.head then rec.head:setVolume(v) end
  if rec.loop then rec.loop:setVolume(v) end
  return true
end

function A.isPlaying(id)
  local rec = playing[id]
  return rec ~= nil and ((rec.head and rec.head:isPlaying()) or (rec.loop and rec.loop:isPlaying()) or pending[id] ~= nil) or false
end

-- a looping effect's loop starts when its head ends
function A.update()
  pcall(require("src.colosseum.ColosseumMusic").update) -- round 15: the music's chunks
  for id, rec in pairs(pending) do
    if not rec.head:isPlaying() then
      rec.loop:play()
      pending[id] = nil
    end
  end
end

-- warm the effects a screen will use (renders now rather than on the first press)
function A.prewarm(ids, cache)
  if cache then A.attach(cache) end
  local n = 0
  for _, id in ipairs(ids) do if A.effect(id) then n = n + 1 end end
  return n
end

-- ids played so far, sorted, as "0x23 x3, 0x24 x1"
function A.summary()
  local ks = {}
  for id in pairs(A.stats.byId) do ks[#ks + 1] = id end
  table.sort(ks)
  local out = {}
  for _, id in ipairs(ks) do out[#out + 1] = ("0x%x x%d"):format(id, A.stats.byId[id]) end
  return table.concat(out, ", ")
end

-- tests
function A._reset()
  cacheRef, doc, docTried = nil, nil, false
  banks, rendered, playing, pending = {}, {}, {}, {}
  printed = 0
  A.log = {}
  A.stats = { played = 0, failed = 0, songs = 0, byId = {}, renders = 0, renderMs = 0, decodes = 0, decodeMs = 0, firstMs = {} }
end

return A
