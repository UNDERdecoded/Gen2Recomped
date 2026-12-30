-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COMPILER TEST SWITCH (tag "-- coordfix jittest"). LOVE turns LuaJIT's compiler off on ARM (its jitsetup.lua: the
-- compiled code has to lie near LuaJIT itself, and on a phone other libraries may have taken that room, so results
-- differ from phone to phone). It reserves about 4 MB there at start-up BEFORE it turns the compiler off, so the
-- compiler can be tried while the app runs. Only a real phone can tell whether it helps.
--
-- OFF by default and NEVER SAVED: closing the app ends the test, so a crash cannot come back at the next start.
-- Offered on Android with an ARM processor only (iOS forbids compiled code; computers have it on already).

local M = { MAXTRACE = 20000, MAXMCODE = 49152 } -- traces; KB (the limits GfxJit62 gives a computer)
M.LABEL = "TEST: FASTER CODE (LUAJIT)"
M.NOTE = "A test for Android, off by default. May be faster, slower or crash: save first. Lasts until the app is closed. "
  .. "Compare RECORD 60 S LOG with it off and on in the same place."

local function J() return M.jit or (type(jit) == "table" and jit) or nil end -- (M.jit / M.os: tests)
local function osName()
  if M.os then return M.os end
  local ok, n = pcall(function() return love.system.getOS() end)
  return ok and n or (love and love._os)
end

function M.available()
  local j = J()
  if not (j and j.on and j.off and j.status) then return false end
  local arch = tostring(j.arch)
  return osName() == "Android" and (arch == "arm64" or arch == "arm")
end

function M.isOn() return M.on == true end
function M.value() return M.failed and "NOT POSSIBLE" or (M.on and "ON (UNTIL THE APP CLOSES)" or "OFF") end

-- on / off; the line to show
function M.toggle()
  local j = J()
  if not M.available() then return "Not offered on this device." end
  if M.on then
    pcall(j.off)
    pcall(j.flush) -- what is compiled would go on running otherwise
    M.on = false
    return "Off again. For a clean comparison close the app before you turn it back on."
  end
  -- no flush here: it would give the room reserved at start-up away
  pcall(j.opt and j.opt.start, "maxtrace=" .. M.MAXTRACE, "maxmcode=" .. M.MAXMCODE)
  local ok, e = pcall(j.on)
  if not (ok and j.status()) then
    M.failed = true
    pcall(j.off)
    return "This build cannot do it" .. (e and (": " .. tostring(e)) or ".")
  end
  M.on, M.failed = true, nil
  return "On until the app is closed. Play a minute, then use RECORD 60 S LOG."
end

return M
