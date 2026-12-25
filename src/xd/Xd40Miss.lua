-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: A MISSED MOVE (round xd40b14, audit item "SHADOW END forced miss"). MEASURED against Dolphin
-- (kit bfx5 frames mvShr 1270..1380): the user lunges (its attack motion), no sequence plays (no orb, no streak, no
-- move camera), then the camera CUTS to the target for "<user>'s attack missed!". The port played the move's full
-- sequences (MoveFx1 / Wzx33 / Cam36Battle all start on the "attack" motion, which BattleRules queues before the
-- accuracy check) and stayed on the attacker.
-- Here (XD battles only, app.xd17): when the attack / special motion at the head of the queue is followed - before
-- the next move's "used" line or the command - by a miss line (30014) for every target and no damage motion, the
-- move's name is cleared before that event starts (self.fx1move / self.move33: no sequence, no move shot - the
-- motion itself still plays), and at the miss line the camera cuts to the target (Xd17's damage framing).
-- RECONSTRUCTED: the game's miss path is not traced; the framing of the miss shot is the port's damage shot.

local M = {}
M.ON = true
M.TEXT_MISS = 30014
M.TEXT_USED = 30349
M.stats = { misses = 0, cuts = 0 }

local function isMove(e) return e and e.t == "motion" and (e.motion == "attack" or e.motion == "special") end

-- (pure) does the motion event e at queue[1] miss every target? -> the first missed target, or nil
function M.fullMiss(queue, e)
  if not (isMove(e) and e.targets and #e.targets > 0) then return nil end
  local want, lines, n = {}, {}, 0
  for _, d in ipairs(e.targets) do if d ~= e.mon and not want[d] then want[d] = true; n = n + 1 end end
  for i = 2, #queue do
    local q = queue[i]
    if q.t == "command" or q.t == "end" or isMove(q) then break end
    if q.t == "msg" and q.id == M.TEXT_USED then break end
    if q.t == "motion" and q.motion == "damage" and want[q.mon] then return nil end
    if q.t == "msg" and q.id == M.TEXT_MISS and q.vars and q.vars[0x0F] == e.mon then lines[#lines + 1] = q end
  end
  if n == 0 or #lines < n then return nil end
  -- the miss lines name the attacker only: the targets in order
  local k = 0
  for _, d in ipairs(e.targets) do if want[d] then k = k + 1; if lines[k] then lines[k].miss14 = d end end end
  return e.targets[1]
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext = BA.next
  BA.next = function(self, ...)
    local e = self.queue and self.queue[1]
    if M.ON and self.xd17 and e then
      if isMove(e) and not e.miss14done then
        e.miss14done = true
        local ok, d = pcall(M.fullMiss, self.queue, e)
        if ok and d then
          self.fx1move, self.move33 = nil, nil
          M.stats.misses = M.stats.misses + 1
        end
      elseif e.t == "msg" and e.miss14 then
        local X = self.xd17
        X.focus = { kind = "damage", mon = e.miss14, t = self.t }
        X.eye = nil -- Xd17.view snaps when it has no eye: a cut
        M.stats.cuts = M.stats.cuts + 1
      end
    end
    return oNext(self, ...)
  end
end

return M
