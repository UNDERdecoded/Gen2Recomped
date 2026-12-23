-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A .WZX SEQUENCE, RECORD BY RECORD (fx round 1). No love.* here.
--
-- Round 32/33 found the records by scanning for DATs / "GPT1"; this walks a
-- file the way start.dol's parser does (0x801DC014), with every body size
-- read from the code - checked on the USA disc: all 1,091 wzx files walk to
-- their last byte with no error.
--   * record header (0x801DC46C): mode +0x68 = 1 -> 0x6C bytes, else 0x70;
--     mode 2: +0x6C the id of an earlier record whose particle bank this one
--     shares (run-time +0x18). Run-time copy: +0x00 id, +0x04 type, +0x08
--     = file +0x10 (ANCHOR record id), +0x0C = +0x14 (ALIGN key), +0x10 =
--     +0x18 (TIMING key), +0x14 = +0x1C (key count), +0x1C = +0x60 (flags),
--     +0x20 = +0x08 (JOINT slot), +0x24 = +0x64, +0x28 = +0x0C (ROLE),
--     +0x2C.. the sixteen key times (60 Hz ticks).
--   * sequence header (0x801DC5F0): +0x00 kind, +0x04 records + 1, +0x08
--     flags, +0x0C the MOTION the sequence sets on its battler, +0x10 mode
--     (1: 0x10 bytes, 2: 0x14, else a camera DAT of +0x14 bytes at the
--     32-byte boundary at or after +0x18).
--   * bodies by type (jump table 0x80372760): 1 a value (0x0C; mode 3: + 8
--     a list entry), 2 a model scene (DAT at (b + 0x43) & ~31, size +0x1C),
--     3 a particle bank (0x10, 0x14 when +0x0C is 3; then the GPT1 bank of
--     +0x08 bytes unless the record shares one), 4 an effect command
--     (0x801364A8: +0x00 kind 0..12, +0x04 time, data from +0x0C, sizes by
--     kind below), 5 a SOUND (0x0C; 8 when +0x04 is 1 or 2), 6 a small
--     command (8).
--   * the start time (0x801DC310): an ANCHOR record -> its start + its key
--     [TIMING]; none -> the battler's motion row timing word [TIMING]; then
--     minus the record's own key [ALIGN]; the earliest record of the
--     sequence is moved to 0 (0x801DC28C).

local W = {}

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function up(x) return floor((x + 31) / 32) * 32 end
local function down(x) return floor(x / 32) * 32 end
W.u32, W.s32 = u32, s32

W.TYPES = { VALUE = 1, MODEL = 2, BANK = 3, COMMAND = 4, SOUND = 5, SMALL = 6 }

function W.header(s, o)
  local mode = s32(s, o + 0x68)
  if not mode then return nil end
  local times = {}
  for k = 0, 15 do times[k] = s32(s, o + 0x20 + k * 4) end
  return { id = s32(s, o), type = s32(s, o + 4), joint = s32(s, o + 8), role = s32(s, o + 0x0C), anchor = s32(s, o + 0x10),
    align = s32(s, o + 0x14), timing = s32(s, o + 0x18), keys = s32(s, o + 0x1C), times = times, flags = s32(s, o + 0x60),
    w64 = s32(s, o + 0x64), mode = mode, share = mode == 2 and (s32(s, o + 0x6C) or 0) or 0 }, o + (mode == 1 and 0x6C or 0x70)
end

-- a colour word as the kind-0 parser unpacks it (0x80137780): r = low byte .. a = high byte
local function rgba(w) return { w % 256, floor(w / 256) % 256, floor(w / 65536) % 256, floor(w / 16777216) % 256 } end
W.rgba = rgba

