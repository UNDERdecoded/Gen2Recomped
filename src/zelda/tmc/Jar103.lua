-- Round 103: the Gust Jar swallowing Vaati Reborn's dark magic ends in its OnDeath, as on the cartridge.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/projectile/v1DarkMagicProjectile.c): V1DarkMagicProjectile_OnGrabbed runs
-- SubAction2 every frame of the pull: `if (sub_0806F3E4(this)) this->health = 0;` -- at the jar's mouth its health
-- drops to 0 and the projectile dies through V1DarkMagicProjectile_OnDeath.  For the dark magic sitting on a ball in
-- Vaati Reborn's third phase (type2 1) that OnDeath is what frees the ball: `parent->unk_84 = 0;
-- parent->base.hitType = 0x2b;` (vaatiBall.c keeps a ball with unk_84 set at health $FF every frame).
-- PORT GAP: round 97's Jar97 ends every enemy that reaches the mouth (GustJar jarSub 4) with Enemies:kill.  The dark
-- magic's own pull hook (BossVaati.darkGrab.pull: health 0 at the mouth) had not fired yet on that frame, so the
-- projectile was removed without its OnDeath: the ball kept unk_84 = 1, stayed at health $FF and could never be cut
-- -- Vaati Reborn's last phase could not be finished.  Fix: a swallowed dark magic runs its pull hook at the mouth
-- (health 0), and BossVaati.dark's own death path (darkDeath = OnDeath) follows on its next frame.
-- No game data here.
--
-- Wraps Jar97.swallowed at require time (guard Jar97.jar103Installed); listed in R27A.MODULES after Jar97.
local M = {}

function M.isDarkMagic(e)
  if not e or not e.onJarPull then return false end
  local ok, BV = pcall(require, "src.zelda.tmc.BossVaati")
  return ok and type(BV) == "table" and BV.darkGrab ~= nil and e.onJarPull == BV.darkGrab.pull
end

function M.install()
  local ok, J = pcall(require, "src.zelda.tmc.Jar97")
  if not ok or type(J) ~= "table" or J.jar103Installed then return end
  J.jar103Installed = true
  local sw0 = J.swallowed
  J.swallowed = function(E, e)
    if e and not e.deleted and not e.dying and M.isDarkMagic(e) then
      e.jarSub, e.spriteOX = nil, nil
      if e.onJarPull(E, e) then return true end -- health 0: its OnDeath runs on its next update
    end
    return sw0(E, e)
  end
end
M.install()

return M
