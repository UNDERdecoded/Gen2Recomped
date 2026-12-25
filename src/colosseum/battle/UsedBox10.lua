-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE "<mon> used <move>!" BOX (COLO-BFX-10, -- cbfx10), Colosseum only (not XD: app.xd17).
--
-- FROM CODE (start.dol USA): the battle-script command 0x802282D8 (the attack-string step; it ends by stepping the
-- script pointer r13-0x5210) does, on the user's battler handler (0x8012640C(user, 0, 0xEE)):
--   0x801DDD28(h, 0x9E, 4) / 0x801DA9E8(h, 0x9E, 4)   load + start kind-4 event 0x9E (Cam37Battle: the 0x0C rows
--                                                      at 0x803727C8: 0x9E -> archive 0x66B = wzx_noeffect_attack)
--   0x802623B4 -> 0x80106394(0x768D, 1, 1)             the box (msg 30349) opens; nothing here waits for a button
--   while 0x801DA94C(h, 0x9E, 4) do 0x800F0308 end     wait for wzx_noeffect_attack to end (no handler: the sub-script
--                                                      0x80378964 = 39 0020 3C = "pause 32 frames; return")
--   0x8026246C -> 0x80106080(0)                        the box closes; only then do the next commands run the attack.
-- So the box holds for wzx_noeffect_attack (a procedural shot of the user, flags 0x78; Cam36Battle.USED_CUT now
-- starts THAT shot at the box, not the move's attack shot), A does not shorten it, and it closes before the attack.
-- MEASURED (kit colosseum/cbfx1, Dolphin m3; 30 dumped frames a second = 2 ticks a frame): the text is whole in the
-- box's first frame; box up f339..f374 (EARTHQUAKE) and f770..f805 (SURF) = 36 frames = 72 ticks, fading 2 frames;
-- the move's attack shot cuts in at f386 / f819 = 94 / 98 ticks after the box opened.
-- FITTED: HOLD (ticks the box stays when the sequence gives no usable length) = the measured 72 (the code's pause
-- 32 frames = 64 ticks + the window's open); GAP = 24 ticks from the box closing to the attack (the script steps in
-- between are not traced). USEDBOX10=0 turns it off (the port's typed line + 1.1 s hold, A skips).
-- No game data here.

local M = {}
M.ON = os.getenv("USEDBOX10") ~= "0"
M.HOLD, M.GAP, M.MIN_SEQ = 72, 24, 16
M.SEQ = "wzx_noeffect_attack"
-- the box SHOT = wzx_noeffect_attack (FROM CODE) is OFF by default: the port's procedural shot for it (flags 0x78)
-- framed ESPEON closer than Dolphin and, on UMBREON (kind 1, a truck), lost the user from the frame (run u10b,
-- sheet cbfx1/sheets/sbs_cbfx10_usedbox.jpg), worse than cbfx9's attack-shot cut. USEDSEQ10=1 turns it on.
M.SHOT = os.getenv("USEDSEQ10") ~= "0" -- cbfx13: ON by default. cbfx12's last blocker (UMBREON airborne at its SURF box) was the spread hit order (battle/Order13); run c13a, sheets sbs_cbfx13_usedseq/eq_order.jpg. USEDSEQ10=0 = off
-- cbfx11: FROM CODE, the end test 0x801DA94C waits on is the sequence's TYPE-1 (value) record timer: 0x801D842C sets
-- seq +0x15 when +0x74 - +0x70 >= +0x7C (the body's ticks), and then 0x801DB988 returns 0 / 0x801DA94C is false.
-- wzx_noeffect_attack's only record is a type-1 timer of 72 ticks (Fx8's ends table) = Dolphin's box 72 ticks. cbfx10's
-- 3x came from s.len = the user's motion-0 row max word (ESPEON 180, UMBREON 118), not that timer. USEDLEN11=0 = cbfx10.
M.USE_SEQ_LEN = os.getenv("USEDLEN11") ~= "0" -- cbfx11 (was false)
M.stats = { boxes = 0, seqLen = nil, held = 0 }

function M.isUsed(self, e)
  return M.ON and not self.xd17 and e ~= nil and e.t == "msg" and e.id == 30349
end

-- the box's hold in ticks: wzx_noeffect_attack's length on the user (SeqPlayer1's rule: its records / the user's
-- motion row), else HOLD
function M.holdTicks(self, e)
  local n
  if M.USE_SEQ_LEN then
    pcall(function()
      local D = require("src.colosseum.battle.BattleCam36").data(self.f)
      local id = D and D.names and D.names[M.SEQ]
      local mon = e.vars and e.vars[0x0F]
      local a = self.actors and mon and self.actors[mon]
      if id and a then
        local s = require("src.colosseum.battle.fx.SeqPlayer1").new(self, id, a)
        n = s and (s.waitLen or require("src.colosseum.battle.fx.Fx8").waitLen(self.f, s)) -- cbfx11: the type-1 timer (was s.len)
      end
    end)
  end
  M.stats.seqLen = n
  if type(n) ~= "number" or n < M.MIN_SEQ then n = M.HOLD end
  return n
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._usedbox10 then return end
  BA._usedbox10 = true
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if M.isUsed(self, e) and self.msg and not e.page90 then
      self.msg.full = true -- the whole line in the box's first frame (MEASURED)
      self.msg.t = 99
      e.box10 = { hold = M.holdTicks(self, e) / 60, gap = M.GAP / 60, msg = self.msg }
      M.stats.boxes = M.stats.boxes + 1
    end
    return r
  end
  function BA:eventDone(e, dt, ...)
    local b = e and e.box10
    if not b then return oDone(self, e, dt, ...) end
    local age = (self.t or 0) - (e.t0 or 0)
    if age < b.hold then return false end -- A does not close it (the game waits for the sequence)
    if self.msg == b.msg then self.msg = nil; M.stats.held = M.stats.held + 1 end -- 0x80106080: the box closes
    return age >= b.hold + b.gap
  end
end

return M
