-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE P*DA SCREEN (round 6), over the field (FieldBattle18's hook,
-- as XdWorldMap). Opened by natives 49.18 / 49.20 (Xd6Field: the pickup opens it
-- on Krane's first e-mail) and from the field (P, the field menu's P*DA entry).
--
-- From the disc (the user's cache):
--   * the device: pda_menu's room model pda_model (its moving model: the
--     index's ambient record, 9 clips; clip 1, 24 frames, is played as the
--     opening, then held) through the Colosseum model path;
--   * the words: pda_menu's message table: the title 15163 (P*DA), the entries
--     Mailbox 15164 / Shadow Monitor 15165 / Strategy Memo 15166 / CANCEL 15162,
--     their help lines 15189 / 15187 / 15188 / 15190, the pages' titles 15183 /
--     15184 / 15182, the card's ID No. 15192, POKeMON Dollars 15193, POKe Coupons
--     15194, Play Time 15195; the Shadow Monitor's lines 15267 / 15268 / 15269 /
--     15270, Purified 15371;
--   * the e-mail: Xd6Import's mail rows (sender / subject / body message ids,
--     the bodies' \1+ = the player's name), XdState.mail = the received ids;
--   * the portrait: uv_pda_top_00 (three 130 x 106 frames, the first used);
--   * the Strategy Memo: XdState.met (every foe seen in battle), the species'
--     names and types from the battle data (XdBattle.data);
--   * the Shadow Monitor: XdState.snags (each Shadow POKeMON met: where, snagged).
-- RECONSTRUCTED (the P*DA's window code is not read): the layout - the device on
-- the left, its round screen's content as a panel on the right, the card on top;
-- the entries' order; MIROR Radar / Spot Monitor are not listed (their unlock is
-- not read). Input: up / down pick, A open / read, B back; pad D-pad / A / B /
-- START; touch / mouse: tap a row (tap it again to open), tap outside = back.

local P = {}
P.__index = P

P.TEXT = "data/generated/xd_text/pda_menu.lua"
P.UI = "data/generated/xd_ui4.lua"
P.MSG = { title = 15163, mailbox = 15164, shadow = 15165, memo = 15166, cancel = 15162,
  helpMail = 15189, helpShadow = 15187, helpMemo = 15188, helpCancel = 15190,
  pageMemo = 15182, pageMail = 15183, pageShadow = 15184,
  id = 15192, money = 15193, coupons = 15194, time = 15195,
  snagOk = 15267, snagFail = 15268, spotted = 15269, noInfo = 15270, purified = 15371, met = 15199 }
P.ENTRIES = { { "shadow", "helpShadow" }, { "memo", "helpMemo" }, { "mailbox", "helpMail" }, { "cancel", "helpCancel" } } -- xd20 (r21 menus): the window 0x6B's order (Shadow Monitor, Strategy Memo, Mailbox, [Spot Monitor], Cancel)
P.OPEN_FRAMES = 24
P.FADE = 0.35

-- xdnat12: the Shadow Monitor's "Spotted:" place = the room's place name (the common text's area name, Xd20MenuData.placeName,
-- the same names as window 0x74's LOCATION column and GC-SAVES-10's Dolphin probe: 0x99 M6_out -> GATEON PORT). room = the
-- archive name (snags[id].room) or a floor id (+0x16 of the save's record, mapped through f.rooms' field.rid). Never a raw id.
function P.spotPlace(f, room) -- xdnat12
  if type(room) == "number" then -- xdnat12: a floor id -> its room archive
    local rid = room; room = nil
    for _, rec in ipairs(f and f.rooms or {}) do if rec.field and rec.field.rid == rid and rec.archive == rec.name then room = rec.archive; break end end
  end
  if type(room) ~= "string" or room == "" then return "?" end
  local ok, n = pcall(function() return require("src.xd.Xd20MenuData").placeName(f, room) end)
  if ok and type(n) == "string" and n ~= "" then return n end
  return "?" -- xdnat12: no area name in the cache -> "?" (as before for no room), never the archive id
end

