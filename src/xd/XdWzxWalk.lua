-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: A .WZX SEQUENCE, RECORD BY RECORD (round 17). No love.* here.
-- XD's battle sequences keep Colosseum's file idea (a record header, a sequence header, records) but
-- start.dol's parser was rewritten ("_wazaSequenceSys", 0x801D0738; Colosseum's walk is
-- battle/fx/WzxWalk). As XD's code reads them (USA disc addresses):
--   * RECORD HEADER (0x801DDF78): ALWAYS 0x70 bytes. +0x00 id, +0x04 type, +0x08 joint slot, +0x0C role,
--     +0x10 anchor id (-1 -> 0xFF), +0x14 align key, +0x18 timing key, +0x1C key count, +0x20 sixteen
--     key times as F32 (Colosseum: s32 ticks), +0x60 flags (u16), +0x64 (u16), +0x6C the id of the
--     record whose particle bank this one shares (byte; Colosseum: mode 2's +0x6C). +0x68 is 3 on the disc.
--   * SEQUENCE HEADER (0x801D0738, after the file's record header): 0x20 bytes. +0x00 u16, +0x02 u16
--     the MOTION the sequence sets (Colosseum: s32 +0x00 / +0x0C), +0x04 records + 1, +0x08 flags
--     (mode <= 3 adds 0x78, mode <= 5 clears 0x8000 .. 0x100000, as Colosseum), +0x0C the joint row
--     (byte), +0x10 mode (>= 6: +0x00 / 0x...: a time scale), +0x14 the camera DAT's size, +0x1C non-zero
--     = a camera DAT follows (32-aligned, loaded into bank 20000). Then the first record, 32-aligned.
--   * BODIES by type (jump table 0x8040FFA8, types 1..7):
--       1 a value (0x801DDB10): 0x0C; +0x00 mode 3 adds +0x04 x 8 bytes.
--       2 a model scene (0x801DD6E4): 0x28, then 32-aligned the DAT of +0x1C bytes; +0x00 attach,
--         +0x04 loop, +0x08, +0x0C, +0x10, +0x14, +0x18; +0x20 non-zero = an outside file (0x80129E6C).
--       3 a particle bank (0x801DD424): 0x14, then 32-aligned the bank of +0x08 bytes (XD's own particle
--         format, not GPT1: Xd17Bank); +0x00 the generator, +0x10 a word.
--       4 an effect command (0x801DCAB8): +0x00 kind 0..9 (jump table 0x80412DE8, XD's own kinds),
--         +0x04 f32 time, data from +0x0C. Sizes per kind are NOT read this round: the next record
--         header is FOUND (the next id, a type 1..7, +0x68 = 3) - RECONSTRUCTED walk for type 4 only.
--       5 a sound (0x801DC800): 0x14; +0x00 the sound id, +0x08 u16, +0x0C f32, +0x10 byte.
--       6 a small command (0x801DC958): 8; +0x00 a word.
--       7 (new in XD, 0x801DD214): 0x14 (+0x08 word, +0x0C f32), then 32-aligned +0x00 bytes (0x801ED774).

local W = {}

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  if not v or v == 0 then return 0 end
  local sign = v >= 0x80000000 and -1 or 1
  local e, m = floor(v / 0x800000) % 256, v % 0x800000
  if e == 0 or e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
local function up(x) return floor((x + 31) / 32) * 32 end
W.u32, W.s32, W.u16, W.f32, W.up = u32, s32, u16, f32, up
W.HEADER, W.SEQ_HEAD, W.MODE = 0x70, 0x20, 3
W.TYPES = { VALUE = 1, MODEL = 2, BANK = 3, COMMAND = 4, SOUND = 5, SMALL = 6, SEVEN = 7 }

function W.header(s, o)
  if o + W.HEADER > #s then return nil end
  local times = {}
  for k = 0, 15 do times[k] = f32(s, o + 0x20 + k * 4) end
  local anchor = s32(s, o + 0x10)
  return { id = s32(s, o), type = s32(s, o + 4), joint = s32(s, o + 8), role = s32(s, o + 0x0C),
    anchor = (anchor and anchor >= 0) and anchor or 0, align = math.max(0, s32(s, o + 0x14) or 0),
    timing = math.max(0, s32(s, o + 0x18) or 0), keys = s32(s, o + 0x1C), times = times,
    flags = (u32(s, o + 0x60) or 0) % 0x10000, w64 = (u32(s, o + 0x64) or 0) % 0x10000, mode = s32(s, o + 0x68),
    share = (u32(s, o + 0x6C) or 0) % 256 }, o + W.HEADER
end

-- xd18: a type-4 command's data size after its 0x0C head (q = the data's offset; FROM CODE, the kinds' parsers):
-- 0 colour list 0x801DFBE4: 0x10 + (byte +0x04) x 16; 1 0x801DF9AC: 0x18, 32-aligned, + the 32-aligned block of
-- +0x0C bytes; 5 0x801DEB2C: 0x40, 32-aligned, then (+0x38 = 0: no outside file) an inline DAT of +0x34 bytes;
-- 6 0x801DFB18: 0x10 + (+0x08) x 16; 7 0x801DFA74: 0x0C + (+0x00) x 16; 9 0x801DF864: 0x20, 32-aligned, then
-- (+0x04 = 0) an inline DAT of +0x00 bytes; 2 / 3 / 4 / 8: none
W.stats = {}
function W.cmdSize(s, kind, q)
  local function al(x) return up(x) - q end
  if kind == 0 then return 0x10 + ((u32(s, q + 4) or 0) % 256) * 16
  elseif kind == 1 then return al(up(q + 0x18) + up(u32(s, q + 0x0C) or 0))
  elseif kind == 5 then return al(up(q + 0x40) + ((u32(s, q + 0x38) or 0) == 0 and up(u32(s, q + 0x34) or 0) or 0))
  elseif kind == 6 then return 0x10 + ((u32(s, q + 8) or 0) % 256) * 16
  elseif kind == 7 then return 0x0C + ((u32(s, q) or 0) % 256) * 16
  elseif kind == 9 then return al(up(q + 0x20) + ((u32(s, q + 4) or 0) == 0 and up(u32(s, q) or 0) or 0))
  elseif kind == 2 or kind == 3 or kind == 4 or kind == 8 then return 0 end
  return nil
end

-- is there a record header with this id at o? (the type-4 search)
function W.isHeader(s, o, id)
  if o + W.HEADER > #s then return false end
  local t = s32(s, o + 4)
  return s32(s, o) == id and t and t >= 1 and t <= 7 and s32(s, o + 0x68) == W.MODE
end

-- the whole file: { motion, flags, joint, mode, camAt, camSize, recs } or nil, why (+ a partial walk, why)
function W.walk(s)
  if type(s) ~= "string" or #s < W.HEADER + W.SEQ_HEAD then return nil, "short" end
  local top, S = W.header(s, 0)
  if not top then return nil, "header" end
  if top.mode ~= W.MODE then return nil, "top record mode " .. tostring(top.mode) .. " (not XD's layout)" end -- xd18: the colo_name_* banners (+0x68 = 1)
  local cnt = (s32(s, S + 4) or 0) - 1
  if cnt < 0 or cnt > 4096 then return nil, "count" end
  local out = { w0 = u16(s, S), motion = u16(s, S + 2), flags = u32(s, S + 8), joint = (u32(s, S + 0x0C) or 0) % 256,
    mode = s32(s, S + 0x10), recs = {} }
  local p = up(S + W.SEQ_HEAD)
  if (u32(s, S + 0x1C) or 0) ~= 0 then
    local sz = u32(s, S + 0x14) or 0
    if sz > 0 then out.camAt, out.camSize = p, sz end
    p = p + up(sz)
  elseif (u32(s, S + 0x14) or 0) > 0 and u32(s, p) == u32(s, S + 0x14) then
    -- xd18: 22 files (Surf, Waterfall, Muddy Water, Whirlpool, the weather "_all", three colo_intro, Celebi, the
    -- plain snatch_*) carry their camera DAT inline but NO id at +0x1C (+0x18 = 0x02000000): 0x801D0738 skips the
    -- DAT only when +0x1C is set (0x801D0890), so as read it would take the DAT for a record. RECONSTRUCTED: the
    -- DAT is skipped when its own header (u32 file size) matches +0x14 - how the game reaches these is not traced
    local sz = u32(s, S + 0x14)
    out.camAt, out.camSize, out.camNoId = p, sz, true
    p = p + up(sz)
  end
  for i = 1, cnt do
    local h, b = W.header(s, p)
    if not h then return out, "past the end at record " .. i end
    if h.mode ~= W.MODE then return out, "record " .. i .. ": mode " .. tostring(h.mode) end
    local t, e = h.type, nil
    if t == 1 then
      h.valueMode = s32(s, b); e = b + 0x0C
      if h.valueMode == 3 then e = e + (s32(s, b + 4) or 0) * 8 end
    elseif t == 2 then
      h.attach, h.loop = s32(s, b), s32(s, b + 4)
      local sz = u32(s, b + 0x1C) or 0
      h.ext = u32(s, b + 0x20)
      local at = up(b + 0x28)
      if sz > 0 then h.datAt, h.datSize = at, sz end
      e = at + up(sz)
    elseif t == 3 then
      h.gen = s32(s, b)
      local at = up(b + 0x14)
      local sz = u32(s, b + 8) or 0
      if sz > 0 then h.bank, h.bankSize = at, sz end
      e = at + up(sz)
    elseif t == 4 then
      h.cmd = { kind = s32(s, b), time = f32(s, b + 4) }
      -- xd18: the kind's own size (0x801DCAB8 -> jump table 0x80412DE8), FROM CODE; the search stays as a fallback
      local q = b + 0x0C
      local sz = W.cmdSize(s, h.cmd.kind, q)
      if sz and (i == cnt or W.isHeader(s, q + sz, h.id + 1)) then -- xd18
        h.cmd.at, h.cmd.size, h.cmd.exact = q, sz, true -- xd18
        e = q + sz -- xd18
      elseif i == cnt then e = #s
      else
        local nextId = h.id + 1
        while q + W.HEADER <= #s and not W.isHeader(s, q, nextId) do q = q + 4 end
        if q + W.HEADER > #s then return out, "record " .. i .. ": no next header" end
        e = q
        W.stats.searched = (W.stats.searched or 0) + 1; W.stats.lastSearch = h.cmd.kind -- xd18
      end
    elseif t == 5 then
      h.sound, h.soundMode = s32(s, b), (u32(s, b + 8) or 0) % 0x10000
      e = b + 0x14
    elseif t == 6 then
      h.small = s32(s, b); e = b + 8
    elseif t == 7 then
      local sz = u32(s, b) or 0
      local at = up(b + 0x14)
      h.blockAt, h.blockSize = at, sz
      e = at + up(sz)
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

return W
