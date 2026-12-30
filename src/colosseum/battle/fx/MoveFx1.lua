-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A MOVE'S EFFECT IN BATTLE (fx round 1): which sequences a move plays, on
-- whom and when, run by battle/fx/SeqPlayer1 over every move (Fx1Import).
--
-- FROM CODE (start.dol): a move's animation is its effect class's pair of
-- functions (the move row's effect id +0x1C -> 0x14-byte rows at 0x8035C430
-- +0x0C / +0x10, called by 0x8020955C). The default pair 0x80211040:
--   1. loads the move's kind-1 sequence on the ATTACKER and kind-2 on the
--      DEFENDER (0x80208750 -> 0x801DDD28, the move -> sequence table);
--   2. starts the attacker's and WAITS until it has played out (0x802085C4
--      with wait 1: 0x801DA94C polled every frame, then 0x801DA8C4);
--   3. then starts the defender's (wait 0: the battle goes on under it).
--   A move whose target kind (move field 5) is 1, 4 or 6 on a later hit
--   plays only the defender's (not separated in the port's events).
-- The port's events map onto that: the user's attack motion starts the
-- kind-1 sequence and its event lasts until the sequence is over; the
-- target's damage motion (the next event) starts the kind-2 sequence.
-- Self / status moves have only a kind-3 sequence: played on the user (the
-- class that starts it is not read). Effect classes with their own pair (multi-hit 0x80210B08, 0x80210EC8,
-- 0x80210E5C, 0x8020FAC0: 8 of the first 40 classes) are NOT read: they get
-- the default order. Moves without an imported sequence keep round 33/35's
-- path (battle/Wzx33 + Ps35Battle).

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.SEQGATE14 = os.getenv("CBFX14_SEQGATE") ~= "0" -- cbfx14: a motion event with a timed sequence ends at the sequence's type-1 timer (0 = old max(mark, timer))
M.stats = { attack = 0, damage = 0, missing = 0, waits = 0, ms = 0, live = 0, maxLive = 0 }

local function wzx(self) return require("src.colosseum.battle.Wzx33").data(self.f) end

-- the move's sequences: attack, damage archive ids (the move -> sequence table)
-- the move -> sequence table row of a move: its sequence key - 2000 (Fx1Import.moveKeys; SHADOW RUSH
-- 356 -> row 355). Round 33 indexed the table by the move number, so SHADOW RUSH had no sequence and no
-- camera shot (the camera stayed on whatever it showed before - Wes after a throw, Rui after the reveal).
function M.row(self, move)
  local D = SP.data(self.f)
  local k = D and D.moveKeys and D.moveKeys[move]
  if k then return k >= 2000 and k - 2000 or nil end
  return move
end

function M.forMove(self, move)
  local d, D = wzx(self), SP.data(self.f)
  local row = M.row(self, move)
  local r = row and d and d.moves and d.moves[row]
  if not (r and D and D.seqs) then return nil end
  local a = r.attack and D.seqs[r.attack[1]] and r.attack[1] or nil
  local g = r.damage and D.seqs[r.damage[1]] and r.damage[1] or nil
  -- kind 3 (the "_special" sequences of the self / status moves: Swords Dance, Recover, Rest ...):
  -- the effect class that plays it is not read; it plays on the user in the attack's place
  local third = false
  if not a and r.third and D.seqs[r.third[1]] then a, third = r.third[1], true end
  if not (a or g) then return nil end
  return { attack = a, damage = g, third = third, remapped = row ~= move }
end

