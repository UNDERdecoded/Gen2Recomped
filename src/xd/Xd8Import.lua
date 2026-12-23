-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 8'S LAYERS AT IMPORT (cacheVersion 10). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Round 8"):
--   * THE WORLD MAP'S DESTINATIONS: common_rel slot 0x804E87DC (count at - 4),
--     0x24-byte rows, row k = map slot k (start.dol 0x80013158): +0x04 u32 the
--     UNLOCK value id (0 = always open; 0x8001300C reads it, 0x80012FD8 sets it
--     to 2), +0x1C u32 the destination's ROOM id (0x80013044 / 0x800130B4),
--     +0x20 u32 its description id.
--   * THE STORY MILESTONES: slot 0x804E893C, 0x20-byte rows: +0x00 u32 a room id
--     (low 16 bits; the high byte a flag), +0x08 u32 the story value the row
--     starts at (0x80012F0C compares game value 0x3C4 with it), +0x1C u32 a message
--     id. The map's stage lists name a milestone ROW (not a story value).
--   * THE BATTLE STAGES: a battle row's +0x07 names a FIELD row (slot 0x804E897C,
--     0x18 bytes: +0x02 u16 the stage's floor id); the floor table's row of that
--     id (slot 0x804E8A34, 0x40 bytes) holds the floor's ARCHIVE id at +0x2C;
--     GSfsys.toc names the archive.
--   * THE POKeMON FACES: poke_face.fsys's GTX pictures (faceNNN), kept as read.
-- Written: xd_r8.lua = { dests = { [k] = { value, room, desc } }, milestones = { [k] =
--   { room, story, msg } }, stages = { [field] = archive name }, faces = { [n] = path } }

local X = {}

X.PATH = "data/generated/xd_r8.lua"
X.FACE_DIR = "data/generated/xd_face8/"
X.SLOTS = { dests = 0x804E87DC, milestones = 0x804E893C, fields = 0x804E897C, floors = 0x804E8A34 }
X.ROWS = { dests = 0x24, milestones = 0x20, fields = 0x18, floors = 0x40 }
X.FLOOR_ARCHIVE = 0x2C

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function slot(rel, at)
  local Rel = require("src.colosseum.RelModule")
  local m = type(rel) == "string" and Rel.parse(rel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), at)
  if not off or not n or n <= 0 or n > 8192 then return nil end
  return off, n
end

-- pure row readers (s, offset, count)
function X.destRows(s, off, n)
  local out = {}
  for k = 0, n - 1 do
    local o = off + k * X.ROWS.dests
    if o + X.ROWS.dests > #s then break end
    out[k] = { value = u32(s, o + 4), room = u32(s, o + 0x1C) % 0x10000, desc = u32(s, o + 0x20) }
  end
  return out
end
function X.milestoneRows(s, off, n)
  local out = {}
  for k = 0, n - 1 do
    local o = off + k * X.ROWS.milestones
    if o + X.ROWS.milestones > #s then break end
    out[k] = { room = u32(s, o) % 0x10000, story = u32(s, o + 8), msg = u32(s, o + 0x1C) }
  end
  return out
end
-- fields -> floor id -> archive id (pure): { [field] = archive id }
function X.stageIds(s, offF, nF, offL, nL)
  local arch = {}
  for k = 0, nL - 1 do
    local o = offL + k * X.ROWS.floors
    if o + X.ROWS.floors > #s then break end
    local rid = u16(s, o + 2)
    if rid then arch[rid] = u32(s, o + X.FLOOR_ARCHIVE) end
  end
  local out = {}
  for k = 0, nF - 1 do
    local o = offF + k * X.ROWS.fields
    if o + X.ROWS.fields > #s then break end
    local rid = u16(s, o + 2)
    if rid and arch[rid] and arch[rid] > 0 then out[k] = arch[rid] end
  end
  return out
end
-- GSfsys.toc: { [archive id] = name } (pure)
function X.tocNames(toc)
  if type(toc) ~= "string" or toc:sub(1, 4) ~= "GLLA" then return {} end
  local n, ro = u32(toc, 8), u32(toc, 0x10)
  local out = {}
  for k = 0, (n or 0) - 1 do
    local id, no = u32(toc, ro + k * 16), u32(toc, ro + k * 16 + 4)
    local e = no and toc:find("%z", no + 1)
    if id and e then out[id] = toc:sub(no + 1, e - 1) end
  end
  return out
end

function X.collect(imp, fs, archive)
  if archive ~= "poke_face" then return end
  imp.faces8 = imp.faces8 or {}
  for _, e in ipairs(fs.entries) do
    local n = e.fileType == 0x12 and tonumber((e.name or ""):match("^face(%d+)$"))
    local nd = e.fileType == 0x12 and tonumber((e.name or ""):match("^face(%d+)dark$")) -- xd38m: the dark forms (face249dark = XD001, Xd28Dark.darkFace)
    if n or nd then
      local ok, b = pcall(fs.read, fs, e)
      if ok and type(b) == "string" then
        local rel = nd and ("%sface%03ddark.gtx"):format(X.FACE_DIR, nd) or ("%sface%03d.gtx"):format(X.FACE_DIR, n)
        imp:_write(rel, b)
        if nd then imp.faces8dark = imp.faces8dark or {}; imp.faces8dark[nd] = rel else imp.faces8[n] = rel end
      end
    end
  end
end

function X.finish(imp, commonRel)
  local doc = { dests = {}, milestones = {}, stages = {}, faces = imp.faces8 or {}, facesDark = imp.faces8dark or {} } -- xd38m: + facesDark
  imp.faces8, imp.faces8dark = nil, nil
  local oD, nD = slot(commonRel, X.SLOTS.dests)
  if oD then doc.dests = X.destRows(commonRel, oD, nD) end
  local oM, nM = slot(commonRel, X.SLOTS.milestones)
  if oM then doc.milestones = X.milestoneRows(commonRel, oM, nM) end
  local oF, nF = slot(commonRel, X.SLOTS.fields)
  local oL, nL = slot(commonRel, X.SLOTS.floors)
  if oF and oL then
    local ids = X.stageIds(commonRel, oF, nF, oL, nL)
    local names = {}
    local disc = imp.disc
    local tf = disc and disc:find("GSfsys.toc")
    if tf then names = X.tocNames(disc:readFile(tf)) end
    for k, id in pairs(ids) do doc.stages[k] = names[id] end
  end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

-- the open map slots (pure): 0x8001300C - a destination whose value id is 0 counts as 2
-- (open), else its game value: 1 = opened by a scene (0.131 (v, 1): e.g. hand_parts sets the
-- AGATE row's value), 2 = travelled to (0x80012FD8 after a trip)
function X.openSlots(doc, known)
  local open = {}
  for k, d in pairs(doc and doc.dests or {}) do
    if (d.value or 0) == 0 or (known and known(d.value)) then open[k] = true end
  end
  return open
end

-- the story value a stage list starts at: its milestone row's (0x80012F0C)
function X.stageStory(doc, row)
  local m = doc and doc.milestones and doc.milestones[row]
  return m and m.story or nil
end

return X
