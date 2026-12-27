-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CATCH-12 (-- xdcatch12): THE CAUGHT POKeMON's NICKNAME PROMPT IN THE BATTLE, and the Gotcha line's hold.
--
-- 1. NICK72 - FROM CODE (start.dol 0x80218EF0, called from the battle-end loop 0x802097A8 for each caught POKeMON, BEFORE
--    its 20482 "joined your party!" / 20358 "sent to the PC" line): when the battle kind (0x801F7898) is 0x0C - the wild
--    POKe SPOT battle, the port's xdWild - it sets text var 0x16 to the POKeMON and asks fight 20357 "Give a nickname to the
--    captured <name>?" with the kind-3 window (0x80117310 -> 0x80117494(3, ..), YES / NO = window 0x35); answer 0 (YES)
--    opens the name entry 0x80033360(4, 0). Any other kind (a snag in a trainer battle) has no prompt.
--    MEASURED Dolphin wc12 (kit xd/catch1, GLIGAR caught at POKe SPOT 1): the prompt with YES / NO at dumped 640, right
--    after the Gotcha line. RECONSTRUCTED: the YES path (not filmed): XD's name entry (XdName, title 15122 "<name>'s
--    nickname?" as XdRun's NICKNAMES), fading over the battle; B / NO keep the species name.
-- 2. HOLD72 - THE GOTCHA LINE's HOLD. FROM CODE 0x80219700..0x80219794: after the line nothing reads the pad (mode 5 waits
--    the caught event 0x57 = wzx_noeffect_damage, then 0x80237188 only requests the window's close); the line stays on
--    screen until the battle's next line. MEASURED: wild wc12 505 -> 639 dumped (268 ticks) to the prompt, snag bfx1 sn9
--    459 -> 588 (258 ticks) to the cut. The port went on after ~60 ticks. Now the Gotcha line is held that long from its
--    start (A does not cut it). FITTED: the length itself (its source in the battle-end process - probably the caught
--    jingle 0x36B - is not traced).
-- 3. BOXOFF72 - MEASURED wc12: the caught wild foe's HP box stays through the Gotcha line (Xd60Catch GOTBOX72) and is gone
--    from the prompt on (640 shown, 660 gone).
-- Switches: XDCATCH12_NICK=0, XDCATCH12_HOLD=0, XDCATCH12_BOXOFF=0.
--
-- XD-CATCH-13 (-- xdcatch13):
-- 4. JINGLE13 - THE CAUGHT JINGLE AND WHERE HOLD72's LENGTH COMES FROM. FROM CODE 0x80219764: after the Gotcha line
--    0x80183334 (0x36B, 0, 0xFF) starts sound 0x36B = the stream stm_me_me_snatch (cache sounds[875] -> stream 418;
--    111172 samples at 32000 Hz = 3.474 s = 208.4 ticks). MEASURED BY PATCH (kit xd/catch1, Dolphin wc13 = wc12's state
--    with that bl nopped): the prompt comes 72 ticks after the Gotcha cut instead of 268, so the battle waits for the
--    jingle's end. Now the jingle plays (XdMusic, as the game's stream) at the line's start and the hold = the stream's
--    own length in ticks + a tail (FITTED: 268 - 208 = 60 wild, 258 - 208 = 50 snag: the stream start latency and the
--    battle-end steps after the wait are not separated). XDCATCH13_JINGLE=0 = before (no jingle, the 268 / 258 holds).
-- 5. TALK13 - FROM CODE 0x80218F5C: the prompt goes through 0x80117310 = system style 3 = window 0x52 (Xd24Msg's
--    style table: the talk box), not the battle line's window 0x53. MEASURED Dolphin wc12 646 / 700: the wide talk box
--    with window 0x35's YES / NO above it at its own place. Now the prompt draws in Xd24Msg.drawTalk (no page arrow, the
--    box's 10-frame fade-in 0x24). XDCATCH13_TALK=0 = before (the battle line box).
-- 6. CAM13 - FROM CODE (Xd49Idle's notes, 0x801A59DC): camera state 2 = a sequence's code-built shot; nothing returns
--    it to the idle camera until the battle flow restarts the idle (0x801EEE80). MEASURED Dolphin wc12 505 .. 760: the
--    trainer + partner shot of the caught 0x57 stays through the Gotcha line and the prompt. The port ended the shot
--    with its sequence and fell back to its default camera. Now the caught step's shot is held until the next shot or
--    the command phase. XDCATCH13_CAM=0 = before.

local M = {}
local function env(k) return os.getenv(k) end
M.ON = true
M.NICK72 = env("XDCATCH12_NICK") ~= "0"
M.HOLD72 = env("XDCATCH12_HOLD") ~= "0"
-- xdcatch14: BOXOFF14 - MEASURED Dolphin wc12 per frame (foe box region top right, line region bottom): the Gotcha line
-- goes at 639, the prompt's box is up by 643, the foe's HP box goes at 655 = 16 frames (32 ticks) after the line, not
-- with the prompt (BOXOFF72 hid it at once). RECONSTRUCTED: timed from the prompt's start. XDCATCH14_BOXOFF=0 = at once.
M.BOXOFF14 = env("XDCATCH14_BOXOFF") ~= "0"
M.BOXOFF14_TICKS = 32
M.BOXOFF72 = env("XDCATCH12_BOXOFF") ~= "0"
M.ASK_ID = 20357
M.HOLD_WILD, M.HOLD_SNAG = 268, 258 -- ticks (MEASURED wc12 / sn9)
M.YESNO = { rows = { { 471, 202, 117, 28 }, { 471, 239, 117, 28 } } } -- window 0x35's rows (Xd49Learn.YESNO, start.dol)
M.stats = { asked = 0, yes = 0, no = 0, named = 0, holds = 0, jingles = 0, camHolds = 0, talk = 0 }
M.JINGLE13 = env("XDCATCH13_JINGLE") ~= "0" -- xdcatch13
M.TALK13 = env("XDCATCH13_TALK") ~= "0"
M.CAM13 = env("XDCATCH13_CAM") ~= "0"
M.JINGLE_ID = 0x36B -- 0x80219764
M.TAIL_WILD, M.TAIL_SNAG = 60, 50 -- ticks after the jingle (FITTED: 268 / 258 measured - 208 the stream)

-- (pure) the Gotcha line's hold in ticks (nil = not a Gotcha line); jt = the jingle's length in ticks (xdcatch13)
function M.holdTicks(e, wild, isGotcha, jt)
  if not (e and e.t == "msg" and isGotcha) then return nil end
  if jt and jt > 0 then return jt + (wild and M.TAIL_WILD or M.TAIL_SNAG) end
  return wild and M.HOLD_WILD or M.HOLD_SNAG
end

-- (pure) a stream header's length in ticks (I_SF: rate u32 at 8, samples u32 at 0x0C)
function M.streamTicks(bytes)
  if type(bytes) ~= "string" or #bytes < 0x10 or bytes:sub(1, 4) ~= "I_SF" then return nil end
  local function u32(o) local a, b, c, d = bytes:byte(o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
  local rate, n = u32(8), u32(0x0C)
  if rate < 8000 then return nil end
  return n / rate * 60
end

-- (pure) CAM13: the caught step's code-built shot is held (camera state 2) until the next shot / the command phase
function M.holdShot(self, s, act)
  local e = self and self.cur
  if act and M.ON and M.CAM13 and self.xd17 and e and e.t == "snagseq" and e.step == "caught" and e.fx1seq == s then
    act.secs = math.huge -- Xd40Cam.update ends a shot when its sequence is gone AND n > secs, or at the command phase
    act.hold13 = true
    M.stats.camHolds = M.stats.camHolds + 1
  end
  return act
end

-- start the caught jingle (once per line); returns its length in ticks or nil
local function jingle(self, e)
  if e.jt13 ~= nil then return e.jt13 or nil end
  e.jt13 = false
  local f = self.f
  local cache = f and f.cache
  if not cache then return nil end
  local XM = require("src.xd.XdMusic")
  local st = XM.streamOf(cache, M.JINGLE_ID)
  if not st then return nil end
  local okR, bytes = pcall(cache.read, cache, st.path)
  local jt = okR and M.streamTicks(bytes) or nil
  local song = XM.player and XM.player.id
  local okP, played = pcall(XM.play, cache, M.JINGLE_ID, 0xFF)
  if okP and played then
    M.stats.jingles = M.stats.jingles + 1
    if song and song ~= M.JINGLE_ID then self.song13 = song end -- RECONSTRUCTED: the battle's song back at the next command (a snag with foes left; 0x80183334 itself only ducks / starts the ME)
  end
  e.jt13 = jt or false
  M.stats.jingleTicks = jt
  return jt
end

-- (pure) put the prompt event in front of the last queued caught line (0x802097A8: prompt, then the line)
function M.insertAsk(list, m, mem)
  if type(list) ~= "table" or #list == 0 then return false end
  table.insert(list, #list, { t = "nick72", mon = m, mem = mem, xdcatch12 = true })
  return true
end

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

local function start(self, e)
  e.st72 = { stage = "ask", sel = 1, st = {}, t0 = now() }
  self.msg = { text = self:line(M.ASK_ID, { [0x16] = e.mon }), t = 0, talk39 = M.TALK13 or nil, talk13 = M.TALK13 and now() or nil, full = M.TALK13 or nil } -- xdcatch13: TALK13 (XdBattleHud's talk39 path draws the talk box; drawTalk wrapped below); MEASURED wc12 640: the whole prompt is already on the window's first fade-in frame (not typed)
  self.phase72 = e
  if M.BOXOFF72 and e.mon and M.BOXOFF14 then self.boxoff14 = { mon = e.mon, t = self.t or 0 } -- xdcatch14: BOXOFF14 (Xd60Catch's Xd26Hud.box wrap hides it BOXOFF14_TICKS later)
  elseif M.BOXOFF72 and e.mon then self.got62 = e.mon end -- MEASURED wc12: the caught foe's box (kept through the Gotcha line) is gone from the prompt (640 shown, 660 gone); Xd60Catch GOTBOX62's hide until the next command
  M.stats.asked = M.stats.asked + 1
end

local function finish(self, e)
  e.done = true
  self.phase72 = nil
  self.msg = nil
end

local function applyName(e, name)
  if type(name) ~= "string" or name == "" then return end
  if e.mon then e.mon.name = name end
  if e.mem then e.mem.name = name end
  M.stats.named = M.stats.named + 1
end

local function openName(self, e)
  local N = require("src.xd.XdName")
  local f = self.f
  local okT, txt = pcall(f.cache.loadLua, f.cache, N.TEXT)
  local mem = e.mem or e.mon or {}
  local okR, XR = pcall(require, "src.xd.XdRun")
  if okT and type(txt) == "table" and okR and XR.nickText then txt = XR.nickText(txt, mem) end
  local scr = N.new({ text = type(txt) == "table" and txt or {}, defaults = { tostring(mem.name or (e.mon and e.mon.name) or "") }, done = function(name)
    applyName(e, name)
    finish(self, e)
  end })
  pcall(scr.loadArt, scr, f.cache, nil)
  e.st72.stage, e.st72.name = "name", scr
end

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

function M.key(self, key)
  local e = self.phase72
  local s = e and e.st72
  if not s then return false end
  if s.stage == "name" then if s.name then s.name:keypressed(key) end; return true end
  local m = self.msg
  if m and not m.full then return true end
  if key == "up" or key == "w" or key == "down" or key == "s" then s.sel = 3 - s.sel; pcall(self.sound, self, self.WIN and self.WIN.CMD, "move"); return true end
  local yes = A[key] and s.sel == 1
  local no = Bk[key] or (A[key] and s.sel == 2)
  if not (yes or no) then return true end
  pcall(self.sound, self, self.WIN and self.WIN.CMD, yes and "decide" or "cancel")
  if yes then M.stats.yes = M.stats.yes + 1; local ok, err = pcall(openName, self, e); if not ok then M.lastError = tostring(err); finish(self, e) end
  else M.stats.no = M.stats.no + 1; finish(self, e) end
  return true
end

function M.touch(self, x, y)
  local e = self.phase72
  local s = e and e.st72
  if not s then return false end
  if s.stage == "name" then if s.name then s.name:touchpressed(nil, x, y) end; return true end
  local L = self._L72
  if L and self.msg and self.msg.full then
    local ox, oy, sc = require("src.xd.Xd20Menu").view(L)
    local gx, gy = (x - ox) / sc, (y - oy) / sc
    for i, r in ipairs(M.YESNO.rows) do
      if gx >= r[1] and gx <= r[1] + r[3] and gy >= r[2] and gy <= r[2] + r[4] then s.sel = i; return M.key(self, "return") end
    end
  end
  return true
end

-- drawn last, over XD's HUD (screen space)
function M.draw(self, L)
  local e = self and self.phase72
  local s = e and e.st72
  if not s then return false end
  self._L72 = L
  if s.stage == "name" and s.name then
    pcall(s.name.update, s.name, love.timer and love.timer.getDelta() or 1 / 60)
    if s.name then love.graphics.setColor(1, 1, 1, 1); pcall(s.name.draw, s.name) end
    love.graphics.setColor(1, 1, 1, 1)
    return true
  end
  local m = self.msg
  if m and not m.full then
    m.t = now() - s.t0
    if m.t * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50) >= #(m.text or "") then m.full = true end
  end
  if m and m.full then
    local okU, ui = pcall(require("src.xd.Xd7Ui").get, self.f)
    if okU and ui and ui.g then
      local ox, oy, sc = require("src.xd.Xd20Menu").view(L)
      pcall(require("src.xd.Xd20Menu").yesNo, ui, self.f, s.sel == 1, ox, oy, sc, s.st)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

function M.install()
  if M._done then return end
  M._done = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oDone = BA.eventDone
  BA.eventDone = function(self, e, dt, ...)
    if M.ON and e and e.t == "nick72" then
      if not (M.NICK72 and self.xd17) then return true end
      if not e.st72 then local ok, err = pcall(start, self, e); if not ok then M.lastError = tostring(err); return true end end
      return e.done == true
    end
    if M.ON and M.HOLD72 and self.xd17 and e and e.t == "msg" then
      local C = require("src.xd.Xd60Catch")
      local isG = C.isGotchaLine(e, require("src.colosseum.battle.Battle19").TEXT)
      local jt = nil
      if isG and M.JINGLE13 then local okJ, v = pcall(jingle, self, e); jt = okJ and v or nil end -- xdcatch13: JINGLE13 (0x80219764, the hold = its length + the tail)
      local ticks = M.holdTicks(e, self.xdWild, isG, jt)
      if ticks then
        local done = oDone(self, e, dt, ...)
        if self.msg then self.msg.skip = nil end
        if (self.t - (e.t0 or self.t)) * 60 < ticks then return false end
        if not e.held72 then e.held72 = true; M.stats.holds = M.stats.holds + 1 end
        return done or (self.msg and self.msg.full) or false
      end
    end
    return oDone(self, e, dt, ...)
  end
  local oKey = BA.keypressed
  BA.keypressed = function(self, key, ...)
    if self.phase72 and M.key(self, key) then return true end
    return oKey(self, key, ...)
  end
  local oTouch = BA.touchpressed
  BA.touchpressed = function(self, x, y, ...)
    if self.phase72 and M.touch(self, x, y) then return true end
    return oTouch(self, x, y, ...)
  end
  pcall(function()
    local L49 = require("src.xd.Xd49Learn")
    local oDraw = L49.draw
    L49.draw = function(me, L, ...) -- XdBattle's instance draw calls this last (over the HUD)
      local r = oDraw(me, L, ...)
      pcall(M.draw, me, L)
      return r
    end
  end)
  pcall(function()
    local XR = require("src.xd.XdRun")
    local oLine = XR.pcLine4
    XR.pcLine4 = function(self, m, full, ...)
      local r = oLine(self, m, full, ...)
      if r and M.ON and M.NICK72 and type(self) == "table" and self.xdWild then
        local sl = rawget(self, "snaggedList") or self.snaggedList
        M.insertAsk(rawget(self, "_xdcatch4lines"), m, type(sl) == "table" and sl[#sl] or nil)
      end
      return r
    end
  end)
  pcall(function() -- xdcatch13: TALK13 - the prompt in window 0x52 (XdBattleHud calls Xd39Krane.drawTalk for a talk39 line)
    local K = require("src.xd.Xd39Krane")
    local oTalk = K.drawTalk
    K.drawTalk = function(me, ox, oy, s, ...)
      local m = me and me.msg
      if not (M.ON and M.TALK13 and m and m.talk13 and m.text) then return oTalk(me, ox, oy, s, ...) end
      local ok, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
      if not (ok and ui) then return false end
      local X = require("src.xd.Xd24Msg")
      local lines = {}
      for l in (m.text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
      local n = m.full and #m.text or math.floor((m.t or 0) * require("src.colosseum.battle.BattleApp").TYPE_SPEED)
      local a = X.fadeIn(math.floor((now() - m.talk13) * 60)) -- window 0x52's open 0x24 (10 frames)
      local drawn = X.drawTalk(ui, { pages = { lines }, page = 1, shown = n }, ox, oy, s, { alpha = a }) -- a YES / NO wait: no page arrow
      if drawn then M.stats.talk = M.stats.talk + 1 end
      return drawn
    end
  end)
  pcall(function() -- xdcatch13: CAM13 - the caught 0x57's code-built shot stays (camera state 2) until the next shot / command
    local XC = require("src.xd.Xd40Cam")
    local oStart = XC.start
    XC.start = function(self, s, ...)
      return M.holdShot(self, s, oStart(self, s, ...))
    end
  end)
  do -- xdcatch13: JINGLE13's song back when the battle goes on to a command (RECONSTRUCTED)
    local oNext = BA.next
    BA.next = function(self, ...)
      local r = oNext(self, ...)
      local e = self.cur
      if self.song13 and e and e.t == "command" then
        local id = self.song13
        self.song13 = nil
        pcall(function() require("src.xd.XdMusic").play(self.f.cache, id) end)
        M.stats.songBack = (M.stats.songBack or 0) + 1
      end
      return r
    end
  end
end

return M
