-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 143: THE START MENU AS THE CARTRIDGE'S (its continue / save / sleep
-- message, module 0x0E submodule 0x0B).
--
-- Traced on the GBA: the play module's key test 0x0806CEDC: +0x547 (the SNES
-- high byte) & `movs r0, #0x20` 0x0806CEE2 (the SNES SELECT = the GBA START,
-- Controls.lua) with sram_progress_flags +0x165F & `movs r0, #0x10`
-- 0x0806CEF0 (the uncle has left: none during the opening) -> the message the
-- literal of 0x0806CF0C (0x080AF4FC; GBA index, Text.bmgIndex), submodule
-- `movs r0, #0xb` 0x0806CF1E, the sound `movs r0, #n` 0x0806CF2E (`movs r1,
-- #0`: centred). Submodule 0x0B (0x080753A0, the entry 0x0B of the table at
-- the literal of 0x08075A6E) runs the message each frame, and when it ends
-- calls the state table at the literal of 0x080753CC by +0x9E8, or, with the
-- choice +0x1AE2 = 0xFF (B, Text143), leaves. The states (choice 0 / 1 / 2):
--   0 0x08075098 Continue: `movs r0, #n` 0x080750C4, back to play;
--     Save: the sound, the message `movs r0, #0xc5; lsls #1` 0x080750EC,
--     state 1; Sleep: the sound, `movs r0, #0xc6; lsls #1` 0x08075118, state 3
--   1 0x08075140 Yes: the sound 0x0807515E, `movs r0, #0xc8; lsls #1`
--     0x08075166 (the saving message), state 5, the music held (0x08129EAC(1),
--     0x08075186); No: `movs r0, #n` 0x080751A0, the START message, state 0
--   2 0x080751D0 Continue: the sound, back to play; Quit: `movs r0, #n`
--     0x0807520C, state 6
--   3 0x0807524C No: 0x0807526A's sound, the START message, state 0; Yes:
--     0x08075298's sound, the literal of 0x080752A0 (the sleep text), state
--     4, the music held (0x080752B8)
--   4 0x08075BA0 the sound, +0x986 = 1 (sleep), the START message, the music
--     back, state 0
--   5 0x080752D0 (while the saving message runs): the sound on its first
--     frame, then the count, past `cmp r0, #n` 0x080752F0 the save (`bl`
--     0x080BE220 at 0x080752F4), the music back, the literal of 0x080752FE
--     (the saved message), state 2
--   6 0x08075334 every 4th frame (& `movs r0, #3` 0x0807533E) the palette fade
--     step 0x08069F08 (each colour channel minus `subs r0, r1, #4` 0x08069F46,
--     the step count +0x99D, done past `cmp r0, #7` 0x08069FC4 when all black),
--     then module `movs r0, #0x17` 0x08075360 (the file screens).
-- Found: START in play opened the runtime's system menu (Controls.lua), so the
-- cartridge's own dialogue, its save, its sleep and its sounds never showed.
-- Now: a START press in play (the same guards as before, and not before the
-- uncle has left) opens the cartridge's dialogue with its sounds; Save writes
-- the file through the runtime's save (the same as SAVE GAME), Sleep blanks
-- the screen until SELECT + L + R, Quit fades by the cartridge's step and
-- starts the game again at its front end. Holding START still opens the
-- system menu (ZeldaControls: the guide button, SELECT + START held, the
-- touch MENU button too).
-- OURS: module 0x17 is not traced: the port boots the file again (the logos,
-- the shared title, CHOOSE A FILE); the sleep is a black screen with the
-- music held (no LCD off); the save toast is the runtime's.

local bit = require("bit")
local band = bit.band

local M = { NAME = "start143" }

