-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S ONLINE HUB WITHOUT A MOUSE (Colosseum online round 7).
--
-- LauncherHubScreen draws buttons as click rectangles (self.rects, each
-- with its label); the launcher drives them with a mouse, a touch, or a
-- pad's virtual cursor (RomImporter: d-pad / stick move it, A clicks). Two
-- gaps, closed here by wrapping the screen's methods at run time (one
-- anchored line at the end of LauncherHubScreen.lua installs this):
--
--   * KEYBOARD ONLY: arrows / Tab / Shift+Tab walk a focus ring over the
--     page's buttons (in reading order), Enter / Space press the focused
--     one, Esc goes back (the screen's own). Typing into the code field
--     works as before once it is pressed.
--   * PAD TEXT: while a field is being typed and a pad is in use (the
--     launcher's pad cursor is up, or a joystick is connected), an on-screen
--     keyboard is drawn under the page: its keys are ordinary buttons, so
--     the pad cursor + A types them (A-Z 0-9 - and DEL / CLEAR / OK; the
--     code field's own charset).
-- No game data in this file.

local M = {}
M.KEYS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-"
M.COLS = 10

local function utf8Pop(s)
  local ok, utf8 = pcall(require, "utf8")
  local off = ok and utf8.offset(s, -1) or #s
  return off and s:sub(1, off - 1) or ""
end

-- the focusable buttons in reading order (rows by y, then x)
function M.order(rects)
  local list = {}
  for i, r in ipairs(rects or {}) do if r.fn and r.w and r.h and r.w > 4 and r.h > 4 then list[#list + 1] = { i = i, r = r } end end
  table.sort(list, function(a, b)
    local ay, by = a.r.y + a.r.h / 2, b.r.y + b.r.h / 2
    if math.abs(ay - by) > math.min(a.r.h, b.r.h) / 2 then return ay < by end
    return a.r.x < b.r.x
  end)
  return list
end

-- a pad in use? (the launcher's own pad cursor, or a connected joystick)
function M.padInUse(scr)
  local host = scr and scr.host
  if host and host._padCursorActive then return true end
  local ok, n = pcall(function() return love.joystick.getJoystickCount() end)
  return ok and (n or 0) > 0
end

function M.install(S)
  if S._hubKeys7 then return end
  S._hubKeys7 = true
  local oDraw, oKey = S.draw, S.keypressed

  function S:draw(x, y, w, h, opts)
    local used = oDraw(self, x, y, w, h, opts)
    local ok, err = pcall(M.drawExtras, self, x, y, w, h)
    if not ok then self._hubKeys7Err = tostring(err) end
    return used
  end

  function S:keypressed(key)
    if not self.editing then
      local used = M.key(self, key)
      if used then return true end
    end
    return oKey(self, key)
  end
end

-- the focus ring and (pad + typing) the on-screen keyboard
function M.drawExtras(self, x, y, w, h)
  local g = love.graphics
  if self.editing and M.padInUse(self) then M.drawKeyboard(self, x, y, w, h) end
  local list = M.order(self.rects)
  if self.focus7 and #list > 0 then
    self.focus7 = math.max(1, math.min(#list, self.focus7))
    local r = list[self.focus7].r
    g.push("all")
    g.setColor(1, 0.86, 0.35, 1)
    g.setLineWidth(math.max(2, 3 * (self.s or 1)))
    g.rectangle("line", r.x - 3, r.y - 3, r.w + 6, r.h + 6, 10, 10)
    g.pop()
    self.focusLabel7, self.focusRect7 = r.label, r
  end
end

-- the keyboard's keys as the page's own buttons (the pad cursor clicks them)
function M.drawKeyboard(self, x, y, w, h)
  local e = self.editing
  local s = self.s or 1
  local cols = M.COLS
  local bw = (w - (cols - 1) * 6 * s) / cols
  local bh = 40 * s
  local rows = math.ceil(#M.KEYS / cols) + 1
  local top = y + h - rows * (bh + 6 * s) - 10 * s
  local g = love.graphics
  g.push("all")
  g.setColor(0.04, 0.05, 0.08, 0.92)
  g.rectangle("fill", x - 6 * s, top - 34 * s, w + 12 * s, rows * (bh + 6 * s) + 40 * s, 12 * s, 12 * s)
  g.setColor(1, 0.86, 0.35, 1)
  g.setFont(self.f and self.f.small or g.getFont())
  g.print("PAD KEYBOARD: move the pointer, A types. OK when done.", x, top - 28 * s)
  g.pop()
  for i = 1, #M.KEYS do
    local ch = M.KEYS:sub(i, i)
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    self:button(x + c * (bw + 6 * s), top + r * (bh + 6 * s), bw, bh, ch, function()
      if #e.text < (e.max or 64) then e.text = e.text .. ch; if e.live then e.live(e.text) end end
    end)
  end
  local r = math.ceil(#M.KEYS / cols)
  local ww = (w - 12 * s) / 3
  self:button(x, top + r * (bh + 6 * s), ww, bh, "DEL", function() e.text = utf8Pop(e.text); if e.live then e.live(e.text) end end)
  self:button(x + ww + 6 * s, top + r * (bh + 6 * s), ww, bh, "CLEAR", function() e.text = ""; if e.live then e.live(e.text) end end)
  self:button(x + 2 * (ww + 6 * s), top + r * (bh + 6 * s), ww, bh, "OK", function()
    local submit = e.submit
    self:commitEdit()
    if submit then submit() end
  end, "good")
  -- the keys stay pressable while typing (the screen ends a typing turn on a click elsewhere)
  for k = #self.rects - #M.KEYS - 2, #self.rects do if self.rects[k] then self.rects[k].fieldId = e.id end end
end

-- a key with nothing being typed: the focus ring
function M.key(self, key)
  local list = M.order(self.rects)
  if #list == 0 then return false end
  local shift = love.keyboard and love.keyboard.isDown and love.keyboard.isDown("lshift", "rshift")
  local d
  if key == "down" or key == "right" or (key == "tab" and not shift) then d = 1
  elseif key == "up" or key == "left" or (key == "tab" and shift) then d = -1 end
  if d then
    if not self.focus7 then self.focus7 = d > 0 and 1 or #list
    else self.focus7 = ((self.focus7 - 1 + d) % #list) + 1 end
    return true
  end
  if (key == "return" or key == "kpenter" or key == "space") and self.focus7 then
    local it = list[math.max(1, math.min(#list, self.focus7))]
    if it and it.r.fn then
      local page, picker = self.page, self.picker
      it.r.fn()
      -- a new page (or the game picker) starts at its first button
      if self.page ~= page or self.picker ~= picker then self.focus7 = 1 end
      return true
    end
  end
  return false
end

return M
