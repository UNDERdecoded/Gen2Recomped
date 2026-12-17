-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PC'S HAND ON THE CHOSEN SLOT (front round 4), for field/Pc33Draw (one
-- "-- front" line before its hand draw).
--
-- FROM CODE (start.dol): every PC cursor move (0x80054E54, 0x8005512C,
-- 0x80058A90, 0x80058E9C; the box grid and the party / EXIT column) asks the
-- cursor object for the chosen element (0x80104318) and hands that element's
-- x / y (+0x02 / +0x04) to 0x80057830, which moves window 0xA0 (the hand) so
-- its ORIGIN is that point: the hand picture (element 1903 and its poses) then
-- sits at its own offset (+1, +0) and a held POKeMON's icon (element 1902) at
-- (-9, +13). Round 33 put the hand's corner 26 px right / 6 px up of the slot
-- (RECONSTRUCTED). The box grid's anchors are window 0x93's 1 x 1 points; the
-- party column's elements are the icons (2182, 1583..1587) and EXIT (1568).
-- RECONSTRUCTED: the glide between two points (0x80057830's non-jump path
-- keeps a start and a target: not read) - the hand jumps; the box name's
-- place (the box choice's cursor is another window) keeps round 33's.

local M = {}
M.OFF = false
M.HAND_EL = 1903
M.stats = { placed = 0 }

-- pure: the hand's origin for the chosen element e (its x / y) -> where Pc33Draw draws the hand element (its
-- hx, hy are the hand element's own top-left: origin + the element's offset)
function M.handAt(e, he)
  if not (e and he) then return nil end
  return e.x + he.x, e.y + he.y
end

-- Pc33Draw's hook: returns hx, hy (the hand element's top-left) for the current area, or the round-33 values
function M.place(scr, slotAt, el, hx, hy)
  if M.OFF or not scr then return hx, hy end
  local he = el and el(M.HAND_EL)
  local P = require("src.colosseum.field.Pc33")
  local e
  if scr.area == "box" then e = slotAt and slotAt[scr.cur]
  elseif scr.area == "party" then e = el(scr.cur == 7 and P.EL.EXIT or P.EL.PARTY_ICONS[scr.cur]) end
  local x, y = M.handAt(e, he)
  if not x then return hx, hy end
  M.stats.placed = M.stats.placed + 1
  return x, y
end

return M
