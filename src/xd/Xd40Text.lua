-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- xd40b26: XD BATTLE LINES - printed whole, and the send-out line at the throw for every send-out. No game data here.
--
-- FROM CODE (start.dol in a Dolphin RAM image; kit xd/bfx12 tmp/r26):
--   * The window text slot's typing (0x801092B0, per frame): characters gone by = frames x 1 (x [r13 - 0x7AD4] while
--     A / B is held), BUT a glyph only counts against that budget when the slot's +0x44 byte is 0 (0x801098A4: +0x44 != 0
--     -> the loop takes the next character without counting) - so a slot with +0x44 set prints its whole page at once.
--   * +0x44 comes from the window's text record +4 (0x80108A0C <- 0x80116F70), set when the window opens (0x80116E98)
--     to (window argument 1 != 0); 0x80117494 (open a system window: style, text, ..) passes argument 1 = flags,
--     bit 0 = its 4th argument, bit 1 = its 5th (style 6 forces bit 1).
--   * The battle line is style 4 (window 0x53). Its openers 0x801171D0 (5th = 1), 0x80117210 and 0x80117254 are
--     called from the battle's message code only through 0x802371AC / 0x80237204 / 0x80237264 (0x80237264 = the
--     send-out line's 0x8020B700 path), and all three pass 4th = 1: EVERY battle line is printed WHOLE. Talk boxes
--     (style 3 = 0x52 through 0x801172CC, 4th = the caller's) are typed - unchanged.
-- Ported:
--   WHOLE26 (XD26WHOLE=0 off): an XD battle line (BattleApp's "msg" event) is drawn whole from its first frame
--     (msg.whole26: XdBattleHud draws all of it). The event's own timing (the old typed time + BA.HOLD) and the A rule
--     (A skips once that typed time is over) are kept - not measured here.
--   GO26 (XD26GO=0 off): Xd40Go's GO22 for the SWITCH send-outs too (the player's switch, a KO send-out, the foe
--     trainer's next POKeMON): the line queued right after the "switch" event goes up WHOLE when the send-out's first
--     stage (its THROW) starts, so the recall line / "X fainted!" no longer stay up through the throw. FROM CODE: the
--     switch path calls the same ball-row THROW 0x801FD6AC (0x8021B3C8 ..); SEEN (Dolphin, the intro b224g 684 and the
--     wild spb3 S275): the "Go!" line is up during the throw. RECONSTRUCTED: the same order in a switch (no Dolphin
--     sample of the switch's throw this round).

local M = {}
local function env(k) return os.getenv and os.getenv(k) end
M.WHOLE26 = env("XD26WHOLE") ~= "0"
M.GO26 = env("XD26GO") ~= "0"
M.stats = { whole = 0, go = 0 }

-- (pure) is this the first stage of a "switch" send-out (its THROW, else its OPEN)?
function M.firstStage(e, so, st)
  if not (e and e.t == "switch" and so and st and so.stages) then return false end
  return so.after == nil and so.stages[1] == st
end

-- the line queued after the switch event goes up whole at its first stage (Xd40Go's pre22 fields: Xd40Go's BA.next
-- adopts it when the line's own event starts; its eventDone keeps its clock running under the send-out)
function M.onStage(self, so, st)
  if not (M.GO26 and self and self.xd17 and M.firstStage(self.cur, so, st)) then return false end
  local q = self.queue and self.queue[1]
  if not (q and q.t == "msg" and not q.text90 and not q.pre22) then return false end
  local okL, txt = pcall(self.line, self, q.id, q.vars)
  if not (okL and type(txt) == "string" and txt ~= "" and not txt:find("\f", 1, true)) then return false end
  q.text90 = txt
  self.msg = { text = txt, t = 0, pre22on = true, whole26 = M.WHOLE26 or nil }
  q.pre22 = self.msg
  M.stats.go = M.stats.go + 1
  return true
end

-- xd40b27: A DOES NOT CUT A TIMED BATTLE LINE SHORT (NOSKIP27). MEASURED, Dolphin dumps (kit bfx12): auS (sim battle,
-- no input after the move) and ask27 (the same state + A tapped every 10 pad records from the move choice): "SALAMENCE
-- used SWORDS DANCE!" D26..111, "ATTACK sharply rose!" D172..223, "METAGROSS used SLUDGE BOMB!" D226..311, "A critical
-- hit!" D396..430 in BOTH - frame-identical, so the game's timed battle lines ignore A (FROM CODE r26: every battle line
-- is a style-4 window opened whole; its advance is the timer). The port let A end a line (BattleApp m.skip). Lines that
-- WAIT for A (Xd41Text e.w42: 0x6D / 0x02 / 0x03 endings, KRANE's talk box, a page's arrow) still take A. XD27NOSKIP=0:
-- before (A skips).
M.NOSKIP27 = not (os.getenv and os.getenv("XD27NOSKIP") == "0") -- xd40b27
function M.timedLine27(self) -- xd40b27 (pure on app): the line up now advances by its timer only
  if not (M.NOSKIP27 and self and self.xd17 and self.phase ~= "command") then return false end
  local e, m = self.cur, self.msg
  if not (e and e.t == "msg" and type(m) == "table") then return false end
  if e.w42 or m.talk39 or m.arrow41 then return false end
  return true
end

-- xd40b27: THE WINDOW CLOSES WITH ITS LINE (CLOSE27). MEASURED, Dolphin auS: each timed line's text is up for its own
-- hold and then the window is gone - "A critical hit!" D396..430, nothing until the command window D505; "It's not
-- very effective..." D804..847 then "Hit 3 time(s)!" D847..882 (a line straight after a line replaces it). The port kept
-- the last line on screen through whatever came next (port run t27b: "SALAMENCE was poisoned!" up 224 ticks - its event
-- ended at 93 and the status animation played under it; "is paralyzed!" 236). Now when a timed line's event ends and the
-- next event is not a line, that line's window closes. Left alone: the "used" line (Xd40Cam MSG23's own close, measured),
-- a line put up ahead of its event (Xd40Go pre22on / GO26), lines that wait for A (w42), KRANE's talk box.
-- RECONSTRUCTED (the close is not traced in start.dol). XD27CLOSE=0: before.
M.CLOSE27 = not (os.getenv and os.getenv("XD27CLOSE") == "0") -- xd40b27
function M.closeAfter27(self, prev, msgBefore) -- xd40b27 (pure on app): mark the ended line's window closed; true when marked
  if not (M.CLOSE27 and self and self.xd17) then return false end
  local m, e = self.msg, self.cur
  if not (prev and prev.t == "msg" and not prev.w42 and type(m) == "table" and m == msgBefore) then return false end
  if (e and e.t == "msg") or self.phase == "command" then return false end -- no event at all (an empty queue: port run t27c, DOUBLESLAP's "not very effective" then 430 ticks of nothing) closes it too
  if m.pre22on or m.talk39 or m.arrow41 or self.msgHide23 == m then return false end
  if e and e.t == "snagseq" then return false end -- the throw line stays over the catch / snag steps (Dolphin wc12 400 / 420: "MICHAEL threw the POKe BALL!" under the shakes)
  m.closed27 = true
  M.stats.close27 = (M.stats.close27 or 0) + 1
  return true
end
function M.hidden27(self) -- xd40b27: XdBattleHud's test
  return M.CLOSE27 and self and self.xd17 and type(self.msg) == "table" and self.msg.closed27 == true or false
end

-- xd40b28: A BATTLE LINE'S HOLD IS ITS SCRIPT'S WAIT (HOLD28). FROM CODE (start.dol in a Dolphin RAM image, kit bfx12
-- tmp/r28): the battle-script command table 0x802F8AF8 (255 handlers); 0x11 (0x8021512C, u32 id) / 0x12 (0x802150FC,
-- u16 id) / 0x14 / 0x15 (0x80215054 / 0x80215000, a u32 id table indexed by [r13-0x7860]+5) print a line through
-- 0x8020F568 -> 0x80237264 (the style-4 window) and set the line flag [r13-0x7860]+7 = 1; 0x13 hh ll (0x802150A8,
-- "waitmessage") then, with a line up, waits hhll ticks (0x801EF5A4: one frame at a time, the frame's ticks added) and
-- CLOSES the window (0x80237188, flag 0) - so every timed battle line is up for its own script wait, not a length rule.
-- The scripts (0x80414000..): a hit = "0a 0b 00 0f 5d 12 3b 0c 12 | 0e 13 00 40 | 10 13 00 50 ..." = the critical line
-- (1-byte 0x0E) waits 64, the result line (1-byte 0x10: not very / super effective) 80; the multi-hit loop's end
-- "10 13 00 50 | 11 00 00 4e 3a 13 00 40" = the result line 80, then "Hit N time(s)!" (20026) 64; the stat lines (tables
-- 0x802F8FC8 / 0x802F8FE0) 96; the status lines 96; "fainted!" 112. The "used X!" line is cmd 0x02's own timer (0x50
-- frames, 0x8020D54C: one per frame) - Xd40Cam MSG23's, untouched here.
-- MEASURED (Dolphin auS, line text up -> gone): crit 68 (64), "Hit 3 time(s)!" 70 (64), not very effective 86 (80),
-- paralyzed 100 (96), sharply rose 102 (96): the window adds 4-6 ticks (open + the last frame) -> OVER28 = 5.
-- The port held chars x 1.2 + 66 ticks (crit 83, Hit N 81, nve 98, paralyzed 124). Lines with no wait found keep
-- the old rule. XD28HOLD=0: before.
M.HOLD28 = env("XD28HOLD") ~= "0" -- xd40b28
M.OVER28 = 5 -- xd40b28: ticks, the window's own (MEASURED)
M.WAIT28 = {} -- xd40b28: XD fight line id -> its script wait (ticks); per wait the ids read from the scripts
for w, list in pairs({ -- xd40b28
  [64] = { 20024, 20025, 20026, 20034, 20044, 20050, 20056, 20057, 20061, 20065, 20097, 20098, 20103, 20104, 20106,
    20107, 20108, 20109, 20134, 20155, 20157, 20164, 20250, 20270, 20274, 20277, 20280, 20288 },
  [80] = { 20015, 20020, 20029, 20030, 20031, 20035, 20041, 20051, 20059, 20062, 20067, 20069, 20072, 20092, 20093,
    20094, 20113, 20120, 20121, 20122, 20123, 20126, 20198, 20255, 20256, 20264, 20265, 20266, 20282, 20283, 20286 },
  [96] = { 20027, 20032, 20037, 20038, 20042, 20048, 20053, 20058, 20060, 20064, 20066, 20073, 20075, 20084, 20087,
    20090, 20095, 20096, 20099, 20100, 20101, 20111, 20112, 20116, 20117, 20118, 20125, 20127, 20128, 20129, 20130,
    20131, 20132, 20133, 20135, 20136, 20138, 20141, 20143, 20144, 20145, 20146, 20147, 20148, 20150, 20151, 20156,
    20163, 20165, 20170, 20172, 20176, 20179, 20180, 20181, 20193, 20200, 20201, 20244, 20268, 20275, 20278, 20281,
    20284, 20287, 20289, 20299 },
  [112] = { 20429 },
}) do for _, id in ipairs(list) do M.WAIT28[id] = w end end
-- (20250 crit = op 0x0E, 20255 / 20256 result = op 0x10: their own commands; 20020 "doesn't affect" = the result
-- command's other line: RECONSTRUCTED)
function M.xdId28(id) -- xd40b28: a port (Colosseum-numbered) line id -> XD's
  if type(id) ~= "number" then return nil end
  if id >= 20000 and id < 21000 then return id end
  local ok, XB = pcall(require, "src.xd.XdBattle")
  return ok and XB.FIGHT_IDS and XB.FIGHT_IDS[id] or nil
end
function M.wait28(self, e) -- xd40b28 (pure on app): the line's script wait in ticks, or nil (old rule)
  if not (M.HOLD28 and self and self.xd17 and e and e.t == "msg" and not e.w42) then return nil end
  local m = self.msg
  if type(m) ~= "table" or m.talk39 or m.arrow41 or m.pre22on or self.msgHide23 == m then return nil end
  if e.id == 30349 then return nil end -- the "used" line: cmd 0x02's timer (Xd40Cam MSG23)
  local x = M.xdId28(e.id)
  return x and M.WAIT28[x] or nil
end

-- xd40b28: XD'S EVENT ORDER IN A MULTI-HIT MOVE (ORDER28). FROM CODE (the multi-hit script above): each hit = the
-- animation, the HP, the critical line (64); after the loop the result line (80), then "Hit N time(s)!" (64); the
-- faint check comes after (Gen 3's tryfaintmon at the move's end). SEEN (Dolphin auS, DOUBLESLAP): all hits, then
-- "It's not very effective..." D804..847, then "Hit 3 time(s)!" D847..882. The port (BattleRules) put the result line
-- after hit 1 and a KO's faint before "Hit N". XD battles only (b.xd7); Colosseum's order unchanged. XD28ORDER=0: before.
M.ORDER28 = env("XD28ORDER") ~= "0" -- xd40b28
M.RESULT28 = { [30262] = true, [30263] = true, [30019] = true } -- xd40b28: not very / super effective, doesn't affect
function M.order28(ev, n0) -- xd40b28 (pure): reorder ev[n0+1..]; returns the number of moves made
  if not (M.ORDER28 and type(ev) == "table") then return 0 end
  n0 = n0 or 0
  local moved = 0
  local i = n0 + 1
  while i <= #ev do
    local h = ev[i]
    if h and h.t == "msg" and h.id == 30028 then
      -- the action's start: the last "used" line before it (or n0)
      local s = n0 + 1
      for j = i - 1, n0 + 1, -1 do local q = ev[j]; if q and q.t == "msg" and q.id == 30349 then s = j + 1; break end end
      -- the result line: after the loop, right before "Hit N"
      for j = s, i - 1 do
        local q = ev[j]
        if q and q.t == "msg" and M.RESULT28[q.id] and j < i - 1 then
          table.remove(ev, j); table.insert(ev, i - 1, q); moved = moved + 1
          q.after28 = true -- after the loop: it waits for the last hit to be over (HitDrain1 lets result lines in early)
          break
        end
      end
      -- a KO's faint block (motion faint, its line, faint) goes after "Hit N"
      local blk, j = {}, s
      while j < i do
        local q = ev[j]
        if q and ((q.t == "motion" and q.motion == "faint") or (q.t == "msg" and q.id == 30465) or q.t == "faint") then
          table.remove(ev, j); blk[#blk + 1] = q; i = i - 1
        else j = j + 1 end
      end
      for k = #blk, 1, -1 do table.insert(ev, i + 1, blk[k]) end
      if #blk > 0 then moved = moved + 1 end
      i = i + #blk
    end
    i = i + 1
  end
  M.stats.order28 = (M.stats.order28 or 0) + moved
  return moved
end

function M.install()
  if M._installed then return end
  M._installed = true
  pcall(function() require("src.xd.Xd40Hit29").install() end) -- xd40b29: XD multi-hit pacing (HIT29)
  local R28 = require("src.colosseum.battle.BattleRules") -- xd40b28: ORDER28 over every other R.act wrap installed so far
  local oAct28 = R28.act
  R28.act = function(b, a, ev, say, ...)
    local n0 = type(ev) == "table" and #ev or 0
    local r1, r2, r3 = oAct28(b, a, ev, say, ...)
    if M.ORDER28 and b and b.xd7 and type(ev) == "table" then
      local ok, err = pcall(M.order28, ev, n0)
      if not ok then M.lastError = tostring(err) end
    end
    return r1, r2, r3
  end
  local S9 = require("src.colosseum.battle.fx.SendOut9")
  local oStage = S9.onStage
  function S9.onStage(self, so, st, s)
    local r = oStage and oStage(self, so, st, s)
    local ok, err = pcall(M.onStage, self, so, st)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oUpd27 = BA.update -- xd40b27: CLOSE27 when the line's event ended and nothing is queued (BA.next is not called then)
  function BA:update(dt, ...)
    local r = oUpd27(self, dt, ...)
    if self.xd17 and not self.cur and self.ev27 then
      local prev = self.ev27
      self.ev27 = nil
      pcall(M.closeAfter27, self, prev, self.msg)
    end
    return r
  end
  local oDone28 = BA.eventDone -- xd40b28: HOLD28 (the line's own script wait + the window's OVER28)
  function BA:eventDone(e, dt, ...)
    local r = oDone28(self, e, dt, ...)
    local okW, w = pcall(M.wait28, self, e)
    if not (okW and w) or e.done then return r end
    e.h28 = (e.h28 or 0) + (dt or 0)
    if e.h28 + 1e-6 >= (w + M.OVER28) / 60 then -- xd40b28 (float sum of dt)
      if not e.h28done then e.h28done = true; M.stats.hold28 = (M.stats.hold28 or 0) + 1 end
      return true
    end
    return false
  end
  local oKey = BA.keypressed -- xd40b27: NOSKIP27
  function BA:keypressed(key, ...)
    local m = self.msg
    local had = type(m) == "table" and m.skip
    local r = oKey(self, key, ...)
    if M.timedLine27(self) and self.msg == m and not had and m.skip then m.skip = nil; M.stats.noskip27 = (M.stats.noskip27 or 0) + 1 end
    return r
  end
  local oNext = BA.next
  function BA:next(...)
    local q28 = self.queue and self.queue[1] -- xd40b28: ORDER28's result line comes after the loop's last hit is over
    if q28 and q28.after28 and self.xd17 then
      local okH, HD = pcall(require, "src.colosseum.battle.fx.HitDrain1")
      if okH and HD.busy and not HD.OFF and HD.busy(self) then self.cur = nil; M.stats.wait28 = (M.stats.wait28 or 0) + 1; return end
    end
    local prev27, msg27 = self.ev27, self.msg -- xd40b27: CLOSE27 (the event that just ended, the window before)
    local r = oNext(self, ...)
    self.ev27 = self.cur -- xd40b27
    pcall(M.closeAfter27, self, prev27, msg27) -- xd40b27
    if M.WHOLE26 and self.xd17 and self.msg and type(self.msg) == "table" then
      local e = self.cur
      if (e and e.t == "msg") or self.msg.pre22on then
        if not self.msg.whole26 then M.stats.whole = M.stats.whole + 1 end
        self.msg.whole26 = true
      end
    end
    return r
  end
end

return M
