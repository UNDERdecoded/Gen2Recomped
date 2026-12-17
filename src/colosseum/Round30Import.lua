-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 30'S IMPORT PIECES (cacheVersion 30), called from FieldImport.finish:
--   * THE EVOLUTIONS: the species table (common_rel, the DOL slot r13 - 0x788C,
--     its count at r13 - 0x7890; 0x11C-byte rows; start.dol 0x8011E778) carries
--     five 6-byte evolution entries at +0x9C (0x8011E3FC / 0x8011E3B4 /
--     0x8011E36C): u8 the METHOD, u8 -, u16 the PARAMETER, u16 the TARGET
--     species; +0x0E u16 the cry id (0x8011E15C, not played by the port).
--   * THE BATTLE KINDS' byte +0x08 = battle flag 0x24 (start.dol 0x8020E3C8 via
--     the flag switch 0x801F54A4): the after-battle evolution pass (0x8020B058)
--     only runs when it is set.
-- Written: colosseum_round30.lua = { evo = { [species] = { { m, p, t }, ... } },
--   cry = { [species] = id }, kindEvo = { [kind] = byte } }.

local M = {}
M.PATH = "data/generated/colosseum_round30.lua"
M.R13 = 0x80480820
M.SLOT_SPECIES = M.R13 - 0x788C
M.SLOT_KINDS = M.R13 - 0x78DC
M.ROW_SPECIES, M.ROW_KINDS = 0x11C, 0x20
M.EVO_AT, M.EVO_N, M.EVO_ROW = 0x9C, 5, 6
M.CRY_AT = 0x0E
M.KIND_EVO_AT = 0x08

local function u8(s, o) local a = string.byte(s, o + 1); return a end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- one species row's evolution entries (row at offset o of s): { { m, p, t, k }, ... }
function M.rowEvos(s, o)
  local list = {}
  for k = 0, M.EVO_N - 1 do
    local e = o + M.EVO_AT + k * M.EVO_ROW
    local meth, par, tgt = u8(s, e), u16(s, e + 2), u16(s, e + 4)
    if meth and meth > 0 and tgt and tgt > 0 then list[#list + 1] = { m = meth, p = par, t = tgt, k = k } end
  end
  return list
end

-- the species rows' evolution entries (pure on a REL string; empty doc when nothing is found)
function M.build(rel)
  local doc = { version = 1, evo = {}, cry = {}, kindEvo = {}, counts = { species = 0, evolutions = 0, kinds = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local okp, m = pcall(Rel.parse, rel)
  local tabs = okp and m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, M.SLOT_SPECIES)
  if off and n and n > 0 and n <= 1024 and off + n * M.ROW_SPECIES <= #rel then
    doc.counts.species = n
    for sp = 1, n - 1 do
      local o = off + sp * M.ROW_SPECIES
      local list = M.rowEvos(rel, o)
      if #list > 0 then doc.evo[sp] = list; doc.counts.evolutions = doc.counts.evolutions + #list end
      local cry = u16(rel, o + M.CRY_AT)
      if cry and cry > 0 then doc.cry[sp] = cry end
    end
  end
  local ko, kn = Rel.table(m, tabs, M.SLOT_KINDS)
  if ko and kn and kn > 0 and kn <= 256 and ko + kn * M.ROW_KINDS <= #rel then
    doc.counts.kinds = kn
    for i = 0, kn - 1 do doc.kindEvo[i] = u8(rel, ko + i * M.ROW_KINDS + M.KIND_EVO_AT) end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.evolutions30 = doc.counts.evolutions
  imp.stats.kinds30 = doc.counts.kinds
end

return M
