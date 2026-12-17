-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- .WZX MOVE-ANIMATION SEQUENCES (round 32). No love.* here.
--
-- From start.dol (the effect manager, 0x801DBxxx-0x801DDxxx):
--   * the sequence table 0x803727C8 (12-byte rows: u32 archive id, u32 the
--     loaded file, u32 -) is indexed by the effect id (kind 4 in 0x801DDC10):
--     the evolution scene's ids 0x4A / 0x5E / 0x5B-0x5D are the archives
--     wzx_evolution_start / _end / _cancel_a-c.
--   * 0x801DC014 parses a file: a record header (0x801DC46C), the sequence
--     header (0x801DC5F0), then (count - 1) records, each a header and a body
--     by type (jump table 0x80372760, types 0-6).
--   * RECORD HEADER (0x70 bytes; 0x6C when word +0x68 is 1): +0x00 id,
--     +0x04 type, +0x08 / +0x0C (kept at +0x20 / +0x28), +0x10 .. +0x1C four
--     words (+0x1C = the number of key times used), +0x20 sixteen key times
--     (frames; scaled by a speed factor at load), +0x60, +0x64, +0x68 mode
--     (2: +0x6C one more word).
--   * SEQUENCE HEADER (after the file's own record header): +0x00 kind,
--     +0x04 the record count (+ 1), +0x08 flags, +0x10 mode (1: 0x10 bytes,
--     2: 0x14, else a block of +0x14 bytes at the next 32-byte boundary
--     after +0x37 - a HAL DAT the code loads into bank 20000).
--   * TYPE 2 (0x801DCBC8): a model scene. Body: +0x00 attach (-1 none),
--     +0x04 / +0x0C two flags, +0x08 / +0x10 / +0x14 / +0x18 words, +0x1C
--     the DAT's size; the DAT starts at the 32-byte boundary at or below
--     body + 0x43 (0x8010147C loads it). Types 1 (a timer / value), 3 (a
--     bank of +0x08 bytes: particles), 4 (thirteen effect commands,
--     0x801364A8), 5 and 6 (small words) are not decoded here.
-- The DATs are ordinary scene_data DATs (joint trees with animations),
-- so the importer turns each type-2 scene into a cached model + clips.
--
-- Records are found by their DATs (a scan for HAL DAT headers, then the
-- type-2 header whose body names that DAT's size) rather than by walking the
-- type-4 bodies, whose sizes this round does not read (RECONSTRUCTED walk;
-- every field above is read as the code reads it).

local W = {}

W.TABLE = 0x803727C8
W.EVOLUTION = { start = 0x4A, ["end"] = 0x5E, cancel_a = 0x5B, cancel_b = 0x5C, cancel_c = 0x5D }
W.TYPE_MODEL = 2

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end

-- a HAL DAT header at o whose sizes add up (and whose root names are text)
local function datAt(s, o)
  local fs, ds, rc, nr, nf = u32(s, o), u32(s, o + 4), u32(s, o + 8), u32(s, o + 12), u32(s, o + 16)
  if not nf then return nil end
  if fs <= 0x20 or fs > #s - o or ds >= fs or rc > 100000 or nr < 1 or nr > 63 or nf > 63 then return nil end
  local st = 0x20 + ds + rc * 4 + (nr + nf) * 8
  if fs < st or fs > st + 64 * (nr + nf) + 64 then return nil end
  local names = {}
  for k = 0, nr - 1 do
    local so = u32(s, o + 0x20 + ds + rc * 4 + k * 8 + 4)
    if not so then return nil end
    local p = o + st + so
    local e = s:find("\0", p + 1, true)
    if not e or e - p - 1 < 1 or e - p - 1 > 64 then return nil end
    local nm = s:sub(p + 1, e - 1)
    if nm:find("[^%w_]") then return nil end
    names[#names + 1] = nm
  end
  return { off = o, size = fs, roots = names }
end
W.datAt = datAt

-- the record header at o (as 0x801DC46C reads it)
function W.header(s, o)
  local h = { off = o, id = s32(s, o), type = s32(s, o + 4), a8 = s32(s, o + 8), aC = s32(s, o + 0x0C),
    w10 = s32(s, o + 0x10), w14 = s32(s, o + 0x14), w18 = s32(s, o + 0x18), keys = s32(s, o + 0x1C), times = {},
    w60 = s32(s, o + 0x60), w64 = s32(s, o + 0x64), mode = s32(s, o + 0x68) }
  for k = 0, 15 do h.times[k + 1] = s32(s, o + 0x20 + k * 4) end
  h.size = h.mode == 1 and 0x6C or 0x70
  return h
end

-- parse one .wzx file: { count, flags, seqMode, headDat, dats = {...}, models = { record + dat } }
function W.parse(s)
  if type(s) ~= "string" or #s < 0x100 then return nil, "too short" end
  local top = W.header(s, 0)
  local q = top.size
  local out = { count = u32(s, q + 4), kind = s32(s, q), flags = u32(s, q + 8), seqMode = s32(s, q + 0x10), dats = {}, models = {} }
  if out.seqMode ~= 1 and out.seqMode ~= 2 then
    local hd = datAt(s, math.floor((q + 0x37) / 32) * 32)
    if hd then out.headDat = hd end
  end
  local o = 0
  while o < #s - 0x20 do
    local d = datAt(s, o)
    if d then
      out.dats[#out.dats + 1] = d
      -- the type-2 record whose body names this DAT's size (body + 0x43 rounds down to the DAT)
      for b = d.off - 0x43, d.off - 0x43 + 31 do
        if b >= 0 and u32(s, b + 0x1C) == d.size then
          for _, hs in ipairs({ 0x70, 0x6C }) do
            local r = b - hs
            if r >= 0 and s32(s, r + 4) == W.TYPE_MODEL then
              local h = W.header(s, r)
              if h.size == hs then
                h.dat = d
                h.attach = s32(s, b)
                h.flag4, h.flagC = s32(s, b + 4), s32(s, b + 0x0C)
                h.b8, h.b10, h.b14, h.b18 = s32(s, b + 8), s32(s, b + 0x10), s32(s, b + 0x14), s32(s, b + 0x18)
                out.models[#out.models + 1] = h
              end
            end
          end
        end
      end
      o = d.off + d.size
      o = o + ((4 - o % 4) % 4)
    else
      o = o + 4
    end
  end
  return out
end

-- the time window of a record: first and last of its used key times (frames)
function W.window(h)
  local n = math.max(1, math.min(16, h.keys or 1))
  local t0, t1 = h.times[1] or 0, h.times[n] or 0
  if t1 < t0 then t1 = t0 end
  return t0, t1
end

return W
