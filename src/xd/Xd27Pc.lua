-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 27 (XD-MENUS): THE PC BOX SCREEN'S GRID (window 0x82) AND PARTY PANEL (window 0x84) FROM THEIR
-- OWN ELEMENTS (start.dol), replacing round 20's measured grid / frames.
--
-- Read (kit xd24m; docs/xd/FORMATS.md "Round 27 (XD-MENUS)"):
--   * 0x82 (group 1, 42 elements): the backdrop swatch 0x1C6 (222, 93, 418 x 311), the title bar 0x1C7 (222, 49, 44 x 44;
--     288, 35, 274 x 44; 584, 49, 56 x 44) with its ends 0x1C8 (266 / 562 mirrored, 35, 22 x 44), the name field
--     0x1C4 (338, 42, 178 x 32) between the caps 0x1C3 (307 / 516 mirrored), 30 cells 0x325 (64 x 64) at (233 + 64 c,
--     79 + 64 r), 6 x 5, the L / R buttons 0x1CB / 0x1CC (261 / 548, 44, 45 x 29) and the name's text element
--     (329, 49, 196 x 18).
--   * 0x84 (38 elements): the party panel - the swatch 0x1C6 (296, 50, 158 x 430), corners 0x1D2, top 0x1D3, sides
--     0x1D4, the title plate 0x1CF x 2 with "Party POKeMON" (15330) at (308, 45), six rings of four 0x1D5 quarters
--     (39 x 39, mirrored), the bottom plate 0x1C3 / 0x1C4 / 0x1C3 (302 .. 448, 412) with its text (346, 419; callback
--     0x8007E5AC).
-- RECONSTRUCTED: the wallpaper (pcbox_menu's uv_psc_boxbg, one atlas cell per box) laid over the swatch, the face at
-- the cell's / ring's middle, the name / label text centred in their elements, the cursor ring.

local M = {}
M.ON = true
M.BOX_WIN, M.PARTY_WIN = 0x82, 0x84
M.CELL_PART, M.RING_PART, M.SWATCH = 0x325, 0x1D5, 0x1C6
M.stats = { box = 0, party = 0 }
M.CANCEL_EL, M.CANCEL_TEXT = 0x433, 15318 -- xd20 (r28 menus)

local function W() return require("src.xd.Xd21Win") end

-- (pure) the window's elements in chain order: { i, x, y, w, h, part, text }
function M.list(doc, win)
  local w = W().window(doc, win)
  local ch = W().chain(doc, win)
  if not (w and ch) then return nil end
  local t = {}
  for _, c in ipairs(ch) do t[#t + 1] = { i = c.i, x = w.x + c.e.x, y = w.y + c.e.y, w = c.e.w, h = c.e.h, part = c.e.part, text = c.e.text, f = c.e.f } end
  return t
end
-- (pure) the box cells (0x325 elements, in order: row-major)
function M.cells(list)
  local t = {}
  for _, e in ipairs(list or {}) do if e.part == M.CELL_PART then t[#t + 1] = e end end
  return t
end
-- (pure) the party rings: the 0x1D5 quarters grouped by four -> { x, y, w, h } (their bounding box)
function M.rings(list)
  local q = {}
  for _, e in ipairs(list or {}) do if e.part == M.RING_PART then q[#q + 1] = e end end
  local t = {}
  for k = 1, #q - 3, 4 do
    local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
    for j = k, k + 3 do
      local e = q[j]
      -- a negative size mirrors the piece in place: it still covers x .. x + |w| (Xd21Win.drawPart)
      x0, y0 = math.min(x0, e.x), math.min(y0, e.y)
      x1, y1 = math.max(x1, e.x + math.abs(e.w)), math.max(y1, e.y + math.abs(e.h))
    end
    t[#t + 1] = { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
  end
  return t
end
-- (pure) the text element of a window (the last one with no part and a size), nil if none
function M.textEl(list, id)
  for _, e in ipairs(list or {}) do if e.part == 0 and (id == nil or e.text == id) and e.w > 0 and e.w < 640 then return e end end
  return nil
end

-- (pure) the wallpaper tile of box k: the cell part 0x325 is one 64 x 64 tile of its texture (6242, eight tiles at
-- 2 + 66 c, 2 + 66 r, 4 x 2; the part itself names tile 3); RECONSTRUCTED: box k shows tile k (the r20 atlas order)
-- xd41m: box 1 is the part's OWN tile (0x325 names tile 3 = the tan sand; Dolphin sum1's PC box 1 is tan, the port's
-- tile 1 was the green grass); the next boxes follow the atlas order from it (RECONSTRUCTED: only box 1 compared).
-- first = the part's own tile index (0-based; nil = 0, the r20 order)
function M.wallUv(k, first)
  k = ((k or 1) - 1 + (first or 0)) % 8
  return 2 + 66 * (k % 4), 2 + 66 * math.floor(k / 4)
end
function M.partTile(p) -- (pure) xd41m: the atlas tile a part's u / v names (0-based), nil when off the grid
  if not (p and p.u and p.v) then return nil end
  local c, r = (p.u - 2) / 66, (p.v - 2) / 66
  if c ~= math.floor(c) or r ~= math.floor(r) or c < 0 or c > 3 or r < 0 or r > 1 then return nil end
  return c + 4 * r
end
M.WALL_FROM_PART = true -- xd41m
-- xd48m: the eight boxes filmed in Dolphin (kit xd/menus48 frames/g48box, Gateon's PC, R x 8): box 1 tan sand (tile 2), 2 blue
-- dots (1), 3 silver (3), 4 green grass (0), 5 grey octagons (4), 6 stones (5), 7 blue crystal (6), 8 orange (7) - the atlas
-- order with tiles 0 / 2 swapped (the game's own table not read; the boxes' wallpaper byte may be set by the player).
M.WALL48 = { 2, 1, 3, 0, 4, 5, 6, 7 }
function M.wallPart(doc, k)
  local base = doc.parts[M.CELL_PART]
  if not base then return M.CELL_PART end
  local id = "r27wall" .. tostring(((k or 1) - 1) % 8 + 1)
  if not doc.parts[id] then
    local p = {}
    for a, b in pairs(base) do p[a] = b end
    p.u, p.v = M.wallUv(k, M.WALL_FROM_PART and M.partTile(base) or nil)
    if M.WALL48 then p.u, p.v = M.wallUv(1, M.WALL48[((k or 1) - 1) % 8 + 1]) end -- xd48m: Dolphin g48box (all eight boxes filmed)
    doc.parts[id] = p
  end
  return id
end

-- draw every picture element of a window (the parts of type 0x12), skipping `skip[part]`
function M.static(f, doc, list, ox, oy, s, skip, a)
  local Wm = W()
  for _, e in ipairs(list) do
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.ttype == 0x12 and p.tex ~= 0 and not (skip and skip[e.part]) then
      Wm.drawPart(f, doc, e.part, e.x, e.y, e.w, e.h, { 255, 255, 255, a or 255 }, ox, oy, s)
    end
  end
end

local function centred(ui, t, e, ox, oy, s, col)
  local gu = ui.g
  local tw = gu:textWidth(0, t) * 0.9
  gu:text(0, t, ox + (e.x + (e.w - tw) / 2) * s, oy + (e.y - 2) * s, { scale = 0.9 * s, color = col or { 1, 1, 1, 1 } })
end

-- the box grid screen part: opts = { box = n, name = "BOX n", wall = { img, quad } or nil, mons = box.mons,
--   cur = cursor slot or nil, hide = slot held or nil, face = function(m, cx, cy, r), heldFace = member or nil }
function M.box(ui, f, ox, oy, s, opts)
  if not M.ON then return false end
  local doc = f and W().doc(f.cache)
  local list = doc and M.list(doc, M.BOX_WIN)
  if not list then return false end
  local cells = M.cells(list)
  if #cells < 30 then return false end
  local g = love.graphics
  local sw
  for _, e in ipairs(list) do if e.part == M.SWATCH then sw = e end end
  M.static(f, doc, list, ox, oy, s, { [M.CELL_PART] = true })
  local wp = M.wallPart(doc, opts.box or 1)
  local csr48 -- xd48m
  for i, e in ipairs(cells) do
    W().drawPart(f, doc, wp, e.x, e.y, e.w, e.h, { 255, 255, 255, 255 }, ox, oy, s)
    local m = opts.mons and opts.mons[i]
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    if m and opts.hide ~= i and opts.face then opts.face(m, ox + cx * s, oy + cy * s, 24 * s) end
    if opts.cur == i then
      csr48 = { cx, cy } -- xd48m: drawn after every cell (the next cells' wallpaper covered the ring's right / lower arcs)
    end
  end
  if csr48 then
    local cx, cy = csr48[1], csr48[2]
    local ok48, d48 = pcall(require("src.xd.Xd48Pc").cursor, ui, ox + cx * s, oy + cy * s, 40 * s, s) -- xd48m: the catch cursor (Dolphin g48pcm)
    if not (ok48 and d48) then g.setColor(1, 0.2, 0.15, 1); g.setLineWidth(3 * s); g.circle("line", ox + cx * s, oy + cy * s, 28 * s); g.setLineWidth(1) end
    if opts.heldFace and opts.face then opts.face(opts.heldFace, ox + (cx + 10) * s, oy + (cy - 18) * s, 20 * s) end
  end
  local te = M.textEl(list)
  if te and opts.name then centred(ui, opts.name, te, ox, oy, s) end
  g.setColor(1, 1, 1, 1)
  M.stats.box = M.stats.box + 1
  M.stats.cells = #cells
  return true
end

-- the box screen's main window 0x80 (58 elements): the bottom bar 0x1C9 / 0x1CA (y 404 .. 453), the left panel
-- (the swatch 0x1C6 0 .. 214 x 260 .. 406, the side bar 0x1C5 at 214), the title 0x1BA / 0x1B9 (0 .. 256, 32 .. 74) with
-- the plate 0x1E4, the info frame 0x1CD / 0x1D0 / 0x1D1 (17 .. 203 x 264 .. 409), the four mark pictures (the "off"
-- set 0x1E5 .. 0x1E8 at 67 .. 153, 386; the "on" set 0x1E0 .. 0x1E3 over them), the face backdrop 0x1D8 x 4
-- (0 .. 220 x 74 .. 250), the plates 0x1CF, the buttons' caps 0x1C3 / 0x1C4 and the button icon 0x2B6 (241, 420).
-- Elements with f & 1 (the summary's own frame 0x1CE x 4, the second swatch) start hidden: not drawn.
M.MARK_ON = { [0x1E0] = true, [0x1E1] = true, [0x1E2] = true, [0x1E3] = true }
M.MAIN_WIN = 0x80
function M.main(f, ox, oy, s, skip49) -- xd49m: + skip49 = parts left out (Xd49Pc.skip: the item icon, the marks without a member)
  if not M.ON then return false end
  local doc = f and W().doc(f.cache)
  local list = doc and M.list(doc, M.MAIN_WIN)
  if not (list and #list >= 50) then return false end
  local shown = {}
  for _, e in ipairs(list) do if (e.f or 0) % 2 == 0 and not M.MARK_ON[e.part] and not (skip49 and skip49[e.part]) then shown[#shown + 1] = e end end
  M.static(f, doc, shown, ox, oy, s)
  love.graphics.setColor(1, 1, 1, 1)
  M.stats.main = (M.stats.main or 0) + 1
  return true, list
end

-- the party panel: opts = { party, cur, hide, face, label = "Party POKeMON", count = "n/6" or nil }
function M.party(ui, f, ox, oy, s, opts)
  if not M.ON then return false end
  local doc = f and W().doc(f.cache)
  local list = doc and M.list(doc, M.PARTY_WIN)
  if not list then return false end
  local rings = M.rings(list)
  if #rings < 6 then return false end
  local g = love.graphics
  M.static(f, doc, list, ox, oy, s)
  for k, r in ipairs(rings) do
    local cx, cy = r.x + r.w / 2, r.y + r.h / 2
    local pm = opts.party and opts.party[k]
    if pm and opts.hide ~= k and opts.face then opts.face(pm, ox + cx * s, oy + cy * s, 32 * s) end
    if opts.cur == k then local ok48, d48 = pcall(require("src.xd.Xd48Pc").cursor, ui, ox + cx * s, oy + cy * s, r.w / 2 * s, s); if not (ok48 and d48) then g.setColor(1, 0.2, 0.15, 1); g.setLineWidth(3 * s); g.circle("line", ox + cx * s, oy + cy * s, r.w / 2 * s); g.setLineWidth(1) end end -- xd48m: the catch cursor
  end
  local te = M.textEl(list, 15330)
  if te and opts.label then centred(ui, opts.label, te, ox, oy, s, { 1, 1, 1, 1 }) end -- xd49m: white (Dolphin g48pcm 1081)
  -- xd20 (r28 menus): the bottom plate's element 0x433 (346, 419, 57 x 18): callback 0x8007E5AC draws message 0x3BD6
  -- (15318 "Cancel") centred by 0x80080404 (the measure 0x80107554, (w - width) / 2)
  for _, e in ipairs(list) do if e.i == M.CANCEL_EL and opts.cancel then centred(ui, opts.cancel, e, ox, oy, s) end end
  g.setColor(1, 1, 1, 1)
  M.stats.party = M.stats.party + 1
  M.stats.rings = #rings
  return true
end

return M