-- an effect command's body at b: kind, its end (or nil + why), and what this round runs
function W.command(s, b)
  local kind = s32(s, b)
  local D = b + 0x0C
  local c = { kind = kind, time = s32(s, b + 4) }
  if kind == 0 then -- a colour list (0x80137780): the screen filter (target 0) or the battler's colour
    local n, mode = s32(s, D + 4), s32(s, D + 8)
    local skip = (mode == 1 or mode == 2)
    local flags = skip and 0 or (s32(s, D + 0x0C) or 0)
    c.target = s32(s, D) % 256
    local useCol, useAlpha = floor(flags / 4) % 2 == 0, flags % 2 == 1
    if c.target == 0 then useCol, useAlpha = true, true end
    c.keys = {}
    local e = D + (skip and -4 or 0) + 0x10
    if not n or n < 0 or n > 256 then return c, nil, "colour count" end
    for i = 0, n - 1 do
      local w0, w1, fr = u32(s, e), u32(s, e + 4), s32(s, e + 8)
      if not fr then return c, nil, "short" end
      local a, bcol = rgba(w0), rgba(w1)
      if not useCol then a[1], a[2], a[3], bcol[1], bcol[2], bcol[3] = 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F end
      if not useAlpha then a[4], bcol[4] = 255, 255 end
      c.keys[#c.keys + 1] = { a = a, b = bcol, frames = fr < 0 and -1 or fr }
      e = e + 0x10
    end
    return c, e
  elseif kind == 1 or kind == 3 then return c, down(D + 0x73) + up(u32(s, D + 0x4C) or 0)
  elseif kind == 2 then return c, D + 0x1C
  elseif kind == 4 then return c, down(D + 0x37) + up(u32(s, D + 0x10) or 0)
  elseif kind == 5 then return c, down(D + 0x5B) + up(u32(s, D + 0x34) or 0)
  elseif kind == 6 then local off = s32(s, D + 0x3C) == 1 and -4 or 0; return c, down(D + off + 0x63) + up(u32(s, D + 0x38) or 0)
  elseif kind == 7 then return c, down(D + 0x53) + up(u32(s, D + 0x2C) or 0)
  elseif kind == 8 then
    local n, m = s32(s, D + 8), s32(s, D + 0x0C)
    if m == 2 then return c, D + 0x10 + n * 0x10 end
    return c, nil, "kind 8 mode " .. tostring(m)
  elseif kind == 9 then
    local m, n = s32(s, D + 4), s32(s, D)
    if m == 3 then return c, D + 0x0C + n * 0x10 elseif m == 2 then return c, D + 8 + n * 0x10 end
    return c, nil, "kind 9 mode " .. tostring(m)
  elseif kind == 10 then return c, D + 0x28
  elseif kind == 11 then local sz = u32(s, D) or 0; return c, down(D + 0x37) + (sz > 0 and up(sz) or 0)
  elseif kind == 12 then local off = s32(s, D + 0x14) == 1 and -4 or 0; return c, down(D + off + 0x3B) + up(u32(s, D + 0x10) or 0)
  end
  return c, nil, "kind " .. tostring(kind)
end

-- walk a whole file: { kind, flags, motion, mode, camSize, recs = { header + body fields } } or nil, why
function W.walk(s)
  if type(s) ~= "string" or #s < 0x80 then return nil, "short" end
  local _, S = W.header(s, 0)
  if not S then return nil, "header" end
  local cnt = (s32(s, S + 4) or 0) - 1
  if cnt < 0 or cnt > 4096 then return nil, "count" end
  local out = { kind = s32(s, S), flags = u32(s, S + 8), motion = s32(s, S + 0x0C), mode = s32(s, S + 0x10), recs = {} }
  local p
  if out.mode == 1 then p = S + 0x10 elseif out.mode == 2 then p = S + 0x14 else
    local sz = u32(s, S + 0x14) or 0
    out.camSize = sz > 0 and sz or nil
    p = down(S + 0x37) + (sz > 0 and up(sz) or 0)
  end
  for i = 1, cnt do
    if p + 0x6C > #s then return out, "past the end at record " .. i end
    local h, b = W.header(s, p)
    local t, e = h.type, nil
    if t == 1 then
      h.valueMode = s32(s, b); e = b + 0x0C
      if h.valueMode == 3 then e = e + (s32(s, b + 4) or 0) * 8 end
    elseif t == 2 then
      h.attach = s32(s, b); e = down(b + 0x43) + up(u32(s, b + 0x1C) or 0)
    elseif t == 3 then
      local m = s32(s, b + 0x0C)
      h.gen, h.genFlags = s32(s, b), u32(s, b + 4)
      e = b + 0x10 + (m == 3 and 4 or 0)
      if h.share == 0 then h.bank, h.bankSize = e, u32(s, b + 8); e = e + up(h.bankSize or 0) end
    elseif t == 4 then
      local c, ce, why = W.command(s, b)
      h.cmd = c
      if not ce then return out, "record " .. i .. ": " .. tostring(why) end
      e = ce
    elseif t == 5 then
      local m = s32(s, b + 4)
      h.sound, h.soundMode = s32(s, b), m
      e = b + ((m == 1 or m == 2) and 8 or 0x0C)
    elseif t == 6 then
      h.small = s32(s, b); e = b + 8
    else
      return out, "record " .. i .. ": type " .. tostring(t)
    end
    h.body, h.stop = b, e
    out.recs[#out.recs + 1] = h
    p = e
  end
  out.used = p
  return out
end

-- the records' start times in ticks (0x801DC310 + the shift at 0x801DC28C).
-- motionTimes: the battler's motion row timing words for the sequence's motion (0-based), or nil
function W.starts(seq, motionTimes, noShift)
  local byId, st = {}, {}
  for i, r in ipairs(seq.recs) do
    local t
    local a = r.anchor ~= 0 and byId[r.anchor]
    if a then
      t = st[a] + (a.times[r.timing] or 0)
    else
      t = motionTimes and motionTimes[r.timing] or 0
    end
    t = t - (r.times[r.align] or 0)
    st[r] = t
    byId[r.id] = r
  end
  local min = 0
  for _, r in ipairs(seq.recs) do if st[r] < min then min = st[r] end end
  if noShift then min = 0 end -- xd40b5: XD (Xd17Battle) keeps the records on the camera's / motion's clock (a record due before 0 starts at once, part-way)
  local out = {}
  for i, r in ipairs(seq.recs) do out[i] = st[r] - min end
  return out
end

-- a record's last key time (its length in ticks)
function W.length(r)
  local n = math.max(1, math.min(16, r.keys or 1))
  local last = 0
  for k = 0, n - 1 do local v = r.times[k] or 0; if v > last then last = v end end
  return last
end

return W
