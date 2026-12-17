-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A NEW POKeMON'S FIRST MOVES, FROM THE GAME'S CODE (round 27). Round 26's
-- Gift26 gave gifts without listed moves Gen 3's initial moveset
-- (RECONSTRUCTED). The game's own constructor (start.dol 0x801240C4, the call
-- native 217's gift functions make: e.g. 0x80130890) ends with this loop:
--   for L = 1 .. level: k = 0; repeat 0x8012361C(mon, L, 1, &k) until -3
--   0x8012361C scans the species' level-up rows k .. 19 (20 rows: fields
--     0x1D level, 0x1E move) for the first row of level L (-3: none left)
--     and calls 0x801237B8(mon, move, 1):
--   0x801237B8: a move already known -> nothing (-2); else the first empty
--     slot (move 0 or 0x163) takes it; with all four slots full and mode 1
--     the slots 1..3 move down to 0..2 and the new move goes into slot 3
--     (its PP from the move row, 0x8011BB6C).
-- So the rule is the level order (not the rows' order), only the first 20
-- rows, and 0x163 counts as an empty slot. Gift26.defaultMoves is replaced.

local M = {}
M.ROWS = 20         -- 0x8012361C: k < 0x14
M.EMPTY = 0x163     -- 0x801237B8: a slot holding 0 or 0x163 is free
M.stats = { used = 0 }

function M.defaultMoves(learnDoc, sp, lv)
  local rows = learnDoc and learnDoc.learn and learnDoc.learn[sp] or {}
  local slots = {}
  for L = 1, lv do
    for k = 1, math.min(M.ROWS, #rows) do
      local e = rows[k]
      if e and e[1] == L and e[2] and e[2] ~= 0 then
        local known = false
        for _, x in ipairs(slots) do if x == e[2] then known = true end end
        if not known then
          if #slots < 4 then slots[#slots + 1] = e[2]
          else table.remove(slots, 1); slots[4] = e[2] end
        end
      end
    end
  end
  M.stats.used = M.stats.used + 1
  return slots
end

function M.install()
  local G26 = require("src.colosseum.field.Gift26")
  if G26._gift27 then return end
  G26._gift27 = true
  G26.defaultMoves = M.defaultMoves
end

return M
