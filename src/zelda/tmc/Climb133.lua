-- Round 133: the climb after a knockback (player.c PlayerClimb).
--
-- On the cartridge a hit while climbing keeps Link in PLAYER_CLIMB: the
-- knockback runs inside PlayerClimb (sub_080792D8) and when its duration ends
--   super->action = PLAYER_CLIMB; super->subAction = 0;
--   super->y.HALF.LO = 0; gPlayerState.animation = ANIM_CLIMB1_UP;
-- so the next held direction starts a fresh step (sub_08072F94 picks
-- ANIM_CLIMB1/2_DOWN or _UP by the frame byte's bit $10, a new animation).
--
-- The port's hurt state leaves the climb and Climb.surface re-enters it.  The
-- step animation had run on during the hurt frames, so the re-entry kept the
-- old climbAnim: the next step asked for the same animation (no restart), its
-- finished last frame has speed 0 and ends the step at once -- Link hung on
-- the wall for good with the arrow held (Veil Falls' Grip Ring wall, a Rock
-- ChuChu at its foot, round 133).
--
-- Code constants only: ANIM_CLIMB1_UP ($2CF, Climb.lua's A_UP1).
local M = {}

M.ANIM_CLIMB1_UP = 0x2CF

-- called by Climb's enter() for a ladder / climb wall: `again` is true when
-- Link was still flagged climbing (the hurt state cut a climb short)
function M.reenter(p, again)
  if not again then return false end
  p.y = math.floor(p.y)                       -- y.HALF.LO = 0
  p.climbSub = 0                              -- subAction = 0
  p.climbDir = nil
  p.climbAnim = M.ANIM_CLIMB1_UP              -- gPlayerState.animation = ANIM_CLIMB1_UP
  p.animationState = 0
  if p.setAnim then p:setAnim(M.ANIM_CLIMB1_UP, true) end
  return true
end

return M
