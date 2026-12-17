-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S ITEM LOOKUP AT IMPORT (round 26, cacheVersion 26). No love.* here.
-- start.dol's item getter (0x801440A0 in the USA DOL; found here by its code
-- shape, not by its address):
--     lwz   r0, ID_COUNT(r13)      ; ids past the count -> no item
--     clrlwi r4, r3, 16 ; cmplw r4, r0 ; blt +12 ; li r3, 0 ; blr
--     lis   r4, hi ; rlwinm r5, r3, 1, 15, 30 ; addi r3, r4, lo   ; a u16 per id
--     lwz   r0, ROW_COUNT(r13) ; lhzx r3, r3, r5 ; cmplw r3, r0 ; ...
--     mulli r4, r3, 0x28 ; lis r3, hi ; addi r0, r3, lo ; add r3, r0, r4
-- so an item NUMBER (what scripts, bags and boxes hold) is turned into an item
-- table ROW through a u16 array; the scripts' key items 500.. are rows 349..
-- through it (rounds 24 / 25 RECONSTRUCTED this as row + 150 / + 151).
-- The row's byte +0x0B (counted from the getter's row base) is the HOLD
-- EFFECT: 0x8022D084 (run when a POKeMON enters the battle) sets its trainer's
-- prize multiplier (battle field 0x48) to 2 for effect 0x20. RECONSTRUCTED:
-- +0x0B was matched against known hold effects (the reading function was not
-- followed to the byte).
-- Written: colosseum_items26.lua = { ids, rows, map = { [number] = row } (only
-- numbers whose row differs from the number), hold = { [row] = effect } }

local M = {}
M.PATH = "data/generated/colosseum_items26.lua"
M.ROW = 0x28
M.HOLD_AT = 0x0B

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = string.byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function lo16(w) local v = w % 0x10000; return v >= 0x8000 and v - 0x10000 or v end
local function hi16(w) return math.floor(w / 0x10000) end

-- the getter's code at file offset o -> { idCountAt, rowCountAt, idTable, rowBase } (r13-relative counts as offsets)
function M.matchGetter(dol, o)
  local w = {}
  for k = 0, 19 do w[k] = u32(dol, o + 4 * k); if not w[k] then return nil end end
  if hi16(w[0]) ~= 0x800D or w[1] ~= 0x5464043E or w[2] ~= 0x7C040040 then return nil end
  if hi16(w[6]) ~= 0x3C80 or w[7] ~= 0x54650BFC or hi16(w[8]) ~= 0x3864 then return nil end
  if hi16(w[9]) ~= 0x800D or w[10] ~= 0x7C632A2E or w[15] ~= 0x1C830028 then return nil end
  if hi16(w[16]) ~= 0x3C60 or hi16(w[17]) ~= 0x3803 then return nil end
  return { idCount = lo16(w[0]), rowCount = lo16(w[9]),
    idTable = (w[6] % 0x10000) * 0x10000 + lo16(w[8]), rowBase = (w[16] % 0x10000) * 0x10000 + lo16(w[17]) }
end

