-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHO STARTS WHICH BATTLE SEQUENCE (round 37), from start.dol, on round 36's
-- camera (battle/Cam36Battle, battle/BattleCam36). Installed once (Round37).
--
--   * Kind-4 sequences ("events") are looked up by number in a 0x0C-byte
--     table (0x801DDEE4: kind > 3 -> 0x803727C8 + 0x0C * id: the wzx
--     archive, the file); 0x801DDD28 loads one onto a battler's handler,
--     0x801DA9E8 starts it, 0x801DA94C asks whether it still plays.
--   * A BALL's sequences come from the ball's row (0x80142CF4 fields 0x0D ..
--     0x16 -> the 0x30-byte rows at 0x80367AF0 by the ball kind: +0x04 in,
--     +0x08 open, +0x0C out, +0x10 down-in, +0x14 throw, +0x18 .. the snag's).
--     THE SEND-OUT (0x80208C18, phases 0..5 from the battle intro
--     0x8020CA98 and the switches): load open + out (+ the shiny sparkle),
--     start OPEN, wait for it, start OUT. Round 36 played "_in" (the recall,
--     0x80208ED0 field 0x0D) - corrected here: "_open" (a camera animation)
--     then "_out" (a procedural shot).
--   * A sequence's start (0x801DBCCC -> 0x801DD100) sets the handler's MOTION
--     to the sequence's motion field (the head's +0x00: the throw sequences
--     carry 1 = the throw motion).
--   * THE BATTLE'S END (0x8020B330): the result 2 (the player won) -> the
--     FOE TRAINER's handler loads and plays wzx_lose (its motion 10) with
--     the trainer's defeat line; result 3 (the player lost) -> wzx_win (motion
--     5) with the trainer's winning line. Round 36 had no end shot.
-- RECONSTRUCTED: the foe's own send-out order in trainer battles (the intro
-- runs the same send-out for both sides here); the motion field = the head's
-- +0x00 (consistent on the throw sequences, not traced through 0x801DC5F0).

local M = {}
M.MOTION = { WIN = 5, LOSE = 10 }
M.stats = { opens = 0, outs = 0, ends = 0, missing = 0 }

local function seqByName(D, name)
  local id = D and D.names and D.names[name]
  return id and D.seqs and D.seqs[id] or nil, id
end

function M.ballSeqs(D, ball)
  local b = tostring(ball or "monsterball")
  local open = seqByName(D, "wzx_" .. b .. "_open") or seqByName(D, "wzx_monsterball_open")
  local out = seqByName(D, "wzx_" .. b .. "_out") or seqByName(D, "wzx_monsterball_out")
  return open, out
end

function M.install()
  local C36 = require("src.colosseum.battle.Cam36Battle")
  if C36._cam37 then return end
  C36._cam37 = true
  local Cam = require("src.colosseum.battle.BattleCam36")
  local BA = require("src.colosseum.battle.BattleApp")
  BA.MOTION.win37, BA.MOTION.lose37 = M.MOTION.WIN, M.MOTION.LOSE
  local oEvent, oUpdate = C36.onEvent, C36.update
  C36.onEvent = function(self, e)
    local D = Cam.data(self.f)
    if D and (e.t == "appear" or e.t == "switch") then
      local mons = e.t == "switch" and { e.mon } or self.b.sides[e.side].active
      local m = mons[1]
      local a = m and self.actors[m]
      if a then
        local ball = (m.src and m.src.member and m.src.member.ball) or "monsterball"
        local open, out = M.ballSeqs(D, ball)
        C36.stats.sendOut = C36.stats.sendOut + 1
        M.stats.opens = M.stats.opens + 1
        C36.start(self, a, e.side, open, "idle")
        self.cam37next = out and { seq = out, a = a, side = e.side } or nil
      end
      return
    end
    if D and e.t == "end" then
      local t = self.trainers and self.trainers[2]
      if t and not t.hidden then
        local won = e.result == "won"
        local seq = seqByName(D, won and "wzx_lose" or "wzx_win")
        pcall(self.play, self, t, won and "lose37" or "win37")
        M.stats.ends = M.stats.ends + 1
        C36.start(self, t, 2, seq, won and "lose37" or "win37")
        self.cam37next = nil
      end
      return
    end
    return oEvent(self, e)
  end
  C36.update = function(self, dt)
    local r = oUpdate(self, dt)
    local n = self.cam37next
    if n and not self.cam36active and not C36.OFF then
      self.cam37next = nil
      M.stats.outs = M.stats.outs + 1
      C36.start(self, n.a, n.side, n.seq, "idle")
    end
    return r
  end
end

return M
