-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A ROOM'S REL MODULE (fsys type 0x1C): the room's placement tables (round 4).
--
-- No love.* here. Every room archive carries a small GameCube REL (version
-- 3) named after the room. Its code section is only a prolog that stores
-- pointers to the data section's tables into the DOL's globals; the data
-- section holds the room's placements. Big-endian, offsets from the file
-- start:
--
--   header  0x00 module id, 0x0C section count, 0x10 section table offset,
--           0x24 relocation offset, 0x28 import table offset, 0x2C its size
--   section table: per section (u32 offset | exec bit, u32 size)
--   imports: (u32 module id, u32 relocation list offset); module 0 = the DOL
--   relocations (8 bytes): u16 offset delta, u8 type, u8 section, u32 addend
--     type 0xCA (R_DOLPHIN_SECTION) starts a section, 0xCB ends the list,
--     type 1 (ADDR32) is a pointer word, 4/6 (ADDR16_LO/HA) code halves
--
-- The data section starts with a small header (u32 0, u32 0, a u8 room
-- number, flags) followed by tables. Each table is described by a pair of
-- pointer words the relocations point at: a pointer to a u32 COUNT and a
-- pointer to the table. Kinds by entry size (FORMATS.md "Room REL"):
--   0x10  entry points: u16 facing (degrees, signed), u16 0, f32 x, y, z
--   0x24  characters (NPCs): u32 flags, s16 facing (degrees), u16 model id,
--         u16 character id, u16 0, u32 1, u32 0, u32 script function
--         (0x0100xxxx or 0), f32 x, y, z
--   other strides are kept raw (positions / boxes not interpreted yet).

local R = {}

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then error(("rel read past end at 0x%X"):format(o), 0) end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function s16(s, o) local v = u16(s, o); return v >= 32768 and v - 65536 or v end
local function f32(s, o)
  local v = u32(s, o)
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
R.u32, R.f32 = u32, f32

R.ENTRY = 0x10
R.BOX = 0x18
R.NPC = 0x24
R.KINDS = { { size = R.NPC, kind = "npcs" }, { size = R.BOX, kind = "boxes" }, { size = R.ENTRY, kind = "entries" } }

