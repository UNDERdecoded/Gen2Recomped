-- Round 105: Link cannot be hurt while he uses a Minish portal (player.c PlayerUsePortal).
--
-- Why: the port let a hit land during the jump onto a portal.  Player:hurt then put Link in "hurt" over the
-- portal's "ext" state and left portalMode = "jump", the jump's z and onPortal behind: Link walked about at
-- z 13 with the jump never finishing and R doing nothing (Vaati's Wrath: the body under the portal stone
-- knocked Link off it every time).
--
-- CARTRIDGE BEHAVIOUR (ported): PortalJumpOnUpdate runs COLLISION_OFF(super) and knockbackDuration = 0 every
-- frame of the jump; nothing turns the collision back on in PortalStandUpdate, PortalActivate*, PortalShrink*
-- (subActions 1-6): the whole PLAYER_USEPORTAL action is untouchable until the player action changes (the hop
-- off: PLAYER_MINISH subAction 7 -> PlayerSetNormalAndCollide; the shrink's end -> RespawnAsMinish /
-- ResetPlayerAnimationAndAction, which turn it on again).
-- The port's states: PortalJump's portalMode "jump" / "stand" (the hop "hop" lands through
-- PlayerSetNormalAndCollide, still in the air: also untouchable) and Objects:tryPortal's state "portal".
local M = {}

function M.untouchable(pl)
  return pl.portalMode ~= nil or pl.state == "portal"
end

do
  local Player = require("src.zelda.tmc.Player")
  if not Player._portal105 then
    Player._portal105 = true
    local hurt0 = Player.hurt
    Player.hurt = function(self, ...)
      if M.untouchable(self) then return false end
      return hurt0(self, ...)
    end
  end
end

return M
