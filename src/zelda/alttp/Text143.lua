-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 143: THE TEXT BOX'S KEYS, WAITS AND SOUNDS (Text.lua's box as the
-- GBA's message module runs it).
--
-- Traced on the GBA: the message commands go through the table at the
-- literal-free word list 0x08180B5C (command 0x67 + n -> entry n): the four
-- choice commands 0x68 / 0x6F / 0x71 / 0x72 (0x081283E4 / 0x08128780 /
-- 0x081288BC / 0x08128A10), 0x70 (0x08129AC8: +0x1B04 = 1, the "system
-- menu" flag; the message init 0x0812734A clears it), 0x79 the sound command
-- (0x08128F68: its argument byte 0 -> `movs r0, #n` 0x08128F82, else `movs
-- r0, #n` 0x08128F98), 0x7E wait for a key (0x0812904C) and 0x7F the end
-- (0x08129C10).
--   The wait countdown +0x1AE3 (0x08129578): 0 -> ready; else minus 1 and,
--   when it reaches `cmp r0, #1` (0x0812959C) with no +0x1B04 and the module
--   not 0x14, the chime `movs r0, #n` 0x081295B4; not ready. The wait / end
--   run it first and then take a new key (wait: +0x547 & `movs r1, #0xcf`
--   0x0812905E | +0x546 & `movs r0, #0xc0` 0x08129068 -- B, Y, the d-pad, A,
--   X; end: any), setting the countdown to `movs r0, #0x10` (0x08129080 /
--   0x08129C3A). Nothing else sets it: it carries into the next message.
--   A choice frame (0x081283E4 and its three twins): with the countdown at 0,
--   the keys +0x546 & (`movs r0, #0xc1` / `lsls #7`, 0x081283F0: A, Y, the
--   SNES SELECT = the GBA's START) confirm (0x08129D90: `movs r0, #n`
--   0x08129D9E unless +0x1B04); with +0x1B04 and B (+0x547 & 0x80) the choice
--   is cancelled (0x08129DC0: `movs r0, #n` 0x08129DCE, choice 0xFF); B does
--   nothing in other choices. Up / down move the cursor with `movs r0, #n`
--   (0x08128490 / 0x0812882C / 0x0812897E / 0x08128ABC). The countdown runs
--   at the end of every choice frame (`bl` 0x081284FA ...).
-- Found: the port's box took A or B for everything (B confirmed a choice),
-- waited the SNES' 28 frames after a key only before a choice, and made no
-- sound (Text.lua "Not ported: ... sound effects").
-- The letters (0x08127DBC, the character step): a drawn character that is not
-- a space (`cmp r0, #0x20` 0x08127E18) starts `movs r0, #n` 0x08127E1C.
-- Now: the countdown (kept on the game across messages), the chime, the wait
-- / end keys (A, B, L, R, the d-pad), the choice keys (A, R, START; B cancels
-- only a 0x70 message's choice), the cursor / confirm / cancel sounds and the
-- sound command and the letter tick, all through Sfx.start (centred: these calls pass r1 = 0).
-- OURS: a 0x70 message is known at its opening (the command sits before its
-- choice in every such message); the GBA's Y / X are the port's R / L.

local bit = require("bit")
local band = bit.band

local M = { NAME = "text143" }

M.SITES = {
  table = 0x08180B5C, choose = { 0x081283E5, 0x08128781, 0x081288BD, 0x08128A11 },
  sysEntry = 0x08180B80, sys = 0x08129AC9, sysLit = 0x08129AD4,
  sndEntry = 0x08180BA4, snd = 0x08128F69, snd0 = 0x08128F82, snd1 = 0x08128F98,
  cdFn = 0x08129578, cdCmp = 0x0812959C, chime = 0x081295B4,
  waitFn = 0x0812904C, waitCall = 0x0812904E, endFn = 0x08129C10, endCall = 0x08129C12, chooseCall = 0x081284FA,
  waitKeysH = 0x0812905E, waitKeysL = 0x08129068, cdWait = 0x08129080, cdEnd = 0x08129C3A,
  confirmKeys = 0x081283F0, confirmKeysSh = 0x081283F2, confirm = 0x08129D9E, cancel = 0x08129DCE,
  move = { 0x08128490, 0x0812882C, 0x0812897E, 0x08128ABC },
  letterSpace = 0x08127E18, letter = 0x08127E1C, letterCall = 0x08127E20,
}
M.CMD_SYS, M.CMD_SOUND = 0x70, 0x79

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local MOVS = 0x2000
  local t = {}
  local ok = true
  local function entry(cmd) return rom:u32(off(S.table) + (cmd - 0x67) * 4) end
  ok = ok and entry(0x68) == S.choose[1] and entry(0x6F) == S.choose[2] and entry(0x71) == S.choose[3] and entry(0x72) == S.choose[4]
  ok = ok and entry(M.CMD_SYS) == S.sys and rom:u32(off(S.sysEntry)) == S.sys and lit(rom, S.sysLit) == 0x1B04
  ok = ok and entry(M.CMD_SOUND) == S.snd and rom:u32(off(S.sndEntry)) == S.snd
  t.snd0 = imm8(rom, S.snd0, 0xFF00, MOVS)
  t.snd1 = imm8(rom, S.snd1, 0xFF00, MOVS)
  t.chimeAt = imm8(rom, S.cdCmp, 0xFF00, 0x2800)
  t.chime = imm8(rom, S.chime, 0xFF00, MOVS)
  ok = ok and blTarget(rom, S.waitCall) == S.cdFn and blTarget(rom, S.endCall) == S.cdFn and blTarget(rom, S.chooseCall) == S.cdFn
  local kh = imm8(rom, S.waitKeysH, 0xFF00, 0x2100)
  local kl = imm8(rom, S.waitKeysL, 0xFF00, MOVS)
  t.cd = imm8(rom, S.cdWait, 0xFF00, MOVS)
  local cdEnd = imm8(rom, S.cdEnd, 0xFF00, MOVS)
  local ck = imm8(rom, S.confirmKeys, 0xFF00, MOVS)
  local sh = rom:u16(off(S.confirmKeysSh))
  t.confirm = imm8(rom, S.confirm, 0xFF00, MOVS)
  t.cancel = imm8(rom, S.cancel, 0xFF00, MOVS)
  t.move = imm8(rom, S.move[1], 0xFF00, MOVS)
  t.letter = imm8(rom, S.letter, 0xFF00, MOVS)
  t.space = imm8(rom, S.letterSpace, 0xFF00, 0x2800)
  ok = ok and t.letter and t.space and blTarget(rom, S.letterCall) == 0x0812A324
  for k = 2, #S.move do if imm8(rom, S.move[k], 0xFF00, MOVS) ~= t.move then ok = false end end
  ok = ok and t.snd0 and t.snd1 and t.snd0 ~= t.snd1 and t.chimeAt and t.chime and kh and kl and t.cd and cdEnd == t.cd
    and ck and band(sh, 0xF800) == 0 and t.confirm and t.cancel and t.move and t.cd > t.chimeAt
  if ok then
    t.confirmMask = bit.lshift(ck, band(bit.rshift(sh, 6), 0x1F))   -- lsls r0, r0, #n
    t.waitH, t.waitL = kh, kl
  end
  if check then check(ok == true, "text143: the text box's commands / countdown / keys / sounds (table entries / literal / immediates / calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function snd(game, id, ev)
  game.text143Log = game.text143Log or {}
  local lg = game.text143Log
  lg[#lg + 1] = { ev = ev, id = id, frame = game.frame or 0 }
  if #lg > 64 then table.remove(lg, 1) end
  local okS, Sfx = pcall(require, "src.zelda.alttp.Sfx")
  if okS and Sfx.start and game.data and game.data.t and game.data.t.sfx then Sfx.start(game, id, ev) end
end
M.snd = snd

-- does a message's token list hold the 0x70 command
function M.hasSys(toks)
  for _, tk in ipairs(toks or {}) do if tk.code == M.CMD_SYS then return true end end
  return false
end

-- 0x08129578: true when the countdown is 0 (ready); else one step down, the chime at its compare
function M.countdown(game, t, sys)
  local c = game.text143cd or 0
  if c <= 0 then return true end
  c = c - 1
  game.text143cd = c
  if c == t.chimeAt and not sys then snd(game, t.chime, "textChime") end
  return false
end

-- the keys of this frame (newly pressed) for the box
function M.keys(game)
  local inp = game.input
  local function pr(b) return inp and inp.wasPressed and inp.wasPressed(b) == true end
  local dpad = pr("up") or pr("down") or pr("left") or pr("right")
  return {
    wait = pr("a") or pr("b") or pr("l") or pr("r") or dpad,
    confirm = pr("a") or pr("r") or pr("start"),
    cancel = pr("b"),
    up = pr("up"), down = pr("down"),
  }
end

-- one frame of a box with the GBA's rules; up0 = Text's own Box.update
function M.step(box, game, t, up0, confirm, up, down, k)
  if box.done then return end
  k = k or M.keys(game)
  -- the caller's own reading (Game.updateText: A or B, up, down) stands in when the input answers a key only once
  -- per frame (an input that consumes the press: some tests' stubs); taken as A (it confirms a choice)
  if confirm and not (k.wait or k.confirm or k.cancel) then k.wait, k.confirm = true, true end
  if up and not k.up then k.up = true; k.wait = true end
  if down and not k.down then k.down = true; k.wait = true end
  local s143 = game.start143
  if s143 and s143.state == 5 then k, confirm, up, down = {}, false, false, false end   -- Start143's saving message: no key
  if box.sys143 == nil then box.sys143 = M.hasSys(box.toks) end
  if box.waitKey then
    local ready = M.countdown(game, t, box.sys143)
    if ready and k.wait then
      game.text143cd = t.cd
      game.text143Keys = (game.text143Keys or 0) + 1
      return up0(box, true, false, false)
    end
    return
  end
  if box.choosing then
    box.cd2 = 0   -- the GBA waits on its countdown, not the SNES' 28 frames
    local ready = (game.text143cd or 0) <= 0
    if ready and k.confirm then
      if not box.sys143 then snd(game, t.confirm, "textConfirm") end
      return up0(box, true, false, false)
    end
    if ready and box.sys143 and k.cancel then
      snd(game, t.cancel, "textCancel")
      box.choosing, box.done, box.choice = nil, true, 0xFF
      return
    end
    local c0 = box.choice or 0
    local r = up0(box, false, k.up, k.down)
    if (box.choice or 0) ~= c0 then snd(game, t.move, "textMove") end
    M.countdown(game, t, box.sys143)
    return r
  end
  -- printing: the sound command as the read position passes it; a drawn letter that is not a space ticks
  -- (0x08127E0C: the English branch's `cmp r0, #0x20` / `movs r0, #n`; one start a frame, the channel keeps one)
  local toks, i0 = box.toks, box.i or 1
  local r = up0(box, confirm, up, down)
  if box.toks == toks then
    local tick = false
    for i = i0, (box.i or i0) - 1 do
      local tk = toks[i]
      if tk and tk.code == M.CMD_SOUND then snd(game, ((tk.arg or 0) == 0) and t.snd0 or t.snd1, "textSound") end
      if tk and tk.k == "ch" and (tk.c % 0x100) ~= t.space then tick = true end
      if tk and tk.code == 0x6A then tick = true end
    end
    if tick and t.letter then snd(game, t.letter, "textLetter") end
  end
  return r
end

function M.install(G)
  if G.text143Installed then return end
  G.text143Installed = true
  local Text = require("src.zelda.alttp.Text")
  local Box = Text.Box
  if not Box.text143 then
    Box.text143 = true
    local up0 = Box.update
    function Box:update(confirm, up, down)
      local g = M.cur
      local t = g and not M.disabled and T(g)
      if not t then return up0(self, confirm, up, down) end
      return M.step(self, g, t, up0, confirm, up, down)
    end
  end
  local ut0 = G.updateText
  function G:updateText(...)
    local prev = M.cur
    M.cur = self
    local ok, r = pcall(ut0, self, ...)
    M.cur = prev
    if not ok then error(r, 0) end
    return r
  end
end

return M
