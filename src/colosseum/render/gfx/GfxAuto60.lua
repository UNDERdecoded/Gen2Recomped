-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- AUTO RENDER SCALE (GFX-ANDROID60-1, "-- droid60"): the LAST resort for a scene that misses the frame rate cap.
-- Only the 3D picture's size changes (menus, text and the touch controls are drawn at the window's size, always), in
-- small steps, never under the floor, and no effect is ever switched off. The row AUTO RENDER SCALE: "auto" = phones and
-- the Switch only, "on" = everywhere, "off" = never. A computer never scales unless its owner picks "on".
--
--   down   the frames of a whole second (the slowest tenth left out: a hitch is not a slow scene) average over the
--          budget x SLOW: one step down
--   check  the step has to buy at least GAIN of the frame time; if not, the processor is the limit and a smaller
--          picture would be a loss for nothing: the step is taken back and not tried again for HOLD_CPU seconds
--   up     after UP_AFTER good seconds one step back up; when that misses again, the wait doubles (to UP_MAX)
-- Under V-SYNC a frame's length says nothing about spare time, so "up" is a trial, not a measurement.

local A = {}
A.STEPS = { 1, 0.94, 0.88, 0.82, 0.76, 0.7 }
A.MIN_LINES = 432 -- never a picture of fewer lines than this through scaling
A.SLOW, A.GAIN = 1.06, 0.025
A.HOLD_CPU, A.UP_AFTER, A.UP_MAX = 30, 8, 120
A.WINDOW = 1 -- seconds
A.SETTLE = 0.4 -- seconds not counted after a step (the new targets are being made) or a room change

function A.new() return { ix = 1, t = 0, skip = A.SETTLE, ms = {}, sum = 0, good = 0, upWait = A.UP_AFTER, hold = 0, note = "" } end
A.state = A.new()

-- (pure) the smallest step allowed for a picture `lines` high at step 1
function A.floorIx(lines)
  local ix = 1
  for i = 2, #A.STEPS do if (lines or 720) * A.STEPS[i] >= A.MIN_LINES then ix = i end end
  return ix
end

-- (pure) the mean of a second's frames without the slowest tenth
function A.mean(ms)
  local n = #ms
  if n == 0 then return 0 end
  table.sort(ms)
  local keep = math.max(1, math.floor(n * 0.9))
  local s = 0
  for i = 1, keep do s = s + ms[i] end
  return s / keep
end

local function step(st, to, note)
  st.ix, st.note, st.skip, st.good, st.changes = to, note, A.SETTLE, 0, (st.changes or 0) + 1
end

-- one frame of dt seconds; budget = the frame time wanted (ms); lines = the 3D picture's height at step 1.
-- Returns the scale factor to use.
function A.tick(st, dt, budget, lines)
  if st.hold > 0 then st.hold = st.hold - dt end
  if st.skip > 0 then st.skip = st.skip - dt; return A.STEPS[st.ix] end
  if dt > 0.25 then return A.STEPS[st.ix] end -- a load, or the app was in the background
  local ms = st.ms
  ms[#ms + 1] = dt * 1000
  st.sum = st.sum + dt
  if st.sum < A.WINDOW then return A.STEPS[st.ix] end
  local m = A.mean(ms)
  for i = #ms, 1, -1 do ms[i] = nil end
  st.sum, st.last = 0, m
  local slow = m > budget * A.SLOW
  local tr = st.trial
  st.trial = nil
  if tr == "down" and slow and m > st.before * (1 - A.GAIN) then
    st.hold = A.HOLD_CPU
    step(st, math.max(1, st.ix - 1), "processor-bound")
  elseif slow then
    if tr == "up" then st.upWait = math.min(A.UP_MAX, st.upWait * 2) end
    if st.ix < A.floorIx(lines) and st.hold <= 0 then
      st.before, st.trial = m, "down"
      step(st, st.ix + 1, "too slow")
    end
    st.good = 0
  else
    st.good = st.good + A.WINDOW
    if st.ix > 1 and st.good >= st.upWait then
      st.trial = "up"
      step(st, st.ix - 1, "trying larger")
    end
  end
  return A.STEPS[st.ix]
end

function A.wanted(eff, phone)
  local v = eff and eff.autoScale or "auto"
  return v == "on" or (v == "auto" and phone == true)
end

-- a new room: the scale stays, the evidence does not
function A.room(name)
  local st = A.state
  if st.room == name then return end
  st.room = name
  st.skip, st.sum, st.trial, st.hold, st.good, st.upWait = 1, 0, nil, 0, 0, A.UP_AFTER
  for i = #st.ms, 1, -1 do st.ms[i] = nil end
end

-- the factor for this frame (Gfx.applyScales); 1 when the row is off
A.k = 1
function A.frame(dt, eff, phone, lines)
  if not A.wanted(eff, phone) then
    if A.k ~= 1 then A.state = A.new() end
    A.k = 1
    return 1
  end
  local cap = (eff.fpsCap or 60) > 0 and eff.fpsCap or 60
  A.k = A.tick(A.state, dt, 1000 / cap, lines)
  return A.k
end
function A.acting() return A.k < 0.999 end

return A
