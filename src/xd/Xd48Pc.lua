-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 48 (XD-MENUS, -- xd48m): THE PC BOX SCREEN AGAINST DOLPHIN (kit xd/menus48: Gateon's PC M6_pc_1F,
-- reached by xdram's floor warp from open1's w180 state; frames/g48pcm, g48box).
--   * THE BACKDROP: Dolphin draws the box screen over a black ground with yellow-green circuit lines radiating from the
--     top centre (pcbox_menu's uv_psc_top_01: one quarter, its hub at the top-right corner - drawn as is on the left half,
--     mirrored on the right, and flipped for the lower part). The port drew the screen over the FIELD: the field showed
--     round the panels and through the picture box's stripes (0x1D8, mostly transparent). RECONSTRUCTED: the quarter's
--     placement by eye (frames g48pcm 1081 / 421); its window (in the pcbox REL) not read.
--   * THE CURSOR: Dolphin's ring is uv_rlv_psc_catch_cursor - four white quarter arcs (the texture's arc 67..102 x 3..38,
--     turned 0 / 90 / 180 / 270, leaving gaps at top / right / bottom / left) and the red arrow dot (68..87 x 43..62) on
--     the ring's left; the port drew a plain red circle. RECONSTRUCTED: the arcs' radius / the dot's place by eye.

local M = {}
M.ON = true
M.BG = { archive = "pcbox_menu", name = "uv_psc_top_01", w = 342, h = 280 }
M.CSR = { archive = "pcbox_menu", name = "uv_rlv_psc_catch_cursor", arc = { 67, 3, 36, 36 }, dot = { 68, 43, 20, 20 } }
M.ARC_W, M.ARC_GAP = 4, 0.14
M.stats = { bg = 0, csr = 0 }

local function pic(ui, a, n)
  local ok, p = pcall(require("src.xd.Xd20MenuPc").pic, ui, a, n)
  return ok and p or nil
end

-- the black + circuits ground under the whole box screen (screen space; ox, oy, s = the 640 x 480 view)
function M.backdrop(ui, ox, oy, s)
  if not (M.ON and ui) then return false end
  local g = love.graphics
  local sw, sh = g.getDimensions()
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", 0, 0, sw, sh)
  local p = pic(ui, M.BG.archive, M.BG.name)
  if not p then g.setColor(1, 1, 1, 1); return true end
  M._q = M._q or g.newQuad(0, 0, M.BG.w, M.BG.h, p.w, p.h)
  g.setColor(1, 1, 1, 1)
  local cx = ox + 320 * s
  -- the upper part: the hub at (320, 0)
  g.draw(p.img, M._q, cx - M.BG.w * s, oy, 0, s, s) -- left half as is (its right edge at the centre), the right mirrored
  g.draw(p.img, M._q, cx + M.BG.w * s, oy, 0, -s, s)
  -- the lower part: flipped, the hub at (320, 480)
  g.draw(p.img, M._q, cx - M.BG.w * s, oy + 480 * s, 0, s, -s)
  g.draw(p.img, M._q, cx + M.BG.w * s, oy + 480 * s, 0, -s, -s)
  M.stats.bg = M.stats.bg + 1
  return true
end

-- THE PICTURE BOX: Dolphin g48pcm 421 / 1081 - black with dark red stripes inside the pink frame (x 17 .. 202, y 86 .. 237):
-- uv_psc_top_02's stripes quarter (305, 1, 92 x 85) mirrored into four (the port showed the backdrop / field through it).
M.PIC = { x = 19, y = 88, w = 182, h = 148, part = { 305, 1, 92, 85 }, tex = "uv_psc_top_02" }
function M.picture(ui, ox, oy, s)
  if not (M.ON and ui) then return false end
  local g = love.graphics
  local P = M.PIC
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", ox + P.x * s, oy + P.y * s, P.w * s, P.h * s, 6 * s, 6 * s)
  local p = pic(ui, M.BG.archive, P.tex)
  if p then
    M._qp = M._qp or g.newQuad(P.part[1], P.part[2], P.part[3], P.part[4], p.w, p.h)
    local kx, ky = (P.w / 2) / P.part[3] * s, (P.h / 2) / P.part[4] * s
    local cx, cy = ox + (P.x + P.w / 2) * s, oy + (P.y + P.h / 2) * s
    g.setColor(1, 1, 1, 1)
    g.draw(p.img, M._qp, cx, cy, 0, kx, ky, P.part[3], P.part[4])
    g.draw(p.img, M._qp, cx, cy, 0, -kx, ky, P.part[3], P.part[4])
    g.draw(p.img, M._qp, cx, cy, 0, kx, -ky, P.part[3], P.part[4])
    g.draw(p.img, M._qp, cx, cy, 0, -kx, -ky, P.part[3], P.part[4])
  end
  g.setColor(1, 1, 1, 1)
  return true
end

-- the catch cursor round a cell (cx, cy, r in screen units); true = drawn
function M.cursor(ui, cx, cy, r, s)
  if not (M.ON and ui) then return false end
  local p = pic(ui, M.CSR.archive, M.CSR.name)
  if not p then return false end
  local g = love.graphics
  local A, D = M.CSR.arc, M.CSR.dot
  M._qa = M._qa or g.newQuad(A[1], A[2], A[3], A[4], p.w, p.h)
  M._qd = M._qd or g.newQuad(D[1], D[2], D[3], D[4], p.w, p.h)
  -- the four quarter arcs with gaps at 12 / 3 / 6 / 9 o'clock, drawn as lines (the texture's arc piece placed by rotation
  -- left parts of the ring missing in the port - r48 pc48d; RECONSTRUCTED: width / gap by eye on g48pcm 721)
  g.setColor(1, 1, 1, 1)
  g.setLineWidth(M.ARC_W * s)
  local gap = M.ARC_GAP
  for i = 0, 3 do
    local a0 = i * math.pi / 2 + gap
    g.arc("line", "open", cx, cy, r - M.ARC_W * s / 2, a0, a0 + math.pi / 2 - 2 * gap, 12)
  end
  g.setLineWidth(1)
  g.draw(p.img, M._qd, cx - r, cy, 0, s, s, D[3] / 2, D[4] / 2)
  M.stats.csr = M.stats.csr + 1
  return true
end

return M
