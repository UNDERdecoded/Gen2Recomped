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
local function drawWin(p, key, kind, ox, oy, s, alpha, n, sel, texts, show2) -- xdnat14: show2 = a page's own element rule
  local W = require("src.xd.Xd21Win")
  local inst = M.inst(p, key)
  if not inst then return false end
  inst.obj.col[4] = math.floor(255 * alpha)
  W.clock(inst, love.timer.getTime())
  W.draw(p.f, inst, ox, oy, s, {
    show = function(el) if show2 then return show2(el) end return M.showEl(key, el.i, el.e, kind, n, sel) end, -- xdnat14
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

-- xdnat14: the Shadow Monitor's columns and its detail page (window 0x75) as start.dol draws them (GC-SAVES-11 states:
-- 1 spotted, 2 met in battle, 3 snagged, 4 purified; XdPda.shadowState).
--   HEART GAUGE 0x80050A1C: state 3 = the gauge (0x74 element 0x4A), state 4 = msg 15371 "Purified", 1 / 2 = nothing.
--   LOCATION 0x80050B30 / 0x80050BD0: states 3-4 only, the record's place code (0x8014B1C8): 1 Party 15372, 2 PC \1/
--     15374 (var 0x2F = box + 1), 3 SET \1/ 15373, 4 Day Care 15226, 5-6 Gone 15375; 0 / states 1-2 = nothing.
--     PORT: the code from where the member is (party / box); not found = nothing.
--   0x75 (callbacks 0x8004FB68, element index - 97 -> 0x8032EC48): 104 model 0x80050210, 109 name 0x80050688,
--     108 gender 0x80050700, 107 "LOCATION", 106 the place code 0x800505EC, 103 the gauge cell (0x80050A1C), 98 the
--     purified mark (shown at state 4, 0x8005046C), 105 the line 0x800504D8 (XdPda:shadowDetail).
-- XDNAT14PDA=0 = before (gauge for every row, the spotted room in LOCATION, no detail page).
M.NAT14 = os.getenv("XDNAT14PDA") ~= "0" -- xdnat14
M.PURIFIED = { 0.93, 0.3, 0.24 } -- xdnat14: the "Purified" cells (gcsave11 Dolphin sheet ~ (236, 76, 60))
M.WIN.shadowDetail = 0x75 -- xdnat14
M.TITLE_KEEP.shadowDetail = { [16] = 1, [17] = 1, [18] = 1, [19] = 1, [20] = 1, [21] = 1, [22] = 1 } -- xdnat14: no L / R SORT (Dolphin s11 detail)

-- xdnat16: THE YELLOW "NEW" NAME. The list row's name (0x80051300) is drawn in 0xD5AA33 when 0x8014B124 (record byte 1
-- bit 0x20) is set, else white. The bit is SET (0x8014B114 (r, 1)) at every record update - spotted 0x8014C2D0, met /
-- snagged in battle 0x8006B9FC / 0x8006BA90, purified 0x801C8B48 (state 4), 0x801B893C (room 0xB5) - and CLEARED when
-- the player opens that row's page (0x8005102C after the list's A choice; 0x800501F8 the same for the cursor row).
-- PORT (RECONSTRUCTED: the port's records keep no such bit): a row is new while its state (XdPda.shadowState) differs
-- from the state it had when its page was last opened (r.viewed16). XDNAT16NEW=0 = before (white names).
M.NAT16NEW = os.getenv("XDNAT16NEW") ~= "0" -- xdnat16
M.NEW_COL = { 0xD5 / 255, 0xAA / 255, 0x33 / 255 } -- xdnat16: 0x80051318 lis 0xD5AA + 0x3300
function M.isNew(r) -- xdnat16
  if type(r) ~= "table" then return false end
  return require("src.xd.XdPda").shadowState(r) ~= r.viewed16
end
function M.markViewed(st, r) -- xdnat16: 0x8005102C (the page opened)
  if type(r) ~= "table" then return end
  local v = require("src.xd.XdPda").shadowState(r)
  if r.viewed16 ~= v then r.viewed16 = v; if type(st) == "table" then st.dirty = true end end
end

-- xdnat16: THE RECORD PAGE'S MODEL (element 104). The viewer (window inst +0xC8) is fed by 0x8004FDF0 -> 0x8005092C:
-- a scratch POKeMON at inst +4 of the record's species, level 10 (0x801413A4), the record's personality (0x8014B29C ->
-- 0x80141540), and its Shadow id (0x80145254 (pkm, 0x80050D6C(row))) unless the record is purified (0x8014B058 =
-- state 4 -> id 0) - so every state 1-3 row is drawn as a Shadow POKeMON (the purple aura; Dolphin s11: the
-- unsnagged SPHEAL / VULPIX). PORT: Xd11Summary.drawModel's own Shadow rule (aura; an unpurified LUGIA = pkx_darklugia).
-- XDNAT16NEW=0 also turns this off (species only, as before).
function M.viewerMon(row, st) -- xdnat16
  local r = row and row.r or {}
  local mon = { species = r.species, level = 10 }
  if M.NAT16NEW and (st or require("src.xd.XdPda").shadowState(r)) < 4 then mon.shadow = row.id end
  return mon
end
M.PAGE_ZOOM = 0.85 -- xdnat17: 0x800502A0 lfs f1, r2-0x79C8 (0.85) -> 0x801123C0 = the record page viewer's zoom (+0x7C)

function M.gaugeCell(p, row, m, ox, oy, s, x, y, al) -- xdnat14
  local st = require("src.xd.XdPda").shadowState(row.r)
  if st == 3 then gauge(ox, oy, s, x, y, m and require("src.xd.Xd20Menu").heartLevel(m.heart, m.heartMax) or 1, al)
  elseif st == 4 then tx(p, p:msg(15371), ox, oy, s, x, y, M.TXT, M.PURIFIED, al) end
end

function M.whereText(p, row, m) -- xdnat14: the LOCATION cell
  if require("src.xd.XdPda").shadowState(row.r) < 3 or not m then return "" end
  for _, pm in ipairs(p.st.party or {}) do if pm == m then return p:msg(15372) end end
  for bi, box in ipairs(p.st.boxes or {}) do
    for _, bm in pairs(box) do if bm == m then return ((p.text and p.text[15374] or "PC \1/"):gsub("\1/", tostring(bi)):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end end
  end
  return ""
end

-- xdnat15: element 108 (0x80050700): the record's gender - a scratch POKeMON of the record's species (+0x1A) made with
-- the record's personality (+0x24, 0x8014B29C -> 0x80141540), its gender (0x80140AC0): 0 -> msg 0x9C5 (male mark),
-- 1 -> 0x9C6 (female mark), 2 (none) / 0x80 -> nothing; room 0xB5 (download) + none -> 0x9C7. PORT: the member's own
-- gender when it is kept (Xd20Menu), else the species' ratio (255 none / 254 female / 0 male), else a low personality
-- byte rolled once and kept on the record (r.pidLo; RECONSTRUCTED: the port's records carry no personality). XDNAT15G=0 = before.
M.NAT15G = os.getenv("XDNAT15G") ~= "0" -- xdnat15
M.GENDER_COL = { m = { 0.3, 0.55, 1 }, f = { 0.93, 0.33, 0.4 } } -- xdnat15: Dolphin gcsave11 s11 detail (VULPIX / SPHEAL: a red female mark)
function M.genderOf(p, row, m) -- xdnat15: -> "m" / "f" / nil
  local r = row and row.r or {}
  if m and m.gender ~= nil then return m.gender or nil end
  local ratio
  pcall(function() local d = require("src.xd.XdBattle").data(p.f); local sp = d and d.xd and d.xd.species and d.xd.species[r.species]; ratio = sp and sp.r end)
  if ratio == nil or ratio == 255 then return nil end
  if ratio == 254 then return "f" elseif ratio == 0 then return "m" end
  if r.pidLo == nil then r.pidLo = love and love.math and love.math.random(0, 255) or math.random(0, 255); if p.st then p.st.dirty = true end end
  return (r.pidLo < ratio) and "f" or "m"
end

function M.drawShadowDetail(p, ox, oy, s, a, row) -- xdnat14: window 0x75
  local P = require("src.xd.XdPda")
  local m = M.memberOf(p.st, row.id)
  local st = P.shadowState(row.r)
  local id, vars = p:shadowDetail(row.r)
  local lines = {}
  for ln in (p:msg(id, vars) .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = ln end
  drawWin(p, "shadowDetail", "shadowDetail", ox, oy, s, a, 1, 1, function(el, x, y, w, h, al)
    local i = el.i
    if i == 107 then tx(p, p:msg(15368), ox, oy, s, x, y - 3, M.TXT, { 1, 1, 1 }, al)
    elseif i == 109 then tx(p, p:speciesName(row.r.species), ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al)
    elseif i == 108 and M.NAT15G then local gm = M.genderOf(p, row, m); if gm then tx(p, gm == "m" and "♂" or "♀", ox, oy, s, x, y, M.TXT, M.GENDER_COL[gm], al) end -- xdnat15: 0x80050700
    elseif i == 106 then tx(p, M.whereText(p, row, m), ox, oy, s, x, y, M.TXT, { 1, 1, 1 }, al)
    elseif i == 103 then M.gaugeCell(p, row, m, ox, oy, s, x, y, al)
    elseif i == 105 then for k, ln in ipairs(lines) do tx(p, ln, ox, oy, s, x + 4, y + 14 + (k - 1) * 30, M.TXT, { 1, 1, 1 }, al, "left", w - 8) end end
  end, function(el) -- the element rules of this page
    if el.i == 98 then return st == 4 end -- 0x8005046C: the purified mark
    if el.i == 97 then return false end
    return true
  end)
  if a > 0.5 then -- the model in its frame (element 104), as the memo's viewer (over the frame's fill)
    p._bag46 = p._bag46 or { f = p.f }
    pcall(require("src.xd.Xd11Summary").drawModel, p._bag46, M.viewerMon(row, st), ox + 52 * s, oy + 135 * s, 269 * s, 127 * s, M.PAGE_ZOOM) -- xdnat16: 0x8005092C's scratch POKeMON (was { species }); xdnat17: + the viewer's zoom
  end
  p.rects = {}
  M.stats.detail = (M.stats.detail or 0) + 1
end

function M.drawShadow(p, ox, oy, s, a)
  local list = p:shadowRows()
  local sel = p.page.sel or 1
  if M.NAT14 and p.page.detail and list[sel] then return M.drawShadowDetail(p, ox, oy, s, a, list[sel]) end -- xdnat14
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
        tx(p, p:speciesName(row.r.species), ox, oy, s, 88, yy, M.TXT, (M.NAT16NEW and M.isNew(row.r)) and M.NEW_COL or { 1, 1, 1 }, al) -- xdnat16: 0x80051308 the "new" name colour
        local m = M.memberOf(p.st, row.id)
        if M.NAT14 then M.gaugeCell(p, row, m, ox, oy, s, 248, yy, al); tx(p, M.whereText(p, row, m), ox, oy, s, 448, yy, M.TXT, { 1, 1, 1 }, al, "left", 114) -- xdnat14: 0x80050A1C / 0x80050B30
        else
        local lv = row.r.purified and 0 or (m and X20.heartLevel(m.heart, m.heartMax)) or 1
        gauge(ox, oy, s, 248, yy, row.r.snagged and lv or 1, al)
        local place = row.r.room and XD.placeName(p.f, row.r.room) or ""
        if type(row.r.room) == "number" then place = require("src.xd.XdPda").spotPlace(p.f, row.r.room) end -- xdnat12: a floor id (save +0x16) -> its place name
        tx(p, place, ox, oy, s, 448, yy, M.TXT, { 1, 1, 1 }, al, "left", 114)
        end -- xdnat14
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
  local tkind = (M.NAT14 and kind == "shadow" and p.page.detail) and "shadowDetail" or kind -- xdnat14: the detail page's title bar (no SORT)
  drawWin(p, "title", tkind, ox, oy, s, a, 0, 0, function(el, x, y, w, h, al)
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
