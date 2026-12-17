-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD'S MENUS IN THE GAME'S OWN ART (round 9).
--
-- Installed over the round 6-8 menus (FieldEvents' message box / YES-NO /
-- world map / notes, FieldBag's field menu / bag / party / summary,
-- FieldShop's mart / heal / PC): when the cache has the UI index
-- (UiAssets, cacheVersion 8) these draw with the disc's menu atlases and
-- fonts (field/GameUi); otherwise the old port-drawn versions run.
--
-- Which piece is which is named here by WHERE it sits on its atlas (a
-- point as fractions of the atlas) - the atlases are the game's; their
-- rectangles are found at import. The LAYOUT (where a piece goes on the
-- 640 x 480 screen, how it is stretched) and the MOTION (slide-in, the hand
-- cursor's bob, the highlight's pulse, the box's grow) are the port's
-- reconstruction: the game positions and animates its menus in code
-- (FORMATS.md "Menu textures and fonts"), not from data we can read yet.

local GameUi = require("src.colosseum.field.GameUi")

local K = {}

-- ---- the pieces (atlas name, point inside the piece) ------------------------------------
K.P = {
  FRAME = { "menu_040", 0.5, 0.3 },     -- the field menu's frame (field_common)
  BOX = { "menu_040", 0.5, 0.9 },       -- the dark window (field_common)
  HAND = { "menu_032", 0.24, 0.83 },    -- the pointing hand
  NEXT = { "menu_032", 0.565, 0.72 },   -- the yellow "next" triangle
  PANEL = { "menu006", 0.4, 0.3 },      -- the bag's big green panel
  ICONBOX = { "menu006", 0.88, 0.2 },   -- its icon square
  WIDE = { "menu006", 0.4, 0.8 },       -- its wide panel
  PANEL_PC = { "menu007", 0.4, 0.3 },   -- the purple variant (the PC)
  WIDE_PC = { "menu007", 0.4, 0.8 },
  HEADER = { "menu_010", 0.25, 0.07 },  -- the striped title bar
  MONEY = { "menu_010", 0.5, 0.65 },    -- the coin + money bar
  QTY = { "menu_010", 0.17, 0.86 },     -- "x" and two digit boxes
  ARROW = { "menu_010", 0.93, 0.18 },   -- the blue arrow
  SEL_RED = { "menu002", 0.5, 0.63 },   -- the red outline (wide)
  SEL_BLUE = { "menu002", 0.5, 0.82 },  -- the blue outline (wide)
  HP = { "menu003", 0.31, 0.11 },       -- "HP" + the bar's frame
  INFO = { "menu_013", 0.14, 0.19 },    -- the summary's title label
  MAP = { "menu_039", 0.5, 0.5 },       -- the world map (world_map)
}

local function piece(ui, key)
  local d = K.P[key]
  return d and ui:piece(d[1], d[2], d[3]), d and d[1]
end
K.piece = piece

-- draw a named piece; nine-slice when c is given
local function put(ui, key, x, y, w, h, c)
  local p, tex = piece(ui, key)
  if not p then return false end
  if c then return ui:slice(tex, p, x, y, w or p.w, h or p.h, c) end
  return ui:draw(tex, p, x, y, w, h)
end
K.put = put

local WHITE, SHADOW = { 1, 1, 1, 1 }, { 0, 0, 0, 0.55 }
local GOLD = { 1, 0.86, 0.35, 1 }
local DARK = { 0.12, 0.14, 0.16, 1 }
K.F_MSG, K.F_MENU, K.F_SMALL = 0, 1, 2

local function clean(s)
  return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", " "))
end
K.clean = clean

-- the hand cursor, its finger at (x, y) pointing right; bobs left / right
local function hand(ui, x, y, s)
  local p, tex = piece(ui, "HAND")
  if not p then return end
  s = s or 0.55
  local w, h = p.w * s, p.h * s
  ui:draw(tex, p, x - w + GameUi.bob(3, 2.2) - 2, y - h / 2, w, h)
end
K.hand = hand

-- the selection outline around a row, pulsing
local function outline(ui, key, x, y, w, h)
  love.graphics.setColor(1, 1, 1, 0.55 + 0.45 * GameUi.pulse(1.6))
  put(ui, key, x, y, w, h, 10)
  love.graphics.setColor(1, 1, 1, 1)
end

-- a window (the dark box) with a grow-in: t = seconds since it opened
local function window(ui, x, y, w, h, t)
  local k = t and GameUi.ease(t / 0.12) or 1
  if k < 1 then
    local hh = math.max(4, h * k)
    return put(ui, "BOX", x, y + (h - hh) / 2, w, hh, 16), k
  end
  return put(ui, "BOX", x, y, w, h, 16), 1
end
K.window = window

-- round 10b: the money bar - its inside is see-through on the atlas, so the
-- amount (dark on whatever the field shows) was hard to read: a dark fill
-- inside the bar (past the coin) and the amount in white with a shadow
function K.moneyBar(ui, mp, mx, my, text)
  local g = love.graphics
  local coin = mp.h * 0.95
  g.setColor(0.04, 0.1, 0.09, 0.9)
  g.rectangle("fill", mx + coin * 0.75, my + mp.h * 0.18, mp.w - coin * 0.75 - mp.h * 0.2, mp.h * 0.64, mp.h * 0.3, mp.h * 0.3)
  g.setColor(1, 1, 1, 1)
  put(ui, "MONEY", mx, my)
  ui:text(K.F_MENU, text, mx, my + (mp.h - 18) / 2, { color = WHITE, shadow = SHADOW, align = "right", w = mp.w - 22 })
end

-- the visible part of the 640 x 480 space -> a bottom message area
local function msgRect(ui, L)
  -- round 12: the game's message box is window 0x40 (natives 7 / 54 / 182 / 224 run it):
  -- its one element's rectangle on the 640 x 480 frame (field/GameWindows)
  local W = ui.field and require("src.colosseum.field.GameWindows").get(ui.field)
  local el = W and W:window(0x40) and W:elements(0x40)[1]
  if el and el.e.w > 0 and el.e.h > 0 then return { x = el.e.x, y = el.e.y, w = el.e.w, h = el.e.h } end
  local x0, _, x1, y1 = ui:spaceOf(L)
  local w = math.min(580, x1 - x0 - 24)
  return { x = (640 - w) / 2, y = math.min(480, y1) - 118, w = w, h = 104 }
end
K.msgRect = msgRect

-- ======================================================================================
-- FieldEvents: the message box, YES / NO, the world map, notes
-- ======================================================================================
function K.events(E)
  local oldBox, oldMenus, oldRects, oldDraw = E.drawBox, E.drawMenus, E.menuRects, E.draw

  function E:drawBox(L)
    local ui = GameUi.get(self.f)
    if not ui then return oldBox(self, L) end
    local b = self.box
    if b ~= self.skinBox then
      -- grow only when a box appears (not on a page change or under a choice)
      self.skinBox = b
      if self.skinHadBox then self.skinBoxT = nil else self.skinBoxT = GameUi.now() end
    end
    self.skinHadBox = true
    ui:begin(L)
    local r = msgRect(ui, L)
    -- round 11: a four-line page (Miror B.'s) grows the box upwards
    local nl = #(b.pages[b.page] or {})
    if nl > 3 then local extra = (nl - 3) * 27; r = { x = r.x, y = r.y - extra, w = r.w, h = r.h + extra } end
    local t = self.skinBoxT and (GameUi.now() - self.skinBoxT) or nil
    local _, k = window(ui, r.x, r.y, r.w, r.h, t)
    if k >= 1 then
      local lines = b.pages[b.page] or {}
      local left = math.floor(b.shown)
      local lh = 27
      local y0 = r.y + (r.h - math.max(2, math.min(4, #lines)) * lh) / 2 + 2
      for i, l in ipairs(lines) do
        local part = E.cut(l, left)
        local n = #GameUi.codes(part)
        if n > 0 then
          ui:text(K.F_MSG, l, r.x + 30, y0 + (i - 1) * lh, { color = WHITE, shadow = SHADOW, max = n })
        end
        left = left - #l
        if left <= 0 then break end
      end
      if self:boxDone() and not self.choiceBox then
        local p, tex = piece(ui, "NEXT")
        if p then ui:draw(tex, p, r.x + r.w - 40, r.y + r.h - 30 + GameUi.bob(3, 2), p.w, p.h) end
      end
    end
    ui:finish()
  end

  -- game-space rectangles of the open menu (YES / NO or the map list)
  function E:skinMenu(ui, L)
    local out = {}
    if self.choiceBox then
      local m = msgRect(ui, L)
      local n = #self.choiceBox.opts
      local w, rh = 150, 32
      local x, y = m.x + m.w - w, m.y - n * rh - 30
      for i = 1, n do out[i] = { i = i, x = x + 10, y = y + 14 + (i - 1) * rh, w = w - 20, h = rh } end
      out.panel = { x = x, y = y, w = w, h = n * rh + 28 }
    elseif self.map then
      local n = #self.map.list
      local rh = math.min(28, math.floor(380 / math.max(1, n)))
      local x0 = ui:spaceOf(L)
      local x, y, w = math.max(x0 + 16, 24), 40, 270
      for i = 1, n do out[i] = { i = i, x = x + 10, y = y + 16 + (i - 1) * rh, w = w - 20, h = rh } end
      out.panel = { x = x, y = y, w = w, h = n * rh + 32 }
    end
    return out
  end

  function E:menuRects(L)
    local ui = GameUi.get(self.f)
    if not ui then return oldRects(self, L) end
    local r = self:skinMenu(ui, L)
    ui:begin(L); ui:finish() -- the transform for toScreen
    local out = {}
    for i, b in ipairs(r) do out[i] = ui:toScreen(b) end
    out.panel = ui:toScreen(r.panel)
    return out, self.f:font(20 * L.u)
  end

  function E:drawMenus(L)
    local ui = GameUi.get(self.f)
    if not ui then return oldMenus(self, L) end
    local g = love.graphics
    if self.choiceBox and self.lastPage and not self.box then
      self.box = { pages = { self.lastPage }, page = 1, shown = 1e9 }
      self.skinHadBox = true
      self:drawBox(L)
      self.box = nil
    end
    local m = self.choiceBox or self.map
    if m ~= self.skinMenuOf then self.skinMenuOf, self.skinMenuT = m, GameUi.now() end
    local t = GameUi.now() - self.skinMenuT
    ui:begin(L)
    local r = self:skinMenu(ui, L)
    if self.map then
      -- the disc's world map under the list, fading in
      local x0, y0, x1, y1 = ui:spaceOf(L)
      g.setColor(0, 0, 0, 0.85)
      g.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
      g.setColor(1, 1, 1, GameUi.ease(t / 0.25))
      put(ui, "MAP", 0, 0, 640, 480)
      g.setColor(1, 1, 1, 1)
    end
    local p = r.panel
    local _, k = window(ui, p.x, p.y, p.w, p.h, t)
    if k >= 1 then
      for i, b in ipairs(r) do
        local label = self.choiceBox and self.choiceBox.opts[i] or self.map.list[i].name
        local sel = i == m.sel
        ui:text(K.F_MENU, label, b.x + 34, b.y + (b.h - 18) / 2, { color = sel and GOLD or WHITE, shadow = SHADOW })
        if sel then hand(ui, b.x + 30, b.y + b.h / 2) end
      end
    end
    ui:finish()
  end

  -- notes ("Got POTION.") in a small window at the top
  function E:draw(L)
    local ui = GameUi.get(self.f)
    if not (ui and self.note) then
      if not self.box then self.skinHadBox = false end
      return oldDraw(self, L)
    end
    local note = self.note
    self.note = nil
    oldDraw(self, L)
    self.note = note
    if not self.box then self.skinHadBox = false end
    ui:begin(L)
    local w = 0
    for _, l in ipairs(note) do w = math.max(w, ui:textWidth(K.F_MENU, clean(l))) end
    w = math.min(600, w + 48)
    local h = #note * 24 + 28
    local x, y = (640 - w) / 2, 40
    window(ui, x, y, w, h)
    for i, l in ipairs(note) do ui:text(K.F_MENU, clean(l), x + 24, y + 14 + (i - 1) * 24, { color = WHITE, shadow = SHADOW }) end
    ui:finish()
  end
end

-- ======================================================================================
-- FieldBag: the field menu, the bag, the item actions, the party, the summary
-- ======================================================================================
K.MENU_SCALE = 1.3
-- the field menu frame cut in bands (texture rows of menu_040's frame):
-- top (its tab + the first row), one row (repeated), the last row + its tab
function K.frameBands(p)
  -- (the frame: a 16-row tab, rows of 43 with a 2-row line under each, the
  -- last row and a 16-row tab: 59 / 43 / 57 of its 159 rows)
  local row = math.floor(p.h * 0.2705 + 0.5)
  local top = math.floor(p.h * 0.371 + 0.5)
  local bottom = p.h - top - row
  return { { p.y, top }, { p.y + top, row }, { p.y + top + row, bottom } }, top, row
end

function K.bag(B)
  local oldDraw, oldRects = B.draw, B.rects

  -- game-space layout of the open page: rows {i, x, y, w, h}, tabs, panel
  function B:skinLayout(ui, L)
    local u = self.ui
    local out = { rows = {}, tabs = {} }
    local x0, _, x1 = ui:spaceOf(L)
    if u.kind == "menu" then
      local p = piece(ui, "FRAME")
      local s = K.MENU_SCALE
      local bands, top, row = K.frameBands(p or { y = 0, h = 160 })
      local fw = (p and p.w or 108) * s
      local x = math.min(640, x1) - fw - 20
      local y = 44
      local n = #B.MENU
      local first = y + (top - row / 2 - 2) * s
      for i = 1, n do out.rows[i] = { i = i, x = x, y = first + (i - 1) * row * s - row * s / 2, w = fw, h = row * s } end
      out.panel = { x = x, y = y, w = fw, h = (top + row * (n - 2) + (p and (p.h - top - row) or 60)) * s }
      out.frame = { x = x, y = y, s = s, bands = bands, reps = { 1, math.max(0, n - 2), 1 } }
    elseif u.kind == "bag" or u.kind == "action" then
      local list = self:tabItems(u.tab or (u.back and u.back.tab) or 1)
      local n = #list + 1
      local maxRows = 8
      local rh = 27
      local lu = u.kind == "bag" and u or u.back
      lu.top = lu.top or 1
      if lu.sel < lu.top then lu.top = lu.sel end
      if lu.sel > lu.top + maxRows - 1 then lu.top = lu.sel - maxRows + 1 end
      local x, y, w = 40, 96, 380
      out.panel = { x = x, y = y, w = w, h = maxRows * rh + 36 }
      for i = lu.top, math.min(n, lu.top + maxRows - 1) do
        out.rows[#out.rows + 1] = { i = i, x = x + 12, y = y + 18 + (i - lu.top) * rh, w = w - 24, h = rh }
      end
      out.header = { x = x + 40, y = 44, w = w - 80, h = 40 }
      out.tabs[1] = { k = (lu.tab - 2) % 5 + 1, x = x, y = 44, w = 40, h = 40 }
      out.tabs[2] = { k = (lu.tab % 5) + 1, x = x + w - 40, y = 44, w = 40, h = 40 }
      if u.kind == "action" then
        out.actRows = {}
        local ax, ay, aw = 440, 150, 160
        for i = 1, 3 do out.actRows[i] = { i = i, x = ax + 10, y = ay + 14 + (i - 1) * 30, w = aw - 20, h = 30 } end
        out.actPanel = { x = ax, y = ay, w = aw, h = 3 * 30 + 28 }
      end
    elseif u.kind == "party" then
      local party = self:party()
      local x, w, rh = 70, 420, 62
      for i = 1, #party do out.rows[i] = { i = i, x = x, y = 40 + (i - 1) * rh, w = w, h = rh - 6 } end
      out.rows[#party + 1] = { i = #party + 1, x = x + w - 150, y = 40 + #party * rh + 4, w = 150, h = 40 }
      out.panel = { x = x, y = 40, w = w, h = (#party + 1) * rh + 10 }
    else
      out.panel = { x = 60, y = 50, w = 520, h = 300 }
    end
    return out
  end

  function B:rects(L)
    local ui = GameUi.get(self.f)
    if not ui or not self.ui then return oldRects(self, L) end
    local lay = self:skinLayout(ui, L)
    ui:begin(L); ui:finish()
    local r = { rows = {}, tabs = {}, lh = 27 * (ui.s or 1), fn = self.f:font(19 * L.u) }
    local rows = lay.actRows or lay.rows
    for i, b in ipairs(rows) do r.rows[i] = ui:toScreen(b) end
    if self.ui.kind == "bag" then for i, t in ipairs(lay.tabs) do r.tabs[i] = ui:toScreen(t) end end
    r.panel = ui:toScreen(lay.actPanel or lay.panel)
    return r
  end

  local function drawList(self, ui, lay, u, active)
    local shop = self:shop()
    local list = self:tabItems(u.tab)
    local p = lay.panel
    put(ui, "WIDE", p.x, p.y, p.w, p.h, 18)
    -- the pocket's name between two arrows
    local hb = lay.header
    put(ui, "HEADER", hb.x, hb.y, hb.w, hb.h, 14)
    ui:text(K.F_MENU, clean(self:pocketText(B.TEXT.POCKETS[u.tab], "POCKET " .. u.tab)), hb.x, hb.y + 11,
      { color = WHITE, shadow = SHADOW, align = "center", w = hb.w })
    local ap, atex = piece(ui, "ARROW")
    if ap then
      local bob = active and GameUi.bob(2, 1.8) or 0
      love.graphics.draw(ui:texImage(atex), ui:quad(ui:texImage(atex), ap.x, ap.y, ap.w, ap.h), hb.x - 8 - bob, hb.y + 11, 0, -1, 1)
      ui:draw(atex, ap, hb.x + hb.w + 8 + bob, hb.y + 11, ap.w, ap.h)
    end
    for _, b in ipairs(lay.rows) do
      local id = list[b.i]
      local sel = b.i == u.sel
      if sel then outline(ui, "SEL_RED", b.x, b.y - 1, b.w, b.h + 2) end
      local name = id and shop and shop:itemName(id) or self:common(B.TEXT.CANCEL, "CANCEL")
      ui:text(K.F_MENU, name, b.x + 22, b.y + 5, { color = WHITE, shadow = SHADOW })
      if id then
        ui:text(K.F_MENU, ("x%d"):format(shop.st.bag[id] or 0), b.x, b.y + 5, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 14 })
      end
      if sel and active then hand(ui, b.x + 12, b.y + b.h / 2, 0.45) end
    end
    -- the icon square (the pocket's ball: item icons are not found yet)
    put(ui, "ICONBOX", 450, 96, 80, 80)
    local bp = ui:piece("menu_026", ((u.tab - 1) % 4 + 0.5) / 4, 0.5)
    if bp then ui:draw("menu_026", bp, 470, 116, 40, 40) end
    -- the description
    local id = list[u.sel]
    local it = id and self:item(id)
    local text
    if u.note then text = u.note
    elseif it then text = clean(self:pocketText(it.d, "") or "")
    else text = clean(self:pocketText(11015, "")) end
    return text
  end

  local function descBox(ui, L, text, key)
    local m = msgRect(ui, L)
    put(ui, key or "WIDE", m.x, m.y, m.w, m.h, 18)
    local lines = ui:wrap(K.F_MSG, text or "", m.w - 60)
    for i = 1, math.min(3, #lines) do
      ui:text(K.F_MSG, lines[i], m.x + 30, m.y + 14 + (i - 1) * 27, { color = WHITE, shadow = SHADOW })
    end
  end
  K.descBox = descBox

  local function hpBar(ui, x, y, w, m)
    local p, tex = piece(ui, "HP")
    if not p then return end
    local s = w / p.w
    ui:draw(tex, p, x, y, w, p.h * s)
    local k = (m.max or 0) > 0 and (m.hp or 0) / m.max or 0
    local want = k > 0.5 and "green" or (k > 0.2 and "yellow" or "red")
    local fill = ui:pieceBy("menu003", function(q)
      if not q.c or q.h > 9 or q.w < 20 or q.w > 40 then return false end
      local r, gg, b = q.c[1], q.c[2], q.c[3]
      if want == "green" then return gg > r + 30 and gg > b + 30 end
      if want == "yellow" then return r > 150 and gg > 120 and b < 110 end
      return r > gg + 60 and r > b + 60
    end)
    -- the bar's inside: past the "HP" label (a fifth of the piece), one pixel in
    local ix, iw = x + p.w * 0.17 * s, (p.w * 0.81) * s
    if fill and k > 0 then ui:draw("menu003", fill, ix, y + 2 * s, iw * k, (p.h - 4) * s) end
  end
  K.hpBar = hpBar

  function B:draw(L)
    local ui = GameUi.get(self.f)
    local u = self.ui
    if not ui or not u then return oldDraw(self, L) end
    if u ~= self.skinOf then
      -- the slide only when the menu opens (not between its pages)
      if not self.skinOf then self.skinT = GameUi.now() end
      self.skinOf = u
    end
    local g = love.graphics
    local t = GameUi.now() - (self.skinT or 0)
    ui:begin(L)
    local lay = self:skinLayout(ui, L)
    local shop = self:shop()
    if u.kind == "menu" then
      local fr = lay.frame
      local slide = (1 - GameUi.ease(t / 0.16)) * 180
      g.push(); g.translate(slide, 0)
      local p, tex = piece(ui, "FRAME")
      if p then ui:band(tex, p, fr.bands, fr.reps, fr.x, fr.y, fr.s) end
      for _, b in ipairs(lay.rows) do
        local sel = b.i == u.sel
        ui:text(K.F_MENU, self:label(B.MENU[b.i]), b.x + 12, b.y + (b.h - 18) / 2, { color = sel and GOLD or WHITE, shadow = SHADOW, scale = 0.92 })
        if sel then hand(ui, b.x + 6, b.y + b.h / 2, 0.5) end
      end
      -- money under the frame
      local mp = piece(ui, "MONEY")
      if mp then
        local mx, my = lay.panel.x + lay.panel.w - mp.w, lay.panel.y + lay.panel.h + 8
        K.moneyBar(ui, mp, mx, my, tostring(shop and shop.st.money or 0)) -- round 10b: readable
      end
      g.pop()
      if u.note then descBox(ui, L, u.note, "BOX") end
    elseif u.kind == "bag" then
      local text = drawList(self, ui, lay, u, true)
      descBox(ui, L, text)
    elseif u.kind == "action" then
      drawList(self, ui, lay, u.back, false)
      local ap = lay.actPanel
      window(ui, ap.x, ap.y, ap.w, ap.h)
      local labels = { self:common(B.TEXT.USE, "USE"), self:common(B.TEXT.TOSS, "TOSS"), self:common(B.TEXT.CANCEL, "CANCEL") }
      for _, b in ipairs(lay.actRows) do
        local sel = b.i == u.sel
        ui:text(K.F_MENU, labels[b.i], b.x + 34, b.y + 6, { color = sel and GOLD or WHITE, shadow = SHADOW })
        if sel then hand(ui, b.x + 30, b.y + b.h / 2, 0.45) end
      end
      descBox(ui, L, u.note or ((shop and shop:itemName(u.item) or "") .. "  x" .. tostring(shop and shop.st.bag[u.item] or 0)))
    elseif u.kind == "party" then
      local party = self:party()
      for _, b in ipairs(lay.rows) do
        local m = party[b.i]
        local sel = b.i == u.sel
        if m then
          put(ui, "WIDE", b.x, b.y, b.w, b.h, 16)
          if sel then outline(ui, "SEL_BLUE", b.x - 3, b.y - 3, b.w + 6, b.h + 6) end
          ui:text(K.F_MENU, m.name or "?", b.x + 24, b.y + 8, { color = WHITE, shadow = SHADOW })
          if m.level then ui:text(K.F_MENU, ("Lv%d"):format(m.level), b.x, b.y + 8, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 24 }) end
          hpBar(ui, b.x + 24, b.y + 34, 200, m)
          ui:text(K.F_MENU, ("%d/%d"):format(m.hp or 0, m.max or 0), b.x, b.y + 30, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 24 })
          if sel then hand(ui, b.x + 14, b.y + b.h / 2, 0.5) end
        else
          window(ui, b.x, b.y, b.w, b.h)
          ui:text(K.F_MENU, self:common(B.TEXT.CANCEL, "CANCEL"), b.x, b.y + 11, { color = sel and GOLD or WHITE, shadow = SHADOW, align = "center", w = b.w })
          if sel then hand(ui, b.x + 10, b.y + b.h / 2, 0.5) end
        end
      end
      local title = clean(self:pocketText(u.use and B.TEXT.USE_ON or B.TEXT.CHOOSE, "POKEMON"))
      descBox(ui, L, u.note or title)
    elseif u.kind == "summary" then
      local m = self:party()[u.mon] or {}
      local p = lay.panel
      put(ui, "WIDE", p.x, p.y, p.w, p.h, 18)
      put(ui, "INFO", p.x + 24, p.y + 18)
      ui:text(K.F_MSG, m.name or "?", p.x + 40, p.y + 64, { color = WHITE, shadow = SHADOW })
      if m.level then ui:text(K.F_MSG, ("Lv%d"):format(m.level), p.x + 300, p.y + 64, { color = WHITE, shadow = SHADOW }) end
      -- the five other stats (the species' base stats at this level; labels are the port's)
      if m.stats then
        local labels = { "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED" }
        for k = 1, 5 do
          ui:text(K.F_SMALL, labels[k], p.x + 40 + (k - 1) * 96, p.y + 150, { color = WHITE, shadow = SHADOW })
          ui:text(K.F_MENU, tostring(m.stats[k + 1]), p.x + 40 + (k - 1) * 96, p.y + 168, { color = WHITE, shadow = SHADOW })
        end
      end
      hpBar(ui, p.x + 40, p.y + 112, 260, m)
      ui:text(K.F_MENU, ("%d/%d"):format(m.hp or 0, m.max or 0), p.x + 310, p.y + 106, { color = WHITE, shadow = SHADOW })
      local st = m.status and ui:piece("menu008", 0.5, 0.06) -- a status label (placeholder party: none)
      if st and m.status then ui:draw("menu008", st, p.x + 40, p.y + 140) end
      descBox(ui, L, m.gift and ("A gift POKeMON (#%d)"):format(m.gift) or (m.species and "" or "A placeholder until battles bring real POKeMON."))
    end
    ui:finish()
  end
end

-- ======================================================================================
-- FieldShop: the mart, the heal, the PC
-- ======================================================================================
function K.shop(S)
  local oldDraw, oldRects = S.draw, S.rects

  function S:skinLayout(ui, L)
    local u = self.ui
    local out = {}
    local n = #(u.list or {}) + 1
    local maxRows = 7
    local rh = 27
    if u.sel < u.top then u.top = u.sel end
    if u.sel > u.top + maxRows - 1 then u.top = u.sel - maxRows + 1 end
    local x, y, w = 40, 104, 400
    out.panel = { x = x, y = y, w = w, h = maxRows * rh + 36 }
    for i = u.top, math.min(n, u.top + maxRows - 1) do
      out[#out + 1] = { i = i, x = x + 12, y = y + 18 + (i - u.top) * rh, w = w - 24, h = rh }
    end
    return out
  end

  function S:rects(L)
    local ui = GameUi.get(self.f)
    if not ui or not self.ui or self.ui.kind ~= "mart" then return oldRects(self, L) end
    local lay = self:skinLayout(ui, L)
    ui:begin(L); ui:finish()
    local r = { lh = 27 * (ui.s or 1), fn = self.f:font(19 * L.u) }
    for i, b in ipairs(lay) do r[i] = ui:toScreen(b) end
    r.panel = ui:toScreen(lay.panel)
    return r
  end

  function S:draw(L)
    local ui = GameUi.get(self.f)
    local u = self.ui
    if not ui or not u then return oldDraw(self, L) end
    local g = love.graphics
    if u ~= self.skinOf then self.skinOf, self.skinT = u, GameUi.now() end
    local t = GameUi.now() - self.skinT
    ui:begin(L)
    if u.kind == "heal" then
      -- the party's balls light one by one in a small window
      local n = math.max(1, #self.st.party)
      local w, h = 60 + n * 52, 84
      local x, y = (640 - w) / 2, 150
      window(ui, x, y, w, h, t)
      local lit = math.floor(u.t / ((u.tLen or S.HEAL_SECONDS) / (n + 1)))
      for i = 1, n do
        local bp = ui:piece("menu_026", 0.125, 0.5)
        g.setColor(1, 1, 1, i <= lit and 1 or 0.3)
        if bp then ui:draw("menu_026", bp, x + 30 + (i - 1) * 52 + 4, y + 20, 44, 44) end
      end
      g.setColor(1, 1, 1, 1)
    elseif u.kind == "pc" then
      local lines = { ("$%d   COUPONS %d"):format(self.st.money, self.st.coupons) }
      for _, m in ipairs(self.st.party) do lines[#lines + 1] = ("%s  %d/%d"):format(m.name, m.hp, m.max) end
      local ids = {}
      for id in pairs(self.st.bag) do ids[#ids + 1] = id end
      table.sort(ids)
      for _, id in ipairs(ids) do lines[#lines + 1] = ("%s x%d"):format(self:itemName(id), self.st.bag[id]) end
      local x, y, w = 60, 50, 520
      local rows = math.min(#lines, 11)
      put(ui, "WIDE_PC", x, y, w, rows * 24 + 48, 18)
      for i = 1, rows do ui:text(K.F_MENU, lines[i], x + 30, y + 24 + (i - 1) * 24, { color = WHITE, shadow = SHADOW }) end
      K.descBox(ui, L, "PC (placeholder: the PC box is not ported)", "WIDE_PC")
    else
      local lay = self:skinLayout(ui, L)
      local slide = (1 - GameUi.ease(t / 0.16)) * -200
      g.push(); g.translate(slide, 0)
      -- money
      local mp = piece(ui, "MONEY")
      if mp then
        K.moneyBar(ui, mp, 40, 44, ("$%d"):format(self.st.money)) -- round 10b: readable
      end
      local p = lay.panel
      put(ui, "WIDE", p.x, p.y, p.w, p.h, 18)
      for _, b in ipairs(lay) do
        local id = u.list[b.i]
        local sel = b.i == u.sel
        if sel then outline(ui, "SEL_RED", b.x, b.y - 1, b.w, b.h + 2) end
        ui:text(K.F_MENU, id and self:itemName(id) or "CANCEL", b.x + 22, b.y + 5, { color = WHITE, shadow = SHADOW })
        if id then ui:text(K.F_MENU, ("$%d"):format(self:price(id)), b.x, b.y + 5, { color = WHITE, shadow = SHADOW, align = "right", w = b.w - 14 }) end
        if sel and not u.qty then hand(ui, b.x + 12, b.y + b.h / 2, 0.45) end
      end
      g.pop()
      -- quantity: "x" and the digit boxes, the total under it
      if u.qty then
        local qp = piece(ui, "QTY")
        local id = u.list[u.sel]
        local qx, qy = 460, 200
        if qp then
          -- the two digit boxes are holes in the piece: a dark window
          -- behind them, the digits roll through them (K.digits)
          window(ui, qx + qp.w * 0.3, qy + qp.h * 0.18, qp.w * 0.65, qp.h * 0.6)
          K.digits(ui, self, u.qty, qx, qy, qp)
          put(ui, "QTY", qx, qy)
          local ap, atex = piece(ui, "ARROW")
          if ap then
            local bob = GameUi.bob(2, 2)
            local img = ui:texImage(atex)
            g.draw(img, ui:quad(img, ap.x, ap.y, ap.w, ap.h), qx + qp.w * 0.68, qy - 4 - bob, -math.pi / 2, 0.8, 0.8)
            g.draw(img, ui:quad(img, ap.x, ap.y, ap.w, ap.h), qx + qp.w * 0.52, qy + qp.h + 4 + bob, math.pi / 2, 0.8, 0.8)
          end
        end
        window(ui, qx - 10, qy + 90, 150, 44)
        ui:text(K.F_MENU, ("$%d"):format(self:price(id) * u.qty), qx - 10, qy + 103, { color = WHITE, shadow = SHADOW, align = "center", w = 150 })
      end
      -- the description (the item's own text from the bag's table) or the note
      local id = u.list[u.sel]
      local d = self:items()
      local it = id and d and d.items and d.items[id]
      local bag = self.f.bag
      local text = u.note or (it and bag and clean(bag:pocketText(it.d, "") or "")) or ""
      K.descBox(ui, L, text)
    end
    ui:finish()
  end
end

-- the quantity's two digits roll (old one up and out, new one in from below,
-- 0.1 s) inside the piece's holes (at 0.39-0.59 / 0.6-0.79 of its width,
-- 0.24-0.69 of its height); the port's motion, clipped to each hole
function K.digits(ui, owner, qty, qx, qy, qp)
  local s = ("%02d"):format(qty % 100)
  local st = owner.skinDigits or { s = s, from = s, t = -1 }
  if st.s ~= s then st.from, st.s, st.t = st.s, s, GameUi.now() end
  owner.skinDigits = st
  local k = st.t > 0 and GameUi.ease((GameUi.now() - st.t) / 0.1) or 1
  local centres = { 0.49, 0.69 }
  local hy, hh = qy + qp.h * 0.24, qp.h * 0.45
  local g = love.graphics
  for i = 1, 2 do
    local cx = qx + qp.w * centres[i]
    local hole = ui:toScreen({ x = cx - qp.w * 0.1, y = hy, w = qp.w * 0.2, h = hh })
    g.push("all")
    g.intersectScissor(hole.x, hole.y, hole.w, hole.h)
    local new, old = s:sub(i, i), st.from:sub(i, i)
    local ty = hy + (hh - 22) / 2
    if new ~= old and k < 1 then
      ui:text(K.F_MSG, old, cx - 20, ty - hh * k, { color = WHITE, align = "center", w = 40 })
      ui:text(K.F_MSG, new, cx - 20, ty + hh * (1 - k), { color = WHITE, align = "center", w = 40 })
    else
      ui:text(K.F_MSG, new, cx - 20, ty, { color = WHITE, align = "center", w = 40 })
    end
    g.pop()
  end
end

return K
