-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD MENU, THE BAG AND THE PARTY (round 8), for field/Field.
--
-- Opened with M / Tab, the pad's START or the touch MENU button when no
-- message, scene or shop is up. Every label is the disc's own text (the
-- user's cache): the field menu's entries are common-text lines 310-314
-- (POKeMON, ITEMS, P*DA, HALT, EXIT), the item actions 305 / 307 / 308
-- (USE, TOSS, CANCEL), the bag's pocket tabs and prompts pocket_menu's
-- 11001-11005 / 11101 / 11105, an item's description pocket_menu's line of
-- the item table's description id (ColosseumItems). Layout: our own panels
-- (the game's menu art is a later polish item).
--
--   POKeMON  the party (field/FieldShop's state: placeholders until battles
--            bring real POKeMON; a script's gift, native 217, adds one):
--            names, HP; A on one shows its summary
--   ITEMS    the bag by pocket (the item table's pocket byte: 2 items,
--            1 balls, 4 TMs, 3 berries, 5 key items + 6 scents); USE on an
--            item that restores HP (pocket 2, the item's parameter = the HP
--            it restores) asks which POKeMON and heals it; USE on an item a
--            room script registered (native 17) runs that room function;
--            TOSS drops one
--   P*DA / HALT  not ported (a note)

local B = {}
B.__index = B

B.TEXT = { POKEMON = 310, ITEMS = 311, PDA = 312, HALT = 313, EXIT = 314, USE = 305, TOSS = 307, CANCEL = 308,
  CHOOSE = 11101, USE_ON = 11105, POCKETS = { 11001, 11002, 11003, 11004, 11005 } }
-- the tabs in the menu's order -> the item table's pocket values
B.POCKET_OF_TAB = { { 2 }, { 1 }, { 4 }, { 3 }, { 5, 6 } }
B.HEAL_POCKET = 2
B.POCKET_MENU = "data/generated/colosseum_text/pocket_menu.lua"

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

function B.new(field)
  return setmetatable({ f = field, ui = nil, stats = { opened = 0, used = 0, healed = 0, tossed = 0 } }, B)
end

-- ---- data ---------------------------------------------------------------------------
function B:shop() return self.f.scripts and self.f.scripts.shop end

-- control codes out; the black star (U+2605: "P*DA") is not in LOVE's default font
local function clean(s) return ((s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("\226\152\133", "*")) end

function B:common(id, fallback)
  local shop = self:shop()
  local c = shop and shop:common()
  local s = c and c[id]
  if type(s) == "string" and #clean(s) > 0 then return clean(s) end
  return fallback
end

function B:pocketText(id, fallback)
  if self.pt == nil then
    local ok, v = pcall(self.f.cache.loadLua, self.f.cache, B.POCKET_MENU)
    self.pt = ok and type(v) == "table" and v or false
  end
  local s = self.pt and self.pt[id]
  if type(s) == "string" and #clean(s) > 0 then return s end
  return fallback
end

function B:item(id)
  local shop = self:shop()
  local d = shop and shop:items()
  return d and d.items and d.items[id] or nil
end

-- the bag's items of tab k: { id, ... } (sorted by id)
function B:tabItems(k)
  local shop = self:shop()
  local out = {}
  if not shop then return out end
  local want = {}
  for _, p in ipairs(B.POCKET_OF_TAB[k] or {}) do want[p] = true end
  for id, n in pairs(shop.st.bag) do
    local it = self:item(id)
    if n > 0 and it and want[it.b] then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

function B:party() local s = self:shop(); return s and s.st.party or {} end

-- ---- open / close -------------------------------------------------------------------
function B:canOpen()
  local f = self.f
  if self.ui then return false end
  if f.events and f.events:busy() then return false end
  return true
end

function B:open()
  if not self:canOpen() then return false end
  self.ui = { kind = "menu", sel = 1 }
  self.stats.opened = self.stats.opened + 1
  return true
end

function B:close() self.ui = nil end

B.MENU = { "POKEMON", "ITEMS", "PDA", "EXIT" }

-- ---- actions ------------------------------------------------------------------------
function B:say(s) if self.ui then self.ui.note = s end end

-- is there one of this item to use? (HEART OF ORRE's HM discs are reusable and never counted in the bag)
function B:hasLeft(id)
  local shop = self:shop()
  if not (shop and shop.st and shop.st.bag) then return false end
  local H = package.loaded["src.colosseum.plus.hm.HmItems"]
  if H and H.number and H.number(id) then return true end
  return (shop.st.bag[id] or 0) > 0
end

-- use item id on party member i (an HP item)
function B:useOn(id, i)
  local shop = self:shop()
  local m = self:party()[i]
  local it = self:item(id)
  if not (shop and m and it) then return false end
  local v = it.v or 0
  if v <= 0 or m.hp >= m.max then self:say("It won't have any effect."); return false end
  local before = m.hp
  m.hp = math.min(m.max, m.hp + v)
  shop:add(id, -1) -- saves
  self.stats.used = self.stats.used + 1
  self.stats.healed = self.stats.healed + (m.hp - before)
  self.lastUse = { id = id, mon = i, from = before, to = m.hp }
  self:say(("%s's HP was restored by %d point(s)."):format(m.name, m.hp - before))
  return true
end

function B:use(id)
  local it = self:item(id)
  local sc = self.f.scripts
  if sc and sc.itemUse and sc.itemUse[id] then
    -- a room script registered this item (native 17): its function runs
    self:close()
    sc:runFunction(sc.itemUse[id] % 65536, "item", { id }) -- round 30: the item is the function's first parameter (0x8000D710 -> 0x8012BAD0 (fn, item, ...))
    return true
  end
  if it and it.b == B.HEAL_POCKET and (it.v or 0) > 0 then
    self.ui = { kind = "party", sel = 1, use = id, back = self.ui and self.ui.back or self.ui }
    return true
  end
  self:say("This can't be used here.")
  return false
end

-- ---- input --------------------------------------------------------------------------
local function wrap(i, n) return n > 0 and ((i - 1) % n + 1) or 1 end

function B:keypressed(key)
  local u = self.ui
  if not u then
    if key == "m" or key == "tab" then return self:open() end
    return false
  end
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  if u.kind == "menu" then
    if up then u.sel = wrap(u.sel - 1, #B.MENU) elseif down then u.sel = wrap(u.sel + 1, #B.MENU)
    elseif Bk[key] or key == "m" or key == "tab" then self:close()
    elseif A[key] then
      local e = B.MENU[u.sel]
      if e == "POKEMON" then self.ui = { kind = "party", sel = 1, back = u }
      elseif e == "ITEMS" then self.ui = { kind = "bag", tab = 1, sel = 1, back = u }
      elseif e == "PDA" then u.note = "The P*DA is not ported yet."
      else self:close() end
    end
    return true
  end
  if u.kind == "bag" then
    local list = self:tabItems(u.tab)
    if left then u.tab, u.sel = wrap(u.tab - 1, 5), 1
    elseif right then u.tab, u.sel = wrap(u.tab + 1, 5), 1
    elseif up then u.sel = wrap(u.sel - 1, #list + 1)
    elseif down then u.sel = wrap(u.sel + 1, #list + 1)
    elseif Bk[key] then self.ui = u.back
    elseif A[key] then
      if u.sel > #list then self.ui = u.back
      else self.ui = { kind = "action", item = list[u.sel], sel = 1, back = u } end
    end
    return true
  end
  if u.kind == "action" then
    if up then u.sel = wrap(u.sel - 1, 3) elseif down then u.sel = wrap(u.sel + 1, 3)
    elseif Bk[key] then self.ui = u.back
    elseif A[key] then
      if u.sel == 1 then
        if not self:use(u.item) then
          local note = u.note
          self.ui = u.back
          self.ui.note = note
        end
      elseif u.sel == 2 then
        local shop = self:shop()
        if shop then shop:add(u.item, -1); self.stats.tossed = self.stats.tossed + 1 end
        self.ui = u.back
        self.ui.note = "Threw away one."
      else self.ui = u.back end
    end
    return true
  end
  if u.kind == "party" then
    local party = self:party()
    local n = #party + 1
    if up then u.sel = wrap(u.sel - 1, n) elseif down then u.sel = wrap(u.sel + 1, n)
    elseif Bk[key] then self.ui = u.back
    elseif A[key] then
      if u.sel > #party then self.ui = u.back
      elseif u.use and not self:hasLeft(u.use) then
        u.note = "None left." -- oneitem1 (user: one POTION healed three POKeMON, one MAX REVIVE woke three): this list stays open after a use
      elseif u.use then
        self:useOn(u.use, u.sel)
        local shop = self:shop()
        if not (shop and (shop.st.bag[u.use] or 0) > 0) then u.note = (u.note or "") .. "  (none left)" end
      else self.ui = { kind = "summary", mon = u.sel, back = u } end
    end
    return true
  end
  if u.kind == "summary" then
    if A[key] or Bk[key] then self.ui = u.back end
    return true
  end
  return true
end

function B:gamepadpressed(b)
  if not self.ui then
    if b == "start" then return self:open() end
    return false
  end
  local map = { a = "return", b = "escape", start = "escape", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }
  return self:keypressed(map[b] or b)
end

-- ---- layout / touch -----------------------------------------------------------------
function B:rects(L)
  local u = self.ui
  local fn = self.f:font(19 * L.u)
  local lh = math.floor(fn:getHeight() * 1.5)
  local w = math.floor(math.min(L.view.w - 32 * L.u, 600 * L.u))
  local rows, top = {}, 0
  local count
  if u.kind == "menu" then count = #B.MENU
  elseif u.kind == "bag" then count = #self:tabItems(u.tab) + 1; top = 44 * L.u
  elseif u.kind == "action" then count = 3
  elseif u.kind == "party" then count = #self:party() + 1
  else count = 0 end
  local maxRows = math.max(3, math.floor((L.view.h - 200 * L.u - top) / lh))
  u.top = u.top or 1
  if (u.sel or 1) < u.top then u.top = u.sel end
  if (u.sel or 1) > u.top + maxRows - 1 then u.top = u.sel - maxRows + 1 end
  local shown = math.min(count, maxRows)
  local h = shown * lh + 120 * L.u + top
  if u.kind == "summary" then h = 230 * L.u end
  local x = L.view.x + (L.view.w - w) / 2
  local y = L.view.y + math.max(10 * L.u, (L.view.h - h) / 2)
  for i = u.top, math.min(count, u.top + shown - 1) do
    rows[#rows + 1] = { i = i, x = x + 12 * L.u, y = y + 52 * L.u + top + (i - u.top) * lh, w = w - 24 * L.u, h = lh }
  end
  local tabs = {}
  if u.kind == "bag" then
    local tw = (w - 24 * L.u) / 5
    for k = 1, 5 do tabs[k] = { k = k, x = x + 12 * L.u + (k - 1) * tw, y = y + 48 * L.u, w = tw, h = 36 * L.u } end
  end
  return { panel = { x = x, y = y, w = w, h = h }, rows = rows, tabs = tabs, lh = lh, fn = fn }
end

local function inside(r, x, y) return x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

-- are the on-screen A / B / stick up? (front/Input13) -- coordfix menupad
function B.padUp()
  local I = package.loaded["src.colosseum.front.Input13"]
  local ok, on = pcall(function() return I and I.overlayShown() end)
  return ok and on == true
end

function B:touchpressed(L, x, y)
  local u = self.ui
  if not u then return false end
  local r = self:rects(L)
  for _, t in ipairs(r.tabs) do if inside(t, x, y) then u.tab, u.sel = t.k, 1; return true end end
  for _, row in ipairs(r.rows) do
    if inside(row, x, y) then
      if u.sel == row.i then self:keypressed("return") else u.sel = row.i end
      return true
    end
  end
  if not inside(r.panel, x, y) or u.kind == "summary" then
    -- coordfix menupad: beside the on-screen buttons (they have B) a tap that missed them does not leave the page
    if B.padUp() then return true end
    self:keypressed("escape")
  end
  return true
end

-- ---- drawing ------------------------------------------------------------------------
local function panel(g, p, u)
  g.setColor(0.08, 0.1, 0.16, 0.95)
  g.rectangle("fill", p.x, p.y, p.w, p.h, 10 * u, 10 * u)
  g.setColor(0.55, 0.72, 0.95, 1)
  g.setLineWidth(math.max(1, 2 * u))
  g.rectangle("line", p.x + 3 * u, p.y + 3 * u, p.w - 6 * u, p.h - 6 * u, 8 * u, 8 * u)
  g.setLineWidth(1)
end

function B:label(e)
  if e == "POKEMON" then return self:common(B.TEXT.POKEMON, "POKEMON")
  elseif e == "ITEMS" then return self:common(B.TEXT.ITEMS, "ITEMS")
  elseif e == "PDA" then return self:common(B.TEXT.PDA, "P*DA")
  else return self:common(B.TEXT.EXIT, "EXIT") end
end

function B:hpBar(g, x, y, w, h, m)
  local k = m.max > 0 and m.hp / m.max or 0
  g.setColor(0.2, 0.2, 0.22, 1)
  g.rectangle("fill", x, y, w, h, h / 2, h / 2)
  if k > 0.5 then g.setColor(0.3, 0.85, 0.4, 1) elseif k > 0.2 then g.setColor(0.95, 0.8, 0.2, 1) else g.setColor(0.95, 0.3, 0.25, 1) end
  g.rectangle("fill", x, y, w * k, h, h / 2, h / 2)
end

function B:draw(L)
  local u = self.ui
  if not u then return end
  local g = love.graphics
  local r = self:rects(L)
  local p, fn = r.panel, r.fn
  panel(g, p, L.u)
  g.setFont(fn)
  local title, foot
  local function row(b, text, right)
    if b.i == u.sel then
      g.setColor(0.3, 0.45, 0.75, 0.9)
      g.rectangle("fill", b.x, b.y, b.w, b.h, 6 * L.u, 6 * L.u)
    end
    g.setColor(1, 1, 1, 1)
    g.print((b.i == u.sel and "> " or "  ") .. text, b.x + 8 * L.u, b.y + (b.h - fn:getHeight()) / 2)
    if right then g.printf(right, b.x, b.y + (b.h - fn:getHeight()) / 2, b.w - 8 * L.u, "right") end
  end
  local shop = self:shop()
  if u.kind == "menu" then
    title = "MENU"
    for _, b in ipairs(r.rows) do row(b, self:label(B.MENU[b.i])) end
    foot = u.note or ("MONEY  " .. tostring(shop and shop.st.money or 0))
  elseif u.kind == "bag" then
    title = self:common(B.TEXT.ITEMS, "ITEMS")
    for _, t in ipairs(r.tabs) do
      if t.k == u.tab then g.setColor(0.3, 0.45, 0.75, 0.9); g.rectangle("fill", t.x + 2, t.y, t.w - 4, t.h, 6 * L.u, 6 * L.u) end
      g.setColor(1, 1, 1, t.k == u.tab and 1 or 0.6)
      local tf = self.f:font(14 * L.u)
      g.setFont(tf)
      g.printf(clean(self:pocketText(B.TEXT.POCKETS[t.k], "POCKET " .. t.k)), t.x, t.y + (t.h - tf:getHeight()) / 2, t.w, "center")
      g.setFont(fn)
    end
    local list = self:tabItems(u.tab)
    for _, b in ipairs(r.rows) do
      local id = list[b.i]
      if id then row(b, shop:itemName(id), "x" .. tostring(shop.st.bag[id] or 0))
      else row(b, self:common(B.TEXT.CANCEL, "CANCEL")) end
    end
    local id = list[u.sel]
    local it = id and self:item(id)
    if u.note then foot = u.note
    elseif it then foot = clean((self:pocketText(it.d, "") or ""):gsub("\1%z", " "))
    else foot = clean(self:pocketText(11015, "")) end
  elseif u.kind == "action" then
    title = shop and shop:itemName(u.item) or "ITEM"
    local labels = { self:common(B.TEXT.USE, "USE"), self:common(B.TEXT.TOSS, "TOSS"), self:common(B.TEXT.CANCEL, "CANCEL") }
    for _, b in ipairs(r.rows) do row(b, labels[b.i]) end
    foot = u.note or ("x" .. tostring(shop and shop.st.bag[u.item] or 0))
  elseif u.kind == "party" then
    title = clean(self:pocketText(u.use and B.TEXT.USE_ON or B.TEXT.CHOOSE, "POKEMON"))
    local party = self:party()
    for _, b in ipairs(r.rows) do
      local m = party[b.i]
      if m then
        row(b, m.name, ("HP %d/%d"):format(m.hp, m.max))
        self:hpBar(g, b.x + b.w * 0.45, b.y + b.h * 0.4, b.w * 0.25, b.h * 0.22, m)
      else row(b, self:common(B.TEXT.CANCEL, "CANCEL")) end
    end
    foot = u.note or (u.use and (shop and (shop:itemName(u.use) .. "  x" .. tostring(shop.st.bag[u.use] or 0))) or "")
  elseif u.kind == "summary" then
    local m = self:party()[u.mon] or {}
    title = clean(self:pocketText(11023, "SUMMARY")) .. "  " .. tostring(m.name)
    g.setColor(1, 1, 1, 1)
    local lines = { ("HP  %d / %d"):format(m.hp or 0, m.max or 0), m.status and ("Status  " .. m.status) or "Status  OK",
      m.gift and ("A gift (the gift table is not decoded yet: #%d)"):format(m.gift) or "A placeholder until battles bring real POKeMON" }
    for i, l in ipairs(lines) do g.print(l, p.x + 24 * L.u, p.y + 56 * L.u + (i - 1) * r.lh) end
    if m.max then self:hpBar(g, p.x + 24 * L.u, p.y + 56 * L.u + 3 * r.lh, p.w * 0.5, 10 * L.u, m) end
    foot = "A / B: back"
  end
  g.setColor(1, 0.85, 0.4, 1)
  g.print(title or "", p.x + 16 * L.u, p.y + 14 * L.u)
  if foot and foot ~= "" then
    g.setColor(1, 0.95, 0.75, 1)
    g.printf(foot, p.x + 16 * L.u, p.y + p.h - 58 * L.u, p.w - 32 * L.u, "left")
  end
  g.setColor(1, 1, 1, 1)
end

function B:hudLine()
  return ("menu %s  opened %d  used %d (healed %d HP)  tossed %d"):format(self.ui and self.ui.kind or "-", self.stats.opened,
    self.stats.used, self.stats.healed, self.stats.tossed)
end

-- round 9: the game's own menu art when the cache has it (FieldSkin)
require("src.colosseum.field.FieldSkin").bag(B)
-- round 10: the P*DA gadget around the menu's pages + the P*DA page (FieldGadget)
require("src.colosseum.field.FieldGadget").bag(B)
-- round 11: the field menu and the P*DA as the game's own windows (FieldWindows)
require("src.colosseum.field.FieldWindows").install(B)
-- round 12: the party page on the game's window 0x63 (FieldPartyWindows), then the field
-- menu's flow from the game's code (dim, runs, sounds; FieldMenuFlow) over everything
require("src.colosseum.field.FieldPartyWindows").install(B)
-- round 13: the P*DA fills the screen (FieldPdaScreen: the user's reference + native 27)
require("src.colosseum.field.FieldPdaScreen").install(B)
-- round 13: the bag on the game's window 0x59 (+ 0x5A for an item's actions)
require("src.colosseum.field.FieldBagWindows").install(B)
-- round 14: the party's action window 0x6B and the summary on windows 0x53 / 0x54 (FieldPartyActions)
require("src.colosseum.field.FieldPartyActions").install(B)
pcall(function() require("src.colosseum.front.PlusMenu12").install(B) end) -- front r12: the action window's W / S and its rows tappable (front/PlusMenu12)
require("src.colosseum.field.FieldMenuFlow").install(B)

return B
