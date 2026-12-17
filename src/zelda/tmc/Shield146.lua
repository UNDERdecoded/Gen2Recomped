-- Round 146: the shield's own hitbox for the other projectiles / weapon entities (the Bow Moblin's arrow, the Spear
-- Moblin's spear, the overworld bolts and clouds of EnemyField2, the Stalfos' bone and the orbs of EnemyFoW).
--
-- CARTRIDGE BEHAVIOUR (src/playerItem/playerItemShield.c, asm/src/intr.s arm_CollideAll / arm_CalcCollision,
-- src/collision.c CollisionDefault): PLAYER_ITEM_SHIELD is its own entity, put at the head of the collision list
-- (sub_080176E4), with a box in front of Link per facing (gUnk_08127240, read from the ROM: Seed141.SHIELD_HB).
-- It meets an attacker when the boxes overlap (|dx| <= wA + wB, |dy| <= hA + hB) and |dz| <= 5 + 5, before Link's
-- body is tested; CollisionDefault ignores it from behind (Link's animationState opposite the collision direction)
-- and the matrix row (hitType, hurtType 2) may be CollisionNoOp (handler 1 / 2: it passes).  The shield's row
-- gives Link the slide of round 145 (Shield145.linkKnock).
--
-- The port's projectiles of EnemyField2 (linkContact) and EnemyFoW (touchLink) first needed Link's BODY box and then
-- asked Player:blocksFrom's cone (any attacker in front, whatever the distance from the shield's box): an arrow
-- that grazed the shield's edge without touching Link flew on, and one that touched Link's side inside the cone
-- was blocked.  Round 141 fixed this for the Deku seed (Seed141.touchLink), round 145 for the Octorok rock
-- (Rock145); this module is the same test for the rest.
-- M.meets returns true (the shield takes it), false (the shield is up and missed: Link's body is tested next and
-- the old cone is not asked), or nil (OFF, the old behaviour).
-- SIMPLIFIED: Link's own iframes still gate the test first (the callers' early return); the shield entity's iframes
-- are not modelled.  No ROM data here (the box table and the matrix are read at run time).
local bit = require("bit")
local bxor, rshift = bit.bxor, bit.rshift

local M = {}
M.OFF = false
M.SHIELD_HURT = 2
M.stats = { meets = 0, misses = 0 }

local DEFAULT_HB = { x = 0, y = 0, w = 4, h = 4 }

-- the shield (Link `p`) against an attacker box at (x, y): true / false / nil (see above)
function M.meets(f, p, x, y, hb, hitType, z, layer)
  if M.OFF then return nil end
  if not p or p.state ~= "shield" or p.minish or p.state == "dead" then return false end
  local Seed = require("src.zelda.tmc.Seed141")
  if Seed.OFF then return nil end
  if layer and p.layer and layer ~= 0 and p.layer ~= 0 and bit.band(layer, p.layer) == 0 then return false end
  if not Seed.depth(z, p.z) then return false end
  local sb = Seed.shieldBox(p.animationState)
  if not sb then return nil end
  hb = hb or DEFAULT_HB
  if not Seed.boxes(p.x, p.y, sb, x, y, hb) then M.stats.misses = M.stats.misses + 1 return false end
  local d = Seed.cardinal(math.floor(x) + (hb.x or 0) - math.floor(p.x), math.floor(y) + (hb.y or 0) - math.floor(p.y))
  if p.animationState == bxor(rshift(d, 2), 4) then return false end -- the back of the shield
  local E = f.enemies and f:enemies()
  local HBm = require("src.zelda.tmc.Hitboxes")
  local handler = E and E.mtx and E.mtx ~= "" and HBm.handler(E.mtx, hitType or 0, M.SHIELD_HURT)
  if handler == 1 or handler == 2 then return false end -- CollisionNoOp: through the shield
  M.stats.meets = M.stats.meets + 1
  -- the shield's row: Link's slide (PlayerItemShield_Action1 / sub_080792D8, round 145)
  local st = E and E.settings and E:settings(hitType or 0, M.SHIELD_HURT)
  if st then require("src.zelda.tmc.Shield145").linkKnock(f, p, x, y, st) end
  return true
end

return M
