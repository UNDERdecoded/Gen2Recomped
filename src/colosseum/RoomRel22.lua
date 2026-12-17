-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ENTRY POINTS THE ROOM REL'S PROLOG STORES (round 22, cacheVersion 21).
-- No love.* here.
--
-- RoomRel (round 4) finds a room REL's tables through the pointer words of
-- its data section. A few rooms keep NO such words: their prolog stores the
-- tables straight into the DOL's globals (`lis / addi / stw`, RelModule's
-- prolog reading). The floor table's +0x18 is the address of a three-word
-- record { 0, count, table } the prolog fills - the room's ENTRY POINTS
-- (0x10-byte rows: s16 facing, u16 0, f32 x, y, z), which a transition's
-- entry number indexes. On the USA disc three field rooms have their entry
-- points only there: the Outskirt Stand (outside and the shop - the new
-- game starts at the shop's entry 1) and the Pyrite Colosseum's second
-- lobby. Without them the field fell back to the floor nearest the room's
-- middle (round 21's new game stood off the shop's floor).
--
-- Here the prolog's records are read by SHAPE (record = count slot followed
-- by its table slot; the table's span up to the next stored address fits
-- count x 0x10 rows whose facing / zero word / floats read as positions),
-- and used only when the data section gave no entry points. The surveyed
-- disc: the rows found this way equal the ones the floor table's +0x18 names
-- for all three rooms.

local RM = require("src.colosseum.RelModule")

local M = {}
M.ENTRY = 0x10
M.MAX_COORD = 20000
M.stats = { filled = 0 }

local function s16(v) return v >= 32768 and v - 65536 or v end
local function f32(s, o)
  local v = RM.u32(s, o)
  if not v then return nil end
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 255 then return nil end
  if e == 0 then return sign * m * 2 ^ -149 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

local function rowOk(s, o)
  local fa, z = RM.u16(s, o), RM.u16(s, o + 2)
  if not fa or z ~= 0 then return false end
  fa = s16(fa)
  if fa < -360 or fa > 360 then return false end
  for k = 4, 12, 4 do
    local v = f32(s, o + k)
    if not v or math.abs(v) > M.MAX_COORD then return false end
  end
  return true
end

-- { { offset, count } } candidate entry tables stored by the prolog
function M.candidates(s)
  local m = RM.parse(s)
  if not m then return {} end
  local ok, t = pcall(RM.prologTables, m)
  if not ok or type(t) ~= "table" then return {} end
  local marks = {}
  for _, off in pairs(t) do marks[#marks + 1] = off end
  table.sort(marks)
  local function nextMark(o)
    for _, v in ipairs(marks) do if v > o then return v end end
    return #s
  end
  local out = {}
  for slot, off in pairs(t) do
    local co = t[slot - 4]
    local n = co and RM.u32(s, co)
    if n and n > 0 and n < 256 then
      local span = nextMark(off) - off
      if n * M.ENTRY <= span and span < n * M.ENTRY + 8 and off + n * M.ENTRY <= #s then
        local good = true
        for i = 0, n - 1 do if not rowOk(s, off + i * M.ENTRY) then good = false; break end end
        if good then out[#out + 1] = { offset = off, count = n, slot = slot } end
      end
    end
  end
  table.sort(out, function(a, b) return a.slot < b.slot end)
  return out
end

-- res = RoomRel.decode's result: entry points filled when it found none
function M.fill(s, res)
  if type(res) ~= "table" or (res.entries and #res.entries > 0) then return res end
  local c = M.candidates(s)
  if #c ~= 1 then return res end
  local R = require("src.colosseum.RoomRel")
  res.entries = res.entries or {}
  for i = 0, c[1].count - 1 do res.entries[#res.entries + 1] = R.entry(s, c[1].offset + i * M.ENTRY) end
  res.entriesFrom = "prolog"
  M.stats.filled = M.stats.filled + 1
  return res
end

return M
