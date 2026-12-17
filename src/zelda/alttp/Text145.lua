-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 145: THE TEXT BOX PRINTS AS THE GBA DOES -- the letters per frame by
-- the file's MESSAGE SPEED, the scroll animation, and the speed-up key.
--
-- Traced (the message routines run in a scratch Thumb interpreter on the
-- cartridge, frame by frame, at each speed):
--   * The file's OPTIONS (CHOOSE A FILE, the d-pad sign beside a used file)
--     keep MESSAGE SPEED at its record's +0x24 (0 SLOW, 1 NORMAL, 2 FAST; a
--     fresh file NORMAL) and ADJUST BRIGHTNESS at +0x25; picking the file
--     loads them to IWRAM +6 / +7 (0x080681D0).
--   * The message init 0x08127334 copies the defaults (the literal
--     0x0812733C: delay +0x1ACD, the scroll step +0x1AE4, ...) and then, by
--     IWRAM +6: SLOW -> delay `movs r0, #n` 0x08127382; NORMAL -> delay 1;
--     FAST -> the scroll step 2. The reload +0x1ACE = the delay.
--   * The print state (0x08127C5C) dispatches a byte at a time: a command
--     (table 0x08180B5C) does its work and ends the frame; a letter goes to
--     0x08127D40, which by the delay (0x08180BC0: 0 -> draw and go on, 1 ->
--     draw and end the frame, 2+ -> count down and end the frame); a drawn
--     letter reloads the delay. So: SLOW = a letter every 4 frames, NORMAL =
--     a letter a frame, FAST = a line a frame (every command still ends a
--     frame: the line commands, so one line per frame).
--   * 0x08127D40 also takes the speed-up key (+0x547 & `movs r0, #0x40`
--     0x08127D4A: the SNES Y = the GBA R): SLOW with a delay over 1 -> delay
--     and reload 1 (NORMAL for the rest of the message); else both 0.
--   * The speed command 0x7A (0x08128FBC): 0xFF (`cmp r1, #0xff` 0x08128FE0)
--     restores the delay saved at the last speed command; else the delay is
--     the argument, then SLOW makes 1..`cmp #n`+1 (0x08129010) the SLOW
--     delay (`movs r0, #n` 0x08129014) and FAST makes any non-0 delay `movs
--     r0, #n` 0x0812901C; the reload follows.
--   * The scroll command 0x73 (0x08128B4C) moves the lines up (scroll step +
--     1) pixels a frame until a 16-pixel line (`movs r2, #0xf` 0x08128C6A)
--     is done, then reads on: 8 frames at NORMAL / SLOW, 6 at FAST.
--   * The same copy sets the wait countdown +0x1AE3 (Text143's) to 16 for
--     every message: a message's first wait takes a key only after 16 frames
--     (round 143 had it carried from the last message).
--   * The box opens over two frames (states 0 / 1 / 2: the window, the
--     border) before the first letter.
-- Found: the port's box printed the whole page at once (Text.lua speed 0)
-- and moved the lines up at once.
-- OURS: the choice cursor messages (Text.lua r22) still print at once; the
-- print loop's column bounds (+0x1AD6, Japanese / wide pages) are not kept.

local bit = require("bit")
local band = bit.band

local M = { NAME = "text145" }

M.SITES = {
  init = 0x08127334, initLit = 0x0812733C, optCmp = 0x0812735A, slow = 0x08127382,
  letter = 0x08127D40, keyMask = 0x08127D4A, keyCmp = 0x08127D62, delayTable = 0x08180BC0,
  speedCmd = 0x08128FBC, restoreCmp = 0x08128FE0, slowRange = 0x08129010, slowSet = 0x08129014, fastSet = 0x0812901C,
  scrollMask = 0x08128C6A, cmdTable = 0x08180B5C,
}
M.IW_SPEED, M.IW_BRIGHT = 0x03000006, 0x03000007
M.REC_SPEED, M.REC_BRIGHT = 0x24, 0x25

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = true
  -- the defaults (the init's literal: a 32-byte block for +0x1AC8)
  local base = lit(rom, S.initLit)
  ok = ok and base ~= nil and base >= 0x08000000 and base < 0x08000000 + #rom.data
  if ok then
    t.delay0 = rom:u8(off(base) + 5)       -- +0x1ACD
    t.step0 = rom:u8(off(base) + 0x1C)     -- +0x1AE4
    t.cd0 = rom:u8(off(base) + 0x1B)       -- +0x1AE3: the wait countdown (Text143's), set again at every message
  end
  t.slow = imm8(rom, S.slow, 0xFF00, 0x2000)
  ok = ok and imm8(rom, S.optCmp, 0xFF00, 0x2900) == 1   -- cmp r1, #1 (the option switch)
  t.keyMask = imm8(rom, S.keyMask, 0xFF00, 0x2000)
  t.keyCmp = imm8(rom, S.keyCmp, 0xFF00, 0x2800)
  -- the letter step's delay table: 0 -> go on, 1 -> one letter, 2+ -> count down
  local d0, d1, d2 = rom:u32(off(S.delayTable)), rom:u32(off(S.delayTable) + 4), rom:u32(off(S.delayTable) + 8)
  ok = ok and d0 % 2 == 1 and d1 % 2 == 1 and d2 % 2 == 1 and d0 ~= d1 and d1 ~= d2
  ok = ok and rom:u32(off(S.cmdTable) + (0x7A - 0x67) * 4) == S.speedCmd + 1
  t.restore = imm8(rom, S.restoreCmp, 0xFF00, 0x2900)
  t.slowRange = imm8(rom, S.slowRange, 0xFF00, 0x2800)
  t.slowSet = imm8(rom, S.slowSet, 0xFF00, 0x2000)
  t.fastSet = imm8(rom, S.fastSet, 0xFF00, 0x2000)
  local mask = imm8(rom, S.scrollMask, 0xFF00, 0x2200)
  ok = ok and t.delay0 and t.step0 and t.slow and t.keyMask and t.keyCmp and t.restore and t.slowRange
    and t.slowSet and t.fastSet and mask and t.slow > 1 and t.step0 >= 1
  if ok then t.line = mask + 1 end
  if check then check(ok == true, "text145: the message speeds, the speed-up key, the speed command and the scroll (literal / immediates / tables checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the file's MESSAGE SPEED (0 / 1 / 2): the cartridge's IWRAM +6 taken at the front end's hand-over, else the
-- file's record (+0x24, kept with the save by FrontLive144), else NORMAL (a fresh file's)
function M.speedOf(game)
  local v = game.msgSpeed145
  if v == nil then
    local rec = game.front144Rec or (type(game.opts) == "table" and type(game.opts.save) == "table" and game.opts.save.front144Rec)
    if type(rec) == "table" then v = rec[M.REC_SPEED + 1] end
  end
  if type(v) ~= "number" or v < 0 or v > 2 then v = 1 end
  return v
end

-- the delay / reload and the scroll step a message opens with (0x08127334)
function M.openState(t, speed)
  local d, step = t.delay0, t.step0
  if speed == 0 then d = t.slow elseif speed == 1 then d = 1 else step = speed end
  return d, step + 1
end

-- the speed command's delay (0x08128FBC)
function M.speedCmd(t, speed, arg, saved)
  if arg == t.restore then return saved end
  local d = arg
  if speed == 0 and d >= 1 and d - 1 <= t.slowRange then d = t.slowSet
  elseif speed == 2 and d ~= 0 then d = t.fastSet end
  return d
end

local function snd(game, which, tk)
  local T143 = require("src.zelda.alttp.Text143")
  local t3 = T143.T(game)
  if not t3 then return end
  if which == "letter" then
    if t3.letter then T143.snd(game, t3.letter, "textLetter") end
  else
    T143.snd(game, ((tk.arg or 0) == 0) and t3.snd0 or t3.snd1, "textSound")
  end
end

-- one print frame; returns true when it handled the frame
function M.step(box, game, t, keyY)
  local CMD = require("src.zelda.alttp.Text").CMD
  if not box.s145 then
    local sp = M.speedOf(game)
    local d, step = M.openState(t, sp)
    box.s145 = { speed = sp, dly = d, rel = d, saved = d, step = step, open = 2, toks = box.toks }
    if t.cd0 then game.text143cd = t.cd0 end   -- the init's copy sets the wait countdown for each message
  end
  local s = box.s145
  if box.toks ~= s.toks then return false end   -- a choice cursor message (printed at once, OURS)
  if s.open > 0 then s.open = s.open - 1 return true end
  -- the scroll animation
  if box.scroll145 then
    box.scroll145 = box.scroll145 + s.step
    if box.scroll145 >= t.line then
      box.scroll145 = nil
      box.pendingNl = false
      box:scroll()
      box.i = box.i + 1
    end
    box.version = box.version + 1
    return true
  end
  local tick = false
  for _ = 1, 600 do
    local tok = box.toks[box.i]
    if not tok then
      box.closing, box.waitKey = true, true
      break
    end
    if tok.k == "ch" or tok.code == CMD.name then
      -- the letter step (0x08127D40): the speed-up key first, then the delay
      if keyY then
        keyY = false
        if s.speed == 0 then
          if s.dly > t.keyCmp then s.dly, s.rel = 1, 1 end
        else
          s.dly, s.rel = 0, 0
        end
      end
      if s.dly >= 2 then s.dly = s.dly - 1 break end
      local c
      if tok.k == "ch" then
        c = tok.c
        box.i = box.i + 1
      else
        -- the name: letters in the cartridge's buffer, one by one
        local name = box.name or ""
        local k = (s.nameK or 0) + 1
        local b = name:byte(k)
        if b then c = b + 0x100 end
        if k >= #name then s.nameK = nil; box.i = box.i + 1 else s.nameK = k end
      end
      if c then
        box:put(c)
        if (c % 0x100) ~= 0x20 then tick = true end
        local was = s.dly
        s.dly = s.rel
        if was == 1 then break end
      end
    elseif tok.k == "nl" then
      box.i = box.i + 1
    else
      local c, a = tok.code, tok.arg
      if c == CMD.line1 or c == CMD.line2 or c == CMD.line3 then
        box.i = box.i + 1
        box.line, box.x, box.pendingNl = c - CMD.line1, 0, false
        break
      elseif c == CMD.scroll then
        box.scroll145 = s.step
        box.version = box.version + 1
        if box.scroll145 >= t.line then box.scroll145 = nil; box.pendingNl = false; box:scroll(); box.i = box.i + 1 end
        break
      elseif c == CMD.speed then
        box.i = box.i + 1
        local d = M.speedCmd(t, s.speed, a or 0, s.saved)
        s.saved = s.dly
        s.dly, s.rel = d, d
        break
      elseif c == CMD.window then
        box.i = box.i + 1
        box.border = (a ~= 2)
        break
      elseif c == CMD.position then
        box.i = box.i + 1
        box.pos = (a == 0) and 0 or 1
        break
      elseif c == CMD.clear then
        box.i = box.i + 1
        box.glyphs, box.line, box.x = {}, 0, 0
        box.version = box.version + 1
        break
      elseif c == CMD.sound then
        box.i = box.i + 1
        snd(game, "sound", tok)
        break
      elseif c == CMD.wait or c == CMD.waitkey or c == CMD.finish or require("src.zelda.alttp.Text").CHOOSE[c] then
        -- waits, the end, the choices: Text.lua's / Text143's own handling (they stop on them)
        return false, tick
      else
        box.i = box.i + 1   -- (a command the port draws nothing for, e.g. the colour): its frame
        break
      end
    end
  end
  if tick then snd(game, "letter") end
  return true
end

function M.install(G)
  if G.text145Installed then return end
  G.text145Installed = true
  local Text = require("src.zelda.alttp.Text")
  local Box = Text.Box
  if not Box.text145 then
    Box.text145 = true
    local up0 = Box.update
    function Box:update(confirm, up, down)
      local T143 = require("src.zelda.alttp.Text143")
      local g = T143.cur
      local t = g and not M.disabled and T(g)
      if t and not (self.done or self.waitKey or self.choosing or (self.wait or 0) > 0) then
        local inp = g.input
        local keyY = inp and inp.wasPressed and inp.wasPressed("r") == true
        local handled, tick = M.step(self, g, t, keyY)
        if handled then return end
        if tick then snd(g, "letter") end
      end
      return up0(self, confirm, up, down)
    end
  end
  -- the scroll animation: the text's picture drawn moved up, cut at the window's inside
  local dt0 = G.drawText
  function G:drawText(...)
    local box = self.textBox
    local sy = box and box.scroll145
    if not (sy and sy > 0 and self.view and not M.disabled) then return dt0(self, ...) end
    local Hud = require("src.zelda.alttp.Hud")
    self.hudPal = self.hudPal or Hud.palette(self.data, 0)
    local wx, wy = box:window()
    if box.border then
      love.graphics.draw(self.view:hudImage(box:borderWords(), 24, 8, self.hudPal), wx, wy)
    end
    local im = self.view:textImage(box, self.hudPal)
    local w, h = im:getDimensions()
    if sy < h then
      M.quad = M.quad or love.graphics.newQuad(0, 0, 1, 1, w, h)
      M.quad:setViewport(0, sy, w, h - sy, w, h)
      love.graphics.draw(im, M.quad, wx + 8, wy + 8)
    end
  end
  -- the hand-over: the cartridge's IWRAM +6 / +7 (the chosen file's options) go to the game
  local okL, L = pcall(require, "src.zelda.alttp.FrontLive144")
  if okL and L.choose and not L.text145 then
    L.text145 = true
    local ch0 = L.choose
    function L.choose(fe, k, ...)
      local lv = fe and fe.live144
      local sp, br
      if lv and lv.S then sp, br = lv.S.r8(M.IW_SPEED), lv.S.r8(M.IW_BRIGHT) end
      local r = ch0(fe, k, ...)
      if sp and not M.disabled then
        for _, g in ipairs({ fe.game, fe.game and fe.game.front144Swapped }) do
          if type(g) == "table" then g.msgSpeed145, g.bright145 = sp, br end
        end
      end
      return r
    end
  end
end

return M
