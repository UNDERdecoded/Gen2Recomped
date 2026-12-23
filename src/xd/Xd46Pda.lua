-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 46 (XD-MENUS, -- xd46m): THE P*DA'S SUB-PAGES FROM THEIR OWN WINDOWS, the top page's lamps and card.
-- The windows (start.dol, element group 4; read at import by Xd21MenuImport, run by Xd21Win):
--   * 0x77 the sub-page's title bar: the bar (part 361 + mirror), the B capsule + CANCEL (15185), the page titles as
--     uv_pda_all_00 pictures (part 366 Shadow Monitor, 367 Mailbox, 346 Strategy Memo, 344 Spot Monitor; 26..33 the
--     memo's View / Size / Details / Matchup tabs), L / R + SORT (15224, Shadow Monitor);
--   * 0x74 the SHADOW MONITOR's table: the 9-slice frame, the lines, the column heads POKeMON / HEART GAUGE / LOCATION
--     (15366 / 15367 / 15368), the sort mark (part 931), ten cursor rows (part 357 = the green bar, y 164 + 23 k), one
--     row's text slots (x 88 / 233 / 448, y 167);
--   * 0x78 + 0x7F the STRATEGY MEMO: 0x78 the list (eight rows, pitch 27, the red cursor part 194, the row bar part 381,
--     the name slot x 374 y 147), 0x7F the grid behind the model (parts 377 / 378 / 380 of uv_pda_all_01, four-way
--     mirrored) and the bottom bar (parts 371 / 370) with "No. met: N" (15199);
--   * 0x6E the MAILBOX list (five rows, pitch 46, the envelope cursor part 360, the bar part 357, Subject 15176 /
--     Sender 15175, two text slots a row at x 122), 0x6F one e-mail (its row + the body box x 89 y 198 w 462 h 201).
-- The device behind a sub-page = pda_model's clip 6 at its end (the left round screen close-up, Dolphin p44 f530+),
-- its lid (part 3) and hub (part 2) left out. RECONSTRUCTED: which elements each page shows (the windows' callbacks are
-- not read: chosen to match Dolphin p44 f601 / 1051 / 1451), the zoom's timing, the colour of the element-only fills,
-- the heart gauge's drawing, the lamps' glow (an additive green over the lamp, Dolphin f451 / 851 / 1301), the
-- fitted camera (kept: the game's P*DA camera is not read).

local M = {}
M.ON = true
M.WIN = { title = 0x77, shadow = 0x74, memoList = 0x78, memoGrid = 0x7F, mailbox = 0x6E, mail = 0x6F }
-- the title bar's elements a page keeps (element indices of window 0x77)
M.TITLE_KEEP = {
  shadow = { [16] = 1, [17] = 1, [18] = 1, [19] = 1, [20] = 1, [21] = 1, [22] = 1, [458] = 1, [459] = 1, [460] = 1 },
  memo = { [16] = 1, [17] = 1, [18] = 1, [19] = 1, [20] = 1, [21] = 1, [24] = 1 },
  mailbox = { [16] = 1, [17] = 1, [18] = 1, [19] = 1, [20] = 1, [21] = 1, [23] = 1 },
}
M.TITLE_KEEP.mail = M.TITLE_KEEP.mailbox
-- 0x7F: the memo keeps the grid, the bottom bar and "No. met"
M.GRID_KEEP = { [173] = 1, [174] = 1, [175] = 1, [176] = 1, [177] = 1, [178] = 1, [179] = 1, [180] = 1, [181] = 1, [182] = 1,
  [183] = 1, [184] = 1, [364] = 1, [365] = 1, [366] = 1, [196] = 1 }
M.FILL = { 4, 22, 32 } -- the element-only fills (alpha 204): Dolphin f601's table ground (RECONSTRUCTED colour)
M.TEAL = { 0.21, 0.61, 0.51 } -- the card's labels and name (Dolphin f451 ~ (52, 155, 128))
M.SORT = { 1.0, 0.72, 0.1 } -- the sorted column's head (Dolphin f601 "POKeMON"), the mailbox's "Subject"
M.ZOOM = 0.4 -- seconds: clip 6 played into the close-up (Dolphin p44 f500 -> f524)
M.DEV_PAGE = { eye = { 0, 2.2, 58 }, at = { 0, 2.2, 0 }, fov = 40, clip = 6, hide = { [2] = true, [3] = true, [4] = true } } -- xd47m: part 4 (the lid's inner ring + the sphere between the memo's grid and list) left out
-- the lamps over the card (640 x 480): Shadow Monitor, Strategy Memo, Mailbox, Spot Monitor (Dolphin p44 f451 / 851 / 1301)
M.LAMPS = { { 202, 71 }, { 245, 78 }, { 283, 97 }, { 317, 122 } }
M.LAMP_OF = { shadow = 1, memo = 2, mailbox = 3, spot = 4 }
M.MEMO_ROWS47 = true -- xd47m
M.TXT = 23 -- the pages' heads and rows in font 0 (Dolphin p44 f601 / 1051 / 1451)
M.stats = {}

-- (pure) money with the game's thousands commas
function M.commas(n)
  local s = tostring(math.floor(tonumber(n) or 0))
  local neg = s:sub(1, 1) == "-"
  if neg then s = s:sub(2) end
  s = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
  return (neg and "-" or "") .. s
end

-- (pure) whether element k (index i) of window `win` shows on page `kind`, row data n rows, cursor sel
function M.showEl(win, i, e, kind, n, sel)
  if win == "title" then return (M.TITLE_KEEP[kind] or {})[i] ~= nil end
  if win == "memoGrid" then return M.GRID_KEEP[i] ~= nil end
  if win == "shadow" then
    if i >= 56 and i <= 65 then return false end -- the row bars: the chosen row's drawn by drawShadow
    if i == 70 or i == 71 then return n > 10 end -- the scroll arrows
    if i == 462 or i == 463 then return false end -- one sort mark (by POKeMON)
    return true
  end
  if win == "memoList" then
    if e.part == 381 then return M.MEMO_ROWS47 == true end -- the row bars: the chosen row is drawn green by M.bar (xd47m: MEMO_ROWS47 = all eight bars under it, Dolphin f1051's row lines)
    if i == 220 or i == 221 then return n > 8 end
    if i == 218 then return false end -- the left fill: the grid sits on the device's screen (Dolphin f1051)
    return true
  end
  if win == "mailbox" then
    if i >= 129 and i <= 133 then return i - 128 == sel and n > 0 end
    if i == 139 or i == 140 then return n > 5 end
    return true
  end
  return true
end

function M.inst(p, key)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(p.f and p.f.cache)
  if not doc then return nil end
  p.win46 = p.win46 or {}
  if p.win46[key] == nil then p.win46[key] = W.open(doc, M.WIN[key], { anim = false }) or false end
  return p.win46[key] or nil
end

-- the device behind a sub-page: clip 6 played into its end
function M.drawDevicePage(p, L, ox, oy, s)
  local P = require("src.xd.XdPda")
  if not (p.dev and p.drawDevice44) then return false end
  local pg = p.page
  local now = love.timer.getTime()
  pg.t46 = pg.t46 or now
  local k = math.min(1, (now - pg.t46) / M.ZOOM)
  local keep = P.DEV44
  local d = {}
  for a, b in pairs(M.DEV_PAGE) do d[a] = b end
  local FA = require("src.colosseum.field.FieldActor")
  local clip = FA.clip(p.dev.m, d.clip)
  local n = clip and math.max(0, (clip.frames or 1) - 1) or 0
  d.frame = n * k
  P.DEV44 = d
  local ok = pcall(p.drawDevice44, p, L, ox, oy, s)
  P.DEV44 = keep
  M.stats.page = (M.stats.page or 0) + 1
  return ok, k
end

local function fill(ox, oy, s, x, y, w, h, a)
  local g = love.graphics
  g.setColor(M.FILL[1] / 255, M.FILL[2] / 255, M.FILL[3] / 255, (204 / 255) * a)
  g.rectangle("fill", ox + x * s, oy + y * s, math.abs(w) * s, math.abs(h) * s)
end

-- one window drawn with the page's rules; texts(el, x, y, w, h, a) for its text slots
local function drawWin(p, key, kind, ox, oy, s, alpha, n, sel, texts)
  local W = require("src.xd.Xd21Win")
  local inst = M.inst(p, key)
  if not inst then return false end
  inst.obj.col[4] = math.floor(255 * alpha)
  W.clock(inst, love.timer.getTime())
  W.draw(p.f, inst, ox, oy, s, {
    show = function(el) return M.showEl(key, el.i, el.e, kind, n, sel) end,
    text = function(el, x, y, w, h, a) if texts then texts(el, x, y, w, h, a) end end,
    other = function(el, x, y, w, h, a)
      if el.e.part == 0 and (el.e.alpha or 255) == 204 then fill(ox, oy, s, x, y, w, h, a) return end
      if texts then texts(el, x, y, w, h, a) end
    end })
  return inst
end

local function tx(p, t, ox, oy, s, x, y, size, col, a, align, w)
  local c = { col[1], col[2], col[3], (col[4] or 1) * a }
  if align and w then
    local ui = p:xui()
    if ui then
      local id = size >= 20 and 0 or 1
      local tw = ui.g:textWidth(id, t) * size / (id == 0 and 22 or 18)
      if tw > w then size = size * w / tw; tw = w end -- squeezed into its slot (a long place name)
      if align == "right" then x = x + w - tw elseif align == "center" then x = x + (w - tw) / 2 end
    end
  end
  p:tx(t, ox + x * s, oy + y * s, size * s, c)
end

-- a Shadow POKeMON's party / box record (for its heart gauge)
function M.memberOf(st, id)
  for _, m in ipairs(st.party or {}) do if m.shadow == id or m.shadowId == id then return m end end
  for _, box in ipairs(st.boxes or {}) do for _, m in pairs(box) do if type(m) == "table" and (m.shadow == id or m.shadowId == id) then return m end end end
  return nil
end

-- the heart gauge: five bars, the open ones purple (RECONSTRUCTED drawing; the level = Xd20Menu.heartLevel)
local function gauge(ox, oy, s, x, y, lv, a)
  local g = love.graphics
  for i = 1, 5 do
    local on = lv > 0 and lv < 6 and i <= 6 - lv
    if lv >= 6 then on = false end
    if on then g.setColor(0.62, 0.22, 0.78, a) else g.setColor(0.12, 0.2, 0.24, a) end
    g.rectangle("fill", ox + (x + (i - 1) * 30) * s, oy + (y + 3) * s, 26 * s, 12 * s)
  end
end

function M.drawShadow(p, ox, oy, s, a)
  local list = p:shadowRows()
  local sel = p.page.sel or 1
  local X20 = require("src.xd.Xd20Menu")
  local XD = require("src.xd.Xd20MenuData")
  p.rects = {}
  drawWin(p, "shadow", "shadow", ox, oy, s, a, #list, sel, function(el, x, y, w, h, al)
    local e = el.e
    if e.text == 15366 then tx(p, p:msg(e.text), ox, oy, s, x, y, M.TXT, M.SORT, al)
    elseif e.text == 15367 or e.text == 15368 then tx(p, p:msg(e.text), ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al) end
    if el.i == 75 then -- the rows (the name slot's place, pitch 23)
      local first = math.max(1, sel - 9)
      for r = first, math.min(#list, first + 9) do
        local row = list[r]
        local yy = 167 + (r - first) * 23
        if r == sel then local W = require("src.xd.Xd21Win"); W.drawPart(p.f, W.doc(p.f.cache), 357, 58, yy - 3, 509, 24, { 255, 255, 255, 255 * al }, ox, oy, s) end -- the chosen row's green bar (Dolphin f601)
        tx(p, p:speciesName(row.r.species), ox, oy, s, 88, yy, M.TXT, { 1, 1, 1 }, al)
        local m = M.memberOf(p.st, row.id)
        local lv = row.r.purified and 0 or (m and X20.heartLevel(m.heart, m.heartMax)) or 1
        gauge(ox, oy, s, 248, yy, row.r.snagged and lv or 1, al)
        local place = row.r.room and XD.placeName(p.f, row.r.room) or ""
        tx(p, place, ox, oy, s, 448, yy, M.TXT, { 1, 1, 1 }, al, "left", 114)
        p.rects[r] = { x = ox + 58 * s, y = oy + (164 + (r - first) * 23) * s, w = 509 * s, h = 23 * s }
      end
    end
  end)
end

function M.drawMemo(p, ox, oy, s, a)
  local list = p:memoRows()
  local sel = p.page.sel or 1
  pcall(require("src.xd.Xd47Pda").dimGrid, M.inst(p, "memoGrid")) -- xd47m: the grid at Dolphin f1051's brightness
  drawWin(p, "memoGrid", "memo", ox, oy, s, a, #list, sel, function(el, x, y, w, h, al)
    if el.e.text == 15199 then tx(p, (p:msg(15199):gsub("\0014", "")) .. #list, ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al, "center", w) end
  end)
  -- the chosen species' model on the grid (the summary's viewer, Xd11Summary.drawModel)
  local sp = list[sel]
  if sp and a > 0.5 then
    p._bag46 = p._bag46 or { f = p.f }
    pcall(require("src.xd.Xd11Summary").drawModel, p._bag46, { species = sp }, ox + 60 * s, oy + 130 * s, 250 * s, 240 * s)
  end
  p.rects = {}
  local first = math.max(1, sel - 7)
  local inst = drawWin(p, "memoList", "memo", ox, oy, s, a, #list, sel, function(el, x, y, w, h, al)
    if el.i == 241 then
      for r = first, math.min(#list, first + 7) do
        local yy = 147 + (r - first) * 27
        if r == sel then
          local W = require("src.xd.Xd21Win")
          W.drawPart(p.f, W.doc(p.f.cache), 357, 346, yy - 5, 221, 28, { 255, 255, 255, 255 * al }, ox, oy, s)
        end
        tx(p, p:speciesName(list[r]), ox, oy, s, 374, yy, M.TXT, { 1, 1, 1 }, al)
        p.rects[r] = { x = ox + 346 * s, y = oy + (yy - 5) * s, w = 221 * s, h = 27 * s }
      end
    end
  end)
  if inst then require("src.xd.Xd21Win").setCursor(inst, math.max(1, sel - first + 1)) end
end

function M.drawMailbox(p, ox, oy, s, a)
  local list = p:mails()
  local pg = p.page
  local sel = pg.sel or 1
  p.rects = {}
  if pg.reading then
    local m = pg.reading
    drawWin(p, "mail", "mail", ox, oy, s, a, 1, 1, function(el, x, y, w, h, al)
      if el.i == 172 then tx(p, m.subject or "", ox, oy, s, x, y, M.TXT, M.SORT, al) end
      if el.i == 171 then tx(p, m.from or "", ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al) end
      if el.i == 170 then
        local body = p:anyText(m.body) or ""
        local ui = p:xui()
        local lines = {}
        for para in (body .. "\n"):gmatch("(.-)\n") do
          local ws = ui and ui.g:wrap(1, para, w) or { para }
          if #ws == 0 then lines[#lines + 1] = "" end
          for _, l in ipairs(ws) do lines[#lines + 1] = l end
        end
        for i, l in ipairs(lines) do if (i - 1) * 21 < h then tx(p, l, ox, oy, s, x, y + (i - 1) * 21, M.TXT, { 1, 1, 1 }, al) end end
      end
    end)
    return
  end
  local first = math.max(1, sel - 4)
  local inst = drawWin(p, "mailbox", "mailbox", ox, oy, s, a, #list, sel - first + 1, function(el, x, y, w, h, al)
    local e = el.e
    if e.text == 15176 then tx(p, p:msg(e.text), ox, oy, s, x, y, M.TXT, M.SORT, al) end
    if e.text == 15175 then tx(p, p:msg(e.text), ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al) end
    if el.i == 151 then -- the rows: subject, then sender (pitch 46)
      for r = first, math.min(#list, first + 4) do
        local m = list[r]
        local yy = 172 + (r - first) * 46
        tx(p, m.subject or "", ox, oy, s, 122, yy - 3, M.TXT, m.rec and m.rec.new and M.SORT or { 1, 1, 1 }, al)
        tx(p, m.from or "", ox, oy, s, 122, yy + 21, 18, { 0.75, 0.9, 0.9 }, al)
        p.rects[r] = { x = ox + 58 * s, y = oy + (168 + (r - first) * 46) * s, w = 509 * s, h = 46 * s }
      end
    end
  end)
  if inst and #list > 0 then require("src.xd.Xd21Win").setCursor(inst, sel - first + 1) end
end

-- a sub-page (XdPda:draw calls this first); true = drawn
function M.drawPage(p, L)
  if not M.ON or not p.page then return false end
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  local g = love.graphics
  local v = L.view
  g.setColor(0, 0, 0, 1); g.rectangle("fill", v.x, v.y, v.w, v.h)
  local ok, k = M.drawDevicePage(p, L, ox, oy, s)
  if not ok then return false end
  local a = math.max(0, math.min(1, (k - 0.6) / 0.4))
  if M.ON46WIN == false then return true end -- (harness: the device alone)
  local kind = p.page.kind
  drawWin(p, "title", kind, ox, oy, s, a, 0, 0, function(el, x, y, w, h, al)
    if el.e.text == 15185 or el.e.text == 15224 then tx(p, p:msg(el.e.text), ox, oy, s, x, y - 3, 16, { 1, 1, 1 }, al) end
  end)
  if kind == "shadow" then M.drawShadow(p, ox, oy, s, a)
  elseif kind == "memo" then M.drawMemo(p, ox, oy, s, a)
  else M.drawMailbox(p, ox, oy, s, a) end
  M.stats.kind = kind
  if p.fadeOut then p:fadeOut(L) end
  g.setColor(1, 1, 1, 1)
  return true
end

-- the top page's lit lamp (the chosen row's), additive green over the device's lamp
function M.drawLamp(p, ox, oy, s, row)
  local k = M.LAMP_OF[row or ""]
  local c = k and M.LAMPS[k]
  if not c then return false end
  do local ok47, d47 = pcall(require("src.xd.Xd47Pda").drawLamp, p, ox, oy, s, k); if ok47 and d47 then M.stats.lamp = k; return true end; M.err47 = not ok47 and d47 or nil end -- xd47m: the whole cap lit (part 15 through the stencil)
  local g = love.graphics
  g.push("all")
  g.setBlendMode("add")
  for i, r in ipairs({ 13, 10, 7 }) do
    g.setColor(0.05, 0.42 + 0.12 * i, 0.05, 1)
    g.ellipse("fill", ox + c[1] * s, oy + c[2] * s, r * s, (r - 2) * s)
  end
  g.pop()
  M.stats.lamp = k
  return true
end

return M
