-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE HIGHLIGHT FOLLOWS THE POINTER in the launcher's pop-ups (user report: Heart of Orre's CONTINUE / NEW GAME /
-- CINEMATICS menu "just selects the highlighted option instead of what is being hovered over"): the pad's A picks the
-- highlighted row, so the row under the mouse or the pad's cursor has to become the highlighted one.
--
-- follow(ui, m) after a pop-up has laid out m.rects: the row under the pointer is taken when the pointer moves, and once
-- when the pop-up opens or shows another page. Arrows and the D-pad keep working: a pointer that rests changes nothing.
-- m.guard = a page that asks before something is lost: there only a real move of the pointer counts, so the safe answer
-- it opens on is not swapped for whatever happens to lie under the pointer.

local M = {}

function M.follow(ui, m, page)
  if not (ui._hoverEnabled and ui._mx and m.rects) then return end
  local x, y = ui._mx, ui._my
  local moved = m._ptX ~= nil and (math.abs(x - m._ptX) > 0.5 or math.abs(y - m._ptY) > 0.5)
  local fresh = m._ptPage ~= (page or "") and not m.guard
  m._ptX, m._ptY, m._ptPage = x, y, page or ""
  if not (moved or fresh) then return end
  local v = m.view
  if v and (x < v.x or y < v.y or x >= v.x + v.width or y >= v.y + v.height) then return end
  for i, r in ipairs(m.rects) do
    if x >= r.x and y >= r.y and x < r.x + r.width and y < r.y + r.height then m.sel = i; return i end
  end
end

return M
