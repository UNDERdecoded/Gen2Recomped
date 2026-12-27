-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE FORMATS THAT DIFFER FROM COLOSSEUM (round 1). No love.* here.
--
-- Everything else XD stores is read by the Colosseum decoders unchanged
-- (docs/xd/FORMATS.md has the survey). What this file reads:
--
--   * .pkx (file type 0x1E): XD's header is longer than Colosseum's 0x40
--     bytes. +0x00 u32 the DAT's size, +0x08 u32 the size of a particle
--     (GPT1) block, +0x10 u32 the motion count, +0x14 i32 the size class;
--     the header and its motion rows (0xD0 bytes each) end at XD.PKX_HEAD
--     (0xE60, 32-byte aligned), then the particle block (aligned to 32),
--     then the DAT. pkxDat(s) -> the DAT bytes, offset, header fields.
--   * .scd (file type 0x0E): XD's scripts are "TCOD" files, not Colosseum's
--     0x01000101 bytecode: "TCOD", u32 total size, then sections, each
--     "MAGIC" + u32 size (header 0x20 bytes, +0x10 u32 the item count):
--     FTBL (function table: u32 code offset + u32 name offset rows, the name
--     offsets from the section's start, names follow), HEAD, CODE, GVAR, STRG, VECT (f32 x3 rows), GIRI, ARRY.
--     tcod(s) -> { size, sections = { {magic, offset, size, count} }, by =
--     {[magic] = section}, functions = { {name, at} }, vectors = { {x,y,z} } }.
--     The instruction set is XD's own (round 2: XdScriptVM).
--   * the field character table in common_rel: 0x34-byte rows (Colosseum:
--     0x2C), row 0 blank; +0x00 u8 flags, +0x04 u16 the model's file id,
--     +0x06 u8 type 4, +0x08 / +0x0C / +0x10 f32 (11, 26, 3.5 on most rows:
--     the walk / run distances and the radius, as Colosseum's +0x10.. are),
--     +0x14.. +0x20 f32 x4 (head-turn limits), +0x24 f32. Found by shape
--     (the longest run of rows naming known type-4 files), like CharTable.
--   * DeckData_*.bin (file type 0x34): "DECK", u32 size, then sections
--     DTNR (trainers), DPKM (their POKeMON), DTAI (AI), DSTR (strings) or
--     DDPK (the Shadow POKeMON); each "MAGIC" + u32 size + u32 count.
--     deck(s) -> { sections = { {magic, offset, size, count} } }.

local XD = {}

XD.PKX_HEAD = 0xE60
XD.CHAR_STRIDE = 0x34
XD.CHAR_MIN_ROWS = 16

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function i32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
local function align32(n) return math.floor((n + 0x1F) / 0x20) * 0x20 end
XD.u32, XD.u16, XD.f32 = u32, u16, f32

-- ---- .pkx -------------------------------------------------------------------------
function XD.pkxHead(s)
  if type(s) ~= "string" or #s < XD.PKX_HEAD then return nil, "too short for an XD .pkx" end
  local dat, gpt, motions, cls = u32(s, 0), u32(s, 8), u32(s, 0x10), i32(s, 0x14)
  if not (dat and dat > 0 and gpt and motions and motions <= 64) then return nil, "not an XD .pkx header" end
  local at = XD.PKX_HEAD + align32(gpt)
  if at + dat > #s then return nil, "the .pkx DAT runs past the file" end
  return { dat = dat, gpt = gpt, gptAt = gpt > 0 and XD.PKX_HEAD or nil, motions = motions,
    size = (cls >= -2 and cls <= 3) and cls or 0, at = at }
end

-- the DAT bytes (HalDat.parse reads them), and the header
function XD.pkxDat(s)
  local h, why = XD.pkxHead(s)
  if not h then return nil, why end
  -- the DAT's first word is its own size: a cheap check of the offset
  if u32(s, h.at) ~= h.dat then return nil, "the .pkx DAT offset does not hold the DAT" end
  return s:sub(h.at + 1, h.at + h.dat), h
end

-- ---- TCOD scripts ---------------------------------------------------------------------
local function cstr(s, o)
  if not o or o < 0 or o >= #s then return nil end
  local e = s:find("\0", o + 1, true) or (#s + 1)
  return s:sub(o + 1, e - 1)
end

function XD.isTcod(s) return type(s) == "string" and #s >= 0x30 and s:sub(1, 4) == "TCOD" end

function XD.tcod(s)
  if not XD.isTcod(s) then return nil, "not a TCOD script" end
  local res = { size = u32(s, 4), sections = {}, by = {}, functions = {}, vectors = {} }
  local o = 0x10
  while o + 0x20 <= #s do
    local magic, size = s:sub(o + 1, o + 4), u32(s, o + 4)
    if not magic:match("^%u%u%u%u$") or not size or size < 0x20 or o + size > #s then break end
    local sec = { magic = magic, offset = o, size = size, count = u32(s, o + 0x10) }
    res.sections[#res.sections + 1] = sec
    res.by[magic] = res.by[magic] or sec
    o = o + size
  end
  if #res.sections == 0 then return nil, "a TCOD script with no sections" end
  -- FTBL: rows of (u32 code offset, u32 name offset from the section's body)
  local ft = res.by.FTBL
  if ft then
    local body = ft.offset + 0x20
    for i = 0, math.min(ft.count or 0, 4096) - 1 do
      local at, nameOff = u32(s, body + i * 8), u32(s, body + i * 8 + 4)
      if not at then break end
      res.functions[#res.functions + 1] = { at = at, name = nameOff and cstr(s, ft.offset + nameOff) or nil }
    end
  end
  -- VECT: f32 triples (positions the script hands natives)
  local vt = res.by.VECT
  if vt then
    local body = vt.offset + 0x20
    for i = 0, math.min(vt.count or 0, 4096) - 1 do
      local x, y, z = f32(s, body + i * 12), f32(s, body + i * 12 + 4), f32(s, body + i * 12 + 8)
      if not z then break end
      res.vectors[#res.vectors + 1] = { x, y, z }
    end
  end
  return res
end

-- ---- the field character table ----------------------------------------------------------
local function charRow(s, o)
  if o + XD.CHAR_STRIDE > #s then return false end
  if s:byte(o + 7) ~= 4 or s:byte(o + 8) ~= 0 then return false end
  local id = u16(s, o + 4)
  return id ~= nil and id > 0 and id < 0x8000
end

-- s: common_rel bytes; known: set of type-4 file ids on the disc.
-- Returns base offset (row 0), row count; or nil, why.
function XD.findCharTable(s, known)
  if type(s) ~= "string" then return nil, "no common_rel" end
  local best, bestN, bestKnown
  local seen = {}
  for start = 0, #s - XD.CHAR_STRIDE, 4 do
    if not seen[start] and charRow(s, start) then
      local n, k, o = 0, 0, start
      while charRow(s, o) do
        seen[o] = true
        n = n + 1
        if known and known[u16(s, o + 4)] then k = k + 1 end
        o = o + XD.CHAR_STRIDE
      end
      if n >= XD.CHAR_MIN_ROWS and (not best or k > bestKnown) then best, bestN, bestKnown = start, n, k end
    end
  end
  if not best then return nil, "no character table in common_rel" end
  -- row 0 is the blank row before the first model row
  return best - XD.CHAR_STRIDE, bestN + 1
end

-- xdnat1: NEXT CACHE candidate (off until a re-import round turns it on): the row's 4 eye parts +0x2F .. +0x32
-- (signed bytes, -1 = none; 0x802A193C plays material clip 1 on them = the blink, src/xd/XdCut7)
XD.ROW_EYES = os.getenv("XDNAT1ROW") ~= "0" -- xdnat1; xdv37: ON in cache 37 (XDNAT1ROW=0 = the v36 rows)
-- xdnat2: (correction) 0x802A193C plays JOINT clip 1 (AnimJoint 1, + ShapeAnim 1 on flag-8 models; MatAnim NULL) on
-- those 4 joints, not a material clip (src/xd/XdCut8). NEXT CACHE candidate with ROW_EYES: the row's 7 MOUTH parts
-- +0x28 .. +0x2E (signed bytes, -1 = none; 35.96 = 0x802A16EC loops joint clip 2 on them)
XD.ROW_MOUTH = os.getenv("XDNAT2ROW") ~= "0" -- xdnat2; xdv37: ON in cache 37 (XDNAT2ROW=0 = the v36 rows)

function XD.charRow(s, o)
  local r = { flags = s:byte(o + 1), file = u16(s, o + 4), walk = f32(s, o + 8), run = f32(s, o + 12),
    radius = f32(s, o + 16), bytes = { s:byte(o + 2, o + 3) } }
  if XD.ROW_EYES and #s >= o + 0x33 then -- xdnat1
    local e = { s:byte(o + 0x30, o + 0x33) }
    for i = 1, 4 do if e[i] >= 128 then e[i] = e[i] - 256 end end
    r.eyes = e
  end
  if XD.ROW_MOUTH and #s >= o + 0x2F then -- xdnat2
    local m = { s:byte(o + 0x29, o + 0x2F) } -- xdnat2
    for i = 1, 7 do if m[i] >= 128 then m[i] = m[i] - 256 end end -- xdnat2
    r.mouth = m -- xdnat2
  end -- xdnat2
  return r
end

-- { [row] = record } (row 0 blank: left out)
function XD.charTable(s, known)
  local base, n = XD.findCharTable(s, known)
  if not base then return nil, n end
  local out = {}
  for r = 1, n - 1 do out[r] = XD.charRow(s, base + r * XD.CHAR_STRIDE) end
  return out, base, n
end

-- ---- DeckData -------------------------------------------------------------------------
function XD.deck(s)
  if type(s) ~= "string" or #s < 0x20 or s:sub(1, 4) ~= "DECK" then return nil, "not a DECK file" end
  local res = { size = u32(s, 4), sections = {} }
  local o = 0x10
  while o + 0x10 <= #s do
    local magic, size = s:sub(o + 1, o + 4), u32(s, o + 4)
    if not magic:match("^%u%u%u%u$") or not size or size < 0x10 or o + size > #s then break end
    res.sections[#res.sections + 1] = { magic = magic, offset = o, size = size, count = u32(s, o + 8) }
    o = o + size
  end
  return res
end

return XD
