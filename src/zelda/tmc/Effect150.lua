-- Round 150: the Wisp's curse, the two parts round 149 (Effect149) left out.
--
-- CARTRIDGE BEHAVIOUR (src/interrupts.c, src/playerUtils.c, src/beanstalkSubtask.c):
--   * HandlePlayerLife: effect != 0, effectTimer counted down and not yet 0, (effectTimer & $3F) == 0 ->
--     CreateFx(player, (FX_RED_AURA - 1) + effect, 0): every 64th frame of the curse an aura effect on Link
--     (effect 1, the red Wisp: FX_RED_AURA; effect 2: FX_BLUE_AURA).  Its type's action keeps it on Link
--     (SpecialFx action 13, Fx137) and SpecialFx_Init plays its row's sound (Fx138).
--   * PL_DRUGGED (set by PlayerUpdate while effect != 0) also takes Link's R / A actions away:
--     DetermineRButtonInteraction leaves rAction R_ACTION_NONE (no roll, lift, throw, talk, open, read: the R
--     button does nothing); sub_080782C0 (talk, signs, chests, key doors on A / R) returns FALSE; the small chest
--     tile (ACT_TILE_26) is not opened; IsTryingToPickupObject runs only when IsAbleToUseItem (FALSE while drugged).
-- PORT: Field:tryInteractA / Field:tryAction are the port's A / R interaction paths (Player.lua); while the curse
--   is on they report the press as taken (nothing happens, and R's roll after a failed tryAction is not started).
--   The A / B items are already blocked by Effect149.
-- SIMPLIFIED: the HUD's R icon (gHUD.rActionInteractObject) is not drawn by the port either way.
-- Constants from the decomp source: $3F, FX_RED_AURA - 1 = $55 (include/effects.h), SPECIAL_FX $0F.
-- Installed when required (R27A.MODULES); exports no R27A hook names.
local bit = require("bit")
local band = bit.band

local M = { OFF = false, stats = { auras = 0, blockedR = 0, blockedA = 0 } }
M.FX_AURA_BASE, M.SPECIAL_FX = 0x55, 0x0F

local function E149() return require("src.zelda.tmc.Effect149") end

-- the aura's FX type for a stats table after HandlePlayerLife's count, or nil
function M.auraType(s)
  local e = s and (s.effect or 0) or 0
  if e == 0 or (s.effectTimer or 0) == 0 then return nil end
  if band(s.effectTimer, 0x3F) ~= 0 then return nil end
  return M.FX_AURA_BASE + e
end

function M.aura(f)
  local s = f and f.save and f.save.stats
  local t = M.auraType(s)
  local p = f and f.player
  if not t or not p or not f.addFx then return nil end
  f:addFx(p.x, p.y, M.SPECIAL_FX, t)
  M.stats.auras = M.stats.auras + 1
  return t
end

function M.install()
  local E = E149()
  if not E._effect150 then
    E._effect150 = true
    local tick0 = E.tick
    E.tick = function(f, ...)
      local s = f and f.save and f.save.stats
      local was = s and (s.effect or 0) or 0
      local r = tick0(f, ...)
      if not M.OFF and was ~= 0 then M.aura(f) end
      return r
    end
  end
  local okF, Field = pcall(require, "src.zelda.tmc.Field")
  if okF and type(Field) == "table" and not Field._effect150 then
    Field._effect150 = true
    local a0, r0 = Field.tryInteractA, Field.tryAction
    Field.tryInteractA = function(self, player, ...)
      if not M.OFF and E.drugged(self) then M.stats.blockedA = M.stats.blockedA + 1 return true end
      return a0(self, player, ...)
    end
    Field.tryAction = function(self, player, ...)
      if not M.OFF and E.drugged(self) then M.stats.blockedR = M.stats.blockedR + 1 return true end
      return r0(self, player, ...)
    end
  end
end
M.install()

return M
