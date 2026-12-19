-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE INPUT, ROUND 7: every online feature with any pad, or the keyboard
-- alone, never needing a mouse or a touch (ColoPadInput's vocabulary).
-- Installed on the ColoOnline instance (ColoOnline.install calls install):
--
--   * buttons: A / B / START / d-pad as before; L / R (shoulders, Q / E /
--     PageUp / PageDown) page lists, change MY LOOK's model and switch the
--     pad keyboard's page; X / Y the pad keyboard's delete / space. A pad
--     SDL does not know reaches here as gamepad events through the story
--     round's PadInput41 (ColosseumRuntime) - nothing translated twice
--   * the LEFT STICK walks every online window's list (the game's own menus
--     get their stick presses from PadInput41; an online window over one of
--     them is fed by those, so this one stands aside then)
--   * the field's shortcuts, one per device: LINK = RT, the right stick's
--     click, L; quick chat = LT, the left stick's click, Y; typed chat = T
--     (or TYPE A LINE in quick chat / CHAT in LINK, with the pad keyboard);
--     and START > P*DA > Online Link (the game's own menu) on every pad
--   * TALKING TO A PLAYER: facing one + A, a click / tap on the player or on
--     the name tag: all three open the same window (CO:talkTo)
--   * co.lastDevice = "pad" | "key" | "touch": the windows show the pad
--     keyboard and pad hints for a pad / touch, plain typing for a keyboard
-- No game data in this file.

local I = {}

I.stats = { stickPresses = 0, taps = 0, ghostTaps = 0 }

local function PI() return require("src.colosseum.online.ColoPadInput") end
local function CW() return require("src.colosseum.online.ColoWorld") end
local function Pres() return require("src.colosseum.online.ColoPresence") end
local function Screens() return require("src.ui.online.colosseum.ColoScreens") end

-- the ghost on screen under a point (screen pixels), or nil: its body from
-- feet to the name tag, a little wider than the model
function I.ghostAt(f, L, x, y)
  if not (f and L) then return nil end
  local best, bd
  for pid, g in pairs(Pres().ghosts(f)) do
    local a = g.actor
    if a then
      local h = (a.height or 17) + (Pres().NAME_LIFT or 4)
      local fx, fy, depth = Pres().project(f, L, a.x, a.y, a.z)
      local tx, ty = Pres().project(f, L, a.x, a.y + h, a.z)
      if fx and tx then
        local top, bot = math.min(ty, fy), math.max(ty, fy)
        local half = math.max(14, (bot - top) * 0.35)
        top = top - 18 -- the name tag
        if x >= fx - half and x <= fx + half and y >= top and y <= bot + 6 then
          if not bd or depth < bd then best, bd = { pid = pid, name = g.name, ghost = g }, depth end
        end
      end
    end
  end
  return best
end

function I.install(co)
  if co._input7 then return end
  co._input7 = true
  co.pad = PI().new()
  co.lastDevice = co.lastDevice or "key"
  do -- road9: riding the bike (COLOSSEUM+ road), the field is not free for the online shortcuts: LT / L3 / R3 / A / L / T / Y
    local oFree = co.fieldFree -- are the bike's brake, horn, recentre, boost and camera keys (RideInput9)
    function co:fieldFree(f, ...)
      local RI = package.loaded["src.colosseum.plus.road.RideInput9"]
      if RI and f and RI.riding(f) then return false end
      return oFree(self, f, ...)
    end
  end
  local h, me = co.host, co

  -- the one way to start talking to a player (A facing, a click / tap on them)
  function co:talkTo(pid, name)
    if not (pid and CW().isIn()) then return false end
    self:push(Screens().ask(pid, name))
    return true
  end

  -- a window's button, or the field's (nil when nothing took it)
  function co:onPad(b)
    local top = self:top()
    if top then
      local m = PI().padButton(b)
      if m and top.button then top.button(top, self, m) end
      return true
    end
    local f = self:field()
    if not (f and self:fieldFree(f)) then return false end
    if b == "a" and CW().isIn() then
      local g = self:ghostInFront(f)
      if g then return self:talkTo(g.pid, g.name) end
      local okL, took = pcall(function() return require("src.colosseum.online.ColoLobby").tryTalk(self, f) end)
      if okL and took then return true end
    end
    -- the field's shortcuts on the stick clicks (every pad has them; the
    -- shoulders / X / Y / BACK are the field's own)
    if b == "rightstick" then self:openLink("pad"); return true end
    if b == "leftstick" and CW().isIn() then self:push(Screens().quick()); return true end
    return false
  end

  function co:onKey(key)
    local top = self:top()
    if top then
      if top.key and top.key(top, self, key) then return true end
      if top.typing then return true end
      local b = PI().keyButton(key)
      if b and top.button then top.button(top, self, b) end
      return true
    end
    local f = self:field()
    if not (f and self:fieldFree(f)) then return false end
    if (key == "return" or key == "space" or key == "z" or key == "kpenter") and CW().isIn() then
      local g = self:ghostInFront(f)
      if g then return self:talkTo(g.pid, g.name) end
      local okL, took = pcall(function() return require("src.colosseum.online.ColoLobby").tryTalk(self, f) end)
      if okL and took then return true end
    end
    if key == "t" and CW().isIn() then self:push(Screens().chat()); return true end
    if key == "y" and CW().isIn() then self:push(Screens().quick()); return true end
    if key == "l" then self:openLink("key"); return true end
    return false
  end

  -- LT quick chat, RT LINK (on the press only); the left stick remembered
  function co:onAxis(a, v)
    if a == "leftx" or a == "lefty" then self.pad:axis(a, v) return end
    if a ~= "triggerleft" and a ~= "triggerright" then return end
    local down = (v or 0) > PI().TRIGGER
    local key = a == "triggerleft" and "ltDown" or "rtDown"
    -- coordinator 2026-12-17/18 (user): both triggers ONLY zoom (PadInput41.camera);
    -- quick chat is the left-stick click (L3), LINK the right-stick click (R3) - see onButton above
    self[key] = down
  end

  -- touch / click: the open window first, then the pills, then a player
  local oTouch = co.onTouch
  function co:onTouch(id, x, y)
    self.lastDevice = "touch"
    I.stats.taps = I.stats.taps + 1
    if oTouch(self, id, x, y) then return true end
    local f = self:field()
    if f and self:fieldFree(f) and CW().isIn() then
      local L = f.layout and f:layout()
      local g = I.ghostAt(f, L, x, y)
      if g then
        self.touchEaten = self.touchEaten or {}
        self.touchEaten[id] = true
        I.stats.ghostTaps = I.stats.ghostTaps + 1
        return self:talkTo(g.pid, g.name)
      end
    end
    return false
  end

  -- the host: devices tracked; a raw stick's axes remembered for the online
  -- windows (its buttons / hat become gamepad events in ColosseumRuntime's
  -- PadInput41, the story round's adapter, and reach onPad through the
  -- wrapped gamepadpressed - not translated here a second time)
  local o = {}
  for _, k in ipairs({ "update", "keypressed", "gamepadpressed", "gamepadaxis", "joystickaxis" }) do o[k] = h[k] end
  h.keypressed = function(hh, key, ...) me.lastDevice = "key"; return o.keypressed(hh, key, ...) end
  h.gamepadpressed = function(hh, j, b, ...) me.lastDevice = "pad"; return o.gamepadpressed(hh, j, b, ...) end
  h.gamepadaxis = function(hh, j, a, v, ...)
    if math.abs(tonumber(v) or 0) > 0.5 then me.lastDevice = "pad" end
    return o.gamepadaxis(hh, j, a, v, ...)
  end
  h.joystickaxis = function(hh, j, axis, v, ...)
    if o.joystickaxis then pcall(o.joystickaxis, hh, j, axis, v, ...) end
    if not PI().isRaw(j) then return end
    local name = PI().rawAxis(axis)
    if not name then return end
    if math.abs(tonumber(v) or 0) > 0.5 then me.lastDevice = "pad" end
    me.pad:axis(name, v)
  end
  h.update = function(hh, dt, ...)
    local r = o.update(hh, dt, ...)
    pcall(I.step, me, dt)
    return r
  end
end

-- the stick on the online windows (pads' left sticks, raw sticks' axes 1 / 2,
-- read from their events and from the joysticks themselves); the game's own
-- menus get theirs from PadInput41 (then an online window over one of them is
-- fed by its presses: not doubled here)
function I.poll(co)
  local ok, list = pcall(love.joystick.getJoysticks)
  if not ok or type(list) ~= "table" or #list == 0 then return end
  local bx, by = 0, 0
  for _, j in ipairs(list) do
    local x, y = 0, 0
    pcall(function()
      if j:isGamepad() then x, y = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
      elseif (j:getAxisCount() or 0) >= 2 then x, y = j:getAxis(1), j:getAxis(2) end
    end)
    if math.abs(x) + math.abs(y) > math.abs(bx) + math.abs(by) then bx, by = x, y end
  end
  co.pad.polled = { leftx = bx, lefty = by }
end

function I.step(co, dt)
  local f = co:field()
  local top = co:top()
  local theirs = false
  pcall(function() theirs = require("src.colosseum.PadInput41").menuUp(f) end)
  if not top or theirs then co.pad:reset(); return end
  I.poll(co)
  local p = co.pad
  -- the stronger of the event value and the polled one
  local saved = { leftx = p.axes.leftx, lefty = p.axes.lefty }
  if p.polled then
    for _, k in ipairs({ "leftx", "lefty" }) do
      if math.abs(p.polled[k] or 0) > math.abs(p.axes[k] or 0) then p.axes[k] = p.polled[k] end
    end
  end
  local dp = p:update(dt)
  p.axes.leftx, p.axes.lefty = saved.leftx, saved.lefty
  if dp then
    I.stats.stickPresses = I.stats.stickPresses + 1
    co:onPad(dp)
  end
end

return I
