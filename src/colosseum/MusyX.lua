-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MUSYX SOUND BANKS (round 14). No love.* here.
--
-- Colosseum's sound is Factor 5's MusyX (FORMATS.md "Sound"). Per bank:
--
--   sdir  32-byte rows until id 0xFFFF: +0x00 u16 sample id, +0x04 u32 the
--         offset in the .samp, +0x0C u8 the root note, +0x0E u16 the rate,
--         +0x10 u32 (low 24 bits) the sample count (top 8: the format,
--         0 = DSP-ADPCM), +0x14 / +0x18 u32 loop start / length (samples),
--         +0x1C u32 the offset of the sample's ADPCM record in the sdir:
--         u16 bytes per frame, u8 predictor/scale, u8 loop p/s, s16 hist2,
--         s16 hist1, 8 x 2 s16 coefficients
--   samp  DSP-ADPCM: 8-byte frames (a header byte: predictor << 4 | scale
--         exponent, then 14 signed nibbles)
--   proj  groups (u32 the group's end, u16 id, u16 type 0 song / 1 sfx, eight
--         u32 offsets in the group); an sfx group's +0x1C offset: u16 count,
--         2 pad, 10-byte rows (u16 sfx id, u16 macro id, u8 priority, u8
--         max voices, u8 velocity, u8 pan, u8 key, pad)
--   pool  u32 offsets: macros, tables, keymaps, layers; a macro: u32 size,
--         u16 id, 2 pad, 8-byte commands. A command is two big-endian u32
--         words whose bytes are read low byte first (the op is byte 0)
--
-- The macro commands the sound effects use (counted over the effect banks):
--   0x00 end, 0x01 stop, 0x05 loop (keyOff, random, sampleEnd, u16 step,
--   u16 times), 0x07 wait ms (keyOff, random, sampleEnd, absolute, msSwitch,
--   u16 ms; 0xFFFF = forever), 0x08 play macro (s8 add note, u16 macro, u16
--   step), 0x0D scale volume, 0x0E panning, 0x0F envelope / 0x14 fade in
--   (s8 scale, s8 add, u16 table, msSwitch, u16 ms), 0x10 start sample (u16
--   sample, mode, u32 offset), 0x11 stop sample, 0x17 random note (lo,
--   detune, hi), 0x18 add note, 0x19 set note (key, s8 detune), 0x28 trap
--   event, 0x40 volume select (controller, s16 scale %); the rest (vibrato,
--   sweeps, ADSR tables, reverb / surround selects, age counters, messages)
--   is not rendered (approximation, listed in FORMATS.md).
--
-- render(): a macro's timeline mixed to mono 16-bit at OUT_RATE: each voice
-- resampled by 2^((note - root + detune/100) / 12) * rate / OUT_RATE (linear),
-- its volume (velocity, volume select, scale, envelopes) as linear ramps.

local M = {}

M.OUT_RATE = 32000      -- the GameCube DSP's output rate
M.MAX_STEPS = 1024      -- per macro run (iteration cap)
M.MAX_DEPTH = 6         -- nested play-macro calls
M.MAX_SECONDS = 6       -- one render's length cap (a looping effect: head + one loop)
M.LOOP_MIN_SECONDS = 1  -- an infinite macro loop is unrolled to at least this long
M.GAIN = 0.9

local byte, floor = string.byte, math.floor

local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s16v(v) if v >= 0x8000 then return v - 0x10000 end return v end
local function s8v(v) if v >= 0x80 then return v - 0x100 end return v end
M.u16, M.u32 = u16, u32

-- ---- sample directory -------------------------------------------------------------
function M.sdir(s)
  local out, n = {}, 0
  if type(s) ~= "string" then return out, 0 end
  for o = 0, #s - 0x20, 0x20 do
    local id = u16(s, o)
    if id == 0xFFFF then break end
    local cnt = u32(s, o + 0x10)
    local a = u32(s, o + 0x1C)
    local rec = { id = id, off = u32(s, o + 4), root = byte(s, o + 0x0C + 1) or 60,
      rate = u16(s, o + 0x0E), n = cnt % 0x1000000, fmt = floor(cnt / 0x1000000),
      ls = u32(s, o + 0x14), ll = u32(s, o + 0x18) }
    if a and a + 0x28 <= #s then
      rec.ps, rec.h2, rec.h1 = byte(s, a + 3), s16v(u16(s, a + 4)), s16v(u16(s, a + 6))
      local c = {}
      for i = 0, 15 do c[i + 1] = s16v(u16(s, a + 8 + 2 * i)) end
      rec.coef = c
    end
    out[id] = rec
    n = n + 1
  end
  return out, n
end

