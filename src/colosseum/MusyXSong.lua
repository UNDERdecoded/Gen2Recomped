-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MUSYX SONGS AND THEIR SEQUENCER (round 15). No love.* here.
--
-- A song (bgm_archive type 0x08, FORMATS.md "Sound"), big-endian:
--   +0x00 u32 track table, +0x04 region table, +0x08 channel map,
--   +0x0C tempo table, +0x10 u32 the first tempo (BPM), +0x14 (not read)
--   track table: 64 u32 offsets (0 = no track); a track's rows (12 bytes):
--     u32 start tick, u8 x2, u16, s16 region (-1 ends, -2 loops), s16 the
--     row the loop goes back to (an index into this track's rows)
--   region table: u32 offsets (the first region's offset ends the table);
--     a region: u32 8, u32 pitch-wheel stream offset, u32 mod-wheel stream
--     offset (from the region; 0 = none), then events:
--       u16 delta ticks, then
--         two bytes with the high bit set: a controller (value, number)
--         one high-bit byte + one byte: a program change
--         otherwise a note: u8 key, u8 velocity, u16 length in ticks
--       0xFFFF as the event ends the region; a 0x0000 event after a delta
--       only adds the delta (long gaps)
--     wheel streams: pairs (delta ticks, signed change) in a variable
--     length code (a high-bit first byte takes the next byte too; 0x80 0x00
--     ends); the wheel's value is the running sum
--   channel map: 64 bytes, track -> MIDI channel (0xFF none); channel 9 is
--     the drums (the song group's drum pages)
--   tempo table: (u32 tick, u32 BPM) rows until tick 0xFFFFFFFF
-- Ticks: 384 per beat (the notes sit on a 96-tick grid).
--
-- The sequencer (Seq) walks every track's rows and regions by song ticks
-- and calls a sink: sink.noteOn(chan, key, vel, lenTicks, track),
-- sink.control(chan, ctrl, value), sink.program(chan, prog),
-- sink.pitch(chan, -1..1), sink.mod(chan, 0..1). Loops: a track's -2 row
-- sends that track back to its loop row; the song loops when every looping
-- track has reached its loop end (a track that loops early waits).

local S = {}

S.PPQ = 384
S.MAX_EVENTS = 200000   -- per region (iteration cap)
S.MAX_ROWS = 512        -- per track

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s16(s, o) local v = u16(s, o); if not v then return nil end; if v >= 0x8000 then v = v - 0x10000 end; return v end

-- wheel stream codes (see the header)
local function rle(s, p)
  local ret = 0
  for _ = 1, 64 do
    local a = byte(s, p + 1)
    if not a then return nil, p end
    local part = a % 128
    if a >= 128 then
      local b = byte(s, p + 2)
      if not b then return nil, p end
      part = part * 256 + b
      p = p + 1
      if part == 0 then return nil, p + 1 end
    end
    p = p + 1
    if part ~= 32767 then return ret + part, p end
    ret = ret + 32767
  end
  return nil, p
end

local function signed(s, p)
  local a = byte(s, p + 1)
  if not a then return nil, p end
  if a >= 128 then
    local v = (a % 128) * 256 + (byte(s, p + 2) or 0)
    if a % 128 >= 64 then v = v - 0x8000 end
    return v, p + 2
  end
  if a >= 64 then return a - 128, p + 1 end
  return a, p + 1
end

-- a wheel stream -> { ticks = {...}, values = {...} } (running sums)
function S.wheel(s, p, limit)
  local ticks, values = {}, {}
  local t, v = 0, 0
  for _ = 1, limit or 20000 do
    local dt, np = rle(s, p)
    if not dt then break end
    local dv
    dv, np = signed(s, np)
    if not dv then break end
    p = np
    t, v = t + dt, v + dv
    ticks[#ticks + 1], values[#values + 1] = t, v
  end
  return { ticks = ticks, values = values }
end

-- a region's events as flat arrays: t (ticks from the region's start),
-- k (1 note, 2 controller, 3 program), a, b, c
function S.region(s, base)
  local ev = { t = {}, k = {}, a = {}, b = {}, c = {}, n = 0, len = 0 }
  if u32(s, base) ~= 8 then ev.bad = true end
  local pOff, mOff = u32(s, base + 4) or 0, u32(s, base + 8) or 0
  if pOff > 0 then ev.pitch = S.wheel(s, base + pOff) end
  if mOff > 0 then ev.mod = S.wheel(s, base + mOff) end
  local o, t, n = base + 12, 0, 0
  for _ = 1, S.MAX_EVENTS do
    local dt = u16(s, o)
    if not dt then ev.cut = true; break end
    local a, b = byte(s, o + 3, o + 4)
    if not b then ev.cut = true; break end
    t = t + dt
    if a == 0xFF and b == 0xFF then break end
    if a == 0 and b == 0 then
      o = o + 4 -- the delta only
    else
      n = n + 1
      ev.t[n] = t
      if a >= 128 and b >= 128 then
        ev.k[n], ev.a[n], ev.b[n] = 2, b - 128, a - 128
        o = o + 4
      elseif a >= 128 then
        ev.k[n], ev.a[n], ev.b[n] = 3, a - 128, b
        o = o + 4
      else
        local len = u16(s, o + 4) or 0
        ev.k[n], ev.a[n], ev.b[n], ev.c[n] = 1, a, b % 128, len
        if t + len > ev.len then ev.len = t + len end
        o = o + 6
      end
    end
  end
  ev.n = n
  if t > ev.len then ev.len = t end
  return ev
end

-- parse(bytes) -> song { tracks = { {chan, rows = {{tick, region, loop}}} }, regions,
--   tempo = {{tick, bpm}}, bpm, loopEnd, length } or nil, why
function S.parse(s)
  if type(s) ~= "string" or #s < 0x118 then return nil, "too short for a song" end
  local tr, rg, cm, tt = u32(s, 0), u32(s, 4), u32(s, 8), u32(s, 12)
  local bpm = u32(s, 16)
  if tr + 256 > #s or rg >= #s or cm + 64 > #s or tt >= #s then return nil, "song header outside the file" end
  -- tempo table offset 0 = none (one tempo: the header's)
  local song = { tracks = {}, regions = {}, tempo = {}, bpm = bpm, size = #s }
  -- regions
  local first = u32(s, rg)
  local nreg = first and first > rg and math.floor((first - rg) / 4) or 0
  if nreg > 4096 then return nil, "region table too long" end
  for i = 0, nreg - 1 do
    local b = u32(s, rg + 4 * i)
    if b and b + 12 <= #s then song.regions[i] = S.region(s, b) end
  end
  song.regionCount = nreg
  -- tempo
  local o = tt
  for _ = 1, tt > 0 and 4096 or 0 do
    local tick, v = u32(s, o), u32(s, o + 4)
    if not v or tick == 0xFFFFFFFF then break end
    song.tempo[#song.tempo + 1] = { tick, v }
    o = o + 8
  end
  if #song.tempo == 0 or song.tempo[1][1] > 0 then table.insert(song.tempo, 1, { 0, bpm > 0 and bpm or 120 }) end
  -- tracks
  local loopEnd, length = nil, 0
  for t = 0, 63 do
    local to = u32(s, tr + 4 * t)
    if to and to > 0 and to + 12 <= #s then
      local chan = byte(s, cm + t + 1)
      local track = { index = t, chan = chan, rows = {} }
      local p = to
      for _ = 1, S.MAX_ROWS do
        if p + 12 > #s then break end
        local row = { tick = u32(s, p), region = s16(s, p + 8), loop = s16(s, p + 10) }
        track.rows[#track.rows + 1] = row
        p = p + 12
        if row.region < 0 then break end
      end
      -- an end row (-1) at or before the last region's end (the jingles put
      -- 0 there): the track ends when that region's events are done
      local n = #track.rows
      local last, prev = track.rows[n], track.rows[n - 1]
      if last and prev and last.region == -1 and prev.region >= 0 then
        local r = song.regions[prev.region]
        local stop = prev.tick + (r and r.len or 0) + 1
        if last.tick < stop then last.tick = stop end
      end
      local last = track.rows[#track.rows]
      if last and last.region == -2 then
        track.loopEnd = last.tick
        local back = track.rows[(last.loop or 0) + 1]
        track.loopRow = (last.loop or 0) + 1
        track.loopStart = back and back.tick or 0
        if not loopEnd or last.tick > loopEnd then loopEnd = last.tick end
      end
      for _, row in ipairs(track.rows) do
        local r = row.region >= 0 and song.regions[row.region]
        if r and row.tick + r.len > length then length = row.tick + r.len end
      end
      if chan ~= 0xFF then song.tracks[#song.tracks + 1] = track end
    end
  end
  song.loopEnd = loopEnd
  song.length = math.max(length, loopEnd or 0)
  return song
end

-- BPM at a tick
function S.bpmAt(song, tick)
  local bpm = song.tempo[1][2]
  for _, r in ipairs(song.tempo) do
    if r[1] <= tick then bpm = r[2] else break end
  end
  return bpm > 0 and bpm or 120
end

-- ---- the sequencer --------------------------------------------------------------
local Seq = {}
Seq.__index = Seq
S.Seq = Seq

function S.new(song, sink)
  local q = setmetatable({ song = song, sink = sink, tick = 0, frac = 0, ended = false, loops = 0, tracks = {}, tempoAt = 1 }, Seq)
  for i, tr in ipairs(song.tracks) do
    q.tracks[i] = { tr = tr, row = 1, ev = 1, base = tr.rows[1] and tr.rows[1].tick or 0, done = false,
      pw = 1, mw = 1 }
    q:_enterRow(q.tracks[i], 1)
  end
  q.bpm = S.bpmAt(song, 0)
  return q
end

function Seq:_enterRow(st, r)
  local row = st.tr.rows[r]
  st.row, st.ev, st.pw, st.mw = r, 1, 1, 1
  if not row then st.done = true; return end
  st.base = row.tick
  if row.region == -1 then st.done = true
  elseif row.region == -2 then st.waiting = true
  else st.reg = self.song.regions[row.region]; st.waiting = false end
end

-- fire everything up to song tick `tick`
function Seq:_fire(st, tick)
  local sink, chan = self.sink, st.tr.chan
  for _ = 1, S.MAX_ROWS do
    if st.done or st.waiting then return end
    local reg = st.reg
    local nextRow = st.tr.rows[st.row + 1]
    local stop = nextRow and nextRow.tick or math.huge
    if reg then
      local n = reg.n
      while st.ev <= n do
        local at = st.base + reg.t[st.ev]
        if at > tick or at >= stop then break end
        local k, a, b = reg.k[st.ev], reg.a[st.ev], reg.b[st.ev]
        if k == 1 then sink.noteOn(chan, a, b, reg.c[st.ev], st.tr.index)
        elseif k == 2 then sink.control(chan, a, b)
        else sink.program(chan, a) end
        st.ev = st.ev + 1
      end
      local pwh = reg.pitch
      if pwh then
        while st.pw <= #pwh.ticks and st.base + pwh.ticks[st.pw] <= tick do
          local v = pwh.values[st.pw] / 8191
          sink.pitch(chan, v < -1 and -1 or (v > 1 and 1 or v))
          st.pw = st.pw + 1
        end
      end
      local mwh = reg.mod
      if mwh then
        while st.mw <= #mwh.ticks and st.base + mwh.ticks[st.mw] <= tick do
          local v = mwh.values[st.mw] / 127
          sink.mod(chan, v < 0 and 0 or (v > 1 and 1 or v))
          st.mw = st.mw + 1
        end
      end
    end
    if nextRow and nextRow.tick <= tick then
      self:_enterRow(st, st.row + 1)
    else
      return
    end
  end
end

-- advance by `sec` seconds
function Seq:advance(sec)
  if self.ended then return end
  local song = self.song
  local remain = sec
  for _ = 1, 64 do
    if remain <= 0 then break end
    self.bpm = S.bpmAt(song, self.tick)
    local tps = self.bpm * S.PPQ / 60
    -- the next tempo change bounds this step
    local nextT = math.huge
    for _, r in ipairs(song.tempo) do if r[1] > self.tick then nextT = r[1]; break end end
    if song.loopEnd and song.loopEnd < nextT then nextT = song.loopEnd end
    local want = self.frac + remain * tps
    local whole = math.floor(want)
    local step = math.min(whole, nextT - self.tick)
    if step < 0 then step = 0 end
    local target = self.tick + step
    for _, st in ipairs(self.tracks) do self:_fire(st, target) end
    if step < whole then
      -- stopped at a tempo change / the loop end: the rest of the time continues from there
      remain = remain - (step - self.frac) / tps
      self.frac = 0
    else
      self.frac = want - whole
      remain = 0
    end
    self.tick = target
    if song.loopEnd and self.tick >= song.loopEnd then
      self:_loop()
    elseif not song.loopEnd and self.tick > song.length + S.PPQ then
      self.ended = true
      return
    end
  end
end

function Seq:_loop()
  local song = self.song
  local start = math.huge
  for _, st in ipairs(self.tracks) do
    if st.tr.loopStart and st.tr.loopStart < start then start = st.tr.loopStart end
  end
  if start == math.huge then self.ended = true; return end
  self.loops = self.loops + 1
  self.tick = start
  for _, st in ipairs(self.tracks) do
    if st.tr.loopRow then
      self:_enterRow(st, st.tr.loopRow)
      -- a track whose loop row starts a little later picks up from there
    else
      st.done = true
    end
  end
end

return S
