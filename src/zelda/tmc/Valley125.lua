-- Round 125: two Royal Valley port gaps found in play (r125 kit, rr103_r124_e_royal).
--
-- 1. The graves could not be pushed (Push31.full's look-ahead).
--    CARTRIDGE (src/beanstalkSubtask.c UpdatePlayerCollision): the tile tested is Link + gUnk_080B4468[animationState & 6]
--    (the port's Player:probe, read from the ROM: north (0, -15)); case SPECIAL_TILE_62 (a grave's tile, pushableGrave.c):
--    facing north, moving, frame & 2 -> SPECIAL_TILE_63, pushedObject $82, PLAYER_PUSH.
--    PORT GAP: Push31.full (round 31) looked 7 px above Link's feet.  Since round 80's cartridge sensors Link stops 8 px
--    below the grave's tile (feet at the tile's bottom + 8), so 7 px up is the free tile under it and the grave never
--    moved: the heart-piece grave (88, 136) and Gina's (392, 136) stood still and their stairs ($34:00 / $34:01) could not
--    be reached (r125 out/gr2.txt: 240 frames against it, the grave at y 136).
--    FIX: the same rule at the cartridge's probe tile.
--    Also (pushableGrave.c PushableGrave_Action1): once the grave starts to slide, RequestPriorityDuration(grave, 64)
--    (its timer); GameMain_Update's PausePlayer runs while gPriorityHandler.priority_timer != 0, so Link stands still
--    for the 64 frames of the slide and the room's lower-priority entities wait.  Grave31 had no such pause: Link
--    walked on through the sliding grave into its stairs about 15 frames after the push.  FIX: Link paused (the port's
--    "ext" state with an empty update, as Dungeon / CrenelPath do for PausePlayer) and f.enemyHold for those frames;
--    Field:doorExit (the port's ACT_TILE_40 door walk, a player-update rule on the cartridge) waits for the pause too --
--    the grave's own tile is the stairs' door tile once restored.
--    SIMPLIFIED: the queued PLAYER_PUSH (pushedObject $82: two frames of push after the pause) is not replayed.
-- 2. The forest maze kept moving the map cursor (AR_HAS_NO_ENEMIES).
--    CARTRIDGE (src/roomInit.c sub_StateChange_RoyalValley_ForestMaze): gArea.areaMetadata |= AR_HAS_NO_ENEMIES ($40);
--    UpdatePlayerMapCoords (src/gameUtils.c) does nothing while AreaHasNoEnemies, and AreaIsOverworld (== $81 in the
--    USA build) is false, so UpdateWindcrests and the overworld-only rules are off; InitRoom (on the next exit-list
--    transition) reads the area's flags again.  The fake scroll moves the room's map_x / map_y a room's size each step.
--    PORT GAP: Valley72 left this out (its SIMPLIFIED note); MapMenu.track wrote Link's shifted position every frame
--    (r125 out/mz3.txt: the map cursor from (488, 3544) to (-229, 3064) after W W W N N N) and checked the windcrest
--    locations there.
--    FIX: MapMenu.isOverworld is false in the maze room (the port's track / Pacci84.layer then follow the cartridge's
--    AreaIsOverworld); the room number and the flag bits are code constants (src/roomInit.c, include/area.h).
-- 3. Gina (NPC $43, src/npc/gina.c) in her grave $34:01 could not fuse.
--    CARTRIDGE: her native update checks INTERACTION_FUSE before her script (InitializeNPCFusion, action 2,
--    UpdateFuseInteraction; when it ends, USA: SetLocalFlag(KS_B15)); script_Gina itself only talks (TEXT_TINGLE $19
--    once, local $5F, then $1A).
--    PORT GAP: Gina has no native here; Natives114's tryFuse sent L to her script because Natives114.callsScriptFuse,
--    walking the command headers from the script's start without stopping at its end, found a later script's Call
--    sub_0807F650 -- so L showed her talk text ($3F19) and the fusion she offers (fuser 70) never opened
--    (r125 out/gn2.txt).
--    FIX: callsScriptFuse is false for NPC $43 (the port's own InitializeNPCFusion runs, as gina.c), and the fusion's
--    end sets local KS_B15 ($88, include/flags.h USA enum; code constants).
--    NOT CHANGED: the same scan may over-match for other NPCs whose script is followed by a fusing script.
local bit = require("bit")
local M = {}

M.AREA, M.MAZE = 0x09, 0x01
M.SPECIAL_TILE_62, M.SPECIAL_TILE_63 = 0x403E, 0x403F
M.NPC_GINA, M.KS_B15 = 0x43, 0x88

function M.inMaze(f)
  local r = f and f.room
  return r ~= nil and r.area == M.AREA and r.room == M.MAZE
end

-- UpdatePlayerCollision's SPECIAL_TILE_62 case at the cartridge's probe tile
function M.gravePush(p)
  if p.minish or p.state ~= "normal" or (p.animationState or 4) ~= 0 then return false end
  if bit.band(p.anim and p.anim.flags or 0, 2) == 0 then return false end
  local f = p.field
  if not (f and f.room) then return false end
  local x, y
  if p.probe then x, y = p:probe() else x, y = p.x, p.y - 15 end
  local tx, ty = math.floor(x / 16), math.floor(y / 16)
  local L = p.layer or 1
  if f.room:tileType(L, tx, ty) ~= M.SPECIAL_TILE_62 then return false end
  f.room:setTile(L, tx, ty, M.SPECIAL_TILE_63)
  return true
end

-- RequestPriorityDuration(entity, n) as far as the port has it: Link paused, the enemies held
function M.priority(f, n)
  f.enemyHold = math.max(f.enemyHold or 0, n)
  local p = f.player
  if not p or p.state ~= "normal" then return false end
  p.moving, p.pushing, p.pushT = false, false, 0
  f.prio125 = n
  p.state = "ext"
  p.extUpdate = function(self)
    f.prio125 = (f.prio125 or 1) - 1
    if f.prio125 <= 0 then f.prio125 = nil; self.state, self.extUpdate = "normal", nil end
  end
  return true
end

function M.install()
  local N = require("src.zelda.tmc.Natives114")
  if not N._v125 then
    N._v125 = true
    local c0 = N.callsScriptFuse
    M.callsScriptFuse0 = c0
    N.callsScriptFuse = function(f, e)
      if e and e.kind == 7 and e.id == M.NPC_GINA then e.callsF650 = false return false end
      return c0(f, e)
    end
  end
  local Fz = require("src.zelda.tmc.Fusers")
  if not Fz._v125 then
    Fz._v125 = true
    local u0 = Fz.update
    M.fuseUpdate0 = u0
    Fz.update = function(field, e)
      local r = u0(field, e)
      if r ~= 0 and e and e.kind == 7 and e.id == M.NPC_GINA and field.setFlag then field:setFlag("local", M.KS_B15, true) end
      return r
    end
  end
  local F = require("src.zelda.tmc.Field")
  if not F._v125 then
    F._v125 = true
    local de0 = F.doorExit
    M.doorExit0 = de0
    F.doorExit = function(self, ...)
      if self.prio125 and self.prio125 > 0 then return nil end
      return de0(self, ...)
    end
  end
  local G = require("src.zelda.tmc.Grave31")
  if not G._v125 then
    G._v125 = true
    local up0 = G.update
    M.graveUpdate0 = up0
    G.update = function(f, e)
      local a0 = e.graveAction
      local r = up0(f, e)
      if a0 == 1 and e.graveAction == 3 and (e.form or 0) ~= 0 then M.priority(f, e.graveTimer or 64) end
      return r
    end
  end
  local P31 = require("src.zelda.tmc.Push31")
  if not P31._v125 then
    P31._v125 = true
    M.full0 = P31.full
    P31.full = function(p) return M.gravePush(p) end
  end
  local MM = require("src.zelda.tmc.MapMenu")
  if not MM._v125 then
    MM._v125 = true
    local ow0 = MM.isOverworld
    M.isOverworld0 = ow0
    MM.isOverworld = function(field) if M.inMaze(field) then return false end return ow0(field) end
  end
end

M.install()

return M
