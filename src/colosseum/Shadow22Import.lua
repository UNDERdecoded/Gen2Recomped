-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW TABLE'S STORY FLAGS AT IMPORT (round 22, cacheVersion 21).
-- No love.* here. The Shadow table (common_rel, r13 - 0x78B4, 0x38-byte rows
-- by Shadow id; Battle19Import reads its catch rate / species) carries flag
-- ids per Shadow POKeMON (FORMATS.md "The Shadow table's flags"):
--   +0x0C u16 a flag 0x801EE958 sets when the Shadow POKeMON is met in a
--         battle (unless the +0x16 flag is set)
--   +0x12 u16 the SNAGGED flag: 0x801232E0 (called by the battle's snag,
--         0x80213A78) sets it through 0x801EEB34 when the caught POKeMON is a
--         Shadow POKeMON (party fields 0xC2 / 0xC3: Shadow? / its id).
--         Scripts test these: Phenac's Cipher Peons take their second rows
--         when Shadow ids 2-4 are snagged (flags 2127-2129 on the USA disc),
--         a Colosseum counter adds them up to 48.
--   +0x16 u16 a flag tested before +0x0C is set (**unverified** meaning)
-- Written: colosseum_shadow22.lua = { flags = { [shadow id] = { met, snag, gate } }, counts }

local B = {}
B.PATH = "data/generated/colosseum_shadow22.lua"
B.SLOT = 0x80480820 - 0x78B4
B.ROW = 0x38
B.OFF = { MET = 0x0C, SNAG = 0x12, GATE = 0x16 }

local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

function B.build(rel)
  local doc = { version = 1, flags = {}, counts = { rows = 0, snag = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, B.SLOT)
  if not off or not n or n <= 0 or n > 1000 or off + n * B.ROW > #rel then return doc end
  doc.counts.rows = n
  for i = 1, n - 1 do
    local o = off + i * B.ROW
    local sp = u16(rel, o + 2)
    local snag = u16(rel, o + B.OFF.SNAG)
    if sp and sp > 0 and snag and snag > 0 then
      doc.flags[i] = { met = u16(rel, o + B.OFF.MET), snag = snag, gate = u16(rel, o + B.OFF.GATE) }
      doc.counts.snag = doc.counts.snag + 1
    end
  end
  return doc
end

function B.write(imp)
  local doc = B.build(imp.commonRel)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.shadowFlags22 = doc.counts.snag
  return doc
end

return B
