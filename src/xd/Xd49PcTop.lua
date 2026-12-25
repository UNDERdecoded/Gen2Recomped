-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 49 (XD-MENUS, -- xd49m): THE PC's TOP PAGE - "PC -PERSONAL COMPUTER-", full screen (Dolphin kit xd/menus48
-- frames/g48pcm 160 .. 241, Gateon's PC). The port drew a field menu + a talk box over the room. The game: a pink plate over
-- the whole screen; at the top a dark window with circuits and the pink "PC" between two ringed rails; "-PERSONAL COMPUTER-"
-- embossed under it; a large dark panel with radiating circuits; in it the question capsule "ACCESS WHICH SYSTEM?" (15280) and
-- THREE rows - POKeMON STORAGE / ITEM STORAGE / EXIT (15281 / 15282 / 15284; no SAVE) - on rails, the chosen row filled dark
-- red with the red dot on its grey cap. It fades in from black after the field fades out.
-- The art is pcbox_menu's (the player's disc, cache): uv_psc_top_00 (the plate pieces: the banner 2,2 288x24; the ringed rail +
-- the window's rounded end 2,28 166x82; the panel's corner 170,28 / 170,74 36x36; the side rails 208,28 / 208,72 79x42),
-- uv_psc_top_01 (the circuits; its lower strip 0,283 180x47 = the window's grid), uv_psc_top_03 ("PC" 41,33 40x27).
-- RECONSTRUCTED (the page's window lives in the pcbox REL, not read): every place / size / colour measured on f241 (640 x 480),
-- the capsules and rails drawn as shapes in the measured colours, the fade lengths by eye.

local M = {}
M.ON = true
M.PINK = { 132 / 255, 74 / 255, 82 / 255, 1 }
M.RAIL = { 173 / 255, 66 / 255, 90 / 255, 1 }
M.EDGE = { 160 / 255, 64 / 255, 86 / 255, 1 }
M.GREY = { 49 / 255, 49 / 255, 49 / 255, 1 }
M.SEL = { 90 / 255, 0, 41 / 255, 1 }
M.TEXTS = { 15281, 15282, 15284 } -- POKeMON STORAGE / ITEM STORAGE / EXIT
M.MAP = { 1, 2, 4 }                 -- the page's rows -> Xd20MenuPc's top choices
M.WIN = { x = 128, y = 40, w = 384, h = 82, bevel = 12 }        -- the top window (outer)
M.PANEL = { x = 66, y = 146, w = 508, h = 302, bevel = 13 }     -- the big panel (outer)
M.Q = { x = 118, y = 188, w = 404, h = 38, text = { 153, 199 } } -- the question capsule
M.ROW = { x = 149, y = 255, w = 342, h = 39, pitch = 48, inner = { 179, 6, 293, 28 }, text = 200, dot = { 165, 19, 16 } }
M.RAILX = { 103, 529 }
M.FADE = 0.45
M.CIRC_A, M.TEXT_K = 0.7, 1.08 -- the panel's circuits dimmer, the words a size up (f241, by eye)
-- xd53m: Dolphin g53item (kit xd/menus51, f540 ITEM STORAGE / f1660 the top page) draws the question and the rows in a bold,
-- compact font (font 1 like OPTIONS' labels; the cached texts carry no code 7 - the window's own font, RECONSTRUCTED: not read);
-- the port drew font 0 x 1.08 (thin, wide spaces, ~5 px low). nil FONT53 = the old draw.
M.FONT53, M.K53, M.DY53, M.QDY53 = 1, 1.0, 0, 0 -- (run i53b: rows / question at Dolphin's x / y within ~1 px)
M.ROW.dot[3] = 22 -- xd53m: the red cursor dot ~20 px in Dolphin f540, the port's ~14 at 16 (centre kept: dot = centre x, y, size)
M.stats = { drawn = 0 }

local pieces = {
  banner = { "uv_psc_top_00", 2, 2, 288, 24 }, ring = { "uv_psc_top_00", 2, 28, 166, 82 },
  cornerT = { "uv_psc_top_00", 170, 28, 36, 36 }, cornerB = { "uv_psc_top_00", 170, 74, 36, 36 },
  railT = { "uv_psc_top_00", 208, 28, 79, 42 }, railB = { "uv_psc_top_00", 208, 72, 79, 42 },
  pc = { "uv_psc_top_03", 41, 33, 40, 27 }, item = { "uv_psc_top_03", 74, 1, 167, 30 }, glow = { "uv_psc_top_00", 2, 112, 72, 12 }, grid = { "uv_psc_top_01", 0, 283, 180, 47 }, circ = { "uv_psc_top_01", 0, 0, 342, 280 },
}

local function pic(ui, name)
  local ok, p = pcall(require("src.xd.Xd20MenuPc").pic, ui, "pcbox_menu", name)
  return ok and p or nil
end

-- (pure) the page's row -> the top choice, and back
function M.choice(row) return M.MAP[row] end
function M.rowOf(sel) for i, v in ipairs(M.MAP) do if v == sel then return i end end return 1 end

-- (pure) the rows' outer rects
-- n rows: the block moves up 22 a row past three, the question 10 (Dolphin g49s2 / g49item f600: ITEM STORAGE's four rows)
function M.rowY0(n) return M.ROW.y - 22 * ((n or 3) - 3) end
function M.qY(n) return M.Q.y - 10 * ((n or 3) - 3) end
function M.rowRect(i, n) local R = M.ROW; return R.x, M.rowY0(n) + (i - 1) * R.pitch, R.w, R.h end
-- ITEM STORAGE (Dolphin kit xd/menus49 g49item): the same page with "Item Storage" (uv_psc_top_03 74,1 167x30) for "PC", the
-- question 15286 and the four rows 15287 .. 15290 (Withdraw / Deposit / Toss Items / Cancel)
M.MODES = { top = { q = 15280, texts = M.TEXTS, title = "pc", at = { 300, 66 } },
  items = { q = 15286, texts = { 15287, 15288, 15289, 15290 }, title = "item", at = { 236, 64 } } }

function M.draw(ui, f, u, ox, oy, s)
  if not M.ON then return false end
  local g = love.graphics
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  local cache = {}
  local pa = 1
  local function piece(k, x, y, sx, sy, w, h)
    local d = pieces[k]
    local p = cache[d[1]] or pic(ui, d[1]); cache[d[1]] = p
    if not p then return false end
    local q = g.newQuad(d[2], d[3], d[4], d[5], p.w, p.h)
    g.setColor(1, 1, 1, pa)
    local kx, ky = (w or d[4]) / d[4] * (sx or 1), (h or d[5]) / d[5] * (sy or 1)
    g.draw(p.img, q, X(x), Y(y), 0, kx * s, ky * s)
    return true
  end
  if not pic(ui, "uv_psc_top_00") then return false end
  local sw, sh = g.getDimensions()
  g.setColor(M.PINK); g.rectangle("fill", 0, 0, sw, sh)
  -- the side rails (left; the right mirrored)
  piece("railT", 0, 190); piece("railB", 0, 340)
  piece("railT", 640, 190, -1); piece("railB", 640, 340, -1)
  -- the top window: dark + the grid, the ringed rails with its rounded ends, its straight bevels
  local W = M.WIN
  g.setColor(0, 0, 0, 1); g.rectangle("fill", X(W.x + 8), Y(W.y + W.bevel), (W.w - 16) * s, (W.h - 2 * W.bevel) * s)
  g.setScissor(X(W.x + W.bevel), Y(W.y + W.bevel), (W.w - 2 * W.bevel) * s, (W.h - 2 * W.bevel) * s)
  for k = 0, 2 do piece("grid", W.x + W.bevel + k * 180, W.y + W.bevel - 2) end
  g.setScissor()
  piece("ring", -3, W.y - 2)
  piece("ring", 643, W.y - 2, -1)
  do -- the straight top / bottom bevels between the ends: the ring piece's last column, stretched
    local p = pic(ui, "uv_psc_top_00")
    local q = g.newQuad(167, 28, 1, 82, p.w, p.h)
    g.setColor(1, 1, 1, 1)
    g.draw(p.img, q, X(163), Y(W.y - 2), 0, (640 - 2 * 163) * s, s)
  end
  local mode = M.MODES[u.phase == "items" and "items" or "top"]
  local nrows = #mode.texts
  piece(mode.title, mode.at[1], mode.at[2])
  piece("banner", 176, 118)
  -- the panel: dark + the circuits (hub at the bottom centre), its corners and bevels
  local P = M.PANEL
  local ix, iy, iw, ih = P.x + P.bevel, P.y + P.bevel, P.w - 2 * P.bevel, P.h - 2 * P.bevel
  g.setColor(0, 0, 0, 1); g.rectangle("fill", X(ix), Y(iy), iw * s, ih * s, 20 * s, 20 * s)
  g.setScissor(X(ix), Y(iy), iw * s, ih * s)
  local cx, cy = 320, P.y + P.h + 20 -- the hub below the panel's bottom centre (the arcs bow down: f241)
  local cw, ch = 393, 322 -- the quarter (its hub at the top right) at 1.15
  pa = M.CIRC_A
  piece("circ", cx - cw, cy, 1, -1, cw, ch); piece("circ", cx + cw, cy, -1, -1, cw, ch)
  pa = 1
  g.setScissor()
  piece("glow", 320 - 90, P.y + P.h - 16, 1, 1, 180, 12) -- the panel's lit lower rim (f241)
  piece("cornerT", P.x, P.y); piece("cornerB", P.x, P.y + P.h - 36)
  piece("cornerT", P.x + P.w, P.y, -1); piece("cornerB", P.x + P.w, P.y + P.h - 36, -1)
  do -- straight bevels: the corner pieces' edge rows / columns stretched
    local p = pic(ui, "uv_psc_top_00")
    g.setColor(1, 1, 1, 1)
    local top = g.newQuad(205, 28, 1, 36, p.w, p.h)      -- the top edge's profile (the corner's last column)
    g.draw(p.img, top, X(P.x + 36), Y(P.y), 0, (P.w - 72) * s, s)
    g.draw(p.img, g.newQuad(205, 74, 1, 36, p.w, p.h), X(P.x + 36), Y(P.y + P.h - 36), 0, (P.w - 72) * s, s)
    local side = g.newQuad(170, 63, 36, 1, p.w, p.h)     -- the side's profile (the corner's last row)
    g.draw(p.img, side, X(P.x), Y(P.y + 36), 0, s, (P.h - 72) * s)
    g.draw(p.img, side, X(P.x + P.w), Y(P.y + 36), 0, -s, (P.h - 72) * s)
  end
  -- the rails to the rows (8 px: pink edges, grey core)
  local function rail(x, y, w, h)
    g.setColor(M.RAIL); g.rectangle("fill", X(x), Y(y), w * s, h * s)
    g.setColor(M.GREY)
    if w > h then g.rectangle("fill", X(x), Y(y + 2), w * s, (h - 4) * s) else g.rectangle("fill", X(x + 2), Y(y), (w - 4) * s, h * s) end
  end
  local R = M.ROW
  local ry0 = M.rowY0(nrows)
  local c1, c3 = ry0 + R.h / 2, ry0 + (nrows - 1) * R.pitch + R.h / 2
  rail(M.RAILX[1], c1 - 4, 8, c3 - c1 + 8); rail(M.RAILX[2], c1 - 4, 8, c3 - c1 + 8)
  for i = 1, nrows do
    local cy2 = ry0 + (i - 1) * R.pitch + R.h / 2
    rail(M.RAILX[1], cy2 - 4, R.x - M.RAILX[1] + 2, 8); rail(R.x + R.w - 2, cy2 - 4, M.RAILX[2] + 8 - (R.x + R.w - 2), 8)
  end
  local qy = M.qY(nrows)
  rail(ix, qy + M.Q.h / 2 - 4, M.Q.x - ix + 2, 8)
  -- the question capsule
  local Hm = require("src.xd.Xd20Menu")
  local Q = M.Q
  g.setColor(M.EDGE); g.rectangle("fill", X(Q.x), Y(qy), Q.w * s, Q.h * s, Q.h / 2 * s, Q.h / 2 * s)
  g.setColor(M.GREY); g.rectangle("fill", X(Q.x + 2), Y(qy + 2), (Q.w - 4) * s, (Q.h - 4) * s, (Q.h / 2 - 2) * s, (Q.h / 2 - 2) * s)
  local qt = (Hm.fmt(Hm.sys(f, mode.q) or "?")[1] or {})[1] or ""
  local f53, k53 = 0, M.TEXT_K -- xd53m: the words in font 1 at scale 1 (Dolphin g53item f540 / 1660: bold, compact)
  if M.FONT53 then local ok, F = pcall(require, "src.xd.Xd51Font"); if ok then f53, k53 = F.resolve(ui, M.FONT53), M.K53 end end
  ui.g:text(f53, qt, X(Q.text[1]), Y(qy + Q.text[2] - Q.y - 5 + (M.FONT53 and M.QDY53 or 0)), { scale = k53 * s, color = { 1, 1, 1, 1 } })
  -- the rows
  local sel = u.phase == "items" and (u.isel or 1) or M.rowOf(u.sel or 1)
  for i, id in ipairs(mode.texts) do
    local x, y, w, h = M.rowRect(i, nrows)
    g.setColor(M.EDGE); g.rectangle("fill", X(x), Y(y), w * s, h * s, h / 2 * s, h / 2 * s)
    g.setColor(M.GREY); g.rectangle("fill", X(x + 2), Y(y + 2), (w - 4) * s, (h - 4) * s, (h / 2 - 2) * s, (h / 2 - 2) * s)
    local I = R.inner
    g.setColor(M.EDGE); g.rectangle("fill", X(I[1]), Y(y + I[2]), I[3] * s, I[4] * s, I[4] / 2 * s, I[4] / 2 * s)
    g.setColor(i == sel and M.SEL or { 0, 0, 0, 1 }); g.rectangle("fill", X(I[1] + 1), Y(y + I[2] + 1), (I[3] - 2) * s, (I[4] - 2) * s, (I[4] / 2 - 1) * s, (I[4] / 2 - 1) * s)
    if i == sel then pcall(require("src.xd.Xd10Menu").cursor, ui, X(R.dot[1] - R.dot[3] / 2), Y(y + R.dot[2] - R.dot[3] / 2), R.dot[3] * s) end
    ui.g:text(f53, Hm.label(f, id, "?"), X(R.text), Y(y + I[2] + 2 + (M.FONT53 and M.DY53 or 0)), { scale = k53 * s, color = { 1, 1, 1, 1 } }) -- xd53m: f53 / k53 / DY53
  end
  -- the fade in from black
  local t0 = u.t49 or 0
  local now = love.timer and love.timer.getTime() or t0
  local a = 1 - (now - t0) / M.FADE
  if a > 0 then g.setColor(0, 0, 0, math.min(1, a)); g.rectangle("fill", 0, 0, sw, sh) end
  g.setColor(1, 1, 1, 1)
  M.stats.drawn = M.stats.drawn + 1
  return true
end

return M
