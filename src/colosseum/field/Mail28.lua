-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA'S E-MAIL PAGE IN THE GAME'S OWN WINDOWS, THE ARRIVAL NOTICE, THE
-- AUTOMATIC MAILS (round 28). Over field/Mail27 (which keeps the received
-- list, the read flags and the world map rule).
--
-- FROM THE GAME'S CODE (start.dol):
--   * the e-mail page (0x8004C120, the P*DA's third choice) runs window 0x73
--     (the list: 0x8004D34C) and, on A, window 0x74 (one mail: 0x8004D9C0);
--     X runs 0x75 (Sort: Newest / Oldest / Sender / Subject / Cancel), Y runs
--     0x76 (Alert Tone: the tone rows + Cancel). All their elements (frames,
--     row bars, icons, captions) are the window rows on the disc.
--   * window 0x73's ten rows (25 units apart from y 154): the left text
--     column (0x8004C8AC) is the row's +0x10 message, the right one
--     (0x8004C6C0) its +0x0C; the bar under the cursor row (0x8004C5B0); one
--     of two envelope icons by the mail's READ bit (block 10 +0x402,
--     0x801D1B78; cleared when the mail arrives: 0x801D1D58, set when it is
--     read: 0x801D1C20): the window's first ten icon rows while it is clear
--     (unread: 0x8004CDD8), the next ten once set (0x8004CC38); a small mark when the row has an
--     attachment word (+0x18, 0x8004CA98); "page / pages" top right
--     (0x8004C36C: the page + 1, 0x8004C2D8: max(1, (count + 9) / 10)) in RGB
--     230, 110, 0; the title line (0x8004C3E4) = the sort's name (14012 +
--     the save's sort byte, block 10 +0x442) and message 14017.
--   * window 0x74: +0x10 at the top line (0x8004D760), +0x0C under it
--     (0x8004D6F0), the body +0x14 from the element at 88, 183
--     (0x8004D6AC); "Picture" only for a mail with an attachment
--     (0x8004D590); L / R read the previous / next mail (0x8004D760: the read
--     function 0x801D228C, sound 0x23).
--   * the order (0x8004BFB0 by the sort byte): 0 newest first, 1 as received,
--     2 / 3 sorted (0x800CA620) by the +0x0C / +0x10 text (0x8004BF20 /
--     0x8004BE90: the strings compared, equal ones newest first).
--   * THE ARRIVAL NOTICE (0x801D2404, run every frame by the window code
--     0x801028B0): for 600 frames the picture common.fsys MENU_044 (resource
--     0x0C881200) is drawn at 21, 37 at its own size, shown 30 frames of every
--     60; the controller rumbles for the first 180 frames (when the option
--     allows: 0x80135168 (0, 9)); the tone row's sound (Mail28Import) plays
--     once. Opening the field menu ends it (0x801D23C0 from 0x8000D710).
--   * THE AUTOMATIC MAILS (0x801D29D8, a frame task registered by 0x801D2B08):
--     a mail not yet received arrives when a random float [0, 1) is below
--     row +0x06 / 64000, its comparison (+0x01: 0 =, 1 >, 2 <, 3 >=, 4 <=,
--     5 ~=, 6 always) of block 10 +0x444 (set to a read mail's +0x08 unless
--     0xFFFF: 0x801D228C) against +0x04 holds, and its kind (+0x00: 0 always,
--     1 a flag (+0x1C), 2 a common-script function) allows. Every row of the
--     USA disc has +0x06 = 0: no mail ever arrives by itself there (the
--     other caller, 0x801D216C with -1, is reached from no code).
-- RECONSTRUCTED: the keys for X / Y / L / R on a keyboard (1, 2, Q / pageup,
-- E / pagedown), the texts compared without their control codes, the tone menu's preview, the notice's fade (none: on /
-- off), the sort / tone kept in colosseum_mail28.lua beside the field save.

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")
local M27 = require("src.colosseum.field.Mail27")

