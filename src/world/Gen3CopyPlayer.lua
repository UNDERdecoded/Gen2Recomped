-- ADVENTURE RED'S COPY-PLAYER OBJECTS (movement types 53..56), the hack's follower mechanism (Phase 30).
--
-- THE CARTRIDGE.  Types 53..56 are FireRed's COPY_PLAYER group; the hack patches the movement code (seven hooks at ROM
-- 0x09700000..0x09760000) so that such an object does not mirror the player but
-- REPEATS THE PLAYER'S PREVIOUS STEP.  One global byte, EWRAM 0x02036E35, holds the direction of the last step (0 down, 1 up,
-- 2 left, 3 right).  Every time the player commits a step each such object reads the byte, walks that way, and the byte becomes
-- the player's new direction -- so with two of them the second reads what the first just wrote.  `writebytetoaddr 2 -> 0x02036E35`
-- (the Chapter 4 Pikachu script, and 15 uses in Chapters 1-2) seeds it.
--
-- OBSERVED IN THE ORIGINAL (BizHawk, tools/oracle/follow_probe.lua; the traces are summarised in the handover):
--   * the object stands still until the player commits a step; a bump into a wall or a turn on the spot does not move it;
--   * it takes ONE step in the direction of the byte (the player's previous step), in the same 16 frames as the player's;
--   * the player is never blocked by it (Red walked into its cell as it walked out: they swapped);
--   * nothing stops its step: not walls (objects standing in solid cells walked along solid cells), not other objects, not the
--     player (one walked onto the cell the player was walking into at the same moment);
--   * NOT MODELLED: when the player bumps or turns on the spot the original turns the object to face the byte's direction
--     (a cosmetic turn; seen once in the Pewter run, not reproduced here).
--   * with no such object on the map the byte is not updated;
--   * it first appears facing the byte's direction.
--
-- THE ONE SWITCH: Gen3CopyPlayer.ENABLED.  false puts every type 53..56 object back on the old behaviour (a random wanderer).
local GameVersion = require("src.core.GameVersion")

local CopyPlayer = {}

CopyPlayer.ENABLED = true

CopyPlayer.TYPE_FIRST, CopyPlayer.TYPE_LAST = 53, 56
local DIRS = { [0] = "down", [1] = "up", [2] = "left", [3] = "right" }
local INDEX = { down = 0, up = 1, left = 2, right = 3 }
local DELTA = { down = { 0, 1 }, up = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }

-- 0x02036E35.  Starts at 0 like EWRAM and lives for the process, like RAM does (a save does not hold it).
CopyPlayer.last = 0

function CopyPlayer.active()
  return CopyPlayer.ENABLED and GameVersion.get() == "adventure_red"
end

function CopyPlayer.isCopyType(movementType)
  local t = tonumber(movementType)
  return t ~= nil and t >= CopyPlayer.TYPE_FIRST and t <= CopyPlayer.TYPE_LAST
end

-- the byte as the hook reads it: >= 0x1C has 0x1C taken off, then modulo 4
local function direction(byte)
  byte = math.floor(tonumber(byte) or 0) % 256
  if byte >= 0x1C then byte = byte - 0x1C end
  return DIRS[byte % 4]
end

function CopyPlayer.set(byte)
  CopyPlayer.last = math.floor(tonumber(byte) or 0) % 256
end

local function isFollower(npc)
  return npc.copyPlayer == true and not npc.hidden and not npc.removed
end

-- called from NPC.new / NPC:setMovementType; returns true when the object is a copy-player follower
function CopyPlayer.adopt(npc, movementType)
  if CopyPlayer.active() and CopyPlayer.isCopyType(movementType) then
    npc.copyPlayer = true
    npc.wanders = false
    npc.passable = true -- the player walks through it (Collision.occupied)
    npc.copyFaced = nil
    return true
  end
  if npc.copyPlayer then npc.copyPlayer, npc.passable = nil, nil end
  return false
end

-- one frame, after the NPC loop (OverworldController:update)
function CopyPlayer.update(game, ow)
  if not CopyPlayer.active() then return end
  local p = ow.player
  if not p or not ow.npcs then return end
  local followers
  for _, npc in ipairs(ow.npcs) do
    if isFollower(npc) then
      followers = followers or {}
      followers[#followers + 1] = npc
      if not npc.copyFaced then -- it first appears facing the byte's direction
        npc.copyFaced = true
        npc.facing = direction(CopyPlayer.last)
      end
    end
  end
  local destX, destY = p.targetX or p.cellX, p.targetY or p.cellY
  local trail = ow.copyPlayerTrail
  if not trail or trail.map ~= ow.map then
    ow.copyPlayerTrail = { map = ow.map, x = destX, y = destY }
    return
  end
  if destX == trail.x and destY == trail.y then return end
  local dx, dy = destX - trail.x, destY - trail.y
  trail.x, trail.y = destX, destY
  if not followers then return end
  if math.abs(dx) + math.abs(dy) ~= 1 then return end -- a warp or a jump, not a step
  local now = dx > 0 and "right" or dx < 0 and "left" or dy > 0 and "down" or "up"
  for _, npc in ipairs(followers) do
    local dir = direction(CopyPlayer.last)
    CopyPlayer.last = INDEX[now]
    if not npc.moving and not npc.frozen and not npc.gen3ScriptFrozen then
      npc.facing = dir
      local d = DELTA[dir]
      npc.targetX, npc.targetY = npc.cellX + d[1], npc.cellY + d[2]
      npc.stepFrames = p.stepFramesCur or p.stepFrames or 16
      npc.moving = true
      npc.progress = 0
      -- this frame's npc:update loop already ran; burn the step's first frame so it stays in phase with the player's
      npc:update(ow.map, ow.entities)
    end
  end
end

return CopyPlayer
