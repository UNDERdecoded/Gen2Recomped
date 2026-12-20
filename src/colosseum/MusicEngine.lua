-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MUSIC ENGINE (round 15): one song at a time, rendered in chunks.
--
-- Runs inside the music thread (MusicThread.lua) or, where threads are
-- missing, on the main thread (ColosseumMusic's fallback). Messages:
--   { cmd = "bank", name, blob }            a .bnk (SoundImport.pack) once
--   { cmd = "play", gen, bank, song, songId, group }   start a song
--   { cmd = "stop" }
-- chunk(frames) -> interleaved stereo 16-bit in a SoundData (love.sound)
-- or a Lua array (no love), plus the render time. Decoded samples are kept
-- per bank (ADPCM -> Lua numbers) up to PCM_CAP samples, then dropped.
--
-- Round 16: "play" may carry the game's synth laws (law = MusyXLaw.read at
-- import, colosseum_music.lua's law). Sample storage (PCM_MODE "auto"): with
-- the JIT on, int16 FFI arrays (2 bytes a sample, reads as fast as tables
-- once compiled; every reachable sample decoded before the song starts);
-- with the JIT off (phones), Lua numbers (an FFI read is ~2x the synth's
-- cost there, measured) decoded on first use only (~30 % fewer kept).

local MusyX = require("src.colosseum.MusyX")
local Song = require("src.colosseum.MusyXSong")
local Y = require("src.colosseum.MusyXSynth")

local E = {}
E.__index = E

E.PCM_CAP = 6000000   -- decoded samples kept (8 bytes each as Lua numbers)
E.PCM_MODE = "auto"   -- "auto" | "ffi" | "table"

local ffiOk, ffi = pcall(require, "ffi")
function E.pcmMode()
  if E.PCM_MODE == "table" or not ffiOk then return "table" end
  if E.PCM_MODE == "ffi" then return "ffi" end
  local on = jit and jit.status and jit.status()
  return on and "ffi" or "table"
end

local function now()
  if love and love.timer then return love.timer.getTime() end
  return os.clock()
end

function E.new()
  return setmetatable({ banks = {}, player = nil, gen = 0, stats = { chunks = 0, renderMs = 0, decodeMs = 0, decoded = 0 } }, E)
end

local function unpackBnk(b)
  if type(b) ~= "string" or b:sub(1, 4) ~= "CSB1" then return nil end
  local n = {}
  for i = 0, 3 do n[i + 1] = MusyX.u32(b, 4 + 4 * i) end
  local o, parts = 20, {}
  for i = 1, 4 do parts[i] = b:sub(o + 1, o + n[i]); o = o + n[i] end
  return parts[1], parts[2], parts[3], parts[4]
end

function E:addBank(name, blob)
  local sdir, proj, pool, samp = unpackBnk(blob)
  if not sdir then return false, "bad bank " .. tostring(name) end
  local bank = { name = name, samples = MusyX.sdir(sdir), pool = MusyX.pool(pool), samp = samp, pcm = {}, kept = 0 }
  bank.info = Y.music(proj, bank.pool)
  local stats = self.stats
  function bank.pcmOf(sid)
    local c = bank.pcm[sid]
    if c then return c[1], c[2] end
    local r = bank.samples[sid]
    if not r then return nil end
    if bank.kept > E.PCM_CAP then bank.pcm, bank.kept = {}, 0; stats.keptBytes = 0 end
    local t0 = now()
    local into
    local ffiMode = E.pcmMode() == "ffi"
    if ffiMode then into = ffi.new("int16_t[?]", (r.n or 0) + 4) end
    local p, n = MusyX.decode(bank.samp, r, into)
    stats.decodeMs = stats.decodeMs + (now() - t0) * 1000
    stats.decoded = stats.decoded + n
    bank.pcm[sid] = { p, n }
    bank.kept = bank.kept + (ffiMode and n / 4 or n)
    stats.keptBytes = (stats.keptBytes or 0) + n * (ffiMode and 2 or 8)
    return p, n
  end
  self.banks[name] = bank
  return true
end

function E:handle(msg)
  if type(msg) ~= "table" then return end
  if msg.cmd == "bank" then
    return self:addBank(msg.name, msg.blob)
  elseif msg.cmd == "play" then
    local bank = self.banks[msg.bank]
    if not bank then self.err = "no bank " .. tostring(msg.bank); return false, self.err end
    local song, why = Song.parse(msg.song)
    if not song then self.err = why; return false, why end
    local gi = 1
    for i, g in ipairs(bank.info.groups) do if g.id == msg.group then gi = i end end
    local grp = bank.info.groups[gi]
    if not grp then self.err = "no song group"; return false, self.err end
    local t0 = now()
    if E.pcmMode() == "ffi" then
      for sid in pairs(Y.samplesFor(bank, bank.info, grp, song, msg.songId)) do bank.pcmOf(sid) end
    end
    self.prepMs = (now() - t0) * 1000
    self.player = Y.newPlayer(bank, bank.info, song, msg.songId, gi, type(msg.law) == "table" and msg.law or self.law)
    self.gen = msg.gen or (self.gen + 1)
    self.songId = msg.songId
    self.err = nil
    return true
  elseif msg.cmd == "skip" then if self.player and (tonumber(msg.frames) or 0) > 0 then self.player:render(math.floor(msg.frames), function() end) end; return true -- plus18: the song's first frames rendered and dropped (COLOSSEUM+ prologue: the opening movie joined mid-way)
  elseif msg.cmd == "law" then
    self.law = type(msg.law) == "table" and msg.law or nil
    return true
  elseif msg.cmd == "stop" then
    self.player = nil
    return true
  end
end

-- render `frames` stereo frames; returns (SoundData | array, ms) or nil when idle
function E:chunk(frames)
  local pl = self.player
  if not pl then return nil end
  local t0 = now()
  local sd, ptr, arr
  if love and love.sound then
    sd = love.sound.newSoundData(frames, Y.RATE, 16, 2)
    local ok, ffi = pcall(require, "ffi")
    if ok and sd.getFFIPointer then ptr = ffi.cast("int16_t*", sd:getFFIPointer()) end
  else
    arr = {}
  end
  pl:render(frames, function(L, R, n, at)
    for i = 1, n do
      local l, r = L[i], R[i]
      l = l - l % 1
      r = r - r % 1
      if l > 32767 then l = 32767 elseif l < -32768 then l = -32768 end
      if r > 32767 then r = 32767 elseif r < -32768 then r = -32768 end
      local j = (at + i - 1) * 2
      if ptr then ptr[j], ptr[j + 1] = l, r
      elseif sd then sd:setSample(at + i - 1, 1, l / 32768); sd:setSample(at + i - 1, 2, r / 32768)
      else arr[j + 1], arr[j + 2] = l, r end
    end
  end)
  local ms = (now() - t0) * 1000
  self.stats.chunks = self.stats.chunks + 1
  self.stats.renderMs = self.stats.renderMs + ms
  if pl:ended() then self.player = nil; self.ended = true end
  return sd or arr, ms
end

return E
