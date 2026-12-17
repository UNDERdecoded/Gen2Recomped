-- Round 145: ROCK_PROJECTILE's actions (src/projectile/rockProjectile.c; asm GravityUpdate, BounceUpdate,
-- sub_0800417E).
--
-- CARTRIDGE BEHAVIOUR:
--   * Action 1 (48 frames, speed 640): ProcessMovement3; on a wall sub_0800417E mirrors the direction (a left /
--     right wall: $20 - dir, a top / bottom one: $10 - dir) and sub_080A8178 starts the hop.  After 48 frames
--     action 3.
--   * OnCollision: contactFlags == CONTACT_NOW (Link's body) -> gone; anything else (the shield, $82) ->
--     direction = knockbackDirection (away from the shield) and sub_080A8178: action 2, COLLISION_OFF, speed $40,
--     zVelocity 1.25.
--   * Action 2: LinearMoveUpdate + GravityUpdate(24 / 256): gone when it lands (the short hop).
--   * Action 3: ProcessMovement3 + BounceUpdate(40 / 256): on the ground the next velocity is
--     5/8 * |zVelocity - 40/256|; at 0.75 or more it bounces again (COLLISION_OFF, speed $120, then it blinks),
--     else it is gone.
--   * The port deleted the rock on a wall, on the shield and after 48 frames (no hop, no bounce).
-- SIMPLIFIED: IsProjectileOffScreen and sub_0800442E (a bounce into water / a pit) are not modelled.  Code
-- constants only.  OFF = the round-144 behaviour.  No R27A hook names are exported (round 142).
local bit = require("bit")
local band = bit.band

local M = { OFF = false, ROCK_HIT = 26, stats = { hops = 0, bounces = 0, walls = 0, shield = 0, body = 0 } }
M.HOP_SPEED, M.HOP_ZV, M.HOP_G = 0x40 / 256, 1.25, 24 / 256
M.BOUNCE_ZV, M.BOUNCE_G, M.BOUNCE_SPEED, M.BOUNCE_MIN = 0.625, 40 / 256, 0x120 / 256, 0.75

local function vec(dir) return require("src.zelda.tmc.Shield145").vec(dir, 1) end

-- sub_0800417E
function M.mirror(dir, wallX, wallY)
  if wallX then dir = 0x20 - dir end
  if wallY then dir = 0x10 - dir end
  return band(dir, 0x1F)
end

-- BounceUpdate on the ground: the next velocity (nil = done)
function M.nextBounce(zv, acc)
  local v = 0.625 * (-zv + acc)
  if v >= M.BOUNCE_MIN then return v end
  return nil
end

function M.hop(e)
  e.r145, e.collide145, e.speed145, e.zv = 2, false, M.HOP_SPEED, M.HOP_ZV
  M.stats.hops = M.stats.hops + 1
end

local function solid(f, x, y, e) return require("src.zelda.tmc.Proj147").solid3(f.room, x, y, e.layer or 1) end -- round 147: ProcessMovement3 = collisionType 3

function M.rockStep(E, e)
  local f = E.field
  if not e.r145 then
    e.r145, e.collide145, e.speed145, e.zv = 1, true, (e.speed or 640) / 256, M.BOUNCE_ZV
    e.hb141 = e.hb141 or e.hitbox
    e.layer = e.layer or (f.player and f.player.layer) or 1
  end
  -- OnCollision (the frame after the contact)
  if e.cf145 then
    local cf = e.cf145
    e.cf145 = nil
    if cf == 0x80 then e.deleted = true return end
    e.dir = e.kbdir145 or e.dir
    M.hop(e)
  end
  e.anim:update(1)
  local vx, vy = vec(e.dir or 0)
  if e.r145 == 2 then
    e.x, e.y = e.x + vx * e.speed145, e.y + vy * e.speed145
    e.z = (e.z or 0) + e.zv
    if e.z <= 0 then e.deleted = true return end
    e.zv = e.zv - M.HOP_G
    return
  end
  local nx, ny = e.x + vx * e.speed145, e.y + vy * e.speed145
  if solid(f, nx, ny, e) then
    if e.r145 == 1 then
      local wx, wy = solid(f, nx, e.y, e), solid(f, e.x, ny, e)
      if not wx and not wy then wx, wy = true, true end
      e.dir = M.mirror(e.dir or 0, wx, wy)
      M.stats.walls = M.stats.walls + 1
      M.hop(e)
      return
    end
    -- action 3: blocked, no move
  else
    e.x, e.y = nx, ny
  end
  if e.r145 == 1 then
    e.timer = (e.timer or 48) - 1
    if e.timer <= 0 then e.r145 = 3 end
  else
    local z = (e.z or 0) + e.zv
    if z <= 0 then
      local v = M.nextBounce(e.zv, M.BOUNCE_G)
      e.z = 0
      if not v then e.deleted = true return end
      e.zv, e.collide145, e.speed145 = v, false, M.BOUNCE_SPEED
      M.stats.bounces = M.stats.bounces + 1
    else
      e.z = z
      e.zv = e.zv - M.BOUNCE_G
    end
    if not e.collide145 then e.hidden = not e.hidden end
  end
  if e.collide145 then
    local S = require("src.zelda.tmc.Seed141")
    local r = S.touchLink(f, e)
    if r == "shield" then
      e.cf145, e.kbdir145 = 0x82, e.kbdir141
      M.stats.shield = M.stats.shield + 1
      f:sound(0x118) -- SFX_ITEM_SHIELD_BOUNCE (the port's block sound)
    elseif r == "body" then
      e.cf145 = 0x80
      M.stats.body = M.stats.body + 1
    end
    e.cf141, e.kbdir141 = nil, nil
  end
end

function M.install()
  local okE, Enemies = pcall(require, "src.zelda.tmc.Enemies")
  if okE and type(Enemies) == "table" and not Enemies.r145rock then
    Enemies.r145rock = true
    local up0 = Enemies.updateProjectile
    Enemies.updateProjectile = function(self, e)
      if M.OFF or e.hitType ~= M.ROCK_HIT then return up0(self, e) end
      return M.rockStep(self, e)
    end
  end
end

M.install()
return M
