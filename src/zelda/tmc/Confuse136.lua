-- Round 136: an enemy's confusion (Entity.confusedTime, $43) -- the boomerang's stun.
--
-- Before this round nothing set the timer: the boomerang's matrix rows (hurtType $14) give 30 hit types
-- tgtConfusedTime 180 (the Spear Moblin's $8A 120, $90 60), the Cane of Pacci's ($1D) two more, and the port
-- read only the damage / knockback of those rows -- a boomeranged Octorok was knocked back and walked on, and
-- handler 19's confused row ($45, Stalfos) could never open (EnemyHit135 / Grab99 read e.confused).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc):
--   * src/collision.c CollisionDefault: `if (settings->tgtConfusedTime > tgt->confusedTime) tgt->confusedTime =
--     settings->tgtConfusedTime` (and the same for org); the boomerang with a tgtConfusedTime row plays SFX_HIT.
--     sub_08017CBC (handler 21, the parry's back side): tgt->confusedTime = -16 (u8: 240).
--   * CollisionDefault with a confused ENEMY as tgt and Link as org: CalcCollisionStaticEntity (Link pushed out)
--     and nothing from the row -- a confused enemy does not hurt Link by touch.  sub_08017F40 / sub_08018168 (the
--     grabs) and sub_080182A8 (handler 19) test confusedTime too (Grab99 / EnemyHit135).
--   * asm/src/code_08001A7C.s GetNextFunction: contactFlags bit 7 -> 1 OnCollision; knockbackDuration -> 2
--     OnKnockback; health 0 -> 3 death; the Gust Jar's pull -> 5; **confusedTime != 0 -> 4**; else 0 OnTick.  So
--     while confused the enemy's own action code does not run (it stands; no GetNextFrame: its animation stops).
--   * asm/src/enemy.s GenericConfused (slot 4 of nearly every enemy's function table): confusedTime--; below 60
--     spriteOffsetX = {0, 1, 0, -1}[confusedTime & 3] (the shake); at 0 the child FX_STARS is let go
--     (EnemyDetachFX); GravityUpdate($1800) every frame.  Chuchu_OnConfused also steps an unfinished animation;
--     Tektite_OnConfused adds its own gravity in the air.
--   * The enemies' OnCollision: `if (confusedTime) EnemyCreateFX(this, FX_STARS)` (SPECIAL_FX type $1C, the
--     enemy's child; EnemySetFXOffset keeps it at the enemy, by default (0, +1, z -16)); specialFx.c's stars
--     action deletes itself once its parent let it go or is gone.
-- PORT: Enemies:hit / EnemyHit135.row call M.apply with the row (one anchored line each); Enemies:update runs
--   M.tick in place of the enemy's own update after the knockback branch (one anchored branch); its Link-touch
--   test asks M.touch (one anchored line).  e.confused is the timer (the field Grab99 / EnemyHit135 read).
-- SIMPLIFIED: bosses (e.boss) and enemies whose own r26hit handler answers an item keep their old paths (no
--   timer from those); the touch does not call the enemy's OnCollision (the port's per-enemy OnCollisions do not
--   test confusedTime the way the cartridge's do -- the Like Like / Rupee Like would capture); the stars sit at
--   (0, +1, z + M.FX_Z) only while the enemy is confused (EnemySetFXOffset runs every frame on the cartridge, here
--   in M.tick); Tektite_OnConfused's extra
--   gravity is the generic one.
-- Code constants only (180 / 240 / 60 frames, the shake table, FX_STARS $1C, gravity $1800).
local bit = require("bit")
local band = bit.band

local M = {}

M.OFF = false -- tests / harness before-after runs: true = the old path (no timer)
M.FX_SPECIAL, M.FX_STARS = 0x0F, 0x1C
M.SHAKE = { [0] = 0, 1, 0, -1 }
M.GRAVITY = 0x1800 / 65536
M.PARRY_TIME = 240 -- (u8)-16
-- EnemySetFXOffset's z for the enemies that do not use -16 (their own files: darkNut.c, spearMoblin.c, keaton.c,
-- gibdo.c (GOBDO), stalfos.c, bowMoblin.c, slime.c, miniSlime.c)
M.FX_Z = { [0x05] = 22, [0x15] = 0x20, [0x30] = 18, [0x3B] = 0x15, [0x42] = 0x12, [0x46] = 0x18, [0x56] = 12, [0x57] = 8 }
local function fxZ(e) return (e.z or 0) + (M.FX_Z[e.id or -1] or 16) end
M.stats = { applied = 0, ticks = 0, touches = 0, ended = 0 }

local function stars(E, e)
  local f = E.field
  if e.stars136 and not e.stars136.deleted then return end
  if not f.addFx then return end -- (a field without FX: nothing to draw)
  local n0 = #f.entities
  f:addFx(e.x, e.y + 1, M.FX_SPECIAL, M.FX_STARS)
  local fx = f.entities[#f.entities]
  if #f.entities > n0 and fx and fx.fx then
    fx.z = fxZ(e)
    fx.stars136 = e
    -- specialFx.c sub_08084694 (FX_STARS' action): GetNextFrame on and on, deleted only when its parent lets it go
    -- (the port's fx loop deletes an fx at ANIM_DONE: the done flag is cleared after each step for this one)
    local A = fx.anim
    local up = A.update
    A.update = function(a, n) up(a, n); a.done = false end
    e.stars136 = fx
  end
end
M.stars = stars

local function detach(e)
  local fx = e.stars136
  if fx then fx.deleted = true end -- specialFx.c: parent NULL -> DeleteThisEntity
  e.stars136 = nil
end
M.detach = detach

-- CollisionDefault's tgtConfusedTime (s = the row's settings); the stars when the enemy is (now) confused
function M.apply(E, e, s)
  if M.OFF or not s or e.boss then return end
  local t = s.tgtConf or 0
  if t > (e.confused or 0) then
    e.confused = t
    M.stats.applied = M.stats.applied + 1
  end
  if (e.confused or 0) > 0 and (e.health or 1) > 0 then stars(E, e) end
end

-- sub_08017CBC: confusedTime = -16
function M.set(E, e, t)
  if M.OFF or e.boss then return end
  e.confused = math.max(e.confused or 0, t)
  stars(E, e)
end

function M.active(e)
  return not M.OFF and (e.confused or 0) > 0 and not e.boss and (e.health or 1) > 0 and not e.dying
end

-- GenericConfused (slot 4): in place of the enemy's own update this frame
function M.tick(E, e)
  M.stats.ticks = M.stats.ticks + 1
  e.confused = e.confused - 1
  local t = e.confused
  if t < 60 then e.spriteOX = M.SHAKE[band(t, 3)] end
  if t <= 0 then
    e.confused = 0
    e.spriteOX = 0
    detach(e)
    M.stats.ended = M.stats.ended + 1
  end
  -- GravityUpdate($1800): an enemy in the air comes down
  if (e.z or 0) > 0 then
    e.confVz136 = (e.confVz136 or 0) - M.GRAVITY
    e.z = e.z + e.confVz136
    if e.z <= 0 then e.z, e.confVz136 = 0, nil end
  else
    e.confVz136 = nil
  end
  -- Chuchu_OnConfused: an unfinished animation steps on
  if e.id == 0x01 and e.anim and not e.anim.done then e.anim:update(1) end
  local fx = e.stars136
  if fx then
    if fx.deleted then e.stars136 = nil
    else fx.x, fx.y, fx.z = e.x, e.y + 1, fxZ(e) end
  end
end

-- Link touching a confused enemy (CollisionDefault, org = Link): pushed out, no damage; true = handled
function M.touch(E, e)
  if not M.active(e) then return false end
  M.stats.touches = M.stats.touches + 1
  local HB = require("src.zelda.tmc.Hitboxes")
  if HB.pushOut then HB.pushOut(E.field, e, e.hitbox) end
  return true
end

-- the stars of a dead / deleted enemy go with it (specialFx.c: parent->next == NULL)
function M.sweep(f)
  for _, fx in ipairs(f.entities) do
    local e = fx.stars136
    if e and fx.fx and (e.deleted or e.dying or (e.confused or 0) <= 0) then fx.deleted = true; if e.stars136 == fx then e.stars136 = nil end end
  end
end

return M
