-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE FIELD MENU'S PIECES FROM THE DISC (round 10). The field menu's pages (START,
-- POKeMON, ITEMS: FieldBag, skinned by Xd7Ui) are drawn with the root menu's own art,
-- uv_str_root_00 (common.fsys, read from the player's cache by Xd7Import): its four parts,
-- found by their opaque bounds -
--   ROW   the dark capsule with its grey rim (an unselected row),
--   HEAD  the brushed-metal plate with its slanted end (the page's title plate),
--   BAR   the brushed-metal bar (the page's footer),
--   SEL   the red capsule (the selected row),
-- and uv_str_root_csr's red dot (the cursor). Each capsule is stretched in three slices (its
-- round ends kept). RECONSTRUCTED: where the game puts the pieces (the root menu's window
-- code is not read) - one capsule per row, the plate over the page, the bar under it.

local M = {}

-- the opaque parts of a picture, as boxes (pure over a pixel getter): { x0, y0, x1, y1 }
function M.parts(w, h, alphaAt, minArea)
  local seen, out = {}, {}
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local k = y * w + x
      if not seen[k] and alphaAt(x, y) > 8 / 255 then
        local st = { k }
        seen[k] = true
        local x0, y0, x1, y1 = x, y, x, y
        while #st > 0 do
          local c = table.remove(st)
          local cx, cy = c % w, math.floor(c / w)
          if cx < x0 then x0 = cx end; if cx > x1 then x1 = cx end
          if cy < y0 then y0 = cy end; if cy > y1 then y1 = cy end
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nx, ny = cx + d[1], cy + d[2]
            local nk = ny * w + nx
            if nx >= 0 and ny >= 0 and nx < w and ny < h and not seen[nk] and alphaAt(nx, ny) > 8 / 255 then seen[nk] = true; st[#st + 1] = nk end
          end
        end
        if (x1 - x0) * (y1 - y0) > (minArea or 20) then out[#out + 1] = { x0, y0, x1 + 1, y1 + 1 } end
      end
    end
  end
  return out
end

-- the four named parts from the boxes (pure): the widest short one = ROW, the tallest = HEAD,
-- of the rest the one whose middle pixel is reddest = SEL, the other = BAR
function M.name(boxes, colourAt)
  if #boxes < 4 then return nil end
  local byH = {}
  for _, b in ipairs(boxes) do byH[#byH + 1] = b end
  table.sort(byH, function(a, b) return (a[4] - a[2]) > (b[4] - b[2]) end)
  local head = byH[1]
  local rest = {}
  for _, b in ipairs(boxes) do if b ~= head then rest[#rest + 1] = b end end
  table.sort(rest, function(a, b) return (a[3] - a[1]) > (b[3] - b[1]) end)
  local row = rest[1]
  local sel, bar
  for i = 2, #rest do
    local b = rest[i]
    local r, g = colourAt(math.floor((b[1] + b[3]) / 2), math.floor((b[2] + b[4]) / 2))
    if r > g + 0.15 then sel = sel or b else bar = bar or b end
  end
  if not (row and head and sel and bar) then return nil end
  return { ROW = row, HEAD = head, SEL = sel, BAR = bar }
end

function M.get(ui)
  if ui.m10 ~= nil then return ui.m10 or nil end
  local p = ui:pic("uv_str_root_00")
  if not p then ui.m10 = false; return nil end
  local boxes = M.parts(p.w, p.h, function(x, y) local _, _, _, a = p.data:getPixel(x, y); return a end, 40)
  local named = M.name(boxes, function(x, y) local r, g = p.data:getPixel(x, y); return r, g end)
  if not named then ui.m10 = false; return nil end
  ui.m10 = { pic = p, parts = named, quads = {} }
  return ui.m10
end

-- a part stretched to w x h, its round ends kept (three slices)
function M.capsule(m, name, x, y, w, h)
  local b = m.parts[name]
  local pw, ph = b[3] - b[1], b[4] - b[2]
  local s = h / ph
  local cap = math.min(math.floor(ph / 2), math.floor(pw / 2) - 1)
  local g = love.graphics
  local function q(k, qx, qw) m.quads[k] = m.quads[k] or g.newQuad(qx, b[2], qw, ph, m.pic.w, m.pic.h); return m.quads[k] end
  local capW = cap * s
  g.draw(m.pic.img, q(name .. "L", b[1], cap), x, y, 0, s, s)
  local midW = math.max(0, w - 2 * capW)
  g.draw(m.pic.img, q(name .. "M", b[1] + cap, pw - 2 * cap), x + capW, y, 0, midW / (pw - 2 * cap), s)
  g.draw(m.pic.img, q(name .. "R", b[3] - cap, cap), x + capW + midW, y, 0, s, s)
end

-- a part drawn whole, scaled to height h (its width kept in proportion), clipped to w
function M.plate(m, name, x, y, w, h)
  local b = m.parts[name]
  local pw, ph = b[3] - b[1], b[4] - b[2]
  local s = h / ph
  local g = love.graphics
  local k = name .. "P"
  m.quads[k] = m.quads[k] or g.newQuad(b[1], b[2], pw, ph, m.pic.w, m.pic.h)
  local sx = math.min(s, w / pw)
  g.draw(m.pic.img, m.quads[k], x, y, 0, math.max(sx, w / pw), s)
end

-- xd11: THE START MENU AS THE GAME DRAWS IT (Dolphin reference: kit xd11 dolphin/shots/m1.png):
-- a brushed-metal plate at the right of the screen, one grey-rimmed capsule per entry, the
-- selected entry's red capsule inside its rim with the red dot cursor to the left, the label
-- centred in white. Places in the game's 640 x 480 frame, measured on the reference frame
-- (RECONSTRUCTED from the frame, not read from the menu code).
M.START = { plate = { 479, 65, 141, 174 }, row = { 410, 81, 188, 32 }, pitch = 36, sel = { 441, 84, 148, 26 }, csr = { 413, 84, 26 }, textX = 515, textScale = 0.82 }
-- xd20: the places READ from the window's elements (start.dol windows 0x57 / 0x58, Xd20Menu.EL.START):
-- the plate x 489 w 151 from y 65, capsules x 416 w 200 h 34 every 36 from y 81, the red capsule
-- x 450 156 x 26, the dot x 421, the label centred in x 482 .. 574
M.START = { plate = { 489, 65, 151, 174 }, row = { 416, 81, 200, 34 }, pitch = 36, sel = { 450, 85, 156, 26 }, csr = { 421, 85, 26 }, textX = 528, textScale = 0.82 }
M.START.textScale = 1.0 -- xd43m: Dolphin a43c f81: the labels are font 0 at its own size ("POKeMON" 105 px wide, 0.82 drew 86)
M.OPEN_S = 0.18 -- xd13: the slide-in from the right edge (RECONSTRUCTED time: the game's frames show only its end)
function M.slide(age, dur) -- (pure) 1 = closed / off-screen .. 0 = in place, eased
  if not age then return 0 end
  local t = math.max(0, math.min(1, age / (dur or M.OPEN_S)))
  return (1 - t) * (1 - t)
end
function M.drawStart(ui, labels, sel, L, age)
  local m = M.get(ui)
  if not m then return false end
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  ox = ox + M.slide(age) * 240 * s -- xd13
  local S = M.START
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  local h = (#labels - 1) * S.pitch + S.row[4] + 2 * (S.row[2] - S.plate[2])
  g.setColor(1, 1, 1, 1)
  M.plate(m, "HEAD", X(S.plate[1]), Y(S.plate[2]), S.plate[3] * s, h * s)
  local csr = ui:pic("uv_str_root_csr")
  for i, label in ipairs(labels) do
    local dy = (i - 1) * S.pitch
    g.setColor(1, 1, 1, 1)
    M.capsule(m, "ROW", X(S.row[1]), Y(S.row[2] + dy), S.row[3] * s, S.row[4] * s)
    if i == sel then
      M.capsule(m, "SEL", X(S.sel[1]), Y(S.sel[2] + dy), S.sel[3] * s, S.sel[4] * s)
      if csr then -- the cursor: the red dot with the arrow over it (uv_str_root_csr's two parts)
        if not csr.parts11 then
          csr.parts11 = M.parts(csr.w, csr.h, function(x, y) local _, _, _, a = csr.data:getPixel(x, y); return a end, 4)
          table.sort(csr.parts11, function(a, b) return a[1] < b[1] end)
        end
        local k = S.csr[3] * s / csr.h
        local dot, arrow = csr.parts11[1], csr.parts11[2]
        if dot and arrow then
          local dw, dh = dot[3] - dot[1], dot[4] - dot[2]
          local aw, ah = arrow[3] - arrow[1], arrow[4] - arrow[2]
          local x0, y0 = X(S.csr[1]), Y(S.csr[2] + dy)
          g.draw(csr.img, love.graphics.newQuad(dot[1], dot[2], dw, dh, csr.w, csr.h), x0, y0, 0, k, k)
          g.draw(csr.img, love.graphics.newQuad(arrow[1], arrow[2], aw, ah, csr.w, csr.h), x0 + (dw - aw) / 2 * k + 1.5 * k, y0 + (dh - ah) / 2 * k, 0, k, k)
        else
          g.draw(csr.img, X(S.csr[1]), Y(S.csr[2] + dy), 0, k, k)
        end
      end
    end
    local sc = S.textScale * s * (480 / 480)
    local tw = ui.g:textWidth(0, label) * sc
    ui.g:text(0, label, X(S.textX) - tw / 2, Y(S.row[2] + dy) + (S.row[4] * s - 22 * sc) / 2, { scale = sc, color = { 1, 1, 1, 1 } })
  end
  return true
end

-- xd20 (r21 menus): THE START MENU FROM ITS OWN WINDOW (start.dol windows 0x57 = 5 rows / 0x58 = 4 rows, read
-- at import by Xd21MenuImport, run by Xd21Win): every element at its own place with its own picture part
-- (the plate 0xAE / 0xAD, the capsules 0xAF, the red capsule 0xAC, the dot 0xB4, the arrow 0x2E5), the
-- window's open animation 1 (from x 600 in 20 frames, sqrt ease) and close animation 7; the rows'
-- callback 0x8005B3D8: the selected row's red capsule / dot / arrow only (0x8005B888 / B754 / B6C4), the
-- labels centred in their boxes (0x8005B7A4: x = (w - text) / 2, y = (h - text) / 2 - 2) in 0xF0F0F0FF,
-- the others 0xF0F0F080; a new selection replays the arrow's animation 0x141 (0x8010E384: from -8 px,
-- transparent, in 5 frames).
M.START_WIN = { [5] = 0x57, [4] = 0x58 }
M.START_ROW_CB = 0x8005B3D8
M.CURSOR_ANIM = 0x141
-- quit1: Xd22Start.augment puts each port row's copy of EXIT's row AT EXIT's place (EXIT moves down);
-- QUIT goes UNDER EXIT, so the last copy's text slot and EXIT's swap: the copy (one row up) shows EXIT
-- (disc text 17051), the moved original shows the caller's last label (QUIT). Rows by picture part stay
-- in order. Pure (chain = Xd21Win.chain's { {i, e}, ... }).
function M.quitUnderExit(chain, quitText)
  local exitText = require("src.xd.Xd22Start").EXIT_TEXT
  local copyEl, exitEl
  for _, c in ipairs(chain) do
    if c.e.part == 0 and c.e.text == quitText then copyEl = c end
    if c.e.part == 0 and c.e.text == exitText and not c.opt22 then exitEl = c end
  end
  if not (copyEl and exitEl) then return false end
  copyEl.e.text, exitEl.e.text = exitText, quitText
  return true
end
function M.startWin(f, n, u, opt22)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(f and f.cache)
  local extra = (type(opt22) == "number" and opt22) or (opt22 and 1 or 0) -- discord4: how many rows the port adds (OPTIONS, DISCORD)
  local id = M.START_WIN[n - extra] -- xd20 (r22 menus): with the port's OPTIONS row, the window of one row less + the row (Xd22Start)
  if not (doc and id) then return nil end
  if u and u.win21 and u.win21.id == id and (u.win21.opt22 or false) == (opt22 or false) then return u.win21 end
  local chain22 = opt22 and require("src.xd.Xd22Start").augment(W.chain(doc, id)) or nil -- xd20 (r22 menus)
  for k = 2, extra do chain22 = chain22 and require("src.xd.Xd22Start").augment(chain22, nil, 0x7FF22 + k - 1) or nil end -- discord4: one more copied row per port row
  if chain22 and extra >= 1 and require("src.xd.Xd12Menu").QUIT_ROW then M.quitUnderExit(chain22, 0x7FF22 + extra - 1) end -- quit1: the last copied row is QUIT, UNDER EXIT
  if opt22 and not chain22 then return nil end
  local inst = W.open(doc, id, { chain = chain22 })
  if inst then inst.opt22 = opt22 or nil end -- xd20 (r22 menus)
  if not inst then return nil end
  W.byPart(inst)
  if u then u.win21 = inst end
  return inst
end
function M.drawStart21(ui, labels, sel, L, u, opt22)
  local W = require("src.xd.Xd21Win")
  local inst = M.startWin(ui.f, #labels, u, opt22) -- xd20 (r22 menus): opt22 = the list has the port's OPTIONS row
  if not inst then return false end
  if not inst.arrowPart then -- the arrow: the row elements' last picture part in the chain
    for _, el in ipairs(inst.els) do if el.e.cb == M.START_ROW_CB and el.e.part ~= 0 then inst.arrowPart = el.e.part end end
  end
  if inst.sel21 ~= sel then -- 0x8010E384: the cursor arrow's motion on a new row
    for _, el in ipairs(inst.els) do
      if inst.sel21 ~= nil and el.e.cb == M.START_ROW_CB and el.row == sel and el.e.part ~= 0 and inst.arrowPart == el.e.part then
        W.start(el.st, inst.doc.anims, M.CURSOR_ANIM); el.obj.x, el.obj.y = el.home[1], el.home[2]; W.tick(el.st, el.obj, el.home)
      end
    end
    inst.sel21 = sel
  end
  W.clock(inst, love.timer.getTime())
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  local f = ui.f
  return W.draw(f, inst, ox, oy, s, {
    show = function(el) return el.e.cb ~= M.START_ROW_CB or el.e.part == 0 or el.row == sel end,
    text = function(el, x, y, w, h, a)
      local t = (el.e.text and require("src.xd.Xd20Menu").label(f, el.e.text)) or labels[el.row] or ""
      local sc = M.START.textScale * s
      local tw = ui.g:textWidth(0, t) * sc
      local on = el.row == sel and 1 or 0x80 / 255
      ui.g:text(0, t, ox + (x + (w - tw / s) / 2) * s, oy + (y + (h - 22 * M.START.textScale) / 2 - 2) * s, { scale = sc, color = { 0xF0 / 255, 0xF0 / 255, 0xF0 / 255, on * a } })
    end })
end
-- the START window's close animation (7) once the menu is closed; drawn by Xd7Ui while it runs
function M.drawClosing21(ui, inst, L)
  local W = require("src.xd.Xd21Win")
  if not inst or W.done(inst) then return false end
  W.clock(inst, love.timer.getTime())
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  local sel = inst.sel21
  return W.draw(ui.f, inst, ox, oy, s, {
    show = function(el) return el.e.cb ~= M.START_ROW_CB or el.e.part == 0 or el.row == sel end,
    text = function(el, x, y, w, h, a)
      local t = (el.e.text and require("src.xd.Xd20Menu").label(ui.f, el.e.text)) or ""
      local sc = M.START.textScale * s
      local tw = ui.g:textWidth(0, t) * sc
      ui.g:text(0, t, ox + (x + (w - tw / s) / 2) * s, oy + (y + (h - 22 * M.START.textScale) / 2 - 2) * s, { scale = sc, color = { 0xF0 / 255, 0xF0 / 255, 0xF0 / 255, (el.row == sel and 1 or 0x80 / 255) * a } })
    end })
end

-- the START menu's touch rows (FieldBag.rects' shape) where drawStart draws them
function M.startRects(L, n)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local S = M.START
  local rows = {}
  for i = 1, n do rows[i] = { i = i, x = ox + S.row[1] * s, y = oy + (S.row[2] + (i - 1) * S.pitch) * s, w = S.row[3] * s, h = S.row[4] * s } end
  local h = (n - 1) * S.pitch + S.row[4] + 2 * (S.row[2] - S.plate[2])
  return { panel = { x = ox + S.row[1] * s, y = oy + S.plate[2] * s, w = (S.plate[1] + S.plate[3] - S.row[1]) * s, h = h * s }, rows = rows, tabs = {}, lh = S.pitch * s }
end

-- the red dot cursor with its arrow (uv_str_root_csr's two parts) at x, y, h tall
function M.cursor(ui, x, y, h)
  local csr = ui:pic("uv_str_root_csr")
  if not csr then return false end
  if not csr.parts11 then
    csr.parts11 = M.parts(csr.w, csr.h, function(px, py) local _, _, _, a = csr.data:getPixel(px, py); return a end, 4)
    table.sort(csr.parts11, function(a, b) return a[1] < b[1] end)
  end
  local dot, arrow = csr.parts11[1], csr.parts11[2]
  if not (dot and arrow) then return false end
  local g = love.graphics
  local dw, dh = dot[3] - dot[1], dot[4] - dot[2]
  local aw, ah = arrow[3] - arrow[1], arrow[4] - arrow[2]
  local k = h / dh
  g.setColor(1, 1, 1, 1)
  g.draw(csr.img, g.newQuad(dot[1], dot[2], dw, dh, csr.w, csr.h), x, y, 0, k, k)
  g.draw(csr.img, g.newQuad(arrow[1], arrow[2], aw, ah, csr.w, csr.h), x + (dw - aw) / 2 * k + 1.5 * k, y + (dh - ah) / 2 * k, 0, k, k)
  return true
end

-- xd13: the A / B button glyphs (uv_cmn_help_00: its green part is A, its red part B)
function M.glyph(ui, which, x, y, h)
  local p = ui:pic("uv_cmn_help_00")
  if not p then return false end
  if not p.glyphs13 then
    local parts = M.parts(p.w, p.h, function(px, py) local _, _, _, a = p.data:getPixel(px, py); return a end, 30)
    local gl = {}
    for _, b in ipairs(parts) do
      local r, g, bb = p.data:getPixel(math.floor((b[1] + b[3]) / 2), math.floor(b[2] + (b[4] - b[2]) * 0.25))
      if g > r + 0.2 and g > bb then gl.A = gl.A or b elseif r > g + 0.25 and r > bb + 0.2 then gl.B = gl.B or b end
      if b[1] <= 4 and b[2] <= 4 then gl.X = gl.X or b end -- xd50m: the top-left part is X (the grey X on its dark disc; the name screen's "X lower")
    end
    do -- xd50m: by place when the colour test misses (the name screen drew no A / B: the sample hit the white letter): the lower row's first two discs, left to right
      local low = {}
      for _, b in ipairs(parts) do if b[2] >= p.h * 0.4 and (b[3] - b[1]) >= 12 then low[#low + 1] = b end end
      table.sort(low, function(a, c) return a[1] < c[1] end)
      gl.A = gl.A or low[1]; gl.B = gl.B or low[2]
    end
    p.glyphs13 = gl
  end
  local b = p.glyphs13[which]
  if not b then return false end
  local k = h / (b[4] - b[2])
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(p.img, love.graphics.newQuad(b[1], b[2], b[3] - b[1], b[4] - b[2], p.w, p.h), x, y, 0, k, k)
  return true, (b[3] - b[1]) * k
end

return M
