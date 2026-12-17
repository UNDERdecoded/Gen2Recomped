-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DRAIN CLASSES (fx round 6), from start.dol. The effect class of ABSORB / MEGA DRAIN / GIGA DRAIN /
-- LEECH LIFE is 0x80210D04, DREAM EATER's 0x80210BF8 (battle/fx/Class5's table by move number). Both are called
-- twice by the hit step (0x8020955C, the phase in r6):
--   * phase 0 (the hit): load the attacker's kind 1, the defender's kind 2 and the ATTACKER'S KIND 3; start the
--     kind 1 (waited for) and the kind 2 - the default order (battle/fx/MoveFx1 plays it);
--   * phase 1 (the HP the user drains): load the attacker's kind 3 again and START it with no wait
--     (0x802085C4(user, move, 3, 0)) - the stream flying from the target back to the user is that sequence,
--     played at the user with the target as its other battler. 0x80210D04 first asks the user's held-item /
--     ability getter (0x8012640C 0xD9 -> 0x8011BEB4 0x2D): > 0 runs 0x802221EC(0x32) instead of the sequence
--     (the drained-by-ooze branch; the port's rules have no such case, so it is not taken here).
-- Every sequence start places a camera shot (0x801DBCCC -> 0x801D30BC): the kind 3's shot at the user.
-- The port: the rules' "hp" event that raises the move user's HP during a drain-class move is phase 1.

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.CLASS = { DRAIN = 0x80210D04, DREAM = 0x80210BF8 }
M.stats = { started = 0, noSeq = 0 }

function M.isDrain(f, move)
  local c = require("src.colosseum.battle.fx.Class5").of(f, move)
  return c == M.CLASS.DRAIN or c == M.CLASS.DREAM
end

local function shot(self, user, side, id)
  local C = require("src.colosseum.battle.Cam36Battle")
  if C.OFF or not id then return end
  local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
  local seq = CD and CD.seqs and CD.seqs[id]
  if seq then pcall(C.start, self, user, side or 1, seq, "special") end
end

function M.onEvent(self, e)
  if M.OFF or require("src.colosseum.battle.fx.MoveFx1").OFF then return end
  local mv = self.fx1move
  if not mv then return end
  if e.t == "motion" and (e.motion == "attack" or e.motion == "special") and mv.mon == e.mon then
    self.fx6drain = M.isDrain(self.f, mv.move) and { move = mv.move, user = e.mon, tgt = e.targets and e.targets[1], done = false } or nil
    return
  end
  local d = self.fx6drain
  if not (d and e.t == "hp" and e.mon == d.user and not d.done) then return end
  if (e.to or 0) <= (e.from or 0) then return end
  d.done = true
  local id = require("src.colosseum.battle.fx.Class5").kind3(self, d.move)
  local user = self.actors and self.actors[d.user]
  if not (id and user) then M.stats.noSeq = M.stats.noSeq + 1; return end
  local s = SP.new(self, id, user, d.tgt and self.actors[d.tgt] or nil)
  if not s then M.stats.noSeq = M.stats.noSeq + 1; return end
  s.move, s.moveKind = d.move, 3
  self.fx1seqs = self.fx1seqs or {}
  self.fx1seqs[#self.fx1seqs + 1] = s -- no wait: the event goes on under it
  shot(self, user, d.user.side, id)
  M.stats.started = M.stats.started + 1
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxDrain6 then return end
  BA._fxDrain6 = true
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e then
      local ok, err = pcall(M.onEvent, self, e)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
end

return M
