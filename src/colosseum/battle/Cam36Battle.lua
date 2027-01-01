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
M.HIT_FOCUS = true -- cbfx2: the damage shot hands the HP-box focus (field/UiFx1Msg.focus) to the target
M.CMD_SHOT = true -- cbfx4: an idle shot starts the frame the command phase opens (Dolphin m2..m8 cut at f297 with the HUD)
M.USED_CUT = true -- cbfx9: the "X used MOVE!" box opens on the user (the move's attack shot from the box)
M.MSG_HIDE = true -- cbfx5: the move's attack + hit shots run without the "X used MOVE!" box (Dolphin cb4h f664..f850)
-- cbfx5: SPREAD - a move with several targets (EARTHQUAKE, SURF ...) gives each target its own damage shot, and every
-- hit but the last holds the battle only to the target's damage motion row word 0 (120 ticks on MAKUHITA's row), its
-- damage sequence playing on under the next one. Dolphin m3 (EARTHQUAKE on 3 targets): the shot cuts f480 / f592 / f712
-- (112 / 120 ticks), one shared cracked-ground scene. Before: the first target alone had a shot, the battle held
-- ~4.7 s a target on a frozen view. RECONSTRUCTED: the hold length (the 0x0A 05 wait on word 0), not traced per target.
-- cbfx8: those "112 / 120 ticks" were DUMPED FRAMES (Dolphin dumps 30 a second = 2 ticks each: 224 / 240 ticks; and
-- f480 / f592 / f712 were misread cuts - re-measured f470 / f569 / f666). This rule is now only the fallback under
-- HOLD6 / HOLD8 (no damage sequence found); its 120 is the row's word 0 (code), not a Dolphin fit.
M.SPREAD = true
M.SPREAD_TICKS = 120
function M.spreadTicks(a)
  local mr = a and a.info and a.info.mot and a.info.mot[8]
  local w = mr and mr.t and mr.t[1]
  return (w and w > 0) and w or M.SPREAD_TICKS
end
-- cbfx6: HOLD6 - every hit of a spread move (the last one too) holds the battle to its DAMAGE SEQUENCE's record span
-- (the records' last keys, without the motion's words), not to the motion row's word. MEASURED, Dolphin m3 EARTHQUAKE
-- on UMBREON / MAKUHITA / SPINARAK: the shots cut f470 / f569 / f666 and the next move's box opens f770 = 96..102 ticks
-- a target, one each for three different rows, = wzx_jisin_damage's cracked-ground scene key 100 (it is gone at f768);
-- the port held word 1 (120 / 170 ticks) and the last target its full damage clip (282 ticks, ~4.4 s on a bare floor).
-- No sequence found -> the cbfx5 rule. HOLD6 = false restores cbfx5.
M.HOLD6 = true
function M.seqSpan6(s)
  if not (s and s.def and s.def.recs and s.starts) then return nil end
  local W = require("src.colosseum.battle.fx.WzxWalk")
  local e = 0
  for i, r in ipairs(s.def.recs) do local x = (s.starts[i] or 0) + W.length(r); if x > e then e = x end end
  return e > 0 and e or nil
end
-- cbfx8: HOLD8 - the hold is the damage sequence's END MARKER (its first type-1 timer: start + ticks, Fx8.waitLen),
-- not its record span. FROM CODE: the attacker's wait 0x801DA94C polls the sequence's done byte (+0x14 set, +0x15 != -1);
-- 0x801DB988 counts a running type-1 record as alive (0x801D81CC case 1 0x801D842C: elapsed +0x74 - +0x70 < +0x7C) and
-- sets +0x15 when it runs out, so the sequence lives exactly to its timer (the clock adds 2 a frame = 60 Hz ticks).
-- wzx_jisin_damage: rec 5 starts at 30, mode 0, 170 ticks (0x801DC0E4: x frame rate / 60) -> 200 ticks a target.
-- MEASURED agrees: Dolphin m3 cuts f470 / f569 / f666, box f770 = 97..104 dumped frames = 194..208 ticks (cbfx6's
-- 100 counted dumped frames as ticks). Not the Fx8 clamp to s.len (a timer record keeps the sequence alive itself).
-- No end marker -> HOLD6's record span. HOLD8 = false restores cbfx6/7.
M.HOLD8 = true
function M.holdSpan8(app, s)
  if M.HOLD8 and app and app.f and s and s.id then
    local ok, w = pcall(function() return require("src.colosseum.battle.fx.Fx8").waitLen(app.f, s) end)
    if ok and type(w) == "number" and w > 0 then M.stats.hold8 = (M.stats.hold8 or 0) + 1; return w end
  end
  return M.seqSpan6(s)
end
-- the hold of a spread hit on actor a: its damage sequence started on this event, else a flag SeqPlayer1.new reads when it starts it
function M.hold6(self, a)
  if not (M.HOLD6 and a) then return false end
  for i = #(self.fx1seqs or {}), 1, -1 do
    local s = self.fx1seqs[i]
    if s.a == a and s.def and s.def.kind == 8 and s.t0 == self.t then
      local sp = M.holdSpan8(self, s) -- cbfx8: the end marker (was seqSpan6)
      if sp then a.mark = sp / 2; s.hold8 = sp; M.stats.hold6 = (M.stats.hold6 or 0) + 1; return true end
    end
  end
  a.cbfx6hold = self.t or true -- (SeqPlayer1.new applies it to a damage sequence started within 0.5 s: the 2nd / 3rd targets' start a few frames later)
  return true
end
-- is another of the move's targets still to be hit (a damage motion queued before the next move's attack)?
function M.moreHits(self, left)
  for _, q in ipairs(self.queue or {}) do
    if q.t == "motion" then
      if q.motion == "damage" and left[q.mon] then return true end
      if q.motion == "attack" or q.motion == "special" then return false end
    end
  end
  return false