-- The module's header, sections and its own (self-module) relocations.
function R.parseModule(s)
  if type(s) ~= "string" or #s < 0x4C then return nil, "too short for a REL" end
  local m = { id = u32(s, 0), sections = {}, version = u32(s, 0x1C) }
  local nsec, secOff = u32(s, 0x0C), u32(s, 0x10)
  if nsec > 64 or secOff + nsec * 8 > #s then return nil, "section table outside the file" end
  for i = 0, nsec - 1 do
    local o, size = u32(s, secOff + i * 8), u32(s, secOff + i * 8 + 4)
    m.sections[i] = { offset = o - o % 2, exec = o % 2 == 1, size = size }
  end
  local impOff, impSize = u32(s, 0x28), u32(s, 0x2C)
  m.relocs = {}
  for k = 0, math.floor(impSize / 8) - 1 do
    local mod, relOff = u32(s, impOff + k * 8), u32(s, impOff + k * 8 + 4)
    if mod == m.id then
      local pos, sec = 0, nil
      local o = relOff
      for _ = 1, 65536 do
        if o + 8 > #s then break end
        local delta, typ, rsec, add = u16(s, o), s:byte(o + 3), s:byte(o + 4), u32(s, o + 4)
        o = o + 8
        if typ == 0xCB then break end
        if typ == 0xCA then sec, pos = rsec, 0
        else
          pos = pos + delta
          if typ == 1 and sec then
            m.relocs[#m.relocs + 1] = { section = sec, offset = pos, target = rsec, addend = add }
          end
        end
      end
    end
  end
  return m
end

-- The data section's tables: { { count, offset (file), stride, kind } }.
function R.tables(s, m)
  -- the data section: the one non-exec section the pointer words live in
  local data
  for _, r in ipairs(m.relocs) do
    local sec = m.sections[r.section]
    if sec and not sec.exec and sec.size > 0 and r.target == r.section then data = r.section; break end
  end
  if not data then return {}, nil end
  local sec = m.sections[data]
  local base = sec.offset
  -- pointer words in order of their position
  local ptrs = {}
  for _, r in ipairs(m.relocs) do
    if r.section == data and r.target == data then ptrs[#ptrs + 1] = r end
  end
  table.sort(ptrs, function(a, b) return a.offset < b.offset end)
  -- every referenced offset bounds the tables before it
  local marks = { sec.size }
  for _, r in ipairs(ptrs) do marks[#marks + 1] = r.addend; marks[#marks + 1] = r.offset end
  table.sort(marks)
  local function nextMark(o)
    for _, v in ipairs(marks) do if v > o then return v end end
    return sec.size
  end
  local out = {}
  local used = {}
  for i = 1, #ptrs - 1 do
    local a, b = ptrs[i], ptrs[i + 1]
    -- a (count pointer) directly followed by b (table pointer)
    if not used[i] and b.offset == a.offset + 4 and a.addend + 4 <= sec.size then
      local count = u32(s, base + a.addend)
      if count > 0 and count < 4096 then
        local span = nextMark(b.addend) - b.addend
        local t = { count = count, offset = base + b.addend, rel = b.addend, span = span,
          stride = math.floor(span / count), kind = "raw" }
        -- the entry size: the known kinds whose rows fill the span (a table
        -- may carry up to 8 bytes of padding / a terminator after its rows)
        for _, k in ipairs(R.KINDS) do
          if count * k.size <= span and span < count * k.size + 8 then t.stride, t.kind = k.size, k.kind; break end
        end
        -- story r74: Agate's M3_out keeps 64 bytes after its 12 character rows (no pointer bounds them), so the span
        -- test read them as raw and Agate Village had no villagers (and no talks: 60 native-54 calls to its rows).
        -- A table whose rows all have the character row's shape (+0x0A u16 0, the script word 0 or 0x0100xxxx) is a
        -- character table however much follows it. The disc scan (scratch r74 lua74/relscan74.lua): M3_out only.
        if t.kind == "raw" and count * R.NPC <= span and R.npcRows(s, base + b.addend, count) then t.stride, t.kind = R.NPC, "npcs" end
        -- story r77 (cache 76): the same for 0x18-row box tables (M1_out 14 rows + 40 bytes, M2_enter_1F_2 3 + 16)
        if t.kind == "raw" and count * R.BOX <= span and R.boxRows(s, base + b.addend, count) then t.stride, t.kind = R.BOX, "boxes" end
        out[#out + 1] = t
        used[i], used[i + 1] = true, true
      end
    end
  end
  return out, base, sec
end

-- story r74: do count rows at o all have the character row's shape?
function R.npcRows(s, o, count)
  for i = 0, count - 1 do
    local r = o + i * R.NPC
    if r + R.NPC > #s then return false end
    local sc = u32(s, r + 0x14)
    if u16(s, r + 0x0A) ~= 0 or not (sc == 0 or math.floor(sc / 65536) == 0x100) then return false end
  end
  return true
end

-- story r77: do count 0x18-byte rows at o all read as six plain floats (finite, |v| < 100000)?
function R.boxRows(s, o, count)
  for i = 0, count * 6 - 1 do
    local p = o + i * 4
    if p + 4 > #s then return false end
    local v = f32(s, p)
    local e = math.floor(u32(s, p) / 8388608) % 256
    if e == 255 or v ~= v or math.abs(v) >= 100000 then return false end
  end
  return true
end

function R.npc(s, o)
  return { flags = u32(s, o), facing = s16(s, o + 4), model = u16(s, o + 6), char = u16(s, o + 8),
    script = u32(s, o + 0x14), x = f32(s, o + 0x18), y = f32(s, o + 0x1C), z = f32(s, o + 0x20),
    behav = u32(s, o + 0x10) } -- round 11: the behaviour loop (a trainer's sight check)
end

-- six floats: a box (FORMATS.md: centre / size reading unverified)
function R.box(s, o)
  local b = {}
  for i = 1, 6 do b[i] = f32(s, o + (i - 1) * 4) end
  return b
end

function R.entry(s, o)
  return { facing = s16(s, o), x = f32(s, o + 4), y = f32(s, o + 8), z = f32(s, o + 12) }
end

-- Decode a room REL: { room = n, entries = {...}, npcs = {...}, raw = {...} }
function R.decode(s)
  local m, err = R.parseModule(s)
  if not m then return nil, err end
  local tables, base, sec = R.tables(s, m)
  local res = { module = m.id, entries = {}, npcs = {}, boxes = {}, raw = {}, tables = #tables }
  if base and sec.size >= 12 then res.roomByte = s:byte(base + 10); res.header = u32(s, base + 8) end
  for _, t in ipairs(tables) do
    if t.kind == "npcs" then
      for i = 0, t.count - 1 do res.npcs[#res.npcs + 1] = R.npc(s, t.offset + i * R.NPC) end
    elseif t.kind == "boxes" then
      for i = 0, t.count - 1 do res.boxes[#res.boxes + 1] = R.box(s, t.offset + i * R.BOX) end
    elseif t.kind == "entries" then
      for i = 0, t.count - 1 do res.entries[#res.entries + 1] = R.entry(s, t.offset + i * R.ENTRY) end
    else
      res.raw[#res.raw + 1] = { count = t.count, stride = t.stride, span = t.span, offset = t.offset }
    end
  end
  return res
end

return R
