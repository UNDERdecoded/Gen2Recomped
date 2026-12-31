-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S QUIT BUTTON (LAUNCHER-QUIT-1, a user request). -- quit1
--
-- The launcher had no way out but the window's close box - which a phone, a
-- handheld in full screen or a TV has not got. This adds one:
--
--   * a QUIT row as the sidebar rail's last row, under Settings (a hairline
--     between), drawn like the section rows (an icon, the label; the icon
--     alone on the narrow rail). The rail's foot (donate chip, TiltRips
--     code) keeps clear of it. Mouse / touch tap it; a controller's pointer
--     + A taps it like every other row.
--   * Esc on a top-level page (nothing to go back to, no popup open) asks
--     the same question.
--   * the question is a card over the launcher in its own style: "Quit?",
--     QUIT / CANCEL, the cursor on CANCEL. Left / right (D-pad) move it,
--     Enter / A picks, Esc / B cancels; both buttons are tappable.
--   * QUIT: the save writers are waited for first (QuitFlush56.flushAll: the
--     Colosseum / COLOSSEUM+ / XD writers a game left queued; "SAVING..."
--     shows while they run), then love.event.quit - main.lua's love.quit then
--     runs its whole orderly shutdown (save-open markers, Discord, port maps,
--     the worker threads). On Android that closes the activity (LOVE ends
--     its SDL activity on quit). iOS: Apple's rules say an app does not
--     quit itself - the row is not drawn and Esc does nothing there.
--
-- Installed by LauncherSidebar.install (before the cloud sign-in popup, which
-- stays the topmost). Nothing here reads game data.

local Strings = require("src.core.Strings")

local Q = {}
Q.FLUSH_SECONDS = 60
Q.stats = { asked = 0, cancelled = 0, quit = 0 }

-- may this platform quit itself? (iOS: no - App Store rule)
function Q.allowed()
  local os = love and love.system and love.system.getOS and love.system.getOS()
  return os ~= "iOS"
end

-- the real quit: writers flushed, then LOVE's quit event (love.quit does the rest)
function Q.quitNow()
  Q.stats.quit = Q.stats.quit + 1
  pcall(function() require("src.core.Logger").info("quit1: launcher QUIT") end)
  local QF = package.loaded["src.colosseum.field.QuitFlush56"]
  if QF then
    if QF.pending and (QF.pending() or 0) > 0 and QF.drawSaving then pcall(QF.drawSaving) end
    pcall(QF.flushAll, Q.FLUSH_SECONDS)
  end
  if Q.onQuit then return Q.onQuit() end -- tests
  if love and love.event and love.event.quit then love.event.quit() end
end