M.SITES = {
  keyMask = 0x0806CEE2, flagMask = 0x0806CEF0, msgLit = 0x0806CF0C, msgCall = 0x0806CF0E, sub = 0x0806CF1E,
  openSnd = 0x0806CF2E, subTable = 0x08075A6E, subEntry = 0x080753A1, stateTable = 0x080753CC,
  state0 = 0x08075099, state5 = 0x080752D1, state6 = 0x08075335,
  ok = 0x080750C4, saveMsg = 0x080750EC, sleepMsg = 0x08075118, savingMsg = 0x08075166, holdCall = 0x08075188,
  back = 0x080751A0, backMsg = 0x080751A8, quit = 0x0807520C, sleepTxt = 0x080752A0, sleepHold = 0x080752B8,
  savedCount = 0x080752F0, saveCall = 0x080752F4, saveFn = 0x080BE220, savedMsg = 0x080752FE,
  fadeMask = 0x0807533E, fadeCall = 0x08075346, fadeFn = 0x08069F08, fadeSub = 0x08069F46, fadeSteps = 0x08069FC4,
  quitModule = 0x08075360, holdFn = 0x08129EAC,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end
local MOVS0 = 0x2000

-- `movs r0, #n; lsls r0, r0, #s` -> n << s
local function movLsl(rom, a)
  local n = imm8(rom, a, 0xFF00, MOVS0)
  local h = rom:u16(off(a) + 2)
  if not n or band(h, 0xF83F) ~= 0x0000 then return nil end
  return bit.lshift(n, band(bit.rshift(h, 6), 0x1F))
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = true
  t.key = imm8(rom, S.keyMask, 0xFF00, MOVS0)
  t.flag = imm8(rom, S.flagMask, 0xFF00, MOVS0)
  t.msgMenu = lit(rom, S.msgLit)
  t.open = imm8(rom, S.openSnd, 0xFF00, MOVS0)
  t.ok76 = imm8(rom, S.ok, 0xFF00, MOVS0)
  t.msgSave = movLsl(rom, S.saveMsg)
  t.msgSleep = movLsl(rom, S.sleepMsg)
  t.msgSaving = movLsl(rom, S.savingMsg)
  t.back = imm8(rom, S.back, 0xFF00, MOVS0)
  t.quit = imm8(rom, S.quit, 0xFF00, MOVS0)
  t.msgSleepTxt = lit(rom, S.sleepTxt)
  t.savedAfter = imm8(rom, S.savedCount, 0xFF00, 0x2800)
  t.msgSaved = lit(rom, S.savedMsg)
  t.fadeEvery = imm8(rom, S.fadeMask, 0xFF00, MOVS0)
  t.fadeSteps = imm8(rom, S.fadeSteps, 0xFF00, 0x2800)
  local fs = rom:u16(off(S.fadeSub))   -- subs r0, r1, #imm3
  t.fadeSub = (band(fs, 0xFE00) == 0x1E00) and band(bit.rshift(fs, 6), 7) or nil
  local sub = imm8(rom, S.sub, 0xFF00, MOVS0)
  local mod17 = imm8(rom, S.quitModule, 0xFF00, MOVS0)
  ok = t.key and t.flag and t.msgMenu and t.open and t.ok76 and t.msgSave and t.msgSleep and t.msgSaving and t.back
    and t.quit and t.msgSleepTxt and t.savedAfter and t.msgSaved and t.fadeEvery and t.fadeSteps and t.fadeSub and sub and mod17
    and true or false
  ok = ok and blTarget(rom, S.msgCall) == 0x080AF4FC and blTarget(rom, S.saveCall) == S.saveFn
    and blTarget(rom, S.fadeCall) == S.fadeFn and blTarget(rom, S.holdCall) == S.holdFn and blTarget(rom, S.sleepHold) == S.holdFn
  if ok then
    local st = lit(rom, S.stateTable)
    local sb = lit(rom, S.subTable)
    ok = st ~= nil and sb ~= nil and rom:u32(off(sb) + sub * 4) == S.subEntry
    ok = ok and rom:u32(off(st)) == S.state0 and rom:u32(off(st) + 5 * 4) == S.state5 and rom:u32(off(st) + 6 * 4) == S.state6
  end
  -- the messages are the GBA's indexes; the port's are Text.bmgIndex of them (each a different message)
  ok = ok and t.msgMenu ~= t.msgSave and t.msgSave ~= t.msgSleep and t.msgSaving ~= t.msgSaved and t.ok76 ~= t.back
  if check then check(ok == true, "start143: the START dialogue (key / flag masks, messages, sounds, state table, save / fade calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function bmg(id) return require("src.zelda.alttp.Text").bmgIndex(id) end
M.bmg = bmg

local function snd(game, id, ev)
  require("src.zelda.alttp.Text143").snd(game, id, ev)
end

-- the music held / back (0x08129EAC(1) / (0))
function M.hold(game, on)
  local mu = game.music
  game.start143Held = on and true or nil
  if not mu then return end
  mu.held143 = on and true or nil
  if mu.qs then
    if on then pcall(mu.qs.pause, mu.qs) else pcall(mu.qs.play, mu.qs) end
  end
end

-- may START open the dialogue now (Controls.startWanted's guards + the uncle's flag)
function M.wanted(game)
  local inp = game.input
  if not (inp and inp.wasPressed and inp.wasPressed("start")) then return false end
  if game.state ~= "play" and game.state ~= "room" then return false end
  if game.scroll or game.gate or game.roomScroll or game.opening or game.dmap or game.bed142 then return false end
  if game.exitDoor or (game.exitWalk and game.exitWalk > 0) then return false end
  if game.textBox or game.menu or game.owmap or game.gameOver or game.start143 then return false end
  return true
end

local function show(game, s, id)
  if not game:showMessage(bmg(id)) then return false end
  s.msg = id
  game.onTextDone = function(g) M.done(g) end
  return true
end

function M.open(game)
  local t = T(game)
  if not t then return false end
  local s = { state = 0, n = 0 }
  game.start143 = s
  snd(game, t.open, "start143Open")
  if not show(game, s, t.msgMenu) then game.start143 = nil; return false end
  game.start143Opens = (game.start143Opens or 0) + 1
  return true
end

local function close(game)
  game.start143 = nil
  game.start143Closes = (game.start143Closes or 0) + 1
end

-- the save: the runtime's (Host:requestSave), or the game's table when there is no host
function M.save(game)
  game.start143Saves = (game.start143Saves or 0) + 1
  local h = game.opts and game.opts.host
  if h and h.requestSave then
    local ok = pcall(h.requestSave, h)
    return ok
  end
  if game.save then
    local ok, tbl = pcall(game.save, game)
    if ok then game.start143Saved = tbl end
    return ok
  end
  return false
end

-- the message ended (Game.onTextDone): the state table by the choice
function M.done(game)
  local t, s = T(game), game.start143
  if not (t and s) then return end
  local c = game.lastChoice or 0
  s.picks = (s.picks or 0) + 1
  game.start143Last = { state = s.state, choice = c }
  if c == 0xFF then return close(game) end   -- B: the choice cancelled (Text143)
  local st = s.state
  if st == 0 then
    if c == 0 then snd(game, t.ok76, "start143Ok"); return close(game) end
    snd(game, t.ok76, "start143Ok")
    if c == 1 then s.state = 1; return show(game, s, t.msgSave) end
    s.state = 3; return show(game, s, t.msgSleep)
  elseif st == 1 then
    if c == 0 then
      snd(game, t.ok76, "start143Ok")
      s.state, s.n = 5, 0
      M.hold(game, true)
      return show(game, s, t.msgSaving)
    end
    snd(game, t.back, "start143Back")
    s.state = 0; return show(game, s, t.msgMenu)
  elseif st == 2 then
    if c == 0 then snd(game, t.ok76, "start143Ok"); return close(game) end
    snd(game, t.quit, "start143Quit")
    s.state, s.n, s.fade = 6, 0, 0
    return
  elseif st == 3 then
    if c == 0 then snd(game, t.back, "start143Back"); s.state = 0; return show(game, s, t.msgMenu) end
    snd(game, t.ok76, "start143Ok")
    s.state = 4
    M.hold(game, true)
    return show(game, s, t.msgSleepTxt)
  elseif st == 4 then
    -- 0x08075BA0: the sound, sleep, the START message, the music back
    snd(game, t.ok76, "start143Ok")
    game.sleep143 = { t = 0 }
    game.start143Sleeps = (game.start143Sleeps or 0) + 1
    s.state = 0
    M.hold(game, false)
    return show(game, s, t.msgMenu)
  end
end

-- state 5's frame (the saving message runs; no key ends it)
function M.savingStep(game, t, s)
  if s.n == 0 then snd(game, t.ok76, "start143Ok") end
  s.n = s.n + 1
  if s.n > t.savedAfter then
    M.save(game)
    M.hold(game, false)
    s.state = 2
    game.textBox, game.onTextDone = nil, nil
    show(game, s, t.msgSaved)
    return true
  end
  return false
end

-- state 6's frame: the fade step every 4th frame, then the file screens
function M.quitStep(game, t, s)
  if band(s.n, t.fadeEvery) == 0 then s.fade = s.fade + 1 end
  s.n = s.n + 1
  if s.fade > t.fadeSteps and s.fade * t.fadeSub >= 31 then
    game.start143 = nil
    game.start143Quits = (game.start143Quits or 0) + 1
    M.restart(game)
    return true
  end
  return false
end

-- the darkening of the fade (each channel minus fadeSub / 31 a step)
function M.fadeLevel(t, s)
  return math.min(1, (s.fade or 0) * t.fadeSub / 31)
end

-- module 0x17 stand-in: the game booted again by the runtime (its front end), else marked for a harness
function M.restart(game)
  local h = game.opts and game.opts.host
  game.quit143 = true
  if not (h and h.module and h.module.newGame and h.gameOpts) then return false end
  pcall(function() if game.music then game.music:stop() end end)
  local okL, Saves = pcall(require, "src.zelda.ZeldaSaves")
  if okL and Saves.load and not (h.extra and h.extra.noSaves) then
    local ok, save, slot = pcall(Saves.load, h.version, h.slot)
    if ok and save ~= nil then h.gameOpts.save = save; h.slot = slot or h.slot end
  end
  local ok, ng = pcall(h.module.newGame, h.gameOpts)
  if ok and type(ng) == "table" then h.game = ng; return true end
  return false
end

-- the sleep: SELECT + L + R together wake the game
function M.sleepStep(game)
  local sl = game.sleep143
  sl.t = sl.t + 1
  local inp = game.input
  local function held(b) return inp and inp.isDown and inp.isDown(b) end
  if held("select") and held("l") and held("r") then
    game.sleep143 = nil
    game.start143Wakes = (game.start143Wakes or 0) + 1
    return true
  end
  return false
end

function M.install(G)
  if G.start143Installed then return end
  G.start143Installed = true
  -- START in play: the cartridge's dialogue before Controls' system menu (Controls installs after the EXTRA modules
  -- and asks C.startWanted at call time: a true answer there consumes the press)
  local C = require("src.zelda.alttp.Controls")
  if not C.start143 then
    C.start143 = true
    local sw0 = C.startWanted
    C.startWanted = function(game, ...)
      if not M.disabled and T(game) and M.wanted(game) and M.open(game) then return true end
      return sw0(game, ...)
    end
  end
  local up0 = G.update
  function G:update(...)
    local t = not M.disabled and T(self)
    if t and self.sleep143 then
      if not M.sleepStep(self) then return end
    end
    local s = t and self.start143
    if s and s.state == 6 then
      self.frame = (self.frame or 0) + 1
      M.quitStep(self, t, s)
      return
    end
    if s and s.state == 5 and self.textBox then
      -- the text prints; no key ends it (Text143 gives the box no keys), the count does
      local r = up0(self, ...)
      if self.start143 == s then M.savingStep(self, t, s) end
      return r
    end
    return up0(self, ...)
  end
  -- the music held: no stream refill while held
  local A = require("src.zelda.alttp.Audio")
  if not A.start143 then
    A.start143 = true
    local au0 = A.update
    function A:update(...)
      if self.held143 then return end
      return au0(self, ...)
    end
  end
  -- asleep: nothing on the screen (the HUD / text layer is drawn apart from the field)
  local dh0 = G.drawHud
  if dh0 then
    function G:drawHud(...)
      if self.sleep143 and not M.disabled then return end
      return dh0(self, ...)
    end
  end
  local dr0 = G.draw
  function G:draw(...)
    if self.sleep143 and not M.disabled then
      love.graphics.clear(0, 0, 0, 1)
      return
    end
    local r = dr0(self, ...)
    local s = self.start143
    local t = T(self)
    if s and t and s.state == 6 and not self.headless then
      local d = M.fadeLevel(t, s)
      if d > 0 then
        -- r147 (Order147): the fade steps the converted palette, so it goes after ADJUST BRIGHTNESS's curve
        require("src.zelda.alttp.Bright146").post(self, function()
          local lg = love.graphics
          lg.push("all")
          lg.origin()
          lg.setBlendMode("subtract")
          lg.setColor(d, d, d, 1)
          lg.rectangle("fill", 0, 0, 8192, 8192)
          lg.pop()
        end)
      end
    end
    return r
  end
end

return M
