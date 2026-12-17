-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE RECOIL OF A MOVE, FROM CODE (round 41). No love.* in the rules.
--
-- Round 20 gave SHADOW RUSH (move 356, whose row carries Gen 3's recoil
-- effect) the Gen 3 recoil: a quarter of the damage dealt (RECONSTRUCTED).
-- The code's move-effect switch (0x802249B8; the effect byte's jump table
-- at 0x8039A220, case 14 = the 25 % recoil at 0x80225928) has a branch of
-- its own for move 0x164 (the current move, 0x80205184):
--   * SHADOW RUSH: 0x80122B50(user, 16) = the user's max HP (its field
--     0x87) / 16, at least 1, plus (a 16-bit draw (0x800E0C54) mod 3) - 1;
--   * any other move: the HP dealt (field 0x2E of the user's record) / 4;
--   * both: 0 becomes 1; the result is the damage the user then takes
--     (stored with field 0x2D).
-- So SHADOW RUSH's recoil does not follow the damage: about 1/16 of the
-- user's max HP (RAIKOU, 129 HP: 7-9 a use).

local M = {}
M.SHADOW_RUSH = 0x164
M.stats = { shadow = 0, other = 0, last = nil }

-- the recoil the user of move `moveId` takes after dealing `dealt` HP; maxHp = the user's max HP;
-- draw = a 16-bit random number (only read for SHADOW RUSH)
function M.amount(moveId, maxHp, dealt, draw)
  local v
  if moveId == M.SHADOW_RUSH then
    local base = math.floor((maxHp or 0) / 16)
    if base == 0 then base = 1 end -- 0x80122B50: at least 1
    v = base + ((draw or 0) % 3) - 1
  else
    v = math.floor((dealt or 0) / 4)
  end
  if v <= 0 then v = 1 end
  return v
end

-- the battle's hook (BattleRules' recoil line): the slot that was used, the HP dealt
function M.forBattle(b, m, slot, dealt)
  local id = slot and slot.id
  local draw = id == M.SHADOW_RUSH and b and b.rand and b.rand(65536) or nil
  local v = M.amount(id, m and m.max, dealt, draw)
  if id == M.SHADOW_RUSH then M.stats.shadow = M.stats.shadow + 1 else M.stats.other = M.stats.other + 1 end
  M.stats.last = { move = id, max = m and m.max, dealt = dealt, recoil = v }
  return v
end

return M
