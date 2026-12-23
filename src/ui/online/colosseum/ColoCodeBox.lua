-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE CODE WINDOW UNDER COLOSSEUM'S / XD'S LINK WINDOWS (onlinecode1).
--
-- User report 2026-12-22: "the code for joining that appears on the bottom of
-- the screen is partially cut off". LINK (a hosted world) drew its WORLD CODE
-- window under a list that, as host, is 13 rows tall: the window started
-- below the 640 x 480 space's bottom edge (a 16:9 window showed its top half,
-- 4:3 / landscape phones only the title), and the code, one line at full
-- size, ran past the right edge too (33 symbols with a public + LAN address).
--
-- This module lays those windows out so the code is always whole:
--   * bounds(ctx): the visible part of the 640 x 480 space, inside the
--     device's safe area (notch, rounded corners, home bar) and a margin;
--   * a code is kept on one line while it fits at >= 0.8 size, else broken
--     at its dash groups over 2 (or 3) balanced lines, then shrunk to fit;
--   * listRows(): how many list rows fit above the code window (the list
--     scrolls with its ^ / v marks; the selected row is always shown).
-- Every number is in the 640 x 480 space ColoUi draws in.

local U = require("src.ui.online.colosseum.ColoUi")

local B = {}

B.MARGIN = 8
B.PAD_X = 22
B.TITLE_SCALE = 0.8
B.MIN_SCALE = 0.55

-- the visible 640-space rectangle, inside the safe area, less a margin
function B.bounds(ctx, margin)
  margin = margin or B.MARGIN
  local x0, y0, x1, y1 = U.space(ctx)
  local okS, sx, sy, sw, sh = false, nil, nil, nil, nil
  if love and love.window and love.window.getSafeArea then okS, sx, sy, sw, sh = pcall(love.window.getSafeArea) end
  if okS and sw and sh and sw > 0 and sh > 0 then
    local ax, ay = U.toSpace(ctx, sx, sy)
    local bx, by = U.toSpace(ctx, sx + sw, sy + sh)
    x0, y0 = math.max(x0, ax), math.max(y0, ay)
    x1, y1 = math.min(x1, bx), math.min(y1, by)
  end
  return x0 + margin, y0 + margin, x1 - margin, y1 - margin
end

-- the code's groups ("3PE6-AUJR-..." -> { "3PE6", "AUJR", ... })
local function groups(code)
  local out = {}
  for g in tostring(code or ""):gmatch("[^%s%-]+") do out[#out + 1] = g end
  if #out == 0 then out[1] = tostring(code or "") end
  return out
end

-- lines (strings) and the scale that fit `code` in `w`
function B.fit(ctx, code, w)
  code = tostring(code or "")
  local width = U.textWidth(ctx, code, 1)
  if width <= w then return { code }, 1 end
  if width * 0.8 <= w then return { code }, w / width end
  local gs = groups(code)
  for n = 2, 3 do
    if #gs >= n then
      local per = math.ceil(#gs / n)
      local lines, widest = {}, 0
      for i = 1, #gs, per do
        local l = table.concat(gs, "-", i, math.min(#gs, i + per - 1)) .. (i + per <= #gs and "-" or "")
        lines[#lines + 1] = l
        widest = math.max(widest, U.textWidth(ctx, l, 1))
      end
      if widest * 0.8 <= w or n == 3 or #gs < 3 then
        return lines, math.max(B.MIN_SCALE, math.min(1, w / widest))
      end
    end
  end
  return { code }, math.max(B.MIN_SCALE, w / width)
end

-- the title, wrapped over at most 2 lines
function B.titleLines(ctx, title, w)
  local lines = U.wrap(ctx, title, w - 2 * B.PAD_X, B.TITLE_SCALE)
  -- "WORLD CODE (A on CODE copies it)" too wide: the name, then the hint, not a one-word orphan
  local head, hint = tostring(title):match("^(.-)%s+(%(.+%))$")
  if #lines > 1 and head then lines = { head, U.fit(ctx, hint, w - 2 * B.PAD_X, B.TITLE_SCALE) } end
  if #lines > 2 then lines = { lines[1], U.fit(ctx, table.concat(lines, " ", 2), w - 2 * B.PAD_X, B.TITLE_SCALE) } end
  return lines
end

-- the window's height for `code` in a window `w` wide (title + code lines)
function B.height(ctx, code, w, title)
  local lines, scale = B.fit(ctx, code, w - 2 * B.PAD_X)
  local th = title and (#B.titleLines(ctx, title, w) * (U.lineHeight(ctx, B.TITLE_SCALE) + 2) + 4) or 0
  return 12 + th + #lines * (U.lineHeight(ctx, scale) + 2) + 10
end

-- draws the window at (x, y); returns its height
function B.draw(ctx, x, y, w, code, title, t, color)
  local h = B.height(ctx, code, w, title)
  U.window(ctx, x, y, w, h, t)
  local yy = y + 12
  if title then
    for _, l in ipairs(B.titleLines(ctx, title, w)) do
      U.text(ctx, l, x + B.PAD_X, yy, U.DIM, { scale = B.TITLE_SCALE })
      yy = yy + U.lineHeight(ctx, B.TITLE_SCALE) + 2
    end
    yy = yy + 4
  end
  local lines, scale = B.fit(ctx, code, w - 2 * B.PAD_X)
  local lh = U.lineHeight(ctx, scale) + 2
  for i, l in ipairs(lines) do
    U.text(ctx, l, x + B.PAD_X, yy + (i - 1) * lh, color or U.GREEN, { scale = scale })
  end
  return h
end

-- ColoUi.list's row pitch and header (kept in step with U.list)
function B.listMetrics(ctx, titled)
  local lh = math.max(26, U.lineHeight(ctx) + 8)
  return lh, (titled ~= false) and (lh + 6) or 8
end

-- how many of `n` rows a titled list fits in `avail` height (at least `min`)
function B.listRows(ctx, avail, n, min)
  local lh, top = B.listMetrics(ctx, true)
  local rows = math.floor((avail - top - 14) / lh)
  return math.max(math.min(min or 3, n), math.min(n, rows))
end

-- a note line under everything: wrapped (never cut with ".."), at most 2 lines;
-- returns the lines and the height they take
function B.noteLines(ctx, text, w, scale)
  scale = scale or 1
  local lines = U.wrap(ctx, text, w, scale)
  if #lines > 2 then lines = { lines[1], U.fit(ctx, table.concat(lines, " ", 2), w, scale) } end
  return lines, #lines * (U.lineHeight(ctx, scale) + 2)
end

return B
