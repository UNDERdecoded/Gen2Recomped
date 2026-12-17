-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 29'S IMPORT PIECES (cacheVersion 29), called from FieldImport.collect / finish:
--   * the e-mails' pictures (Mail29Import);
--   * the RELIC SCENES' messages: archives named <room>_rl (M3_shrine_1F_rl on the
--     USA disc: a REL, a message table, a font and the scene) are not rooms, so
--     the room importer skips their text; the purification (start.dol
--     0x8025E9BC) shows lines from that table (ids 15115.. on the USA disc).
--     Written like a room's text: colosseum_text/<archive>.lua.

local M = {}
M.MSG_TYPE = 0x0A

function M.collect(imp, fs, archive)
  pcall(require("src.colosseum.Mail29Import").collect, imp, fs, archive)
  local name = archive:match("([^/]+_rl)$")
  if not name then return end
  local e = fs:find(name, M.MSG_TYPE)
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  local t = ok and require("src.colosseum.MsgTable").decode(s)
  if type(t) ~= "table" or not next(t) then return end
  local FI = require("src.colosseum.FieldImport")
  imp:_write(FI.textPath(name), FI.textSource(t))
  imp.stats.relicTexts29 = (imp.stats.relicTexts29 or 0) + 1
end

-- the Shadow table's PURIFIED flag (row +0x14: 0x801EECD8 (id, 1) from the purification
-- 0x8025E9BC; 0x801EEC74 reads it) and its +0x0E flag (0x801EED30, set for the ids a
-- read mail lists) - the table as Shadow22Import finds it in common_rel
M.PATH = "data/generated/colosseum_round29.lua"
M.OFF_PURIFIED, M.OFF_MAILED = 0x14, 0x0E
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
function M.build(rel)
  local doc = { version = 1, purified = {}, mailed = {}, counts = { purified = 0 } }
  if type(rel) ~= "string" then return doc end
  local S22 = require("src.colosseum.Shadow22Import")
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, S22.SLOT)
  if not off or not n or n <= 0 or n > 1000 or off + n * S22.ROW > #rel then return doc end
  for i = 1, n - 1 do
    local o = off + i * S22.ROW
    local p, q = u16(rel, o + M.OFF_PURIFIED), u16(rel, o + M.OFF_MAILED)
    if p and p > 0 then doc.purified[i] = p; doc.counts.purified = doc.counts.purified + 1 end
    if q and q > 0 then doc.mailed[i] = q end
  end
  return doc
end

function M.write(imp)
  pcall(function() require("src.colosseum.Mail29Import").write(imp) end)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.purifiedFlags29 = doc.counts.purified
end

return M
