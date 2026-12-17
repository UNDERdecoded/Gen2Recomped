-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A TRAINER'S SIGHT WHILE ITS OWN TALK RUNS (round 29).
--
-- A trainer's behaviour loop (e.g. M2_cave_3F_1 fn 7) is: when its beaten
-- flag is clear and native 169 sees Wes, native 32 (an event begins), face,
-- walk up, run the trainer's talk function, native 33. The talk function
-- itself sets the beaten flag after the battle. Played in round 29 (run
-- d29b), a trainer met by talking was fought a second time: the loop's 169
-- saw Wes while the first talk's battle was ending (its flag not yet set) and
-- started the talk again. In the game the events are serialised (32 begins an
-- event only when none runs - RECONSTRUCTED: 0x80186284, native 169's code,
-- is geometry only); the port's 169 now answers 0 while a talk thread, a
-- battle, a message or the field menu is running.

local M = {}
M.N = 169
M.stats = { held = 0 }

function M.install(scripts, t)
  local old = t[M.N]
  if not old or scripts._sight29 == old then return end
  local f = scripts.f
  local new = function(vm, th, a, recv)
    local talk = scripts.talk
    local ev = f and f.events
    if (talk and talk.state ~= "done" and talk ~= th) or (f and f.battle) or (ev and (ev.box or ev.choiceBox)) then
      M.stats.held = M.stats.held + 1
      return 0
    end
    return old(vm, th, a, recv)
  end
  t[M.N] = new
  scripts._sight29 = new
end

return M