local function startSeq(self, id, actor, other)
  local s = SP.new(self, id, actor, other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
  end
  return s
end

function M.onEvent(self, e)
  if M.OFF then return end
  if e.t == "msg" and e.vars and type(e.vars[0x28]) == "table" and e.vars[0x28].move then
    self.fx1move = { mon = e.vars[0x0F], move = e.vars[0x28].move }
    self.fx1pend = nil
    return
  end
  if e.t ~= "motion" then return end
  local mv = self.fx1move
  if (e.motion == "attack" or e.motion == "special") and mv and mv.mon == e.mon then
    local fx = M.forMove(self, mv.move)
    local C = require("src.colosseum.battle.Cam36Battle")
    if not fx then
      -- no sequence at all: still a shot on the attacker (0x801D30BC with no sequence: mode 4)
      M.stats.missing = M.stats.missing + 1
      local ua = self.actors[e.mon]
      if ua and not C.OFF then pcall(C.start, self, ua, e.mon.side or 1, nil, e.motion); M.stats.bareShots = (M.stats.bareShots or 0) + 1 end
      return
    end
    local tgt = e.targets and e.targets[1]
    local user = self.actors[e.mon]
    if fx.attack and user then
      e.fx1seq = startSeq(self, fx.attack, user, tgt and self.actors[tgt])
      M.stats.attack = M.stats.attack + 1
      if fx.remapped and not C.OFF then
        -- Cam36Battle looked the move up by its number (nothing for SHADOW RUSH): the shots by the row
        local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
        local seq = CD and CD.seqs and fx.attack and CD.seqs[fx.attack]
        pcall(C.start, self, user, e.mon.side or 1, seq, e.motion)
        self.cam36pend = { seq = CD and CD.seqs and fx.damage and CD.seqs[fx.damage] or nil, mon = tgt }
        M.stats.remapShots = (M.stats.remapShots or 0) + 1
      end
      if fx.third then
        -- every sequence start places a camera shot (0x801DBCCC -> 0x801D30BC); battle/Cam36Battle only
        -- knows the move table's kinds 1 / 2, so the kind-3 sequence's shot is started here
        local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
        local seq = CD and CD.seqs and CD.seqs[fx.attack]
        if seq and not C.OFF then pcall(C.start, self, user, e.mon.side or 1, seq, e.motion); M.stats.thirdShots = (M.stats.thirdShots or 0) + 1 end
      end
    end
    self.fx1pend = fx.damage and { id = fx.damage, mon = tgt, user = e.mon } or nil
    e.fx1handled = true
  elseif e.motion == "damage" and self.fx1pend then
    local p = self.fx1pend
    if (p.mon ~= nil and e.mon ~= p.mon) or (p.mon == nil and e.mon == p.user) then return end
    self.fx1pend = nil
    local a = self.actors[e.mon]
    if a then startSeq(self, p.id, a, self.actors[p.user]); M.stats.damage = M.stats.damage + 1 end
    e.fx1handled = true
  end
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxMove1 then return end
  BA._fxMove1 = true
  -- round 33's flip-books / round 35's particles stand aside for the moves this plays
  local W33 = require("src.colosseum.battle.Wzx33")
  local o33 = W33.onEvent
  function W33.onEvent(self, e)
    if not M.OFF and self.fx1move ~= nil and e.t == "motion" then
      local mv = self.fx1move
      if mv and M.forMove(self, mv.move) then return end
    end
    return o33(self, e)
  end

  -- the idle camera (0x801C2D80) runs only when no sequence's shot is on: a move's sequences keep their
  -- shot until they end (the port's idle shot cut to a random battler - often Wes - mid-move)
  local C36 = require("src.colosseum.battle.Cam36Battle")
  local oIdle = C36.idle
  function C36.idle(self, dt, ...)
    if not M.OFF and self.fx1seqs and #self.fx1seqs > 0 then
      self.cam36count = nil
      M.stats.idleHeld = (M.stats.idleHeld or 0) + 1
      return
    end
    return oIdle(self, dt, ...)
  end

  local oNext, oDone, oUpdate, oDraw3d = BA.next, BA.eventDone, BA.update, BA.draw3d
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e then
      local ok, err = pcall(M.onEvent, self, e)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end

  function BA:eventDone(e, dt)
    local done = oDone(self, e, dt)
    -- cbfx14: FROM CODE the wait (0x802085C4 -> 0x801DA94C) is on the SEQUENCE only, and a type-1 timer's end
    -- (0x801D842C, Fx8 waitLen) ends it even before the attacker's motion row word / hit mark. So a motion event with
    -- a timed sequence ends at waitLen, not at max(motion mark, waitLen). Dolphin m3 EQ: attack shot f386 -> first
    -- damage shot f470 = 168 t (wzx_jisin_attack waitLen 170); the port waited ESPEON's attack mark (211 t).
    -- (Colosseum's start.dol only; XD battles keep the old wait until checked against XD's code)
    if M.SEQGATE14 and not M.OFF and not (self.xd or self.xdBattle) and e.t == "motion" and e.motion ~= "faint" and not e.done and e.fx1seq and e.fx1seq.waitLen then -- cbfx14
      local s = e.fx1seq
      local age = self.t - s.t0
      if age * SP.TICK < s.waitLen and age < SP.MAX_TIME then M.stats.waits = M.stats.waits + 1; return false end
      M.stats.seqGate14 = (M.stats.seqGate14 or 0) + (done and 0 or 1) -- cbfx14: ended before the motion's own wait
      return true
    end
    if done and e.fx1seq and not e.done then
      -- 0x802085C4 (wait 1): the attacker's sequence plays out before the battle goes on
      local s = e.fx1seq
      if (self.t - s.t0) * SP.TICK < (s.waitLen or s.len) and (self.t - s.t0) < SP.MAX_TIME then -- fx r8: the end marker (Fx8)
        M.stats.waits = M.stats.waits + 1
        return false
      end
    end
    return done
  end

  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    local t0 = love.timer.getTime()
    if self.fx1seqs and #self.fx1seqs > 0 then
      local keep = {}
      for _, s in ipairs(self.fx1seqs) do
        local ok, alive = pcall(SP.update, self, s)
        if ok and alive then keep[#keep + 1] = s elseif not ok then M.lastError = tostring(alive) end
      end
      self.fx1seqs = keep
      M.stats.live = #keep
      if #keep > M.stats.maxLive then M.stats.maxLive = #keep end
    end
    M.stats.ms = (love.timer.getTime() - t0) * 1000
    return r
  end

  function BA:draw3d(L, ...)
    local list = self.fx1seqs or {}
    local screen, tints, stage = nil, nil, nil
    if #list > 0 then screen, tints, stage = SP.colours(list) end
    -- the battlers' model colour (type 4 kind 0, target != 0) for this frame
    for _, a in pairs(self.actors or {}) do
      if a then
        a.fxTint = tints and tints[a] or nil
        if a.fxTint and not a._fxDrawWrapped then
          a._fxDrawWrapped = true
          local od = a.draw
          a.draw = function(me, vp, ...)
            local t = me.fxTint
            -- fx r4: the colour over the drawn model (battle/fx/Tint4) - the graphics settings' material shaders
            -- ignore the draw colour round 1 used; the draw colour stays the fallback when Tint4 cannot run
            local T4 = package.loaded["src.colosseum.battle.fx.Tint4"]
            if t and T4 and not T4.OFF then
              local res = od(me, vp, ...)
              local ok, done = pcall(T4.apply, me, vp, t)
              if ok and done then return res end
              return res
            end
            if t then
              local g = love.graphics
              local r, gg, b, al = g.getColor()
              g.setColor(r * t[1] / 128, gg * t[2] / 128, b * t[3] / 128, al)
            end
            return od(me, vp, ...)
          end
        end
      end
    end
    -- the stage's colour (target 1): the stage draws under the colour set here; actors set their own
    if stage then love.graphics.setColor(stage[1] / 128, stage[2] / 128, stage[3] / 128, 1) end
    -- the sequences' scene models (type 2) draw in the battle's own 3D pass: lent to the trainers' list
    -- for the draw only (no other code steps or reads them)
    local lent = {}
    if #list > 0 and self.trainers then
      for i, ma in ipairs(SP.liveModels(list)) do local k = "fx1model" .. i; self.trainers[k] = ma; lent[#lent + 1] = k end
    end
    local r = oDraw3d(self, L, ...)
    for _, k in ipairs(lent) do self.trainers[k] = nil end
    if stage then love.graphics.setColor(1, 1, 1, 1) end
    local td = love.timer.getTime()
    if #list > 0 then
      local ui = require("src.colosseum.field.GameUi").get(self.f) or (self.xd17 and self.xd17.ui) -- xd17: XD has no Colosseum UI document (screen units)
      local g = love.graphics
      if ui and self.vp then
        g.push("all")
        for _, s in ipairs(list) do
          local ok, err = pcall(SP.draw, self, s, L, ui)
          if not ok then M.lastError = tostring(err) end
        end
        g.pop()
        do local C4 = package.loaded["src.colosseum.battle.fx.Cmd4"]; if C4 and C4.drawOverlaysPass then C4.drawOverlaysPass(self, L, list) end end -- fx r8: kind-11 camera-front models in every pass
      end
      -- the screen filter (type 4 kind 0, target 0) over the battle view
      if screen and (screen[4] or 0) > 0 then
        g.push("all")
        g.setBlendMode("alpha")
        g.setColor(screen[1] / 255, screen[2] / 255, screen[3] / 255, screen[4] / 255)
        g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
        g.pop()
      end
    end
    M.stats.drawMs = (love.timer.getTime() - td) * 1000
    if M.stats.drawMs > (M.stats.maxDrawMs or 0) then M.stats.maxDrawMs = M.stats.drawMs end
    if M.stats.ms > (M.stats.maxMs or 0) then M.stats.maxMs = M.stats.ms end
    return r
  end
end

return M
