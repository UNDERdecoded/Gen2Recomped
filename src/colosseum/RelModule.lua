-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A GAMECUBE REL MODULE'S RELOCATIONS AND ITS PROLOG'S TABLES (round 12).
--
-- No love.* here. RoomRel reads a room REL's own (self-module) pointer
-- words; this reads EVERY relocation, the DOL's (module 0) included, so the
-- prolog's stores can be followed: common_rel's prolog is a run of
--
--     lis   r9,  HA(dol slot)        ; relocation: module 0, ADDR16_HA
--     lis   r11, HA(table)           ; relocation: this module, ADDR16_HA
--     addi  r0,  r11, LO(table)      ; relocation: this module, ADDR16_LO
--     stw   r0,  LO(dol slot)(r9)    ; relocation: module 0, ADDR16_LO
--
-- i.e. "the DOL's global at <slot> = this module's <table>". The DOL then
-- reads the table through that global (lwz rX, slot(r13)), so a table the
-- DOL code uses is found by the global's address: the slot's address is a
-- code constant (FORMATS.md "REL modules"), the table and its row count are
-- the disc's. A table's count is the u32 its neighbour slot (slot - 4)
-- points at (the prolog stores both).
--
-- REL v3 layout (big-endian, offsets from the file start):
--   0x00 module id, 0x0C section count, 0x10 section table offset,
--   0x24 relocation table offset, 0x28 import table offset, 0x2C its size,
--   0x30 u8 prolog section, 0x34 u32 prolog offset (in that section)
--   section table: per section u32 offset (| 1 = executable), u32 size
--   imports: per module u32 module id, u32 its relocation list's offset
--   relocation (8 bytes): u16 offset delta, u8 type, u8 section, u32 addend;
--     0xCA (R_DOLPHIN_SECTION) starts a section (offset 0), 0xCB ends the
--     list, 0xC9 (NOP) only moves the offset; types 1 ADDR32, 4 ADDR16_LO,
--     5 ADDR16_HI, 6 ADDR16_HA, 10 REL24

local M = {}

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
M.u32, M.u16 = u32, u16

M.LO, M.HI, M.HA, M.ADDR32 = 4, 5, 6, 1
M.SECTION, M.END, M.NOP = 0xCA, 0xCB, 0xC9

-- parse(s) -> module { id, sections = { [i] = { off, size, exec } }, relocs = { {
--   sec, off (in the section), type, module, tsec, addend } } } or nil, reason
function M.parse(s)
  if type(s) ~= "string" or #s < 0x40 then return nil, "too short for a REL" end
  local nsec, secOff = u32(s, 0x0C), u32(s, 0x10)
  if not nsec or nsec > 64 or secOff + nsec * 8 > #s then return nil, "bad section table" end
  local m = { id = u32(s, 0), version = u32(s, 0x1C), sections = {}, relocs = {}, raw = s,
    prologSec = byte(s, 0x31), prolog = u32(s, 0x34) }
  for i = 0, nsec - 1 do
    local o, sz = u32(s, secOff + i * 8), u32(s, secOff + i * 8 + 4)
    m.sections[i] = { off = o - o % 2, exec = o % 2 == 1, size = sz }
  end
  local impOff, impSize = u32(s, 0x28), u32(s, 0x2C)
  if not impOff or impOff + impSize > #s then return nil, "bad import table" end
  for k = 0, math.floor(impSize / 8) - 1 do
    local mod, p = u32(s, impOff + k * 8), u32(s, impOff + k * 8 + 4)
    local cur, where = nil, 0
    for _ = 1, 400000 do -- a cap: a list ends with 0xCB
      if not p or p + 8 > #s then break end
      -- (byte() is 1-based: p + 3 / p + 4 are the entry's bytes 2 / 3)
      local d, t, sec, add = u16(s, p), byte(s, p + 3), byte(s, p + 4), u32(s, p + 4)
      p = p + 8
      where = where + d
      if t == M.END then break end
      if t == M.SECTION then cur, where = sec, 0
      elseif t ~= M.NOP and cur then
        m.relocs[#m.relocs + 1] = { sec = cur, off = where, type = t, module = mod, tsec = sec, addend = add }
      end
    end
  end
  return m
end

-- a relocation's target: a DOL address (module 0) or this module's FILE
-- offset (its own sections); nil for another module
function M.target(m, r)
  if r.module == 0 then return r.addend, "dol" end
  if r.module == m.id then
    local sec = m.sections[r.tsec]
    if sec and sec.off > 0 then return sec.off + r.addend, "self" end
  end
  return nil
end

-- The prolog's stores: { [dol slot address] = file offset of the table } (see
-- the header). Walks the code sections' relocations in order.
function M.prologTables(m)
  local out, lastSelf = {}, nil
  local list = {}
  for _, r in ipairs(m.relocs) do
    local sec = m.sections[r.sec]
    if sec and sec.exec then list[#list + 1] = r end
  end
  table.sort(list, function(a, b) if a.sec ~= b.sec then return a.sec < b.sec end return a.off < b.off end)
  for _, r in ipairs(list) do
    local t, kind = M.target(m, r)
    if kind == "self" and r.type == M.LO then lastSelf = t
    elseif kind == "dol" and r.type == M.LO and lastSelf then
      out[t] = lastSelf
      lastSelf = nil
    end
  end
  return out
end

-- a table by its DOL slot: (file offset, row count) - the count from the
-- neighbour slot (slot - 4), nil when the prolog stores no count there
function M.table(m, tables, slot)
  local off = tables[slot]
  if not off then return nil end
  local co = tables[slot - 4]
  local n = co and u32(m.raw, co)
  return off, n
end

return M
