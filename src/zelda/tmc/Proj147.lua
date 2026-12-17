-- Round 147: ProcessMovement3's tile rule (collisionType 3) for the enemy projectiles.
--
-- CARTRIDGE BEHAVIOUR (src/movement.c):
--   * ProcessMovement3 -> CalculateEntityTileCollisions(this, dir, 3) + ProcessMovementInternal(.., 3): every tile
--     test is IsTileCollision(collisionData, x, y, 3).  For type 3 the quarter-tile values 1 .. $E are free
--     (collisionLookup[6] = FilledNone, only $F is full), $FF is free (collisionFunctionLookup[3] = FilledNone) and
--     the values $10 .. $6F use the type's own row of the shape lookup (Collide33.lookup(A, 3)) -- water ($30 in the
--     fields), for one, is free: an Octorok's rock, a Bow Moblin's arrow, a Stalfos bone, a Deku nut fly OVER water
--     and land in it (RockProjectile_Action3's sub_0800442E then splashes it, Rock146).
--   * The port moved these projectiles with Room:isSolid (collisionType 0, Link's walking rule): water, the
--     quarter tiles round it and the $FF tiles stopped them -- a rock fired across a river bounced back off its bank
--     (round 147, South Hyrule Field: the coll value $30 under the river is solid for type 0, free for type 3).
-- Users (one anchored line each): Rock145's wall test (ROCK_PROJECTILE), EnemyFoW's pmove3 (BONE_PROJECTILE and the
-- other Forest-of-Wind projectiles that called it ProcessMovement3), EnemyField2's ARROW_PROJECTILE and
-- LAKITU_LIGHTNING moves, Seed141's DEKU_SEED_PROJECTILE step.
-- A room with its own isSolid (DHC92's instance override) keeps it.  Code constants only (the type number 3); the
-- shape rows come from the import through Collide33.  No R27A hook names are exported (round 142).
local M = { OFF = false, CTYPE = 3, stats = { calls = 0 } }

local C33
local function C() C33 = C33 or require("src.zelda.tmc.Collide33") return C33 end

-- IsTileCollision(.., 3) at one point
function M.solid3(room, x, y, layer)
  if M.OFF or rawget(room, "isSolid") then return room:isSolid(x, y, layer) end
  return C().isSolid(room, x, y, layer, M.CTYPE)
end

-- run fn(...) with the room's tile test switched to collisionType 3 (the movers keep their own box / sensor code)
function M.with3(room, fn, ...)
  if M.OFF or not room or rawget(room, "isSolid") then return fn(...) end
  M.stats.calls = M.stats.calls + 1
  room.isSolid = function(r, x, y, layer) return C().isSolid(r, x, y, layer, M.CTYPE) end
  local ok, a, b = pcall(fn, ...)
  room.isSolid = nil -- back to Room's method
  if not ok then error(a, 0) end
  return a, b
end

return M
