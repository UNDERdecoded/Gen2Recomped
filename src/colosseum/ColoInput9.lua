-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE INPUT MODE FOR THE COLOSSEUM PORT'S TOUCH CONTROLS (road round 9; user bug 2026-12-17: "touch controls must
-- DISAPPEAR when a GAMEPAD (or keyboard) is used, and come back when the screen is touched again - like the other
-- games in this launcher").
--
-- The launcher's own games do it in src/core/TouchControls (noteGamepad: a pad press / a stick past 0.5 hides the
-- overlay until the next screen touch). The Colosseum host never reached that module, so the field's virtual stick,
-- its A button, the bar tab and the bike's buttons stayed on screen with a pad in hand. This is the same rule as one
-- switch for every Colosseum screen:
--   * mode "touch" | "pad" | "key": the last device used. A pad button, a hat, a stick / trigger past M.AXIS, or a key
--     press -> "pad" / "key"; a screen touch (a real finger: not the mouse, which reaches the game as touch id
--     "mouse") -> "touch", and that same touch still acts (TouchControls' "accept this same press").
--   * M.touchUi(): draw touch controls now? Phones start in "touch"; a desktop draws them only after a real touch.
--   * every screen asks M.touchUi() (Field's stick / bar tab, FieldEvents' A button, the bike's buttons, and any newer
--     touch layer - FRONT r13's GameCube buttons can follow the same switch: M.touchUi(), M.onChange(fn)).
-- Installed on the host by PadInput41.new (the host's input adapter, created on the first frame). No game data here.

local M = {}
M.AXIS = 0.5
M.stats = { pad = 0, key = 0, touch = 0, changes = 0 }
M.listeners = {}

local function isPhone()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return ok and (os_ == "Android" or os_ == "iOS")
end
M.isPhone = isPhone

M.mode = nil      -- nil until the first input (then the phone / desktop default below)
M.touched = false -- a real finger touched the screen this run

function M.current()
  if M.mode then return M.mode end
  return isPhone() and "touch" or "key"
end

-- draw touch controls?
function M.touchUi()
  if M.current() ~= "touch" then return false end
  return isPhone() or M.touched
end

function M.onChange(fn) M.listeners[#M.listeners + 1] = fn end

function M.note(dev)
  M.stats[dev] = (M.stats[dev] or 0) + 1
  if dev == "touch" then M.touched = true end
  local was = M.current()
  M.mode = dev
  if was ~= dev then
    M.stats.changes = M.stats.changes + 1
    for _, fn in ipairs(M.listeners) do pcall(fn, dev, was) end
  end
end

-- throw1 (user, phone: "the touch THROW button is still bottom right"): events that are NOT the player picking up a pad or
-- a keyboard must not switch the mode away from touch - a phone's sensor stand-ins (accelerometer / gyro / fingerprint
-- reader / the volume rocker exposed as a joystick by some Android builds) and the phone's own system keys (BACK arrives as
-- "escape", the volume / media keys). Those events still act; they just leave the mode alone. Desktop keys all count.
local SENSOR = { "accelerometer", "gyro", "sensor", "fingerprint", "uinput%-fpc", "uinput%-goodix", "gpio%-keys", "touch controls" }
function M.isSensor(j)
  local ok, name = pcall(function() return j:getName() end)
  name = ok and type(name) == "string" and name:lower() or ""
  for _, p in ipairs(SENSOR) do if name:find(p) then return true end end
  return false
end
M.PHONE_KEYS = { escape = true, acback = true, appback = true, menu = true, volumeup = true, volumedown = true, mute = true,
  audioplay = true, audiostop = true, audionext = true, audioprev = true, audiomute = true, power = true, sleep = true,
  unknown = true, ["app1"] = true, ["app2"] = true, www = true, mail = true, calculator = true, computer = true,
  acsearch = true, achome = true, acrefresh = true, acforward = true, acstop = true, acbookmarks = true }
function M.keyCounts(key)
  if not isPhone() then return true end
  return not M.PHONE_KEYS[tostring(key or "")]
end
M.stats.ignored = 0
local function ign() M.stats.ignored = M.stats.ignored + 1 end
-- -- throw1

-- the host's input methods wrapped once (outermost: every event passes here before any screen)
function M.install(host)
  if type(host) ~= "table" or host._input9 then return false end
  host._input9 = true
  local function wrap(name, pre)
    local o = host[name]
    if type(o) ~= "function" then return end
    host[name] = function(h, ...)
      pcall(pre, ...)
      return o(h, ...)
    end
  end
  wrap("keypressed", function(k) if M.keyCounts(k) then M.note("key") else ign() end end) -- throw1: not a phone's BACK / volume key
  wrap("gamepadpressed", function(j) if M.isSensor(j) then ign() else M.note("pad") end end) -- throw1: not a sensor / the touch pad
  wrap("joystickpressed", function(j) if M.isSensor(j) then ign() else M.note("pad") end end)
  wrap("joystickhat", function(j, _, dir) if dir and dir ~= "c" then if M.isSensor(j) then ign() else M.note("pad") end end end)
  wrap("gamepadaxis", function(j, a, v)
    -- (a trigger rests at 0, a stick near 0: only a real push counts)
    if math.abs(tonumber(v) or 0) > M.AXIS then if M.isSensor(j) then ign() else M.note("pad") end end
  end)
  wrap("joystickaxis", function(j, _, v)
    -- a raw pad's axes (a gamepad's come as gamepadaxis too); some raw triggers rest at -1: ignore those near +-1 at rest
    if M.isSensor(j) then return end -- throw1
    local okG, g = pcall(function() return j:isGamepad() end)
    if okG and g then return end
    v = tonumber(v) or 0
    if math.abs(v) > M.AXIS and math.abs(v) < 0.98 then M.note("pad") end
  end)
  wrap("touchpressed", function(id) if id ~= "mouse" then M.note("touch") end end)
  return true
end

return M
