-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WINDOW SYSTEM'S CURSOR RULE (front round 6): which choosable element a
-- direction press moves to, as start.dol's default mover 0x80102F38 does it
-- (called from the window runner 0x801028B0 when the window's input mode -
-- (window row byte 1 >> 5) & 7, run-time +0x1A - is 1 or 2).
--
--   * coordinates are the elements' own x / y (their top-left corners, the
--     element row's +2 / +4), not their centres;
--   * up / down: candidates on that side (dy > 0) whose |dx| is under a band
--     (16 px), the nearest dy wins; left / right: candidates with dx > 0 and
--     |dy| under 12 px, the nearest dx wins;
--   * nothing found: both bands grow (+16 / +12 a pass, capped at 640 / 480)
--     and the search runs again until both are at their caps;
--   * still nothing and the window's mode is 2: WRAP - the FARTHEST element
--     on the other side within the first bands (16 / 12) is taken;
--   * ties keep the first element in the window's order (strict "<").
--
-- C.move(rects, sel, dx, dy, wrap) -> the new index (sel when nothing moves);
-- rects = { { x, y, ... }, ... } in the window's choosable order.
-- C.mode(windowRow) -> the input mode from a window's flags word (UiLayout's f).

local C = {}

C.BAND_X, C.BAND_Y = 16, 12
C.CAP_X, C.CAP_Y = 640, 480

function C.mode(win)
  local f = win and win.f
  if type(f) ~= "number" then return 1 end
  return math.floor((f % 256) / 32) % 8
end

local function pass(rects, sel, dx, dy, bx, by, far)
  local c = rects[sel]
  local best, bd = nil, nil
  for k, r in ipairs(rects) do
    if k ~= sel then
      local along, side, band
      if dy ~= 0 then
        along = (r.y - c.y) * dy
        side, band = math.abs(r.x - c.x), bx
      else
        along = (r.x - c.x) * dx
        side, band = math.abs(r.y - c.y), by
      end
      if far then along = -along end
      if along > 0 and side < band then
        if far then
          if not bd or along > bd then best, bd = k, along end
        elseif not bd or along < bd then best, bd = k, along end
      end
    end
  end
  return best
end

function C.move(rects, sel, dx, dy, wrap)
  if not (rects and rects[sel]) then return sel end
  local bx, by = C.BAND_X, C.BAND_Y
  while true do
    local k = pass(rects, sel, dx, dy, bx, by, false)
    if k then return k end
    if bx >= C.CAP_X and by >= C.CAP_Y then break end
    bx, by = math.min(C.CAP_X, bx + C.BAND_X), math.min(C.CAP_Y, by + C.BAND_Y)
  end
  if wrap then
    local k = pass(rects, sel, dx, dy, C.BAND_X, C.BAND_Y, true)
    if k then return k end
  end
  return sel
end

return C