function M.build(dol)
  local doc = { version = 1, map = {}, hold = {}, counts = { ids = 0, rows = 0, mapped = 0, hold = 0 } }
  if type(dol) ~= "string" then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r13 = UL.findR13(dol, secs)
  if not r13 then return doc end
  local g
  for _, s in ipairs(secs) do
    if s.text and not g then
      for o = s.off, s.off + s.size - 80, 4 do
        if u32(dol, o + 4) == 0x5464043E then
          g = M.matchGetter(dol, o)
          if g then g.at = s.addr + o - s.off; break end
        end
      end
    end
  end
  if not g then return doc end
  local oc, orc = UL.offsetOf(secs, r13 + g.idCount), UL.offsetOf(secs, r13 + g.rowCount)
  local nIds, nRows = oc and u32(dol, oc), orc and u32(dol, orc)
  local ot, ob = UL.offsetOf(secs, g.idTable), UL.offsetOf(secs, g.rowBase)
  if not (nIds and nRows and ot and ob) or nIds > 4096 or nRows > 4096 then return doc end
  doc.ids, doc.rows, doc.getterAt = nIds, nRows, g.at
  doc.counts.ids, doc.counts.rows = nIds, nRows
  for id = 0, nIds - 1 do
    local r = u16(dol, ot + 2 * id)
    if r and r ~= id then doc.map[id] = r < nRows and r or 0; doc.counts.mapped = doc.counts.mapped + 1 end
  end
  for r = 1, nRows - 1 do
    local h = string.byte(dol, ob + r * M.ROW + M.HOLD_AT + 1)
    if h and h > 0 then doc.hold[r] = h; doc.counts.hold = doc.counts.hold + 1 end
  end
  -- the AI's item kinds (0x802126C4) through the item EFFECT rows (the getter 0x80143A94)
  local e = M.findEffects(dol, secs, r13)
  if e then
    local oe = UL.offsetOf(secs, e.base)
    local ne = UL.offsetOf(secs, r13 + e.count)
    ne = ne and u32(dol, ne)
    if oe and ne and ne < 1024 then
      doc.effects, doc.ai = ne, {}
      doc.counts.ai = 0
      for id = 1, nIds - 1 do
        local r = u16(dol, ot + 2 * id)
        local x = r and r < nRows and M.aiKind(dol, id, ob + r * M.ROW, oe, ne)
        if x then doc.ai[id] = x; doc.counts.ai = doc.counts.ai + 1 end
      end
    end
  end
  return doc
end

-- the effect-row getter: lwz r0,COUNT(r13) ; clrlwi r5,r3,24 ; lis r4,hi ; rlwinm r3,r3,4,20,27 ;
-- cmplw r5,r0 ; addi r0,r4,lo ; add r3,r0,r3 ; bltlr (16-byte rows)
function M.findEffects(dol, secs, r13)
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off, s.off + s.size - 32, 4 do
        if u32(dol, o + 4) == 0x5465063E and hi16(u32(dol, o) or 0) == 0x800D and hi16(u32(dol, o + 8) or 0) == 0x3C80
          and u32(dol, o + 12) == 0x54632536 and u32(dol, o + 16) == 0x7C050040 and hi16(u32(dol, o + 20) or 0) == 0x3804 then
          local w0, w2, w5 = u32(dol, o), u32(dol, o + 8), u32(dol, o + 20)
          return { count = lo16(w0), base = (w2 % 0x10000) * 0x10000 + lo16(w5) }
        end
      end
    end
  end
  return nil
end

-- 0x802126C4 for one item number: kind 1 = number 0x13, 2 = an HP amount (effect +0x0A), 3 = a
-- status cure (+0x03 & 0x3F), 4 = effect +0x00 bit 0x20, 5 = a stat boost (+0x00 bits 1-4, +0x01,
-- +0x02 nibbles), 6 = +0x03 bit 0x80, 7 = none (not stored). Kept: the fields the use reads.
function M.aiKind(dol, id, rowOff, effOff, nEff)
  local e = string.byte(dol, rowOff + 4 + 1)
  if not e or e >= nEff then return nil end
  local q = effOff + e * 16
  local b = { string.byte(dol, q + 1, q + 16) }
  if #b < 16 then return nil end
  local x = { hp = b[11], cure = b[4] % 64, rev = math.floor(b[5] / 64) % 2,
    st = { atk = math.floor(b[1] / 2) % 16, def = math.floor(b[2] / 16), spe = b[2] % 16, acc = math.floor(b[3] / 16), spa = b[3] % 16 } }
  if id == 0x13 then x.k = 1
  elseif b[11] ~= 0 then x.k = 2
  elseif b[4] % 64 ~= 0 then x.k = 3
  elseif math.floor(b[1] / 32) % 2 == 1 then x.k = 4
  elseif x.st.atk + x.st.def + x.st.spe + x.st.acc + x.st.spa > 0 then x.k = 5
  elseif b[4] >= 128 then x.k = 6
  else return nil end
  return x
end

function M.write(imp, dol)
  local doc = M.build(dol)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.items26 = doc.counts.mapped
  return doc
end

return M
