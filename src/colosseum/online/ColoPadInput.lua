-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- EVERY ONLINE FEATURE WITH ANY PAD, OR THE KEYBOARD ALONE (online round 7).
--
-- What reaches ColoOnline's windows is one small vocabulary: up / down /
-- left / right / a / b / start / select / x / y / l / r. This module makes it
-- from every device:
--
--   * a pad: its buttons by SDL name (d-pad, A/B/X/Y, START/BACK, LB/RB =
--     L/R). A pad SDL does not know (generic / DirectInput) arrives the same
--     way: ColosseumRuntime's PadInput41 (the story round's adapter) turns
--     its buttons and hat into gamepad events. The LEFT STICK (a pad's, or
--     a raw stick's axes 1 / 2) walks the online windows' lists: a press
--     past ON, repeats while held (the game's own menus get theirs from
--     PadInput41).
--   * the keyboard: arrows / WASD, Enter / Space / Z = A, Esc / Backspace /
--     X = B, Q / PageUp = L, E / PageDown = R, Tab = SELECT.
-- Pure state + small helpers; no game data.

local P = {}
P.__index = P

P.PAD = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", start = "start",
          back = "select", x = "x", y = "y", leftshoulder = "l", rightshoulder = "r" }
P.KEY = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
          ["return"] = "a", space = "a", z = "a", kpenter = "a", escape = "b", backspace = "b", x = "b",
          q = "l", pageup = "l", e = "r", pagedown = "r", tab = "select" }
P.ON, P.OFF = 0.5, 0.3          -- stick: a press past ON, released under OFF
P.DELAY, P.REPEAT = 0.38, 0.11  -- stick / held repeats (seconds)
P.TRIGGER = 0.6

function P.new() return setmetatable({ axes = {}, held = nil, nextAt = 0, t = 0 }, P) end

function P.padButton(b) return P.PAD[b] end
function P.keyButton(k) return P.KEY[k] end

-- a stick axis (leftx / lefty from a pad, or a raw stick's): remembered
function P:axis(name, v) self.axes[name] = tonumber(v) or 0 end

-- the stick's direction now ("up" / "down" / "left" / "right" / nil), with hysteresis
function P:stickDir()
  local x, y = self.axes.leftx or 0, self.axes.lefty or 0
  local ax, ay = math.abs(x), math.abs(y)
  local m = math.max(ax, ay)
  local need = self.held and P.OFF or P.ON
  if m < need then return nil end
  if ay >= ax then return y < 0 and "up" or "down" end
  return x < 0 and "left" or "right"
end

-- per frame: the stick's press / repeat as a d-pad name (dpup ...), or nil
function P:update(dt)
  self.t = self.t + (dt or 0)
  local d = self:stickDir()
  if d ~= self.held then
    self.held = d
    if d then self.nextAt = self.t + P.DELAY; return "dp" .. d end
    return nil
  end
  if d and self.t >= self.nextAt then
    self.nextAt = self.t + P.REPEAT
    return "dp" .. d
  end
  return nil
end
function P:reset() self.axes, self.held = {}, nil end

-- is this joystick one SDL does not map (its events come on the raw path only)?
function P.isRaw(j)
  if not j then return true end
  local okG, G = pcall(require, "src.core.GamepadMap")
  if okG and G.ignoreRawForJoystick then return not G.ignoreRawForJoystick(j) end
  local ok, isPad = pcall(function() return j:isGamepad() end)
  return not (ok and isPad)
end

-- a raw axis (1-based index) -> the stick axis name it stands for (1 = x, 2 = y)
function P.rawAxis(index)
  if index == 1 then return "leftx" elseif index == 2 then return "lefty" end
  return nil
end

return P
