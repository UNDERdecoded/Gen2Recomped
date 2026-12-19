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
  wrap("keypressed", function() M.note("key") end)
  wrap("gamepadpressed", function() M.note("pad") end)
  wrap("joystickpressed", function() M.note("pad") end)
  wrap("joystickhat", function(_, _, dir) if dir and dir ~= "c" then M.note("pad") end end)
  wrap("gamepadaxis", function(_, a, v)
    -- (a trigger rests at 0, a stick near 0: only a real push counts)
    if math.abs(tonumber(v) or 0) > M.AXIS then M.note("pad") end
  end)
  wrap("joystickaxis", function(j, _, v)
    -- a raw pad's axes (a gamepad's come as gamepadaxis too); some raw triggers rest at -1: ignore those near +-1 at rest
    local okG, g = pcall(function() return j:isGamepad() end)
    if okG and g then return end
    v = tonumber(v) or 0
    if math.abs(v) > M.AXIS and math.abs(v) < 0.98 then M.note("pad") end
  end)
  wrap("touchpressed", function(id) if id ~= "mouse" then M.note("touch") end end)
  return true
end

return M
