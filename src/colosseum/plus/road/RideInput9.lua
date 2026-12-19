-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 9: THE BIKE'S CONTROLS ON EVERY DEVICE (user bug 2026-12-17: "GAMEPAD CONTROLS DON'T
-- WORK FOR THE BIKE"; COLOSSEUM_PLUS.md 15.2's control table).
--
-- Why the pad did nothing / went wrong (found in the real app with a simulated pad through the host's callbacks):
--   * RT (throttle) opened the online LINK window on its press (ColoInput7.onAxis) - the window then took the pad and
--     froze Wes (the coordinator's 2026-12-17 change removed that; LT still opened QUICK CHAT in an online world);
--   * RT / LT also ZOOMED the field camera every frame (PadInput41.camera), fighting the chase camera;
--   * A (boost) went to the field's A press (talk / item boxes / the online "talk to a player") on every press, and X
--     (get off) toggled the dev HUD (Field's X shortcut; the coordinator now gates that behind the dev bar);
--   * a pad SDL does not know as a gamepad (generic / DirectInput) was not read at all on the bike (RoadPatch.readRide
--     looked at isGamepad() pads only) - it walked (PadInput41.move) but the bike ignored it;
--   * the stick clicks (L3 horn, R3 recentre / look back) opened QUICK CHAT / LINK; the right stick's orbit was pulled
--     straight back by the chase camera; the touch stick never reached the bike (readRide had no touch at all), there
--     were no BRAKE / BOOST / OFF buttons.
-- This module reads every device into one ride input (RoadPatch.readRide), owns the bike's extra controls (camera
-- orbit, recentre, look back, horn, touch buttons, AUTO cruise) and keeps the field / online shortcuts off the
-- bike's buttons while riding. No game data here (the horn is one of the disc's own sound ids, by reference).

local M = {}
M.DEAD = 0.18           -- stick dead zone (steer)
M.TRIG = 0.08           -- trigger dead zone
M.STICK_THROTTLE = 0.35 -- a raw pad / the touch stick pushed up past this = throttle
M.CAM_RATE = 2.2        -- rad/s of orbit at full right stick
M.CAM_RETURN = 1.6      -- s without camera input before the camera swings back behind the bike
M.HORN_SOUND = 0x3CA    -- a short disc sound (by reference) for the cosmetic horn
M.stats = { horns = 0, recentres = 0, lookBacks = 0, swallowed = 0, touchButtons = 0 }

local function RP() return package.loaded["src.colosseum.plus.road.RoadPatch"] end

-- riding (the field free of windows): the bike owns the pad / keys
function M.riding(f)
  local R = RP()
  local st = R and R.state
  if not (st and st.mode == "ride") then return false end
  if f and st.f ~= f then return false end
  return true, st
end
local function fieldBusy(f)
  if not f then return true end
  local ev = f.events
  if ev and (ev.box or ev.choiceBox or ev.map or ev.phase) then return true end
  if f.bag and f.bag.ui then return true end
  local sh = f.scripts and f.scripts.shop
  if sh and sh.ui then return true end
  return false
end
M.fieldBusy = fieldBusy

-- ---- pads ---------------------------------------------------------------------------------------------------
local function joysticks()
  local ok, list = pcall(love.joystick.getJoysticks)
  return ok and type(list) == "table" and list or {}
end
local function isPad(j) local ok, v = pcall(j.isGamepad, j); return ok and v == true end

-- a raw pad's named buttons held (PadInput41's raw -> gamepad names)
local function rawDown(j, name)
  local P41 = require("src.colosseum.PadInput41")
  local okN, n = pcall(j.getButtonCount, j)
  for i = 1, okN and n or 0 do
    if P41.rawName(i) == name then local ok, d = pcall(j.isDown, j, i); if ok and d then return true end end
  end
  return false
end

