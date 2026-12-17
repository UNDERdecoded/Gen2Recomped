-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COMMON_REL'S TABLES BY THE DOL'S GLOBALS (round 12, cacheVersion 11).
--
-- No love.* here. common_rel's prolog stores each of its tables into a DOL
-- global (RelModule.prologTables); the DOL's code reads them through those
-- globals, so the tables below are found by the global the code reads
-- (FORMATS.md "common_rel's tables"):
--
--   SOUND SETS (r13 - 0x798C; the window code's 0x8005D7F8 / 0x8005D798):
--     10-byte rows of five u16 sound ids; a window row's byte 0 & 7 picks
--     the row; the window code plays +0 on open, +2 on close, +4 on a
--     cursor move, +6 on a decision (A), +8 on a cancel (B)
--   TRAINERS (r13 - 0x78FC; getter id * 0x34): 0x34-byte rows: +0x04 u16
--     the first of the trainer's POKeMON rows (six slots), +0x08 u32 the
--     name id; +0x02 / +0x06 / +0x12 u16 and the u32s at +0x24 / +0x28 /
--     +0x2C (text ids) are kept, meaning **unverified**
--   TRAINER POKeMON (r13 - 0x790C; getter id * 0x50): 0x50-byte rows:
--     +0x00 u8 ability slot, +0x01 gender, +0x02 nature, +0x04 level,
--     +0x0A u16 species (the species table's index), +0x0C u16 ball,
--     moves: u16 at +0x36 + 8k (k = 0..3); empty rows hold 0xFFFF species
--     (checked: each named story trainer's slots hold species and moves of
--     the game's first battles; the columns other than species / level /
--     moves are **unverified**)
--   BATTLES (r13 - 0x78CC; native 102's table): 0x38-byte rows; the
--     trainers of the battle's sides at +0x18 + 8k (k = 0..3; side 0 is the
--     player's own trainer row)
--   SCENES (r13 - 0x7864; 0x800FF788 looks a scene id up): 0x4C-byte rows,
--     +0x0C u32 the scene id, +0x04 u32 the archive it loads (the fsys
--     header's id): the field menu's P*DA is scene 0x392, ITEMS 0x38F
--
-- PATH: { soundSets = { [set] = { open, close, move, decide, cancel } },
--         trainers = { [id] = { n, first, a, b, c, t = { 3 text ids } } },
--         mons = { [row] = { sp, lv, nature, gender, ability, ball, moves } },
--         battles = { [id] = { sides = { 4 trainer ids } } },
--         scenes = { [scene id] = archive id } }

local Rel = require("src.colosseum.RelModule")

local T = {}

T.PATH = "data/generated/colosseum_tables.lua"
local R13 = 0x80480820
T.SLOT = {
  soundSets = R13 - 0x798C, trainers = R13 - 0x78FC, mons = R13 - 0x790C,
  battles = R13 - 0x78CC, scenes = R13 - 0x7864,
}
T.ROW = { soundSets = 10, trainers = 0x34, mons = 0x50, battles = 0x38, scenes = 0x4C }
T.MON_SLOTS = 6
T.MAX_ROWS = 20000

local u32, u16, byte = Rel.u32, Rel.u16, string.byte

local function rows(m, tabs, key)
  local off, n = Rel.table(m, tabs, T.SLOT[key])
  if not off or not n or n <= 0 or n > T.MAX_ROWS then return nil end
  if off + n * T.ROW[key] > #m.raw then return nil end
  return off, n
end

function T.build(relBytes)
  local m = Rel.parse(relBytes)
  if not m then return nil end
  local s = m.raw
  local tabs = Rel.prologTables(m)
  local doc = { version = 1, soundSets = {}, trainers = {}, mons = {}, battles = {}, scenes = {}, counts = {} }
  local off, n = rows(m, tabs, "soundSets")
  if off then
    for i = 0, n - 1 do
      local o = off + i * 10
      doc.soundSets[i] = { open = u16(s, o), close = u16(s, o + 2), move = u16(s, o + 4), decide = u16(s, o + 6), cancel = u16(s, o + 8) }
    end
    doc.counts.soundSets = n
  end
  local moff, mn = rows(m, tabs, "mons")
  local function mon(i)
    if not moff or i < 0 or i >= mn then return nil end
    local o = moff + i * 0x50
    local sp = u16(s, o + 0x0A)
    if sp == 0 or sp == 0xFFFF then return nil end
    local mv = {}
    for k = 0, 3 do
      local v = u16(s, o + 0x36 + 8 * k)
      if v and v > 0 and v ~= 0xFFFF then mv[#mv + 1] = v end
    end
    return { sp = sp, lv = byte(s, o + 5), nature = byte(s, o + 3), gender = byte(s, o + 2), ability = byte(s, o + 1),
      ball = u16(s, o + 0x0C), moves = mv }
  end
  doc.counts.monRows = mn
  local toff, tn = rows(m, tabs, "trainers")
  local monsKept = 0
  if toff then
    for i = 0, tn - 1 do
      local o = toff + i * 0x34
      local nid, first = u32(s, o + 8), u16(s, o + 4)
      if nid and nid > 0 then
        doc.trainers[i] = { n = nid, first = first, a = u16(s, o + 2), b = u16(s, o + 6), c = u16(s, o + 0x12),
          t = { u32(s, o + 0x24), u32(s, o + 0x28), u32(s, o + 0x2C) } }
        for k = 0, T.MON_SLOTS - 1 do
          local r = first + k
          if first > 0 and not doc.mons[r] then
            local v = mon(r)
            if v then doc.mons[r] = v; monsKept = monsKept + 1 end
          end
        end
      end
    end
    doc.counts.trainers = tn
  end
  doc.counts.mons = monsKept
  local boff, bn = rows(m, tabs, "battles")
  if boff then
    for i = 0, bn - 1 do
      local o = boff + i * 0x38
      local sides, any = {}, false
      for k = 0, 3 do sides[k + 1] = u16(s, o + 0x18 + 8 * k); if sides[k + 1] > 0 and k > 0 then any = true end end
      if any then doc.battles[i] = { sides = sides } end
    end
    doc.counts.battles = bn
  end
  local soff, sn = rows(m, tabs, "scenes")
  if soff then
    for i = 0, sn - 1 do
      local o = soff + i * 0x4C
      local id, arc = u32(s, o + 0x0C), u32(s, o + 4)
      if id and arc then doc.scenes[id] = arc end
    end
    doc.counts.scenes = sn
  end
  return doc
end

function T.write(imp, relBytes)
  local doc = T.build(relBytes)
  if not doc then return nil end
  imp:_write(T.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.trainers = doc.counts.trainers or 0
  imp.stats.trainerMons = doc.counts.mons or 0
  imp.stats.soundSets = doc.counts.soundSets or 0
  return doc
end

-- run time: a battle's opponents (native 102's id) -> { { name id, mons = { mon rows } } }
function T.battle(doc, id)
  local b = doc and doc.battles and doc.battles[id]
  if not b then return nil end
  local out = {}
  for k = 2, #b.sides do
    local tid = b.sides[k]
    local tr = tid and tid > 0 and doc.trainers[tid]
    if tr then
      local mons = {}
      for j = 0, T.MON_SLOTS - 1 do
        local v = doc.mons[tr.first + j]
        if v then mons[#mons + 1] = v end
      end
      out[#out + 1] = { id = tid, n = tr.n, mons = mons }
    end
  end
  return out
end

return T
