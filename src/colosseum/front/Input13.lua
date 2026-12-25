-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- FRONT ROUND 13: THE INPUT LAYER IN FRONT OF THE WHOLE GAME (installed last
-- by ColosseumRuntime.boot, so it is the OUTERMOST wrap of the host's input
-- callbacks: every module behind it - online, the front end, the field,
-- battles, COLOSSEUM+ and the bike - sees the remapped input).
--
--   * button mapping (front/Remap13): a pad button / trigger, a key or a
--     touch button is turned into the function it is mapped to before the
--     game sees it - events (gamepadpressed / released, the trigger axes,
--     keypressed / released) AND polled reads: love.joystick.getJoysticks
--     answers with stand-ins for the real pads whose isGamepadDown /
--     getGamepadAxis follow the mapping, and love.keyboard.isDown answers a
--     port key by the key bound to its function. Only while a mapping is not
--     the default (else the real objects / function, untouched).
--   * the GameCube-style touch overlay (front/Touch13): its presses are a
--     virtual pad's (listed by getJoysticks while the overlay can show), its
--     stick that pad's left stick, L / R its triggers.
--   * the input mode is ROAD r9's switch (src/colosseum/ColoInput9: the last
--     device used; touchUi() = touch controls on screen): the overlay shows
--     while it says touch and lets go of every finger when it changes away.
--     Not duplicated here; the only addition: with the overlay FORCED on a
--     desktop (POKEPORT_TOUCH=1 / COLO_TOUCH=1, for testing) the mouse counts
--     as a touch.
--   * the OPTIONS hub (ui/colosseum/GfxOptions) gets a BUTTON MAPPING row on
--     its CONTROLS page that opens front/RemapScreen13 (patched from here,
--     the hub's file is not edited).
--   * M.capture(kind, name): while set, raw presses go to it (the mapping
--     screen's "press the new button") and nowhere else.

local Remap = require("src.colosseum.front.Remap13")
local Touch = require("src.colosseum.front.Touch13")

local M = {}
M.stats = { padMapped = 0, keyMapped = 0, touchDown = 0, modeChanges = 0 }
M.capture = nil      -- function(kind, name) -> true while the mapping screen waits for a press
M.current = nil      -- the installed layer (one host at a time)

-- ---- the virtual (touch) pad -----------------------------------------------------------------------
local VPad = {}
VPad.__index = VPad
function M.newVPad()
  return setmetatable({ btn = {}, axes = { leftx = 0, lefty = 0, rightx = 0, righty = 0, triggerleft = 0, triggerright = 0 } }, VPad)
end
function VPad:isGamepad() return true end
function VPad:isConnected() return true end
function VPad:getID() return 9013, 9013 end
function VPad:getInstanceID() return 9013 end
function VPad:getName() return "Touch controls" end
function VPad:getGUID() return "touch13" end
function VPad:getDeviceInfo() return 0, 0, 0 end
function VPad:isGamepadDown(...)
  for i = 1, select("#", ...) do if (self.btn[select(i, ...)] or 0) > 0 then return true end end
  return false
end
function VPad:getGamepadAxis(a) return self.axes[a] or 0 end
function VPad:getAxisCount() return 0 end
function VPad:getAxis() return 0 end
function VPad:getAxes() return end
function VPad:getButtonCount() return 0 end
function VPad:getHatCount() return 0 end
function VPad:getHat() return "c" end
function VPad:isDown() return false end
function VPad:isVibrationSupported() return false end
function VPad:setVibration() return false end
function VPad:getVibration() return 0, 0 end
function VPad:getGamepadMapping() return nil end
function VPad:getGamepadMappingString() return nil end
function VPad:release() return false end
function VPad:type() return "Joystick" end
function VPad:typeOf(t) return t == "Joystick" or t == "Object" end
M.VPad = VPad

-- ---- stand-ins for the real pads (only while the pad mapping is not the default) ----------------------
local proxies = setmetatable({}, { __mode = "k" })
local function proxyOf(j)
  local p = proxies[j]
  if p then return p end
  p = setmetatable({ _real = j }, { __index = function(t, k)
    local v = j[k]
    if type(v) == "function" then
      local f = function(_, ...) return v(j, ...) end
      rawset(t, k, f)
      return f
    end
    return v
  end })
  function p.isGamepadDown(_, ...)
    local t = Remap.t
    for i = 1, select("#", ...) do
      local fn = select(i, ...)
      local phys = t and t.padOf[fn] or fn
      if Remap.TRIGGERS[phys] then
        local ok, v = pcall(j.getGamepadAxis, j, phys)
        if ok and (v or 0) > 0.5 then return true end
      elseif Remap.BY_ID[fn] then
        local ok, d = pcall(j.isGamepadDown, j, phys)
        if ok and d then return true end
      else
        local ok, d = pcall(j.isGamepadDown, j, fn)
        if ok and d then return true end
      end
    end
    return false
  end
  function p.getGamepadAxis(_, a)
    local t = Remap.t
    if Remap.TRIGGERS[a] and t then
      local phys = t.padOf[a] or a
      if Remap.TRIGGERS[phys] then return j:getGamepadAxis(phys) end
      return j:isGamepadDown(phys) and 1 or 0
    end
    return j:getGamepadAxis(a)
  end
  proxies[j] = p
  return p
end
M.proxyOf = proxyOf

-- ---- the layer ------------------------------------------------------------------------------------
local function CI9() local ok, m = pcall(require, "src.colosseum.ColoInput9"); return ok and type(m) == "table" and m or nil end
M.CI9 = CI9
local function forced() local e = os.getenv("POKEPORT_TOUCH") or os.getenv("COLO_TOUCH"); return e == "1" end
M.forced = forced

-- is the overlay on screen now?
M.holds = {} -- build10: [name] = function() -> true while a full-screen touch menu is up (the overlay hides; its taps go to the menu)
function M.overlayShown()
  local cur = M.current
  if not (cur and cur.touchWanted) then return false end
  for _, h in pairs(M.holds) do local okH, on = pcall(h); if okH and on then return false end end -- build10
  local okP, prof = pcall(function() return cur.touch:profile() end)
  if okP and prof and prof.enabled == false then return false end
  local ci = CI9()
  if not ci then return true end
  if forced() then return ci.current() == "touch" or ci.mode == nil end
  return ci.touchUi()
end
-- is the overlay possible at all here (phone / forced)? (getJoysticks lists the touch pad then)
function M.overlayActive()
  local cur = M.current
  return cur ~= nil and cur.touchWanted == true
end

function M.install(host)
  if not host or host._input13 then return end
  host._input13 = true
  local self = { host = host, vpad = M.newVPad(), padAxisDown = {}, keyHeld = {} }
  M.current = self
  M.capture = nil
  Remap.load()
  self.touchWanted = Touch.wants()
  do local ci = CI9(); if ci and ci.onChange and not M._ci9 then M._ci9 = true
    -- (deferred to the next update: PadInput41 turns the touch stick into D-pad presses through the host's OUTER
    -- gamepadpressed, which ColoInput9 counts as a pad; the press reaches the layer below and puts "touch" back)
    ci.onChange(function(dev) local cur = M.current; if cur and dev ~= "touch" then cur.pendingReset = true end end) end end
  local o = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "keyreleased", "gamepadpressed", "gamepadreleased", "gamepadaxis",
    "touchpressed", "touchmoved", "touchreleased", "focus", "quit" }) do o[k] = host[k] end
  self.o = o

  -- the virtual pad's presses reach the game through the layer's inner side
  local vp = self.vpad
  local function padDown(fn)
    if Remap.TRIGGERS[fn] then vp.axes[fn] = 1; if o.gamepadaxis then o.gamepadaxis(host, vp, fn, 1) end; return end
    vp.btn[fn] = (vp.btn[fn] or 0) + 1
    if vp.btn[fn] == 1 then o.gamepadpressed(host, vp, fn) end
  end
  local function padUp(fn)
    if Remap.TRIGGERS[fn] then vp.axes[fn] = 0; if o.gamepadaxis then o.gamepadaxis(host, vp, fn, 0) end; return end
    local n = (vp.btn[fn] or 0) - 1
    if n <= 0 then vp.btn[fn] = nil; if o.gamepadreleased then o.gamepadreleased(host, vp, fn) end else vp.btn[fn] = n end
  end
  self.padDown, self.padUp = padDown, padUp
  self.touch = Touch.new({
    down = function(fn) M.stats.touchDown = M.stats.touchDown + 1; padDown(fn) end,
    up = padUp,
    axis = function(a, v) vp.axes[a] = v; if o.gamepadaxis then pcall(o.gamepadaxis, host, vp, a, v) end end,
    plus = function() return host.plus ~= nil end,
  })

  -- polled reads: the touch pad listed; real pads behind stand-ins when the pad mapping moved
  local realGet = love.joystick and love.joystick.getJoysticks
  local realDown = love.keyboard and love.keyboard.isDown
  self.realGet, self.realDown = realGet, realDown
  if realGet then
    love.joystick.getJoysticks = function()
      local list = realGet()
      local t = Remap.t
      local moved = t and not t.padIdentity
      if not (moved or self.touchWanted) then return list end
      local out = {}
      for i, j in ipairs(list) do
        local okP, isPad = pcall(j.isGamepad, j)
        out[i] = (moved and okP and isPad) and proxyOf(j) or j
      end
      if self.touchWanted then out[#out + 1] = vp end
      return out
    end
  end
  if realDown then
    local function raw(k) return realDown(k) end
    love.keyboard.isDown = function(...)
      local t = Remap.t
      if not t or t.keyIdentity then return realDown(...) end
      for i = 1, select("#", ...) do
        if Remap.keyDown(t, raw, (select(i, ...))) then return true end
      end
      return false
    end
    self.wrappedDown = love.keyboard.isDown
  end

  host.keypressed = function(h, key, ...)
    if M.capture then if M.capture("key", key) then return end end
    local what, v = Remap.keyAction(Remap.t, key)
    if what == "pass" then return o.keypressed(h, key, ...) end
    M.stats.keyMapped = M.stats.keyMapped + 1
    if what == "key" then self.keyHeld[key] = { "key", v }; return o.keypressed(h, v, ...) end
    if what == "pad" then self.keyHeld[key] = { "pad", v }; return padDown(v) end
  end
  host.keyreleased = function(h, key, ...)
    local held = self.keyHeld[key]
    self.keyHeld[key] = nil
    if held then
      if held[1] == "key" then if o.keyreleased then return o.keyreleased(h, held[2], ...) end; return end
      return padUp(held[2])
    end
    local what = Remap.keyAction(Remap.t, key)
    if what == "pass" and o.keyreleased then return o.keyreleased(h, key, ...) end
  end
  host.gamepadpressed = function(h, j, b, ...)
    if j == vp then local ci = CI9(); if ci and ci.current() ~= "touch" then ci.note("touch") end; self.pendingReset = nil end
    if M.capture and j ~= vp then if M.capture("pad", b) then return end end
    local fn = j == vp and b or Remap.padFunction(Remap.t, b)
    if fn ~= b then M.stats.padMapped = M.stats.padMapped + 1 end
    if Remap.TRIGGERS[fn] then
      if o.gamepadaxis then return o.gamepadaxis(h, j, fn, 1) end
      return
    end
    return o.gamepadpressed(h, j, fn, ...)
  end
  host.gamepadreleased = function(h, j, b, ...)
    local fn = j == vp and b or Remap.padFunction(Remap.t, b)
    if Remap.TRIGGERS[fn] then if o.gamepadaxis then return o.gamepadaxis(h, j, fn, 0) end; return end
    if o.gamepadreleased then return o.gamepadreleased(h, j, fn, ...) end
  end
  host.gamepadaxis = function(h, j, a, v, ...)
    if j ~= vp and Remap.TRIGGERS[a] then
      local down = (tonumber(v) or 0) > 0.5
      if M.capture and down and not self.padAxisDown[a] then
        self.padAxisDown[a] = true
        if M.capture("pad", a) then return end
      end
      local fn = Remap.padFunction(Remap.t, a)
      if fn ~= a then
        if Remap.TRIGGERS[fn] then if o.gamepadaxis then return o.gamepadaxis(h, j, fn, v, ...) end; return end
        -- a trigger mapped to a button: its pull is a press
        local was = self.padAxisDown[a]
        self.padAxisDown[a] = down
        if down and not was then return o.gamepadpressed(h, j, fn) end
        if was and not down and o.gamepadreleased then return o.gamepadreleased(h, j, fn) end
        return
      end
      self.padAxisDown[a] = down
    end
    if o.gamepadaxis then return o.gamepadaxis(h, j, a, v, ...) end
  end
  host.touchpressed = function(h, id, x, y, ...)
    if id == "mouse" and forced() then local ci = CI9(); if ci then ci.note("touch") end end
    if self.touchWanted and M.overlayShown() then
      local ok, took = pcall(self.touch.touchpressed, self.touch, id, x, y)
      if ok and took then return end
    end
    return o.touchpressed(h, id, x, y, ...)
  end
  host.touchmoved = function(h, id, x, y, ...)
    if self.touch:owns(id) then pcall(self.touch.touchmoved, self.touch, id, x, y); return end
    return o.touchmoved(h, id, x, y, ...)
  end
  host.touchreleased = function(h, id, x, y, ...)
    if self.touch:owns(id) then pcall(self.touch.touchreleased, self.touch, id, x, y); return end
    return o.touchreleased(h, id, x, y, ...)
  end
  host.focus = function(h, f, ...)
    if not f then pcall(self.touch.reset, self.touch) end
    if o.focus then return o.focus(h, f, ...) end
  end
  host.update = function(h, dt, ...)
    if self.touchWanted then pcall(self.touch.poll, self.touch) end
    if self.pendingReset then
      self.pendingReset = nil
      local ci = CI9()
      if not (ci and ci.current() == "touch") then pcall(self.touch.reset, self.touch) end
    end
    return o.update(h, dt, ...)
  end
  host.draw = function(h, ...)
    local r = o.draw(h, ...)
    if not h.error and M.overlayShown() then
      -- over the OPTIONS hub the controls are faint (its rows read through) unless the mapping screen waits for a tap
      local G = package.loaded["src.colosseum.render.gfx.Gfx"]
      local mul = (G and G.options and not M.capture) and 0.5 or 1
      pcall(self.touch.draw, self.touch, mul)
    end
    return r
  end
  host.quit = function(h, ...)
    M.uninstall(self)
    return o.quit(h, ...)
  end
  pcall(M.patchOptions)
  return self
end

function M.uninstall(self)
  self = self or M.current
  if not self then return end
  if self.realGet and love.joystick then love.joystick.getJoysticks = self.realGet end
  if self.realDown and love.keyboard and love.keyboard.isDown == self.wrappedDown then love.keyboard.isDown = self.realDown end
  if M.current == self then M.current = nil end
  M.capture = nil
end

-- ---- the OPTIONS hub's BUTTON MAPPING row -----------------------------------------------------------
function M.patchOptions()
  local ok, O = pcall(require, "src.ui.colosseum.GfxOptions")
  if not ok or type(O) ~= "table" or O._remap13 then return end
  O._remap13 = true
  local oRebuild, oRun = O.rebuild, O.runAction
  O.rebuild = function(self, ...)
    local r = oRebuild(self, ...)
    local pg = O.PAGES[self.page] or {}
    if pg.id == "controls" then
      self.rows[#self.rows + 1] = { section = "BUTTONS" }
      self.rows[#self.rows + 1] = { action = "remap13", label = "BUTTON MAPPING", note = "Choose what each pad button, key and touch button does." }
    end
    return r
  end
  O.runAction = function(self, r, ...)
    if r and r.action == "remap13" then
      local RS = require("src.colosseum.front.RemapScreen13")
      self.sub13 = RS.new({ field = self.field, onClose = function() self.sub13 = nil end })
      return
    end
    return oRun(self, r, ...)
  end
  O.rowValue = (function(orig) return function(r, doc)
    if r and r.action == "remap13" then return Remap.isDefault(Remap.doc(), "pad") and Remap.isDefault(Remap.doc(), "key") and Remap.isDefault(Remap.doc(), "touch") and "DEFAULT  >" or "CHANGED  >" end
    return orig(r, doc)
  end end)(O.rowValue)
  for _, name in ipairs({ "draw", "update", "keypressed", "gamepadpressed", "touchpressed", "touchmoved", "touchreleased", "wheelmoved" }) do
    local orig = O[name]
    O[name] = function(self, ...)
      local s = self.sub13
      if s then
        if name == "draw" or name == "update" then orig(self, ...) end -- (update: the hub's held-direction repeats reach the sub-screen through gamepadpressed)
        if s[name] then local okS, e = pcall(s[name], s, ...); if not okS then self.sub13 = nil; self.note = "BUTTON MAPPING: " .. tostring(e) end end
        return
      end
      return orig(self, ...)
    end
  end
end

return M
