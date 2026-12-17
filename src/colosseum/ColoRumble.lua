-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PAD'S RUMBLE (graphics round 3: the OPTIONS hub's VIBRATION row made real).
--
-- FROM CODE (start.dol, USA): the game's one rumble setter is 0x800F78A4
-- (pad, skip, strength u8, frames, mode u8): it finds the pad's 0x6C-byte
-- record (0x80401C10 + n * 0x6C), and stores +0x5C = 1 (on), +0x60 =
-- strength * 15, +0x64 = frames, +0x68 = mode. The pad task (0x800F8428)
-- counts +0x64 down each frame and drives the motor: strength * 15 above
-- 3600 = on every frame; below 100 = off; between = on whenever an
-- accumulator of strength * 15 passes 3600 (a duty cycle of s * 15 / 3600).
-- Option 9 is VIBRATION (0 = ON; read with 0x80135168(0, 9)). The setter's
-- callers - every one, start.dol and all 169 REL modules on the disc were
-- scanned for calls to it:
--   0x80020618  the options screen: switching VIBRATION on rumbles once,
--               strength 255 for 30 frames;
--   0x80022B3C  script native 163 (two int arguments): when option 9 is ON,
--               strength 255 for 21 frames, again 60 frames later, then 48
--               frames 60 frames after that (it then waits 96 frames and
--               plays a POKeMON's cry - that part is not done here);
--   0x801D2404  the e-mail arrival notice (field/Mail28): strength 255 for
--               30 frames, re-armed every frame while the notice is under
--               180 frames old.
-- Here: love.joystick vibration on every connected pad that supports it,
-- strength = min(1, s * 15 / 3600) (the duty cycle as an analog level).
-- Native 163 is added only when the VM's natives table has no handler for
-- it (it is a timing-free rumble here: the game's waits are not added to
-- the script).

local M = {}
M.stats = { pulses = 0, n163 = 0, padsHit = 0 }
M.FULL = 3600

local active = {} -- { from, to, level } in frames
local frame, lastLevel = 0, 0

local function vibrationOn()
  local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
  if not ok then return true end
  return S.get(S.load(), "vibration") ~= false
end
M.vibrationOn = vibrationOn

-- the game's strength byte -> a motor level 0..1 (pure)
function M.level(strength)
  local s = math.max(0, math.min(255, math.floor(strength or 255))) * 15
  if s < 100 then return 0 end
  return math.min(1, s / M.FULL)
end

-- native 163's pattern (pure): { { from, frames } ... }
M.PATTERN_163 = { { 0, 21 }, { 60, 21 }, { 120, 48 } }
M.OPTION_ON = { { 0, 30 } }

local function pads()
  local out = {}
  local js = love and love.joystick and love.joystick.getJoysticks and love.joystick.getJoysticks() or {}
  for _, j in ipairs(js) do
    local ok, sup = pcall(j.isVibrationSupported, j)
    if ok and sup then out[#out + 1] = j end
  end
  return out
end

local function setMotor(level)
  if level == lastLevel then return end
  lastLevel = level
  for _, j in ipairs(pads()) do
    pcall(j.setVibration, j, level, level)
    if level > 0 then M.stats.padsHit = M.stats.padsHit + 1 end
  end
end

-- start a pattern (list of { from, frames }) at the game's strength byte
function M.play(pattern, strength, force)
  if not force and not vibrationOn() then return false end
  local lv = M.level(strength or 255)
  if lv <= 0 then return false end
  for _, p in ipairs(pattern or M.OPTION_ON) do
    active[#active + 1] = { from = frame + p[1], to = frame + p[1] + p[2], level = lv }
  end
  M.stats.pulses = M.stats.pulses + 1
  return true
end
function M.pulse(strength, frames, force) return M.play({ { 0, frames or 30 } }, strength, force) end

-- the motor level now (pure over the active list; tests)
function M.levelAt(f)
  local lv = 0
  for _, a in ipairs(active) do if f >= a.from and f < a.to and a.level > lv then lv = a.level end end
  return lv
end

-- every frame (frames: 60 Hz steps)
function M.update(dt)
  frame = frame + math.max(1, math.floor((dt or 1 / 60) * 60 + 0.5))
  local keep = {}
  for _, a in ipairs(active) do if a.to > frame then keep[#keep + 1] = a end end
  active = keep
  local lv = vibrationOn() and M.levelAt(frame) or 0
  pcall(setMotor, lv)
end

function M.stop()
  active = {}
  pcall(setMotor, 0)
end
function M._reset() active, frame, lastLevel = {}, 0, 0 end

-- ---- install: native 163, the mail notice's strength + the option gate -----------------------
function M.install()
  if M._installed then return end
  M._installed = true
  local okV, VM = pcall(require, "src.colosseum.ScriptVM")
  if okV and VM and VM.new then
    local oNew = VM.new
    VM.new = function(bytes, opts, ...)
      if type(opts) == "table" and type(opts.natives) == "table" and opts.natives[163] == nil then
        opts.natives[163] = function()
          M.stats.n163 = M.stats.n163 + 1
          M.play(M.PATTERN_163, 255)
          return 0
        end
      end
      return oNew(bytes, opts, ...)
    end
  end
  local okM, Mail = pcall(require, "src.colosseum.field.Mail28")
  if okM and Mail then
    -- 0x801D25C4 passes strength 255: the motor fully on (round 28 guessed 0.6)
    Mail.NOTICE_RUMBLE_STRENGTH = M.level(255)
    for _, name in ipairs({ "noticeStep", "noticeEnd" }) do
      local o = Mail[name]
      if type(o) == "function" then
        Mail[name] = function(...)
          local r = o(...)
          if not vibrationOn() then pcall(setMotor, 0); lastLevel = -1 end
          return r
        end
      end
    end
  end
end

return M
