-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE HUD'S AND THE BATTLE RULES' EXTRA DATA AT IMPORT (round 19,
-- cacheVersion 18). No love.* here. Read from the player's disc (FORMATS.md
-- "Battle HUD, faces, learnsets, Shadow POKeMON"):
--   * FACES: the HP box's face element (0x9A / 0xA5) draws face id
--     = the species row's u16 at +0x10E (+0x116 shiny: start.dol 0x8011E21C,
--     rows +0x10C + 8 * variant, +2); the FACE TABLE (common_rel, r13 - 0x79AC,
--     8-byte rows by face id: +0x04 u32 the resource = file id << 16 | 0x12 << 8)
--     -> a poke_face texture (GS texture, 42 x 84 / 84 x 84: the code shows its
--     top-left 42 x 42). Every poke_face texture is decoded into the cache.
--   * LEVEL-UP MOVES: the species row's +0xBA, up to 20 four-byte entries
--     (u8 level, u8 0, u16 move), ended by a zero level
--   * SHADOW POKeMON: the trainer POKeMON rows' +0x03 u8 = the Shadow id (0 =
--     none); the SHADOW TABLE (common_rel, r13 - 0x78B4, 0x38-byte rows by
--     Shadow id, row 0 blank): +0x00 u8 the catch rate, +0x02 u16 the species,
--     +0x08 u16 a level (30 on the first rows: **unverified**), +0x0A u16 the
--     id again, +0x34 u32 kept raw (**unverified**: the heart gauge?)
-- Written: colosseum_battle19.lua = { faces = { [species] = { face, shiny } },
--   faceFile = { [face id] = cache file }, learn = { [species] = { {lv, move} } },
--   monShadow = { [trainer mon row] = shadow id }, shadow = { [id] = { rate,
--   species, lv, raw34 } }, counts }

local B = {}

B.PATH = "data/generated/colosseum_battle19.lua"
B.FACE_DIR = "data/generated/colosseum_faces/"
B.FACE_ARCHIVE = "poke_face"
local R13 = 0x80480820
B.SLOT = { faces = R13 - 0x79AC, shadow = R13 - 0x78B4, mons = R13 - 0x790C }
B.ROW = { faces = 8, shadow = 0x38, mons = 0x50 }
B.SPECIES = { NAME_AT = 0x18, LEARN = 0xBA, LEARN_MAX = 20, FACE = 0x10E, FACE_SHINY = 0x116 }

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- per archive (FieldImport.collect): poke_face's textures -> the cache (by file id)
function B.collect(imp, fs, archive)
  if archive ~= B.FACE_ARCHIVE then return end
  local U = require("src.colosseum.UiAssets")
  local TexCodec = require("src.colosseum.TexCodec")
  imp.faces19 = imp.faces19 or {}
  for _, e in ipairs(fs.entries) do
    if e.fileType == U.TYPE and e.id and not imp.faces19[e.id] then
      local ok, s = pcall(fs.read, fs, e)
      local rgba, hd
      if ok and s then rgba, hd = U.decode(s) end
      if rgba then
        local file = ("%s%04x.crgb"):format(B.FACE_DIR, e.id)
        imp:_write(file, TexCodec.packRgba(rgba, hd.w, hd.h, true))
        imp.faces19[e.id] = { file = file, w = hd.w, h = hd.h }
      end
    end
  end
end

-- the species rows' extras (pure; tests feed invented bytes): rel, the name column of row 1, stride, count
function B.speciesExtras(rel, first, stride, count)
  local faces, learn, n = {}, {}, 0
  for idx = 1, count do
    local row = first + (idx - 1) * stride - B.SPECIES.NAME_AT
    if row < 0 or row + B.SPECIES.FACE_SHINY + 2 > #rel then break end
    local list = {}
    for k = 0, B.SPECIES.LEARN_MAX - 1 do
      local o = row + B.SPECIES.LEARN + k * 4
      local lv = byte(rel, o + 1)
      if not lv or lv == 0 then break end
      list[#list + 1] = { lv, u16(rel, o + 2) }
    end
    if #list > 0 then learn[idx] = list; n = n + 1 end
    faces[idx] = { u16(rel, row + B.SPECIES.FACE), u16(rel, row + B.SPECIES.FACE_SHINY) }
  end
  return faces, learn, n
end

function B.build(rel, faceFiles)
  local doc = { version = 1, faces = {}, faceFile = {}, learn = {}, monShadow = {}, shadow = {}, counts = {} }
  if type(rel) ~= "string" then return doc end
  local P = require("src.colosseum.ColosseumParty")
  local _, info = P.findSpecies(rel)
  if info then
    local n
    doc.faces, doc.learn, n = B.speciesExtras(rel, info.first, info.stride, P.MAX_SPECIES)
    doc.counts.learnsets = n
  end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  local s = m and m.raw
  local function rows(key)
    if not tabs then return nil end
    local off, cnt = Rel.table(m, tabs, B.SLOT[key])
    if not off or not cnt or cnt <= 0 or cnt > 20000 or off + cnt * B.ROW[key] > #s then return nil end
    return off, cnt
  end
  local fo, fnum = rows("faces")
  if fo then
    local files = 0
    for i = 1, fnum - 1 do
      local res = u32(s, fo + i * 8 + 4)
      local id = res and math.floor(res / 0x10000)
      local ff = id and faceFiles and faceFiles[id]
      if ff then doc.faceFile[i] = ff.file; files = files + 1 end
    end
    doc.counts.faces, doc.counts.faceFiles = fnum, files
  end
  local so, sn = rows("shadow")
  if so then
    for i = 1, sn - 1 do
      local o = so + i * B.ROW.shadow
      local sp = u16(s, o + 2)
      if sp and sp > 0 then doc.shadow[i] = { rate = byte(s, o + 1), species = sp, lv = u16(s, o + 8), raw34 = u32(s, o + 0x34) } end
    end
    doc.counts.shadow = sn
  end
  local mo, mn = rows("mons")
  if mo then
    local k = 0
    for i = 0, mn - 1 do
      local id = byte(s, mo + i * B.ROW.mons + 4)
      if id and id > 0 then doc.monShadow[i] = id; k = k + 1 end
    end
    doc.counts.shadowMons = k
  end
  return doc
end

function B.write(imp)
  local doc = B.build(imp.commonRel, imp.faces19)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.faces19 = doc.counts.faceFiles or 0
    imp.stats.learnsets19 = doc.counts.learnsets or 0
    imp.stats.shadow19 = doc.counts.shadowMons or 0
  end
  imp.faces19 = nil
  return doc
end

-- ---- run time (pure) --------------------------------------------------------------------
-- the moves a species learns at exactly level lv
function B.movesAt(doc, species, lv)
  local out = {}
  for _, e in ipairs(doc and doc.learn and doc.learn[species] or {}) do
    if e[1] == lv then out[#out + 1] = e[2] end
  end
  return out
end

-- the cache file of a species' face (nil when not imported)
function B.faceFile(doc, species, shiny)
  local f = doc and doc.faces and doc.faces[species]
  local id = f and f[shiny and 2 or 1]
  return id and doc.faceFile and doc.faceFile[id] or nil
end

return B
