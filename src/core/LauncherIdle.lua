-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S IDLE MODE (launcherpower1).
--
-- Reported from play (2026-12-22): "the launcher on Android/mobile ... is
-- using about 5 watts of power without a game open ... With colosseum open
-- ... it sits around 2 watts".  The launcher is an immediate-mode UI over a
-- live background (an imported game's own title screen): every frame
-- rebuilt and presented at the frame cap, 60 times a second, whether or not
-- a single pixel changed.  On a 1080x2400 phone panel that is the whole cost.
--
-- So main.lua's love.run asks this module, while the LAUNCHER owns the window
-- (never a game, an editor or the boot report), whether this pass of the
-- loop should update and/or draw, and how long it may sleep:
--
--   interact  an input event in the last INTERACT seconds, or a pointer /
--             touch / key / pad button still held: every frame, as before;
--   anim      decorative animation is wanted (the logo shine, the live
--             background, a popup sliding in): ANIM_FPS (30) frames a second;
--   busy      work with progress on screen (an import, a scrape, a sign-in):
--             updates at 60 a second (an import's worker runs in update),
--             frames at BUSY_FPS;
--   idle      nothing: an update every IDLE_UPDATE seconds (KEEPALIVE while
--             the background game's music needs feeding), a frame only when
--             something asked for one (dirty) or every IDLE_DRAW seconds;
--   hidden    minimised / not visible: updates only, no frames.
--
-- Between passes the loop sleeps in POLL slices, pumping events after each,
-- so the first input after an idle stretch is drawn on the next pass.
--
-- LAUNCHER ANIMATIONS (launcher Settings): ON animates for a minute after the
-- last input (ANIM_SECS.on; the default on computers and consoles); REDUCED
-- for ANIM_SECS.reduced seconds, then holds still (the default on phones);
-- OFF never animates the decorations (the background shows a still frame).  Every mode idles the same way once
-- its animation window is over.
--
-- Pure Lua, no love.* at require time: tests drive it with their own clock.

local LI = {}

LI.INTERACT = 1.0
LI.ANIM_FPS = 30
LI.BUSY_FPS = 15
LI.BUSY_UPDATE = 1 / 60
LI.IDLE_UPDATE = 0.25
LI.KEEPALIVE = 0.1
LI.IDLE_DRAW = 1.0
LI.HIDDEN_UPDATE = 0.5
LI.POLL = 0.025
LI.ANIM_SECS = { on = 60, reduced = 8, off = 0 }
LI.MODES = { "on", "reduced", "off" }
LI.PULSE_PERIOD = 2.8      -- RomImporter's shine sweep: frozen only at a wrap
LI.AXIS_DEAD = 0.25
LI.GC_AFTER = 0.5          -- s into idle: one full garbage collection

local st = {
  lastInput = -math.huge, animUntil = -math.huge, keepUntil = -math.huge,
  lastUpdate = -math.huge, lastDraw = -math.huge,
  dirty = true, visible = true, focused = true,
  held = {}, heldCount = 0, touches = 0, mouse = 0,
  busy = {}, frozen = false, winding = false, owned = false,
  stats = { updates = 0, draws = 0, passes = 0, wakes = 0 },
}
LI._st = st

local function clock()
  if LI.clock then return LI.clock() end
  return love and love.timer and love.timer.getTime and love.timer.getTime() or os.clock()
end

---------------------------------------------------------------- the mode

-- POKEPORT_LAUNCHER_IDLE=0 turns the whole thing off (measurements, triage)
function LI.enabled()
  if LI.forceEnabled ~= nil then return LI.forceEnabled end
  local e = os.getenv and os.getenv("POKEPORT_LAUNCHER_IDLE")
  return e ~= "0"
end

function LI.phone()
  local os_ = love and love.system and love.system.getOS and love.system.getOS()
  return os_ == "Android" or os_ == "iOS"
end

function LI.defaultMode() return LI.phone() and "reduced" or "on" end

-- the launcher's settings table (RomImporter:_settings) or nil
LI.options = nil
function LI.mode()
  local m = LI.options and LI.options.launcherAnimations
  if m == "on" or m == "reduced" or m == "off" then return m end
  return LI.defaultMode()
end

---------------------------------------------------------------- signals

-- an input or window event, as love.run pulls it off the queue
local INPUT = {
  keypressed = true, keyreleased = true, textinput = true, textedited = true,
  mousepressed = true, mousereleased = true, mousemoved = true, wheelmoved = true,
  touchpressed = true, touchmoved = true, touchreleased = true,
  gamepadpressed = true, gamepadreleased = true, joystickpressed = true,
  joystickreleased = true, joystickhat = true, filedropped = true, directorydropped = true,
}
local WINDOW = { resize = true, displayrotated = true, joystickadded = true, joystickremoved = true }

function LI.event(name, a, b, c)
  if name == "gamepadaxis" or name == "joystickaxis" then
    -- (joystick, axis, value): held while any axis is pushed past the dead zone
    st.axes = st.axes or {}
    local k = tostring(a) .. ":" .. tostring(b)
    local pushed = type(c) == "number" and math.abs(c) > LI.AXIS_DEAD
    if pushed then LI.poke() end
    st.axes[k] = pushed or nil
    st.axisHeld = next(st.axes) ~= nil
    return
  end
  if INPUT[name] then
    LI.poke()
    if name == "mousepressed" then st.mouse = st.mouse + 1
    elseif name == "mousereleased" then st.mouse = math.max(0, st.mouse - 1)
    elseif name == "touchpressed" then st.touches = st.touches + 1
    elseif name == "touchreleased" then st.touches = math.max(0, st.touches - 1)
    elseif name == "keypressed" then
      if not st.held[a] then st.held[a] = true; st.heldCount = st.heldCount + 1 end
    elseif name == "keyreleased" then
      if st.held[a] then st.held[a] = nil; st.heldCount = math.max(0, st.heldCount - 1) end
    elseif name == "gamepadpressed" or name == "joystickpressed" then
      local k = "pad:" .. tostring(b)
      if not st.held[k] then st.held[k] = true; st.heldCount = st.heldCount + 1 end
    elseif name == "joystickhat" then
      st.hatHeld = c ~= nil and c ~= "c" or false
    elseif name == "gamepadreleased" or name == "joystickreleased" then
      local k = "pad:" .. tostring(b)
      if st.held[k] then st.held[k] = nil; st.heldCount = math.max(0, st.heldCount - 1) end
    end
    return
  end
  if name == "focus" then
    st.focused = a and true or false
    -- a lost focus can swallow the key-ups
    if not st.focused then
      st.held, st.heldCount, st.mouse, st.touches, st.axisHeld, st.hatHeld = {}, 0, 0, 0, false, false
      st.axes = {}
    else
      LI.poke()
    end
  elseif name == "visible" then
    st.visible = a and true or false
    if st.visible then LI.poke() end
  elseif WINDOW[name] then
    LI.poke()
  end
end

-- treat now as input: full rate for INTERACT seconds, a redraw now
function LI.poke()
  st.lastInput = clock()
  st.dirty = true
  st.frozen = false
end

-- something changed that the screen should show (an async result)
function LI.invalidate() st.dirty = true end

-- animation frames wanted for `secs` (a popup sliding in, a transition)
function LI.request(secs)
  local u = clock() + (tonumber(secs) or 0.5)
  if u > st.animUntil then st.animUntil = u end
end

-- the background game's music is playing: keep updates coming often enough
-- to feed it (but no frames)
function LI.keepalive(secs)
  local u = clock() + (tonumber(secs) or 0.5)
  if u > st.keepUntil then st.keepUntil = u end
end

-- fn() -> truthy while work with progress on screen is running
function LI.addBusy(key, fn) st.busy[key] = fn end

local function busy()
  for _, fn in pairs(st.busy) do
    local ok, b = pcall(fn)
    if ok and b then return true end
  end
  return false
end

---------------------------------------------------------------- deciding

local function holding()
  return st.heldCount > 0 or st.mouse > 0 or st.touches > 0 or st.axisHeld == true or st.hatHeld == true
end

-- decorative animation wanted now (the mode's window after the last input,
-- a request, or a shine sweep winding down to its resting point)
function LI.animating(now)
  now = now or clock()
  if not LI.enabled() then return true end
  if now < st.animUntil then return true end
  if not (st.visible and st.focused) then return false end
  local secs = LI.ANIM_SECS[LI.mode()] or 0
  return now - st.lastInput < secs
end

function LI.phase(now)
  now = now or clock()
  if not st.visible then return "hidden" end
  if now - st.lastInput < LI.INTERACT or holding() then return "interact" end
  if now < st.animUntil then return "anim" end
  if LI.animating(now) or st.winding then return "anim" end
  if busy() then return "busy" end
  return "idle"
end

-- this pass: update?, draw?  (called with the loop's own clock)
function LI.frame(now)
  now = now or clock()
  st.stats.passes = st.stats.passes + 1
  local ph = LI.phase(now)
  -- GARBAGE WHILE NOBODY WATCHES: an idle launcher allocates almost nothing,
  -- so the collector's debt waited for the first frame after a touch -- a
  -- 100+ ms collection (JIT off, a 150 MB heap with a DS title behind) right
  -- when the player expects an answer. Half a second into idle, the whole
  -- collection runs once instead.
  if ph == "idle" and st.phase ~= "idle" then st.gcAt = now + LI.GC_AFTER end
  if ph ~= "idle" then st.gcAt = nil end
  if st.gcAt and now >= st.gcAt then
    st.gcAt = nil
    if LI.collect then LI.collect() else collectgarbage("collect") end
    st.stats.collects = (st.stats.collects or 0) + 1
  end
  st.phase = ph
  local upd, drw = false, false
  local function due(last, every) return now - last >= every - 0.002 end
  if ph == "interact" then
    upd, drw = true, true
  elseif ph == "anim" then
    upd = due(st.lastDraw, 1 / LI.ANIM_FPS) or st.dirty
    drw = upd
  elseif ph == "busy" then
    upd = due(st.lastUpdate, LI.BUSY_UPDATE)
    drw = st.dirty or due(st.lastDraw, 1 / LI.BUSY_FPS)
  elseif ph == "idle" then
    local every = (now < st.keepUntil) and LI.KEEPALIVE or LI.IDLE_UPDATE
    upd = st.dirty or due(st.lastUpdate, every) or due(st.lastDraw, LI.IDLE_DRAW)
    drw = st.dirty or due(st.lastDraw, LI.IDLE_DRAW)
  else -- hidden
    local every = (now < st.keepUntil) and LI.KEEPALIVE or LI.HIDDEN_UPDATE
    upd = due(st.lastUpdate, every)
  end
  if upd then st.lastUpdate = now; st.stats.updates = st.stats.updates + 1 end
  if drw then st.lastDraw = now; st.dirty = false; st.stats.draws = st.stats.draws + 1 end
  return upd, drw
end

-- how long the loop may sleep before its next pass (0 = do not; the frame
-- cap's own pacing applies while interacting)
function LI.sleepFor(now)
  now = now or clock()
  local ph = st.phase or LI.phase(now)
  if ph == "interact" then return 0 end
  local nextDue
  if ph == "anim" then nextDue = st.lastDraw + 1 / LI.ANIM_FPS
  elseif ph == "busy" then nextDue = math.min(st.lastUpdate + LI.BUSY_UPDATE, st.lastDraw + 1 / LI.BUSY_FPS)
  elseif ph == "idle" then
    local every = (now < st.keepUntil) and LI.KEEPALIVE or LI.IDLE_UPDATE
    nextDue = math.min(st.lastUpdate + every, st.lastDraw + LI.IDLE_DRAW)
  else
    local every = (now < st.keepUntil) and LI.KEEPALIVE or LI.HIDDEN_UPDATE
    nextDue = st.lastUpdate + every
  end
  local s = nextDue - now
  if s > LI.POLL then s = LI.POLL end
  if s < 0 then s = 0 end
  return s
end

-- the launcher took the window (back from a game / an editor): start awake
function LI.own(owned)
  owned = owned and true or false
  if owned and not st.owned then LI.poke() end
  st.owned = owned
end

---------------------------------------------------------------- the pulse

-- RomImporter's `pulse` clock (the logo shine, glows, the caret): advances
-- while animating; once animation is over it runs on to the end of the
-- current shine sweep (a band frozen half-way over the logo would look like a
-- smear) and stops there.  OFF never advances it.
function LI.pulse(p, dt)
  p = p or 0
  if not LI.enabled() then st.winding = false return p + (dt or 0) end
  if LI.mode() == "off" and clock() >= st.animUntil then
    st.winding = false
    local r = p % LI.PULSE_PERIOD
    if r ~= 0 then return p - r end
    return p
  end
  if LI.animating() then
    st.winding, st.frozen = false, false
    return p + (dt or 0)
  end
  if st.frozen then st.winding = false return p end
  local n = p + (dt or 0)
  if math.floor(n / LI.PULSE_PERIOD) ~= math.floor(p / LI.PULSE_PERIOD) then
    st.frozen, st.winding = true, false
    return math.floor(n / LI.PULSE_PERIOD) * LI.PULSE_PERIOD
  end
  st.winding = true
  return n
end

-- the live background should hold its picture (no game frames drawn)
function LI.backdropFrozen(now)
  if not LI.enabled() then return false end
  if LI.mode() == "off" then return true end
  return not LI.animating(now)
end

function LI.stats() return st.stats end

-- tests
function LI._reset()
  st.lastInput, st.animUntil, st.keepUntil = -math.huge, -math.huge, -math.huge
  st.lastUpdate, st.lastDraw = -math.huge, -math.huge
  st.dirty, st.visible, st.focused = true, true, true
  st.held, st.heldCount, st.touches, st.mouse, st.axisHeld, st.hatHeld, st.axes = {}, 0, 0, 0, false, false, {}
  st.busy, st.frozen, st.winding, st.owned, st.phase = {}, false, false, false, nil
  st.stats = { updates = 0, draws = 0, passes = 0, wakes = 0 }
end

return LI
