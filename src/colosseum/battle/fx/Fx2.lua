-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 2: installs this round's pieces (called from
-- battle/fx/Fx1.install; every piece guards itself).
--   * battle/fx/Place2: the type-2 scenes placed as 0x801D91EC does (effect
--     scale by size class, world-placed / joint-constrained scenes, riders on
--     their anchor scene's joint, the battler drawn into / out of the ball,
--     type-6 hide / show).

local M = {}

--   * the send-out's shots: each stage's own sequence (SnagFx1.SENDOUT_CAM), replacing round 37's
--     open-then-out pair started at the appear event (Cam37Battle) when SnagFx1 plays the stages.

--   * a move's sequences carry the move and their kind (handler +0x2C / +0x2E: 1 attack, 2 damage) for the
--     effect scale's special cases, and the attacker plays the attack sequence head's MOTION word (1..4,
--     0x801DC620 -> 0x801DD100) - the port played its own "attack" (2) / "special" (4) for every move.
M.stats = { motions = 0, kinds = 0 }

function M.onMoveEvent(self, e)
  local s = e.fx1seq
  local mv = self.fx1move
  if s and mv then
    s.move, s.moveKind = mv.move, 1
    M.stats.kinds = M.stats.kinds + 1
    local motion = s.def and s.def.kind
    do local ok, w = pcall(require("src.colosseum.battle.fx.Fx6").motionWord, s.a, motion); if ok then motion = w end end -- fx r6: words 5..15 (Fly's up / down)
    local BA = require("src.colosseum.battle.BattleApp")
    if motion and motion >= 1 and motion <= 15 and motion ~= BA.MOTION[e.motion] and s.a and s.a.info and s.a.info.mot and s.a.info.mot[motion] then
      require("src.colosseum.battle.fx.SnagFx1").playMotion(self, s.a, motion)
      M.stats.motions = M.stats.motions + 1
    end
  end
  if e.t == "motion" and e.motion == "damage" and e.fx1handled and mv then
    local last = self.fx1seqs and self.fx1seqs[#self.fx1seqs]
    if last and last.t0 == self.t and not last.move then last.move, last.moveKind = mv.move, 2; M.stats.kinds = M.stats.kinds + 1 end
  end
end

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Place2").install() end)
  pcall(function() require("src.colosseum.battle.fx.Fx3").install(BA) end) -- fx r3: particle mirror quads, joint references, ...
  pcall(function()
    local MF = require("src.colosseum.battle.fx.MoveFx1")
    if MF._fx2 then return end
    MF._fx2 = true
    local oEv = MF.onEvent
    MF.onEvent = function(self, e)
      local r = oEv(self, e)
      if e and e.t == "motion" and not MF.OFF then
        local ok, err = pcall(M.onMoveEvent, self, e)
        if not ok then M.lastError = tostring(err) end
      end
      return r
    end
  end)
  pcall(function()
    local SN = require("src.colosseum.battle.fx.SnagFx1")
    local C36 = require("src.colosseum.battle.Cam36Battle")
    if C36._fx2 then return end
    C36._fx2 = true
    SN.SENDOUT_CAM = true
    local oEvent = C36.onEvent
    C36.onEvent = function(self, e)
      -- (Cam36's BA.next hook runs before SnagFx1 builds the stages: skip whenever SnagFx1 plays send-outs)
      if SN.SENDOUT_CAM and not SN.OFF and e and (e.t == "appear" or e.t == "switch") then return end
      return oEvent(self, e)
    end
  end)
end

return M
