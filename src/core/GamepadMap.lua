-- Shared gamepad + raw joystick button tables for launcher and gameplay.
-- Hardware-measured NX overrides live in NX_* tables below.
--
-- Ported from gen1recomp.  The reason this is a module and not two literal
-- tables in Input.lua: SDL names face buttons by POSITION, and Nintendo's A
-- and B are mirrored relative to the Xbox layout SDL is named after, so on a
-- Switch the button physically labelled A arrives as SDL "b".  Selecting the
-- table at call time keeps that fact in exactly one file.

local GamepadMap = {}

-- LÖVE SDL game-controller mapping (D-pad / face / menu) — desktop/mobile.
GamepadMap.DEFAULT_GAMEPAD_BINDINGS = {
  dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
  a = "a", b = "b",
  -- DS X is north and Y is west (SDL uses Xbox position names).
  y = "x", x = "y",
  start = "start", back = "select",
  -- ...and the two shoulders, which are L and R on the console this
  -- generation was made for
  leftshoulder = "l", rightshoulder = "r",
}

-- Switch: LÖVE/SDL labels south as "a" and east as "b", but Nintendo UX is
-- physical A (east) = confirm (GB A), physical B (south) = cancel (GB B).
GamepadMap.NX_GAMEPAD_BINDINGS = {
  dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
  a = "b", -- SDL south = Nintendo B → GB B
  b = "a", -- SDL east = Nintendo A → GB A
  y = "x", -- SDL north = Nintendo X
  x = "y", -- SDL west = Nintendo Y
  start = "start", back = "select",
  leftshoulder = "l", rightshoulder = "r",
}

