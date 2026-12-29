-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ZELDA SYSTEM MENU: SCROLLING AND A CONTROLS PAGE (round 102).
--
-- Reported: "make sure both Zelda games have a button mapping feature in the
-- menu" and "make the start menu scroll -- some elements appear to not fit
-- the screen". The system menu (guide button / START held / the touch MENU
-- button: RESUME, SAVE, LINK PLAY, SCALE, WIDESCREEN, volumes, the game's own
-- rows, QUIT) was laid out for a landscape window: on a phone held upright, or
-- a small window, rows fell off the bottom and long labels off the side.
--
-- SCROLLING. The panel is never taller than the window: the rows scroll
-- inside it (clipped), the cursor's row is always brought into view, arrows
-- and a bar show there is more, the mouse wheel and a touch / mouse drag
-- scroll, a tap (a press that did not drag) picks a row. The font shrinks
-- until the widest row fits the window's width.
--
-- CONTROLS. One page for both games, over the SAME store the Pokemon / launcher
-- CONTROLS screen writes (options.bindings, src/ui/BindingsMenu.lua; swaps
-- through BindingsMenu.storeBinding, so a captured input that another row
-- holds moves that row to this row's old input -- never two rows on one input,
-- never an empty row). Rows: the d-pad, A, B, L, R, START, SELECT and the
-- runtime's extras (CHAT, ZOOM IN / OUT on the pad). A row arms a capture: the
-- next key, mouse button, pad button, trigger / right-stick direction or raw
-- joystick button becomes its binding; Escape or the guide button cancels,
-- and so does 5 seconds of nothing. SELECT on a row clears it; RESET TO
-- DEFAULTS (asked twice) drops the whole map. The map reaches the game when
-- the page is left (as in BindingsMenu: the menu steers by the live map while
-- it is open) and is saved at once (generation 3's override when the player
-- has one -- ZeldaRuntime's loadOptions / saveOptions).
--
-- In the Zelda runtime the shown map is the whole map: a rebound row loses
-- its default key / button (Input:applyBindings' `replace`), so the old input
-- stops doing the action. What cannot be lost: Escape is always START (never
-- captured, never removed) and the guide button always opens this menu.
--
-- Not bindable (the input layer has no slot for them): a raw stick's hats and
-- axes (they stay the d-pad), the mouse wheel (it scrolls / zooms).

local Input = require("src.core.Input")
local GamepadMap = require("src.core.GamepadMap")

local M = {}

M.CAPTURE_TICKS = 300        -- 5 s at 60 ticks a second
M.NOTE_TICKS = 180
M.DRAG_SLOP = 10             -- px a press may move and still be a tap

-- the rows: BindingsMenu's buttons the Zelda games read (X / Y are Gen 4 only)
local function defs()
  local out = {}
  for _, d in ipairs(require("src.ui.BindingsMenu").BUTTONS) do
    if not d.gen4 then out[#out + 1] = d end
  end
  return out
end
M.defs = defs

-- the primary default of every row, for Input:applyBindings' `replace`
function M.replaceTable()
  local t = {}
  for _, d in ipairs(defs()) do
    t[d.id] = { key = d.key, pad = GamepadMap.defaultPadForAction(d.id) or d.pad }
  end
  return t
end

function M.apply(host)
  local opts = host.options or {}
  Input:applyBindings(opts.bindings, M.replaceTable())
end

-- readable names
local KEY_NAMES = { escape = "ESC", ["return"] = "ENTER", kpenter = "PAD ENTER", backspace = "BKSP",
  space = "SPACE", ["/"] = "/", ["'"] = "'", lshift = "L-SHIFT", rshift = "R-SHIFT", tab = "TAB" }
function M.keyName(k)
  if not k then return "-" end
  local n = tostring(k):match("^mouse(%d+)$")
  if n then return "MOUSE " .. n end
  return KEY_NAMES[k] or tostring(k):upper()
end
local PAD_NAMES = { dpup = "D-UP", dpdown = "D-DOWN", dpleft = "D-LEFT", dpright = "D-RIGHT",
  leftshoulder = "LB", rightshoulder = "RB", leftstick = "L3", rightstick = "R3", guide = "GUIDE",
  triggerleft = "LT", triggerright = "RT", back = "SELECT", start = "START",
  ["rightx+"] = "RS-RIGHT", ["rightx-"] = "RS-LEFT", ["righty+"] = "RS-DOWN", ["righty-"] = "RS-UP" }
function M.padName(p)
  if not p then return "-" end
  local n = tostring(p):match("^joy(%d+)$")
  if n then return "JOY " .. n end
  if p == "a" or p == "b" or p == "x" or p == "y" then
    local ok, l = pcall(GamepadMap.buttonLabel, p)
    return ok and l and tostring(l):upper() or p:upper()
  end
  return PAD_NAMES[p] or tostring(p):upper()
end

function M.bindingText(opts, def)
  local BM = require("src.ui.BindingsMenu")
  local overlay = opts and opts.bindings
  local key = BM.boundKey(overlay, def)
  local keyText = key and M.keyName(key) or (def.keyLabel or "-")
  return keyText .. "  /  " .. M.padName(BM.boundPad(overlay, def))
end

-- ------------------------------------------------------------------- rows
function M.pageRows(host)
  local m = host.menu
  local rows = {}
  for _, d in ipairs(defs()) do
    rows[#rows + 1] = { id = "bind:" .. d.id, label = d.label, value = M.bindingText(host.options, d), def = d }
  end
  rows[#rows + 1] = { id = "reset", label = (m and m.confirmReset) and "RESET ALL? A AGAIN" or "RESET TO DEFAULTS" }
  rows[#rows + 1] = { id = "back", label = "BACK" }
  return rows
end

-- ------------------------------------------------------------- bindings
-- BindingsMenu.storeBinding over a stand-in screen (its swap rule, its store)
function M.store(host, def, slot, value)
  local BM = require("src.ui.BindingsMenu")
  local opts = host.options
  local items = {}
  local mine
  for _, d in ipairs(defs()) do
    local it = { button = d }
    items[#items + 1] = it
    if d.id == def.id then mine = it end
  end
  local before = {}
  for _, d in ipairs(defs()) do before[d.id] = M.bindingText(opts, d) end
  local shim = { capture = mine, items = items, endCapture = function() end,
                 game = { save = { options = opts }, writeOptions = function() if host._saveOptions then host._saveOptions(opts) end end } }
  BM.storeBinding(shim, slot, value)
  local moved
  for _, d in ipairs(defs()) do
    if d.id ~= def.id and M.bindingText(opts, d) ~= before[d.id] then moved = d end
  end
  if moved then
    host.menu.note = string.format("%s TOOK IT; %s IS NOW %s", def.label, moved.label, M.bindingText(opts, moved))
    host.menu.noteT = M.NOTE_TICKS
  end
  return moved
end

function M.clearRow(host, def)
  local opts = host.options
  if opts.bindings and opts.bindings[def.id] then
    opts.bindings[def.id] = nil
    if host._saveOptions then host._saveOptions(opts) end
  end
end

-- an EMPTY map, not nil: the options write folds keys over the file
-- (GenOptions.fold copies the keys present), so a nil would keep the old map
function M.resetAll(host)
  host.options.bindings = {}
  if host._saveOptions then host._saveOptions(host.options) end
  M.apply(host)
end

-- --------------------------------------------------------------- capture
function M.beginCapture(host, def)
  host.menu.capture = { def = def, t = 0 }
end

function M.endCapture(host)
  if host.menu then host.menu.capture = nil end
end

-- one captured input: slot "key" (keys, mouse buttons) or "pad"
function M.captured(host, slot, value)
  local cap = host.menu and host.menu.capture
  if not cap then return end
  if slot == "key" and cap.def.padOnly then
    host.menu.note, host.menu.noteT = cap.def.label .. " TAKES A PAD INPUT ONLY", M.NOTE_TICKS
    return
  end
  M.endCapture(host)
  M.store(host, cap.def, slot, value)
end

-- ---------------------------------------------------------------- layout
local function fontOf(size)
  M._fonts = M._fonts or {}
  size = math.max(8, math.floor(size))
  if not M._fonts[size] then M._fonts[size] = love.graphics.newFont(size) end
  return M._fonts[size]
end

-- every dimension of the panel for `rows` in a w x h window
function M.layout(host, rows, w, h)
  local margin = math.max(6, math.floor(math.min(w, h) * 0.03))
  local maxW = w - margin * 2
  local size = math.max(14, math.min(28, h / 26))
  local f, need
  while true do
    f = fontOf(size)
    need = 0
    for _, r in ipairs(rows) do
      local rw = f:getWidth(r.label) + (r.value and (f:getWidth(r.value) + f:getWidth("   ")) or 0)
      if rw > need then need = rw end
    end
    need = need + 44
    if need <= maxW or size <= 9 then break end
    size = size - 1
  end
  local rowH = math.floor(f:getHeight() * 1.9)
  local pw = math.min(maxW, math.max(math.min(320, maxW), need, f:getWidth("MUSIC VOLUME   7") * 1.9))
  local header = math.floor(rowH * 1.3)
  local footer = math.floor(f:getHeight() * 1.6)
  local full = rowH * #rows
  local listH = math.max(rowH, math.min(full, h - margin * 2 - header - footer))
  local ph = header + listH + footer
  return { f = f, rowH = rowH, px = math.floor((w - pw) / 2), py = math.floor(math.max(margin, (h - ph) / 2)),
           pw = pw, ph = ph, header = header, footer = footer, listH = listH, full = full,
           maxScroll = math.max(0, full - listH) }
end

function M.clampScroll(m, L)
  m.scroll = math.max(0, math.min(L.maxScroll, m.scroll or 0))
end

-- the cursor's row fully in view
function M.ensureVisible(m, L)
  local top = (m.index - 1) * L.rowH
  local bottom = top + L.rowH
  m.scroll = m.scroll or 0
  if top < m.scroll then m.scroll = top end
  if bottom > m.scroll + L.listH then m.scroll = bottom - L.listH end
  M.clampScroll(m, L)
end

-- -------------------------------------------------------------- install
function M.install(R)
  local Host = R.Host
  if not Host or Host._zeldaMenu then return end
  Host._zeldaMenu = true
  Host._saveOptions = function(opts) if R._saveOptions then R._saveOptions(opts) end end

  local rows0 = Host._menuRows
  function Host:_menuRows()
    if self.menu and self.menu.page == "controls" then return M.pageRows(self) end
    if self.menu and self.menu.page == "rando" then return require("src.zelda.ZeldaRando").pageRows(self) end -- r103
    local rows = rows0(self)
    local out = {}
    for _, r in ipairs(rows) do
      -- "BUTTON MAPPING": A Link to the Past already has a CONTROLS row (its cartridge control mode)
      if r.id == "quit" then out[#out + 1] = { id = "rando", label = "ZELDA RANDOMIZER", value = require("src.zelda.ZeldaRando").holder(self.game) and require("src.zelda.ZeldaRando").LABELS[require("src.zelda.ZeldaRando").mode(self.game)] or nil } end -- r103: item drops (ZeldaRando.lua)
      if r.id == "quit" then out[#out + 1] = { id = "controls", label = "BUTTON MAPPING" } end
      out[#out + 1] = r
    end
    return out
  end

  local function leavePage(self)
    local m = self.menu
    local from = m.page == "rando" and "rando" or "controls" -- r103
    if from == "controls" then M.apply(self) end
    m.page, m.capture, m.confirmReset, m.seedDigit = nil, nil, nil, nil
    local rows = self:_menuRows()
    m.index = 1
    for i, r in ipairs(rows) do if r.id == from then m.index = i end end
    m.scroll = nil
    m.wantVisible = true
  end

  local activate0 = Host._menuActivate
  function Host:_menuActivate(row)
    local m = self.menu
    if not m then return end
    if row.id == "controls" then
      m.page, m.index, m.scroll, m.confirmReset = "controls", 1, 0, nil
      return
    elseif row.id == "rando" then -- r103: the ZELDA RANDOMIZER page
      m.page, m.index, m.scroll, m.seedDigit = "rando", 1, 0, nil
      return
    elseif row.id == "back" then return leavePage(self)
    elseif m.page == "rando" then return require("src.zelda.ZeldaRando").activate(self, row)
    elseif row.id == "reset" then
      if m.confirmReset then
        m.confirmReset = nil
        M.resetAll(self)
        m.note, m.noteT = "CONTROLS RESET TO DEFAULTS", M.NOTE_TICKS
      else
        m.confirmReset = true
      end
      return
    elseif row.def then
      return M.beginCapture(self, row.def)
    end
    return activate0(self, row)
  end

  -- r103: left / right on the ZELDA RANDOMIZER page
  local step0 = Host._menuStep
  function Host:_menuStep(row, dir)
    if self.menu and self.menu.page == "rando" then return require("src.zelda.ZeldaRando").step(self, row, dir) end
    return step0(self, row, dir)
  end

  local close0 = Host.closeMenu
  function Host:closeMenu()
    if self.menu and self.menu.page == "controls" then M.apply(self) end
    return close0(self)
  end

  function Host:_menuTick()
    if require("src.achievements.ZeldaHost").listOpen() then return end -- ach4: the achievement list lies over this menu
    local m = self.menu
    if m.noteT then m.noteT = m.noteT - 1; if m.noteT <= 0 then m.note, m.noteT = nil, nil end end
    if m.capture then
      m.capture.t = m.capture.t + 1
      if m.capture.t >= M.CAPTURE_TICKS then
        M.endCapture(self)
        m.note, m.noteT = "NO INPUT: NOTHING CHANGED", M.NOTE_TICKS
      end
      return
    end
    local rows = self:_menuRows()
    local old = m.index
    if Input:wasPressed("up") then m.index = (m.index - 2) % #rows + 1 end
    if Input:wasPressed("down") then m.index = m.index % #rows + 1 end
    m.index = math.max(1, math.min(#rows, m.index))
    if m.index ~= old and rows[m.index].info then -- r103: help lines are passed over
      local d = Input:wasPressed("up") and -1 or 1
      for _ = 1, #rows do
        if not rows[m.index].info then break end
        m.index = (m.index - 1 + d) % #rows + 1
      end
    end
    if m.index ~= old then m.wantVisible = true; m.confirmReset = nil end
    local row = rows[m.index]
    if Input:wasPressed("left") then self:_menuStep(row, -1) end
    if Input:wasPressed("right") then self:_menuStep(row, 1) end
    if Input:wasPressed("a") then self:_menuActivate(row)
    elseif m.page == "controls" and Input:wasPressed("select") and row.def then
      M.clearRow(self, row.def)
    elseif Input:wasPressed("b") or Input:wasPressed("start") then
      if m.page then leavePage(self) else self:closeMenu() end
    end
  end

  function Host:_menuLayout()
    local w, h = love.graphics.getDimensions()
    local rows = self:_menuRows()
    local L = M.layout(self, rows, w, h)
    return rows, L.f, L.rowH, L.px, L.py, L.pw, L.ph, L
  end

  function Host:_drawMenu()
    local g = love.graphics
    local w, h = g.getDimensions()
    local m = self.menu
    g.setColor(0, 0, 0, 0.6)
    g.rectangle("fill", 0, 0, w, h)
    local rows, f, rowH, px, py, pw, ph, L = self:_menuLayout()
    if m.wantVisible then M.ensureVisible(m, L); m.wantVisible = nil end
    M.clampScroll(m, L)
    self._menuL = L
    g.setColor(0.10, 0.12, 0.18, 0.96)
    g.rectangle("fill", px, py, pw, ph, 12, 12)
    g.setFont(f)
    g.setColor(0.95, 0.8, 0.35)
    local title = (self.info and self.info.label or self.version or "")
    if m.page == "controls" then title = "CONTROLS" end
    if m.page == "rando" then title = "ZELDA RANDOMIZER" end
    g.print(title, px + 20, py + (L.header - f:getHeight()) / 2)
    if m.page == "controls" then
      local sub = "KEY  /  PAD"
      g.setColor(0.7, 0.75, 0.85)
      g.print(sub, px + pw - 22 - f:getWidth(sub), py + (L.header - f:getHeight()) / 2)
    end
    local top = py + L.header
    self._menuRects = {}
    g.setScissor(px, top, pw, L.listH)
    for i, row in ipairs(rows) do
      local ry = top + (i - 1) * rowH - m.scroll
      if ry + rowH > top and ry < top + L.listH then
        local sel = m.index == i
        if sel then
          g.setColor(1, 1, 1, 0.12)
          g.rectangle("fill", px + 10, ry + 2, pw - 20, rowH - 4, 8, 8)
        end
        g.setColor(1, 1, 1, sel and 1 or 0.8)
        g.print(row.label, px + 22, ry + (rowH - f:getHeight()) / 2)
        if row.value then
          local vw = f:getWidth(row.value)
          g.print(row.value, px + pw - 22 - vw, ry + (rowH - f:getHeight()) / 2)
        end
        local y0, y1 = math.max(ry, top), math.min(ry + rowH, top + L.listH)
        self._menuRects[#self._menuRects + 1] = { x = px + 10, y = y0, w = pw - 20, h = y1 - y0, row = row, index = i }
      end
    end
    g.setScissor()
    -- the scroll hint: arrows and a bar
    if L.maxScroll > 0 then
      local cx = px + pw - 12
      local a = math.max(5, math.floor(f:getHeight() * 0.35))
      g.setColor(0.95, 0.8, 0.35, 0.9)
      if m.scroll > 0 then g.polygon("fill", cx - a, top + a + 2, cx + a, top + a + 2, cx, top + 2) end
      if m.scroll < L.maxScroll then
        local by = top + L.listH
        g.polygon("fill", cx - a, by - a - 2, cx + a, by - a - 2, cx, by - 2)
      end
      local barH = math.max(12, L.listH * L.listH / L.full)
      local barY = top + (L.listH - barH) * (m.scroll / L.maxScroll)
      g.setColor(1, 1, 1, 0.35)
      g.rectangle("fill", px + pw - 5, barY, 3, barH)
    end
    -- the footer: a note, or the keys of this page
    local fy = top + L.listH + (L.footer - f:getHeight()) / 2
    local foot
    if m.note then foot = m.note
    elseif m.page == "controls" then foot = "A: REBIND   SELECT: CLEAR   B: BACK"
    elseif m.page == "rando" then foot = require("src.zelda.ZeldaRando").FOOT
    else foot = "A: CHOOSE   B: RESUME" end
    g.setColor(0.75, 0.8, 0.9, 0.9)
    local fw = f:getWidth(foot)
    local sx = math.min(1, (pw - 24) / math.max(1, fw))
    g.print(foot, px + 12 + math.max(0, (pw - 24 - fw * sx) / 2), fy, 0, sx, 1)
    -- the capture prompt
    if m.capture then
      local d = m.capture.def
      local lines = { "PRESS THE NEW INPUT FOR " .. d.label,
                      d.padOnly and "(A PAD BUTTON, TRIGGER OR STICK)" or "KEY, MOUSE OR PAD BUTTON",
                      string.format("ESC / GUIDE: CANCEL   %d", math.ceil((M.CAPTURE_TICKS - m.capture.t) / 60)) }
      local bw = 0
      for _, s in ipairs(lines) do bw = math.max(bw, f:getWidth(s)) end
      bw = math.min(w - 16, bw + 40)
      local bh = f:getHeight() * (#lines + 1.2)
      local bx, by = (w - bw) / 2, (h - bh) / 2
      g.setColor(0.05, 0.06, 0.1, 0.97)
      g.rectangle("fill", bx, by, bw, bh, 10, 10)
      g.setColor(0.95, 0.8, 0.35)
      g.rectangle("line", bx, by, bw, bh, 10, 10)
      for i, s in ipairs(lines) do
        local sw = f:getWidth(s)
        local s2 = math.min(1, (bw - 16) / math.max(1, sw))
        g.setColor(1, 1, 1, i == 1 and 1 or 0.8)
        g.print(s, bx + (bw - sw * s2) / 2, by + f:getHeight() * (i - 0.4), 0, s2, 1)
      end
    end
    g.setColor(1, 1, 1, 1)
  end

  -- the wheel scrolls the menu
  local wheel0 = Host.wheelmoved
  function Host:wheelmoved(x, y)
    if self.menu and not self.link then
      local L = self._menuL
      if L and not self.menu.capture then
        self.menu.scroll = (self.menu.scroll or 0) - (y or 0) * L.rowH
        M.clampScroll(self.menu, L)
      end
      return
    end
    return wheel0(self, x, y)
  end

  -- touch / mouse: drag scrolls, a tap picks
  local tp0, tm0, tr0 = Host.touchpressed, Host.touchmoved, Host.touchreleased
  function Host:touchpressed(id, x, y)
    if self.menu and not self.link and not self.error then
      if self.menu.capture then return end
      self.menu.drag = { id = id, x = x, y = y, scroll = self.menu.scroll or 0, moved = false }
      return
    end
    return tp0(self, id, x, y)
  end
  function Host:touchmoved(id, x, y)
    local d = self.menu and self.menu.drag
    if d and d.id == id then
      if math.abs(y - d.y) > M.DRAG_SLOP or math.abs(x - d.x) > M.DRAG_SLOP then d.moved = true end
      if d.moved and self._menuL then
        self.menu.scroll = d.scroll - (y - d.y)
        M.clampScroll(self.menu, self._menuL)
      end
      return
    end
    return tm0(self, id, x, y)
  end
  local function inRect(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end
  function Host:touchreleased(id, x, y)
    local m = self.menu
    local d = m and m.drag
    if d and d.id == id then
      m.drag = nil
      if d.moved then return end
      local L = self._menuL
      for _, r in ipairs(self._menuRects or {}) do
        if inRect(r, x, y) then
          m.index = r.index
          m.confirmReset = (r.row.id == "reset") and m.confirmReset or nil
          self:_menuActivate(r.row)
          return
        end
      end
      if L and not inRect({ x = L.px, y = L.py, w = L.pw, h = L.ph }, x, y) then
        if m.page then leavePage(self) else self:closeMenu() end
      end
      return
    end
    return tr0(self, id, x, y)
  end

  -- the capture takes the next input before Input sees it
  local kp0 = Host.keypressed
  function Host:keypressed(key)
    local m = self.menu
    if m and m.capture then
      if key == "escape" then M.endCapture(self) else M.captured(self, "key", key) end
      return
    end
    return kp0(self, key)
  end
  local gp0 = Host.gamepadpressed
  function Host:gamepadpressed(joystick, button)
    local m = self.menu
    if m and m.capture then
      if button == "guide" then M.endCapture(self) else M.captured(self, "pad", button) end
      return
    end
    return gp0(self, joystick, button)
  end
  local ga0 = Host.gamepadaxis
  function Host:gamepadaxis(joystick, axis, value)
    local m = self.menu
    if m and m.capture then
      -- a trigger or a right-stick direction going down (Input.AXIS_BUTTONS)
      local ok, list = pcall(Input.axisTransitions, Input, axis, tonumber(value) or 0)
      for _, t in ipairs(ok and list or {}) do
        if t[2] then M.captured(self, "pad", t[1]); break end
      end
      return
    end
    return ga0(self, joystick, axis, value)
  end
  local jp0 = Host.joystickpressed
  function Host:joystickpressed(joystick, button)
    local m = self.menu
    if m and m.capture then
      -- a stick SDL knows as a gamepad answers on the gamepad path
      if not GamepadMap.ignoreRawForJoystick(joystick) then M.captured(self, "pad", "joy" .. tostring(button)) end
      return
    end
    return jp0(self, joystick, button)
  end

  -- mouse buttons: bindable as keys named "mouse<n>" (main.lua's
  -- love.mousepressed / mousereleased call this for a real mouse)
  function Host:mouseButton(button, down)
    local m = self.menu
    if m and m.capture then
      if down then M.captured(self, "key", "mouse" .. tostring(button)) end
      return true
    end
    if self.menu or self.link or self.error then return false end
    if down then Input:keypressed("mouse" .. tostring(button)) else Input:keyreleased("mouse" .. tostring(button)) end
    return false
  end
end

return M
