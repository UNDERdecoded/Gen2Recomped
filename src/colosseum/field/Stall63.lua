-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A HELD SCRIPTED WALK, THE GAME'S OWN RULE (round 63, start.dol USA).
--
-- FROM CODE:
--   * native 61 (0x80185EE8 -> 0x8018AACC) starts the walk: the entry's +0x54 = 1, the target at +0x5C, the
--     stall counter +0x97 = 0, the heading on the character (+0x40) once; word bit 0x8 is ORed in; the mode argument
--     only clears +0x22 when 0 - nothing about collision.
--   * every frame 0x80181850 copies the position into +0x9C (the previous position, 0x8018FBDC) and, for +0x54 = 1,
--     calls 0x801858C4: 0x80185AAC moves the walker (0x80188214 -> the character step 0x8018E9B4 with the word's
--     collision bits; an OVERSHOOT - distance to the target after the step > before - puts it at the target and ends
--     the walk), then the HELD TEST: when the position moved less than 1e-4 (sda2 -0x5E78, a double) on every axis
--     since +0x9C, +0x97 += 1, else +0x97 = 0; when +0x97 > 60 (0x3C) the walker is PLACED AT THE TARGET
--     (0x8018FC74 + 0x8018FBDC) and the walk ends (+0x54 = 0, +0x97 = 0).
--   * the clip follows the distance moved (0x80185B90): a held walker (n < 0.4) shows the IDLE clip.
--   * walls: a collision object is off only through 0x8010C844 (+0x24 bit 0 of its state row), reached from native
--     96 (a door row's +0x0A object), 118 (an object) and 122 (the running event's object); the floor load clears
--     every row (all on). Natives 63 / 64 / 151 and the walk's mode do not touch the walls.
-- So a scripted walker a wall holds stands (idle clip) for 61 frames and is then placed at its target - the game's
-- own rule (M2_enter_1F fn 9 / fn 10: the .ccd object 0 box at the counter gap; door 37's row has no object).
-- PORT: FieldCutscene.moveActor asks C.stall63 after each step (replacing round 8's 1.0 s "no progress" rule):
-- frames are counted at 60 per second (the port's dt), the 1e-4 test is per frame (scaled by the frames of one
-- update). M.ON = false restores round 8's rule.
-- No game data here (the constants are the code's).

local M = {}
M.ON = true
M.EPS = 1e-4     -- sda2 -0x5E78
M.FRAMES = 60    -- +0x97 > 0x3C
M.FPS = 60
M.stats = { held = 0, placed = 0, safety = 0 }
M.SAFETY = 3.0 -- seconds without getting closer (RECONSTRUCTED, see M.step)

-- after one step: a = the walker, ox / oy / oz = its position before the step, tgt = { x, z }, dt seconds.
-- Returns true when the walker was placed at its target (the walk ends).
function M.step(cut, a, ox, oy, oz, tgt, dt)
  local frames = math.max(1, (dt or 0) * M.FPS)
  local eps = M.EPS * frames
  local still = math.abs((a.x or 0) - ox) < eps and math.abs((a.z or 0) - oz) < eps
    and math.abs((a.y or 0) - (oy or a.y or 0)) < eps
  -- RECONSTRUCTED safety net: a walker that jitters without getting closer (the port's push differs from the game's
  -- ten push-outs) for SAFETY seconds is placed too, so a script's native-62 wait can never hang
  local dx, dz = tgt.x - (a.x or 0), tgt.z - (a.z or 0)
  local dist = math.sqrt(dx * dx + dz * dz)
  if a.best63For ~= tgt or not a.best63 or dist < a.best63 - 1e-3 then a.best63For, a.best63, a.noProg63 = tgt, dist, 0
  else a.noProg63 = (a.noProg63 or 0) + (dt or 0) end
  local safety = (a.noProg63 or 0) > M.SAFETY
  if not still and not safety then
    a.stall63, a.held63 = 0, nil
    return false
  end
  if still then
    a.held63 = true
    a.stall63 = (a.stall63 or 0) + frames
    M.stats.held = M.stats.held + 1
  end
  if not safety and a.stall63 <= M.FRAMES then return false end
  if safety and not still then M.stats.safety = M.stats.safety + 1 end
  a.best63, a.best63For, a.noProg63 = nil, nil, 0
  a.stall63, a.held63 = 0, nil
  a.x, a.z = tgt.x, tgt.z
  if cut and cut.floorY and not a.noFloor53 then a.y = cut:floorY(a.x, a.y, a.z) end
  M.stats.placed = M.stats.placed + 1
  if cut then
    cut.stats = cut.stats or {}
    cut.stats.wallStalls = (cut.stats.wallStalls or 0) + 1
    if cut.log then cut:log(("scripted walk held %d frames: placed at its target (0x801858C4)"):format(M.FRAMES + 1)) end
  end
  return true
end

-- the clip while held (0x80185B90: the distance moved, n < 0.4 -> idle)
function M.role(a, role)
  if M.ON and a and a.held63 then return "idle" end
  return role
end

function M.install(C)
  if not C then return end
  if M.ON then
    C.stall63 = M.step
    C.stallRole63 = M.role
  else
    C.stall63, C.stallRole63 = nil, nil
  end
end

return M
