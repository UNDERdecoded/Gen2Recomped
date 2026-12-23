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
-- r95 (the Snag List's detail page, start.dol 0x8003AEF0 / 0x8003AFDC): +0x14 u16 the PURIFIED flag (0x801EEC74);
-- +0x1E u16 the first row of the page's MESSAGE table (common_rel r13 - 0x78BC, 8-byte rows: u8 the value wanted,
-- u8 the trainer state, u16 a flag (0 = always), u32 a message id; a row with message 0 ends the run). 0x801EE544
-- walks the run and keeps the LAST row whose flag (native 82's value, 0x801906A0) equals the value: "No information"
-- (6353), "Encountered in <place>! But SNAG failed!" (6351, the +0x16 flag), "SNAG succeeded in <place>!" (6350, the
-- snag flag), or a rumour line (16744 ...) by a story value. (+0x0A is the row's own id: the index of the SAVE's
-- 12-byte Shadow record - +8 the personality, +0xC the floor met / snagged in - not a place.)
-- Written per id: pur = flag, msgs = { { v, state, flag, msg }, ... }
B.OFF.PUR, B.OFF.MSG = 0x14, 0x1E
B.MSG_SLOT = 0x80480820 - 0x78BC

local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- r95: the message rows from row `first` up to the one with message 0 (pure)
function B.msgRows(rel, moff, mn, first)
  local out = {}
  if not first then return out end
  for i = first, math.min(mn - 1, first + 40) do
    local o = moff + i * 8
    local v, st = string.byte(rel, o + 1, o + 2)
    local hi, lo = u16(rel, o + 4), u16(rel, o + 6)
    if not (v and hi and lo) then break end
    local msg = hi * 65536 + lo
    if msg == 0 then break end
    out[#out + 1] = { v, st, u16(rel, o + 2), msg }
  end
  return out
end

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
  local moff, mn = Rel.table(m, tabs, B.MSG_SLOT) -- r95: the Snag List detail's message rows
  if not (moff and mn and mn > 0 and mn < 5000 and moff + mn * 8 <= #rel) then moff = nil end
  for i = 1, n - 1 do
    local o = off + i * B.ROW
    local sp = u16(rel, o + 2)
    local snag = u16(rel, o + B.OFF.SNAG)
    if sp and sp > 0 and snag and snag > 0 then
      doc.flags[i] = { met = u16(rel, o + B.OFF.MET), snag = snag, gate = u16(rel, o + B.OFF.GATE) }
      doc.flags[i].pur = u16(rel, o + B.OFF.PUR) -- r95
      if moff then doc.flags[i].msgs = B.msgRows(rel, moff, mn, u16(rel, o + B.OFF.MSG)) end -- r95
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
