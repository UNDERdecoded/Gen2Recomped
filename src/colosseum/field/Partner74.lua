-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTNER IS IN THE CHARACTER PUSH (story round 74, start.dol USA + the room scripts).
--
-- FROM CODE: the character step's flag 0x400 (0x8010FDF8) pushes the mover out of every entry of the field object list
-- (+0xA00, 0x14-byte entries) whose bit 1 ("not solid") is clear; 0x8010FFC4 sets that bit from the character's +0x23
-- byte, which native 151 writes (0x8018CA20 -> 0x8018FB2C; field/Bits53). The scripts treat RUI (character 101) exactly
-- as Wes (100): native 151(.., 101, 0) before a scripted walk and 151(.., 101, 1) after it (M2_out fns 33 / 34, M4_out
-- fns 40 / 41, M4_subway_B2_1 fn 10 three times, ...) - she is in the list unless a script took her out. The +0x23 byte
-- is kept in the save's character records (0x8018F87C restores it on load).
-- The port's own keyed walk (Move33.tryMove) pushed Wes out of the room's NPCs only, never Rui. Now Rui is one more
-- circle there while she is shown and listed (Bits53.listed: not taken out by 151). Her own step already keeps 9.0
-- from Wes (Partner44.MIN_GAP, 0x8012DB94), so she normally stands clear.
-- No game data here.

local M = {}
M.ON = true
M.stats = { added = 0 }

function M.others(f, list)
  local pa = f and f.partner
  if not (M.ON and pa) or pa.hidden then return list end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.partnerShown and not cut:partnerShown() then return list end
  local okB, B = pcall(require, "src.colosseum.field.Bits53")
  if okB and B.listed and not B.listed(f.scripts, pa, f) then return list end
  local out = {}
  for i, n in ipairs(list) do out[i] = n end
  out[#out + 1] = pa
  M.stats.added = M.stats.added + 1
  return out
end

return M
