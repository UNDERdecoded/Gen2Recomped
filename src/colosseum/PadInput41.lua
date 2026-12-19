-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- PAD AND KEYBOARD PARITY FOR THE COLOSSEUM PORT (round 41's input audit).
--
-- The runtime host (ColosseumRuntime) dropped every raw joystick event, so a
-- pad SDL does not know as a gamepad (a generic / DirectInput pad) did
-- nothing at all in the game; a known pad walked with its left stick only
-- (the D-pad did not walk) and had no camera zoom; menus moved with the D-pad
-- only (a stick did not move a cursor). This module is the one place that:
--   * turns a raw (non-gamepad) joystick's buttons and hat into the SDL
--     gamepad button names the game's screens already read
--     (GamepadMap.mapRawToGamepadButton, plus 3 = x / 4 = y in the XInput
--     order), so every screen's gamepadpressed serves both kinds of pad;
--   * turns a stick pushed past a threshold (either kind of pad) into D-pad
--     presses with a repeat, for menus / lists / dialogue choices (the field's
--     own walking reads the stick directly, so a press there does nothing);
--   * gives the field one movement vector (keyboard is read by the field):
--     a gamepad's D-pad + a raw pad's hat / axes 1-2, and camera axes /
--     zoom for raw pads and the triggers.
-- No game data here.

local M = {}
M.PRESS, M.RELEASE = 0.6, 0.35  -- stick -> D-pad thresholds (hysteresis)
M.REPEAT0, M.REPEAT = 0.40, 0.12 -- seconds before / between repeats
M.stats = { raw = 0, hat = 0, stick = 0 }

local function isPad(j)
  local ok, v = pcall(function() return j:isGamepad() end)
  return ok and v == true
end
M.isPad = isPad

local RAW_EXTRA = { [3] = "x", [4] = "y" }
-- a raw joystick button -> the SDL gamepad name (nil: unmapped)
function M.rawName(index)
  local ok, GM = pcall(require, "src.core.GamepadMap")
  local n = ok and GM.mapRawToGamepadButton and GM.mapRawToGamepadButton(index) or nil
  return n or RAW_EXTRA[index]
end

-- a hat direction -> its D-pad buttons
local HAT = { u = { "dpup" }, d = { "dpdown" }, l = { "dpleft" }, r = { "dpright" },
  lu = { "dpleft", "dpup" }, ru = { "dpright", "dpup" }, ld = { "dpleft", "dpdown" }, rd = { "dpright", "dpdown" }, c = {} }
function M.hatButtons(dir) return HAT[dir] or {} end

-- ---- the host's adapter: raw events -> gamepad events; sticks -> D-pad ------------------------------
-- host: an object with gamepadpressed(j, b) / gamepadreleased(j, b)
function M.new(host)
  pcall(function() require("src.colosseum.ColoInput9").install(host) end) -- road9: the input mode (touch controls hide on a pad / key, back on a touch)
  return setmetatable({ host = host, hats = {}, dirs = {} }, { __index = M })
end

function M:joystickpressed(j, button)
  if isPad(j) then return end -- the gamepad event serves it
  local n = M.rawName(button)
  if n then M.stats.raw = M.stats.raw + 1; self.host:gamepadpressed(j, n) end
end
function M:joystickreleased(j, button)
  if isPad(j) then return end
  local n = M.rawName(button)
  if n then self.host:gamepadreleased(j, n) end
end
function M:joystickhat(j, hat, dir)
  if isPad(j) or hat ~= 1 then return end
  local was = {}
  for _, b in ipairs(self.hats[j] or {}) do was[b] = true end
  local now = M.hatButtons(dir)
  local nowSet = {}
  for _, b in ipairs(now) do nowSet[b] = true end
  for b in pairs(was) do if not nowSet[b] then self.host:gamepadreleased(j, b) end end
  for _, b in ipairs(now) do if not was[b] then M.stats.hat = M.stats.hat + 1; self.host:gamepadpressed(j, b) end end
  self.hats[j] = now
end

-- the stick of j as (x, y): a gamepad's left stick, a raw pad's axes 1 / 2
local function stick(j)
  if isPad(j) then return j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty") end
  local ok, n = pcall(j.getAxisCount, j)
  if not ok or (n or 0) < 2 then return 0, 0 end
  return j:getAxis(1), j:getAxis(2)
end

-- once a frame: a stick past PRESS sends its D-pad press (repeating while held), back under RELEASE lets go
function M:update(dt, sticks, menu)
  if menu == false then -- no menu up: let any held stick direction go
    for j, d in pairs(self.dirs) do self.host:gamepadreleased(j, d.b) end
    self.dirs = {}
    return
  end
  local ok, list = true, sticks
  if not list then ok, list = pcall(love.joystick.getJoysticks) end
  if not ok then return end
  for _, j in ipairs(list) do
    local x, y = stick(j)
    local want
    local ax, ay = math.abs(x), math.abs(y)
    local d = self.dirs[j]
    local th = d and M.RELEASE or M.PRESS
    if ax >= ay and ax > th then want = x > 0 and "dpright" or "dpleft"
    elseif ay > ax and ay > th then want = y > 0 and "dpdown" or "dpup" end
    if d and d.b ~= want then self.host:gamepadreleased(j, d.b); self.dirs[j] = nil; d = nil end
    if want and not d then
      self.dirs[j] = { b = want, t = M.REPEAT0 }
      M.stats.stick = M.stats.stick + 1
      self.host:gamepadpressed(j, want)
    elseif d then
      d.t = d.t - dt
      if d.t <= 0 then d.t = M.REPEAT; self.host:gamepadpressed(j, d.b) end
    end
  end
end

-- is a menu / window / dialogue up on screen s (the stick then moves its cursor)? Not on the model viewer
-- (its stick orbits) nor in the free field (the stick walks Wes)
function M.menuUp(s)
  if type(s) ~= "table" then return false end
  if s.battle then return true end
  if s.player then
    if s.bag and s.bag.ui then return true end
    if s.scripts and s.scripts.shop and s.scripts.shop.ui then return true end
    local ok, busy = pcall(function() return s.events and s.events:busy() end)
    return ok and busy and true or false
  end
  return true
end

-- ---- the field's walking and camera ---------------------------------------------------------------
-- the D-pad of every gamepad and the hat / axes 1-2 of raw pads as one vector (x right, y forward), magnitude
function M.move(sticks)
  local ok, list = true, sticks
  if not list then ok, list = pcall(love.joystick.getJoysticks) end
  local ix, iy, mag = 0, 0, 0
  if not ok then return 0, 0, 0 end
  for _, j in ipairs(list) do
    local dx, dy = 0, 0
    if isPad(j) then
      if j:isGamepadDown("dpleft") then dx = dx - 1 end
      if j:isGamepadDown("dpright") then dx = dx + 1 end
      if j:isGamepadDown("dpup") then dy = dy + 1 end
      if j:isGamepadDown("dpdown") then dy = dy - 1 end
    else
      local okH, h = pcall(j.getHat, j, 1)
      if okH and h then
        if h:find("l") then dx = dx - 1 end
        if h:find("r") then dx = dx + 1 end
        if h:find("u") then dy = dy + 1 end
        if h:find("d") then dy = dy - 1 end
      end
      if dx == 0 and dy == 0 then
        local x, y = stick(j)
        if math.sqrt(x * x + y * y) > 0.2 then dx, dy = x, -y end
      end
    end
    local m = math.sqrt(dx * dx + dy * dy)
    if m > 1 then dx, dy, m = dx / m, dy / m, 1 end
    if m > mag then ix, iy, mag = dx, dy, m end
  end
  return ix, iy, mag
end

-- camera input for the field: (yaw rate, pitch rate, zoom rate) from raw pads' axes 3 / 4 and every
-- gamepad's triggers (left = out, right = in) and right-stick click is left to the screens
function M.camera(sticks)
  local ok, list = true, sticks
  if not list then ok, list = pcall(love.joystick.getJoysticks) end
  local yaw, pitch, zoom = 0, 0, 0
  if not ok then return 0, 0, 0 end
  local owned = M.triggersOwned and M.triggersOwned() -- road9: the triggers are the bike's throttle / brake while riding (RideInput9)
  for _, j in ipairs(list) do
    if isPad(j) and owned then -- road9
    elseif isPad(j) then
      local lt, rt = j:getGamepadAxis("triggerleft"), j:getGamepadAxis("triggerright")
      if lt > 0.2 then zoom = zoom + lt end
      if rt > 0.2 then zoom = zoom - rt end
    else
      local okc, n = pcall(j.getAxisCount, j)
      if okc and (n or 0) >= 4 then
        local rx, ry = j:getAxis(3), j:getAxis(4)
        if math.abs(rx) > 0.2 then yaw = yaw + rx end
        if math.abs(ry) > 0.2 then pitch = pitch + ry end
      end
    end
  end
  return yaw, pitch, zoom
end

return M
