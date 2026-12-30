-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT RUNS WHEN THE PLAYER PRESSES PLAY ON POKEMON COLOSSEUM.
--
-- main.lua's bootGame hands the version here (engine "colosseum") instead of
-- Game.lua or ZeldaRuntime; the object `boot` returns stands in for `Game`
-- and gets every LÖVE callback main.lua forwards. It opens the cache
-- (ColosseumCache), asks the game module for its screen (init.newGame: the
-- round-2 viewer) and forwards input to it. Any error is shown ON SCREEN
-- with a way back to the launcher (Android players cannot read logs);
-- quit() goes back through HostShell.toLauncher like the Zelda runtime.
--
-- No fixed tick (a 3D viewer runs at display rate); no Pokemon cache
-- overlay is mounted -- the cache is read through ColosseumCache.

local GameVersion = require("src.core.GameVersion")

local R = {}
local Host = {}
Host.__index = Host

-- extra (tests/harnesses): { module = <game module>, cache = <ColosseumCache>,
-- onQuit = fn }
function R.boot(version, extra)
  extra = extra or {}
  local self = setmetatable({ version = version or "colosseum", extra = extra }, Host)
  self.info = GameVersion.info(self.version) or {}
  if love.window and love.window.setTitle then
    pcall(function()
      love.window.setTitle(require("src.core.Version").title(
        (self.info.displayName or "Pokemon Colosseum") .. " (RetroRecomped)"))
    end)
  end
  pcall(function() require("src.colosseum.LoadLog").begin(self.version) end) -- xbox1: colosseum_load.txt (load steps, memory) in the save folder
  pcall(function() self.saveRecovery = require("src.colosseum.field.SafeWrite55").recoverAll() end) -- story55: a save cut by a crash mid-swap is restored from its .tmp55 / .bak55 before anything reads it
  pcall(function() require("src.colosseum.field.QuitFlush56").register(self) end) -- story56: a window close / love.quit runs this game's quit and waits for the save writers
  pcall(function() require("src.colosseum.plus.PlusBoot").preBoot(self) end) -- plus: a COLOSSEUM+ run (separate save) when the launcher asked for one
  pcall(function() require("src.colosseum.front.FrontBoot").preBoot(self) end) -- front: the game's title + top menu before the field (launcher option skips it)
  pcall(function() require("src.colosseum.render.gfx.Gfx").installGlobal() end) -- r98: the CmdlMesh wrappers (TEV stage, extra TObj layers, material rules) BEFORE newGame loads the first room: a CONTINUE room lost its layers (M3_out stream masks, GfxLayers stats models 0) until the next room change
  local ok, err = xpcall(function()
    local mod = extra.module or require("src.colosseum")
    self.cache = extra.cache or require("src.colosseum.ColosseumCache").open(self.version)
    local ready, why = mod.isReady(self.cache)
    if not ready then error(tostring(why) .. " -- re-import the disc from the launcher", 0) end
    self.game = mod.newGame({ version = self.version, cache = self.cache, root = self.cache, host = self })
  end, debug.traceback)
  if not ok then self:_fail("could not start", err) end
  pcall(function() require("src.colosseum.ColoSpeed").install(self) end) -- speed1: OPTIONS GAME SPEED (inside online / graphics / input: those stay once a frame)
  pcall(function() require("src.colosseum.online.ColoOnline").install(self) end) -- online
  pcall(function() require("src.colosseum.render.gfx.Gfx").install(self) end) -- gfx: graphics settings (frame cap, overlay, GFX screen)
  pcall(function() require("src.colosseum.tex.TexEnhance").install(self) end) -- tex: enhanced textures + baked maps
  pcall(function() require("src.colosseum.video").install(self) end) -- tv: the rooms' TV screens (live broadcast render) + native 171
  pcall(function() require("src.colosseum.front.Input13").install(self) end) -- front r13: button mapping + GameCube touch controls (installed LAST: the outermost input wrap)
  pcall(function() require("src.colosseum.render.gfx.GfxLiteEs").install() end) -- xbox1: OpenGL ES (Xbox / ANGLE): next-gen-off scene shaders without the next-gen code (5x faster compiles)
  pcall(function() require("src.colosseum.LoadSlice").install(self) end) -- xbox1: long loads spread over frames behind a LOADING screen (outermost update / draw / input wrap)
  pcall(function() require("src.achievements.GcHost").install(self) end) -- ach3: achievements (Colosseum, Heart of Orre, XD)
  pcall(function() require("src.colosseum.LoadLog").step("runtime ready".. (self.plus and " (COLOSSEUM+)" or "")) end) -- xbox1
  return self
end

function Host:_fail(what, err)
  self.error = { what = what, text = tostring(err) }
  pcall(function() require("src.core.Logger").warn("colosseum %s: %s", tostring(what), tostring(err)) end)
  pcall(function() require("src.colosseum.LoadLog").fail(what, err) end) -- xbox1: colosseum_crash.txt (traceback + the last load step) in the save folder
end

function Host:_call(name, ...)
  local g = self.game
  if self.error or not g or type(g[name]) ~= "function" then return nil end
  local args = { n = select("#", ...), ... }
  local ok, a = xpcall(function() return g[name](g, unpack(args, 1, args.n)) end, debug.traceback)
  if not ok then self:_fail(name, a) return nil end
  return a
