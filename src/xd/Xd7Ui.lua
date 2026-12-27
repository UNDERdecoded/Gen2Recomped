-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE GAME'S FONTS AND THE FIELD'S TALK BOX (round 7).
--
-- From the disc (Xd7Import, the user's cache):
--   * start.dol's two bitmap fonts (id 0: 22 px, id 1: 18 px) with the menu
--     fonts' symbols added (pda_menu's font: the STAR of P*DA, U+2605), drawn
--     through the Colosseum GameUi text path (one SpriteBatch a string);
--   * the talk box's picture uv_common_kaiwa00 (common.fsys): its pixels give
--     the box's body (dark, translucent), its outline and the speaker tab's
--     lighter grey - read from the picture at run time, not stored.
-- RECONSTRUCTED: the box's place and size on the 640 x 480 frame, the tab's
-- place (the game's window code for the talk box is not read).

local U = {}
U.__index = U

U.BOX = { x = 40, y = 356, w = 560, h = 104, r = 8, pad = 18, line = 26 }
U.TAB = { h = 26, padX = 14 }
U.FONT = 0

function U.get(field)
  if not field or not field.cache then return nil end
  if field.xd7ui ~= nil then return field.xd7ui or nil end
  local doc = require("src.xd.Xd7Import").load(field.cache)
  if not (doc and doc.fonts and #doc.fonts > 0) then field.xd7ui = false; return nil end
  local G = require("src.colosseum.field.GameUi")
  local gu = setmetatable({ field = field, doc = { textures = {}, fonts = doc.fonts }, images = {}, quads = {}, batches = {}, nb = 0,
    fonts = {}, stats = { images = 0, bytes = 0, batches = 0 } }, G)
  for _, f in ipairs(doc.fonts) do if not gu.fonts[f.id] then gu.fonts[f.id] = f end end
  local self = setmetatable({ f = field, doc = doc, g = gu, pics = {} }, U)
  self:colours()
  field.xd7ui = self
  return self
end

-- a picture of the import's window art (XdGtx: paletted GTX)
function U:pic(name)
  if self.pics[name] ~= nil then return self.pics[name] or nil end
  local rel = self.doc.ui and self.doc.ui[name]
  local s = rel and self.f.cache:read(rel)
  local ok, rgba, w, h = false, nil, nil, nil
  if s then ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s) end
  if not (ok and rgba) then self.pics[name] = false; return nil end
  local data = love.image.newImageData(w, h, "rgba8", rgba)
  self.pics[name] = { data = data, img = love.graphics.newImage(data), w = w, h = h }
  return self.pics[name]
end

-- the box's colours from uv_common_kaiwa00's own pixels (body, outline, tab)
function U:colours()
  self.col = { body = { 0.07, 0.07, 0.07, 0.71 }, line = { 0, 0, 0, 1 }, tab = { 0.4, 0.4, 0.4, 0.57 } }
  local p = self:pic("uv_common_kaiwa00")
  if not p then return end
  local function at(x, y) local r, g, b, a = p.data:getPixel(math.min(p.w - 1, x), math.min(p.h - 1, y)); return { r, g, b, a } end
  self.col.body = at(p.w - 4, math.floor(p.h * 0.7))
  self.col.tab = at(math.floor(p.w * 0.25), math.floor(p.h * 0.7))
  self.col.line = at(p.w - 4, 0)
  self.col.line[4] = 1
end

-- text in the game's font (640 x 480 units, inside begin / finish)
function U:text(s, x, y, opts) return self.g:text(opts and opts.font or U.FONT, s, x, y, opts) end
function U:width(s, font) return self.g:textWidth(font or U.FONT, s) end

-- the talk box (FieldEvents' box: pages of lines, the typed count `shown`)
function U:drawTalk(ev, L)
  local b = ev.box
  if not b then return end
  do local X = require("src.xd.Xd24Msg"); if X.ON then self.g:begin(L); local ok, drawn = pcall(X.drawEvents, self, ev); self.g:finish(); if ok and drawn then return end end end -- xd20 (r24 menus): window 0x52 as start.dol draws it (Xd24Msg)
  self.g:begin(L)
  local ok, err = pcall(self.drawTalkIn, self, ev, b)
  self.g:finish()
  if not ok then error(err, 0) end
end

function U:drawTalkIn(ev, b)
  local g = love.graphics
  local B = U.BOX
  local name = ev.boxSpeaker7
  if name and name ~= "" then
    local tw = self:width(name, 1) + 2 * U.TAB.padX
    g.setColor(self.col.tab); g.rectangle("fill", B.x + 12, B.y - U.TAB.h + 4, tw, U.TAB.h, 6, 6)
    g.setColor(self.col.line); g.rectangle("line", B.x + 12, B.y - U.TAB.h + 4, tw, U.TAB.h, 6, 6)
    self:text(name, B.x + 12 + U.TAB.padX, B.y - U.TAB.h + 8, { font = 1, color = { 1, 1, 1, 1 } })
  end
  g.setColor(self.col.body); g.rectangle("fill", B.x, B.y, B.w, B.h, B.r, B.r)
  g.setColor(self.col.line); g.setLineWidth(2); g.rectangle("line", B.x, B.y, B.w, B.h, B.r, B.r); g.setLineWidth(1)
  local lines = b.pages[b.page] or {}
  local left = math.floor(b.shown or 0)
  for i, l in ipairs(lines) do
    local n = 0
    for _ in l:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
    self:text(l, B.x + B.pad, B.y + 14 + (i - 1) * B.line, { color = { 1, 1, 1, 1 }, max = left })
    left = left - #l
    if left <= 0 then break end
  end
  if ev:boxDone() then
    local t = love.timer.getTime()
    local ax, ay = B.x + B.w - 26, B.y + B.h - 18 + math.sin(t * 6) * 2
    g.setColor(1, 1, 1, 1)
    g.polygon("fill", ax - 7, ay - 5, ax + 7, ay - 5, ax, ay + 4)
  end
end

-- the field menu's pages (FieldBag: the menu, POKeMON, ITEMS) in the game's font, the talk box's
-- colours and the root menu's cursor (uv_str_root_csr: the red dot); a Shadow POKeMON's row
-- carries SHADOW and its heart gauge's share (XdState: heart / heartMax). The rows' places are
-- FieldBag's (RECONSTRUCTED; the root menu's window code is not read).
function U:drawBag(bag, L)
  local u = bag.ui
  do local okX, drawn = pcall(require("src.xd.Xd20Menu").draw, self, bag, L); if okX and drawn then return true end end -- xd20: the MART / PC (Xd20Menu)
  if u and u.kind == "menu" then -- xd11: the game's own START menu layout (Xd10Menu.drawStart)
    local X12 = require("src.xd.Xd12Menu")
    local entries22 = X12.portEntries(X12.hasPda(self.f)) -- xd20 (r22 menus): + the port's OPTIONS row
    local labels = X12.labels(self.f, entries22) -- xd12: the game's rows (POKeMON, P*DA, ITEMS, SAVE, EXIT)
    u.t13 = u.t13 or love.timer.getTime() -- xd13: the slide-in (Xd10Menu.drawStart's open motion)
    do local ok21, drawn21 = pcall(require("src.xd.Xd10Menu").drawStart21, self, labels, u.sel, L, u, (#entries22 - #X12.entries(X12.hasPda(self.f)) > 0) and (#entries22 - #X12.entries(X12.hasPda(self.f))) or false); if ok21 and drawn21 then return true end end -- discord4: the count of port rows (OPTIONS, DISCORD) -- xd20 (r21 menus): the START window from its own elements + animations (Xd21Win)
    local okS, drawn = pcall(require("src.xd.Xd10Menu").drawStart, self, labels, u.sel, L, love.timer.getTime() - u.t13)
    if okS and drawn then return true end
  end
  if u and u.kind == "options22" and u.scr then -- xd20 (r22 menus): the OPTIONS screen (Xd22Options)
    local now = love.timer.getTime()
    pcall(u.scr.update, u.scr, now - (u.t22 or now)); u.t22 = now
    local okO = pcall(u.scr.draw, u.scr)
    if okO then return true end
  end
  if u and u.kind == "save12" then -- xd12: the SAVE window (Xd12Menu)
    local okV, drawn = pcall(require("src.xd.Xd12Menu").drawSave, self, bag, L)
    if okV and drawn then return true end
  end
  if u and u.kind == "summary" then -- xd11: the four summary pages (Xd11Summary)
    local okM, drawn = pcall(require("src.xd.Xd11Summary").draw, self, bag, L)
    if okM and drawn then return true end
  end
  if u and u.kind == "item46" then -- xd46m: the item window over the bag (Xd46Bag)
    local okI, drawn = pcall(require("src.xd.Xd46Bag").drawItem, self, bag, L)
    if okI and drawn then return true end
  end
  if u and u.kind == "bag" then -- xd11: the game's own ITEMS screen (Xd11Bag)
    local okB, drawn = pcall(require("src.xd.Xd11Bag").draw, self, bag, L)
    if okB and drawn then return true end
  end
  if u and u.kind == "party" then -- xd11: the game's own party screen (pocket_menu art, Xd11Party)
    u.t13 = u.t13 or love.timer.getTime() -- xd13: the panels slide in (Xd11Party)
    local okP, drawn = pcall(require("src.xd.Xd11Party").draw, self, bag, L, love.timer.getTime() - u.t13)
    if okP and drawn then return true end
  end
  local r = bag:rects(L)
  local g = love.graphics
  local p = r.panel
  local k = L.u or 1
  g.setColor(self.col.body); g.rectangle("fill", p.x, p.y, p.w, p.h, 10 * k, 10 * k)
  g.setColor(self.col.line); g.setLineWidth(2 * k); g.rectangle("line", p.x, p.y, p.w, p.h, 10 * k, 10 * k); g.setLineWidth(1)
  local csr = self:pic("uv_str_root_csr")
  local scale = (r.lh * 0.8) / 22
  local function txt(sv, x, y, col, font) self.g:text(font or 0, sv, x, y, { scale = scale, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } }) end
  local m10 = (function() local ok, M10 = pcall(require, "src.xd.Xd10Menu"); return ok and M10.get(self) or nil end)() -- xd10: the root menu's own pieces
  if m10 then pcall(function() local M10 = require("src.xd.Xd10Menu"); g.setColor(1, 1, 1, 1); M10.plate(m10, "HEAD", p.x + 6 * k, p.y + 6 * k, math.min(p.w * 0.6, 320 * k), 40 * k); M10.plate(m10, "BAR", p.x + 6 * k, p.y + p.h - 34 * k, p.w - 12 * k, 28 * k) end) end -- xd10
  local function row(b, text, right, rightCol)
    local y = b.y + (b.h - 22 * scale) / 2
    if m10 then pcall(function() g.setColor(1, 1, 1, 1); require("src.xd.Xd10Menu").capsule(m10, b.i == u.sel and "SEL" or "ROW", b.x, b.y + 2 * k, b.w, b.h - 4 * k) end) end -- xd10
    if b.i == u.sel then
      g.setColor(1, 1, 1, 0.12); g.rectangle("fill", b.x, b.y + 2 * k, b.w, b.h - 4 * k, 6 * k, 6 * k)
      if csr then
        local q = love.graphics.newQuad(0, 0, math.min(csr.w, 26), csr.h, csr.w, csr.h)
        g.setColor(1, 1, 1, 1); g.draw(csr.img, q, b.x + 2 * k, b.y + (b.h - csr.h * scale) / 2, 0, scale, scale)
      end
    end
    txt(text, b.x + 34 * k, y)
    if right then
      local w = self.g:textWidth(1, right) * scale * 0.85
      self.g:text(1, right, b.x + b.w - w - 10 * k, y + 4 * k, { scale = scale * 0.85, color = rightCol or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } })
    end
  end
  local shop = bag:shop()
  local title, foot
  if u.kind == "menu" then
    title = "MENU"
    for _, b in ipairs(r.rows) do row(b, bag:label(require("src.colosseum.field.FieldBag").MENU[b.i])) end
    foot = u.note or ("$" .. tostring(shop and shop.st.money or 0))
  elseif u.kind == "party" then
    title = u.prompt or bag:label("POKEMON") -- xd9: the party picker's prompt (Xd8Field)
    local party = bag:party()
    for _, b in ipairs(r.rows) do
      local m = party[b.i]
      if m then
        local right = ("HP %d/%d"):format(m.hp or 0, m.max or 0)
        local col
        if m.shadow and not m.purified then -- xd9
          local pct = m.heartMax and m.heartMax > 0 and math.floor(100 * (m.heart or 0) / m.heartMax + 0.5) or 100
          right = ("SHADOW %d%%  %s"):format(pct, right)
          col = { 0.8, 0.55, 1, 1 }
        end
        row(b, tostring(m.name or "?") .. "  Lv" .. tostring(m.level or "?"), right, col)
      else row(b, bag:common(require("src.colosseum.field.FieldBag").TEXT.CANCEL, "CANCEL")) end
    end
  elseif u.kind == "bag" then
    title = bag:label("ITEMS")
    local list = bag:tabItems(u.tab)
    for _, b in ipairs(r.rows) do
      local id = list[b.i]
      if id then row(b, shop:itemName(id), "x" .. tostring(shop.st.bag[id] or 0)) else row(b, "CANCEL") end
    end
  else
    return false
  end
  txt(title or "", p.x + 18 * k, p.y + 12 * k, { 0.45, 0.95, 0.95, 1 })
  if foot then txt(foot, p.x + 18 * k, p.y + p.h - 40 * k, { 1, 0.85, 0.3, 1 }) end
  return true
end

function U.skinBag(field)
  local bag = field and field.bag
  if not bag or bag._xd7skin then return end
  local ui = U.get(field)
  if not ui then return end
  bag._xd7skin = true
  pcall(function() require("src.xd.Xd46Bag").install(bag) end) -- xd46m
  local oKeyS = bag.keypressed
  bag.keypressed = function(b, key) -- xd11: left / right turn the summary's pages
    local ok46, used46 = pcall(require("src.xd.Xd46Bag").key, b, key) -- xd46m: the item window USE / GIVE / TOSS, X MOVE / R SORT
    if ok46 and used46 then return true end
    if not ok46 then require("src.xd.Xd46Bag").err = tostring(used46) end -- xd46m: kept for the harness
    local ok20, used20 = pcall(require("src.xd.Xd20Menu").key, b, key) -- xd20: the MART / PC / party ITEM (Xd20Menu)
    if ok20 and used20 then return true end
    local okK, used = pcall(require("src.xd.Xd11Summary").key, b, key)
    if okK and used then return true end
    local okM, usedM = pcall(require("src.xd.Xd12Menu").key, b, key) -- xd12: the START menu's rows and SAVE
    if okM and usedM then return true end
    return oKeyS(b, key)
  end
  local oTouch = bag.touchpressed -- xd20: the MART / PC by touch (Xd20Menu.touchKey)
  bag.touchpressed = function(b, L, x, y, ...)
    if b.ui and (b.ui.kind == "mart20" or b.ui.kind == "pc20") then local k = require("src.xd.Xd20Menu").touchKey(L, x, y); return b:keypressed(k) end
    if b.ui and b.ui.kind == "options22" and b.ui.scr then b.ui.scr:touchpressed(x, y); return true end -- xd20 (r22 menus)
    if b.ui and b.ui.kind == "summary" then local ok38, u38 = pcall(require("src.xd.Xd38Summary").touch, b, L, x, y); if ok38 and u38 ~= false then return true end end -- xd38m: the summary's digits / halves / B capsule / move rows
    return oTouch(b, L, x, y, ...)
  end
  local oRects = bag.rects
  bag.rects = function(b, L) -- xd11: the START menu's rows where Xd10Menu draws them (touch)
    if b.ui and b.ui.kind == "menu" and require("src.xd.Xd10Menu").get(ui) then return require("src.xd.Xd10Menu").startRects(L, #require("src.xd.Xd12Menu").portEntries(require("src.xd.Xd12Menu").hasPda(b.f))) end -- xd20 (r22 menus): + OPTIONS
    if b.ui and b.ui.kind == "options22" then return { panel = { x = L.view.x, y = L.view.y, w = L.view.w, h = L.view.h }, rows = {}, tabs = {}, lh = 1 } end -- xd20 (r22 menus)
    if b.ui and b.ui.kind == "party" and require("src.xd.Xd11Party").pic(ui, "uv_pkm_panel_00") then return require("src.xd.Xd11Party").rects(b, L) end -- xd11
    if b.ui and b.ui.kind == "bag" then return require("src.xd.Xd11Bag").rects(b, L) end -- xd11
    if b.ui and (b.ui.kind == "mart20" or b.ui.kind == "pc20") then return { panel = { x = L.view.x, y = L.view.y, w = L.view.w, h = L.view.h }, rows = {}, tabs = {}, lh = 1 } end -- xd20: keys only (touch: A where tapped is not mapped)
    return oRects(b, L)
  end
  local oClose = bag.close -- xd20 (r21 menus): the START window's close animation (7) runs after the menu closes
  bag.close = function(b, ...)
    if b.ui and b.ui.kind == "menu" and b.ui.win21 then pcall(function() require("src.xd.Xd21Win").close(b.ui.win21); b._closing21 = b.ui.win21 end) end
    return oClose(b, ...)
  end
  local oDraw = bag.draw
  bag.draw = function(b, L)
    if b._closing21 then -- xd20 (r21 menus)
      if b.ui then b._closing21 = nil
      else
        local okC, drawn = pcall(require("src.xd.Xd10Menu").drawClosing21, ui, b._closing21, L)
        if not (okC and drawn) then b._closing21 = nil end
      end
    end
    if b.ui and b.ui.kind == "menu" then pcall(require("src.xd.Xd47Pda").dimField, b.ui, L) end -- xd47m: START halves the field behind it (Dolphin p44 f20 -> f60)
    if b.ui and (b.ui.kind == "menu" or b.ui.kind == "party" or b.ui.kind == "bag" or b.ui.kind == "summary" or b.ui.kind == "save12" or b.ui.kind == "item46" or b.ui.kind == "mart20" or b.ui.kind == "pc20" or b.ui.kind == "options22") then -- xd20 (r22 menus): + OPTIONS; xd11: + the summary; xd12: + SAVE; xd20: + MART / PC
      local ok, drawn = pcall(ui.drawBag, ui, b, L)
      if ok and drawn then return end
    end
    return oDraw(b, L)
  end
end

-- install on a field's events (an XD floor): the box in the game's font and colours
function U.install(field)
  local ev = field and field.events
  if not ev or ev._xd7box then return end
  local ui = U.get(field)
  if not ui then return end
  ev._xd7box = true
  pcall(U.skinBag, field)
  pcall(function() require("src.xd.Xd20Menu").install(field) end) -- xd20: the menu natives (MART 40.39, PC 38.38) and the window sounds
  if not field._xd11font then -- xd11: no LOVE font in XD: everything the field prints (summary, mart, choice boxes, notes) goes through the disc font
    field._xd11font = true
    local oFieldDraw = field.draw
    field.draw = function(f, ...) return require("src.xd.XdBattleHud").withDiscFont({ f = f }, oFieldDraw, f, ...) end
  end
  pcall(require("src.xd.Xd24Msg").installEvents, ev, field) -- xd20 (r24 menus): typing x 3 while A / B is held, no skip, the page sound 0x11
  pcall(require("src.xd.XdNat9").installEvents, ev, field) -- xdnat9: the money window 0xD8 (40.67 / 40.68) drawn over the field
  local oDraw = ev.drawBox
  ev.drawBox = function(e, L)
    local ok = pcall(ui.drawTalk, ui, e, L)
    if not ok then return oDraw(e, L) end
  end
end

return U
