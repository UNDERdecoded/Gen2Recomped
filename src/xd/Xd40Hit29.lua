-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b29: XD MULTI-HIT PACING (HIT29). FROM CODE (start.dol in a Dolphin RAM image, kit xd/bfx12 tmp/r28 + r29;
-- battle-script command table 0x802F8AF8): the multi-hit script's loop starts at 0x804145CD (the target of the
-- decrement-and-loop command "29 80 41 45 cd" at 0x80414680) and each pass runs
--   04 05 06 07 08 (crit / damage / type calc)   0a (the move's ATTACK sequence, played again for every hit)
--   0b 00 (wait until that sequence's clock reaches its role-0 timing word = the hit)   0f (hit sound)
--   5d 12 (hit animation)   3b   0c 12 (HP bar: starts the drain, no wait)   0e 13 00 40 (critical line + 64, only on a crit)
--   ... 29 -> loop
-- and only after the loop: 10 13 00 50 (result line, 80), 11 00004e3a 13 00 40 ("Hit N time(s)!", 64), then
-- "0d 12" (the data HP update: waits for the battle's sequences) - the ONLY wait for the damage sequences.
-- So hit k+1 lands one attack-sequence lead (start -> role-0 word) after hit k (after its critical line, if any),
-- NOT after hit k's damage sequence has played out; the result line comes at the last hit.
-- MEASURED (Dolphin audit1 frames/auS, DOUBLESLAP x3, 30 fps): HP drops at D731 / D767 / D803 = 72 ticks apart, "It's
-- not very effective..." up at D804 (with the last drop). The port (HitDrain1's hold = the whole damage sequence)
-- spaced the hits ~220-260 ticks. Port: the lead is the port's own attack event (attack motion start -> first damage
-- motion start, i.e. the sequence's own hit timing) for this move, fallback LEAD = 72 ticks; HitDrain1.busy asks
-- M.release. XD battles only (app.xd17). XD29HIT=0: before.
local M = {}
local function env(k) local ok, v = pcall(os.getenv, k); return ok and v or nil end
M.ON = env("XD29HIT") ~= "0" -- xd40b29
M.LEAD = 72 -- xd40b29: ticks, Dolphin MEASURED (fallback when the port's attack lead is unknown)
M.MIN, M.MAX = 30, 150 -- xd40b29: sanity clamp on the port-measured lead (ticks)
M.CRIT = 30257
M.HITN = 30028
M.RESULT = { [30262] = true, [30263] = true, [30019] = true }
M.stats = { hits = 0, released = 0, lines = 0 }

-- pure: should the hold on the last hit be released for the queued event q? (st = app.mh29)
function M.decide(st, q, now)
  if not (M.ON and st and q and now) then return false end
  if q.t == "motion" and q.motion == "damage" and q.hit and q.mon == st.mon and st.n >= 1 then
    local lead = st.lead or M.LEAD
    return (now - (st.from or now)) * 60 + 1e-6 >= lead
  end
  if q.t == "msg" and st.n >= 2 and (q.id == M.HITN or M.RESULT[q.id]) then return true end
  return false
end

-- xd40b30: THE END-OF-MOVE WAIT (SEQ30). FROM CODE (r28/r29 script dumps): after the hits the only damage wait is
-- "0d 12" = the data HP update, which (as Colosseum's 0C b, HitDrain1's notes) waits for the battle's SEQUENCES
-- (waitanimation 6, 0x801DA5C4: a sequence counts as over when its type-1 timer runs out = Fx8 waitLen) - NOT for the
-- target's damage MOTION. The port held the next event until the damage motion's mark (DOUBLESLAP on METAGROSS: ~265
-- ticks after the last hit; Dolphin auS: next "used" D886 = 166 ticks after the last hit D803, 4-8 ticks after
-- "Hit N"). So in XD battles the hit hold (HitDrain1 fxHitHold) ends when the damage sequence's end marker is reached
-- (waitLen, else its length; at once when the sequence is gone). No damage sequence: the old motion wait. XD30SEQ=0: before.
M.SEQ30 = env("XD30SEQ") ~= "0" -- xd40b30
M.stats.seq30 = 0 -- xd40b30
M.stats.seq30log = "" -- xd40b30: last few releases "age/wait" in ticks
function M.seqOver(self, h) -- xd40b30
  if not (h and h.t == "motion" and h.motion == "damage" and h.mon and self.actors) then return nil end
  local a = self.actors[h.mon]
  local s = h.seq30
  if not s then
    for _, q in ipairs(self.fx1seqs or {}) do
      if q.a == a and q.xd56 == "damage" and (q.t0 or 0) >= (h.t0 or 0) - 1e-6 then s = q end
    end
    if not s then return nil end -- no damage sequence (yet): keep the motion wait
    h.seq30 = s
  end
  local alive = false
  for _, q in ipairs(self.fx1seqs or {}) do if q == s then alive = true break end end
  local w = s.waitLen or s.len or 0
  local age = (self.t - (s.t0 or self.t)) * 60
  if alive and age + 1e-6 < w then return false end
  return true, age, w
end

function M.release(self)
  if not (M.ON and self and self.xd17) then return false end
  if M.SEQ30 and self.fxHitHold and not (self.fxDrains and #self.fxDrains > 0) then -- xd40b30
    local ok, over, age, w = pcall(M.seqOver, self, self.fxHitHold)
    if ok and over then
      self.fxHitHold = nil
      M.stats.seq30 = M.stats.seq30 + 1
      M.stats.seq30log = (M.stats.seq30log .. (" %.0f/%.0f"):format(age or -1, w or -1)):sub(-120)
    end
  end
  local q = self.queue and self.queue[1]
  local r = M.decide(self.mh29, q, self.t)
  if r then
    if q.t == "motion" then M.stats.released = M.stats.released + 1 else M.stats.lines = M.stats.lines + 1 end
  end
  return r
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._xdHit29 then return end
  BA._xdHit29 = true
  local okH, HD = pcall(require, "src.colosseum.battle.fx.HitDrain1")
  if okH and HD then HD.release29 = M.release end
  local oNext = BA.next
  function BA:next(...)
    local prev = self.cur
    local r = oNext(self, ...)
    if not (M.ON and self.xd17) then return r end
    local e = self.cur
    local st = self.mh29
    if prev and prev ~= e and prev.t == "msg" and prev.id == M.CRIT and st then st.from = self.t end -- the crit line's wait over: the next attack starts
    if e and e ~= prev then
      if e.t == "motion" and (e.motion == "attack" or e.motion == "special") then
        self.mh29 = { atk0 = self.t, n = 0 }
      elseif e.t == "motion" and e.motion == "damage" and e.hit and e.mon then
        st = self.mh29
        if not st or (st.mon and st.mon ~= e.mon) then st = { n = 0 }; self.mh29 = st end
        if st.n == 0 and st.atk0 then
          local lead = (self.t - st.atk0) * 60
          if lead >= M.MIN and lead <= M.MAX then st.lead = lead end
        end
        st.mon, st.n, st.from = e.mon, st.n + 1, self.t
        M.stats.hits = M.stats.hits + 1
      end
    end
    return r
  end
end

return M
