-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b22: XD's TRAINER-BATTLE SEND-OUT: the THROW's shot, the "sent out / Go!" line and the HP boxes. No game data here.
--
-- FROM CODE (start.dol, Dolphin RAM image; kit xd/bfx12 tmp/r22): the intro 0x8020B000.. runs, per side:
--   0x801FD6AC(trainer, mon, 0) prepares the ball row's THROW (+0x14 -> 0x801D0298), then in the side loop (0x8020B3BC):
--   0x801FD6AC(.., 1) = 0x801D2358 (the running event) + 0x801D06E8(seq, 1) - the sequence started WITH THE SHOT BYTE
--   (0x801D0F98 -> 0x801A6EA8, Xd40Cam OUT16's trace); wzx_throw_monster (head 0x440) has no camera DAT, so the throw
--   gets XD's code-built battle shot on the trainer (Xd40Cam.start, motion row 1 = the head kind). The port kept
--   wzx_trainer_enter_b's far wide shot through the foe's throw.
--   Right after phase 1 the line is set up and SHOWN (0x8020B4C0..0x8020B518: text vars 0x22 / 0x23 / 0x25, then
--   0x8020B700(.., r9 = 1) -> 0x80237264 = "SPY NAPS sent out ...!" 0x4F5x / "Go! ...!"), then 0x801FD6AC(.., 2) waits
--   for the THROW and 0x802067C0 phases 1 / 2 run OPEN / OUT: the line is up from the throw through OPEN and OUT. The port
--   typed it after the whole send-out, so the PREVIOUS line stayed up during the player's throw and OPEN.
-- MEASURED (Dolphin bfx1 frames/b224g, battle 224, 30 fps dumps): 536 the foe's throw shot (medium side shot of NAPS) with
--   "SPY NAPS sent out TEDDIURSA!"; TEDDIURSA's box comes with the cut to OUT (584; none in OPEN 560..582); 684 the player's
--   throw shot with "Go! EEVEE!" and NO box (TEDDIURSA's gone); EEVEE's box from its OUT (736) to 806; 810 box and line go
--   together; no box through "What is that?" (818..900) until the command menu (960).
-- Ported (XD trainer battles only, the intro = first appear .. first command):
--   THROW22 (XD22THROW=0 off): the THROW stage starts Xd40Cam's code-built shot on the trainer (its own side: Xd40Cam.start).
--   GO22 (XD22GO=0 off): the line queued right after an "appear" is put up when the appear (its THROW) starts and the
--     line's own event continues that box (typed already; it then holds BA.HOLD as before).
--   HUD22 (XD22HUD=0 off): only the box of the POKeMON whose OUT has started shows, until its line ends; none after
--     that until the command. RECONSTRUCTED: that rule in battles other than 224 (one Dolphin sample).

local M = {}
local function env(k) return os.getenv and os.getenv(k) end
M.THROW22 = env("XD22THROW") ~= "0"
M.GO22 = env("XD22GO") ~= "0"
M.HUD22 = env("XD22HUD") ~= "0"
M.stats = { throws = 0, lines = 0, outs = 0, hidden = 0 }

-- (pure) a trainer-battle intro?
function M.intro(app)
  return app ~= nil and app.xd17 ~= nil and app.xd17 ~= false and not app.xdWild and app.trainers ~= nil and not app.go22done
end

-- (pure) is st the THROW stage of a send-out (SendOut9.build: { id = row.throw, a = tr, motion = true })
function M.isThrowStage(st)
  return st ~= nil and st.motion == true and not st.open9 and not st.out9 and not st.show
end

-- (pure) should the HUD hide m's box now?
function M.hideBox(app, m)
  if not (M.HUD22 and M.intro(app) and app.go22) then return false end
  return app.go22show ~= m
end

function M.onStage(self, so, st, s)
  if not (self and self.xd17) then return end
  if M.THROW22 and s and M.isThrowStage(st) and not self.xdWild then
    local lm = love and love.math
    local rs = lm and lm.getRandomState and lm.getRandomState() -- the shot's rolls keep the shared random stream (Xd40Cam.startOut)
    local ok, act = pcall(function() return require("src.xd.Xd40Cam").start(self, s, "throw") end)
    if rs then lm.setRandomState(rs) end
    if ok and act then M.stats.throws = M.stats.throws + 1; M.stats.lastThrow = act.kind .. "/" .. string.format("0x%X", act.mode or 0) elseif not ok then M.lastError = tostring(act) end
  end
  if st and st.out9 and M.intro(self) then self.go22show = st.out9; M.stats.outs = M.stats.outs + 1 end
end

function M.install()
  if M._installed then return end
  M._installed = true
  local S9 = require("src.colosseum.battle.fx.SendOut9")
  local oStage = S9.onStage
  function S9.onStage(self, so, st, s)
    local r = oStage and oStage(self, so, st, s)
    pcall(M.onStage, self, so, st, s)
    return r
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and self.xd17 then
      if e.t == "command" then self.go22done = true; self.go22show = nil end
      if e.t == "appear" then M.stats.appears = (M.stats.appears or 0) + 1; M.stats.lastNext = tostring(self.queue and self.queue[1] and self.queue[1].t) .. "/" .. tostring(M.intro(self)) .. "/" .. tostring(self.trainers ~= nil) .. "/" .. tostring(self.go22done) end
      if e.t == "appear" and M.intro(self) then
        self.go22 = true
        self.go22show = nil -- the side before: its box goes with this throw (b224g 684)
        local q = self.queue and self.queue[1]
        if M.GO22 and q and q.t == "msg" and not q.text90 and not q.pre22 then
          local okL, txt = pcall(self.line, self, q.id, q.vars)
          if okL and type(txt) == "string" and txt ~= "" and not txt:find("\f", 1, true) then
            q.text90 = txt
            self.msg = { text = txt, t = 0, pre22on = true }
            q.pre22 = self.msg
            M.stats.lines = M.stats.lines + 1
          end
        end
      elseif e.t == "msg" and e.pre22 then
        self.msg = e.pre22 -- the box put up at the throw goes on (typed, held from here)
        self.msg.hold = 0
        self.msg.pre22on = nil
      end
    end
    return r
  end
  function BA:eventDone(e, dt)
    if e and e.t ~= "msg" and self.xd17 and self.msg and self.msg.pre22on then -- the line types on under the THROW / OPEN / OUT (BA.eventDone types only a msg event's box)
      local m = self.msg
      m.t = (m.t or 0) + (dt or 0)
      if math.floor(m.t * (BA.TYPE_SPEED or 50)) >= #(m.text or "") then m.full = true end
    end
    local r = oDone(self, e, dt)
    if r and e and e.pre22 and self.xd17 then self.go22show = nil end -- the line and the box go together (b224g 810)
    return r
  end
  local okH, X50 = pcall(require, "src.xd.Xd50Hud")
  if okH and type(X50) == "table" and X50.only then
    local oOnly = X50.only
    X50.only = function(me, side, m, ...)
      local v = oOnly(me, side, m, ...)
      if v and M.hideBox(me, m) then M.stats.hidden = M.stats.hidden + 1; return false end
      return v
    end
  end
end

return M
