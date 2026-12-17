-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD CHARACTER TABLE in common_rel (round 4).
--
-- No love.* here. A room REL's character rows name their model by a small
-- CHARACTER ID; common_rel holds the table those ids index: 0x2C-byte rows,
-- row 0 blank, row 1 the player. Big-endian:
--   +0x00 u8 flags (0x40 on the female characters; meaning of the rest
--         unknown)
--   +0x01 u8 x8 animation slots: a 0-based clip number of the model, 0xFF =
--         none. Slot 1 idle, slot 2 walk, slot 3 run (checked on the player
--         and the NPCs in the field, FORMATS.md); slots 4-8 are rarer
--         (talk / turn / special - unverified)
--   +0x09 u8 unknown (6..0x13)
--   +0x0C u16 the model's FILE ID (the fsys entry id, global on the disc),
--         u8 file type (4 = object/character model), u8 0
--   +0x10 f32 x3 (9, 13, 4 on almost every row: talk range / height /
--         body radius - the radius reading is the one used here)
--         ROUND 44, read in start.dol: +0x10 is the WALK clip's ground
--         distance per cycle and +0x14 the RUN clip's (0x8018E5F8 /
--         0x8018E678: walk speed = +0x10 / the walk clip's frames, run speed
--         = +0x14 / the run clip's frames; the path speed 0x80188214 runs on
--         them). The fields keep their old names (talk / height) here.
--   +0x1C f32 x4 (-75, 75, -30, 50: head-turn limits, unverified)
--
-- The table is found by its shape, not by an address: the longest run of
-- rows whose file-id field names a type-4 file that exists on the disc.

local T = {}

T.STRIDE = 0x2C
T.MIN_ROWS = 16
T.SLOTS = 8

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

-- a row's file field: u16 id, type 4, 0 (the id may name a file this
-- disc does not carry: such rows still belong to the table)
local function rowShape(s, o)
  if o + T.STRIDE > #s then return false end
  if s:byte(o + 0x0F) ~= 4 or s:byte(o + 0x10) ~= 0 then return false end
  local id = u16(s, o + 0x0C)
  return id > 0 and id < 0x8000
end

-- s: common_rel bytes; known: set of type-4 file ids on the disc.
-- The run of rows with the most known files wins (common_rel has more than
-- one table of this shape). Returns base offset (row 0), row count; or nil, why.
function T.find(s, known)
  local best, bestN, bestScore = nil, 0, 0
  local o = 0
  local n = #s - T.STRIDE
  while o <= n do
    -- quick reject before the full test: the type byte
    if s:byte(o + 0x0F) == 4 and rowShape(s, o) then
      local k, score = 0, 0
      while rowShape(s, o + k * T.STRIDE) do
        if known[u16(s, o + k * T.STRIDE + 0x0C)] then score = score + 1 end
        k = k + 1
      end
      if score > bestScore then best, bestN, bestScore = o, k, score end
      o = o + k * T.STRIDE
    else
      o = o + 4
    end
  end
  if not best or bestScore < T.MIN_ROWS then return nil, "no character table in common_rel" end
  -- the run starts at row 1 (row 0 is blank: file id 0)
  local base = best - T.STRIDE
  if base < 0 or u16(s, base + 0x0C) ~= 0 then base = best end
  local rows = bestN + (base < best and 1 or 0)
  return base, rows
end

function T.row(s, o)
  local slots = {}
  for i = 1, T.SLOTS do
    local v = s:byte(o + 1 + i)
    slots[i] = v ~= 0xFF and v or false
  end
  local f = {}
  for i = 1, 7 do f[i] = f32(s, o + 0x10 + (i - 1) * 4) end
  return { flags = s:byte(o + 1), slots = slots, extra = s:byte(o + 10), file = u16(s, o + 0x0C),
    fileType = s:byte(o + 0x0F), talk = f[1], height = f[2], radius = f[3], look = { f[4], f[5], f[6], f[7] } }
end

-- Decode the whole table: { [id] = row } (0-based ids, as the REL uses them).
function T.decode(s, known)
  local base, rows = T.find(s, known)
  if not base then return nil, rows end
  local out = {}
  for id = 0, rows - 1 do
    local r = T.row(s, base + id * T.STRIDE)
    if r.file ~= 0 then out[id] = r end
  end
  return out, rows
end

-- the role -> slot numbers (1-based slot)
T.IDLE, T.WALK, T.RUN = 1, 2, 3
T.PLAYER = 1 -- row 1 is the player (Wes)

return T
