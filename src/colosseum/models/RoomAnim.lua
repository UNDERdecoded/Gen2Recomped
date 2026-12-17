-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ROOM LOADER'S OWN ANIMATION CALL (models round 4), read from start.dol. No love.* here.
--
--   * "floorReadMapPostFunc" (0x80114AE0, the map entry of the floor reader's pre / post table at
--     0x8036C2B8): every model set of scene_data is registered under id (floor | 0x1000 | k), the
--     light sets under 0x1600 | k, the camera 0x1800, the fog 0x1A00; then 0x801134E4(floor):
--   * per model set k: 0x80113D58 makes the model object (0x800E4D18 -> 0x800E51A4: a set with
--     AnimJoints gets flag 0x4, clip 0, rate 0.5 (sda2 -0x6B1C), loop mode 1 (0x800ECB74: the
--     AObjs' loop bit 0x20000000 set); MatAnimJoints flag 0x8, material clip 0, 0.5, loop), shows
--     it (0x800E4014(obj, 1)), and when it has AnimJoints plays clip 0 at 0.5 a tick (0x800ECCA8,
--     0x800EC9DC, 0x800EC990 = joint layer on), when it has MatAnimJoints material clip 0 at 0.5
--     (0x800EC35C, 0x800EC308, 0x800EC1E4 = material layer on). EVERY set loops its first clip:
--     the fans, the PC's lights, the tower's 4-clip sets, the battle stages' sets alike (the
--     battle stages are floors too: M1_out_bf is floor 202).
--   * then, in 15 floors (the switch at 0x801135C8 on the floor id, 0x800FF56C), every set with
--     AnimJoints has its material layer cut from the joints (0x800EC188(obj, 0)) and its material
--     rate set to 0.35 a tick (sda2 -0x670C): Phenac (3) and its gym / stadium / water colosseum
--     (11-14), the Pyrite guild 2 (21), Agate and its caves (36-38), the tower (114, 117, 123) and
--     the battle floors 202 (M1_out_bf), 208 (M3_out_bf), 222 (D4_tower_1F_1_bf).
--   * light sets with clips (0x800DCC2C): clip 0, 0.5 a tick (0x800DCB78 / 0x800DCAF0 / 0x800DCAB0)
--     - GRAPHICS' light-set clips.
-- Not read: the doors and other small sets loop clip 0 too by this code (their own natives take
-- them over: field/FieldProps keeps them at rest until a script or the player opens them).

local R = {}
R.JOINT_RATE = 0.5      -- clip frames per 60 Hz tick
R.MAT_RATE = 0.5
R.MAT_RATE_SLOW = 0.35
R.SLOW_MAT_FLOORS = { [3] = true, [11] = true, [12] = true, [13] = true, [14] = true, [21] = true, [36] = true,
  [37] = true, [38] = true, [114] = true, [117] = true, [123] = true, [202] = true, [208] = true, [222] = true }

-- is the room's material layer its own clock at 0.35? floorId (rec.field.rid) or the archive's
function R.slowMat(doc, archive, floorId)
  if floorId and R.SLOW_MAT_FLOORS[floorId] then return true end
  if not archive then return false end
  for id, f in pairs((type(doc) == "table" and type(doc.floors) == "table") and doc.floors or {}) do
    if type(f) == "table" and f.archive == archive and R.SLOW_MAT_FLOORS[id] then return true end
  end
  return false
end

-- material frames per second for a room
function R.matRate(slow) return (slow and R.MAT_RATE_SLOW or R.MAT_RATE) * 60 end

-- the cache's floor table for a field (Field21) or a cache
function R.doc(f)
  local ok, d = pcall(function() return require("src.colosseum.field.Field21").doc(f) end)
  return ok and d or nil
end

return R
