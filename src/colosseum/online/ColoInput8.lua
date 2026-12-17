-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GENERIC PADS' STICK CLICKS (online round 8).
--
-- Round 7 put the field's two online shortcuts on the stick clicks (LINK =
-- the right stick's click, QUICK CHAT = the left's) because every pad has
-- them. A pad SDL knows sends them as "leftstick" / "rightstick"; a pad it
-- does not know (generic / DirectInput) sends numbered buttons, which the
-- story round's PadInput41 turns into gamepad names through
-- GamepadMap.mapRawToGamepadButton + its own 3 = x / 4 = y. Buttons 11 / 12
-- (the stick clicks in the common DirectInput order: 1-4 face, 5-8
-- shoulders / triggers, 9 / 10 SELECT / START, 11 / 12 L3 / R3) had no name
-- there, so a generic pad reached LINK / QUICK CHAT only through START >
-- P*DA.
--
-- This module adds the two names to PadInput41's vocabulary from the
-- outside: PadInput41.rawName is a module field (joystickpressed /
-- joystickreleased call it through the module table), so it is wrapped once,
-- guarded, and only for indices the map leaves unnamed - a name the story's
-- table gives (now or in a later round) always wins. Not on the Switch,
-- whose raw numbering is its own (GamepadMap's NX tables).
-- No game data in this file.

local M = {}

M.EXTRA = { [11] = "leftstick", [12] = "rightstick" }
M.stats = { mapped = 0 }

local function isNX()
  local ok, os = pcall(function() return love and love.system and love.system.getOS() end)
  return (ok and os == "NX") or (love and love._os == "NX") or false
end

-- the name for raw button `index` the story's map leaves out (nil: none)
function M.extraName(index)
  if isNX() then return nil end
  return M.EXTRA[index]
end

-- wrap PadInput41.rawName once (idempotent; false when PadInput41 is missing)
function M.install()
  local ok, P41 = pcall(require, "src.colosseum.PadInput41")
  if not (ok and type(P41) == "table" and type(P41.rawName) == "function") then return false end
  if P41._coloInput8 then return true end
  local orig = P41.rawName
  P41._coloInput8 = orig
  P41.rawName = function(index)
    local okN, n = pcall(orig, index)
    if okN and n then return n end
    local extra = M.extraName(index)
    if extra then M.stats.mapped = M.stats.mapped + 1 end
    return extra
  end
  return true
end

-- the original (for tests)
function M.uninstall()
  local ok, P41 = pcall(require, "src.colosseum.PadInput41")
  if ok and type(P41) == "table" and P41._coloInput8 then
    P41.rawName = P41._coloInput8
    P41._coloInput8 = nil
  end
end

return M
