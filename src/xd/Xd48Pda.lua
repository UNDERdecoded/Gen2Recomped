-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 48 (XD-MENUS, -- xd48m): THE P*DA's CHOSEN-ROW BAR.
--   Window 0x6B's row elements carry no bar part (its callback draws it). Dolphin p44 f451 / 851 / 1301 / 1700
--   (per scanline, 640 x 480): the bar fills the row's strip (y - 4 .. y + h + 4, as the port) between two
--   circles - its LEFT end follows the right edge of a circle round (205, 238) r 181 (the card screen's rim:
--   Shadow Monitor's left end slants 357 -> 371, Cancel's 366 -> 349, Memo 378 -> 384, Mailbox 386), its RIGHT end
--   the right screen's rim, a circle round (488, 241) r 123 (Shadow 570 -> 588, Memo 598 -> 605, Mailbox 607,
--   Cancel 582 -> 558). The port's fixed 150-wide rectangle ended ~80 px short. Colour (78, 118, 72) over the
--   screen (port's was (102, 152, 89)). RECONSTRUCTED: measured (the callback's own shape not read).

local M = {}
M.ON = true
M.LEFT = { cx = 205.1, cy = 238.5, r = 180.8 }
M.RIGHT = { cx = 488.3, cy = 241.5, r = 122.7 }
M.COL = { 0.31, 0.47, 0.28, 0.95 }
M.STEPS = 8
M.stats = { bars = 0 }

-- (pure) the right edge of circle c at height y (nil outside it)
function M.edge(c, y)
  local d = c.r * c.r - (y - c.cy) ^ 2
  if d < 0 then return nil end
  return c.cx + math.sqrt(d)
end

-- (pure) the bar's outline for the strip y0 .. y1 in 640 x 480 units: { x1, y1, x2, y2, ... } (clockwise), or nil
function M.outline(y0, y1, steps)
  steps = steps or M.STEPS
  local pts = {}
  for i = 0, steps do -- the right end, top to bottom
    local y = y0 + (y1 - y0) * i / steps
    local x = M.edge(M.RIGHT, y)
    if not x then return nil end
    pts[#pts + 1] = x; pts[#pts + 1] = y
  end
  for i = steps, 0, -1 do -- the left end, bottom to top
    local y = y0 + (y1 - y0) * i / steps
    local x = M.edge(M.LEFT, y)
    if not x then return nil end
    pts[#pts + 1] = x; pts[#pts + 1] = y
  end
  return pts
end

-- draw the bar for a row strip (y, h in 640 x 480 units; ox, oy, s = Xd20Menu.view); true = drawn
function M.bar(ox, oy, s, y, h, a)
  if not M.ON then return false end
  local pts = M.outline(y, y + h)
  if not pts then return false end
  local g = love.graphics
  local sp = {}
  for i = 1, #pts, 2 do sp[i] = ox + pts[i] * s; sp[i + 1] = oy + pts[i + 1] * s end
  local c = M.COL
  g.setColor(c[1], c[2], c[3], c[4] * (a or 1))
  local ok = pcall(function()
    local tris = love.math.triangulate(sp)
    for _, t in ipairs(tris) do g.polygon("fill", t) end
  end)
  if not ok then return false end
  M.stats.bars = M.stats.bars + 1
  return true
end

-- THE ROWS' TEXT: Dolphin p44 f1700's glyph tops sit 6 px higher than the port's (Shadow Monitor 146 vs 152, Memo
-- 192 / 197, Mailbox 237 / 243, Cancel 327 / 333) at the same cap height (14), and run ~6 % wider (Shadow Monitor
-- 167 vs 157, Memo 157 / 147, Mailbox 74 / 70, Cancel 68 / 63). RECONSTRUCTED: measured (the slot's own offset /
-- advance for these f = 128 elements not read).
M.ROW_DY, M.ROW_SX = -6, 1.065
function M.rowText(p, t, x, y, size, s, col)
  if not (M.ON and p and p.tx) then return false end
  local g = love.graphics
  g.push()
  g.translate(x, y + M.ROW_DY * s)
  g.scale(M.ROW_SX, 1)
  p:tx(t, 0, 0, size, col)
  g.pop()
  return true
end

return M
