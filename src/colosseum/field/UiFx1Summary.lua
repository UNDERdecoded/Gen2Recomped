-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- uifx1 round 3: THE SUMMARY'S PAGE COLOUR (start.dol), for field/FieldPartyActions.
--
-- The summary's frame pieces carry the element callback 0x80096C48: it reads window 0x53's page index (+0x95)
-- and writes the element's colour bytes (+0x64..0x66) from three float RGB rows at 0x8026F5C0:
--   page 0 INFO (40, 200, 255) blue, page 1 MOVES (55, 255, 210) green, page 2 RIBBONS (240, 255, 5) yellow.
-- The elements with that callback (read from the DOL's element rows at 0x802EF0A8 + 28 i, +0x14): below.
-- Dolphin: INFO blue, MOVES green, RIBBONS yellow panels (scratch uifx1 ref/p3 .. p5).

local M = {}
M.ON = true
M.COLOURS = { { 40, 200, 255 }, { 55, 255, 210 }, { 240, 255, 5 } }
M.ELEMENTS = { 217, 232, 233, 345, 346, 347, 348, 349, 350, 351, 352, 353, 354, 355, 356, 357, 358, 359, 360, 361, 362,
  363, 364, 365, 366, 367, 416, 417, 418, 419, 420, 421, 422, 423, 424, 425, 426, 427, 428, 429, 430, 431, 432, 433, 434,
  435, 436, 437, 438, 462, 463, 485, 486, 487, 488, 489, 490, 491, 492, 493, 494, 495, 496, 497, 498, 501 }
for i = 276, 313 do M.ELEMENTS[#M.ELEMENTS + 1] = i end
for i = 1366, 1402 do M.ELEMENTS[#M.ELEMENTS + 1] = i end
M.PAGE = { [0x54] = 1, [0x56] = 2, [0x58] = 3 } -- the window 0x53 page index + 1 (INFO, MOVES, RIBBONS)
-- the learn-move screen's pieces the summary does not show (Dolphin: no NEW badge on the MOVES page)
M.HIDE = { [394] = true }
M.HIDE_VIEW = { [394] = true, [385] = true } -- the MOVES page's view mode: no APPEAL / JAM picture either (Dolphin p4)
M.SET = {}
for _, i in ipairs(M.ELEMENTS) do M.SET[i] = true end

function M.colour(page)
  local c = M.COLOURS[page or 1] or M.COLOURS[1]
  return { c[1] / 255, c[2] / 255, c[3] / 255 }
end

-- page = 1..3 (FieldSummary15's page index)
function M.tint(W, page, info)
  local GW = require("src.colosseum.field.GameWindows")
  if not M.ON then GW.TINT = nil; return end
  GW.TINT = { els = M.SET, color = M.colour(page), hide = info and M.HIDE or M.HIDE_VIEW }
end

-- the ball the POKeMON was caught in (element 267 = 0x10B, callback 0x800965C8): the member's ball byte (+0x0F,
-- 0x8011F550) < 13 picks a sprite from the u16 table 0x802EED28 { -, 50, 51, 243, 244, 42, 49, 48, 47, 46, 45, 44, 43 }
-- (Gen 3 ball ids: MASTER, ULTRA, GREAT, POKe, SAFARI, NET, DIVE, NEST, REPEAT, TIMER, LUXURY, PREMIER) drawn at the
-- element's corner at its own size (0x801040F0). The port's members carry `ball` (the item); none = a POKe BALL.
M.BALL_EL = 267
M.BALL_SPRITE = { 50, 51, 243, 244, 42, 49, 48, 47, 46, 45, 44, 43 }
M.DEFAULT_BALL = 4
function M.ballSprite(m)
  local b = m and tonumber(m.ball) or M.DEFAULT_BALL
  if not (b and b >= 1 and b <= 12) then b = M.DEFAULT_BALL end
  return M.BALL_SPRITE[b]
end
function M.drawBall(W, ui, m)
  if not M.ON or m == nil or m.egg then return false end
  local e = W.doc.elements[M.BALL_EL]
  local sp = W.doc.sprites[M.ballSprite(m)]
  if not (e and sp and type(sp.t) == "string") then return false end
  love.graphics.setColor(1, 1, 1, 1)
  ui:drawRect(sp.t, sp.x, sp.y, sp.w, sp.h, e.x, e.y, sp.w, sp.h)
  return true
end

return M
