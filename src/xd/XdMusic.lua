-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: STREAMED MUSIC (round 5).
--
-- XD has no sequenced songs: each song is an I_SF stream (Xd5Import keeps the
-- 0xC0-byte header + the data as read: data/generated/xd_music5/<name>.isf).
-- The header (docs/xd/FORMATS.md "Round 5: music"):
--   +0x00 "I_SF"   +0x08 u32 the sample rate   +0x0C u32 samples
--   +0x10 u32 the end (nibble address)         +0x14 u32 channels
--   +0x18 u32 the interleave (bytes a channel a block, 0x8000)
--   +0x1C u32 loops (0 / 1)   +0x20 u32 the loop start (nibble address)
--   +0x28 u32 the loop end (nibble address)
--   +0x40 + 0x40 c: channel c's DSP-ADPCM record: 16 s16 coefficients, u16
--   gain, u16 the first frame's predictor/scale, s16 hist1, s16 hist2, then the
--   loop frame's predictor/scale, hist1, hist2.
-- The data: blocks of `interleave` bytes, channel 0's block, channel 1's ...;
-- 8-byte frames (a header byte: predictor << 4 | scale, then 14 nibbles).
-- A nibble address counts 16 a frame, the first sample at nibble 2.
--
-- Play: the decoder runs a few frames ahead into a love QueueableSource (no
-- big PCM in memory: one block at a time). A song without the loop flag loops
-- from its start (RECONSTRUCTED: the title's song has no loop flag and plays on).
-- Pure decode (no love.*): XdMusic.open(bytes) + :decode(n) for the tests.

local M = {}
M.__index = M

M.CHUNK = 4096        -- samples a queued buffer
M.BUFFERS = 23        -- xdaud1: ~3 s queued ahead (was 4 = 0.64 s): the probe (kit xd/audio1) saw the stream starve 14 times in one opening run, each on a main-thread stall > 0.6 s (room / battle loads; decode itself 0.06 ms an update)
M.VOLUME = 0.55       -- under the effects (the Colosseum mix's music level)
M.FADE = 1.2          -- seconds (fadeOut's default)
M.FADE_IN = false     -- xdaud1: no fade-in on a song start (Dolphin DSP dump: full level from the start)
M.ONCE = true         -- xdaud1: a stream without the loop flag plays once (see open)

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); return a * 256 + b end
local function s16(s, o) local v = u16(s, o); return v >= 0x8000 and v - 0x10000 or v end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function nibToSample(n) return math.floor(n / 16) * 14 + math.max(0, n % 16 - 2) end

-- bytes (header .. data) -> a stream decoder or nil, why
function M.open(bytes)
  if type(bytes) ~= "string" or #bytes < 0xC0 or bytes:sub(1, 4) ~= "I_SF" then return nil, "not an I_SF stream" end
  local h = { rate = u32(bytes, 8), samples = u32(bytes, 0x0C), endNib = u32(bytes, 0x10), channels = u32(bytes, 0x14),
    interleave = u32(bytes, 0x18), loop = u32(bytes, 0x1C) ~= 0, loopNib = u32(bytes, 0x20), loopEndNib = u32(bytes, 0x28) }
  if h.channels < 1 or h.channels > 2 or h.interleave < 8 or h.rate < 8000 then return nil, "unexpected I_SF header" end
  local s = setmetatable({ bytes = bytes, h = h, ch = {} }, M)
  for c = 0, h.channels - 1 do
    local o = 0x40 + c * 0x40
    local coef = {}
    for k = 0, 15 do coef[k] = s16(bytes, o + k * 2) end
    s.ch[c] = { coef = coef, h1 = s16(bytes, o + 0x24), h2 = s16(bytes, o + 0x26),
      lh1 = s16(bytes, o + 0x2A), lh2 = s16(bytes, o + 0x2C) }
  end
  s.total = h.samples
  s.loopAt = h.loop and nibToSample(h.loopNib) or 0
  s.loopEnd = h.loop and math.min(h.samples, nibToSample(h.loopEndNib) + 1) or h.samples
  s.pos = 0 -- the next sample
  s.once = not h.loop and M.ONCE or nil -- xdaud1: a stream without the loop flag plays once (the opening's stm_bgm_title ends ~55 s in the Dolphin DSP dump)
  return s
end

-- the data offset of byte b of channel c's ADPCM
function M:offset(c, b)
  local il, n = self.h.interleave, self.h.channels
  return 0xC0 + (math.floor(b / il) * n + c) * il + b % il
end

-- decode one frame of channel c holding sample p into out[] (14 samples)
local frameBuf = {}
function M:frame(c, fi)
  local st = self.ch[c]
  local o = self:offset(c, fi * 8)
  local hb = byte(self.bytes, o + 1) or 0
  local pred, scale = math.floor(hb / 16) % 8, 2 ^ (hb % 16)
  local c1, c2 = st.coef[pred * 2], st.coef[pred * 2 + 1]
  local h1, h2 = st.h1, st.h2
  for k = 0, 13 do
    local b = byte(self.bytes, o + 2 + math.floor(k / 2)) or 0
    local nib = (k % 2 == 0) and math.floor(b / 16) or b % 16
    if nib >= 8 then nib = nib - 16 end
    local v = math.floor((nib * scale * 2048 + 1024 + c1 * h1 + c2 * h2) / 2048) -- an arithmetic >> 11
    if v > 32767 then v = 32767 elseif v < -32768 then v = -32768 end
    frameBuf[k] = v
    h2, h1 = h1, v
  end
  st.h1, st.h2 = h1, h2
  return frameBuf
end

-- decode up to n sample frames (interleaved by channel) into a Lua array,
-- advancing and looping; whole ADPCM frames are decoded, the samples past n wait
-- in self.pend for the next call. Returns the array and the count of sample frames.
function M:decode(n, into)
  local out = into or {}
  local nc = self.h.channels
  local got = 0
  local pend = self.pend
  while got < n do
    if pend and pend.i <= pend.n then
      for c = 0, nc - 1 do out[got * nc + c + 1] = pend[c][pend.i] end
      pend.i = pend.i + 1
      got = got + 1
    else
      if self.once and self.pos >= self.loopEnd then self.ended = true; break end -- xdaud1: the end of a one-shot stream
      if self.pos >= self.loopEnd then
        -- the loop: the loop frame's history from the header (the start's when it loops
        -- from 0), then skip into the frame
        self.pos = self.loopAt
        for c = 0, nc - 1 do
          local st, o = self.ch[c], 0x40 + c * 0x40
          if self.loopAt == 0 then st.h1, st.h2 = s16(self.bytes, o + 0x24), s16(self.bytes, o + 0x26)
          else st.h1, st.h2 = st.lh1, st.lh2 end
        end
      end
      local fi = math.floor(self.pos / 14)
      local k0 = self.pos % 14
      local last = math.min(13, self.loopEnd - 1 - fi * 14)
      pend = pend or { [0] = {}, [1] = {} }
      for c = 0, nc - 1 do
        local fr = self:frame(c, fi)
        local dst = pend[c]
        for k = k0, last do dst[k - k0 + 1] = fr[k] end
      end
      pend.i, pend.n = 1, last - k0 + 1
      self.pos = fi * 14 + last + 1
      self.pend = pend
    end
  end
  return out, got
end

-- ---- the player (love.audio) -------------------------------------------------------------
local P = { cur = nil, src = nil, name = nil, vol = 1, fade = nil }
M.player = P
-- xdaud2: the feeder thread (XdMusicThread) when love.thread works; the main-thread feeder below otherwise
M.THREAD = true
M.stats = { under = 0 }
local WORKER = { worker = true }
M.WORKER = WORKER
-- (the stream's level now, Sound Mono on?) - the same product the main-thread path sets on its source
function M.levels()
  local okV, mv = pcall(function() return require("src.colosseum.ColoAudioMix").musicVolume() end)
  local g22 = 1; pcall(function() g22 = require("src.xd.Xd22Settings").musicGain() end)
  local mono = false; pcall(function() mono = require("src.xd.Xd22Settings").opt("soundMode") == "mono" end)
  local v = M.VOLUME * (P.vol or 1) * (P.gain or 1) * ((okV and type(mv) == "number") and mv or 1) * g22 -- xdaud2: P.gain = the call's volume
  return math.floor(v * 1000 + 0.5) / 1000, mono
end

local function doc(cache)
  local ok, d = pcall(require("src.xd.Xd5Import").load, cache)
  return ok and d or nil
end

-- the stream a sound id names (nil: not a song in this cache)
function M.streamOf(cache, soundId)
  local d = doc(cache)
  local k = d and d.sounds and d.sounds[soundId]
  local st = k and d.streams and d.streams[k]
  return st, k
end

local function makeSource(dec)
  if not (love and love.audio and love.audio.newQueueableSource) then return nil end
  local ok, src = pcall(love.audio.newQueueableSource, dec.h.rate, 16, dec.h.channels, M.BUFFERS + 1)
  return ok and src or nil
end

-- play sound id's song (keeps a song already playing); returns true when it plays
-- xdaud2: vol = the call's volume byte (0x801861C4: 0xFF -> 0x7F for a stream row, clamped to 0x7F; level vol / 0x7F)
function M.gainOf(vol)
  vol = tonumber(vol)
  if not vol or vol % 256 == 0xFF or vol % 256 == 0 then return 1 end -- 0: treated as "not given" (a missing argument reads 0)
  vol = vol % 256
  return math.min(vol, 0x7F) / 0x7F
end
function M.play(cache, soundId, vol)
  local st, k = M.streamOf(cache, soundId)
  if not st then return false end
  if P.name == st.name and P.src then P.gain = M.gainOf(vol); return true end
  local okR, bytes = pcall(cache.read, cache, st.path)
  if not okR or not bytes then return false end
  local dec = M.open(bytes)
  if not dec then return false end
  local d = doc(cache) -- xdaud1: one-shot streams only on a cache mapped by the game's stream table (an older cache's title song is stm_bgm_title, which has no loop flag)
  if dec.once and not (d and d.streamRule == "table") then dec.once = nil end
  M.stop()
  P.gain = M.gainOf(vol) -- xdaud2
  if M.THREAD and require("src.xd.XdMusicThread").start(M.CHUNK, M.BUFFERS) then -- xdaud2: the feeder thread owns the source
    P.gen = (P.gen or 0) + 1
    P.cur, P.src, P.name, P.id, P.stream, P.vol, P.fade, P.sent = dec, WORKER, st.name, soundId, k, M.FADE_IN and 0 or 1, M.FADE_IN and { to = 1, rate = 1 / M.FADE } or nil, nil
    local v, mono = M.levels()
    require("src.xd.XdMusicThread").send({ op = "play", bytes = bytes, gen = P.gen, once = dec.once or false, vol = v, mono = mono })
    P.sent = v .. (mono and "m" or "s")
    return true
  end
  local src = makeSource(dec)
  if not src then return false end
  P.cur, P.src, P.name, P.id, P.stream, P.vol = dec, src, st.name, soundId, k, M.FADE_IN and 0 or 1 -- xdaud1: the game starts a song at full level (title / opening calls pass 0 as 0x80183744's r4; the DSP dump's level is flat from the first 100 ms)
  P.fade = M.FADE_IN and { to = 1, rate = 1 / M.FADE } or nil -- xdaud1
  P.buf = {}
  M.update(0)
  pcall(src.play, src)
  return true
end

function M.stop()
  if P.src == WORKER then require("src.xd.XdMusicThread").send({ op = "stop" }) -- xdaud2
  elseif P.src then pcall(P.src.stop, P.src) end
  P.cur, P.src, P.name, P.id, P.stream, P.fade = nil, nil, nil, nil, nil, nil
end

-- fade out and stop (a script's stop / a scene's silence)
function M.fadeOut(secs)
  if P.src then P.fade = { to = 0, rate = 1 / math.max(0.05, secs or M.FADE), stop = true } end
end

function M.update(dt)
  local src, dec = P.src, P.cur
  if not (src and dec) then return end
  if P.fade then
    local f = P.fade
    if P.vol < f.to then P.vol = math.min(f.to, P.vol + f.rate * dt) else P.vol = math.max(f.to, P.vol - f.rate * dt) end
    if P.vol == f.to then P.fade = nil; if f.stop then M.stop(); return end end
  end
  if src == WORKER then -- xdaud2: the thread feeds; here only the level, the status and a one-shot's end
    local T = require("src.xd.XdMusicThread")
    local v, mono = M.levels()
    local key = v .. (mono and "m" or "s")
    if key ~= P.sent then P.sent = key; T.send({ op = "vol", v = v, mono = mono }) end
    local m = T.poll()
    if m and m.gen == P.gen then
      if m.pos then dec.pos = m.pos end
      if m.under then M.stats.under = m.under end
      if m.ended then M.stop() end
    end
    return
  end
  local okV, mv = pcall(function() return require("src.colosseum.ColoAudioMix").musicVolume() end)
  local g22 = 1; pcall(function() g22 = require("src.xd.Xd22Settings").musicGain() end) -- xd20 (r22 menus): OPTIONS > MUSIC VOLUME (XD's own stream)
  pcall(src.setVolume, src, M.VOLUME * P.vol * ((okV and type(mv) == "number") and mv or 1) * g22)
  local free = src:getFreeBufferCount()
  local nc = dec.h.channels
  if dec.ended then -- xdaud1: a one-shot stream: stop once its last buffer has played
    if free >= M.BUFFERS + 1 or not src:isPlaying() then M.stop() end
    return
  end
  while free > 0 do
    local arr, n = dec:decode(M.CHUNK, P.buf)
    if n <= 0 then break end -- xdaud1
    local sd = love.sound.newSoundData(n, dec.h.rate, 16, nc)
    local ffi = require("ffi")
    local p = ffi.cast("int16_t*", sd:getFFIPointer())
    for i = 0, n * nc - 1 do p[i] = arr[i + 1] end
    if nc == 2 then pcall(function() sd = require("src.xd.Xd22Settings").mixChunk(sd) end) end -- xd20 (r22 menus): OPTIONS > Sound Mono (the disc's row) folds the stream
    src:queue(sd)
    free = free - 1
  end
  if not src:isPlaying() then pcall(src.play, src) end
end

function M.status()
  return P.name and ("%s (sound %s, stream %s) at %.1f s"):format(P.name, tostring(P.id), tostring(P.stream), P.cur and P.cur.pos / P.cur.h.rate or 0) or "none"
end

return M
