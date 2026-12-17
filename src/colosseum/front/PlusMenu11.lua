-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MENUS IN THE GAME'S LOOK, round 11 (seen in a real + run: launcher -> COLOSSEUM+ slot -> the front end ->
-- CONTINUE -> the field). Called from single "-- front r11" lines:
--   * THE P*DA'S ENTRIES: the game's list (window 0x72) has four entries 56 units apart (Snag List / Strategy Memo /
--     e-mail / Cancel; 0x8004A47C), the box's text line under them. A + run adds JOURNAL (plus/PlusJournal) and the
--     online layer LINK (online/ColoOnline), each one slot further down: with both, Cancel sat ON the description
--     line. The rows now close up so the last one stays where the fifth slot is (RECONSTRUCTED: the game never shows
--     more than four entries; the span of five slots is the most the frame holds above its text line);
--   * THE P*DA'S DESCRIPTION LINE: a + / online entry's description longer than the line ran off the screen; it is
--     drawn narrower to fit the line (the game's own lines all fit).

local M = {}

M.SLOTS = 4            -- gaps of the span the rows may use (five slots: the four entries + one)
M.LINE_W = 556         -- the text line's width (640 - 2 x 42, the description's x)
M.MIN_SCALE = 0.6
M.stats = { fitted = 0, narrowed = 0, wraps = 0 }

-- pure: the rows' bases closed up so the span stays within M.SLOTS gaps of the first gap
function M.fitRows(out, lift)
  if type(out) ~= "table" or #out < 2 then return out end
  local first, second = out[1].base, out[2].base
  if not (first and second) then return out end
  local gap = second - first
  local n = #out
  if gap <= 0 or (n - 1) * gap <= M.SLOTS * gap then return out end
  local g2 = M.SLOTS * gap / (n - 1)
  for k, r in ipairs(out) do
    r.base = math.floor(first + g2 * (k - 1) + 0.5)
    r.y = r.base - (lift or 6)
  end
  M.stats.fitted = M.stats.fitted + 1
  return out
end

-- the P*DA's rows wrapped (outermost: after the journal's and the online layer's own wraps)
function M.ensurePda()
  local okP, PdaS = pcall(require, "src.colosseum.field.FieldPdaScreen")
  if not (okP and type(PdaS) == "table" and type(PdaS.rows) == "function") then return false end
  if PdaS.rows == M._fit then return true end
  local inner = PdaS.rows
  M._fit = function(W, flags, ...)
    local out = inner(W, flags, ...)
    pcall(M.fitRows, out, PdaS.LIFT)
    return out
  end
  PdaS.rows = M._fit
  M.stats.wraps = M.stats.wraps + 1
  return true
end

-- the description line: as the P*DA draws it, squeezed horizontally when it is wider than the line
function M.descText(ui, s, x, y, color)
  local k = M.descScale(ui, s, x)
  if k >= 1 then return ui:text(1, s, x, y, { color = color }) end
  local g = love.graphics
  g.push(); g.translate(x, y); g.scale(k, 1)
  ui:text(1, s, 0, 0, { color = color })
  g.pop()
end

-- the description's scale: 1, or narrower so it fits the line
function M.descScale(ui, s, x)
  if not (ui and s) then return 1 end
  local ok, w = pcall(ui.textWidth, ui, 1, s)
  if not ok or not w or w <= 0 then return 1 end
  local room = M.LINE_W - math.max(0, (x or 42) - 42)
  if w <= room then return 1 end
  M.stats.narrowed = M.stats.narrowed + 1
  return math.max(M.MIN_SCALE, room / w)
end

return M
