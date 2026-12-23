-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY r82: A SCRIPTED ROOM CHANGE ENDS THE ROOM'S SCRIPT THREADS.  -- r82
--
-- FROM CODE (start.dol USA): every room change of the field goes through 0x800FF58C (FORMATS "every room change":
-- native 125 = 0x8011388C, native 95 = 0x80113828 ...). While the floor runs (mode r13 - 0x5B48 == 2) it walks the
-- task list (r13 - 0x5B70, 0x24-byte rows, r13 - 0x5B68 of them) and, for each script task of the floor being left
-- (+0x08 set, +0x0C == 1, +0x10 == the floor's id), calls 0x800F7274(+0x20): the thread record (0x16C bytes, table at
-- r13 - 0x7D20, id at +6) gets state 4 (ended) and its stack is freed (0x800F05A0). So the moment a script asks for
-- the room change, every thread of the room stops - the caller included (its next ops never run) and the room's
-- resident loops (main / behaviour) too. The fade to black and the load follow with no room script running.
-- THE BUG (r81, Mt. Battle): the port kept the old room's threads running through the 0.5 s fade. D2_pc_1F fn 18
-- (the registration's walk to the gate) sets flag 3564 ("a challenge is on") and then native 125 to the valley; the
-- room's main loop (0xCC1) still ran during the fade, called fn 16 (flag 3535) and fn 16 cleared 3564 again - so no
-- save ever kept 3564, flag 2500 was never cleared on the way back, and the counter only said 21310 (no re-challenge).
-- Now native 125 / 95 end the room's threads at once (natives 125 / 95 only: the door / plane / world-map changes of
-- the port are not script-driven and their code path was not changed here).

local M = {}
M.ON = true
M.stats = { changes = 0, killed = 0 }

-- SAVES MADE BEFORE r82: a Mt. Battle challenge registered in the port never kept 3564, so coming back (the
-- mountain's teleport / the crater after 100 sets 2500) left 2500 set with 3564 clear - a state the game cannot reach
-- (2500 is set only right before the teleport to the counter; 3564 from the registration until fn 16 greets the return).
-- Such a state gets 3564 back, so D2_pc_1F's fn 16 greets the return and clears both. On load and at a scripted warp.
M.FLAG_BACK, M.FLAG_ON = 2500, 3564
function M.repair(flags)
  if not (M.ON and flags and flags.test and flags.set) then return false end
  if flags:test(M.FLAG_BACK) and not flags:test(M.FLAG_ON) then
    flags:set(M.FLAG_ON, 1)
    M.stats.repaired = (M.stats.repaired or 0) + 1
    return true
  end
  return false
end

-- end every live thread of the room's VM (state "done", why = "room change")
function M.kill(f, why)
  if not M.ON then return 0 end
  pcall(M.repair, f and (f.scripts and f.scripts.flags or f.flags))
  local vm = f and f.scripts and f.scripts.vm
  if not vm then return 0 end
  local n = 0
  for _, th in ipairs(vm.threads or {}) do
    if th.state ~= "done" then
      if vm.kill then vm:kill(th, why or "room change") else th.state = "done" end
      n = n + 1
    end
  end
  M.stats.changes = M.stats.changes + 1
  M.stats.killed = M.stats.killed + n
  return n
end

return M
