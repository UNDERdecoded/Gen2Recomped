-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROOM COLLISION (.ccd, fsys type 0x06): structure decode (round 3).
--
-- No love.* here. Big-endian, offsets from the start of the file:
--   0x00 u32 offset of the object table (0x10)   0x04 u32 object count
--   object (0x40): f32 x3 @0x00, f32 x3 @0x0C (transform; zero on all
--     124 files), f32 x3 scale @0x18 (1,1,1), then five u32 PART slots
--     @0x24..0x34 (0 = none; the slot is the part's kind -- 1 floors,
--     2 and 5 walls (two near-identical sets), 3 low walls, 4 a short
--     list; see FORMATS.md), 0x38..0x3F zero
--   slot 4 part: only u32 triangle offset, u32 count (no grid)
--   part: u32 triangle offset, u32 triangle count, u32 cell table offset,
--     u32 cell index list offset, u16 grid width, u16 grid depth,
--     f32 cell width, f32 cell depth, f32 grid origin x, f32 grid origin z
--     (an XZ grid over the part: per cell (u32 first, u32 count) into the
--     index list, u32 triangle numbers -- a broad phase for walking)
--   triangle (0x34): f32 x3 vertex a, b, c, f32 x3 face normal, u32 attribute
--     (top byte 0xFF on plain surfaces; the rest -- surface type, triggers --
--     is surveyed in FORMATS.md, not interpreted yet)

local C = {}

C.OBJECT = 0x40
C.TRIANGLE = 0x34
C.SLOTS = 5

local floor = math.floor

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then error(("ccd read past end at 0x%X"):format(o), 0) end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  local sign = v >= 2147483648 and -1 or 1
  local e = floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
C.u32, C.f32 = u32, f32

-- One part at `o`; nil, why when it does not look like one.
function C.part(s, o, short)
  if o <= 0 or o + (short and 8 or 0x24) > #s then return nil, "part offset outside the file" end
  local triOff, n = u32(s, o), u32(s, o + 4)
  if n > 200000 or triOff + n * C.TRIANGLE > #s then return nil, "triangle list outside the file" end
  local p = { offset = o, count = n, tris = {} }
  if not short then
    p.cellTable, p.cellIndex = u32(s, o + 8), u32(s, o + 12)
    p.gridW, p.gridD, p.cellW, p.cellD = u16(s, o + 16), u16(s, o + 18), f32(s, o + 20), f32(s, o + 24)
    p.originX, p.originZ = f32(s, o + 28), f32(s, o + 32)
  end
  for i = 0, n - 1 do
    local t = triOff + i * C.TRIANGLE
    p.tris[i + 1] = {
      f32(s, t), f32(s, t + 4), f32(s, t + 8),
      f32(s, t + 12), f32(s, t + 16), f32(s, t + 20),
      f32(s, t + 24), f32(s, t + 28), f32(s, t + 32),
      nx = f32(s, t + 36), ny = f32(s, t + 40), nz = f32(s, t + 44),
      attr = u32(s, t + 48),
    }
  end
  return p
end

-- Decode a whole .ccd. Returns { objects = { { pos, rot, scale, parts =
-- { [slot] = part } } }, triangles = n } or nil, why.
function C.decode(s)
  if type(s) ~= "string" or #s < 8 then return nil, "too short for a .ccd" end
  local tableOff, count = u32(s, 0), u32(s, 4)
  if count > 4096 or tableOff + count * C.OBJECT > #s then return nil, "object table outside the file" end
  local res = { objects = {}, triangles = 0, parts = 0 }
  for i = 0, count - 1 do
    local o = tableOff + i * C.OBJECT
    local obj = { pos = { f32(s, o), f32(s, o + 4), f32(s, o + 8) },
      rot = { f32(s, o + 12), f32(s, o + 16), f32(s, o + 20) },
      scale = { f32(s, o + 24), f32(s, o + 28), f32(s, o + 32) }, parts = {} }
    for slot = 1, C.SLOTS do
      local po = u32(s, o + 0x24 + (slot - 1) * 4)
      if po ~= 0 then
        local p, why = C.part(s, po, slot == 4)
        if p then
          obj.parts[slot] = p
          res.triangles = res.triangles + p.count
          res.parts = res.parts + 1
        else
          obj.errors = (obj.errors or 0) + 1
          obj.lastError = why
        end
      end
    end
    res.objects[i + 1] = obj
  end
  return res
end

-- Flatten to a triangle list for drawing: { {ax,ay,az, bx,..., cz, slot=,
-- object=, ny=, attr=} } (object transforms are identity on the rooms seen;
-- a non-zero one is applied as a translation only).
function C.triangles(res)
  local out = {}
  for oi, obj in ipairs(res.objects) do
    local px, py, pz = obj.pos[1], obj.pos[2], obj.pos[3]
    for slot, p in pairs(obj.parts) do
      for _, t in ipairs(p.tris) do
        out[#out + 1] = { t[1] + px, t[2] + py, t[3] + pz, t[4] + px, t[5] + py, t[6] + pz,
          t[7] + px, t[8] + py, t[9] + pz, slot = slot, object = oi, ny = t.ny, attr = t.attr }
      end
    end
  end
  return out
end

return C
