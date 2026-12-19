-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHEN THE ROOM'S TRIGGER PLANES ARE TESTED (round 65, start.dol USA).
--
-- User-visible bug: after The Under's colosseum rounds a "Room M4_cylinder_colo is not in the cache." note showed over
-- the walk-out. M4_enter_1F's trigger 3 (the plane at z -49.5 in the tunnel to the ring, .ccd object 2) has a method-1
-- WARP row to floor 63 (M4_cylinder_colo, a battle stage with no collision - the field never loads it). The walk-out
-- (fn 14) stops Wes at z -44.68 between two native-61 walks, still touching that plane, and the port's door pass ran
-- there because no walk was under way at that frame.
--
-- FROM CODE: a room's trigger planes (touched / near / pressed rows) are tested only by native 31 (0x8012EBD4), the
-- per-frame pass the room loop calls once a frame. It returns at once (no plane is tested) when
--   * the controlled character's flag word (+0x24 of character 100 / 101, slot 0x80426BD0 + 0) has 0x80000000 -
--     0x8012EC8C: 0x8018C424(0, id, 0x80000000) = 0x8018FB94 (word & bits ~= 0). Native 32 (0x8012BCA4) sets
--     0x80000008, native 33 (0x8012BBA8) clears it, native 96's animated door states do both around the clip (the
--     words saved and written back: field/DoorWalk64);
--   * or the loop does not run it at all: a scene the loop runs inline (or waits on) holds the loop, so native 31
--     is not called until the scene is over (FieldCutscene.padOpen, story60: the same rule for the pad).
-- The Under's fn 14 runs from the room loop (fn 4 waits on it), so no plane is tested during the whole walk-out;
-- nothing asks for floor 63. The same holds for M4_enter_B1's trigger 0 (floor 64, M4_bottom_colo).
-- PORT: FieldEvents.afterMove (the door / walk-in-script pass) asks M.held first; DoorWalk64 sets / clears the
-- 0x80000000 bit with 32 / 33 / 96 as the code does.
-- No game data here.

local M = {}
M.ON = true
M.BIT = 0x80000000
M.stats = { heldBit = 0, heldLoop = 0 }

-- is the trigger pass off this frame?
function M.held(ev)
  if not M.ON then return false end
  local f = ev and ev.f
  local scripts = f and f.scripts
  if not scripts then return false end
  local B = package.loaded["src.colosseum.field.Bits53"]
  if B and scripts.word53 and scripts.word53For == scripts.rowBits then
    local w = scripts.word53.p
    if w and B.band(w, M.BIT) ~= 0 then M.stats.heldBit = M.stats.heldBit + 1; return true end
  end
  local cut = scripts.cut
  if cut and cut.padOpen and not cut:padOpen() then M.stats.heldLoop = M.stats.heldLoop + 1; return true end
  return false
end

return M
