-- Round 137: an enemy's death is the DEATH_FX object, not SPECIAL_FX's FX_DEATH.
--
-- Enemies:kill (round 1) spawned SPECIAL_FX type 2 (FX_DEATH, after round 136 the small 21-frame puff of the
-- effects sprite) 4 px above the enemy, played SFX $1BC, hid the enemy at once and dropped its item 18 frames
-- later.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/enemyUtils.c GenericDeath -> EnemyCreateDeathFX, src/object/deathFx.c):
--   a plain enemy: EnemyDisableRespawn, enemies_killed++, enemy timer 255, CreateObject(DEATH_FX, enemy id, 0)
--   at the enemy's position (CopyPosition: x, y and z), parent = child = the enemy.  DeathFx_Action0:
--   spritePriority.b0 3, animation uVar4 = (gUnk_0811EC08[id >> 2] >> ((id % 4) * 2)) & 3 and the parent's
--   timer = gUnk_0811EC20[uVar4] -- animation 1 / timer 14 for BEETLE (7) and KEESE (8), animation 0 / timer 26
--   for every other id -- EnqueueSFX(SFX_FF).  DeathFx_Action1: GetNextFrame; a frame byte with bit 0 set ->
--   spritePriority.b0 4; ANIM_DONE -> the enemy's drop (sub_08081790: CreateRandomItemDrop with
--   DeathFx_EnemyDroptables[id], or the fixed item) and DeleteThisEntity.  The enemy itself (GenericDeath every
--   frame): --timer; under 9 its sprite blinks (draw ^= 1), at 0 it is hidden and deleted -- it stays on screen,
--   frozen, for the first 17 frames under the effect.
-- PORT: kill() spawns the object through Field:addFx (object 1, form = the enemy id: DEATH_FX's own sprite and
--   palette from the import), tick() runs the enemy's timer from Enemies:update's dying branch, the effect's
--   onTick137 runs DeathFx_Action1 (Fx137.tick), and the drop happens when the animation ends.  Bosses keep their
--   own paths.  Code constants only: object id 1, SFX $FF, the two enemy ids with animation 1 and the timers
--   14 / 26 (gUnk_0811EC08 / gUnk_0811EC20's only non-default entries, from the decomp's C source).
-- SIMPLIFIED: the Gust Jar's own death rows (contactFlags $13: no animation / animation 2) and
--   EM_FLAG_NO_DEATH_FX take the default path.
local bit = require("bit")
local band = bit.band

local M = {}

M.OFF = false -- tests / harness before-after runs: true = the old SPECIAL_FX puff
M.DEATH_FX = 0x01
M.SFX = 0xFF -- SFX_FF
M.ANIM1 = { [0x07] = true, [0x08] = true } -- BEETLE, KEESE: animation 1 (gUnk_0811EC08)
M.TIMER = { [0] = 26, 14 } -- gUnk_0811EC20 by animation
M.stats = { kills = 0, drops = 0 }

-- Enemies:kill: true = handled (the caller skips its old FX / sound)
function M.kill(E, e)
  if M.OFF or e.boss then return false end
  local f = E.field
  if not (f and f.addFx and f.objects) then return false end
  local O = f:objects()
  if not (O and O.def and O:def(M.DEATH_FX, e.id or 0)) then return false end
  local n0 = #f.entities
  f:addFx(e.x, e.y, M.DEATH_FX, e.id or 0)
  local fx = f.entities[#f.entities]
  if not (#f.entities > n0 and fx and fx.fx) then return false end
  local a = M.ANIM1[e.id or -1] and 1 or 0
  fx.objAnim, fx.forceAnim, fx.field80 = a, a, a
  fx.anim:set(f.assets:sprite(fx.sprite), a, true)
  fx.animIndex = a
  fx.z, fx.layer = e.z or 0, e.layer
  fx.spritePriority = 3
  fx.deathOf137 = e
  fx.onTick137 = M.fxTick
  e.deathFx137 = fx
  require("src.zelda.tmc.Fx137").detach(e) -- an effect kept on the enemy goes with it
  e.deathT137 = M.TIMER[a]
  e.deathShow137 = true
  e.dying = 1 -- (Enemies:update's countdown is not used while deathFx137 is set)
  M.stats.kills = M.stats.kills + 1
  f:sound(M.SFX)
  return true
end

-- DeathFx_Action1
function M.fxTick(f, fx)
  fx.anim:update(1)
  if band(fx.anim.flags or 0, 1) ~= 0 then fx.spritePriority = 4 end
  if fx.anim.done then
    fx.deleted = true
    local e = fx.deathOf137
    if e then e.deathFx137Done = true end
  end
  return true
end

-- Enemies:update's dying branch: true = handled
function M.tick(E, e)
  local fx = e.deathFx137
  if not fx then return false end
  local f = E.field
  if (e.iframes or 0) > 0 then e.iframes = e.iframes - 1 end -- the hit's iframes run out as before (the port's hurt blink)
  -- GenericDeath's timer: shown, blinking under 9, hidden at 0
  local t = e.deathT137 or 0
  if t > 0 then
    t = t - 1
    e.deathT137 = t
    if t == 0 then e.deathShow137 = false
    elseif t < 9 then e.deathShow137 = not e.deathShow137 end
  end
  if e.deathFx137Done then
    e.deleted = true
    e.deathShow137 = false
    M.stats.drops = M.stats.drops + 1
    local tbl = E.m.drops and E.m.drops.enemyMap and E.m.drops.enemyMap[e.id] or 6
    local src = e -- (DEATH_FX sits at the enemy's position: CopyPosition)
    if e.deathItem30 then f:objects():createItemDrop(src, e.deathItem30, 0); tbl = 0 end
    if tbl ~= 0 then f:objects():randomDrop(src, tbl) end
  elseif fx.deleted then
    -- the effect went without finishing (a room change): the enemy goes too, no drop
    e.deleted = true
    e.deathShow137 = false
  end
  return true
end

return M
