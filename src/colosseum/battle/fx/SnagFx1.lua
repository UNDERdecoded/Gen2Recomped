-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SNAG / CATCH SEQUENCES' PICTURES (fx follow-up, user bug: "the snag
-- cutscene isn't working at all"). front/Snag1 (FRONT r2) builds the order
-- from code (0x80213E94 -> 0x801FBAD4 / 0x802087C0: ATTACK on the thrower,
-- SNATCH, ball LAND, 1-3 SHAKEs, MISS + POKE OUT or event 0x57 + fanfare) as
-- "snagseq" events, each a kind-4 sequence (the ball row's archive ids) - it
-- only started their camera shots, so nothing showed. Here each step's
-- sequence plays through battle/fx/SeqPlayer1: its head's motion on its
-- battler (ATTACK: Wes's throw with the Snag Machine), the ball / arm / beam
-- MODEL SCENES (type 2), particles, colour keys, sounds - and the step lasts
-- until its sequence has played out (each step is waited in the code:
-- 0x801DA94C). Snag1 keeps the order, its hide / show of the POKeMON and the
-- fanfare.

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.CAP = 12 -- seconds a step may take at most
M.SENDOUT_CAM = false -- fx r2 (Fx2 turns it on): each send-out stage starts its own sequence's shot
M.stats = { steps = 0, missing = 0, gaveUp = 0, motions = 0 }

-- the battler plays the sequence head's motion (0x801DD100); names come from BattleApp.MOTION
function M.playMotion(self, a, motion)
  local BA = require("src.colosseum.battle.BattleApp")
  if not (a and motion and motion > 0 and a.info and a.info.mot and a.info.mot[motion]) then return end
  local name
  for k, v in pairs(BA.MOTION) do if v == motion then name = k end end
  if not name then name = "m" .. motion; BA.MOTION[name] = motion end
  pcall(self.play, self, a, name)
  M.stats.motions = M.stats.motions + 1
end

-- ---- the send-out (user detail: the ball must show at the battle's start and on switches) -------------
-- FROM CODE (FORMATS "Battle sequences by event", "The battle intro's order"): the trainer's phase plays
-- the ball row's THROW (0x801FBC20) on the trainer, then each POKeMON's send-out phases (0x80208C18):
-- OPEN started and waited, then OUT. Here: THROW (when the side has a trainer) -> OPEN -> OUT, each played
-- out before the next; the POKeMON is shown from OUT on; the appear / switch event lasts until OUT ends.
local function ballRowFor(self, m)
  local D = SP.data(self.f)
  local doc = self.f and self.f.cache and require("src.colosseum.front.Front1Import").load(self.f.cache)
  local ball = (m and m.src and m.src.member and m.src.member.ball) or "monsterball"
  local open = D and D.names and D.names["wzx_" .. ball .. "_open"]
  if doc and doc.balls then
    for k = 0, 12 do local r = doc.balls[k]; if r and open and r.open == open then return r end end
    return doc.balls[0]
  end
  return { open = open, out = D and D.names and D.names["wzx_" .. ball .. "_out"] }
end
M.ballRowFor = ballRowFor

local function startStage(self, so)
  local st = so.stages[so.i]
  if not st then return end
  local s = SP.new(self, st.id, st.a, st.other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
    if st.motion then M.playMotion(self, st.a, s.def.kind) end
    if st.show then st.show.hidden = false; st.show.fade = 1 end
    pcall(function() require("src.colosseum.battle.fx.SendOut9").onStage(self, so, st, s) end) -- fx r9: HP box at OPEN, cry at OUT
    M.stats.sendOutSeqs = (M.stats.sendOutSeqs or 0) + 1
    -- fx r2: every sequence start has its shot (0x801DBCCC -> 0x801D30BC): THROW (a procedural shot at the
    -- trainer in its throw motion), OPEN (its camera animation at the POKeMON), OUT (procedural) - with the
    -- near sign on both sides (+0x76, FORMATS round 38); only the first POKeMON's send-out moves the camera
    if so.cam then
      local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
      local C = require("src.colosseum.battle.Cam36Battle")
      if CD and CD.seqs and not C.OFF then pcall(C.start, self, st.a, 1, CD.seqs[st.id], st.motion and "throw" or "idle") end
    end
  end
  so.cur, so.t0 = s, self.t
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxSnag1 then return end
  BA._fxSnag1 = true
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if not M.OFF and e and (e.t == "appear" or e.t == "switch") then
      local mons = e.t == "switch" and { e.mon } or (self.b and self.b.sides[e.side] and self.b.sides[e.side].active) or {}
      local tr = self.trainers and self.trainers[e.side]
      local stagesList = {}
      local S9 = require("src.colosseum.battle.fx.SendOut9") -- fx r9: one THROW per trainer, POKeMON one after another
      if S9.ON then stagesList = S9.build(self, mons, tr, ballRowFor); mons = {} end -- fx r9
      for _, m in ipairs(mons) do
        local a = self.actors[m]
        local row = a and ballRowFor(self, m)
        if row then
          local st = {}
          if tr and not tr.hidden and row.throw then st[#st + 1] = { id = row.throw, a = tr, other = a, motion = true } end
          if row.open then st[#st + 1] = { id = row.open, a = a } end
          if row.out then st[#st + 1] = { id = row.out, a = a, show = a } end
          if #st > 0 then a.hidden = true; stagesList[#stagesList + 1] = { stages = st, i = 1 } end
        end
      end
      if #stagesList > 0 then
        e.fxSendOut = stagesList
        stagesList[1].cam = M.SENDOUT_CAM -- fx r2
        if S9.ON then for _, so in ipairs(stagesList) do so.cam = M.SENDOUT_CAM end end -- fx r9: each sequence start has its shot
        for _, so in ipairs(stagesList) do if not so.after then startStage(self, so) end end -- fx r9: a later POKeMON waits (so.after)
        M.stats.sendOuts = (M.stats.sendOuts or 0) + 1
      end
    end
    if not M.OFF and e and e.t == "snagseq" and e.seq then
      local a = e.who == "trainer" and self.trainers and self.trainers[1] or self.actors[e.mon]
      local other = e.who == "trainer" and self.actors[e.mon] or nil -- the throw flies to the POKeMON; its own steps stay on it
      local s = a and SP.new(self, e.seq, a, other)
      if s then
        self.fx1seqs = self.fx1seqs or {}
        self.fx1seqs[#self.fx1seqs + 1] = s
        e.fx1seq = s
        pcall(function() require("src.colosseum.battle.fx.Snag9").onStep(self, e, s) end) -- fx r9: restart / hold the ball
        M.stats.steps = M.stats.steps + 1
        M.playMotion(self, a, s.def.kind)
        -- the camera: every handler's sign (+0x76) is the same on both sides (-1 only with the battle mode
        -- flag, FORMATS round 38); Snag1 placed the POKeMON's shots with the far side's mirror, which put the
        -- camera behind the ball looking at Wes - the shot again with the near sign
        if e.who ~= "trainer" then
          local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
          local C = require("src.colosseum.battle.Cam36Battle")
          if CD and CD.seqs and CD.seqs[e.seq] and not C.OFF then pcall(C.start, self, a, 1, CD.seqs[e.seq], "idle") end
        end
      else
        M.stats.missing = M.stats.missing + 1
      end
    end
    return r
  end
  function BA:eventDone(e, dt)
    if not M.OFF and e.fxSendOut then
      local all = true
      for _, so in ipairs(e.fxSendOut) do
        local st = so.stages[so.i]
        local S9 = require("src.colosseum.battle.fx.SendOut9") -- fx r9
        if st and S9.ON and so.after and so.after.stages[so.after.i] then all = false; st = nil end -- fx r9: the POKeMON before is still coming out
        if st and S9.ON and so.after and not so.cur then startStage(self, so) end -- fx r9
        if st then
          all = false
          local s = so.cur
          local over = (not s) or ((self.t - so.t0) * SP.TICK >= (S9.ON and S9.waitOf(s) or s.len)) or (self.t - so.t0) > M.CAP -- fx r9: the stage's wait = its end marker
          if over then
            if st.show then st.show.hidden = false; st.show.fade = 1 end
            so.i = so.i + 1
            if so.stages[so.i] then startStage(self, so) end
          end
        end
      end
      if not all then return false end
      e.fxSendOut = nil
      oDone(self, e, dt)
      for _, a in pairs(self.actors) do if a and a.fade then a.fade = 1 end end
      return true
    end
    if not M.OFF and e.t == "snagseq" and e.fx1seq then
      local s = e.fx1seq
      local age = self.t - s.t0
      local S9 = require("src.colosseum.battle.fx.Snag9") -- fx r9
      if age * SP.TICK < (S9.ON and S9.waitOf(s) or s.len) and age < M.CAP then return false end -- fx r9: waited to its end marker
      if S9.ON then pcall(S9.onStepDone, self, e, s) end -- fx r9
      if age >= M.CAP then M.stats.gaveUp = M.stats.gaveUp + 1 end
      if e.hideAfter and self.actors[e.mon] then self.actors[e.mon].hidden = true end
      return true
    end
    return oDone(self, e, dt)
  end
end

return M
