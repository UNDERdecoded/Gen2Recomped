-- Round 136: SPECIAL_FX plays the animation of its own type.
--
-- Field:addFx (round 1) dressed the object with its type as forceAnim and then set objAnim = 0, and Field's
-- literalAnim pass picks objAnim first -- so every special effect of the port (the enemy death puff FX_DEATH, the
-- cut bush / grass, the pot shatter, FX_DASH, the explosions, the splashes, the confusion stars ...) played
-- animation 0 of the effects sprite (frames 32 .. 36, 7 frames each, then ANIM_DONE) whatever its type.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/object/specialFx.c SpecialFx_Init): InitializeAnimation(super,
--   super->type) -- the animation index is the FX type (after the random variants of types 3 and $17, which the
--   port's callers already pick through Drops.fxVariant).
-- PORT: one anchored line in Field:addFx (object $0F only; other objects keep animation 0).
-- Code constants only (object id $0F).
local M = {}

M.SPECIAL_FX = 0x0F
M.OFF = false -- tests / harness before-after runs: true = the old animation 0

function M.anim(obj, objType)
  if M.OFF or obj ~= M.SPECIAL_FX then return 0 end
  return objType or 0
end

return M
