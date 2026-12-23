-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 22 (XD-MENUS): THE BATTLE MESSAGE BOX (user report: "the move text escapes the box").
--
-- What was wrong (XdBattleHud, rounds 8-12): the box's width was measured with LOVE's font at 18 px but the
-- words were drawn with the disc font at another size (XdBattleHud.withDiscFont), the lines were 1.15 x the
-- font apart in a box of a fixed 85 px, and nothing clipped: a long line ran past the right rim, a third line
-- under the bottom.
--
-- Now one measure for both: the disc font (start.dol's bitmap font 0, Xd7Ui) at one scale for the widths, the
-- wrap and the drawing. MEASURED on the game's frame (kit xd11 dolphin/shots/s7_p002: "METAGROSS used" /
-- "SLUDGE BOMB!"; Dolphin's 960 x 720 holds the 640 x 480 frame at x 30 + 1.40625 x, y 1.5 y): the box at
-- the lower left, x 23, y 366, 83 tall, as wide as its longest line + the rims (29 at the left, 29 at the
-- right); two lines a page, 32 apart, the first line's top at y 382; the text scale = the frame's 191 px for
-- "METAGROSS used" over the disc font's own width of that line (B.calibrate) - the game's 2-line page.
-- RECONSTRUCTED (the battle's message renderer in start.dol is not read this round): the 2-line page and its
-- order (a page shows while it is typed; the next page starts on the next line once a page is full), the box
-- growing to the widest line of the whole message (never resized between pages), the maximum width (the frame:
-- 23 .. 617). Nothing is drawn outside the box's inside (a scissor).

local B = {}
B.BOX = { x = 23, y = 366, h = 83, minW = 150, maxW = 594 }
B.PAD = { left = 29, right = 29, top = 16 }
B.LINE, B.LINES = 32, 2
B.REF = { text = "METAGROSS used", w = 191 } -- the game's frame (s7_p002), 640 x 480 units
B.FONT = 0
B.SCALE = nil -- set by B.calibrate (the disc font's widths)
B.stats = { pages = 0, clipped = 0, wraps = 0 }

function B.calibrate(ui)
  if B.SCALE then return B.SCALE end
  local w = ui and ui.g and ui.g:textWidth(B.FONT, B.REF.text) or 0
  B.SCALE = w > 0 and (B.REF.w / w) or 0.85
  return B.SCALE
end

-- (pure over a width function) the message's pages: lines wrapped at maxW (text units), 2 a page;
-- explicit "\n" breaks a line, an empty line ("\n\n") ends a page early
function B.layout(widthOf, text, maxW, perPage)
  perPage = perPage or B.LINES
  local lines = {}
  local function wrap(para)
    local cur = ""
    for word in para:gmatch("%S+") do
      local t = cur == "" and word or (cur .. " " .. word)
      if widthOf(t) > maxW and cur ~= "" then lines[#lines + 1] = cur; cur = word; B.stats.wraps = B.stats.wraps + 1 else cur = t end
    end
    lines[#lines + 1] = cur
  end
  local pages, page = {}, {}
  for para in ((text or "") .. "\n"):gmatch("(.-)\n") do
    if para == "" and #lines > 0 then
      for _, l in ipairs(lines) do page[#page + 1] = l; if #page == perPage then pages[#pages + 1] = page; page = {} end end
      lines = {}
      if #page > 0 then pages[#pages + 1] = page; page = {} end
    elseif para ~= "" then wrap(para) end
  end
  for _, l in ipairs(lines) do page[#page + 1] = l; if #page == perPage then pages[#pages + 1] = page; page = {} end end
  if #page > 0 then pages[#pages + 1] = page end
  if #pages == 0 then pages[1] = { "" } end
  return pages
end

-- (pure) which page shows and how many of its characters, for `n` characters typed (nil = all)
function B.visible(pages, n)
  local total = 0
  for k, p in ipairs(pages) do
    local len = 0
    for _, l in ipairs(p) do len = len + #l end
    if n == nil or n >= total + len then
      if k == #pages then return k, nil end
    else
      return k, n - total
    end
    total = total + len
  end
  return #pages, nil
end

-- (pure) the box's width for the pages (640 x 480 units)
function B.width(widthOf, pages)
  local wmax = 0
  for _, p in ipairs(pages) do for _, l in ipairs(p) do wmax = math.max(wmax, widthOf(l)) end end
  return math.max(B.BOX.minW, math.min(B.BOX.maxW, wmax + B.PAD.left + B.PAD.right))
end

-- draw the box + the typed text; ox, oy, s = the 640 x 480 frame's origin / scale; n = characters typed (nil = all)
function B.draw(ui, text, n, ox, oy, s, opts)
  opts = opts or {}
  do local X = require("src.xd.Xd24Msg"); if X.ON then local ok, drawn = pcall(X.drawBattle, ui, text, n, ox, oy, s, opts); if ok and drawn then return end end end -- xd20 (r24 menus): window 0x53 as start.dol draws it (the whole message's measure, the N 5 frame; Xd24Msg)
  local g = love.graphics
  local sc = B.calibrate(ui)
  local function widthOf(t) return ui.g:textWidth(B.FONT, t) * sc end
  local maxText = B.BOX.maxW - B.PAD.left - B.PAD.right
  local key = tostring(text)
  local cache = B._last
  local pages
  if cache and cache.key == key then pages = cache.pages else pages = B.layout(widthOf, text, maxText); B._last = { key = key, pages = pages }; B.stats.pages = B.stats.pages + #pages end
  local bw = B.width(widthOf, pages)
  local X, Y, H = B.BOX.x, B.BOX.y, B.BOX.h
  local bx, by = ox + X * s, oy + Y * s
  -- the game's rim (grey) and body (dark), as the frame
  g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", bx, by, bw * s, H * s, 10 * s, 10 * s)
  g.setColor(0.07, 0.07, 0.07, 0.95); g.rectangle("fill", bx + 6 * s, by + 6 * s, (bw - 12) * s, (H - 12) * s, 8 * s, 8 * s)
  local k, upto = B.visible(pages, n)
  local page = pages[k] or {}
  g.setScissor(math.floor(bx + 6 * s), math.floor(by + 6 * s), math.ceil((bw - 12) * s), math.ceil((H - 12) * s))
  local left = upto
  for i, l in ipairs(page) do
    local t = l
    if left then
      if left <= 0 then break end
      if #l > left then
        t = l:sub(1, left)
        local okU, U8 = pcall(require, "utf8")
        if okU and U8 then local cut = U8.offset(l, left + 1); if cut then t = l:sub(1, cut - 1) end end
      end
      left = left - #l
    end
    ui.g:text(B.FONT, t, ox + (X + B.PAD.left) * s, oy + (Y + B.PAD.top + (i - 1) * B.LINE) * s, { scale = sc * s, color = { 1, 1, 1, 1 } })
  end
  g.setScissor()
  g.setColor(1, 1, 1, 1)
  return bw, #pages, k
end

return B