-- one pad -> steer, throttle, brake, boost, act, camX, camY, l3, r3
function M.readPad(j)
  local steer, throttle, brake, cx, cy = 0, 0, 0, 0, 0
  local boost, act, l3, r3 = false, false, false, false
  if isPad(j) then
    local lx = j:getGamepadAxis("leftx")
    if math.abs(lx) > M.DEAD then steer = lx end
    if j:isGamepadDown("dpleft") then steer = -1 elseif j:isGamepadDown("dpright") then steer = 1 end
    local rt, lt = j:getGamepadAxis("triggerright"), j:getGamepadAxis("triggerleft")
    if rt > M.TRIG then throttle = rt end
    if lt > M.TRIG then brake = lt end
    if j:isGamepadDown("rightshoulder") then throttle = 1 end -- (pads without analogue triggers: RB / LB)
    if j:isGamepadDown("leftshoulder") then brake = 1 end
    boost = j:isGamepadDown("a")
    act = j:isGamepadDown("x")
    l3, r3 = j:isGamepadDown("leftstick"), j:isGamepadDown("rightstick")
    cx, cy = j:getGamepadAxis("rightx"), j:getGamepadAxis("righty")
  else
    -- a pad SDL does not know: hat / axes 1-2 steer, the stick pushed up / down = throttle / brake (no analogue
    -- triggers on most), the shoulders too; buttons by PadInput41's names (+ ColoInput8's stick clicks)
    local okH, h = pcall(j.getHat, j, 1)
    if okH and type(h) == "string" then
      if h:find("l") then steer = -1 elseif h:find("r") then steer = 1 end
      if h:find("u") then throttle = 1 elseif h:find("d") then brake = 1 end
    end
    local okA, na = pcall(j.getAxisCount, j)
    if okA and (na or 0) >= 2 then
      local ax, ay = j:getAxis(1), j:getAxis(2)
      if math.abs(ax) > M.DEAD and steer == 0 then steer = ax end
      if -ay > M.STICK_THROTTLE then throttle = math.max(throttle, math.min(1, -ay)) end
      if ay > M.STICK_THROTTLE then brake = math.max(brake, math.min(1, ay)) end
    end
    if okA and (na or 0) >= 4 then cx, cy = j:getAxis(3), j:getAxis(4) end
    if rawDown(j, "rightshoulder") then throttle = 1 end
    if rawDown(j, "leftshoulder") then brake = 1 end
    boost = rawDown(j, "a")
    act = rawDown(j, "x")
    l3, r3 = rawDown(j, "leftstick"), rawDown(j, "rightstick")
  end
  if math.abs(cx) < 0.2 then cx = 0 end
  if math.abs(cy) < 0.2 then cy = 0 end
  return steer, throttle, brake, boost, act, cx, cy, l3, r3
end

