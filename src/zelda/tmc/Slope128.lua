-- Round 128: SURFACE_SLOPE_GNDGND_V / _H (src/player.c SurfaceAction_SlopeGndGndVertical /
-- Horizontal -> sub_08074244), the grassy stair slopes (Royal Valley's south-east
-- pocket, the field's terrace steps).  An R27A module: it wraps Player.walk when it
-- is required.
--
-- CARTRIDGE BEHAVIOUR (ported):
--   * gMapActTileToSurfaceType: ACT_TILE_38 ($26) -> SURFACE_SLOPE_GNDGND_V,
--     ACT_TILE_39 ($27) -> SURFACE_SLOPE_GNDGND_H; UpdateFloorType reads the act
--     tile under Link's own position (GetActTileRelativeToEntity(0, 0)) on his layer.
--   * sub_08074244: unless sub_080741C4 (jumping with jump_status not 3, or z not 0),
--     speed_modifier -= kWalkSpeedSlopeSubtractor (Q_8_8(0.3125) = $50).  Its
--     direction test is "a1 != dir || a2 != dir", true for every direction (the
--     two directions differ), so the slope slows Link whichever way he walks.
--   * UpdatePlayerMovement: speed += speed_modifier, at least $20 (only when speed
--     is not 0).  Walking $140 -> $F0 (0.9375 px a frame); the shield's / the sword
--     charge's slower speeds lose the same $50.
-- SIMPLIFIED: collisionLayer 3 / flipY / spriteRendering.b3 on the slope are left
--   to Layers.lua; the roll (Roll97) and the Pegasus dash keep their own speeds
--   (on the cartridge UpdatePlayerMovement takes the $50 off those too).
local M = {}

M.ACT_SLOPE_V = 0x26 -- ACT_TILE_38 (code constant from include/tiles.h)
M.ACT_SLOPE_H = 0x27 -- ACT_TILE_39
M.SLOW = 0x50 / 256  -- kWalkSpeedSlopeSubtractor
M.MIN = 0x20 / 256   -- UpdatePlayerMovement's floor

local Player = require("src.zelda.tmc.Player")

-- the act tile under Link (his own position, his layer)
function M.actUnder(p)
  local f = p and p.field
  local r = f and f.room
  local A = f and f.assets
  if not r or not A or not A.actTile or not r.tileType then return nil end
  local t = r:tileType(p.layer or 1, math.floor(p.x / 16), math.floor(p.y / 16))
  if not t or t >= 0x4000 then return nil end
  return A.actTile[t]
end

-- sub_080741C4: off the ground / mid-jump -> no surface action
function M.offGround(p)
  return (p.z or 0) ~= 0 or p.jumping or p.ledge or p.hop42
end

function M.onSlope(p)
  if M.offGround(p) then return false end
  local a = M.actUnder(p)
  return a == M.ACT_SLOPE_V or a == M.ACT_SLOPE_H
end

-- the speed UpdatePlayerMovement would use
function M.speed(p, speed)
  if not speed or speed == 0 then return speed end
  if not M.onSlope(p) then return speed end
  return math.max(M.MIN, speed - M.SLOW)
end

if not Player._slope128 then
  Player._slope128 = true
  local walk = Player.walk
  Player.walk = function(self, dx, dy, speed, ...)
    if (dx ~= 0 or dy ~= 0) and speed then speed = M.speed(self, speed) end
    return walk(self, dx, dy, speed, ...)
  end
end

return M