end

function Host:quit()
  if self.quitting then return end
  self.quitting = true
  if self.game and self.game.quit then pcall(self.game.quit, self.game) end
  local qmGame = self.game -- cpqmem1 (round 2): the game itself goes into the release set (an XD app / its scene)
  self.game = nil
  pcall(function() require("src.colosseum.QuitMem1").release(self, nil, qmGame) end)
  qmGame = nil -- cpqmem1 (round 2) -- cpqmem1: module references to this host / its last field let go (a HEART OF ORRE quit kept ~95 MB + its textures)
  collectgarbage("collect")
  if self.extra.onQuit then return self.extra.onQuit() end
  require("src.core.HostShell").toLauncher()
end

function Host:update(dt)
  if self.quitting then return end
  if not self._panelOff then self._panelOff = select(2, pcall(require, "src.ui.LauncherSecondScreen")); if type(self._panelOff) == "table" then pcall(self._panelOff.dark, true) end -- coordfix panelbg: a second display (AYN Thor) goes dark: Colosseum, Heart of Orre, XD
  elseif type(self._panelOff) == "table" then pcall(self._panelOff.dark) end
  do local p = self:_pad41(); if p and not self.rawPadOwner and not self._speedSub then -- speed1: once a frame -- r41: sticks -> menu D-pad presses (another owner: skipped)
    local g = self.game
    local menu = not (g and g.mode == "viewer") and require("src.colosseum.PadInput41").menuUp(g and (g.screen or g))
    pcall(p.update, p, dt, nil, menu) end end
  self:_call("update", dt)
end

function Host:draw()
  if self.error then return self:_drawError() end
  local A7 = package.loaded["src.colosseum.front.WinAnim7"] or select(2, pcall(require, "src.colosseum.front.WinAnim7")); if type(A7) ~= "table" then A7 = nil end; if A7 then pcall(A7.tick) end -- front r7: the window animations' frame (front/WinAnim7)
  if self.game then self:_call("draw") end
  if A7 then pcall(A7.endFrame) end -- front r7: closing windows replayed over their close animation
end

function Host:_drawError()
  local g = love.graphics
  local w, h = g.getDimensions()
  g.clear(0.12, 0.04, 0.05, 1)
  g.setColor(1, 1, 1, 1)
  local px = math.max(12, math.floor(math.min(w, h) / 40))
  if not (self._errFont and self._errFontPx == px) then self._errFont, self._errFontPx = g.newFont(px), px end -- xbox1: one font, not a new one every frame
  local f = self._errFont
  g.setFont(f)
  local saved = "" -- xbox1: where the crash log is (a console player sends that file)
  pcall(function() local dir, crash = require("src.colosseum.LoadLog").where(); saved = "\n\nSaved to " .. tostring(dir) .. "/" .. tostring(crash) end)
  g.printf("Pokemon Colosseum: " .. tostring(self.error.what) .. "\n\n" .. tostring(self.error.text) .. saved
    .. "\n\nPress any button or tap to go back to the launcher.", 20, 20, w - 40)
end

-- input: forwarded; an error screen leaves on any press
function Host:keypressed(key)
  if self.error then return self:quit() end
  self:_call("keypressed", key)
end
function Host:keyreleased(key) self:_call("keyreleased", key) end
function Host:textinput(t) self:_call("textinput", t) end
function Host:gamepadpressed(j, b)
  if self.error then return self:quit() end
  self:_call("gamepadpressed", j, b)
end
function Host:gamepadreleased(j, b) self:_call("gamepadreleased", j, b) end
function Host:gamepadaxis(j, a, v) self:_call("gamepadaxis", j, a, v) end
-- r41: a pad SDL does not know as a gamepad (generic / DirectInput): its buttons and hat become gamepad
-- events, and any pad's stick moves menu cursors (PadInput41); known gamepads keep their own events
function Host:_pad41()
  if self.error then return nil end
  if not self.pad41 then self.pad41 = require("src.colosseum.PadInput41").new(self) end
  return self.pad41
end
function Host:joystickpressed(j, b) if self.error then return self:quit() end; local p = self:_pad41(); if p and not self.rawPadOwner then p:joystickpressed(j, b) end end
function Host:joystickreleased(j, b) local p = self:_pad41(); if p and not self.rawPadOwner then p:joystickreleased(j, b) end end
function Host:joystickaxis() end
function Host:joystickhat(j, h, d) local p = self:_pad41(); if p and not self.rawPadOwner then p:joystickhat(j, h, d) end end
function Host:joystickremoved() end
function Host:focus(f) self:_call("focus", f) end
function Host:visible(v) self:_call("visible", v) end
function Host:touchpressed(id, x, y)
  if self.error then return end
  self:_call("touchpressed", id, x, y)
end
function Host:touchmoved(id, x, y) self:_call("touchmoved", id, x, y) end
function Host:touchreleased(id, x, y)
  if self.error then return self:quit() end
  self:_call("touchreleased", id, x, y)
end
function Host:wheelmoved(x, y) self:_call("wheelmoved", x, y) end
function Host:resize(w, h) self:_call("resize", w, h) end
-- the mouse reaches touchpressed/moved/released as id "mouse" (main.lua)
function Host:hasPointerScreen() return true end
function Host:mousereleased() end
function Host:restartWithMods() end

return R
