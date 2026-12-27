-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE FLOOR TABLE, THE ROOM RELS' TABLES, THE DOOR TABLE (round 2).
-- No love.* here. docs/xd/FORMATS.md "Floors" has the evidence.
--
-- THE FLOOR TABLE (common_rel; its prolog stores it in the DOL's slot
-- FLOOR_SLOT, the row count through slot - 4; start.dol 0x80123198 walks it
-- by +0x02 to find a room): 0x40-byte rows,
--   +0x00 u8 the area   +0x01 u8 THE KIND (xdre40: kept as floor.kind -> rec.field.kind; start.dol 0x801230D0 /
--   XdNat12 gate 3: 1 = a field room, 2 = M1_water_colo / M2_earth_colo + battle stages 0x1F4+, 5/6/7 the 0x384+ floors)
--   +0x02 u16 THE ROOM ID (the id the
--   interaction table, warps and scripts use)
--   +0x08 ADDR32 the room info slot   +0x0C ADDR32 the CHARACTERS record
--   +0x10 ADDR32 the ENTRY POINTS record   +0x14 ADDR32 the BOXES record
--   +0x18 u32 ?   +0x2C u32 THE GIRI GROUP (the room script's GIRI rows with
--   this group are the room's characters)
-- A record is three DOL words a room REL's prolog fills: +0 ?, +4 a pointer
-- to the row COUNT, +8 the TABLE. A room REL (named like its archive) stores
-- its tables there with `lis / addi / stw` (RelModule.prologTables), so a
-- room id is matched to its archive by the slots its REL's prolog writes -
-- the disc's own link, no guessing.
-- Rows (the Colosseum RoomRel layouts): characters 0x24 (RoomRel.npc: u32
-- flags, s16 facing, u16 the character-table row, u16, u16, u32 1, u32,
-- u32 the talk function 0x0100xxxx, f32 x, y, z), entry points 0x10
-- (RoomRel.entry: s16 facing, u16 0, f32 x, y, z), boxes 0x34 (kept raw).
--
-- THE DOOR TABLE (common_rel, found by shape: rows of 0x18 whose first word is
-- 0xFFFFFF01): +0x04 u32 the door's index in its room, +0x08 u16 the room id,
-- +0x0A u16 its open flag, +0x10 u32 the door model's file id (the room
-- model's archive id << 16 | the joint / file part). Used here to name rooms
-- whose REL stores no record (a second check of the match above).

local Rel = require("src.colosseum.RelModule")
local RoomRel = require("src.colosseum.RoomRel")

local F = {}
F.FLOOR_SLOT = 0x804E8A34
F.ROW = 0x40
F.NPC, F.ENTRY, F.BOX = 0x24, 0x10, 0x34
F.DOOR_ROW = 0x18
F.DOOR_MARK = 0xFFFFFF01

local u32, u16 = Rel.u32, Rel.u16

-- { [file offset] = DOL address } for a module's ADDR32 words pointing into the DOL
local function addr32(m)
  local out = {}
  for _, r in ipairs(m.relocs) do
    if r.module == 0 and r.type == Rel.ADDR32 then
      local sec = m.sections[r.sec]
      if sec and sec.off > 0 then out[sec.off + r.off] = r.addend end
    end
  end
  return out
end

-- common_rel -> { [room id] = floor row } (nil, why when the slot is missing)
function F.floors(commonRel)
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil, "no common_rel" end
  local tabs = Rel.prologTables(m)
  local off, n = Rel.table(m, tabs, F.FLOOR_SLOT)
  if not off or not n or n <= 0 or n > 4096 or off + n * F.ROW > #commonRel then return nil, "no floor table" end
  local ptr = addr32(m)
  local out, count = {}, 0
  for i = 0, n - 1 do
    local o = off + i * F.ROW
    local rid = u16(commonRel, o + 2)
    out[rid] = { rid = rid, row = i, area = commonRel:byte(o + 1), kind = commonRel:byte(o + 2), info = ptr[o + 8], npcs = ptr[o + 0x0C], -- xdre40: + kind (+0x01)
      entries = ptr[o + 0x10], boxes = ptr[o + 0x14], giri = u32(commonRel, o + 0x2C), w18 = u32(commonRel, o + 0x18) }
    count = count + 1
  end
  return out, count
end

-- a room REL's prolog tables: { tabs = {slot -> file offset}, raw, m }
function F.roomRel(s)
  local m, why = Rel.parse(s)
  if not m then return nil, why end
  return { m = m, raw = s, tabs = Rel.prologTables(m) }
end

-- a record's table: file offset, count (nil when this REL does not fill it)
function F.record(rr, rec)
  if not (rr and rec) then return nil end
  local off, co = rr.tabs[rec + 8], rr.tabs[rec + 4]
  if not off then return nil end
  local n = co and u32(rr.raw, co) or 0
  if not n or n > 4096 then return nil end
  return off, n
end

-- does this room REL fill this floor row's records?
function F.owns(rr, floor)
  for _, k in ipairs({ "npcs", "entries", "boxes" }) do
    if floor[k] and rr.tabs[floor[k] + 8] then return true end
  end
  return false
end

-- the room's tables: { npcs = {RoomRel.npc...}, entries = {...}, boxes = { {raw floats} } }
function F.tables(rr, floor)
  local res = { npcs = {}, entries = {}, boxes = {} }
  local s = rr.raw
  local off, n = F.record(rr, floor.npcs)
  if off then for i = 0, n - 1 do if off + (i + 1) * F.NPC <= #s then res.npcs[#res.npcs + 1] = RoomRel.npc(s, off + i * F.NPC) end end end
  off, n = F.record(rr, floor.entries)
  if off then for i = 0, n - 1 do if off + (i + 1) * F.ENTRY <= #s then res.entries[#res.entries + 1] = RoomRel.entry(s, off + i * F.ENTRY) end end end
  off, n = F.record(rr, floor.boxes)
  if off then
    for i = 0, n - 1 do
      local o = off + i * F.BOX
      if o + F.BOX <= #s then
        local b = {}
        for k = 0, 12 do b[k + 1] = RoomRel.f32(s, o + k * 4) end
        b.shape = s:byte(o + 1) -- xd34s: +0x00 u8 the camera zone's shape (Xd34Cam)
        res.boxes[#res.boxes + 1] = b
      end
    end
  end
  return res
end

-- match room ids to archives: rels = { [archive] = roomRel }; returns
-- { [rid] = archive }, { [archive] = rid }
function F.match(floors, rels)
  local byRid, byArchive = {}, {}
  local names = {}
  for a in pairs(rels) do names[#names + 1] = a end
  table.sort(names)
  -- xd20 (r24 story): the floors in rid order with rid 0 LAST - a rid-0 row sharing a floor's records (D6_fort_5F's
  -- with floor 83) took the REL first in pairs() order, so floor 83 had no room: every link to it was dropped (to = false)
  local rids = {}
  for rid in pairs(floors) do rids[#rids + 1] = rid end
  table.sort(rids, function(a, b) if (a == 0) ~= (b == 0) then return b == 0 end; return a < b end)
  for _, rid in ipairs(rids) do
    local fl = floors[rid]
    for _, a in ipairs(names) do
      if not byArchive[a] and F.owns(rels[a], fl) then byRid[rid], byArchive[a] = a, rid; break end
    end
  end
  return byRid, byArchive
end

-- ---- the door table ----------------------------------------------------------------------
function F.findDoors(s)
  if type(s) ~= "string" then return {} end
  local best, bestN = nil, 0
  local o = 0
  local n = #s - F.DOOR_ROW
  while o <= n do
    if u32(s, o) == F.DOOR_MARK then
      local k, p = 0, o
      while p + F.DOOR_ROW <= #s and u32(s, p) == F.DOOR_MARK do k = k + 1; p = p + F.DOOR_ROW end
      if k > bestN then best, bestN = o, k end
      o = p
    else
      o = o + 4
    end
  end
  local rows = {}
  for i = 0, bestN - 1 do
    local p = best + i * F.DOOR_ROW
    rows[#rows + 1] = { index = u32(s, p + 4), rid = u16(s, p + 8), flag = u16(s, p + 0x0A), model = u32(s, p + 0x10) }
  end
  return rows, best
end

return F