local function plain(s, vars)
  s = s or ""
  vars = vars or {}
  s = s:gsub("\1%+", vars.player or "")
  s = s:gsub("\1M", vars.M or ""):gsub("\1W", vars.W or "")
  s = s:gsub("\0011", vars.one or "")
  s = s:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  return s -- xd7: the star of P*DA stays (the game's font has it: Xd7Ui)
end

function P.new(f, opts)
  local self = setmetatable({ f = f, opts = opts or {}, t = 0, fade = 1, phase = "in", page = nil, sel = 1, rows = {},
    stats = { pages = 0, read = 0 } }, P)
  local cache = f.cache
  local okT, txt = pcall(cache.loadLua, cache, P.TEXT)
  self.text = okT and type(txt) == "table" and txt or {}
  local okU, ui = pcall(cache.loadLua, cache, P.UI)
  self.ui = okU and type(ui) == "table" and ui or {}
  self.st = require("src.xd.XdState").get()
  self.player = f.names and f.names.player or require("src.xd.XdState").playerName(self.st, cache)
  self:_loadDevice()
  self:_loadPortrait()
  if self.opts.mail then
    self.page = { kind = "mail", sel = 1 }
    for i, m in ipairs(self:mails()) do if m.id == self.opts.mail then self.page.sel = i end end
    self:readMail(self.page.sel)
  end
  return self
end

function P:msg(id, vars) return plain(self.text[id], vars) end

-- ---- data ---------------------------------------------------------------------------------------
function P:doc()
  if self._doc == nil then self._doc = require("src.xd.Xd6Import").load(self.f.cache) or false end
  return self._doc or nil
end

function P:mails()
  local out = {}
  local rows = self:doc() and self:doc().mails or {}
  for i = #(self.st.mail or {}), 1, -1 do -- the newest first
    local m = self.st.mail[i]
    local r = rows[m.id]
    out[#out + 1] = { id = m.id, rec = m, from = r and self:anyText(r.from) or "?", subject = r and self:anyText(r.subject) or ("E-MAIL " .. m.id),
      body = r and r.body }
  end
  return out
end

function P:anyText(id)
  local s = self.text[id]
  if not s and self.f.scripts and self.f.scripts.text then s = self.f.scripts:text(id) end
  return s and plain(s, { player = self.player }) or nil
end

function P:battleData()
  if self._bd == nil then
    local ok, d = pcall(require("src.xd.XdBattle").data, self.f)
    self._bd = ok and d or false
  end
  return self._bd or nil
end

function P:speciesName(sp)
  local d = self:battleData()
  local r = d and d.xd and d.xd.species and d.xd.species[sp]
  local s = r and d.common and d.common[r.n]
  return s and plain(s) or ("#" .. tostring(sp))
end

function P:memoRows()
  local out = {}
  for sp in pairs(self.st.met or {}) do out[#out + 1] = sp end
  table.sort(out)
  return out
end

function P:shadowRows()
  local out = {}
  for id, r in pairs(self.st.snags or {}) do out[#out + 1] = { id = id, r = r } end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

-- xdnat14: the Shadow Monitor as the game draws it (start.dol, record r = 0x80050DA4(row); state = byte 0 bits 5-7,
-- 0x8014B2F4: 1 spotted, 2 met in battle, 3 snagged, 4 purified - GC-SAVES-11).
--   * list row (window 0x6C... list, see gcsave11 sheet): the species' name only (no level); the HEART GAUGE column
--     reads "Purified" (msg 15204) for state 4, the gauge for state 3, nothing for 1/2.
--   * detail line 0x800504D8: species (+0x1A) 175 (TOGEPI, Hordel's) -> 15407; else state >= 3 -> 15203
--     ("Spotted: \1M / Snagged from \1W!"), else 15205 ("Spotted: \1M / Snag failed!") - the SAME line for 1 and 2;
--     room (+0x16) 0xB5 -> 15408. \1M (var 0x4D) = the room's area name (0x801204F0), none -> msg 15272;
--     \1W (var 0x57) = the record's trainer name (+0x28).
-- XDNAT14PDA=0 = the xdnat12 lines (15267 / 15268 / 15269, "SPOTTED" / "SNAGGED" tags, "Lv").
P.NAT14 = os.getenv("XDNAT14PDA") ~= "0" -- xdnat14
P.MSG.dSnagged, P.MSG.dPurified, P.MSG.dFailed, P.MSG.dPhenac = 15203, 15204, 15205, 15272 -- xdnat14
P.MSG.dTogepi, P.MSG.dDownload = 15407, 15408 -- xdnat14
P.TOGEPI, P.ROOM_DOWNLOAD = 175, 0xB5 -- xdnat14

function P.shadowState(r) -- xdnat14: the record's state 1..4 for a port row
  if type(r) ~= "table" then return 0 end
  if r.purified then return 4 elseif r.snagged then return 3 elseif r.seen or r.missed then return 2 end
  return 1
end

local function roomRid(f, room) -- xdnat14: an archive name -> its floor id (f.rooms' field.rid); a number stays
  if type(room) == "number" then return room end
  for _, rec in ipairs(f and f.rooms or {}) do if rec.archive == room and rec.field and rec.field.rid then return rec.field.rid end end
  return nil
end

function P:trainerName(r) -- xdnat14: \1W = the name a card brought in (r.from), else the snagging battle's foe trainer
  if type(r.from) == "string" and r.from ~= "" then return r.from end
  local bid, d = tonumber(r.battle), self:battleData()
  local row = bid and d and d.xd and d.xd.battles and d.xd.battles[bid]
  local okB, XB = pcall(require, "src.xd.XdBattle")
  for _, s in ipairs(row and row.sides or {}) do
    if s.deck and s.deck > 0 and okB and XB.trainer then
      local okT, t = pcall(XB.trainer, d, s.deck, s.trainer)
      if okT and t and t.name and t.name ~= "?" and t.name ~= t.dbg then return plain(t.name) end
    end
  end
  return ""
end

function P:shadowDetail(r) -- xdnat14: -> message id, vars (0x800504D8)
  local st = P.shadowState(r)
  local id = (r.species == P.TOGEPI) and P.MSG.dTogepi or (st >= 3 and P.MSG.dSnagged or P.MSG.dFailed)
  if roomRid(self.f, r.room) == P.ROOM_DOWNLOAD then id = P.MSG.dDownload end
  local place = P.spotPlace(self.f, r.room)
  if place == "?" then place = self:msg(P.MSG.dPhenac) end
  return id, { M = place, W = st >= 3 and self:trainerName(r) or "" }
end

function P:shadowRow(r) -- xdnat14: -> the row's name, the HEART GAUGE column's text
  if not P.NAT14 then
    return self:speciesName(r.species) .. "  Lv" .. tostring(r.level or "?"), r.purified and self:msg(P.MSG.purified) or r.snagged and "SNAGGED" or "SPOTTED"
  end
  local st = P.shadowState(r)
  return self:speciesName(r.species), st == 4 and self:msg(P.MSG.dPurified) or nil
end

-- ---- the device / the portrait ---------------------------------------------------------------------
function P:_loadDevice()
  local f = self.f
  local rec
  for _, r in ipairs(f.index and f.index.rooms or {}) do
    if r.name == "pda_model" and (r.archive == "pda_menu" or not rec) then rec = r end
  end
  if not rec then return end
  local amb = rec.ambient and rec.ambient[1] or rec
  local pf = { cache = f.cache, index = f.index }
  local okT, TC = pcall(require, "src.colosseum.render.TexCache")
  if okT then pcall(function() pf.texCache = TC.new(f.cache, f.index, {}) end) end
  if not pf.texCache then return end
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, pf, amb)
  if not (ok and m and m.mesh) then return end
  local a = A.new(m, nil, 0, 0, 0, 0)
  -- the device at rest (its clips move it out of the frame for the screen close-ups, which
  -- the port draws as the panel): the bind pose shows the whole device
  a.clip, a.frame = false, 0
  self.dev = { rec = rec, m = m, a = a, pf = pf }
end

function P:_loadPortrait()
  local rel = self.ui.pda_menu and self.ui.pda_menu.uv_pda_top_00
  local s = rel and self.f.cache:read(rel)
  if not s then return end
  local ok, img = pcall(function()
    local rgba, w, h = require("src.xd.XdGtx").decode(s)
    if not rgba then return nil end
    local im = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
    im:setFilter("linear", "linear")
    return im
  end)
  if ok and img then
    self.portrait = img
    local w, h = img:getDimensions()
    self.portraitQuad = love.graphics.newQuad(0, 0, w, math.floor(h / 3), w, h)
  end
end

-- ---- flow -------------------------------------------------------------------------------------------
function P:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.dev and self.dev.a.clip then
    local n = math.max(1, (self.dev.a.clip.frames or P.OPEN_FRAMES) - 1)
    self.dev.a.frame = math.min(n, self.dev.a.frame + dt * 60)
  end
  if self.phase == "in" then
    self.fade = math.max(0, self.fade - dt / P.FADE)
    if self.fade <= 0 then self.phase = "open" end
  elseif self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / P.FADE)
    if self.fade >= 1 and not self.closed then
      self.closed = true
      if self.onClose then self.onClose(self) end
    end
  end
end

function P:close() if self.phase ~= "out" then self.phase = "out" end end

function P:readMail(i)
  local list = self:mails()
  local m = list[i]
  if not m then return end
  self.page.reading = m
  if m.rec.new then m.rec.new = nil; self.st.dirty = true end
  self.stats = self.stats or { pages = 0, read = 0 }
  self.stats.read = self.stats.read + 1
end

function P:openEntry(k)
  local e = P.ENTRIES[k]
  if not e then return end
  if e[1] == "cancel" then return self:close() end
  self.page = { kind = e[1], sel = 1 }
  self.stats = self.stats or { pages = 0, read = 0 }
  self.stats.pages = self.stats.pages + 1
end

function P:listLen()
  local pg = self.page
  if not pg then return #P.ENTRIES end
  if pg.kind == "mailbox" or pg.kind == "mail" then return #self:mails() end
  if pg.kind == "memo" then return #self:memoRows() end
  if pg.kind == "shadow" then return #self:shadowRows() end
  return 0
end

function P:move(d)
  local n = self:listLen()
  if n <= 0 then return end
  if self.page then self.page.sel = (self.page.sel - 1 + d) % n + 1 else self.sel = (self.sel - 1 + d) % n + 1 end
end

function P:a()
  local pg = self.page
  if not pg then return self:openEntry(self.sel) end
  if (pg.kind == "mailbox" or pg.kind == "mail") then
    if pg.reading then pg.reading = nil else pg.kind = "mail"; self:readMail(pg.sel) end
  end
  if pg.kind == "shadow" and P.NAT14 and #self:shadowRows() > 0 then pg.detail = true end -- xdnat14: A = window 0x75 (the record's page)
  if pg.kind == "shadow" and pg.detail then pcall(function() local X46 = require("src.xd.Xd46Pda"); local row16 = self:shadowRows()[pg.sel or 1]; if X46.NAT16NEW and row16 then X46.markViewed(self.st, row16.r) end end) end -- xdnat16: 0x8005102C - opening the row's page clears its "new" bit
end

function P:b()
  local pg = self.page
  if not pg then return self:close() end
  if pg.reading then pg.reading = nil; if self.opts and self.opts.mail then self.opts.mail = nil; self.page = nil end; return end
  if pg.detail then pg.detail = nil; return end -- xdnat14: B on the record's page = back to the list
  self.page = nil
end

local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true, p = true }
function P:keypressed(key)
  if self.phase ~= "open" then return true end
  if key == "up" or key == "w" then self:move(-1)
  elseif key == "down" or key == "s" then self:move(1)
  elseif AK[key] then self:a()
  elseif BK[key] then self:b() end
  return true
end
function P:gamepadpressed(b)
  local m = { dpup = "up", dpdown = "down", a = "return", b = "escape", start = "escape", y = "escape" }
  if m[b] then return self:keypressed(m[b]) end
  return true
end
function P:touchpressed(_, x, y)
  if self.phase ~= "open" then return true end
  if self.page and self.page.detail then self:b(); return true end -- xdnat14: a tap on the record's page = back
  for i, r in ipairs(self.rects or {}) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
      local pg = self.page
      local cur = pg and pg.sel or self.sel
      if pg then pg.sel = i else self.sel = i end
      if cur == i then self:a() end
      return true
    end
  end
  if self.panel and not (x >= self.panel.x and x <= self.panel.x + self.panel.w and y >= self.panel.y and y <= self.panel.y + self.panel.h) then self:b() end
  if self.page and self.page.reading then self:b() end
  return true
end
function P:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

-- ---- drawing ---------------------------------------------------------------------------------------------
function P:font(size)
  self.fonts = self.fonts or {}
  size = math.max(8, math.floor(size))
  if not self.fonts[size] then self.fonts[size] = love.graphics.newFont(size) end
  return self.fonts[size]
end

-- xd7: THE GAME'S OWN TEXT AND PIECES. The words in start.dol's fonts (Xd7Ui: the 22 / 18 px
-- bitmap fonts, the star of P*DA from pda_menu's font); the entry titles are uv_pda_all_00's
-- own pictures (its islands found as UiAssets.parts finds a menu atlas's pieces; which island
-- is which entry: P.TITLE_AT, RECONSTRUCTED from where they sit); the selection frame is
-- uv_pda_all_01's large rounded outline; the card's portrait uv_pda_top_00's first frame.
-- RECONSTRUCTED: the layout and the open / close motion (the device slides in, the screen
-- unfolds; 0x8005F4C8's window code is not read).
P.TITLE_AT = { mailbox = { 0.62, 0.26, 0.5 }, shadow = { 0.2, 0.27, 0, 0.5 }, memo = { 0.72, 0.39, 0.54 } } -- point, then the column it stays in (fractions)
P.FRAME_AT = { 0.75, 0.30 }

function P:xui() if self._ui == nil then self._ui = require("src.xd.Xd7Ui").get(self.f) or false end; return self._ui or nil end

-- text: the game's font at size px (screen units), else LOVE's
function P:tx(s, x, y, size, col, align, w)
  local ui = self:xui()
  s = s or ""
  if ui then
    local id = size >= 20 and 0 or 1
    local scale = size / (id == 0 and 22 or 18)
    local tw = ui.g:textWidth(id, s) * scale
    local xx = x
    if align == "right" and w then xx = x + w - tw elseif align == "center" and w then xx = x + (w - tw) / 2 end
    ui.g:text(id, s, xx, y, { scale = scale, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
    return tw
  end
  local g = love.graphics
  g.setFont(self:font(size)); g.setColor(col or { 1, 1, 1, 1 })
  if align and w then g.printf(s, x, y, w, align) else g.print(s, x, y) end
  return self:font(size):getWidth(s)
end
function P:wrapTx(s, x, y, size, w, col)
  local ui = self:xui()
  local lines = {}
  for para in ((s or "") .. "\n"):gmatch("(.-)\n") do
    if ui then
      local scale = size / (size >= 20 and 22 or 18)
      local ws = ui.g:wrap(size >= 20 and 0 or 1, para, w / scale)
      if #ws == 0 then lines[#lines + 1] = "" end
      for _, l in ipairs(ws) do lines[#lines + 1] = l end
    else lines[#lines + 1] = para end
  end
  for i, l in ipairs(lines) do self:tx(l, x, y + (i - 1) * size * 1.25, size, col) end
end

-- the pictures of the archive (decoded once) and their islands
function P:atlas(name)
  self.atl = self.atl or {}
  if self.atl[name] ~= nil then return self.atl[name] or nil end
  local rel = self.ui and self.ui.pda_menu and self.ui.pda_menu[name]
  local s = rel and self.f.cache:read(rel)
  local ok, rgba, w, h = false, nil, nil, nil
  if s then ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s) end
  if not (ok and rgba) then self.atl[name] = false; return nil end
  local okP, parts = pcall(require("src.colosseum.UiAssets").parts, rgba, w, h)
  local img = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
  img:setFilter("linear", "linear")
  self.atl[name] = { img = img, w = w, h = h, parts = okP and parts or {} }
  return self.atl[name]
end
function P:pieceAt(name, fx, fy, minFx, maxFx)
  local a = self:atlas(name)
  if not a then return nil end
  local px, py = fx * a.w, fy * a.h
  local best, bd
  for _, p in ipairs(a.parts) do
    if px >= p.x and py >= p.y and px < p.x + p.w and py < p.y + p.h then best, bd = p, 0; break end
    local dx = math.max(p.x - px, 0, px - (p.x + p.w))
    local dy = math.max(p.y - py, 0, py - (p.y + p.h))
    if not bd or dx * dx + dy * dy < bd then best, bd = p, dx * dx + dy * dy end
  end
  if not best then return a, nil end
  -- a title is several islands (its words / letters): the run of islands on its band, gaps < 12 px
  local x0, y0, x1, y1 = best.x, best.y, best.x + best.w, best.y + best.h
  local grown = true
  while grown do
    grown = false
    for _, p in ipairs(a.parts) do
      local overlapY = math.min(y1, p.y + p.h) - math.max(y0, p.y)
      local gap = math.max(p.x - x1, x0 - (p.x + p.w))
      local inCol = p.x >= (minFx or 0) * a.w and p.x + p.w <= (maxFx or 1) * a.w
      if inCol and overlapY > 0.5 * math.min(y1 - y0, p.h) and gap < 12 and (p.x < x0 or p.x + p.w > x1 or p.y < y0 or p.y + p.h > y1) then
        x0, y0, x1, y1 = math.min(x0, p.x), math.min(y0, p.y), math.max(x1, p.x + p.w), math.max(y1, p.y + p.h)
        grown = true
      end
    end
  end
  return a, { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end
function P:drawPiece(name, fx, fy, x, y, h, col, minFx, maxFx)
  local a, p = self:pieceAt(name, fx, fy, minFx, maxFx)
  if not (a and p) then return nil end
  local q = love.graphics.newQuad(p.x, p.y, p.w, p.h, a.w, a.h)
  local k = h / p.h
  love.graphics.setColor(col or { 1, 1, 1, 1 })
  love.graphics.draw(a.img, q, x, y, 0, k, k)
  return p.w * k
end

-- the device, fitted whole into its box (its bounds' sphere seen at 35 degrees)
function P:drawDevice(x, y, w, h)
  local dev = self.dev
  if not dev then return end
  local g = love.graphics
  local vw, vh = math.max(16, math.floor(w)), math.max(16, math.floor(h))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = g.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local r = dev.rec
  local lo, hi = r.cmin or r.bmin, r.cmax or r.bmax
  local cx, cy, cz = (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2
  local rad = math.max(hi[1] - lo[1], hi[2] - lo[2]) * 0.5
  local fov = math.rad(35)
  local dist = rad / math.tan(fov / 2) * 1.08 / math.min(1, vw / vh)
  local view = MM.lookAt(cx, cy, cz + dist + (hi[3] - lo[3]) / 2, cx, cy, cz)
  local proj = MM.perspective(fov, vw / vh, 0.5, 4000)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(dev.a.draw, dev.a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, x, y, 0, w / vw, h / vh)
end

-- xd44m: THE DEVICE BEHIND THE TOP PAGE (Dolphin p44 f451: the device fills the frame - the card's olive round screen left,
-- the menu's dark blue one right, the metal rim, the green lamps over the card). RECONSTRUCTED: the game's camera for
-- pda_model is not read; P.DEV44 = the view fitted by eye on the frame (yaw / pitch in degrees about the model's box centre,
-- zoom = the box's radius over the view's half height, dx / dy = the centre's offset in box radii, clip / frame = the pose).
P.DEV44 = { eye = { 0, 0.7, 65.2 }, at = { 0, 0.7, 0 }, fov = 40, clip = 2, hide = { [2] = true, [3] = true, [4] = true } } -- xd47m: part 4 = the lid's inner ring (round the card's screen) + its hub sphere: left out (Dolphin f451's olive screen reaches the lamp rim) -- xd46m: refitted on Dolphin p44 f451's lamps (0.92 x, 7 px lower; still RECONSTRUCTED), part 2 (the hub behind the card's labels) left out as Dolphin -- xd45m: part 3 = the left screen's lid (white petals): hidden, the olive card screen under it shows as Dolphin f451 (the game's hide call not read; RECONSTRUCTED) -- xd44m: fitted on f451 (the device's clips are authored for a camera on the z axis at the origin)
function P:drawDevice44(L, ox, oy, s)
  local dev = self.dev
  if not dev then return false end
  local C = P.DEV44
  local g = love.graphics
  local vw, vh = math.max(16, math.floor(640 * s)), math.max(16, math.floor(480 * s))
  if not self.canvas44 or self.canvas44:getWidth() ~= vw or self.canvas44:getHeight() ~= vh then self.canvas44 = g.newCanvas(vw, vh, { dpiscale = 1 }) end
  local a = dev.a
  if C.clip then
    local FA = require("src.colosseum.field.FieldActor")
    local clip = FA.clip(dev.m, C.clip)
    if clip then a.clip = clip; a.frame = C.frame or math.max(0, (clip.frames or 1) - 1) end
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local r = dev.rec
  local lo, hi = r.cmin or r.bmin, r.cmax or r.bmax
  local rad = math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3]) * 0.5
  local cx = (lo[1] + hi[1]) / 2 + (C.dx or 0) * rad
  local cy = (lo[2] + hi[2]) / 2 + (C.dy or 0) * rad
  local cz = (lo[3] + hi[3]) / 2
  local fov = math.rad(C.fov or 30)
  local dist = rad / math.tan(fov / 2) / (C.zoom or 1)
  local yw, pt = math.rad(C.yaw or 0), math.rad(C.pitch or 0)
  local ex, ey, ez = cx + dist * math.cos(pt) * math.sin(yw), cy + dist * math.sin(pt), cz + dist * math.cos(pt) * math.cos(yw)
  if C.eye then ex, ey, ez = C.eye[1], C.eye[2], C.eye[3]; cx, cy, cz = C.at[1], C.at[2], C.at[3]; dist = math.sqrt((ex - cx) ^ 2 + (ey - cy) ^ 2 + (ez - cz) ^ 2) end -- xd44m: an absolute camera
  local view = MM.lookAt(ex, ey, ez, cx, cy, cz)
  local proj = MM.perspective(fov, vw / vh, math.max(0.1, dist * 0.01), dist * 10 + 1000)
  g.push("all")
  g.setCanvas({ self.canvas44, depth = true })
  g.clear(0, 0, 0, 0, true, 1) -- xd46m: transparent - the field shows round the device (Dolphin p44 f451)
  g.setColor(1, 1, 1, 1)
  local MA = require("src.colosseum.models.MatAnim")
  local ma = dev.m.mesh and dev.m.mesh.matAnim
  local mesh, allParts = dev.m.mesh, dev.m.mesh and dev.m.mesh.parts
  if C.hide and allParts then -- xd45m: parts left out (by index)
    local keep = {}
    for i, pp in ipairs(allParts) do if not C.hide[i] then keep[#keep + 1] = pp end end
    mesh.parts = keep
  end
  P.parts44 = allParts and #allParts or 0
  if C.mat and ma then -- xd45m: a material clip of the device's own (the lid's screen), applied over the joint clip's
    local c = ma.doc.clips[C.mat]
    pcall(MA.apply, dev.m.mesh, { C.mat, C.matFrame or math.max(0, (c and c.frames or 1) - 1) })
    local oOff = MA.OFF
    MA.OFF = true
    if a.clip and dev.m.mesh.skin then pcall(dev.m.mesh.setPose, dev.m.mesh, a.clip, a.frame or 0) end
    pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
    MA.OFF = oOff
  else
    pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  end
  if allParts then mesh.parts = allParts end -- xd45m
  P.mat44 = ma and { clips = #ma.doc.clips, sets = (function() local t = {}; for s, ks in pairs(ma.doc.bySet or {}) do t[#t + 1] = s .. ":" .. #ks end; return table.concat(t, ",") end)() } or { none = true }
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  if not C.noBlit then g.setBlendMode("alpha", "premultiplied"); g.draw(self.canvas44, ox, oy); g.setBlendMode("alpha") end -- xd46m (xd47m: noBlit = leave it in canvas44, Xd47Pda's lamp stencil)
  self.stats.dev44 = { lo = lo, hi = hi, rad = rad, clips = dev.m.anims and #dev.m.anims.clips or 0 }
  P.last44 = self.stats.dev44
  return true
end

local CYAN = { 0.45, 0.95, 0.95, 1 }
local GREEN = { 0.35, 0.95, 0.4, 1 }
local WHITE = { 1, 1, 1, 1 }

function P:row(i, r, text, sel, u, right, picture)
  local g = love.graphics
  self.rects[i] = r
  if sel then
    g.setColor(0.1, 0.45, 0.42, 0.55); g.rectangle("fill", r.x, r.y, r.w, r.h, 6 * u)
    g.setColor(CYAN); g.setLineWidth(2 * u); g.rectangle("line", r.x, r.y, r.w, r.h, 8 * u); g.setLineWidth(1)
  end
  local drawn = picture and self:drawPiece("uv_pda_all_00", picture[1], picture[2], r.x + 12 * u, r.y + r.h * 0.12, r.h * 0.76, nil, picture[3], picture[4])
  if not drawn then self:tx(text, r.x + 12 * u, r.y + (r.h - 20 * u) / 2, 20 * u, WHITE) end
  if right then self:tx(right, r.x, r.y + (r.h - 18 * u) / 2, 18 * u, { 1, 0.85, 0.3, 1 }, "right", r.w - 12 * u) end
end

function P:draw(L)
  local g = love.graphics
  local u = L.u or 1
  local v = L.view
  self.rects = {}
  local open = 1 - (self.fade or 0)
  local ease = open * open * (3 - 2 * open)
  if self.page then local ok46, d46 = pcall(require("src.xd.Xd46Pda").drawPage, self, L); if ok46 and d46 then return end end -- xd46m: the sub-pages from their windows (0x77 + 0x74 / 0x78 + 0x7F / 0x6E / 0x6F)
  local field46 = not self.page and self.dev and require("src.xd.Xd21Pda").DEVICE -- xd46m: the top page leaves the field visible round the device (Dolphin p44 f451)
  -- the backdrop: the device's dark green, scan lines
  if field46 and not self._fieldDrawing then -- xd46m: the field's own draw (the class method under FieldBattle18's hook), then the device over it
    local mt = getmetatable(self.f)
    local F = mt and type(mt.__index) == "table" and mt.__index
    if F and F.draw then self._fieldDrawing = true; g.push("all"); local okF = pcall(F.draw, self.f); g.pop(); self._fieldDrawing = nil; if not okF then field46 = false end; g.setColor(1, 1, 1, 1) else field46 = false end
  end
  if field46 and not self._fieldDrawing then pcall(require("src.xd.Xd47Pda").dimField, nil, L) end -- xd47m: the field at half brightness as under START (Dolphin p44 f451)
  if not field46 then
  g.setColor(0.02, 0.1, 0.08, 1); g.rectangle("fill", v.x, v.y, v.w, v.h)
  g.setColor(0.04, 0.16, 0.12, 0.6)
  for yy = v.y, v.y + v.h, 4 * u do g.rectangle("fill", v.x, yy, v.w, u) end
  end -- xd46m
  if not self.page then -- xd20 (r21 menus): the top page from its own window (0x6B, Xd21Pda): card, menu, help bar at their elements
    local okP, drawn = pcall(require("src.xd.Xd21Pda").drawTop, self, L)
    if okP and drawn then return end
  end
  -- the device (left), sliding in
  local dw = math.min(v.w * 0.42, (v.h - 130 * u) * 1.25)
  local dh = dw * 0.8
  self:drawDevice(v.x + 14 * u - (1 - ease) * dw, v.y + 52 * u + (v.h - 130 * u - dh) / 2, dw, dh)
  -- the title bar
  g.setColor(0.08, 0.09, 0.1, 0.92); g.rectangle("fill", v.x, v.y, v.w, 44 * u)
  g.setColor(0.55, 0.6, 0.62, 1); g.rectangle("fill", v.x, v.y + 44 * u, v.w, 2 * u)
  self:tx(self:msg(P.MSG.title), v.x + 18 * u, v.y + 9 * u, 26 * u, GREEN)
  -- the screen (right), unfolding
  local px, py = v.x + v.w * 0.45, v.y + 60 * u
  local pw, ph = v.w * 0.53, (v.h - 60 * u - 70 * u)
  local ph2 = ph * ease
  local py2 = py + (ph - ph2) / 2
  self.panel = { x = px, y = py, w = pw, h = ph }
  g.setColor(0.03, 0.12, 0.12, 0.9); g.rectangle("fill", px, py2, pw, ph2, 12 * u)
  g.setColor(CYAN); g.setLineWidth(2 * u); g.rectangle("line", px, py2, pw, ph2, 12 * u); g.setLineWidth(1)
  if ease < 0.98 then g.setColor(1, 1, 1, 1); return self:fadeOut(L) end
  local lh = 34 * u
  local help
  local pg = self.page
  if not pg then
    local cy = py + 14 * u
    if self.portrait then
      local _, _, _, qh = self.portraitQuad:getViewport()
      local sc = (110 * u) / qh
      g.setColor(1, 1, 1, 1); g.draw(self.portrait, self.portraitQuad, px + 14 * u, cy, 0, sc, sc)
    end
    local tx = px + 14 * u + 145 * u
    self:tx(self.player or "", tx, cy, 22 * u, GREEN)
    local st = self.st
    local secs = math.floor(st.playSeconds or 0)
    local lines = {
      { self:msg(P.MSG.id), ("%05d"):format((st.trainerId or (st.party and st.party[1] and st.party[1].otId) or 0) % 65536) },
      { self:msg(P.MSG.money), ("$%d"):format(st.money or 0) },
      { self:msg(P.MSG.coupons), ("%d"):format(st.coupons or 0) },
      { self:msg(P.MSG.time), ("%d:%02d"):format(math.floor(secs / 3600), math.floor(secs / 60) % 60) },
    }
    for i, l in ipairs(lines) do
      local y = cy + (8 + i * 21) * u
      self:tx(l[1], tx, y, 17 * u, GREEN)
      self:tx(l[2], tx, y, 17 * u, WHITE, "right", px + pw - tx - 14 * u)
    end
    local ey = cy + 134 * u
    for i, e in ipairs(P.ENTRIES) do
      local new = e[1] == "mailbox" and (function() for _, m in ipairs(self.st.mail or {}) do if m.new then return true end end end)()
      self:row(i, { x = px + 14 * u, y = ey + (i - 1) * lh, w = pw - 28 * u, h = lh - 4 * u }, self:msg(P.MSG[e[1]]), i == self.sel, u, new and "NEW" or nil, P.TITLE_AT[e[1]])
    end
    help = self:msg(P.MSG[P.ENTRIES[self.sel][2]])
  else
    local title = pg.kind == "memo" and P.MSG.pageMemo or pg.kind == "shadow" and P.MSG.pageShadow or P.MSG.pageMail
    local key = pg.kind == "memo" and "memo" or pg.kind == "shadow" and "shadow" or "mailbox"
    local ta = P.TITLE_AT[key]
    if not self:drawPiece("uv_pda_all_00", ta[1], ta[2], px + 14 * u, py + 8 * u, 26 * u, nil, ta[3], ta[4]) then
      self:tx(self:msg(title), px + 14 * u, py + 10 * u, 20 * u, GREEN)
    end
    local ly = py + 16 * u + lh
    if pg.kind == "mail" or pg.kind == "mailbox" then
      local list = self:mails()
      if pg.reading then
        local m = pg.reading
        self:tx(m.from, px + 14 * u, ly, 20 * u, GREEN)
        self:tx(m.subject, px + 14 * u, ly + lh, 20 * u, WHITE)
        self:wrapTx(self:anyText(m.body) or "", px + 14 * u, ly + lh * 2.2, 17 * u, pw - 28 * u, WHITE)
        help = self:msg(P.MSG.helpMail)
      else
        if #list == 0 then self:tx(self:msg(P.MSG.noInfo), px + 14 * u, ly, 18 * u, { 1, 1, 1, 0.7 }) end
        for i, m in ipairs(list) do
          self:row(i, { x = px + 14 * u, y = ly + (i - 1) * lh, w = pw - 28 * u, h = lh - 4 * u }, m.subject, i == pg.sel, u, m.rec.new and "NEW" or nil)
        end
        local m = list[pg.sel]
        help = m and m.from or self:msg(P.MSG.helpMail)
      end
    elseif pg.kind == "memo" then
      local list = self:memoRows()
      self:tx((self:msg(P.MSG.met):gsub("\0014", "")) .. #list, px, py + 12 * u, 18 * u, WHITE, "right", pw - 14 * u)
      if #list == 0 then self:tx(self:msg(P.MSG.noInfo), px + 14 * u, ly, 18 * u, { 1, 1, 1, 0.7 }) end
      local first = math.max(1, pg.sel - 7)
      for i = first, math.min(#list, first + 8) do
        self:row(i, { x = px + 14 * u, y = ly + (i - first) * lh, w = pw - 28 * u, h = lh - 4 * u }, self:speciesName(list[i]), i == pg.sel, u, nil)
      end
      help = self:msg(P.MSG.helpMemo)
    elseif pg.kind == "shadow" then
      local list = self:shadowRows()
      if #list == 0 then self:tx(self:msg(P.MSG.noInfo), px + 14 * u, ly, 18 * u, { 1, 1, 1, 0.7 }) end
      for i, e in ipairs(list) do
        local r = e.r
        local name, state = self:shadowRow(r) -- xdnat14: the game's list row (name only; HEART GAUGE column = Purified / gauge)
        self:row(i, { x = px + 14 * u, y = ly + (i - 1) * lh, w = pw - 28 * u, h = lh - 4 * u }, name, i == pg.sel, u, state)
      end
      local e = list[pg.sel]
      if e then
        if P.NAT14 then local id, vars = self:shadowDetail(e.r); help = self:msg(id, vars) -- xdnat14: 0x800504D8's line
        else help = self:msg(e.r.snagged and P.MSG.snagOk or (e.r.seen and P.MSG.snagFail) or P.MSG.spotted, { one = P.spotPlace(self.f, e.r.room) }) end -- xdnat12: the place name (was the raw room id "M6_out")
      else help = self:msg(P.MSG.helpShadow) end
    end
  end
  -- the help line
  g.setColor(0.05, 0.07, 0.08, 0.92); g.rectangle("fill", v.x, v.y + v.h - 56 * u, v.w, 56 * u)
  self:wrapTx(help or "", v.x + 24 * u, v.y + v.h - 50 * u, 16 * u, v.w - 48 * u, WHITE)
  self:fadeOut(L)
end

function P:fadeOut(L)
  local g, v = love.graphics, L.view
  if self.fade > 0 and self.phase == "out" then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", v.x, v.y, v.w, v.h) end
  g.setColor(1, 1, 1, 1)
end

function P:hudLine()
  return ("XD P*DA: page %s, mails %d, met %d, shadow %d, device %s"):format(tostring(self.page and self.page.kind), #(self.st.mail or {}),
    #self:memoRows(), #self:shadowRows(), tostring(self.dev ~= nil))
end

function P:release()
  if self.dev and self.dev.pf and self.dev.pf.texCache and self.dev.pf.texCache.release then pcall(self.dev.pf.texCache.release, self.dev.pf.texCache) end
  if self.canvas then self.canvas:release(); self.canvas = nil end
  if self.portrait then self.portrait:release(); self.portrait = nil end
end

return P