-- ---- project (sound-effect groups; song groups are kept by id) ---------------------
function M.proj(s)
  local groups = {}
  local o, guard = 0, 0
  while s and o + 0x28 <= #s and guard < 256 do
    guard = guard + 1
    local stop = u32(s, o)
    if stop == 0xFFFFFFFF or stop <= o then break end
    local g = { id = u16(s, o + 4), type = u16(s, o + 6), at = o, offs = {} }
    for i = 0, 7 do g.offs[i + 1] = u32(s, o + 8 + 4 * i) end
    if g.type == 1 then
      local p = o + g.offs[6]
      local n = u16(s, p) or 0
      g.sfx = {}
      for i = 0, n - 1 do
        local q = p + 4 + 10 * i
        if q + 10 > #s then break end
        g.sfx[u16(s, q)] = { macro = u16(s, q + 2), prio = byte(s, q + 5), maxv = byte(s, q + 6),
          vel = byte(s, q + 7), pan = byte(s, q + 8), key = byte(s, q + 9) }
      end
    end
    groups[#groups + 1] = g
    o = stop
  end
  return groups
end

-- ---- pool: macros as offsets into the raw bytes ------------------------------------
function M.pool(s)
  local p = { raw = s, macros = {}, count = 0 }
  if type(s) ~= "string" or #s < 16 then return p end
  local o, guard = u32(s, 0), 0
  p.tables = u32(s, 4)
  while o and o > 0 and o + 8 <= #s and guard < 20000 do
    guard = guard + 1
    local size = u32(s, o)
    if size == 0xFFFFFFFF or size < 8 then break end
    p.macros[u16(s, o + 4)] = { at = o + 8, n = floor((size - 8) / 8) }
    p.count = p.count + 1
    o = o + size
  end
  return p
end

-- command k (0-based) of a macro: op, then bytes 1..7 (low byte first per word)
function M.cmd(pool, m, k)
  local o = m.at + 8 * k
  local s = pool.raw
  local w0, w1, w2, w3, w4, w5, w6, w7 = byte(s, o + 1, o + 8)
  return w3, w2, w1, w0, w7, w6, w5, w4
end

-- ---- DSP-ADPCM ----------------------------------------------------------------------
-- decode(samp bytes, sample record[, into]) -> array of n signed 16-bit values (1-based)
function M.decode(samp, rec, into)
  local out = into or {}
  local n, c = rec.n or 0, rec.coef
  if not c or rec.fmt ~= 0 then return out, 0 end
  local h1, h2 = rec.h1 or 0, rec.h2 or 0
  local o = rec.off or 0
  local k = 0
  local frames = floor((n + 13) / 14)
  for _ = 1, frames do
    local hdr = byte(samp, o + 1)
    if not hdr then break end
    local scale = 2 ^ (hdr % 16) * 2048
    local idx = floor(hdr / 16) % 8
    local c1, c2 = c[idx * 2 + 1], c[idx * 2 + 2]
    for b = 2, 8 do
      local v = byte(samp, o + b)
      for half = 1, 2 do
        if k >= n then break end
        local nib
        if half == 1 then nib = floor(v / 16) else nib = v % 16 end
        if nib >= 8 then nib = nib - 16 end
        local x = floor((nib * scale + 1024 + c1 * h1 + c2 * h2) / 2048)
        if x > 32767 then x = 32767 elseif x < -32768 then x = -32768 end
        k = k + 1
        out[k] = x
        h2, h1 = h1, x
      end
    end
    o = o + 8
  end
  return out, k
end

-- ---- a macro's timeline ---------------------------------------------------------------
-- bank = { samples, pool }; returns { voices = { {s, t0, t1|nil, note, det, vol, env = {...}} },
-- loop = { from = ms, period = ms } | nil, ops = { [op] = count } }
local function sampleMs(bank, sid, note, det)
  local r = bank.samples[sid]
  if not r or not r.rate or r.rate == 0 then return 0, false end
  local ratio = 2 ^ (((note or 60) - (r.root or 60) + (det or 0) / 100) / 12)
  local ms = r.n / (r.rate * ratio) * 1000
  return ms, (r.ll or 0) > 0, r
end

function M.timeline(bank, macroId, key, vel)
  local tl = { voices = {}, ops = {}, steps = 0 }
  local pool = bank.pool
  local function run(mid, step, t, note, depth, volBase)
    local m = pool.macros[mid]
    if not m or depth > M.MAX_DEPTH then return end
    local cur = nil -- the voice this context is sounding
    local vol, det, scale = volBase, 0, 1
    local seen = {}
    local loopsLeft = {}
    local k = step
    local guard = 0
    local function stopCur(at)
      if cur and not cur.t1 then cur.t1 = at end
      cur = nil
    end
    while k < m.n do
      guard = guard + 1
      tl.steps = tl.steps + 1
      if guard > M.MAX_STEPS then tl.gaveUp = ("macro 0x%x: %d steps"):format(mid, guard); break end
      if t > M.MAX_SECONDS * 1000 then tl.capped = true; break end
      seen[k] = seen[k] or t
      local op, b1, b2, b3, b4, b5, b6, b7 = M.cmd(pool, m, k)
      tl.ops[op] = (tl.ops[op] or 0) + 1
      k = k + 1
      if op == 0x00 or op == 0x01 then
        -- end of the macro: a voice still waiting for its sample's end keeps it
        if cur and not cur.t1 and op == 0x01 then cur.t1 = t end
        return
      elseif op == 0x10 then
        stopCur(t)
        local sid = b1 + b2 * 256
        cur = { s = sid, t0 = t, note = note, det = det, vol = vol * scale, env = {} }
        tl.voices[#tl.voices + 1] = cur
      elseif op == 0x11 then
        stopCur(t)
      elseif op == 0x19 then
        note, det = b1, s8v(b2)
        if cur then cur.note, cur.det = note, det end
      elseif op == 0x18 then
        note = note + s8v(b1)
      elseif op == 0x17 then
        local lo, hi = b1, b3
        if hi < lo then lo, hi = hi, lo end
        note = floor((lo + hi) / 2) -- a fixed pick: the render is cached
      elseif op == 0x40 then
        if b1 == 7 then vol = volBase * math.max(0, s16v(b2 + b3 * 256)) / 100 end
        if cur then cur.vol = vol * scale end
      elseif op == 0x0D then
        scale = b1 / 127
        if cur then cur.vol = vol * scale end
      elseif op == 0x0F or op == 0x14 then
        local ms = b5 ~= 0 and (b6 + b7 * 256) or (b6 + b7 * 256) * 5 -- ticks: approx
        local target = math.max(0, math.min(1, (s8v(b1) + s8v(b2)) / 127))
        if cur then
          if op == 0x14 then cur.env[#cur.env + 1] = { t = t, v = 0 } end
          cur.env[#cur.env + 1] = { t = t + ms, v = target, from = t }
        end
      elseif op == 0x07 or op == 0x04 then
        local ms = b6 + b7 * 256
        local forever = ms == 0xFFFF
        if op == 0x04 then ms = ms * 5 end
        local d = forever and math.huge or ms
        if b4 ~= 0 then d = math.max(0, ms - (t - 0)) end -- absolute
        if b3 ~= 0 and cur then
          local len, loops = sampleMs(bank, cur.s, cur.note, cur.det)
          if loops then
            -- a looping sample waited on: sound until stopped
            if forever then
              tl.loop = tl.loop or { voice = cur, from = t }
              return
            end
          else
            local left = math.max(0, cur.t0 + len - t)
            if left < d then d = left end
          end
        end
        if d == math.huge then
          -- waits for a key off: the effect sounds until it is stopped
          tl.sustain = true
          return
        end
        t = t + d
      elseif op == 0x08 then
        local child = b2 + b3 * 256
        run(child, b4 + b5 * 256, t, note + s8v(b1), depth + 1, volBase)
      elseif op == 0x05 then
        local times = b6 + b7 * 256
        local to = b4 + b5 * 256
        if times == 0xFFFF then
          -- an endless loop: unroll it to LOOP_MIN_SECONDS, mark the period
          local from = seen[to] or t
          local period = t - from
          if period <= 0 then return end
          if not tl.loop then tl.loop = { from = from, period = period } end
          if t - from >= M.LOOP_MIN_SECONDS * 1000 or t > M.MAX_SECONDS * 1000 or guard > M.MAX_STEPS - 16 then
            tl.loop.period = t - from
            stopCur(t)
            return
          end
          k = to
        else
          loopsLeft[k] = (loopsLeft[k] or times) - 1
          if loopsLeft[k] >= 0 then k = to else loopsLeft[k] = nil end
        end
      elseif op == 0x06 then
        local tgt = b2 + b3 * 256
        if tgt == mid then k = b4 + b5 * 256 else run(tgt, b4 + b5 * 256, t, note, depth + 1, volBase); return end
      end
    end
  end
  run(macroId, 0, 0, key or 60, 0, (vel or 127) / 127)
  return tl
end

-- ---- mixing -----------------------------------------------------------------------------
-- getPcm(sid) -> pcm array, count. Returns { pcm = array (1-based numbers), n, loopFrom (sample) | nil }
function M.render(bank, tl, getPcm, outRate)
  outRate = outRate or M.OUT_RATE
  local msToS = outRate / 1000
  local endMs = 0
  local loopFrom, loopTo
  if tl.loop and tl.loop.voice then
    -- a looping sample: render its head + one loop
    local v = tl.loop.voice
    local r = bank.samples[v.s]
    if r and r.rate and r.rate > 0 then
      local ratio = 2 ^ (((v.note or 60) - (r.root or 60) + (v.det or 0) / 100) / 12)
      local per = r.rate * ratio / 1000
      loopFrom = v.t0 + r.ls / per
      loopTo = v.t0 + (r.ls + r.ll) / per
      v.loopFrom = r.ls
    end
  elseif tl.loop then
    loopFrom, loopTo = tl.loop.from, tl.loop.from + tl.loop.period
  end
  for _, v in ipairs(tl.voices) do
    local len = sampleMs(bank, v.s, v.note, v.det)
    v.stop = v.t1 or (v.t0 + len)
    if v.loopFrom then v.stop = loopTo end
    if loopTo and v.stop > loopTo then v.stop = loopTo end
    if v.stop > endMs then endMs = v.stop end
  end
  if loopTo then endMs = loopTo end
  endMs = math.min(endMs, M.MAX_SECONDS * 1000)
  local total = math.max(1, floor(endMs * msToS + 0.5))
  local mix = {}
  for i = 1, total do mix[i] = 0 end
  for _, v in ipairs(tl.voices) do
    local r = bank.samples[v.s]
    local pcm, n = getPcm(v.s)
    if r and pcm and n and n > 1 and r.rate and r.rate > 0 then
      local ratio = 2 ^ (((v.note or 60) - (r.root or 60) + (v.det or 0) / 100) / 12)
      local step = r.rate * ratio / outRate
      local i0 = floor(v.t0 * msToS) + 1
      local i1 = math.min(total, floor(v.stop * msToS))
      local pos = 0
      local lend = (r.ll or 0) > 0 and (r.ls + r.ll) or n
      local lstart = r.ls or 0
      -- the envelope: (time, value) points, linear between
      local env = v.env
      local function envAt(ms)
        local lastV = 1
        for _, p in ipairs(env) do
          local from = p.from or p.t
          if ms < from then return lastV end
          if ms < p.t then return lastV + (p.v - lastV) * (ms - from) / math.max(1e-6, p.t - from) end
          lastV = p.v
        end
        return lastV
      end
      local g = (v.vol or 1) * M.GAIN
      local VL = M.volumeLaw -- audio1: the game's squared volume table (ColoAmbience sets it), nil = round 14's linear
      local hasEnv = #env > 0
      local e = 1
      local ge = VL and VL(v.vol or 1) * M.GAIN or g -- audio1
      for i = i0, i1 do
        if hasEnv and (i - i0) % 64 == 0 then e = envAt((i - 1) / msToS); if VL then ge = VL((v.vol or 1) * e) * M.GAIN end end -- audio1: the law on volume x envelope
        local ip = floor(pos)
        if ip >= lend - 1 then
          if (r.ll or 0) > 0 then pos = pos - (lend - lstart); ip = floor(pos) else break end
        end
        local a = pcm[ip + 1] or 0
        local b = pcm[ip + 2] or a
        local x = a + (b - a) * (pos - ip)
        mix[i] = mix[i] + x * (VL and ge or g * e) -- audio1: was x * g * e
        pos = pos + step
      end
    end
  end
  for i = 1, total do
    local x = floor(mix[i] + 0.5)
    if x > 32767 then x = 32767 elseif x < -32768 then x = -32768 end
    mix[i] = x
  end
  local out = { pcm = mix, n = total, rate = outRate }
  if loopFrom then out.loopFrom = math.max(0, math.min(total - 1, floor(loopFrom * msToS))) end
  out.sustain = tl.sustain
  return out
end

-- ---- the game's sound table (common_rel, r13 - 0x7874) --------------------------------
-- 12-byte rows: +0 flags (0x80 an effect), +1 the MusyX group, +4 u16 the effect / song id
M.TABLE_SLOT = 0x80480820 - 0x7874
M.TABLE_ROW = 12

function M.soundTable(relBytes)
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(relBytes)
  if not m then return nil end
  local tabs = Rel.prologTables(m)
  local off, n = Rel.table(m, tabs, M.TABLE_SLOT)
  if not off or not n or n <= 0 or n > 8192 or off + n * 12 > #m.raw then return nil end
  local s = m.raw
  local rows = {}
  for i = 0, n - 1 do
    local o = off + i * 12
    rows[i] = { f = byte(s, o + 1), g = byte(s, o + 2), a = byte(s, o + 3), b = byte(s, o + 4), id = u16(s, o + 4) }
  end
  return rows, n
end

return M
