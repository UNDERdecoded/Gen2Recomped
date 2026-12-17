-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE INTRO'S SEND-OUT ORDER (round 38), from start.dol:
--
--   * THE INTRO (0x8020CA98) walks the battle's sides in index order
--     (0x801F7258: battle + 0x64 + i * 0x28E4, i < 2). For each side, in
--     turn: the trainer's phase, its line (0x8020CFE0: "sent out" / "Go!"
--     by the side's controller), then every POKeMON's send-out 1..4
--     (0x80208C18; phase 2 waits for the ball's OPEN sequence with a thread
--     yield, 0x800F0308) - the next side starts only when this one is out.
--   * SIDE 0 IS THE PLAYER'S: the battle setup (0x8020D1FC) fills side k from
--     the battle row's trainer entry k (+0x18 + 8k; entry 0 carries
--     controller 1, the player, on 562 of the 566 rows), and the battle's end
--     (0x8020B330) takes the foe as "trainer 0 of the side that is not side
--     0" (getter kinds 0x0B / 9 of 0x801F02AC).
--   So the player's POKeMON come out first, then the foe's. Rounds 18-37 sent
--   the foe's first. The "wants to battle" line stays first.
--
--   * THE HANDLERS' +0x76 (round 36's "far" sign) is NOT the side: the setup
--     gives every trainer record (0x80456DE8, 0x801C3FBC) the flag of the
--     battle's mode row (a 5-row, 0x14-byte table at r13 - 0x78E4, row +0x00
--     u16; index = the battle object's +0x00) - the same sign for both sides;
--     the per-side sign is the record's +0x0F (+1 / -1 by side index, swapped
--     by that flag; 0x801F72B0). Recorded here; the camera keeps round 36's
--     use (which mode a story battle is in is not traced yet).
-- RECONSTRUCTED: nothing beyond the order (the queue is the port's).
--
-- ROUND 53 CORRECTION (start.dol + Dolphin's BATTLE NOW capture): the battle's two TEAMS are separate objects,
-- not the sides of one: 0x801EF4B0 / 0x801EFA08 create kind 3 / 4 with sub-index 5 FIRST, then sub-index 4
-- (0x801F0B00 r7 -> the object's +0x04). The intro 0x8020CA98 and the setup 0x8020D1FC run once PER TEAM object
-- (0x8020D814 reads the team's sub-index; 0x801F7258(i) walks that team's trainers, i < the battle row's
-- trainers-per-team byte 0x8020E1D4); the setup gives team 4 the row's entries 0.. and every other team the
-- entries from trainers-per-team on (0x8020D2C4: offset = (sub ~= 4) * count). So team 4 = entry 0 = the player
-- (controller 1) and team 5 = the foe. WHICH team's intro runs first is the observed part: Dolphin's BATTLE NOW
-- shows "ATHLETE NOMOL sent out SHUCKLE!" and its whole send-out, then "Go! LUDICOLO!" (fx round 9's f2 capture);
-- team 5 is created before team 4 (0x801EF538..0x801EF580), the scheduler that runs the phase lists (pair table
-- 0x80375CC8) was not traced - RECONSTRUCTED from the capture, the same for story battles (same intro code).
-- Round 38's player-first reorder is therefore off (M.DISABLE); the port's queue was already foe first.
-- Battle Mode (0x80069C0C) fills team slot 0 with the player's team (controller 1) and slot 1 with the foe's, and
-- writes slot k into row entry k (0x8006A5FC..) - the same mapping, so Battle Mode and story battles agree.

local M = {}
M.DISABLE = true -- r53: the foe's team (sub-index 5) runs its intro first (see above)
M.stats = { reordered = 0 }

-- the opening queue: { wants, appear 2, sent .., appear 1, go .., command } ->
-- { wants, appear 1, go .., appear 2, sent .., command }
function M.reorder(queue)
  local a2, a1, cmd
  for i, e in ipairs(queue) do
    if e.t == "appear" and e.side == 2 and not a2 then a2 = i
    elseif e.t == "appear" and e.side == 1 and not a1 then a1 = i
    elseif e.t == "command" and not cmd then cmd = i; break end
  end
  if not (a2 and a1 and cmd and a2 < a1 and a1 < cmd) then return false end
  local foe, me = {}, {}
  for i = a2, a1 - 1 do foe[#foe + 1] = queue[i] end
  for i = a1, cmd - 1 do me[#me + 1] = queue[i] end
  local k = a2
  for _, e in ipairs(me) do queue[k] = e; k = k + 1 end
  for _, e in ipairs(foe) do queue[k] = e; k = k + 1 end
  M.stats.reordered = M.stats.reordered + 1
  return true
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._intro38 then return end
  BA._intro38 = true
  local oNew = BA.new
  BA.new = function(...)
    local self, a, b = oNew(...)
    if type(self) == "table" and type(self.queue) == "table" and not M.DISABLE then pcall(M.reorder, self.queue) end
    return self, a, b
  end
end

return M
