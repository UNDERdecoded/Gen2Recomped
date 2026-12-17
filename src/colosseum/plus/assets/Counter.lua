-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ INTERIORS round 1c: TALK ACROSS THE COUNTER (COLOSSEUM_PLUS.md 17.14).
--
-- What the disc does (scratch kit interiors1, lua/counters.lua over M1_pc_1F, M3_pc_1F, M1_shop_1F, M3_shop_1F,
-- M2_shop_1F, M4_shop_1F): the nurse (character 39) and the clerk (character 55) are ordinary character rows of the
-- room REL standing INSIDE / BEHIND their counter (M1_pc nurse at z -43 in a counter whose front is at z -19; M3_pc
-- nurse at z -25, front at -10; M2_shop clerk at z -64, front at -50; M3_shop clerk at x 35 inside an L counter
-- whose face is at x 20.5). None of these rooms has a press-A plane (collision slot 4) or a trigger plane (slot 3) on
-- the counter - their planes are the PC, shelves, signs and doors. The talk reaches the character across the
-- counter from its front; the counter itself is solid wall in the collision.
--
-- The rule here: a + NPC with `across = u` (set by assets/Furnish for every host counter: the distance from the
-- counter's solid front, where Wes stops, to the host, + 4) is talkable from up to `across` u when Wes FACES it
-- (within TALK_ANGLE of his facing) and stands IN FRONT of it (within FRONT_ANGLE of the host's own facing - not from
-- behind or beside the counter). The field's ordinary reach still covers everyone else. The counter's solid band is a
-- collision-only block of the room (hm/HmGround `blocks`), so Wes never walks through the counter.
-- PlusField.pressA (one "-- interiors1c" line) asks M.facing when the ordinary search found no + talker; A / Enter,
-- the pad's A and the touch A button all reach pressA.

local M = {}
M.TALK_ANGLE = 75   -- degrees either side of Wes's facing (the field's own talk angle)
M.FRONT_ANGLE = 60  -- Wes within this of the host's facing (in front of the counter)
M.stats = { asked = 0, found = 0 }

local function angDiff(a, b) return math.abs(((b - a + 180) % 360) - 180) end

-- pure: may a body at (px, pz) facing pf talk to the host? h = { x, z, y?, facing, across }
function M.reaches(px, py, pz, pf, h)
  if type(h.across) ~= "number" or h.across <= 0 then return false end
  local dx, dz = h.x - px, h.z - pz
  local d = math.sqrt(dx * dx + dz * dz)
  if d > h.across then return false end
  if h.y and py and math.abs(h.y - py) >= 12 then return false end
  if angDiff(pf or 0, math.deg(math.atan2(dx, dz))) > M.TALK_ANGLE then return false end
  -- in front of the host: the bearing host -> Wes near the host's facing (its home facing: a talk turns it)
  if angDiff(h.facing or 0, math.deg(math.atan2(-dx, -dz))) > M.FRONT_ANGLE then return false end
  return true, d
end

-- the + host actor Wes talks to across a counter (or nil)
function M.facing(f)
  M.stats.asked = M.stats.asked + 1
  local p = f and f.player
  if not p then return nil end
  local best, bd
  for _, n in ipairs(f.npcs or {}) do
    local e = n.plus
    if e and n.plusKind == "npcs" and (e.talk or e.trainer) and type(e.across) == "number" then
      local ok, d = M.reaches(p.x, p.y, p.z, p.facing, { x = n.x, y = n.y, z = n.z, facing = n.homeFacing or e.f or n.facing, across = e.across })
      if ok and (not bd or d < bd) then best, bd = n, d end
    end
  end
  if best then M.stats.found = M.stats.found + 1 end
  return best
end

return M
