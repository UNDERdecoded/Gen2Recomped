-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA'S ALERT TONES AT IMPORT (round 28, cacheVersion 28). No love.* here.
--
-- The e-mail arrival notice (start.dol 0x801D2080 / 0x801D29D8) plays the
-- tone the player picked on the e-mail page (save block 10 +0x443, read by
-- 0x801D16C4). The tone's row comes from a getter of this shape (0x801D1650
-- on the USA disc, found here by its code, not by its address):
--     lwz r0,COUNT(r13) ; clrlwi r4,r3,24 ; cmpw r4,r0 ; blt +12 ; li r3,0 ;
--     blr ; lis r3,HI ; slwi r0,r4,3 ; addi r3,r3,LO ; lwzx r3,r3,r0 ; blr
-- 8-byte rows: +0 u32 the sound id played, +4 u32 the tone's name (a
-- pda_menu message id; the e-mail page's Alert Tone window lists them).
-- Written: colosseum_mail28.lua = { tones = { { sound, name } ... }, at, count }

local M = {}
M.PATH = "data/generated/colosseum_mail28.lua"
M.ROW = 8
M.CAP = 64

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function lo16(w) local v = w % 0x10000; if v >= 0x8000 then v = v - 0x10000 end; return v end
local floor = math.floor

-- the getter at file offset o: { countAt = r13 offset, base = address } or nil
function M.matchGetter(dol, o)
  local w = {}
  for k = 0, 10 do w[k] = u32(dol, o + 4 * k); if not w[k] then return nil end end
  if floor(w[0] / 0x10000) ~= 0x800D then return nil end          -- lwz r0,d(r13)
  if w[1] ~= 0x5464063E or w[2] ~= 0x7C040000 or w[3] ~= 0x4180000C then return nil end
  if w[4] ~= 0x38600000 or w[5] ~= 0x4E800020 then return nil end
  if floor(w[6] / 0x10000) ~= 0x3C60 or w[7] ~= 0x54801838 then return nil end -- lis r3 ; slwi r0,r4,3
  if floor(w[8] / 0x10000) ~= 0x3863 or w[9] ~= 0x7C63002E or w[10] ~= 0x4E800020 then return nil end
  return { countAt = lo16(w[0]), base = (w[6] % 0x10000) * 0x10000 + lo16(w[8]) }
end

function M.build(dol)
  local doc = { version = 1, tones = {}, count = 0 }
  if type(dol) ~= "string" then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r13 = UL.findR13(dol, secs)
  if not r13 then return doc end
  local g
  for _, s in ipairs(secs) do
    if s.text and not g then
      for o = s.off + 4, s.off + s.size - 44, 4 do
        if u32(dol, o) == 0x5464063E then
          g = M.matchGetter(dol, o - 4)
          if g then g.at = s.addr + o - 4 - s.off; break end
        end
      end
    end
  end
  if not g then return doc end
  local oc, ob = UL.offsetOf(secs, r13 + g.countAt), UL.offsetOf(secs, g.base)
  local n = oc and u32(dol, oc)
  if not (n and ob) or n <= 0 or n > M.CAP then return doc end
  for i = 0, n - 1 do
    local s, m = u32(dol, ob + i * M.ROW), u32(dol, ob + i * M.ROW + 4)
    if not (s and m) then break end
    doc.tones[#doc.tones + 1] = { sound = s, name = m }
  end
  doc.count, doc.at = #doc.tones, g.at
  return doc
end

function M.write(imp, dol)
  local doc = M.build(dol)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.tones28 = doc.count
  return doc
end

return M
