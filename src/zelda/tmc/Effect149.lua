-- Round 149: the Wisp's curse (gSave.stats.effect / effectTimer, PL_DRUGGED) -- recorded since round 92's EnemyDHC,
-- never counted down and never read: a save made after a Wisp's touch kept effect 1 / timer 600 for good.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * src/enemy/wisp.c: the touch sets PL_DRUGGED, gSave.stats.effect = type + 1, effectTimer = 600 (EnemyDHC does this).
--   * src/interrupts.c PlayerUpdate: effect != 0 -> gPlayerState.flags |= PL_DRUGGED, else the flag is cleared, every
--     frame; HandlePlayerLife (after the charm / picolyte timers): effect 0 -> effectTimer = 0; else effectTimer 0 or
--     --effectTimer == 0 -> effect = 0; else every 64th frame (effectTimer & $3F == 0) CreateFx(FX_RED_AURA - 1 + effect).
--   * src/playerUtils.c IsAbleToUseItem: PL_DRUGGED -> FALSE (no A / B item starts: the sword, the shield, every
--     item); the R-action test beside it (playerUtils.c: PL_DRUGGED in the flags -> R_ACTION_NONE).
-- PORT: wraps SideQuests27.statTimers (the port's HandlePlayerLife timers: charm, picolyte) with the effect timer and
--   Player.useItem with the IsAbleToUseItem test; keeps f.player.drugged in step with effect.  Listed in R27A.MODULES
--   (one anchored line); exports no R27A hook names.
-- SIMPLIFIED: the aura FX (FX_RED_AURA .. ) is not drawn; the R-action block is not modelled; statTimers runs only
--   while no message box is open (round 27's rule for the charm / picolyte timers).
-- Code constants only (600 is the Wisp's, $3F the FX period).
local M = { OFF = false, stats = { expired = 0, blocked = 0 } }

function M.tick(f)
  local s = f and f.save and f.save.stats
  if not s then return end
  if (s.effect or 0) == 0 then s.effectTimer = 0
  elseif (s.effectTimer or 0) == 0 then s.effect = 0; M.stats.expired = M.stats.expired + 1
  else
    s.effectTimer = s.effectTimer - 1
    if s.effectTimer == 0 then s.effect = 0; M.stats.expired = M.stats.expired + 1 end
  end
  if f.player then f.player.drugged = (s.effect or 0) ~= 0 or nil end
end

function M.drugged(f)
  local s = f and f.save and f.save.stats
  return s ~= nil and (s.effect or 0) ~= 0
end

function M.install()
  local SQ = require("src.zelda.tmc.SideQuests27")
  if not SQ._effect149 then
    SQ._effect149 = true
    local st0 = SQ.statTimers
    SQ.statTimers = function(f, ...)
      local r = st0(f, ...)
      if not M.OFF then M.tick(f) end
      return r
    end
  end
  local Player = require("src.zelda.tmc.Player")
  if not Player._effect149 then
    Player._effect149 = true
    local use0 = Player.useItem
    Player.useItem = function(self, item, ...)
      if not M.OFF and item and item ~= 0 and M.drugged(self.field) then M.stats.blocked = M.stats.blocked + 1 return false end
      return use0(self, item, ...)
    end
  end
end
M.install()

return M