end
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
  local prevT = self.cam36prevEv; self.cam36prevEv = e.t -- cbfx4
  if M.CMD_SHOT and e.t == "command" and prevT ~= "command" and not self.xd17 and self.cam36live and not self.cam36active then -- cbfx4
    self.cam36count, self.cam36force = 0, true; M.idle(self, 0); self.cam36force = nil; M.stats.cmdShot = (M.stats.cmdShot or 0) + 1 -- cbfx4
    return
  end
  local W = require("src.colosseum.battle.Wzx33")
  -- cbfx9: the "<mon> used <move>!" box (msg 30349) opens on the user: Dolphin m3 f350 (ESPEON used EARTHQUAKE!) and
  -- f772..f810 (UMBREON used SURF!) frame the user, static, from the box on; the port kept the last hit's shot to the
  -- attack motion. MEASURED (Dolphin frames; the game's call site not traced): the move's attack shot starts at the
  -- box, and restarts at the attack motion as before (its first frames hold, so the restart does not show).
  if M.USED_CUT and not self.xd17 and e.t == "msg" and e.id == 30349 and e.vars and type(e.vars[0x28]) == "table" and e.vars[0x0F] then
    local mon = e.vars[0x0F]
    local wd = W.data(self.f)
    local r = wd and wd.moves and wd.moves[e.vars[0x28].move]
    local seq = r and r.attack and seqOf(D, r.attack[1])
    do local U = require("src.colosseum.battle.UsedBox10"); local nid = U.ON and U.SHOT and D.names and D.names[U.SEQ]; local ns = nid and seqOf(D, nid); if ns then seq = ns; M.stats.usedNoeffect = (M.stats.usedNoeffect or 0) + 1 end end -- cbfx10: FROM CODE 0x802282D8: the box shot is kind-4 event 0x9E = wzx_noeffect_attack on the user (UsedBox10), not the move's attack shot
    local a = self.actors and self.actors[mon]
    local mn11 = (seq and D.names and seq == seqOf(D, D.names["wzx_noeffect_attack"])) and "idle" or "attack" -- cbfx11: FROM CODE wzx_noeffect_attack's head word 0 = motion 0 (0x801DC620 -> 0x801DD100), so the shot (0x801D30BC) reads the user's motion-0 row
    if seq and a then M.start(self, a, sideOf(self, mon), seq, mn11); M.stats.usedCut = (M.stats.usedCut or 0) + 1 end
    return
  end
  if e.t == "motion" then
    local a = self.actors[e.mon]
    local side = sideOf(self, e.mon)
    local mv = self.move33
    local wd = W.data(self.f)
    local r = mv and wd and wd.moves and wd.moves[mv.move]
    if (e.motion == "attack" or e.motion == "special") and mv and mv.mon == e.mon then
      local seq = r and r.attack and seqOf(D, r.attack[1])
      self.cam36pend = r and r.damage and { seq = seqOf(D, r.damage[1]), mon = e.targets and e.targets[1] } or nil
      if self.cam36pend and M.SPREAD and not self.xd17 and e.targets and #e.targets > 1 then local L = {}; for _, t in ipairs(e.targets) do L[t] = true end; self.cam36pend.left = L; self.cam36pend.keep = e.keepPend end -- spread3d1 (keep: another game's battle, its later hits are not queued yet) -- cbfx5: a spread move's every target gets its hit shot
      if seq then M.start(self, a, side, seq, e.motion) else M.stats.missing = M.stats.missing + 1 end
      if M.MSG_HIDE and not self.xd17 and self.msg and not self.msg.colo48 then self.msg = nil; M.stats.msgHide = (M.stats.msgHide or 0) + 1 end -- cbfx5: the "X used MOVE!" box closes as the move's attack starts and stays closed through the hit (Dolphin cb4h: box f630..f662, none f664..f850)
    elseif e.motion == "damage" and self.cam36pend and (self.cam36pend.mon == nil or self.cam36pend.mon == e.mon or (self.cam36pend.left and self.cam36pend.left[e.mon])) then -- cbfx5: left
      local p = self.cam36pend
      self.cam36pend = nil
      if p.left then p.left[e.mon] = nil; if M.moreHits(self, p.left) or (p.keep and next(p.left)) then self.cam36pend = p; e.cbfx5spread = M.spreadTicks(a); if a then a.mark = e.cbfx5spread / 2 end; M.stats.spread = (M.stats.spread or 0) + 1 end; if not self.xd17 then e.cbfx6hold = M.hold6(self, a) end end -- cbfx6: HOLD6 (every spread hit, the last too) -- cbfx5: more targets to come: this hit holds only to the target's damage mark (Dolphin m3 EARTHQUAKE cuts f480 / f592 / f712)
      if p.seq then M.start(self, a, side, p.seq, "damage") end
      if M.HIT_FOCUS and e.mon then self.uifx1Focus = { [e.mon] = true } end -- cbfx2: the hit shot shows the target's box alone (Dolphin cb2d)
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
  if not self.cam36force and love.math.random() > (Cam.data(self.f).K[-0x5748] or 0.5) then return end -- cbfx4: the command-phase shot skips the roll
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
  pcall(function() require("src.colosseum.battle.UsedBox10").install() end) -- cbfx10: the "used" box holds for wzx_noeffect_attack, A does not skip it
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