-- Generic SDL joysticks without a game-controller DB entry (Linux handhelds).
-- Desktop XInput order only: raw numbering is per-driver, and SDL's iOS/MFi
-- driver packs only the buttons a pad reports, which slides the D-pad onto
-- 7..10 (#620). These are defaults; Input:applyBindings layers "joyN" pad
-- rebinds over them (#632). Only sticks SDL does NOT recognize as gamepads
-- are served from this table (see GamepadMap.ignoreRawForJoystick).
GamepadMap.RAW_BUTTON_BINDINGS = {
  [1] = "a", [2] = "b",
  [3] = "y", [4] = "x",
  -- bug99: the shoulder pair (LB / RB in the XInput order, L1 / R1 in the
  -- generic D-input one). Without it a pad SDL does not recognize had no L
  -- or R at all -- the Zelda games' item / action / map buttons.
  [5] = "l", [6] = "r",
  [7] = "select", [8] = "start", [9] = "select", [10] = "start",
}

-- Switch OLED raw indices (1-based). Only when NOT isGamepad() — love-nx
-- also emits gamepadpressed; dual-path face presses break NamingScreen.
-- #1 = Nintendo B, #2 = Nintendo A; west/north serve DS Y/X.
GamepadMap.NX_RAW_BUTTON_BINDINGS = {
  [1] = "b", [2] = "a",
  [3] = "y", [4] = "x",
  [9] = "select", [10] = "start",
}

-- Raw index -> gamepad button *name* for RomImporter (then NX face swap applies).
GamepadMap.RAW_TO_GAMEPAD_BUTTON = {
  [1] = "a", [2] = "b",
  [5] = "leftshoulder", [6] = "rightshoulder",   -- bug99: as RAW_BUTTON_BINDINGS
  [7] = "back", [8] = "start", [9] = "back", [10] = "start",
}

GamepadMap.NX_RAW_TO_GAMEPAD_BUTTON = {
  [1] = "a", [2] = "b", -- SDL south/east names; NX_GAMEPAD_BINDINGS swaps to GB
  [9] = "back", [10] = "start",
}

-- Test hook: force NX tables without stubbing love.
GamepadMap._forceNXForTests = false

function GamepadMap._setForceNXForTests(v)
  GamepadMap._forceNXForTests = not not v
end

local function nxActive()
  if GamepadMap._forceNXForTests then return true end
  if love and love._os == "NX" then return true end
  if love and love.system and love.system.getOS() == "NX" then return true end
  return false
end

local function ps5Active()
  if love and love._os == "PS5" then return true end
  if love and love.system and love.system.getOS and love.system.getOS() == "PS5" then return true end
  return false
end

function GamepadMap.gamepadBindings()
  if nxActive() then return GamepadMap.NX_GAMEPAD_BINDINGS end
  return GamepadMap.DEFAULT_GAMEPAD_BINDINGS
end

-- The Controls menu uses the same defaults as Input, and displays Nintendo
-- labels rather than SDL's Xbox labels on Switch.
function GamepadMap.defaultPadForAction(action)
  for button, mapped in pairs(GamepadMap.gamepadBindings()) do
    if mapped == action then return button end
  end
end

function GamepadMap.buttonLabel(button)
  if nxActive() then
    local labels = {a='B',b='A',x='Y',y='X'}
    if labels[button] then return labels[button] end
  end
  -- PS5: a DualSense reports SDL's Xbox-position names with Cross as "a"
  -- (confirm, same as the default table), so only the labels differ.
  if ps5Active() then
    local labels = {a='CROSS',b='CIRCLE',x='SQUARE',y='TRIANGLE'}
    if labels[button] then return labels[button] end
  end
  return button:upper()
end

-- Whole raw-index table for Input:applyBindings joyBindings seeding (#632).
function GamepadMap.rawBindings()
  if nxActive() then return GamepadMap.NX_RAW_BUTTON_BINDINGS end
  return GamepadMap.RAW_BUTTON_BINDINGS
end

function GamepadMap.mapGamepadButton(button)
  return GamepadMap.gamepadBindings()[button]
end

-- Select+face display chords (docs / Nintendo UX):
--   Select+A → "2" (COLORS), Select+B → "3" (TILT),
--   Select+Y → "5", Select+X → "6", Select+L (leftshoulder) → "7".
-- For a/b: resolve through mapGamepadButton then GB a→"2", b→"3" so NX
-- Nintendo physical A/B match the docs despite SDL face-label swap.
-- Caller (Game:gamepadpressed) must require Select held; this is map-only.
function GamepadMap.displayChordDigit(gamepadButton)
  if gamepadButton == "y" then return "5" end
  if gamepadButton == "x" then return "6" end
  if gamepadButton == "leftshoulder" then return "7" end
  if gamepadButton == "a" or gamepadButton == "b" then
    local gb = GamepadMap.mapGamepadButton(gamepadButton)
    if gb == "a" then return "2" end
    if gb == "b" then return "3" end
  end
  return nil
end

-- love-nx / SDL: when isGamepad(), face+menu already arrive via gamepad*.
-- Applying joystickpressed raw on top double-fires GB A/B in one frame.
function GamepadMap.ignoreRawForJoystick(joystick)
  if not joystick then return false end
  local ok, isPad = pcall(function()
    return joystick.isGamepad and joystick:isGamepad()
  end)
  return ok and isPad == true
end

function GamepadMap.mapRawButton(index)
  if nxActive() then
    local nx = GamepadMap.NX_RAW_BUTTON_BINDINGS[index]
    if nx then return nx end
  end
  return GamepadMap.RAW_BUTTON_BINDINGS[index]
end

function GamepadMap.mapRawToGamepadButton(index)
  if nxActive() then
    local nx = GamepadMap.NX_RAW_TO_GAMEPAD_BUTTON[index]
    if nx then return nx end
  end
  return GamepadMap.RAW_TO_GAMEPAD_BUTTON[index]
end

-- ---------------------------------------------------------------------------
-- SDL game-controller mappings
--
-- WHY THE ANALOG STICK DID NOTHING ON THESE PADS.
--
-- A joystick SDL recognizes reports `leftx`/`lefty` through love.gamepadaxis,
-- which Input already handles.  One it does NOT recognize answers isGamepad()
-- false and only ever emits NUMBERED axes -- and the raw fallback hardcoded
-- axes 1 and 2.  Switch Pro pads over Bluetooth, the Joy-Con pair and most
-- GameSir models land in exactly that case on at least one shipped platform:
-- either missing from LOVE's built-in copy of gamecontrollerdb, or present
-- under a different GUID than the OS reports.  The stick moved, SDL delivered
-- axis 3/4/5, and nothing was listening.
--
-- Two halves to the fix.  This is the first: hand SDL the mappings so the pad
-- becomes a real gamepad and the ordinary leftx/lefty path serves it.  (The
-- second half is Input's adaptive raw fallback, for whatever is still
-- unrecognized.)  `assets/gamecontrollerdb.txt` loads first when the build
-- carries one -- that community file is the right place to add a pad -- and
-- these rows fill in behind it.
--
-- Format is SDL's own: GUID,name,mapping...  The platform field has to match
-- what SDL reports or the row is ignored, so each pad is listed per platform.
GamepadMap.EXTRA_MAPPINGS = {
  -- Nintendo Switch Pro Controller
  "030000007e0500000920000000000000,Nintendo Switch Pro Controller," ..
    "a:b0,b:b1,x:b2,y:b3,back:b8,guide:b16,start:b9,leftstick:b10," ..
    "rightstick:b11,leftshoulder:b4,rightshoulder:b5,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:b6,righttrigger:b7,platform:Linux,",
  "030000007e0500000920000000006800,Nintendo Switch Pro Controller," ..
    "a:b0,b:b1,x:b2,y:b3,back:b8,guide:b16,start:b9,leftstick:b10," ..
    "rightstick:b11,leftshoulder:b4,rightshoulder:b5,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:b6,righttrigger:b7,platform:Windows,",
  "030000007e0500000920000001000000,Nintendo Switch Pro Controller," ..
    "a:b0,b:b1,x:b2,y:b3,back:b8,guide:b16,start:b9,leftstick:b10," ..
    "rightstick:b11,leftshoulder:b4,rightshoulder:b5,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:b6,righttrigger:b7,platform:Mac OS X,",
  "050000007e0500000920000001000000,Nintendo Switch Pro Controller," ..
    "a:b0,b:b1,x:b2,y:b3,back:b8,guide:b16,start:b9,leftstick:b10," ..
    "rightstick:b11,leftshoulder:b4,rightshoulder:b5,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:b6,righttrigger:b7,platform:Android,",
  -- GameSir pads enumerate as generic XInput/HID; these are the shapes their
  -- Android and desktop modes report.
  "050000005e040000e002000030110000,GameSir Controller," ..
    "a:b0,b:b1,x:b2,y:b3,back:b6,guide:b8,start:b7,leftstick:b9," ..
    "rightstick:b10,leftshoulder:b4,rightshoulder:b5,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:a4,righttrigger:a5,platform:Android,",
  "03000000790000004718000000000000,GameSir Controller," ..
    "a:b0,b:b1,x:b3,y:b4,back:b10,start:b11,leftstick:b13," ..
    "rightstick:b14,leftshoulder:b6,rightshoulder:b7,dpup:h0.1," ..
    "dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2," ..
    "righty:a3,lefttrigger:a5,righttrigger:a4,platform:Windows,",
}

-- Register the mappings above (and any bundled database) with SDL.  Safe to
-- call more than once, and safe on a build with no joystick module at all:
-- every step is pcall'd, because one malformed row must not take boot down.
function GamepadMap.loadMappings()
  if GamepadMap._mappingsLoaded then return 0 end
  GamepadMap._mappingsLoaded = true
  local js = love and love.joystick
  if not (js and js.loadGamepadMappings) then return 0 end
  local n = 0
  -- the community database first when the build ships one: a real file is
  -- always more current than the handful of rows above
  if love.filesystem and love.filesystem.getInfo
     and love.filesystem.getInfo("assets/gamecontrollerdb.txt") then
    if pcall(js.loadGamepadMappings, "assets/gamecontrollerdb.txt") then
      n = n + 1
    end
  end
  for _, row in ipairs(GamepadMap.EXTRA_MAPPINGS) do
    if pcall(js.loadGamepadMappings, row) then n = n + 1 end
  end
  return n
end

return GamepadMap