-- ---- touch: the field's virtual stick + the bike's buttons -------------------------------------------------------
M.touch = { held = {}, auto = false }
-- the buttons (screen rects) for the field's layout L
function M.buttons(L, st)
  local u = L.u or 1
  local r = math.floor(40 * u)
  local v = L.view
  -- right side, above the field's A button (FieldEvents.aButton: bottom right, 2.6 r of 46 u)
  local x0 = v.x + v.w - r * 2.6
  local yA = v.y + v.h - math.floor(46 * u) * 2.6
  local list = {
    { id = "brake", label = "BRAKE", x = x0 - r * 2.5, y = yA + r * 0.6, w = r * 2, h = r * 2, r = r },
    { id = "boost", label = "BOOST", x = x0, y = yA - r * 2.3, w = r * 2, h = r * 2, r = r },
    { id = "auto", label = "AUTO", x = x0 - r * 2.5, y = yA - r * 1.9, w = r * 2, h = r * 2, r = r },
    { id = "horn", label = "HORN", x = v.x + v.w - r * 2.3, y = v.y + r * 1.0, w = r * 1.6, h = r * 1.6, r = r * 0.8 },
  }
  local R = RP()
  if st and math.abs(st.v or 0) < ((R and R.GET_OFF_SPEED) or 40) then
    list[#list + 1] = { id = "off", label = "OFF", x = x0 - r * 5, y = yA + r * 0.6, w = r * 2, h = r * 2, r = r }
  end
  return list
end
local function hit(b, x, y) return x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h end
-- FRONT r13's GameCube touch overlay on screen: its virtual pad (listed by love.joystick.getJoysticks) already gives the
-- bike R = throttle, L = brake, A = boost, X = off through M.readPad - the bike's own buttons step aside then
local function frontOverlay()
  local I = package.loaded["src.colosseum.front.Input13"]
  local ok, on = pcall(function() return I and I.overlayShown() end)
  return ok and on or false
end
M.frontOverlay = frontOverlay

-- a touch on the field while riding: one of the bike's buttons? (true = taken)
function M.touchpressed(f, id, x, y)
  local ok, st = M.riding(f)
  if not ok or fieldBusy(f) or frontOverlay() then return false end
  local L = f.layout and f:layout()
  if not L then return false end
  for _, b in ipairs(M.buttons(L, st)) do
    if hit(b, x, y) then
      M.stats.touchButtons = M.stats.touchButtons + 1
      if b.id == "auto" then M.touch.auto = not M.touch.auto
      elseif b.id == "horn" then M.horn(st)
      else M.touch.held[id] = b.id end
      return true
    end
  end
  return false
end

-- the held buttons, from the live touches (a lifted finger lets go; the mouse = button 1)
local function touchHeld()
  local out = {}
  for id, which in pairs(M.touch.held) do
    local live = false
    if id == "mouse" then live = love.mouse and love.mouse.isDown and love.mouse.isDown(1)
    else
      local ok, ids = pcall(love.touch.getTouches)
      if ok then for _, t in ipairs(ids) do if t == id then live = true end end end
    end
    if live then out[which] = true else M.touch.held[id] = nil end
  end
  return out
end
M.touchHeld = touchHeld

-- ---- the one read -------------------------------------------------------------------------------------------
-- -> steer, throttle, brake, boost, act (RoadPatch.readRide's contract) and M.last (camera, l3, r3, keys)
function M.read(f)
  local k = love.keyboard.isDown
  local steer, throttle, brake, boost, act = 0, 0, 0, false, false
  local cx, cy, l3, r3 = 0, 0, false, false
  if k("a") or k("left") then steer = steer - 1 end
  if k("d") or k("right") then steer = steer + 1 end
  if k("w") or k("up") then throttle = 1 end
  if k("s") or k("down") then brake = 1 end
  if k("lshift") or k("rshift") then boost = true end
  if k("e") or k("return") then act = true end
  if k("j") then cx = cx - 1 end -- (15.2: J / L / I / K orbit the camera)
  if k("l") then cx = cx + 1 end
  if k("i") then cy = cy - 1 end
  if k("k") then cy = cy + 1 end
  local look = k("v")
  for _, j in ipairs(joysticks()) do
    local s2, t2, b2, bo2, a2, cx2, cy2, l32, r32 = M.readPad(j)
    if math.abs(s2) > math.abs(steer) then steer = s2 end
    throttle, brake = math.max(throttle, t2), math.max(brake, b2)
    boost, act = boost or bo2, act or a2
    if math.abs(cx2) > math.abs(cx) then cx = cx2 end
    if math.abs(cy2) > math.abs(cy) then cy = cy2 end
    l3, r3 = l3 or l32, r3 or r32
  end
  -- touch: the virtual stick steers (x) and, pushed up, is the throttle; the buttons; AUTO holds cruise
  local tst = f and f.stick
  if tst and (tst.mag or 0) > 0.12 then
    if math.abs(tst.dx) > M.DEAD and math.abs(tst.dx) > math.abs(steer) then steer = tst.dx end
    if -tst.dy > M.STICK_THROTTLE then throttle = math.max(throttle, math.min(1, -tst.dy)) end
    if tst.dy > M.STICK_THROTTLE + 0.25 then brake = math.max(brake, math.min(1, tst.dy)) end
  end
  local th = touchHeld()
  if th.brake then brake = 1; M.touch.auto = false end
  if th.boost then boost = true end
  if th.off then act = true end
  if M.touch.auto and brake == 0 then throttle = math.max(throttle, 1) end
  if brake > 0 and M.touch.auto and not th.brake then M.touch.auto = false end
  M.last = { cx = cx, cy = cy, l3 = l3, r3 = r3, look = look, auto = M.touch.auto }
  return math.max(-1, math.min(1, steer)), throttle, brake, boost, act
end

-- ---- the chase camera's extras (RoadPatch.update calls it with the frame's dt) ----------------------------------
-- returns the yaw offset (added to "behind the bike") and the pitch offset
function M.camera(st, dt)
  local c = M.last or {}
  st.camOff = st.camOff or 0
  st.camPitchOff = st.camPitchOff or 0
  st.camIdle = (st.camIdle or 0) + dt
  -- R3: a tap recentres, held = look back (as V held / C)
  if c.r3 then st.r3T = (st.r3T or 0) + dt else
    if st.r3T and st.r3T > 0 and st.r3T < 0.3 then st.camOff, st.camPitchOff = 0, 0; M.stats.recentres = M.stats.recentres + 1 end
    st.r3T = nil
  end
  local lookBack = c.look or (st.r3T and st.r3T >= 0.3)
  if lookBack and not st.lookBack then M.stats.lookBacks = M.stats.lookBacks + 1 end
  st.lookBack = lookBack and true or nil
  if c.l3 and not st.l3Was then M.horn(st) end
  st.l3Was = c.l3
  if c.cx ~= 0 or c.cy ~= 0 then
    st.camOff = st.camOff + (c.cx or 0) * M.CAM_RATE * dt
    st.camPitchOff = math.max(-0.2, math.min(0.8, st.camPitchOff + (c.cy or 0) * 1.2 * dt))
    st.camIdle = 0
  elseif st.camIdle > M.CAM_RETURN then
    local u = 1 - math.exp(-dt * 2.5)
    st.camOff = st.camOff - (((st.camOff + math.pi) % (2 * math.pi)) - math.pi) * u
    st.camPitchOff = st.camPitchOff * (1 - u)
  end
  return (lookBack and math.pi or 0) + st.camOff, st.camPitchOff, lookBack
end

function M.recentre(st) if st then st.camOff, st.camPitchOff = 0, 0; M.stats.recentres = M.stats.recentres + 1 end end

function M.horn(st)
  M.stats.horns = M.stats.horns + 1
  if st then st.hornT = 0.6 end
  pcall(function() require("src.colosseum.ColosseumAudio").play(M.HORN_SOUND, st and st.f and st.f.cache) end)
end

-- ---- the field's / online shortcuts kept off the bike's buttons while riding ------------------------------------
M.SWALLOW_PAD = { a = true, x = true, leftstick = true, rightstick = true }
-- the A keys (talk), E (get off), and the field's dev keys that would act mid-ride (H HUD, C collision, V viewer,
-- N respawn at an entry); C / V / H are the bike's recentre / look back / horn
M.SWALLOW_KEY = { ["return"] = true, space = true, z = true, kpenter = true, e = true, h = true, c = true, v = true, n = true,
  j = true, k = true, i = true, l = true } -- (J / L / I / K orbit the camera: K was the field's cull switch, L the online LINK)
function M.installSession(session)
  if type(session) ~= "table" or session._ride9 then return end
  session._ride9 = true
  local function fieldOf() local ok, f = pcall(function() return session.field:field() end); return ok and f or nil end
  local okP, oPad = pcall(function() return session.gamepadpressed end)
  if okP and type(oPad) == "function" then
    session.gamepadpressed = function(self, b, ...)
      local f = fieldOf()
      local ok, st = M.riding(f)
      if ok and not fieldBusy(f) and M.SWALLOW_PAD[b] then M.stats.swallowed = M.stats.swallowed + 1; return true end
      return oPad(self, b, ...)
    end
  end
  local okK, oKey = pcall(function() return session.keypressed end)
  if okK and type(oKey) == "function" then
    session.keypressed = function(self, key, ...)
      local f = fieldOf()
      local ok, st = M.riding(f)
      if ok and not fieldBusy(f) and M.SWALLOW_KEY[key] then
        M.stats.swallowed = M.stats.swallowed + 1
        if key == "c" then M.recentre(st) elseif key == "h" then M.horn(st) end
        return true
      end
      return oKey(self, key, ...)
    end
  end
  local okT, oTouch = pcall(function() return session.touchpressed end)
  if okT and type(oTouch) == "function" then
    session.touchpressed = function(self, id, x, y, ...)
      local f = fieldOf()
      if M.touchpressed(f, id, x, y) then return true end
      return oTouch(self, id, x, y, ...)
    end
  end
end

-- the triggers belong to the throttle / brake while riding (PadInput41.camera's zoom stands aside)
function M.triggersOwned()
  local ok = M.riding(nil)
  return ok
end

-- ---- drawing the touch buttons (only while touch is the input: ColoInput9) --------------------------------------
function M.draw(st, f)
  if not (st and f and st.mode == "ride") or fieldBusy(f) then return end
  if not require("src.colosseum.ColoInput9").touchUi() or frontOverlay() then return end
  local L = f.layout and f:layout()
  if not L then return end
  local g = love.graphics
  local held = touchHeld()
  local fnt = f:font(math.floor(13 * (L.u or 1)))
  g.push("all")
  g.setFont(fnt)
  for _, b in ipairs(M.buttons(L, st)) do
    local on = held[b.id] or (b.id == "auto" and M.touch.auto) or (b.id == "boost" and st.boosting)
    g.setColor(1, 1, 1, on and 0.32 or 0.14)
    g.circle("fill", b.x + b.r, b.y + b.r, b.r)
    g.setColor(1, 0.86, 0.45, on and 0.95 or 0.55)
    g.circle("line", b.x + b.r, b.y + b.r, b.r)
    g.setColor(1, 1, 1, on and 1 or 0.8)
    g.printf(b.label, b.x, b.y + b.r - fnt:getHeight() / 2, b.w, "center")
  end
  g.pop()
end

return M