local M = {}
M.DATA = "data/generated/colosseum_mail28.lua"
M.SAVE_FILE = "colosseum_mail28.lua"
M.LIST, M.VIEW, M.SORTWIN, M.TONEWIN = 0x73, 0x74, 0x75, 0x76
M.ROWS = 10
M.ROW_Y0, M.ROW_DY = 154, 25
M.SORT_NAMES = { 14012, 14013, 14014, 14015 }  -- Newest / Oldest / Sender / Subject (14012 + sort)
M.ORDER_SUFFIX = 14017                          -- " Order" (0x36C1)
M.SORT_CANCEL = 14053
M.TONE_CANCEL = 14029
M.PAGE_COLOR = { 230 / 255, 110 / 255, 0, 1 }   -- 0x8004C36C / 0x8004C2D8: 0xE66E00
M.WHITE = { 1, 1, 1, 1 }
M.NOTICE_FRAMES, M.NOTICE_RUMBLE, M.NOTICE_PERIOD, M.NOTICE_ON = 600, 180, 60, 30
M.NOTICE_X, M.NOTICE_Y, M.NOTICE_TEX = 21, 37, "MENU_044"
M.NOTICE_RUMBLE_STRENGTH = 0.6                   -- reconstructed (the pad's motor is on / off)
M.SOUND_MOVE, M.SOUND_PICK = 0x23, 0x24
M.AUTO_SCALE = 64000                             -- row +0x06 / 64000 per check (0x801D2764)
M.stats = { pages = 0, views = 0, sorts = 0, tones = 0, notices = 0, autoChecks = 0, autoArrived = 0, prevNext = 0 }

-- ---- data ---------------------------------------------------------------------------------
local docCache = setmetatable({}, { __mode = "k" })
function M.doc(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = docCache[cache]
  if d == nil then
    local ok, v = pcall(function() return cache:loadLua(M.DATA) end)
    d = ok and type(v) == "table" and v or false
    docCache[cache] = d
  end
  return d or nil
end

-- the page's own settings (block 10 +0x442 sort, +0x443 tone, +0x444 the chain value)
function M.settings(f)
  if not f then return { sort = 0, tone = 0, chain = 0 } end
  if f.mail28 then return f.mail28 end
  local st = { sort = 0, tone = 0, chain = 0 }
  local hasSave = love and love.filesystem and love.filesystem.getInfo
    and love.filesystem.getInfo(require("src.colosseum.field.FieldShop").SAVE_FILE) ~= nil
  if hasSave then
    local ok, src = pcall(love.filesystem.read, M.SAVE_FILE)
    if ok and type(src) == "string" then
      local chunk = loadstring(src)
      if chunk then
        setfenv(chunk, {})
        local ok2, v = pcall(chunk)
        if ok2 and type(v) == "table" then
          for k in pairs(st) do if type(v[k]) == "number" then st[k] = v[k] end end
        end
      end
    end
  end
  f.mail28 = st
  return st
end

function M.save(f)
  local st = f and f.mail28
  if not (st and love and love.filesystem) then return false end
  return pcall(love.filesystem.write, M.SAVE_FILE, ("return { sort = %d, tone = %d, chain = %d }\n"):format(st.sort, st.tone, st.chain))
end

-- ---- the list's order ----------------------------------------------------------------------
-- ids in the page's order for sort s (0 newest, 1 oldest, 2 sender, 3 subject)
function M.ordered(st, s, keyOf)
  local list = {}
  for _, id in ipairs(st and st.list or {}) do list[#list + 1] = id end
  if s == 1 then return list end
  local rev = {}
  for i = #list, 1, -1 do rev[#rev + 1] = list[i] end
  if s == 0 or not keyOf then return rev end
  local pos = {}
  for i, id in ipairs(rev) do pos[id] = i end
  table.sort(rev, function(a, b)
    local ka, kb = keyOf(a, s) or "", keyOf(b, s) or ""
    if ka ~= kb then return ka < kb end
    return pos[a] < pos[b] -- newest first among equals
  end)
  return rev
end

function M.pages(n) return math.max(1, math.floor((n + 9) / 10)) end

-- ---- the automatic mails (0x801D2764), the arrival (0x801D2080 + notice) ----------------------
function M.cmp(kind, x, op)
  if kind == 0 then return x == op
  elseif kind == 1 then return x > op
  elseif kind == 2 then return x < op
  elseif kind == 3 then return x >= op
  elseif kind == 4 then return x <= op
  elseif kind == 5 then return x ~= op
  elseif kind == 6 then return true end
  return false
end

-- one mail row's test with the random float r (0x801D2764); flagTest(id) answers kind 1
function M.autoDue(row, chain, r, flagTest)
  if not row then return false end
  local d = row.b
  if not d or d == 0xFFFF then return false end
  if not (r < d / M.AUTO_SCALE) then return false end
  if not row.cmp or row.cmp == 0xFF then return false end
  if not row.a or row.a == 0xFFFF then return false end
  if not M.cmp(row.cmp, chain or 0, row.a) then return false end
  local k = row.cond
  if k == 0 then return true end
  if k == 1 then
    local fl = row.w1c
    if not fl or fl == 0xFFFFFFFF then return false end
    return flagTest and flagTest(fl) and true or false
  end
  return false -- kind 2 runs a common-script function (not run by the port); others never
end

-- every frame on the field: the task's pass over the mails (0x801D29D8)
function M.autoCheck(f, rand)
  local d = M27.doc(f)
  if not (d and d.mails) then return 0 end
  local st = M27.state(f)
  local set = M.settings(f)
  local n = 0
  M.stats.autoChecks = M.stats.autoChecks + 1
  for id, row in pairs(d.mails) do
    if not M27.has(st, id) then
      local r = rand and rand() or M.random()
      if M.autoDue(row, set.chain, r, function(fl) return f.flags and f.flags:test(fl) end) then
        if M27.receive(f, id) then n = n + 1 end
      end
    end
  end
  if n > 0 then M.stats.autoArrived = M.stats.autoArrived + n end
  return n
end

-- the task's own random numbers (the game's LCG 0x801ADC7C is not ported: a private generator,
-- so the battles' random numbers are not drawn from)
function M.random()
  if not M.rng then M.rng = love.math.newRandomGenerator(os.time()) end
  return M.rng:random()
end

function M.tone(f, k)
  local d = M.doc(f)
  return d and d.tones and d.tones[(k or 0) + 1]
end

-- the arrival notice starts (one at a time)
function M.notify(f)
  if not f or (f.mailNotice28 and f.mailNotice28.t < M.NOTICE_FRAMES) then return false end
  local set = M.settings(f)
  local tn = M.tone(f, set.tone)
  f.mailNotice28 = { t = 0, sound = tn and tn.sound }
  M.stats.notices = M.stats.notices + 1
  if tn and tn.sound then M.playTone(f, tn.sound) end
  return true
end

-- the tone: an effect row plays as an effect; a song row (the USA tones are) is requested as
-- music and the room's song comes back when the notice ends (RECONSTRUCTED: the game streams the
-- tone on its own channel, 0x800F9418 / 0x801654E0; the port plays one song at a time)
function M.playTone(f, id)
  pcall(function()
    local A = require("src.colosseum.ColosseumAudio")
    A.attach(f.cache)
    local d = A.index()
    local row = d and d.ids and d.ids[id]
    if row and row.f < 0x80 then
      local S14 = require("src.colosseum.field.FieldSound14")
      f.mailTone28 = { room = S14.lastMusic }
      require("src.colosseum.ColosseumMusic").request(id, 0, 127, f.cache)
    else
      A.play(id, f.cache)
    end
  end)
end

function M.toneDone(f)
  local t = f and f.mailTone28
  if not t then return end
  f.mailTone28 = nil
  if t.room then pcall(function() require("src.colosseum.ColosseumMusic").request(t.room, 0, 127, f.cache) end) end
end

local function rumble(on)
  pcall(function()
    local js = love.joystick and love.joystick.getJoysticks()
    local j = js and js[1]
    if j and j.isVibrationSupported and j:isVibrationSupported() then
      local v = on and M.NOTICE_RUMBLE_STRENGTH or 0
      j:setVibration(v, v)
    end
  end)
end

function M.noticeStep(f, frames)
  local nt = f and f.mailNotice28
  if not nt or nt.t >= M.NOTICE_FRAMES then return end
  local was = nt.t
  nt.t = nt.t + (frames or 1)
  if was < M.NOTICE_RUMBLE and nt.t >= M.NOTICE_RUMBLE then rumble(false)
  elseif was == 0 then rumble(true) end
  if nt.t >= M.NOTICE_FRAMES then M.toneDone(f) end
end

function M.noticeEnd(f)
  local nt = f and f.mailNotice28
  if nt and nt.t < M.NOTICE_FRAMES then
    if nt.t < M.NOTICE_RUMBLE then rumble(false) end
    nt.t = M.NOTICE_FRAMES
    M.toneDone(f)
  end
end

function M.noticeShown(f)
  local nt = f and f.mailNotice28
  return nt ~= nil and nt.t < M.NOTICE_FRAMES and (nt.t % M.NOTICE_PERIOD) < M.NOTICE_ON
end

-- ---- drawing helpers ---------------------------------------------------------------------
-- one element's sprite (s, else s2) over its rectangle; a negative width / height mirrors it
local function drawEl(W, ui, e, a, winTex, dx, dy, color, winId)
  local s = (e.s and e.s > 0) and e.s or e.s2
  -- a sprite whose rectangle does not fit its texture borrows the window's atlas (FieldPdaScreen)
  if winId and s and s > 0 then
    local ok, s2 = pcall(require("src.colosseum.field.FieldPdaScreen").fitSprite, W, ui, winId, s)
    if ok and s2 then s = s2 end
  end
  local tex, sp = W:sprite(s, winTex)
  local g = love.graphics
  if s and s > 0 and not sp and e.w >= 640 and e.h >= 480 then
    -- a full-screen row whose sprite is a fill (no picture): the dim behind a choice window
    g.setColor(0, 0, 0, a * (e.a or 255) / 255)
    g.rectangle("fill", e.x - 2000, e.y - 2000, e.w + 4000, e.h + 4000) -- (past the 640 x 480 frame on wide screens)
    return
  end
  if not (tex and sp) or e.w == 0 or e.h == 0 then return end
  local c = color or M.WHITE
  g.setColor(c[1], c[2], c[3], (c[4] or 1) * a * (e.a or 255) / 255)
  local aw, ah = math.abs(e.w), math.abs(e.h)
  local x, y = e.x + (dx or 0), e.y + (dy or 0)
  g.push()
  g.translate(x + (e.w < 0 and aw or 0), y + (e.h < 0 and ah or 0))
  g.scale(e.w < 0 and -1 or 1, e.h < 0 and -1 or 1)
  ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, aw, ah)
  g.pop()
end

-- a text in its element's box; wider than the box, it is narrowed to fit (RECONSTRUCTED: the
-- messages' own font byte, code 0x07, is not kept by the cache)
local function textIn(ui, e, s, a, color, align, font)
  if not s or s == "" then return end
  local f = font or 1
  local th = ui:lineHeight(f)
  local c = color or M.WHITE
  local bw = math.abs(e.w)
  local tw = ui:textWidth(f, s)
  local opts = { color = { c[1], c[2], c[3], (c[4] or 1) * a }, align = align, w = bw }
  if tw > bw and bw > 0 then
    local k = bw / tw
    local g = love.graphics
    g.push()
    g.translate(e.x, e.y + (e.h - th) / 2)
    g.scale(k, 1)
    opts.w = tw
    ui:text(f, s, 0, 0, opts)
    g.pop()
    return
  end
  ui:text(f, s, e.x, e.y + (e.h - th) / 2, opts)
end

-- the rows of a window by kind: { bars, cursor, icon1, icon2, marks, left, right } sorted by y (top first)
local function rowsOf(W, id)
  local out = {}
  for _, el in ipairs(W:elements(id)) do out[#out + 1] = el end
  return out
end

local function byY(list) table.sort(list, function(a, b) return a.e.y < b.e.y end); return list end

-- window 0x73's parts by their sprite rows / rectangles (the elements' order on the disc)
function M.listParts(W)
  local P = { bars = {}, cursor = {}, read = {}, unread = {}, marks = {}, left = {}, right = {}, arrows = {}, frame = {}, page = {}, title = nil, buttons = {}, pressed = {} }
  for _, el in ipairs(rowsOf(W, M.LIST)) do
    local e = el.e
    local ys = e.y >= M.ROW_Y0 - 2 and e.y <= M.ROW_Y0 + M.ROW_DY * (M.ROWS - 1) + 10
    if e.s == 0 and e.m == 0 and e.cb and ys and e.w == 180 then P.left[#P.left + 1] = el
    elseif e.s == 0 and e.m == 0 and e.cb and ys and e.w == 270 then P.right[#P.right + 1] = el
    elseif e.s == 0 and e.m == 0 and e.cb and e.y < 110 and e.w == 23 then P.page[#P.page + 1] = el
    elseif e.s == 0 and e.m == 0 and e.cb and e.y < 110 then P.title = el
    elseif e.s > 0 and e.cb and e.w == 543 then P.cursor[#P.cursor + 1] = el
    elseif e.s > 0 and e.cb and ys and e.w == 48 then
      -- two icons per row: the first sprite row met is one kind, the other the second
      -- the first ten (0x8004CDD8) are shown while the read bit is clear, the next ten once it is set
      P.iconA = P.iconA or e.s
      if e.s == P.iconA then P.unread[#P.unread + 1] = el else P.read[#P.read + 1] = el end
    elseif e.s > 0 and e.cb and ys and e.w == 14 then P.marks[#P.marks + 1] = el
    elseif e.s > 0 and e.cb and e.h == 25 and e.y > 200 and e.y < 300 then P.arrows[#P.arrows + 1] = el
    elseif e.s > 0 and e.cb and e.y > 410 then P.pressed[#P.pressed + 1] = el
    elseif e.s > 0 and not e.cb and ys and (e.w == 297 or e.w == 250) then P.bars[#P.bars + 1] = el
    else P.frame[#P.frame + 1] = el end
  end
  for _, k in ipairs({ "cursor", "read", "unread", "marks", "left", "right" }) do byY(P[k]) end
  table.sort(P.page, function(a, b) return a.e.x < b.e.x end)
  return P
end

function M.drawList(f, W, ui, pg, a)
  local st = M27.state(f)
  local P = M.listParts(W)
  local winTex = W:windowTexture(M.LIST)
  local list = pg.list
  local n = #list
  local pages = M.pages(n)
  local page = math.floor((pg.sel - 1) / M.ROWS)
  for _, el in ipairs(P.frame) do
    drawEl(W, ui, el.e, a, winTex)
    if el.e.m and el.e.m > 0 then textIn(ui, el.e, W:label(el.e.m, ui, 1), a, M.WHITE, "left") end
  end
  for _, el in ipairs(P.bars) do drawEl(W, ui, el.e, a, winTex) end
  -- the page arrows when there is more than one page
  if pages > 1 then for _, el in ipairs(P.arrows) do drawEl(W, ui, el.e, a, winTex) end end
  -- the sort's name + " Order"
  if P.title then
    local nm = W:label(M.SORT_NAMES[(M.settings(f).sort or 0) + 1] or M.SORT_NAMES[1], ui, 1) or ""
    local suf = W:label(M.ORDER_SUFFIX, ui, 1) or ""
    textIn(ui, P.title.e, nm .. suf, a, M.WHITE, "left")
  end
  -- page / pages
  if P.page[1] then textIn(ui, P.page[1].e, tostring(page + 1), a, M.PAGE_COLOR, "right") end
  if P.page[2] then textIn(ui, P.page[2].e, tostring(pages), a, M.PAGE_COLOR, "right") end
  -- the rows of this page
  for k = 1, M.ROWS do
    local i = page * M.ROWS + k
    local id = list[i]
    if id then
      local row = M27.row(f, id)
      if i == pg.sel and P.cursor[k] then drawEl(W, ui, P.cursor[k].e, a, winTex) end
      local unread = st and st.unread[id]
      local icon = unread and P.unread[k] or P.read[k]
      if icon then drawEl(W, ui, icon.e, a, winTex) end
      if row and row.attach and row.attach ~= 0 and row.attach ~= 0xFFFFFFFF and P.marks[k] then drawEl(W, ui, P.marks[k].e, a, winTex) end
      if P.left[k] then textIn(ui, P.left[k].e, row and W:label(row.subject, ui, 1) or ("#" .. id), a, M.WHITE, "left") end
      if P.right[k] then textIn(ui, P.right[k].e, row and W:label(row.sender, ui, 1) or "", a, M.WHITE, "left") end
    end
  end
  M.stats.pages = M.stats.pages + 1
end

local function bodyLines(f, W, id)
  local s = W and W:text(id)
  if not s then return {} end
  local N = require("src.colosseum.field.FieldNames")
  local names = N.get(f)
  s = s:gsub("\1%+", function() return names.player end):gsub("\1,", function() return names.partner end)
  s = s:gsub("\1[%z\3]", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  local out = {}
  for ln in (s .. "\n"):gmatch("(.-)\n") do out[#out + 1] = ln end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return out
end
M.bodyLines = bodyLines
M.drawEl, M.textIn = drawEl, textIn -- round 29: the picture viewer (Mail29) draws with them

function M.drawView(f, W, ui, id, a)
  local row = M27.row(f, id)
  local winTex = W:windowTexture(M.VIEW)
  local hasPic = row and row.attach and row.attach ~= 0 and row.attach ~= 0xFFFFFFFF
  local origin
  for _, el in ipairs(rowsOf(W, M.VIEW)) do
    local e = el.e
    if e.s == 0 and e.m == 0 and e.cb then
      if e.w == 180 then textIn(ui, e, row and W:label(row.subject, ui, 1), a, M.WHITE, "left")
      elseif e.w == 270 then textIn(ui, e, row and W:label(row.sender, ui, 1), a, M.WHITE, "left")
      else origin = e end
    elseif e.m and e.m > 0 then
      if not e.cb or hasPic then textIn(ui, e, W:label(e.m, ui, 1), a, M.WHITE, "left") end
    elseif e.cb and e.s > 0 then
      -- the picture button and the small picture on the envelope: a mail with an attachment only
      if hasPic then drawEl(W, ui, e, a, winTex, nil, nil, nil, M.VIEW) end
    else
      drawEl(W, ui, e, a, winTex, nil, nil, nil, M.VIEW)
    end
  end
  if origin and row then
    local th = ui:lineHeight(1)
    local y = origin.y
    for _, ln in ipairs(bodyLines(f, W, row.body)) do
      ui:text(1, ln, origin.x, y + (origin.h - th) / 2, { color = { 1, 1, 1, a } })
      y = y + th + 6
    end
  end
  M.stats.views = M.stats.views + 1
end

-- a choice window (0x75 sort / 0x76 tone): frame + captions + the cursor on choice sel
function M.drawChoice(f, W, ui, id, sel, items, a)
  local winTex = W:windowTexture(id)
  local cursors, texts = {}, {}
  for _, el in ipairs(rowsOf(W, id)) do
    local e = el.e
    if math.floor((e.f or 0) / 0x80) % 2 == 1 then cursors[#cursors + 1] = el
    elseif e.s == 0 and (e.s2 or 0) == 0 and e.w > 0 and e.h > 0 and e.h <= 20 then texts[#texts + 1] = el
    else drawEl(W, ui, e, a, winTex) end
  end
  byY(cursors); byY(texts)
  -- the captions: the window's own message ids, else the items in order below the title
  local k = 0
  for _, el in ipairs(texts) do
    local e = el.e
    if e.m and e.m > 0 then textIn(ui, e, W:label(e.m, ui, 1), a, M.WHITE, "left")
    elseif items then
      k = k + 1
      if items[k] then textIn(ui, e, items[k], a, M.WHITE, "left") end
    end
  end
  if cursors[sel] then drawEl(W, ui, cursors[sel].e, a, winTex) end
end

-- the tone window's rows: the tones' names then Cancel; the sort window's: its own captions
function M.toneItems(f, W, ui)
  local d = M.doc(f)
  local out = {}
  for _, t in ipairs(d and d.tones or {}) do out[#out + 1] = W:label(t.name, ui, 1) or "?" end
  out[#out + 1] = W:label(M.TONE_CANCEL, ui, 1) or "Cancel"
  return out
end

-- ---- the page's input ---------------------------------------------------------------------
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }
local XK = { ["1"] = true, sort28 = true }
local YK = { ["2"] = true, tone28 = true }
local LK = { q = true, pageup = true, leftshoulder = true }
local RK = { e = true, pagedown = true, rightshoulder = true }

local function sound(id)
  pcall(function() require("src.colosseum.ColosseumAudio").play(id) end)
end

function M.keyOf(f, W)
  return function(id, s)
    local r = M27.row(f, id)
    if not r then return "" end
    return W:label(s == 2 and r.sender or r.subject) or ""
  end
end

function M.openPage(bag, u)
  local f = bag.f
  local W = GameWindows.get(f)
  local st = M27.state(f)
  local set = M.settings(f)
  u.mail28 = { sel = 1, list = M.ordered(st, set.sort, W and M.keyOf(f, W)) }
  return u.mail28
end

function M.pageKey(bag, u, key)
  local f = bag.f
  local pg = u.mail28
  local W = GameWindows.get(f)
  local set = M.settings(f)
  local n = #pg.list
  if pg.menu then
    local m = pg.menu
    local cnt = m.count
    if key == "up" or key == "w" then m.sel = (m.sel - 2) % cnt + 1; sound(M.SOUND_MOVE)
    elseif key == "down" or key == "s" then m.sel = m.sel % cnt + 1; sound(M.SOUND_MOVE)
    elseif BK[key] then pg.menu = nil
    elseif AK[key] then
      if m.kind == "sort" and m.sel <= #M.SORT_NAMES then
        set.sort = m.sel - 1
        pg.list = M.ordered(M27.state(f), set.sort, W and M.keyOf(f, W))
        pg.sel = 1
        M.stats.sorts = M.stats.sorts + 1
        M.save(f)
      elseif m.kind == "tone" and m.sel < cnt then
        set.tone = m.sel - 1
        M.stats.tones = M.stats.tones + 1
        local tn = M.tone(f, set.tone)
        if tn and tn.sound then M.playTone(f, tn.sound) end
        M.save(f)
      end
      pg.menu = nil
    end
    return true
  end
  if pg.open then
    if M.viewKey and M.viewKey(f, pg, key) then return true end -- round 29: A = the picture viewer (Mail29)
    if AK[key] or BK[key] then pg.open = nil
    elseif LK[key] or RK[key] or key == "left" or key == "right" then
      local i
      for k, id in ipairs(pg.list) do if id == pg.open then i = k end end
      local d = (RK[key] or key == "right") and 1 or -1
      local j = i and i + d
      if j and pg.list[j] then
        pg.sel, pg.open = j, pg.list[j]
        M27.read(f, pg.open)
        M.chainOnRead(f, pg.open)
        M.stats.prevNext = M.stats.prevNext + 1
        sound(M.SOUND_MOVE)
      end
    end
    return true
  end
  if key == "up" or key == "w" then if n > 0 then pg.sel = (pg.sel - 2) % n + 1; sound(M.SOUND_MOVE) end
  elseif key == "down" or key == "s" then if n > 0 then pg.sel = pg.sel % n + 1; sound(M.SOUND_MOVE) end
  elseif LK[key] or key == "left" then if n > M.ROWS then pg.sel = math.max(1, pg.sel - M.ROWS); sound(M.SOUND_MOVE) end
  elseif RK[key] or key == "right" then if n > M.ROWS then pg.sel = math.min(n, pg.sel + M.ROWS); sound(M.SOUND_MOVE) end
  elseif XK[key] then pg.menu = { kind = "sort", sel = (set.sort or 0) + 1, count = #M.SORT_NAMES + 1 }
  elseif YK[key] then
    local d = M.doc(f)
    pg.menu = { kind = "tone", sel = (set.tone or 0) + 1, count = #(d and d.tones or {}) + 1 }
  elseif BK[key] then u.mail28, u.mail27 = nil, nil; M.toneDone(f) -- (a previewed tone: the room's song again)
  elseif AK[key] and pg.list[pg.sel] then
    pg.open = pg.list[pg.sel]
    M27.read(f, pg.open)
    M.chainOnRead(f, pg.open)
  end
  return true
end

-- reading sets block 10 +0x444 to the mail's +0x08 unless 0xFFFF (0x801D228C -> 0x801D1364)
function M.chainOnRead(f, id)
  local r = M27.row(f, id)
  if r and r.c and r.c ~= 0xFFFF then
    M.settings(f).chain = r.c
    M.save(f)
  end
end

-- ---- installs ---------------------------------------------------------------------------
function M.installBag(B)
  if not B or B._mail28 then return end
  B._mail28 = true
  local oKey, oDraw, oPad, oOpen = B.keypressed, B.draw, B.gamepadpressed, B.open
  function B:open(...)
    M.noticeEnd(self.f) -- the field menu ends the notice (0x801D23C0 from 0x8000D710)
    return oOpen(self, ...)
  end
  function B:gamepadpressed(b)
    local u = self.ui
    if u and u.kind == "pda" and u.mail28 then
      local map = { x = "sort28", y = "tone28", leftshoulder = "leftshoulder", rightshoulder = "rightshoulder" }
      if map[b] then return self:keypressed(map[b]) end
    end
    return oPad(self, b)
  end
  function B:keypressed(key)
    local u = self.ui
    if u and u.kind == "pda" and u.mail27 then
      if not u.mail28 then M.openPage(self, u) end
      return M.pageKey(self, u, key)
    end
    local r = oKey(self, key)
    if u and u.kind == "pda" and u.mail27 and not u.mail28 then M.openPage(self, u) end
    return r
  end
  function B:draw(L)
    local u = self.ui
    local f = self.f
    if f then
      pcall(M.noticeStep, f, 1)
      -- the automatic mails' frame task (0x801D29D8) runs while the field plays
      if not u and not (f.battle) then pcall(M.autoCheck, f) end
    end
    if not (u and u.kind == "pda" and u.mail27) then
      oDraw(self, L)
      if not u and f and M.noticeShown(f) then
        local ui = GameUi.get(f)
        local img, t
        if ui then img, t = ui:texImage(M.NOTICE_TEX) end
        if img and t and t.w then
          ui:begin(L)
          love.graphics.setColor(1, 1, 1, 1)
          ui:drawRect(M.NOTICE_TEX, 0, 0, t.w, t.h, M.NOTICE_X, M.NOTICE_Y, t.w, t.h)
          ui:finish()
        end
      end
      return
    end
    if not u.mail28 then M.openPage(self, u) end
    -- the P*DA's backdrop + title bar (FieldPdaScreen) with the e-mail page's title, nothing else
    local saved27, savedPage, savedId = u.mail27, u.page, u.pageId
    u.mail27, u.page, u.pageId = nil, { windows = {} }, M27.EMAIL_ROW
    local ok, err = pcall(oDraw, self, L)
    u.mail27, u.page, u.pageId = saved27, savedPage, savedId
    if not ok then error(err) end
    local W = GameWindows.get(f)
    local ui = GameUi.get(f)
    if not (W and ui and W:window(M.LIST)) then return end
    local pg = u.mail28
    ui:begin(L)
    if pg.open then M.drawView(f, W, ui, pg.open, 1) else M.drawList(f, W, ui, pg, 1) end
    if pg.open and M.viewDraw then M.viewDraw(f, W, ui, pg) end -- round 29: window 0x77 (Mail29)
    if pg.menu then
      if pg.menu.kind == "sort" then M.drawChoice(f, W, ui, M.SORTWIN, pg.menu.sel, nil, 1)
      else M.drawChoice(f, W, ui, M.TONEWIN, pg.menu.sel, M.toneItems(f, W, ui), 1) end
    end
    ui:finish()
  end
end

function M.installReceive()
  if M27._mail28 then return end
  M27._mail28 = true
  local oReceive = M27.receive
  M27.receive = function(f, id)
    local got = oReceive(f, id)
    if got then pcall(M.notify, f) end
    return got
  end
end

function M.installSave(S)
  if not S or S._mail28 then return end
  S._mail28 = true
  local oSave = S.save
  function S:save(...)
    local ok = oSave(self, ...)
    if ok and self.f and self.f.mail28 then pcall(M.save, self.f) end
    return ok
  end
end

function M.install(scripts, t)
  local f = scripts and scripts.f
  if f then pcall(M.settings, f) end
  M.installReceive()
  pcall(function() M.installBag(require("src.colosseum.field.FieldBag")) end)
  pcall(function() M.installSave(require("src.colosseum.field.FieldShop")) end)
end

return M
