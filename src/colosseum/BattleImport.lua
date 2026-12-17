-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLES' TABLES AT IMPORT (round 18, cacheVersion 17). No love.* here.
--
-- Read from the player's disc (FORMATS.md "Battles"):
--   * BATTLES (common_rel, native 102's table, r13 - 0x78CC; 0x38-byte rows):
--     +0x00 u8 the battle's kind, +0x02 u8 the style (1 = double), +0x05 u8
--     the BATTLE FIELD, +0x0C u32 kept raw, the sides' trainers at +0x18 + 8k
--     (u16 trainer, +4 u32 the controller: 1 = the player)
--   * BATTLE FIELDS (common_rel, r13 - 0x78D4; 0x18-byte rows): +0x02 u16 the
--     SCENE id, +0x04 u32 the field's name id; the scene table (r13 - 0x7864,
--     ColosseumTables) gives the scene's archive id -> the archive (a
--     "<room>_bf" stage: M4_subway_B2_1_bf for The Under's field 19)
--   * TRAINERS (r13 - 0x78FC; 0x34-byte rows): +0x13 u8 the battle MODEL, one
--     based, into start.dol's trainer model table: 12-byte rows (archive id,
--     file id << 16 | 0x1E << 8, name id) that end where the species -> model
--     table (PkxImport) starts (row 0 = the player's ken_a1, trainer 1 = 1)
--   * THE TYPE CHART (start.dol): 18 rows of 0x2C bytes: +0x00 u8 the
--     category (1 physical, 2 special, 0 the "?" type), +0x04 u32 the name id,
--     +0x08 18 u16 effectiveness codes by defending type; found by shape (a
--     run of 18 rows whose codes are all 0x3F / 0x41 / 0x42 / 0x43)
--   * the battle text: fight_common's "fight" and "tool_fight" tables
-- Written: colosseum_battle18.lua and colosseum_text/fight.lua / tool_fight.lua.

local B = {}

B.PATH = "data/generated/colosseum_battle18.lua"
B.FIGHT_TEXT, B.TOOL_TEXT = "fight", "tool_fight"
local R13 = 0x80480820
B.SLOT = { battles = R13 - 0x78CC, fields = R13 - 0x78D4, trainers = R13 - 0x78FC, scenes = R13 - 0x7864 }
B.ROW = { battles = 0x38, fields = 0x18, trainers = 0x34, scenes = 0x4C, model = 12, type = 0x2C }
B.TYPES = 18
-- effectiveness codes -> multiplier: the codes are the disc's; which code is
-- which multiplier is matched against the Gen 3 chart (Normal vs Rock 0x42,
-- vs Ghost 0x43, vs Steel 0x42): RECONSTRUCTED naming of the codes
B.EFFECT = { [0x3F] = 1, [0x41] = 2, [0x42] = 0.5, [0x43] = 0 }

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- per archive (FieldImport.collect): archive ids -> names; the battle text
function B.collect(imp, fs, archive)
  if type(archive) ~= "string" then return end
  imp.archiveNames = imp.archiveNames or {}
  if fs.archiveId then imp.archiveNames[fs.archiveId] = archive end
  if archive ~= "fight_common" then return end
  local FI = require("src.colosseum.FieldImport")
  local M = require("src.colosseum.MsgTable")
  for _, name in ipairs({ B.FIGHT_TEXT, B.TOOL_TEXT }) do
    local e = fs:find(name, FI.MSG_TYPE)
    local ok, s = false, nil
    if e then ok, s = pcall(fs.read, fs, e) end
    local t = ok and M.decode(s)
    if t and next(t) then
      imp:_write(FI.textPath(name), FI.textSource(t))
      imp.stats.fightText = (imp.stats.fightText or 0) + 1
    end
  end
end

-- ---- start.dol ---------------------------------------------------------------------------
-- the type chart by shape: { [type] = { cat, name, eff = { [def] = multiplier } } }
function B.typeChart(dol, secs)
  local UL = require("src.colosseum.UiLayout")
  local function rowOk(o)
    for d = 0, B.TYPES - 1 do
      local c = u16(dol, o + 8 + d * 2)
      if not (c and B.EFFECT[c]) then return false end
    end
    return true
  end
  for _, sec in ipairs(secs) do
    if not sec.text then
      local o, stop = sec.off, sec.off + sec.size - B.ROW.type * B.TYPES
      while o <= stop do
        if rowOk(o) then
          local all = true
          for t = 1, B.TYPES - 1 do if not rowOk(o + t * B.ROW.type) then all = false; break end end
          if all then
            local out = {}
            for t = 0, B.TYPES - 1 do
              local r = o + t * B.ROW.type
              local eff = {}
              for d = 0, B.TYPES - 1 do eff[d] = B.EFFECT[u16(dol, r + 8 + d * 2)] end
              out[t] = { cat = byte(dol, r + 1), name = u32(dol, r + 4), eff = eff }
            end
            return out, sec.addr + (o - sec.off)
          end
        end
        o = o + 2
      end
    end
  end
  return nil
end

-- the trainer model table: the 12-byte (archive, file, name) rows that end at the species table
function B.trainerModels(dol, secs, byId)
  local UL = require("src.colosseum.UiLayout")
  local P = require("src.colosseum.PkxImport")
  local out, k = {}, 1
  local rows = {}
  while k < 400 do
    local o = UL.offsetOf(secs, P.SPECIES_TABLE - k * B.ROW.model)
    if not o then break end
    local id, file = u32(dol, o), u32(dol, o + 4)
    if not (id and file and file % 0x10000 == P.FILE_TYPE * 0x100) then break end
    rows[#rows + 1] = { id = id, name = u32(dol, o + 8) }
    k = k + 1
  end
  -- rows were read backwards: row 0 is the last one read
  for i = #rows, 1, -1 do
    local r = rows[i]
    out[#rows - i] = { archive = byId and byId[r.id] or nil, id = r.id, name = r.name }
  end
  return out, #rows
end

-- ---- build ----------------------------------------------------------------------------------
function B.build(rel, dol, names)
  local Rel = require("src.colosseum.RelModule")
  local doc = { version = 1, battles = {}, fields = {}, trainers = {}, models = {}, counts = {} }
  names = names or {}
  if type(rel) == "string" then
    local m = Rel.parse(rel)
    local tabs = m and Rel.prologTables(m)
    local s = m and m.raw
    local function rows(key)
      if not tabs then return nil end
      local off, n = Rel.table(m, tabs, B.SLOT[key])
      if not off or not n or n <= 0 or n > 20000 or off + n * B.ROW[key] > #s then return nil end
      return off, n
    end
    local scenes = {}
    local so, sn = rows("scenes")
    if so then for i = 0, sn - 1 do local o = so + i * B.ROW.scenes; scenes[u32(s, o + 0x0C)] = u32(s, o + 4) end end
    local fo, fnum = rows("fields")
    if fo then
      for i = 0, fnum - 1 do
        local o = fo + i * B.ROW.fields
        local scene = u16(s, o + 2)
        local aid = scenes[scene]
        doc.fields[i] = { scene = scene, name = u32(s, o + 4), aid = aid, archive = aid and names[aid] or nil }
      end
      doc.counts.fields = fnum
    end
    local bo, bn = rows("battles")
    if bo then
      for i = 0, bn - 1 do
        local o = bo + i * B.ROW.battles
        local sides, ctl = {}, {}
        for k = 0, 3 do sides[k + 1] = u16(s, o + 0x18 + 8 * k); ctl[k + 1] = u32(s, o + 0x1C + 8 * k) end
        doc.battles[i] = { kind = byte(s, o + 1), style = byte(s, o + 3), field = byte(s, o + 6), raw0c = u32(s, o + 0x0C),
          sides = sides, ctl = ctl }
      end
      doc.counts.battles = bn
    end
    local to, tn = rows("trainers")
    if to then
      for i = 0, tn - 1 do
        local o = to + i * B.ROW.trainers
        local mdl = byte(s, o + 0x14)
        if mdl and mdl > 0 then doc.trainers[i] = { model = mdl - 1, t = { u32(s, o + 0x24), u32(s, o + 0x28), u32(s, o + 0x2C) } } end
      end
      doc.counts.trainers = tn
    end
  end
  if type(dol) == "string" then
    local UL = require("src.colosseum.UiLayout")
    local secs = UL.sections(dol)
    local chart, at = B.typeChart(dol, secs)
    doc.types, doc.typeChartAt = chart, at
    local byId = {}
    for id, n in pairs(names) do byId[id] = n end
    local mdl, n = B.trainerModels(dol, secs, byId)
    doc.models = mdl
    doc.counts.models = n
  end
  return doc
end

function B.write(imp, dol)
  local doc = B.build(imp.commonRel, dol, imp.archiveNames)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.battleFields = doc.counts.fields or 0
    imp.stats.trainerModels = doc.counts.models or 0
    imp.stats.typeChart = doc.types and 1 or 0
  end
  return doc
end

return B
