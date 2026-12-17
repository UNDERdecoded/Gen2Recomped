-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: MODULE 0x17 AFTER THE START DIALOGUE'S QUIT.
--
-- Traced on the GBA: Start143's state 6 sets the module `movs r0, #0x17`
-- 0x08075360 with submodule 1. The module table (entry 0x17 = 0x080B17AD)
-- runs its submodule from the table at the literal of 0x080B17AE (entries 1
-- 0x080B16D8 and 2 0x080B1958), then the sprites and the HUD. Both
-- submodules call 0x08068F38 and, when it has stepped +0x9A4, call
-- 0x080B128C with 1. 0x08068F38 is a palette fade on a two-frame clock: +0x99E
-- counts down and on going below 0 is set to `movs r0, #1` 0x08068F54 and
-- every colour channel of the buffer 0x02000C00 loses `subs r0, r1, #4`
-- (0x08068F86); on the first step (+0x99D = 0, cleared by submodule 1) it asks
-- the sound driver for `movs r0, #8` 0x08068FF4 through 0x0812A0A0 (the
-- music's volume to 0 over that many frames, then the song stops: Audio.lua's
-- fade); after `cmp r0, #8` 0x08069004 steps +0x9A4 moves on. The picture is
-- already black (Start143's fade), so nothing changes on screen. 0x080B128C
-- with 1 (+0x9E8 = 1) skips the save and ends with `movs r0, #0xff`
-- 0x080B14F2, `bl` 0x08135B98: IME off, RegisterRamReset(0xFF) (svc 1),
-- SoftReset (svc 0) -- the cartridge boots again from the start (the logos,
-- the shared title, CHOOSE A FILE), which is the port's restart.
-- Found: the port restarted on the fade's last frame and stopped the music
-- at once; the cartridge holds the black screen for the module's frames
-- (the 8th step falls on its 15th frame: 1 + 7 * 2) and fades the music out
-- over 8 frames from its first.
-- Now: Start143's restart waits those frames on a black screen with the
-- music's 8-frame fade, then boots as before.

local bit = require("bit")

local M = { NAME = "quit147" }

M.SITES = {
  modSub = 0x080B17AE, sub1 = 0x080B16D8, sub2 = 0x080B1958, fadeCall = 0x080B16F4, funcCall = 0x080B1708,
  fadeFn = 0x08068F38, reload = 0x08068F54, chanSub = 0x08068F86, music = 0x08068FF4, musicCall = 0x08068FF6,
  musicFn = 0x0812A0A0, steps = 0x08069004, resetArg = 0x080B14F2, resetCall = 0x080B14F4, resetFn = 0x08135B98,
  quitModule = 0x08075360,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local tab = lit(rom, S.modSub)
  local reload = imm8(rom, S.reload, 0xFF00, 0x2000)          -- movs r0, #n
  local sb = rom:u16(off(S.chanSub))                          -- subs r0, r1, #n
  local music = imm8(rom, S.music, 0xFF00, 0x2000)
  local steps = imm8(rom, S.steps, 0xFF00, 0x2800)            -- cmp r0, #n
  local mod = imm8(rom, S.quitModule, 0xFF00, 0x2000)
  local ok = tab ~= nil and rom:u32(off(tab)) == S.sub1 + 1 and rom:u32(off(tab) + 4) == S.sub2 + 1
    and blTarget(rom, S.fadeCall) == S.fadeFn and blTarget(rom, S.funcCall) ~= nil
    and reload ~= nil and bit.band(sb, 0xFE3F) == 0x1E08 and music ~= nil and blTarget(rom, S.musicCall) == S.musicFn
    and steps ~= nil and steps > 0 and imm8(rom, S.resetArg, 0xFF00, 0x2000) == 0xFF and blTarget(rom, S.resetCall) == S.resetFn
    and rom:u16(off(S.resetFn) + 10) == 0xDF01 and rom:u16(off(S.resetFn) + 12) == 0xDF00 and mod ~= nil
  if check then check(ok == true, "quit147: module 0x17 (submodule table via its literal, the fade's clock / step / music call / steps, the soft reset's svc 1 / svc 0 checked)") end
  if not ok then return {} end
  local t = { ok = true, module = mod, period = reload + 1, steps = steps, chan = bit.rshift(bit.band(sb, 0x01C0), 6), musicFrames = music }
  -- the step falls on the first frame (+0x99E = 0), then every period: the last on 1 + (steps - 1) * period
  t.frames = 1 + (steps - 1) * t.period
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- one frame of the module: true when the boot is due
function M.step(game, t, q)
  q.n = q.n + 1
  if q.n == 1 then
    local mu = game.music
    if mu and mu.current and type(mu.applyVolume) == "function" then
      mu.fade = { left = t.musicFrames, total = t.musicFrames }
      game.quit147Fades = (game.quit147Fades or 0) + 1
    end
  end
  if game.music and game.music.update then pcall(game.music.update, game.music) end
  return q.n >= t.frames
end

function M.install(G)
  if G.quit147Installed then return end
  G.quit147Installed = true
  local S = require("src.zelda.alttp.Start143")
  if not S.quit147 then
    S.quit147 = true
    local rs0 = S.restart
    S.restart = function(game, ...)
      local t = not M.disabled and T(game)
      if not t or game.quit147 then return rs0(game, ...) end
      game.quit143 = true
      game.quit147 = { n = 0, args = { ... } }
      return false
    end
    M.restart0 = rs0
  end
  local up0 = G.update
  function G:update(...)
    local q = self.quit147
    local t = q and T(self)
    if not t then return up0(self, ...) end
    self.frame = (self.frame or 0) + 1
    if M.step(self, t, q) then
      self.quit147Done = (self.quit147Done or 0) + 1
      local rs0 = M.restart0
      if rs0 then rs0(self, unpack(q.args)) end
      self.quit147 = nil
    end
  end
  local dr0 = G.draw
  function G:draw(...)
    if self.quit147 and not M.disabled then
      love.graphics.clear(0, 0, 0, 1)
      return
    end
    return dr0(self, ...)
  end
  -- the HUD's colours are black too (the whole palette buffer was faded)
  local dh0 = G.drawHud
  if dh0 then
    function G:drawHud(...)
      if self.quit147 and not M.disabled then return end
      return dh0(self, ...)
    end
  end
end

return M