function Q.install(RI)
  if RI._quit1Installed then return end
  RI._quit1Installed = true
  local U = RI._ui
  local col, inside, fillGradRounded = U.col, U.inside, U.fillGradRounded
  local function PAL() return RI.palette() end

  local fonts = {}
  local function font(px)
    px = math.max(8, math.floor(px + 0.5))
    if not fonts[px] then
      local okP, path = pcall(function() return require("src.translation.Service").launcherFont end)
      fonts[px] = (okP and path) and love.graphics.newFont(path, px) or love.graphics.newFont(px)
    end
    return fonts[px]
  end

  -- the power symbol, in the rail icons' stroke
  local function powerIcon(cx, cy, r, s)
    local g = love.graphics
    g.setLineWidth(math.max(1, 2 * s))
    g.arc("line", "open", cx, cy + r * 0.08, r * 0.78, -math.pi / 2 + 0.75, 3 * math.pi / 2 - 0.75)
    g.line(cx, cy - r, cx, cy - r * 0.05)
    g.setLineWidth(1)
  end
  Q.powerIcon = powerIcon

  function RI:_q1Open()
    if not Q.allowed() then return false end
    self._quit1 = { sel = 2, t0 = love.timer and love.timer.getTime() or 0 }
    Q.stats.asked = Q.stats.asked + 1
    return true
  end
  function RI:_q1Cancel() self._quit1 = nil; Q.stats.cancelled = Q.stats.cancelled + 1 end
  function RI:_q1Pick()
    local q = self._quit1
    if not q then return end
    if q.sel == 1 then q.quitting = true; return Q.quitNow() end
    return self:_q1Cancel()
  end

  -- a top-level page with no popup over it: Esc may ask to quit
  function RI:_q1TopLevel()
    if not self.sidebarMode or self.workState == "working" then return false end
    if self._rename or self._indexPrompt or self._modConfirm or self._modVersions or self._modReleaseNotes
      or self._findDetails or self._genMenuOpen or self._findSearchFocus or self._modSearchFocus
      or self._gcSave or self._achReset or self._hidGames or self._coloPlus or self._cloudFlow or self.pickPending then return false end
    local sec = self.section
    if sec == "games" then return self.gamesView == "consoles" end
    if sec == "tools" then return self.toolFlow == nil end
    return sec == "news" or sec == "mods"
  end

  -- THE ROW, the rail's last
  local origRail = RI._sbDrawRail
  RI._sbDrawRail = function(self, x, y, w, h, s, compact, ...)
    local r0 = origRail(self, x, y, w, h, s, compact, ...)
    self._sbQuit = nil
    if not Q.allowed() then return r0 end
    local P, g = PAL(), love.graphics
    local rowH = (compact and 54 or 46) * s
    -- the last row of the rail, under the sections (a hairline between); the foot (donate chip, TiltRips
    -- code) is laid out against navBottom, so moving that down keeps it clear of the row
    local rail = self._sbRail
    local ry = (rail and rail.navBottom or (y + 14 * s)) + 8 * s
    if rail then rail.navBottom = ry + rowH end
    local r = { x = x + 8 * s, y = ry, width = w - 16 * s, height = rowH - 6 * s, pinned = true, id = "quit1" }
    local hot = self:_hover(r)
    col(P.cardBorder, 0.25)
    g.rectangle("fill", r.x + 6 * s, r.y - 4 * s, r.width - 12 * s, math.max(1, s))
    if hot then col(P.chooseTop or P.white, 0.16); g.rectangle("fill", r.x, r.y, r.width, r.height, 10 * s, 10 * s) end
    col(hot and P.ink or P.warning, hot and 1 or 0.85)
    local ir = 10 * s
    if compact then
      powerIcon(r.x + r.width / 2, r.y + r.height / 2, ir, s)
    else
      powerIcon(r.x + 22 * s, r.y + r.height / 2, ir, s)
      g.setFont(self.tabLabelFont or self.hintFont)
      g.print(Strings("Quit"), r.x + 44 * s, r.y + (r.height - g.getFont():getHeight()) / 2)
    end
    self._sbQuit = r
    return r0
  end

  local function button(self, x, y, w, h, label, kind, sel, s)
    local P, g = PAL(), love.graphics
    local r = { x = x, y = y, width = w, height = h, pinned = true }
    local hot = self:_hover(r) or sel
    local rad = 10 * s
    if kind == "quit" then
      fillGradRounded(x, y, w, h, rad, P.chooseTop, P.chooseBot or P.chooseTop, hot and 1 or 0.7, hot and 1 or 0.7)
      col(P.white)
    else
      col(P.disabled or P.white, hot and 0.55 or 0.3)
      g.rectangle("fill", x, y, w, h, rad, rad)
      col(P.ink)
    end
    if sel then
      g.setLineWidth(math.max(1, 2 * s)); col(P.gold or P.white, 0.95)
      g.rectangle("line", x - 3 * s, y - 3 * s, w + 6 * s, h + 6 * s, rad + 2 * s, rad + 2 * s)
      g.setLineWidth(1)
      col(kind == "quit" and P.white or P.ink)
    end
    local f = font(17 * s)
    g.setFont(f)
    g.printf(Strings(label), x, y + (h - f:getHeight()) / 2, w, "center")
    return r
  end

  -- THE QUESTION, over everything below it
  local origDraw = RI.draw
  RI.draw = function(self, ...)
    local r0 = origDraw(self, ...)
    local q = self._quit1
    if not q then self._q1 = nil; return r0 end
    local s, P, g = self._s or 1, PAL(), love.graphics
    local W, H = g.getDimensions()
    g.push("all")
    g.origin(); g.setScissor()
    col(P.bgBot, 0.78)
    g.rectangle("fill", 0, 0, W, H)
    local sx, sy, sw, sh = 0, 0, W, H
    local okSA, ax, ay, aw, ah = pcall(function() return require("src.core.SafeArea").rect() end)
    if okSA and type(aw) == "number" and aw > 0 and type(ah) == "number" and ah > 0 then sx, sy, sw, sh = ax, ay, aw, ah end
    s = math.min(s, sw / 400, sh / 320)
    local dw, dh = math.min(sw - 24 * s, 460 * s), 196 * s
    local dx, dy = sx + (sw - dw) / 2, sy + (sh - dh) / 2
    local rr = 16 * s
    fillGradRounded(dx, dy, dw, dh, rr, P.slotBg or P.bgTop, P.slotBg or P.bgBot, 0.97, 0.97)
    g.setLineWidth(math.max(1, 1.5 * s)); col(P.gold or P.cardBorder, 0.7)
    g.rectangle("line", dx, dy, dw, dh, rr, rr)
    g.setLineWidth(1)
    col(P.ink); powerIcon(dx + 34 * s, dy + 40 * s, 13 * s, s)
    g.setFont(font(24 * s)); col(P.ink)
    g.print(Strings("Quit?"), dx + 58 * s, dy + 40 * s - font(24 * s):getHeight() / 2)
    g.setFont(font(16 * s)); col(P.detail or P.ink)
    g.printf(q.quitting and Strings("Closing...") or Strings("Close Retro Recomped now?"), dx + 24 * s, dy + 74 * s, dw - 48 * s, "left")
    local gap, bh = 14 * s, 50 * s
    local bw = (dw - 48 * s - gap) / 2
    local by = dy + dh - 24 * s - bh
    local quitR = button(self, dx + 24 * s, by, bw, bh, "QUIT", "quit", q.sel == 1, s)
    local cancelR = button(self, dx + 24 * s + bw + gap, by, bw, bh, "CANCEL", "cancel", q.sel == 2, s)
    g.pop()
    self._q1 = { quit = quitR, cancel = cancelR }
    q.rects, q.guard = { quitR, cancelR }, true; require("src.import.PopupPointer").follow(self, q) -- ptr1
    return r0
  end

  local origPress = RI.mousepressed
  RI.mousepressed = function(self, x, y, button, ...)
    if self._quit1 then
      local q1 = self._q1
      if q1 and inside(q1.quit, x, y) then self._quit1.sel = 1; return self:_q1Pick() end
      if q1 and inside(q1.cancel, x, y) then return self:_q1Cancel() end
      return -- the card takes every press while it is up
    end
    if self.sidebarMode and self._sbQuit and (button == nil or button == 1) and inside(self._sbQuit, x, y)
      and not (self._cloudFlow or self._gcSave or self._coloPlus) then
      return self:_q1Open()
    end
    return origPress(self, x, y, button, ...)
  end

  local MOVE = { left = true, right = true, up = true, down = true, tab = true, a = true, d = true }
  local origKey = RI.keypressed
  RI.keypressed = function(self, key, ...)
    local q = self._quit1
    if q then
      if q.quitting then return end
      if MOVE[key] then q.sel = q.sel == 1 and 2 or 1
      elseif key == "return" or key == "kpenter" or key == "space" then self:_q1Pick()
      elseif key == "escape" or key == "backspace" then self:_q1Cancel() end
      return
    end
    if key == "escape" and Q.allowed() and self:_q1TopLevel() then return self:_q1Open() end
    return origKey(self, key, ...)
  end

  if RI.gamepadpressed then
    local origPad = RI.gamepadpressed
    RI.gamepadpressed = function(self, joy, button, ...)
      local q = self._quit1
      if not q then return origPad(self, joy, button, ...) end
      if q.quitting then return end
      local okM, GM = pcall(require, "src.core.GamepadMap")
      local action = okM and GM.mapGamepadButton and GM.mapGamepadButton(button) or button
      if button == "dpleft" or button == "dpright" or button == "dpup" or button == "dpdown" then q.sel = q.sel == 1 and 2 or 1
      elseif action == "a" or button == "start" then self:_q1Pick()
      elseif action == "b" or button == "back" then self:_q1Cancel() end
    end
  end

  for _, name in ipairs({ "wheelmoved", "textinput" }) do
    if RI[name] then
      local orig = RI[name]
      RI[name] = function(self, ...)
        if self._quit1 then return end
        return orig(self, ...)
      end
    end
  end
end

return Q
