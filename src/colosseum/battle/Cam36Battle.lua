-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE CAMERA IN THE BATTLE (round 36): battle/BattleCam36 (the game's
-- camera code) driven by the battle's events. Installed once (Round36).
--
-- Who starts a shot (the sequence starts 0x801DBCCC -> 0x801D30BC):
--   * a move's ATTACK sequence (the move table's kind 1) at the user, its
--     DAMAGE sequence (kind 2) at the target (battle/Wzx33's pairing);
--   * a send-out: the ball's "_open" sequence (a camera animation) at the
--     POKeMON (RECONSTRUCTED: the ball sequences' order is not traced);
--   * a faint: a shot without a sequence at the fainting POKeMON
--     (RECONSTRUCTED);
--   * nothing playing: the idle camera (0x801C2D80) every 200 ticks.
-- The opening sweep (BattleApp's) stays until the first shot. Before / after
-- pictures: M.OFF = true gives round 35's fixed view.

local Cam = require("src.colosseum.battle.BattleCam36")

local M = {}
M.OFF = false
M.SEND_OUT = "_in" -- the ball sequence whose camera animation a send-out plays (RECONSTRUCTED choice)
M.stats = { started = 0, idle = 0, sendOut = 0, faint = 0, missing = 0, frames = 0, ms = 0 }

local function sideOf(self, mon)
  for k = 1, 2 do for _, m in ipairs(self.b.sides[k].active) do if m == mon then return k end end end
  return mon and mon.side or 1
end

-- the battler's handler (what 0x801D30BC reads from it)
function M.handler(self, a, side, motionName)
  if not a then return nil end
  local D = Cam.data(self.f)
  local rows = D and D.pkx and D.pkx[a.archive]
  local BA = require("src.colosseum.battle.BattleApp")
  local motion = BA.MOTION[motionName or a.motion or "idle"] or 0
  local rec = a.m and a.m.rec or {}
  local h = {
    pos = { a.x or 0, a.y or 0, a.z or 0 }, turn = math.rad(a.facing or 0),
    size = a.info and a.info.size or 0,
    box = (rec.bmin and rec.bmax) and { min = rec.bmin, max = rec.bmax } or nil,
    mon = a.mon ~= nil, far = side == 2,
    row = rows and (rows[motion] or rows[0]) or nil, motion = motion,
  }
  if not h.mon then h.count = #self.b.sides[side].active end
  h.posNow = function() return { a.x or 0, a.y or 0, a.z or 0 } end
  h.jointPos = function(j) return M.jointWorld(a, j) end
  return h
end

-- a joint's world position (the skeleton posed at the actor's frame)
function M.jointWorld(a, j)
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not (sk and j and j >= 0 and j < sk.n) then return nil end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  local w = sk.world[j + 1]
  if not w then return nil end
  local x, y, z = w[4], w[8], w[12]
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return { (a.x or 0) + c * x + s * z, (a.y or 0) + y, (a.z or 0) - s * x + c * z }
end

local function seqOf(D, archiveId)
  local s = archiveId and D.seqs and D.seqs[archiveId]
  return s
end

-- start a shot at an actor
function M.start(self, a, side, seq, motionName)
  local D = Cam.data(self.f)
  if not (D and a) or M.OFF then return end
  local h = M.handler(self, a, side, motionName)
  self.cam36 = self.cam36 or Cam.newCam(D.K)
  local ok, act = pcall(Cam.shot, D, self.cam36, h, seq)
  if ok then
    self.cam36active, self.cam36idle = act, nil
    self.cam36live = true
    M.stats.started = M.stats.started + 1
  else M.lastError = tostring(act) end
end

function M.onEvent(self, e)
  local D = Cam.data(self.f)
  if not D then return end
  local W = require("src.colosseum.battle.Wzx33")
  if e.t == "motion" then
    local a = self.actors[e.mon]
    local side = sideOf(self, e.mon)
    local mv = self.move33
    local wd = W.data(self.f)
    local r = mv and wd and wd.moves and wd.moves[mv.move]
    if (e.motion == "attack" or e.motion == "special") and mv and mv.mon == e.mon then
      local seq = r and r.attack and seqOf(D, r.attack[1])
      self.cam36pend = r and r.damage and { seq = seqOf(D, r.damage[1]), mon = e.targets and e.targets[1] } or nil
      if seq then M.start(self, a, side, seq, e.motion) else M.stats.missing = M.stats.missing + 1 end
    elseif e.motion == "damage" and self.cam36pend and (self.cam36pend.mon == nil or self.cam36pend.mon == e.mon) then
      local p = self.cam36pend
      self.cam36pend = nil
      if p.seq then M.start(self, a, side, p.seq, "damage") end
    elseif e.motion == "faint" then
      M.stats.faint = M.stats.faint + 1
      M.start(self, a, side, nil, "faint")
    end
  elseif e.t == "appear" or e.t == "switch" then
    local mons = e.t == "switch" and { e.mon } or self.b.sides[e.side].active
    local m = mons[1]
    local a = m and self.actors[m]
    if a then
      local ball = (m.src and m.src.member and m.src.member.ball) or "monsterball"
      local id = D.names and (D.names["wzx_" .. tostring(ball) .. M.SEND_OUT] or D.names["wzx_monsterball" .. M.SEND_OUT])
      local seq = seqOf(D, id)
      M.stats.sendOut = M.stats.sendOut + 1
      M.start(self, a, e.side, seq, "idle")
    end
  end
end

-- the idle camera (0x801C2D80): every 200 ticks with no shot, half the time a shot at a random battler
function M.idle(self, dt)
  self.cam36count = (self.cam36count or Cam.IDLE_TICKS) - dt * Cam.TICK
  if self.cam36count > 0 then return end
  self.cam36count = Cam.IDLE_TICKS
  local list = {}
  for k = 1, 2 do
    local t = self.trainers and self.trainers[k]
    if t and not t.hidden then list[#list + 1] = { a = t, side = k } end
    for _, m in ipairs(self.b.sides[k].active) do
      local a = self.actors[m]
      if a and not a.hidden then list[#list + 1] = { a = a, side = k } end
    end
  end
  if #list == 0 then return end
  if love.math.random() > (Cam.data(self.f).K[-0x5748] or 0.5) then return end
  local pick
  for _ = 1, 16 do
    local i = math.floor(love.math.random() * #list) + 1
    if i ~= self.cam36last or #list == 1 then pick = i; break end
  end
  pick = pick or 1
  self.cam36last = pick
  M.stats.idle = M.stats.idle + 1
  M.start(self, list[pick].a, list[pick].side, nil, nil)
end

function M.update(self, dt)
  if M.OFF then return end
  local D = Cam.data(self.f)
  if not D then return end
  local t0 = love.timer.getTime()
  -- the opening sweep plays first (BattleApp's)
  if not self.cam36live then
    if self.t > 3.2 then M.idle(self, dt) end
  else
    local act = self.cam36active
    if act then
      local ended = Cam.frame(D, self.cam36, act, dt)
      if ended and not act.seq then self.cam36active = nil end
      -- a sequence's shot ends when its motion's frames are over
      if act.seq and act.frames and (self.t - (act.t0 or self.t)) * Cam.TICK > math.max(act.frames, 60) + 30 then self.cam36active = nil end
      act.t0 = act.t0 or self.t
      if act.anim and self.cam36.anim and self.cam36.anim.done and (self.t - act.t0) > 0.5 then self.cam36active = nil end
    else
      M.idle(self, dt)
    end
    local a = act and act.h
    self.cam36:update(dt, a and a.posNow)
  end
  M.stats.frames = M.stats.frames + 1
  M.stats.ms = (love.timer.getTime() - t0) * 1000
end

-- the view: the ported camera once a shot has started
function M.view(self, vw, vh)
  local c = self.cam36
  if M.OFF or not (self.cam36live and c and c.eye and c.at) then return nil end
  local MM = require("src.colosseum.render.ModelMesh")
  local e, t = c.eye, c.at
  local view = MM.lookAt(e[1], e[2], e[3], t[1], t[2], t[3])
  return MM.mul4(MM.perspective(math.rad(c.fov or 30), vw / vh, 2, 4000), view), view
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._cam36 then return end
  BA._cam36 = true
  local oNext, oUpdate, oCamera = BA.next, BA.update, BA.camera
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e then
      local ok, err = pcall(M.onEvent, self, e)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    local ok, err = pcall(M.update, self, math.min(dt or 0, 1 / 20))
    if not ok then M.lastError = tostring(err) end
    return r
  end
  function BA:camera(vw, vh, ...)
    local ok, vp, view = pcall(M.view, self, vw, vh)
    if ok and vp then return vp, view end
    if not ok then M.lastError = tostring(vp) end
    return oCamera(self, vw, vh, ...)
  end
end

return M
