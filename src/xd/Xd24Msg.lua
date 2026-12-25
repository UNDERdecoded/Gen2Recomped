-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 24 (XD-MENUS): THE MESSAGE RENDERER READ FROM start.dol (the talk box, the battle line) and
-- the KIND-2 shapes (picture parts that are code, not a texture) and KIND-3 backdrops of the window system.
--
-- Read (kit xd24m tools/fx.py; docs/xd/FORMATS.md "Round 24 (XD-MENUS)"):
--   * A talk (35.73 mode 1 -> 0x802A3258 -> 0x801172CC) opens the SYSTEM WINDOW of style 3 = window 0x52 (the
--     style table 0x801175A4: 0 0x52, 1 0x34, 2 0x33, 3 0x52, 4 0x53, 5 0x14, 6 0x2A, 7 0xB6, 9 0x29); the
--     battle line is window 0x53. Each has ONE element with the callback 0x80116BD4 (0x52: 53, 303, 535 x 121;
--     0x53: 53, 378, 535 x 64): the text's ORIGIN = (x, y + h - 4 - H) with H = the element's h (0x52) or the
--     WHOLE message's measured height (0x53, measured once when the window opens: 0x80107554), then the frame
--     0x80063D2C (= the kind-2 shape N 5) at the origin + (0, -2) (the s16 r13 - 0x7A9E) sized w x H (0x52: the
--     element's 535 x 121; 0x53: the measured text), in white x the window's alpha.
--   * THE FRAME (N 5, 0x80063D2C): a 9-slice from the parts 0xB3 (corner), 0xB2 (top / bottom), 0xB1 (sides),
--     0xB0 (middle) of texture 0x178B: x0 = x - cw / 2 - 15, x1 = x + w - cw / 2 + 15, y0 = y - ch / 2 - 10,
--     y1 = y + h - ch / 2 + 10 (cw, ch = the corner part's size; / 2 truncates); corners at (x0, y0) / (x1, y0) /
--     (x0, y1) / (x1, y1) mirrored x / y by the flip bits 1 / 2 (0x80115160); the edges between them; the middle.
--     N 4 (0x80063FBC) is the same with the window frame's parts 0x69 / 0x67 (corners), 0x66 / 0x65 (top /
--     bottom), 0x68 (sides), 0x64 (middle) and a horizontal margin of 10. N 1 (0x800656A4): a black quad at
--     alpha 0xC0 from (x - 10, y - 10) to (x + w + 10, y + h + 10) with a one-pixel white outline. N 2
--     (0x8010DE70): a quad in the part's variant (u, v, w) as R, G, B x the element's colour. N 0 (0x8010DBE4): a
--     triangle (x, y), (x + u, y + v), (x + w, y + h).
--   * THE TEXT (the slot renderer 0x801092B0, per frame): typing first - (frames gone by) x 1 characters, x 3
--     ([r13 - 0x7AD4]) while A / B (the window pad's held bits 0x30) is HELD; a press does not skip a page.
--     Control codes 0xFFFF + byte run the table 0x80404710 (8-byte rows: flags, handler): 0x00 NEW LINE (pen x
--     = the origin, pen y += (cell height + the slot's spacing +0x42) x scale = 22 + 11 = 33 for font 0, US;
--     0x80154E60), 0x02 END and 0x03 NEXT BOX wait for A / B (0x80154DDC / 0x80154B90; the slot's +0x44 bit 2
--     = automatic, no wait); 0x03 sets +0x46 (the ARROW) while it waits, and on the press starts the next page
--     at that point (the box is cleared) with sound 0x11 (0x80185154; not when automatic). Then drawing from the
--     page's start: a space advances (cell width / 2) x scale (11 in font 0), a glyph its width byte, a missing
--     glyph cell width + 2 (0x8010A144). NO wrap, NO clip: the disc's lines carry their own breaks.
--   * THE ARROW (+0x46): part 0xBA at (trunc(pen x + 2), trunc(pen y + 8) + trunc(4 cos(pi c / 25))), c = a frame
--     counter mod 50; a second marker (+0x47, part 0x3DF) at (pen x + 2, pen y + bob).
--   * TYPING VOICE: while characters were typed this frame the slot's voice (+0x03 = the window's 3rd argument =
--     the speaker character row's first byte >> 5 & 7, 0x80296D74) plays common_rel's typing row (0x804E88BC:
--     1 0x2C, 2 0x2D, 3 0x2E, 4 0x2F, 5 0x30; 0 none) and stops when typing stops (0x8018509C).
--   * THE MEASURE (0x80107554): the whole message walked as drawn; a 0x03 / 0x6D / 0x6E adds a cell width (the
--     arrow's room) and a 0x03 returns the pen to the origin (pages overlap): w = the widest pen x - 1,
--     h = the lowest pen y + cell height + 1 (one line 23, two 56, three 89).
--   * OPEN / CLOSE (0x80116DF8): 0x52 fades in by 0x24 (10 frames) and out by 0x17B (7); the others (0x53) 0x28
--     (2 frames) / 0x2C (5).
-- RECONSTRUCTED: the text fading with the window's alpha; the pad bits 0x10 / 0x20 = A / B.

local M = {}

M.ON = true
M.TALK = { win = 0x52, x = 53, y = 303, w = 535, h = 121 }
M.BATTLE = { win = 0x53, x = 53, y = 378, w = 535, h = 64 }
M.SHAPE_DY = -2          -- the s16 at r13 - 0x7A9E (0x80116C9C)
M.FONT = 0
M.CELL_H, M.CELL_W = 22, 22
M.LINE_GAP = 11          -- slot +0x42 for font 0 (0x80108264; 15 in the Japanese game, 6 for fonts 1 / 3)
M.LINE = M.CELL_H + M.LINE_GAP
M.ARROW_PART, M.MARK_PART = 0xBA, 0x3DF
M.ARROW_DX, M.ARROW_DY, M.ARROW_BOB, M.ARROW_PERIOD = 2, 8, 4, 50
M.CPF, M.CPF_FAST = 1, 3 -- characters a 60 Hz frame; [r13 - 0x7AD4] while A / B is held
M.PAGE_SOUND = 0x11
M.VOICES = { [1] = 0x2C, [2] = 0x2D, [3] = 0x2E, [4] = 0x2F, [5] = 0x30 }
M.OPEN = { [0x52] = 0x24, [0x53] = 0x28 }
M.CLOSE = { [0x52] = 0x17B, [0x53] = 0x2C }
M.stats = { talk = 0, battle = 0, arrows = 0, shapes = 0, backdrops = 0, frames = 0 }

local function trunc(v) if v >= 0 then return math.floor(v) end return -math.floor(-v) end
M.trunc = trunc
local function half(n) return trunc(n / 2) end -- srwi / add / srawi 1: a signed halving toward 0

-- ---- the 9-slice frames (kind-2 N 5 / N 4) ------------------------------------------------------------------
M.FRAMES = {
  [5] = { corner = { 0xB3, 0xB3 }, top = 0xB2, bottom = 0xB2, bottomFlip = 2, side = 0xB1, mid = 0xB0, mx = 15, my = 10, cornerFlips = { 0, 1, 2, 3 } },
  [4] = { corner = { 0x69, 0x67 }, top = 0x66, bottom = 0x65, bottomFlip = 0, side = 0x68, mid = 0x64, mx = 10, my = 10, cornerFlips = { 0, 1, 0, 1 } },
}

local function size(doc, id)
  local p = doc and doc.parts and doc.parts[id]
  if not p then return nil end
  return math.abs(p.w or 0), math.abs(p.h or 0)
end

-- (pure) the frame's pieces { part, x, y, w, h, flip } for the shape N (5 / 4) around x, y, w, h
function M.framePieces(doc, n, x, y, w, h)
  local F = M.FRAMES[n]
  if not F then return nil end
  local cw, ch = size(doc, F.corner[1])
  local bw, bh = size(doc, F.corner[2])
  local tw, th = size(doc, F.top)
  local _, bth = size(doc, F.bottom)
  local sw = size(doc, F.side)
  if not (cw and bw and tw and bth and sw) then return nil end
  local x0 = x - half(cw) - F.mx
  local x1 = x + w - half(cw) + F.mx
  local y0 = y - half(ch) - F.my
  local y1 = y + h - half(ch) + F.my
  local ew = x1 - x0 - cw
  local eh = y1 - y0 - ch
  local cf = F.cornerFlips
  return {
    { F.corner[1], x0, y0, cw, ch, cf[1] }, { F.corner[1], x1, y0, cw, ch, cf[2] },
    { F.corner[2], x0, y1, bw, bh, cf[3] }, { F.corner[2], x1, y1, bw, bh, cf[4] },
    { F.top, x0 + cw, y0, ew, th, 0 }, { F.bottom, x0 + cw, y1, ew, bth, F.bottomFlip },
    { F.side, x0, y0 + ch, sw, eh, 0 }, { F.side, x1, y0 + ch, sw, eh, 1 },
    { F.mid, x0 + cw, y0 + ch, ew, eh, 0 },
  }, { x0 = x0, y0 = y0, x1 = x1 + cw, y1 = y1 + bh }
end

-- (pure) the outer rectangle of the frame N around x, y, w, h
function M.frameRect(doc, n, x, y, w, h)
  local _, r = M.framePieces(doc, n, x, y, w, h)
  return r
end

-- ---- drawing the kind-2 shapes ----------------------------------------------------------------------------------
-- f = the field (cache), doc = Xd21Win.doc, (x, y, w, h) on 640 x 480, col {r, g, b, a} 0..255, ox, oy, s = the frame
function M.drawShape(f, doc, n, part, x, y, w, h, col, ox, oy, s)
  local W = require("src.xd.Xd21Win")
  local g = love.graphics
  col = col or { 255, 255, 255, 255 }
  if n == 5 or n == 4 then
    local pcs = M.framePieces(doc, n, x, y, w, h)
    if not pcs then return false end
    local a = { 255, 255, 255, col[4] }
    for _, q in ipairs(pcs) do
      if q[4] > 0 and q[5] > 0 then
        local fx, fy = q[6] % 2 == 1, math.floor(q[6] / 2) % 2 == 1
        W.drawPart(f, doc, q[1], q[2], q[3], fx and -q[4] or q[4], fy and -q[5] or q[5], a, ox, oy, s)
      end
    end
    M.stats.frames = M.stats.frames + 1
    return true
  elseif n == 1 then
    g.setColor(0, 0, 0, (0xC0 / 255) * (col[4] / 255))
    g.rectangle("fill", ox + (x - 10) * s, oy + (y - 10) * s, (w + 20) * s, (h + 20) * s)
    g.setColor(1, 1, 1, col[4] / 255)
    g.setLineWidth(math.max(1, s))
    g.rectangle("line", ox + (x - 10) * s, oy + (y - 10) * s, (w + 20) * s, (h + 20) * s)
    g.setLineWidth(1)
    return true
  elseif n == 2 then
    local p = doc.parts[part] or {}
    g.setColor((p.u or 0) / 255 * col[1] / 255, (p.v or 0) / 255 * col[2] / 255, (p.w or 0) / 255 * col[3] / 255, col[4] / 255)
    g.rectangle("fill", ox + x * s, oy + y * s, w * s, h * s)
    return true
  elseif n == 0 then
    local p = doc.parts[part] or {}
    g.setColor(col[1] / 255, col[2] / 255, col[3] / 255, col[4] / 255)
    g.polygon("fill", ox + x * s, oy + y * s, ox + (x + (p.u or 0)) * s, oy + (y + (p.v or 0)) * s, ox + (x + w) * s, oy + (y + h) * s)
    return true
  elseif n == 3 or n == 8 then -- xd20 (r25 menus): the lines, in the part's u / v / w as R, G, B x the element's colour, width 6 (one pixel)
    local p = doc.parts[part] or {}
    local pts = M.linePoints(n, x, y, w, h)
    local v = {}
    for i = 1, #pts, 2 do v[#v + 1] = ox + pts[i] * s; v[#v + 1] = oy + pts[i + 1] * s end
    g.setColor((p.u or 0) / 255 * col[1] / 255, (p.v or 0) / 255 * col[2] / 255, (p.w or 0) / 255 * col[3] / 255, col[4] / 255)
    g.setLineWidth(math.max(1, s))
    g.line(v)
    g.setLineWidth(1)
    return true
  end
  return false
end
-- (pure) xd20 (r25 menus): N 3 (0x8010E1CC, GX lines, 2 vertices) = (x, y) -> (x + w, y + h); N 8 (0x8010DFF0, a line
-- strip of 5) = the element's rectangle (x, y) (x + w, y) (x + w, y + h) (x, y + h) (x, y)
function M.linePoints(n, x, y, w, h)
  if n == 3 then return { x, y, x + w, y + h } end
  if n == 8 then return { x, y, x + w, y, x + w, y + h, x, y + h, x, y } end
  return nil
end
M.SHAPES = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [8] = true } -- xd20 (r25 menus): + N 3 / N 8

-- ---- the kind-3 backdrops (0x30 picture sets named by the part's file id) --------------------------------------
-- The part's variant holds the set's fsys file id; the import keeps the sets by name (xd_ui4), so the file ids of
-- the sets the drawn windows name are listed here (kit xd24m data/files.txt).
M.SET_NAMES = { [8710] = "uv_hanyou_bg_00", [8125] = "pda_add_func_00", [8276] = "pda_switch_00" }
function M.setPath(f, tex)
  local name = M.SET_NAMES[tex]
  if not (name and f and f.cache) then return nil end
  if f._xd24ui4 == nil then
    local okL, v = pcall(f.cache.loadLua, f.cache, "data/generated/xd_ui4.lua")
    f._xd24ui4 = okL and type(v) == "table" and v or false
  end
  for _, arch in pairs(f._xd24ui4 or {}) do if type(arch) == "table" and arch[name] then return arch[name] end end
  return nil
end
function M.backdrop(f, tex)
  f._xd24sets = f._xd24sets or {}
  local c = f._xd24sets
  if c[tex] ~= nil then return c[tex] or nil end
  c[tex] = false
  local path = M.setPath(f, tex)
  local s = path and f.cache:read(path)
  if s then
    local ok, D = pcall(require("src.xd.XdSwfDraw").new, s)
    if ok and D then D:play(1, nil, true); c[tex] = D end
  end
  return c[tex] or nil
end
function M.drawBackdrop(f, doc, part, x, y, w, h, col, ox, oy, s, dt)
  local p = doc and doc.parts[part]
  if not p then return false end
  local D = M.backdrop(f, p.tex)
  if not D then return false end
  if dt then pcall(D.update, D, dt) end
  love.graphics.setColor(1, 1, 1, (col and col[4] or 255) / 255)
  local ok = pcall(D.draw, D, ox + x * s, oy + y * s, s)
  if ok then M.stats.backdrops = M.stats.backdrops + 1 end
  return ok
end

-- ---- the text measure and layout (pure over a glyph-width function) ---------------------------------------------
-- widthOf(line) = the pen advance of a line (spaces at cell / 2). Pages: { lines... } (FieldEvents / MsgTable).
-- 0x80107554: w = widest pen x (+ a cell where a page waits) - 1, h = (lines of the tallest page - 1) x 33 + 23
function M.measure(widthOf, pages)
  local wmax, lmax = 0, 1
  for k, pg in ipairs(pages) do
    local n = #pg
    for i, l in ipairs(pg) do
      local wl = widthOf(l)
      if i == n and k < #pages then wl = wl + M.CELL_W end -- the page's 0x03 adds a cell (the arrow's room)
      if wl > wmax then wmax = wl end
    end
    if n > lmax then lmax = n end
  end
  return math.max(0, wmax - 1), (lmax - 1) * M.LINE + M.CELL_H + 1
end

-- (pure) the talk box's text origin and frame rectangle (0x80116BD4 for window 0x52, the element's numbers)
function M.talkGeometry(el)
  el = el or M.TALK
  local ox, oy = el.x, el.y + el.h - 4 - el.h
  return { ox = ox, oy = oy, fx = ox, fy = oy + M.SHAPE_DY, fw = el.w, fh = el.h }
end
-- (pure) the battle line's: the measured (w, h) of the whole message
function M.battleGeometry(w, h, el)
  el = el or M.BATTLE
  local ox, oy = el.x, el.y + el.h - 4 - h
  return { ox = ox, oy = oy, fx = ox, fy = oy + M.SHAPE_DY, fw = w, fh = h }
end

-- (pure) the arrow's spot for the pen (after the page's last character) and the frame counter
function M.arrowSpot(penX, penY, frame)
  local c = (frame or 0) % M.ARROW_PERIOD
  local bob = trunc(M.ARROW_BOB * math.cos(math.pi * c / (M.ARROW_PERIOD / 2)))
  return trunc(penX + M.ARROW_DX), trunc(penY + M.ARROW_DY) + bob
end

-- (pure) characters typed for `frames` game frames (held = A / B held)
function M.typed(frames, held) return math.max(1, frames) * (held and M.CPF_FAST or M.CPF) end

-- the typing voice's sound for the voice kind (0 / nil = none)
function M.voice(kind) return M.VOICES[kind or 0] end

-- ---- the disc font with the renderer's space rule ------------------------------------------------------------------
-- (a GameUi instance sharing Xd7Ui's fonts / images, without the XD gate: spaces advance cell / 2 as 0x8010A144)
function M.fontUi(ui)
  if not (ui and ui.g) then return nil end
  if ui._xd24g then return ui._xd24g end
  local G = require("src.colosseum.field.GameUi")
  local g0 = ui.g
  local gu = setmetatable({ field = { cache = ui.f and ui.f.cache }, doc = g0.doc, images = g0.images, quads = g0.quads, batches = {}, nb = 0,
    fonts = g0.fonts, stats = { images = 0, bytes = 0, batches = 0 } }, G)
  ui._xd24g = gu
  return gu
end
function M.widthFn(gu)
  return function(l) return gu:textWidth(M.FONT, l) end
end

local function codesOf(s) local n = 0; for _ in (s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end; return n end
M.codesOf = codesOf

-- draw the page's lines typed up to `left` bytes at the origin; returns the pen after the last drawn character
local function drawLines(gu, lines, left, ox, oy, s, alpha)
  local penX, penY = 0, 0
  for i, l in ipairs(lines) do
    local part = l
    if left and #l > left then part = l:sub(1, math.max(0, left)) end
    local n = codesOf(part)
    local ly = (i - 1) * M.LINE
    if n > 0 then gu:text(M.FONT, l, ox + 0, oy + ly * s, { scale = s, color = { 1, 1, 1, alpha or 1 }, max = n }) end
    penX, penY = gu:textWidth(M.FONT, part), ly
    if left then left = left - #l; if left <= 0 then break end end
  end
  return penX, penY
end

function M.frameCount() return math.floor(love.timer.getTime() * 60) end

-- THE TALK BOX (window 0x52): pages / page / shown from FieldEvents; ox, oy, s = the 640 x 480 frame
function M.drawTalk(ui, b, ox, oy, s, opts)
  opts = opts or {}
  local f = ui.f
  local W = require("src.xd.Xd21Win")
  local doc = f and W.doc(f.cache)
  local gu = M.fontUi(ui)
  if not (doc and gu and gu:font(M.FONT)) then return false end
  local el = M.TALK
  local ch = W.chain(doc, M.TALK.win)
  if ch and ch[1] and ch[1].e.w > 0 then el = { x = ch[1].e.x, y = ch[1].e.y, w = ch[1].e.w, h = ch[1].e.h } end
  local G = M.talkGeometry(el)
  local a = opts.alpha or 255
  if not M.drawShape(f, doc, 5, nil, G.fx, G.fy, G.fw, G.fh, { 255, 255, 255, a }, ox, oy, s) then return false end
  local lines = b.pages[b.page] or {}
  local px, py = drawLines(gu, lines, math.floor(b.shown or 0), ox + G.ox * s, oy + G.oy * s, s, a / 255)
  if opts.arrow then
    local ax, ay = M.arrowSpot(G.ox + px, G.oy + py, opts.frame or M.frameCount())
    local pw, ph = size(doc, M.ARROW_PART)
    if pw then
      W.drawPart(f, doc, M.ARROW_PART, ax, ay, pw, ph, { 255, 255, 255, a }, ox, oy, s)
      M.stats.arrows = M.stats.arrows + 1
      M.stats.arrowAt = { ax, ay }
    end
  end
  M.stats.talk = M.stats.talk + 1
  M.stats.talkGeom = G
  return true
end

-- ---- the field's events (FieldEvents' box): draw, typing, paging -------------------------------------------------
M.NO_SKIP = true    -- a press while a page types does nothing (0x801092B0: the press only answers a 0x02 / 0x03 wait)
M.HOLD_FAST = true  -- 3 characters a frame while A / B is held
M.FADE_IN = 10      -- window 0x52's open 0x24 (colour to opaque in 10 frames)
M.HOLD_KEYS = { "z", "return", "space", "kpenter", "x", "escape", "backspace" }
function M.held()
  local okK, down = pcall(love.keyboard.isDown, unpack(M.HOLD_KEYS))
  if okK and down then return true end
  local okJ, sticks = pcall(love.joystick.getJoysticks)
  for _, j in ipairs(okJ and sticks or {}) do
    local okG, d = pcall(j.isGamepadDown, j, "a", "b")
    if okG and d then return true end
  end
  return false
end
-- (pure) the window's alpha `frames` frames after it opened (0x24: 0 -> 255 in 10, truncated)
function M.fadeIn(frames)
  if frames >= M.FADE_IN then return 255 end
  return trunc(255 * math.max(0, frames) / M.FADE_IN)
end
-- xd20 (r25 menus): window 0x52's close 0x17B = 7 frames from opaque to gone (the box's last page, no arrow)
M.FADE_OUT = 7
function M.fadeOut(frames)
  if frames >= M.FADE_OUT then return 0 end
  return trunc(255 * (M.FADE_OUT - math.max(0, frames)) / M.FADE_OUT)
end
-- xd20 (r25 menus): B answers a talk page as A does (0x801092B0: the pressed bits 0x30 = A | B answer the 0x02 / 0x03 waits)
M.B_AS_A = true
M.B_KEYS = { escape = true, backspace = true, x = true }
function M.drawEvents(ui, ev)
  local b = ev.box
  if not b then return false end
  ev._xd24out = nil -- xd20 (r25 menus): a box is up: no fading one under it
  local now = M.frameCount()
  if b._xd24t0 == nil then b._xd24t0 = (ev._xd24shown and ev._xd24shown >= now - 2) and (now - M.FADE_IN) or now end
  ev._xd24shown = now
  local pageDone = ev:boxDone()
  local arrow = pageDone and b.page < #b.pages and not ev.choiceBox
  return M.drawTalk(ui, b, 0, 0, 1, { alpha = M.fadeIn(now - b._xd24t0), arrow = arrow, frame = now })
end
-- xd20 (r28 menus, cache v25): THE TYPING VOICE. The talk's window gets the speaker character row's (byte 0 >> 5) & 7
-- (the import's rec.field.npcs[i].voice); common_rel's rows (xd_r24.lua typing = { { key, sound } }, 0x804E88BC) map
-- it to a sound; while characters were typed this frame it starts (0x80185154, once: not restarted while it plays) and
-- it stops when typing stops (0x8018509C).
M.VOICE_ON = true
M.VOICE_HOLD = 0.1 -- xdaud1: seconds without a typed character before the typing voice stops (6 game frames)
function M.voiceTable(f)
  if not (f and f.cache) then return nil end
  if f._xd28typing == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/xd_r24.lua")
    local t = false
    if ok and type(d) == "table" and type(d.typing) == "table" then t = {}; for _, r in ipairs(d.typing) do local k, v = r.key or r[1], r.sound or r[2]; if k then t[k] = v end end end -- rows { key =, sound = }
    f._xd28typing = t
  end
  return f._xd28typing or nil
end
-- (pure) the sound of a voice kind through the table (rows key -> sound; 0 = none), else the five known ids
function M.voiceSound(kind, tbl)
  if not kind or kind == 0 then return nil end
  local s = tbl and tbl[kind]
  if s ~= nil then return s ~= 0 and s or nil end
  return M.VOICES[kind]
end
function M.speakerVoice(field)
  local sc = field and field.scripts
  local n = sc and sc.talkNpc
  local src = n and n.source
  return src and src.voice or nil
end
function M.voiceTick(ev, field, typed)
  local A = require("src.xd.Xd19Audio")
  local t = (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock() -- xdaud1
  if typed then
    ev._xd28idle = nil -- xdaud1
    local snd = M.voiceSound(M.speakerVoice(field), M.voiceTable(field))
    if snd and ev._xd28voice ~= snd then
      if ev._xd28voice then A.stop(ev._xd28voice) end
      ev._xd28voice = snd
      A.play(field.cache, snd)
      M.stats.voices = (M.stats.voices or 0) + 1
      M.stats.lastVoice = snd
    end
  elseif ev._xd28voice then
    -- xdaud1: "typing stopped" = no character for VOICE_HOLD seconds, not one frame without one (above 60 Hz, or a
    -- frame with a short dt, typed nothing and the voice restarted every few frames: a stutter)
    ev._xd28idle = ev._xd28idle or t
    if t - ev._xd28idle >= (M.VOICE_HOLD or 0) then A.stop(ev._xd28voice); ev._xd28voice = nil; ev._xd28idle = nil end
  end
end
function M.installEvents(ev, field)
  if not ev or ev._xd24 then return end
  ev._xd24 = true
  pcall(function() require("src.xd.Xd35Choice").install(ev, field) end) -- xd35: every field YES / NO in XD's window 0x35
  local oUpd, oAdv = ev.updateBox, ev.advance
  ev.updateBox = function(e, dt)
    local b = e.box
    local before = b and b.shown or 0
    local r
    if M.ON and M.HOLD_FAST and e.box and M.held() then r = oUpd(e, (dt or 0) * M.CPF_FAST) else r = oUpd(e, dt) end
    if M.ON and M.VOICE_ON then pcall(M.voiceTick, e, field, b ~= nil and e.box == b and (b.shown or 0) > before) end -- xd20 (r28 menus): the typing voice
    return r
  end
  ev.advance = function(e, ...)
    local b = e.box
    if M.ON and b then
      if M.NO_SKIP and not e:boxDone() then return true end
      if b.page < #b.pages then pcall(function() require("src.xd.Xd20Menu").play(field, M.PAGE_SOUND) end); M.stats.pageSounds = (M.stats.pageSounds or 0) + 1 end
    end
    return oAdv(e, ...)
  end
  -- xd20 (r25 menus): B as A on a talk page (not under a YES / NO or a map: those keep their own B)
  local oKey, oPad = ev.keypressed, ev.gamepadpressed
  ev.keypressed = function(e, key, ...)
    if M.ON and M.B_AS_A and e.box and not e.choiceBox and not e.map and M.B_KEYS[key] then e:pressA(); return true end
    return oKey(e, key, ...)
  end
  ev.gamepadpressed = function(e, btn, ...)
    if M.ON and M.B_AS_A and e.box and not e.choiceBox and not e.map and btn == "b" then e:pressA(); return true end
    return oPad(e, btn, ...)
  end
  -- xd20 (r25 menus): the closed box fades out (0x17B, 7 frames) unless another opens or a YES / NO keeps its page up
  local oClose, oDraw = ev.closeBox, ev.draw
  ev.closeBox = function(e, ...)
    local b = e.box
    local r = oClose(e, ...)
    if M.ON and b and b.pages then e._xd24out = { b = b, t0 = M.frameCount() } end
    return r
  end
  ev.draw = function(e, L, ...)
    local r = oDraw(e, L, ...)
    local o = e._xd24out
    if o and (e.box or e.choiceBox or not M.ON) then e._xd24out = nil; o = nil end
    if o then
      local fr = M.frameCount() - o.t0
      if fr >= M.FADE_OUT then e._xd24out = nil else
        local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
        if okU and ui and ui.g then
          ui.g:begin(L)
          pcall(M.drawTalk, ui, o.b, 0, 0, 1, { alpha = M.fadeOut(fr), arrow = false })
          ui.g:finish()
          M.stats.fadeOuts = (M.stats.fadeOuts or 0) + 1
        end
      end
    end
    return r
  end
end

-- THE BATTLE LINE (window 0x53): the whole message's measure sizes the frame; `n` = bytes typed (nil = all)
M.MAX_W = 535 -- the element's width: a line wider than it is wrapped (the disc's lines never are)
function M.layoutBattle(widthOf, text)
  text = text or ""
  local pages = {}
  if text:find(string.char(1), 1, true) then
    for _, pg in ipairs(require("src.colosseum.MsgTable").pages(text, {})) do pages[#pages + 1] = pg end
  else
    local SEP = string.char(0)
    for para in (text:gsub("\n\n+", SEP) .. SEP):gmatch("(.-)%z") do
      local lines = {}
      for ln in (para .. "\n"):gmatch("(.-)\n") do
        if widthOf(ln) <= M.MAX_W then lines[#lines + 1] = ln else
          local cur = ""
          for word in ln:gmatch("%S+") do
            local t = cur == "" and word or (cur .. " " .. word)
            if widthOf(t) > M.MAX_W and cur ~= "" then lines[#lines + 1] = cur; cur = word else cur = t end
          end
          lines[#lines + 1] = cur
        end
      end
      pages[#pages + 1] = lines
    end
  end
  if #pages == 0 then pages[1] = { "" } end
  return pages
end
function M.drawBattle(ui, text, n, ox, oy, s, opts)
  opts = opts or {}
  local f = ui.f
  local W = require("src.xd.Xd21Win")
  local doc = f and W.doc(f.cache)
  local gu = M.fontUi(ui)
  if not (doc and gu and gu:font(M.FONT)) then return false end
  local widthOf = M.widthFn(gu)
  local key = tostring(text)
  local pages
  if M._last and M._last.key == key then pages = M._last.pages else
    pages = M.layoutBattle(widthOf, text); M._last = { key = key, pages = pages }
  end
  local tw, th = M.measure(widthOf, pages)
  local el = M.BATTLE
  local ch = W.chain(doc, M.BATTLE.win)
  if ch and ch[1] and ch[1].e.w > 0 then el = { x = ch[1].e.x, y = ch[1].e.y, w = ch[1].e.w, h = ch[1].e.h } end
  local G = M.battleGeometry(tw, th, el)
  local a = opts.alpha or 255
  if not M.drawShape(f, doc, 5, nil, G.fx, G.fy, G.fw, G.fh, { 255, 255, 255, a }, ox, oy, s) then return false end
  -- the page being typed: pages before it are done (n counts the bytes of all pages' lines)
  local k, left = 1, n
  if n then
    for i, pg in ipairs(pages) do
      local len = 0
      for _, l in ipairs(pg) do len = len + #l end
      if left <= len or i == #pages then k = i; break end
      left = left - len
    end
  else k = #pages end
  local px, py = drawLines(gu, pages[k] or {}, left, ox + G.ox * s, oy + G.oy * s, s, a / 255)
  if opts.arrow then -- xd41m: a page that waits for A shows window 0x52's arrow after its last character (Dolphin k1 HURRY)
    local ax, ay = M.arrowSpot(G.ox + px, G.oy + py, opts.frame or M.frameCount())
    local pw, ph = size(doc, M.ARROW_PART)
    if pw then W.drawPart(f, doc, M.ARROW_PART, ax, ay, pw, ph, { 255, 255, 255, a }, ox, oy, s); M.stats.arrows = M.stats.arrows + 1 end
  end
  M.stats.battle = M.stats.battle + 1
  M.stats.battleGeom = G
  M.stats.battleMeasure = { tw, th }
  return true, G
end

return M
