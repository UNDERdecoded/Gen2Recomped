-- Round 122: the captors' PlayerCanBeMoved test (round 121's Capture121 left it simplified).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/playerUtils.c PlayerCanBeMoved, src/collision.c sub_08017F40, USA build):
--   * PlayerCanBeMoved is false when gPlayerState.flags has any of PL_BUSY, PL_DROWNING, PL_CAPTURED, PL_USE_PORTAL,
--     PL_HIDDEN, PL_FROZEN, PL_FALLING, PL_DISABLE_ITEMS, PL_PIT_IS_EXIT, PL_IN_MINECART, PL_MOLDWORM_CAPTURED,
--     PL_IN_HOLE, PL_CONVEYOR_PUSHED, PL_CLIMBING, or Link is killed, or his action is PLAYER_FALL /
--     PLAYER_08071DB8.
--   * sub_08017F40 (the capture: a revealed Rupee Like, a Ghini, an Enemy50) captures only when PlayerCanBeMoved,
--     Link is not Minish (USA: PL_MINISH only) and not swimming; otherwise RESULT_NO_COLLISION (no OnCollision, no
--     damage).
-- PORT: the port keeps these states as player / field fields: busy, frozen, hidden, falling (PlayerFall), climbing
--   (Climb), inHole42 (Hole42), conveyor88, portalMode (portals), the captors' marks (rupeeLike / ghini / e50),
--   f.cartRide (Minecart), state "dead" / "fall".  M.canBeMoved reads them; Capture121.canCapture is replaced by
--   the full test (it gates the Rupee Like's capture), and EnemyField1.ghiniCollision's capture (hit type $25 against
--   Link) is gated the same way, with Capture121's refusal mark so the contact's damage is refused too.
-- SIMPLIFIED: PL_DROWNING / PL_PIT_IS_EXIT / PL_MOLDWORM_CAPTURED / PL_DISABLE_ITEMS have no single port field and
--   are not tested; Enemy50 keeps its own close test (state "normal", not Minish, not swimming) in EnemyDHC.
local M = {}

function M.canBeMoved(p, f)
  if not p then return false end
  if p.busy or p.frozen or p.hidden or p.falling or p.climbing or p.inHole42 or p.conveyor88 then return false end
  if p.portalMode == "jump" or p.portalMode == "hop" then return false end -- PL_USE_PORTAL (the portal ride itself)
  if p.rupeeLike ~= nil or p.ghini ~= nil or p.e50 ~= nil then return false end -- PL_CAPTURED
  if p.state == "dead" or p.state == "fall" then return false end
  f = f or p.field
  if f and f.cartRide then return false end -- PL_IN_MINECART
  return true
end

function M.canCapture(p, f)
  return M.canBeMoved(p, f) and not p.minish and not p.swimming
end

do
  local C121 = require("src.zelda.tmc.Capture121")
  if not C121._capture122 then
    C121._capture122 = true
    M.canCapture121 = C121.canCapture
    -- (the Rupee Like's own mark is left out: its wrapper does not say which Rupee Like touched, and the holder's
    -- own contacts are already off while it holds Link)
    C121.canCapture = function(p)
      local rl = p and p.rupeeLike
      if rl then p.rupeeLike = nil end
      local ok = M.canCapture(p)
      if rl then p.rupeeLike = rl end
      return ok
    end
  end
  local okF, F1 = pcall(require, "src.zelda.tmc.EnemyField1")
  if okF and type(F1) == "table" and F1.ghiniCollision and not F1._capture122 then
    F1._capture122 = true
    local col0 = F1.ghiniCollision
    M.ghiniCollision0 = col0
    F1.ghiniCollision = function(E, e, fl)
      local p = E.field and E.field.player
      if e.hitType == 0x25 and fl == 0x80 and p and p.ghini ~= e and not M.canCapture(p, E.field) then
        p.capRefused121 = e -- RESULT_NO_COLLISION: the contact's damage right after is refused (Capture121)
        return
      end
      return col0(E, e, fl)
    end
  end
end

return M
