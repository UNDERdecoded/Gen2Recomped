-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON XD: STORY PROGRESS + MAP ROOM IN A REAL SAVE (-- gcsave3). No love.* at load.
--
-- The scripts' flags and values (XdState: one store by id) live in the game as bit
-- fields: start.dol 0x801A0364 (get) / 0x801A03A4 (set) look an id up in a 6-byte
-- descriptor row ([r13 - 0x740C]) = { b0, 0, u16 bit position, u16 } where b0 bits 0-5
-- are the width (0 = 1) and bits 6-7 the segment; the segment table ([r13 - 0x74F4],
-- 8-byte rows { size, base }) names three RAM blocks inside the game-state block at
-- 0x80489BD0: segment 1 at +0x00 (8 bytes), 2 at +0x20 (0x20), 3 at +0xA0 (0x180).
-- The rows come from common_rel (common.fsys) with the bit positions 0: the game fills
-- them at boot, per segment, cumulatively in id order (checked against Dolphin RAM for
-- all 2324 ids of the USA disc). A field is read as 64 bits from its word (pos >> 5,
-- big-endian words, bit 0 = the word's lowest bit).
-- The save keeps that game-state block whole as sub-block 8 (byte-identical to RAM after
-- CONTINUE); sub-block 0 (config) keeps the room at +0x1C (u32 room id, the cache index's
-- rec.field.rid) and +0x24 (an outdoor room of the same area: M5_out with the save in
-- M5_labo_2F). No player coordinates in the save: the game starts the room at its own spot.
-- (xdnpc1: wrong - sub-block 1 +0x93C holds CONTINUE's x, y, z and sub-block 15 a snapshot of the room's characters;
-- see GcXdField.)
--
-- rows doc (written by the importer, data/generated/xd_story3.lua; or fromRel on the
-- disc's common_rel): { count = n, b0 = "<n bytes as hex>" }.

local M = {}

-- COLOSSEUM: the same scheme (FORMATS.md "THE FLAG TABLE"; common_rel r13 - 0x7884): 8-byte rows { b0, 0, 0, 0,
-- u16 position (0 on the disc), u16 chain }, areas 1 / 2 / 3 at RAM 0x8042421C +0x00 / +0x20 / +0xA0 (area table
-- r13 - 0x7934, sizes in WORDS: 8 / 0x20 / 0x180) = the decrypted slot at 0x1BDC4 (byte-identical after CONTINUE,
-- Dolphin ccont); the room at config 0x08 + 0x1C (M1_pc_1F = 4) and +0x24 (M1_out = 3), as in XD.
-- (XD's segment sizes are words too: segment 3 = 0x600 bytes, inside sub-block 8's 0x6D0.)

M.DOC = "data/generated/xd_story3.lua"
M.DOCS = { xd = "data/generated/xd_story3.lua", colo = "data/generated/colosseum_story3.lua" }
M.ROW_SIZE = { xd = 6, colo = 8 }
M.COLO_BLOCK, M.COLO_CFG = 0x1BDC4, 0x08
M.SEG_OFF = { [1] = 0x00, [2] = 0x20, [3] = 0xA0 } -- in the game-state block (XD sub-block 8)
M.ROOM, M.AREA_ROOM = 0x1C, 0x24 -- in the config block (XD sub-block 0, Colosseum 0x08)
M.MIN_ROWS = 1000

local floor = math.floor

-- ---- the rows ----------------------------------------------------------------------------------
local function rowOk(s, o, size)
  local b0 = s:byte(o + 1)
  if not b0 or b0 < 0x40 or (b0 % 64) > 32 then return false end
  -- the position word is 0 on the disc: XD bytes 1..3 ({ b0, 0, u16 pos }); Colosseum bytes 4..5 ({ b0, kind,
  -- u16 story order, u16 pos, u16 chain } - checked: the cumulative positions = Dolphin RAM for all 3593 rows)
  local from, to = 1, 3
  if size == 8 then from, to = 4, 5 end
  for k = from, to do if s:byte(o + 1 + k) ~= 0 then return false end end
  return o + size <= #s
end

-- common_rel bytes -> rows doc (the longest run of descriptor rows with their positions still 0).
-- size = 6 (XD, default) or 8 (Colosseum)
function M.fromRel(rel, size)
  size = size or 6
  if type(rel) ~= "string" then return nil, "no common_rel" end
  local best, bestN = nil, 0
  local o = 0
  local n = #rel
  while o + size <= n do
    if rowOk(rel, o, size) then
      local k = 0
      while o + (k + 1) * size <= n and rowOk(rel, o + k * size, size) do k = k + 1 end
      if k > bestN then best, bestN = o, k end
      o = o + k * size
    else
      o = o + 2
    end
  end
  if not best or bestN < M.MIN_ROWS then return nil, "no flag descriptor table in common_rel" end
  local hex = {}
  for i = 0, bestN - 1 do hex[#hex + 1] = ("%02x"):format(rel:byte(best + i * size + 1)) end
  return { count = bestN, b0 = table.concat(hex), relOffset = best }
end

-- rows doc -> layout { count, [id] = { seg, pos, w } } (cumulative per segment)
function M.layout(doc)
  if type(doc) ~= "table" or type(doc.b0) ~= "string" then return nil end
  local n = math.min(doc.count or 0, floor(#doc.b0 / 2))
  if n < 1 then return nil end
  local L = { count = n }
  local pos = { 0, 0, 0 }
  for i = 0, n - 1 do
    local b0 = tonumber(doc.b0:sub(i * 2 + 1, i * 2 + 2), 16) or 0
    local w = b0 % 64
    local seg = floor(b0 / 64)
    if seg >= 1 and seg <= 3 then
      L[i] = { seg = seg, pos = pos[seg], w = (w == 0) and 1 or w }
      pos[seg] = pos[seg] + ((w == 0) and 1 or w)
    end
  end
  return L
end

-- ---- bit fields (t = 1-based byte table, base = 0-based offset of sub-block 8) --------------------
local function u32(t, o) return ((t[o + 1] * 256 + t[o + 2]) * 256 + t[o + 3]) * 256 + t[o + 4] end
local function setU32(t, o, v)
  t[o + 1] = floor(v / 16777216) % 256; t[o + 2] = floor(v / 65536) % 256
  t[o + 3] = floor(v / 256) % 256; t[o + 4] = v % 256
end

-- a field = n1 bits of its word from `bit` up, then (when it crosses) n2 low bits of the next word
-- (the game's 64-bit read; split so no double goes past 2^53)
function M.get(t, base, r)
  local o = base + M.SEG_OFF[r.seg] + floor(r.pos / 32) * 4
  local bit = r.pos % 32
  local n1 = math.min(r.w, 32 - bit)
  local v = floor(u32(t, o) / 2 ^ bit) % 2 ^ n1
  if r.w > n1 then v = v + (u32(t, o + 4) % 2 ^ (r.w - n1)) * 2 ^ n1 end
  return v
end

function M.set(t, base, r, v)
  v = floor(tonumber(v) or 0) % (2 ^ r.w)
  local o = base + M.SEG_OFF[r.seg] + floor(r.pos / 32) * 4
  local bit = r.pos % 32
  local n1 = math.min(r.w, 32 - bit)
  local lo = u32(t, o)
  local old1 = floor(lo / 2 ^ bit) % 2 ^ n1
  setU32(t, o, lo + ((v % 2 ^ n1) - old1) * 2 ^ bit)
  if r.w > n1 then
    local hi = u32(t, o + 4)
    setU32(t, o + 4, hi - (hi % 2 ^ (r.w - n1)) + floor(v / 2 ^ n1))
  end
end

-- every id of the table -> flags (width 1) / vals (wider), as XdState keeps them
function M.readAll(t, base, L)
  local flags, vals = {}, {}
  for i = 0, L.count - 1 do
    local r = L[i]
    if r then
      local v = M.get(t, base, r)
      if v ~= 0 then if r.w == 1 then flags[i] = true else vals[i] = v end end
    end
  end
  return flags, vals
end

-- XdState's flags / vals -> every id of the table (an id the port does not set is 0)
function M.writeAll(t, base, L, flags, vals)
  flags, vals = flags or {}, vals or {}
  for i = 0, L.count - 1 do
    local r = L[i]
    if r then
      local v = vals[i]
      if v == nil then v = flags[i] and 1 or 0 end
      if type(v) == "boolean" then v = v and 1 or 0 end
      M.set(t, base, r, v)
    end
  end
end

-- Colosseum keeps flags and values in one table { [id] = number } (StoryFlags.dump)
function M.readOne(t, base, L)
  local flags, vals = M.readAll(t, base, L)
  local v = {}
  for id in pairs(flags) do v[id] = 1 end
  for id, x in pairs(vals) do v[id] = x end
  return v
end

-- ---- rooms: archive <-> room id from the cache index -------------------------------------------------
function M.roomMaps(index)
  local byRid, byArchive = {}, {}
  for _, rec in ipairs(type(index) == "table" and index.rooms or {}) do
    local rid = rec.field and rec.field.rid
    if rid and rec.archive and rec.archive == rec.name and not byRid[rid] then
      byRid[rid] = rec.archive; byArchive[rec.archive] = rid
    end
  end
  return { byRid = byRid, byArchive = byArchive }
end

-- gcsave4: the world map's unlock values -> area prefix, from the disc's destination rows (XD cache
-- data/generated/xd_r23.lua dests[slot] = { value, room (rid) }, Xd23MapImport) and the room maps above.
-- Value id 0 = always open (0x8001300C) and is left out. { [value id] = "M1", ... }
M.R23 = "data/generated/xd_r23.lua" -- gcsave4
function M.unlocks(r23, maps) -- gcsave4
  local out = {}
  local dests = type(r23) == "table" and r23.dests
  if type(dests) ~= "table" or not maps then return out end
  for _, d in pairs(dests) do
    local arch = type(d) == "table" and d.value and d.value ~= 0 and maps.byRid[d.room]
    local area = arch and arch:match("^(%u%d)_") -- the XdState.visited key (Xd23Map valFn); POKe SPOT rows (esaba_*) have none
    if area then out[d.value] = area end
  end
  return out
end

-- the outdoor room of a room's area ("M5_labo_2F" -> "M5_out"), when the index has one (RECONSTRUCTED rule
-- from the one pair seen: room M5_labo_2F, +0x24 = M5_out)
-- gcsave4: every area maps somewhere (Citadark D6_*, Snagem S2_*, POKe SPOTs ... had none, so an export kept the
-- base save's unrelated room). Order (RECONSTRUCTED; M5_labo_2F -> M5_out is the one Dolphin pair, and it agrees):
--   1. the world map's destination row for the area (maps.areaDest from withDests: D6 -> D6_out_foot, D4 -> D4_out_2,
--      S2 -> S2_out_2; the map's cursor starts on the slot whose room is that id, 0x800130B4),
--   2. <area>_out, 3. the area's lowest-id "_out" room, 4. the room itself (an area with no outdoor room).
function M.areaRoom(maps, archive)
  if type(archive) ~= "string" or not maps then return nil end -- gcsave4
  local area = archive:match("^(%u%d)_") or archive:match("^(%l+)_") -- gcsave4: esaba_A ... too
  if not area then return maps.byArchive[archive] end -- gcsave4
  local d = maps.areaDest and maps.areaDest[area] -- gcsave4
  if d then return d end -- gcsave4
  local out = maps.byArchive[area .. "_out"]
  if out then return out end -- gcsave4
  local best -- gcsave4
  for a, rid in pairs(maps.byArchive) do
    if a:sub(1, #area + 5) == area .. "_out_" and (not best or rid < best) then best = rid end
  end
  return best or maps.byArchive[archive] -- gcsave4
end

-- gcsave4: add the world map's destination rooms (XD xd_r23.lua dests) to room maps: maps.areaDest[area] = rid
function M.withDests(maps, r23) -- gcsave4
  if not maps then return maps end
  maps.areaDest = maps.areaDest or {}
  for _, d in pairs(type(r23) == "table" and type(r23.dests) == "table" and r23.dests or {}) do
    local arch = type(d) == "table" and maps.byRid[d.room]
    local area = arch and (arch:match("^(%u%d)_") or arch:match("^(%l+)_"))
    if area and area ~= "esaba" and not maps.areaDest[area] then maps.areaDest[area] = d.room end
  end
  return maps
end

return M
