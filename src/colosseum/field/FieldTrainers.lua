-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A STORY BATTLE'S OPPONENTS (round 12), for field/FieldScripts' battle note.
--
-- Native 102 (battle id) -> common_rel's battle row -> its sides' trainer
-- rows -> their POKeMON rows (ColosseumTables, cacheVersion 11). Names from
-- the common text (the trainer's name id; the species table's name id via
-- field/FieldParty). Battles themselves are not ported: the field says who
-- the player would fight, with what.

local CT = require("src.colosseum.ColosseumTables")

local FT = {}

local function clean(s) return type(s) == "string" and (s:gsub("[%z\1-\31]", "")) or nil end

-- { { name, mons = { "SPECIES Lv n", ... } } } or nil (no tables in the cache)
function FT.opponents(field, battle)
  local MF = require("src.colosseum.field.FieldMenuFlow")
  local doc = MF.tables(field)
  local list = doc and CT.battle(doc, battle)
  if not list or #list == 0 then return nil end
  local ok, text = pcall(field.cache.loadLua, field.cache, "data/generated/colosseum_text/common.lua")
  text = ok and type(text) == "table" and text or {}
  local FP = require("src.colosseum.field.FieldParty")
  local pd = FP.data(field)
  local out = {}
  for _, tr in ipairs(list) do
    local mons = {}
    for _, m in ipairs(tr.mons) do
      local sp = pd and pd.species and pd.species[m.sp]
      local name = clean(sp and text[sp.n]) or ("#" .. m.sp)
      mons[#mons + 1] = ("%s Lv%d"):format(name, m.lv or 0)
    end
    out[#out + 1] = { name = clean(text[tr.n]) or ("trainer " .. tr.id), mons = mons, id = tr.id }
  end
  return out
end

-- the note's line for a battle id (nil without the tables)
function FT.line(field, battle)
  local ok, list = pcall(FT.opponents, field, battle)
  if not ok or not list then return nil end
  local parts = {}
  for _, o in ipairs(list) do parts[#parts + 1] = o.name .. ": " .. table.concat(o.mons, ", ") end
  return table.concat(parts, " / ")
end

return FT
