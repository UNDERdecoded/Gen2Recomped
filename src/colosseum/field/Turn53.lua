-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A FOLLOWING PARTNER AND THE TURN NATIVES (round 53, start.dol USA).
--
-- FROM CODE: native 165 (0x80187A60) only arms a turn: +0x22 = 1, +0x40 = the target yaw, +0x44 = the rate. The
-- turn itself runs in 0x80184A90, which the character update 0x80181850 calls for every character AFTER its mode
-- code. A character that walks re-aims the same turn on every step: the walk code 0x8018524C stores +0x22 = 1 and
-- +0x40 = the walking direction (0x80185464 / 0x80185808), so a 165 given while Rui is still walking after Wes
-- (D4_tower_2F fn 4: Wes's scripted walk, Rui catching up) is replaced on her next step and she keeps facing her
-- way; a 165 given while she stands is kept and turns her.
-- The port paused Rui's follow while a turn was armed (FieldCutscene: no follow while turnTo), so a 165 stopped
-- her mid-walk until the turn was done. Now the follow step runs first; if it moved her, the armed turn is dropped
-- (the walk re-aimed it), else the turn runs as before.
-- RECONSTRUCTED: nothing beyond that order (the follow step is Partner44's).
-- No game data here.

local M = {}
M.ON = true
M.LOOP65 = true -- story65: no follow step while the room loop does not poll native 31 (FieldCutscene.padOpen)
M.stats = { dropped = 0, kept = 0 }

function M.install()
  local C = require("src.colosseum.field.FieldCutscene")
  if C._turn53 then return end
  C._turn53 = true
  local oMove = C.moveActor
  function C:moveActor(a, dt)
    local f = self.f
    if M.ON and a and f and a == f.partner and a.turnTo and not a.move and not a.path and a.role ~= "script"
        and self.follow and self.partnerShown and self:partnerShown()
        and not (M.LOOP65 and C.N31_FOLLOW and self.padOpen and not self:padOpen()) then -- story65: the follower only steps from native 31 (0x8012EBD4 -> 0x8012DE94); a scene holding the loop (M2_enter_1F fn 9: N61 Rui, N68 180) left her running in place
      local keep = a.turnTo
      a.turnTo = nil
      local x0, z0 = a.x, a.z
      pcall(self.followPartner, self, a, dt)
      if math.abs(a.x - x0) + math.abs(a.z - z0) > 1e-4 then
        M.stats.dropped = M.stats.dropped + 1 -- the walk re-aimed the turn (0x8018524C)
        return
      end
      a.turnTo = keep
      M.stats.kept = M.stats.kept + 1
    end
    return oMove(self, a, dt)
  end
end

return M
