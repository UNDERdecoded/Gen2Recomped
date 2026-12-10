-- Round 101: Link's no-damage frames after his shield blocks a hit.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/collision.c CollisionDefault, src/playerItem/playerItemShield.c)
--   * A collision whose org is the shield item (PL_ITEM_SHIELD) ends with gPlayerEntity.base.iframes = $80 (no
--     collision for Link's body that frame: the collision loop skips any pair with iframes != 0).
--   * PlayerUpdate -> sub_080171F0 -> sub_080028E0 moves Link's iframes one step toward 0 ($80 -> $81); then
--     PlayerItemShield_Action1 sees $81 and copies the shield's own iframes (the matrix entry's orgIframes, -12 for
--     DARK_NUT_SWORD_SLASH against hurt type 2: 12 frames, negative = no blinking) and knockback to Link.
--   So after a block Link's body takes no hit for |orgIframes| frames, without blinking.
-- PORT GAP: EnemyDHC's slashTouch pushed Link back but left him open, so a second Dark Nut's slash in the next frames
-- hurt him (3F $06's three Dark Nuts).
-- Fix: M.onBlock(p, s) (called from EnemyDHC slashTouch's shield branch) sets p.shieldIfr101; Player.hurt refuses
-- while it runs; Player.update counts it down.  Guard Player.shield101Installed.  No game data here.
local M = {}

function M.onBlock(p, s)
  if not p or not s then return end
  local v = s.orgIfr or 0
  if v >= 128 then v = v - 256 end
  v = math.abs(v)
  if v > 0 and v > (p.shieldIfr101 or 0) then p.shieldIfr101 = v end
end

function M.install()
  local ok, P = pcall(require, "src.zelda.tmc.Player")
  if not ok or type(P) ~= "table" or P.shield101Installed then return end
  P.shield101Installed = true
  local hurt0, up0 = P.hurt, P.update
  function P:hurt(...)
    if (self.shieldIfr101 or 0) > 0 then return false end
    return hurt0(self, ...)
  end
  function P:update(...)
    if (self.shieldIfr101 or 0) > 0 then self.shieldIfr101 = self.shieldIfr101 - 1 end
    return up0(self, ...)
  end
end

M.install()

return M
