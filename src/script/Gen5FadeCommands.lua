-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- -- bwlifts4: BLACK / WHITE'S SCRIPT FADES, the SE stop and the SE wait.
-- READ FROM CODE (Black; ov10's command table at +0x1B4CC):
--
--   0x1AD / 0x1AE / 0x1AF / 0x1B0 / 0x1B5 / 0x1B6 / 0x1B7 / 0x1B8 all call
--   ov21 0x21B2EBC <kind, white>: 0x1AD (0, 0) 0x1AE (1, 0) 0x1AF (0, 1)
--   0x1B0 (1, 1) 0x1B5 (2, 0) 0x1B6 (3, 0) 0x1B7 (2, 1) 0x1B8 (3, 1). It
--   sets the script's "fading" flag (0x2189A1C, 1) and starts a task
--   (0x21B2F18): kind 0 / 2 fade IN (master brightness 16 -> 0), 1 / 3 fade
--   OUT (0 -> 16), to WHITE when `white` (mode 0xC: arm9 0x204E824 writes
--   +brightness for bits 4 / 8) else BLACK (mode 3, -brightness); kinds 0 / 1
--   at wait -1, kinds 2 / 3 at wait 4 (arm9 0x204E720); when the fade is done
--   the task clears the flag. The script does NOT wait.
--   0x1B1 waits for the flag (0x21B2875 -> 0x2189A24).
--   GFL's fade (arm9 0x204E720 / per frame 0x204E638): a negative wait steps
--   the brightness |wait| + 1 a frame, else 1 a frame after `wait` frames
--   each (the first wait divided by the speed); every step is times the
--   speed, 2 (set once at boot, 0x20055CE -> 0x204E6F4); clamped at the end.
--   So 0x1AE goes 4, 8, 12, 16 over four field frames; 0x1B6 holds two
--   frames, then 2 every fifth frame (38 field frames).
--   0xA7 (0x21AF26C) stops every SE the script started that still plays (the
--   script's SE mask, which 0xA6 fills: 0x21AF21C) and 0xA8 (0x21AF2E4)
--   waits until none of them plays.
--
-- In the port the fade is the script fade overlay (Commands.fadeStart), its
-- alpha stepped once a FIELD frame (2 ticks; the GFL frame is the field's,
-- 30 Hz -- INFERRED from the boot speed of 2). Cartridge links name these
-- `noop` (and 0x1B0 / 0x1B7 / 0x1B8 `bw_1B0` ...), and 0xA7 `bwelevatorwarp`
-- (an old reading: Castelia's car is moved by 0x1CD, see Gen4Commands
-- g4_bw_elevator_pick) -- the op says whose row it is.

local okCommands, Commands = pcall(require, "src.script.Commands")
if not okCommands then Commands = {} end

local M = {}

M.KINDS = {
  [0x1AD] = { "in", false, -1 }, [0x1AE] = { "out", false, -1 },
  [0x1AF] = { "in", true, -1 },  [0x1B0] = { "out", true, -1 },
  [0x1B5] = { "in", false, 4 },  [0x1B6] = { "out", false, 4 },
  [0x1B7] = { "in", true, 4 },   [0x1B8] = { "out", true, 4 },
}
M.SPEED = 2              -- 0x204E6F4(2) at boot
M.TICKS_PER_FRAME = 2    -- a field frame, 30 Hz
-- -- g45wait2: TRACED, the GFL fade steps once a V-BLANK, not once a field frame
-- (kit scratch_claude/gen45/wait2 NOTES CKPT 2): the main loop (arm9 0x02005166)
-- waits one V-blank (OS_WaitIRQ 0x0208459C) and then calls 0x02005230 ->
-- 0x0200567C -> the per-frame fade 0x0204E638 (ARM: counter, else brightness
-- += step, clamp, done) on EVERY pass -- no field frame-split test on that
-- path. So 0x1AE is 4 V-blanks, 0x1B6 38. Switch: GEN45_WAIT2=0 = the old 2.
if os.getenv("GEN45_WAIT2") ~= "0" then M.TICKS_PER_FRAME = 1 end  -- -- g45wait2

-- the brightness (0..16) after each field frame of a fade at `wait`
function M.steps(wait)
  wait = math.floor(tonumber(wait) or -1)
  local step, counter, reload
  if wait < 0 then
    step, counter, reload = (-wait + 1) * M.SPEED, 0, 0
  else
    step, counter, reload = M.SPEED, 0, wait
    if wait > 0 then counter = math.floor(wait / M.SPEED) end
  end
  local b, out = 0, {}
  for _ = 1, 1000 do
    if counter ~= 0 then
      counter = counter - 1
    else
      counter = reload
      b = math.min(16, b + step)
    end
    out[#out + 1] = b
    if b >= 16 then break end
  end
  return out
end

-- the overlay's alpha tick by tick for a fade in or out at `wait`
function M.levels(dir, wait)
  local t = {}
  for _, b in ipairs(M.steps(wait)) do
    local a = b / 16
    if dir == "in" then a = 1 - a end
    for _ = 1, M.TICKS_PER_FRAME do t[#t + 1] = a end
  end
  return t
end

local function overworld(ctx) return ctx and ctx.overworld end

-- 0x1AD..0x1B8: start the fade, carry on
function M.fade(ctx, op)
  local k = M.KINDS[tonumber(op) or -1]
  if not (k and Commands.fadeStart) then return end
  local dir, white, wait = k[1], k[2], k[3]
  -- the field's own fade back when the script leaves the screen down
  -- (Commands FadeOverlay: INFERRED, the 0x1AD speed)
  local bw = dir == "out" and { levelsIn = M.levels("in", -1), grace = 4 } or nil
  Commands.fadeStart(ctx, dir, white and "white" or "black", M.levels(dir, wait), bw)
end

-- 0x1B1: wait for it
function M.waitFade(ctx)
  local ow = overworld(ctx)
  if not (ow and Commands.fadeBusy and Commands.fadeBusy(ow)) then return end
  local runner = ctx.runner
  if not (runner and runner.yield) then return end
  local ticks = 0
  if Commands.g4WaitUntil and Commands.G45_WAIT2 then  -- -- g45wait2: polled a script run, next command the run after
    return Commands.g4WaitUntil(ctx, function()
      ticks = ticks + 1
      return ticks > 600 or not Commands.fadeBusy(ow)
    end)
  end
  runner.waitingCheck = function()
    ticks = ticks + 1
    return ticks > 600 or not Commands.fadeBusy(ow)
  end
  runner:yield()
end

-- the SEs a script started (0xA6's mask), kept on the script's context
function M.noteSe(ctx, id)
  if type(ctx) ~= "table" or id == nil then return end
  ctx.bwScriptSe = ctx.bwScriptSe or {}
  ctx.bwScriptSe[id] = true
end

-- 0xA7: stop them
function M.stopSe(ctx)
  local list = type(ctx) == "table" and ctx.bwScriptSe
  if not list then return end
  local okS, Sound = pcall(require, "src.core.Sound")
  for id in pairs(list) do
    if okS and Sound.stop then pcall(Sound.stop, id) end
  end
  ctx.bwScriptSe = nil
end

-- 0xA8 (no operand): wait until none of them plays
function M.anySePlaying(ctx)
  local list = type(ctx) == "table" and ctx.bwScriptSe
  if not list then return false end
  local okS, Sound = pcall(require, "src.core.Sound")
  if not (okS and Sound.isPlaying) then return false end
  for id in pairs(list) do
    local okP, on = pcall(Sound.isPlaying, id)
    if okP and on then return true end
  end
  return false
end

local function isGen5()
  local okV, V = pcall(require, "src.core.GameVersion")
  return okV and V.isGen5 and V.isGen5() or false
end

function M.install(L)
  local function emit(s, row) s.out[#s.out + 1] = row end
  local noop = L.noop
  if noop and not M.wrappedNoop then
    M.wrappedNoop = true
    L.noop = function(ins, s, ...)
      if ins and (M.KINDS[ins.op or -1] or ins.op == 0x1B1) and isGen5() then
        if ins.op == 0x1B1 then return emit(s, { "g5_wait_fade" }) end
        return emit(s, { "g5_fade", ins.op })
      end
      return noop(ins, s, ...)
    end
  end
  for _, op in ipairs({ 0x1B0, 0x1B7, 0x1B8 }) do
    local name = ("bw_%03X"):format(op)
    local prev = L[name]
    L[name] = function(ins, s, ...)
      if isGen5() then return emit(s, { "g5_fade", op }) end
      if prev then return prev(ins, s, ...) end
    end
  end
  -- 0xA7 is the SE stop wherever it is
  L.bwelevatorwarp = function(_, s) emit(s, { "g5_stop_se" }) end
  if Commands then
    Commands.g5_fade = function(ctx, op) return M.fade(ctx, op) end
    Commands.g5_wait_fade = function(ctx) return M.waitFade(ctx) end
    Commands.g5_stop_se = function(ctx) return M.stopSe(ctx) end
    -- 0xA6 notes its SE; 0xA8 with no operand waits for the noted ones
    pcall(require, "src.script.Gen4Commands")
    local play, wait = Commands.g4_play_sound, Commands.g4_wait_sound
    if play and not M.wrappedPlay then
      M.wrappedPlay = true
      Commands.g4_play_sound = function(ctx, soundId, ...)
        if isGen5() then
          local okV, G4 = pcall(require, "src.script.Gen4Commands")
          local id = okV and G4.valueOf and G4.valueOf(ctx, soundId) or soundId
          M.noteSe(ctx, id)
        end
        return play(ctx, soundId, ...)
      end
    end
    if wait and not M.wrappedWait then
      M.wrappedWait = true
      Commands.g4_wait_sound = function(ctx, soundId, ...)
        if soundId == nil and isGen5() and type(ctx) == "table" and ctx.bwScriptSe then
          if not M.anySePlaying(ctx) then return end
          local ticks = 0
          ctx.runner.waitingCheck = function()
            ticks = ticks + 1
            return ticks > 1800 or not M.anySePlaying(ctx)
          end
          return ctx.runner:yield()
        end
        return wait(ctx, soundId, ...)
      end
    end
  end
end

return M
