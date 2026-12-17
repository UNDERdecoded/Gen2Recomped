-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD MENU AND THE P*DA FROM THE GAME'S WINDOWS (round 11), over
-- field/FieldBag (installed after FieldSkin and FieldGadget).
--
-- With the cache's window tables (UiLayout, cacheVersion 10; GameWindows
-- at run time) these pages are the game's own windows:
--
--   THE FIELD MENU = window 0x41 (start.dol's field menu controller reads
--     that id): its frame (four sprites), its four buttons in the game's
--     order (POKeMON, P*DA, ITEMS, EXIT: the buttons' message ids), each
--     button's text centred on it (the button's draw callback: x = (w - text
--     width) / 2, y = (h - text height) / 2 - 2; colour RGB 30,240,0 on the
--     chosen button, RGB 30,82,95 on the others). MOTION from the
--     controller: opening plays animation 1 on the window (it jumps 160
--     pixels right and to alpha 0, then slides home and fades in over 15
--     frames, curve 3); the chosen button plays animation 0x10 (after 3
--     frames it moves 30 pixels left over 2), the one left plays 0x15 (back
--     home over 2 frames); closing plays animation 7 (out to the right and
--     to alpha 0 over 15 frames).
--   THE P*DA = native 27's windows: 0x71 (the top bar, its icons) and 0x72
--     (the four entries in the game's order: Snag List, Strategy Memo,
--     e-mail, Cancel) with 0x97 (the side panel), 0x98 / 0x99 (the row
--     markers) and 0x9a (the rule lines); the entry chosen picks the page:
--     Snag List (windows 0x2B-0x32), Strategy Memo (0x35-0x3B), e-mail.
--
-- THE GADGET: round 12 (field/FieldMenuFlow, from the game's code) makes
-- MODE "pda" the default - the field menu at its own place on the 640 x 480
-- frame, the device only for the P*DA. MODE "all" (round 10's choice, an
-- option) draws the field menu's window ON the device's main screen,
-- scaled to fit it, clipped to it. The P*DA's pages are drawn at the
-- game's places over the device (the game draws them in 2D too).
-- Reconstructed: which row markers show for the chosen P*DA entry, the
-- pages' list contents in a new game (empty lists), the sounds (no audio).

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local FW = {}
FW.DISABLE = false -- harnesses: the round 10 drawing (side-by-side shots)
FW.MENU_WINDOW = 0x41
FW.MENU_OPEN, FW.MENU_CLOSE = 1, 7         -- the controller's window animations
FW.PICK, FW.UNPICK = 0x10, 0x15            -- the controller's button animations
FW.TEXT_ON = { 30 / 255, 240 / 255, 0, 1 } -- the button callback's colours
FW.TEXT_OFF = { 30 / 255, 82 / 255, 95 / 255, 1 }
FW.PDA_TOP, FW.PDA_LIST = 0x71, 0x72
FW.PDA_EXTRA = { 0x97, 0x9a, 0x99, 0x98 }
FW.PAGES = {
  [14035] = { name = "snag", windows = { 0x2f, 0x30, 0x2e, 0x2b, 0x2c, 0x2d, 0x31 } },
  [14033] = { name = "memo", windows = { 0x35, 0x36, 0x3a, 0x37, 0x38, 0x39, 0x96, 0xa1 }, rows = 0x3a },
}
-- a page's list: the Snag List is empty in a new game (nothing snagged);
-- the Strategy Memo lists the POKeMON met: the party's (reconstructed rule)
function FW.pageRows(bag, page)
  local out = {}
  if page.name == "memo" then
    for _, m in ipairs(bag:party()) do out[#out + 1] = m.name end
  end
  return out
end
-- the field menu's message ids -> the port's entry keys (FieldBag.MENU)
FW.MENU_KEYS = { [310] = "POKEMON", [311] = "ITEMS", [312] = "PDA", [313] = "HALT", [314] = "EXIT" }

local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

local function clean(s) return ((s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

function FW.install(B)
  local Gd = require("src.colosseum.field.FieldGadget")
  local oOpen, oKey, oDraw, oRects = B.open, B.keypressed, B.draw, B.rects

  local function wins(self)
    if FW.DISABLE then return nil end
    return GameWindows.get(self.f)
  end

  -- the field menu's entries in the game's order (from its buttons' text ids)
  local function menuOrder(self, W)
    if self.fwOrdered then return end
    self.fwOrdered = true
    local list = {}
    for _, el in ipairs(W:choices(FW.MENU_WINDOW)) do
      local key = FW.MENU_KEYS[el.e.m]
      if key then list[#list + 1] = key end
    end
    if #list >= 3 then
      for i = #B.MENU, 1, -1 do B.MENU[i] = nil end
      for i, k in ipairs(list) do B.MENU[i] = k end
    end
  end

  -- per open window: its animated objects
  local function winState(W, id)
    local w = W:window(id)
    local st = { id = id, obj = GameWindows.newObj(w.x, w.y), els = {}, players = {} }
    for _, el in ipairs(W:elements(id)) do st.els[el.i] = GameWindows.newObj(el.e.x, el.e.y) end
    return st
  end
  local function play(W, st, anim, el)
    local obj = el and st.els[el] or st.obj
    if not obj then return end
    local p = GameWindows.player(W.doc, anim, obj)
    -- round 12: the first command runs in the frame the animation starts (no
    -- one-frame flash at home before an opening's jump)
    p.acc = 1 / GameWindows.FPS
    st.players[el or "win"] = p
  end
  local function tick(st, dt)
    local busy = false
    for k, p in pairs(st.players) do
      local obj = k == "win" and st.obj or st.els[k]
      if obj and GameWindows.advance(p, obj, dt) >= 0 and not p.done then busy = true end
    end
    return busy
  end

  function B:open()
    local ok = oOpen(self)
    local W = ok and wins(self)
    if W and W:window(FW.MENU_WINDOW) then menuOrder(self, W) end
    return ok
  end

  -- the button under the cursor (the window's k-th choosable element)
  local function choiceEl(W, id, k)
    local c = W:choices(id)[k]
    return c and c.i
  end

  local function menuState(self, W)
    local u = self.ui
    if not u.fw then
      u.fw = winState(W, FW.MENU_WINDOW)
      u.fw.started = false
      u.fw.sel = u.sel
    end
    return u.fw
  end

  local function pdaState(self, W, u)
    if not u.fw then
      u.fw = { top = winState(W, FW.PDA_TOP), list = winState(W, FW.PDA_LIST) }
      local ch = W:choices(FW.PDA_LIST)
      u.fw.ids = {}
      for i, c in ipairs(ch) do u.fw.ids[i] = c.e.m end
    end
    return u.fw
  end

  function B:keypressed(key)
    local W = wins(self)
    local u = self.ui
    if W and u and u.kind == "pda" and W:window(FW.PDA_LIST) then
      local gd = Gd.get(self.f)
      if gd and gd:busy() then return true end
      local st = pdaState(self, W, u)
      local n = #st.ids
      if u.page then
        if AK[key] or BK[key] then u.page = nil end
        return true
      end
      if key == "up" or key == "w" then u.sel = (u.sel - 2) % n + 1
      elseif key == "down" or key == "s" then u.sel = u.sel % n + 1
      elseif BK[key] or (AK[key] and u.sel == n) then
        local back = u.back
        if Gd.MODE == "pda" and gd and gd:shown() then gd:close(function() self.ui = back end)
        else self.ui = back; if gd then gd:page() end end
      elseif AK[key] then
        local id = st.ids[u.sel]
        if FW.PAGES[id] then u.page = FW.PAGES[id]; u.pageT = 0
        else u.note = (W:label(id) or "?") .. ": no mail yet." end
      end
      return true
    end
    local before = u and u.kind == "menu" and u.sel
    local r = oKey(self, key)
    local nu = self.ui
    if W and nu and nu.kind == "pda" and nu ~= u then
      -- the P*DA page uses the game's entry order (window 0x72)
      local st = pdaState(self, W, nu)
      nu.sel = 1
      nu.fwIds = st.ids
    end
    if W and before and nu == u and u.fw and u.sel ~= before then
      -- the controller: 0x15 on the button left, 0x10 on the chosen one
      local a, b = choiceEl(W, FW.MENU_WINDOW, before), choiceEl(W, FW.MENU_WINDOW, u.sel)
      if a then play(W, u.fw, FW.UNPICK, a) end
      if b then play(W, u.fw, FW.PICK, b) end
      u.fw.sel = u.sel
    end
    return r
  end

  -- ---- drawing ------------------------------------------------------------------------
  local function menuLabel(self, W, u)
    return function(el, k)
      if math.floor(el.e.f / 0x80) % 2 == 0 then return nil end
      return W:label(el.e.m, GameUi.get(self.f), 1), k == u.sel and FW.TEXT_ON or FW.TEXT_OFF, 1
    end
  end

  -- the window drawn into rect r (game units), scaled to fit, clipped to it
  local function drawInto(ui, W, id, o, r, pad)
    local bb = W:bounds(id)
    if not bb then return end
    local g = love.graphics
    local s = math.min((r.w - 2 * pad) / bb.w, (r.h - 2 * pad) / bb.h)
    local sx, sy, sw, sh = (ui.ox or 0) + r.x * ui.s, (ui.oy or 0) + r.y * ui.s, r.w * ui.s, r.h * ui.s
    g.push("all")
    g.setScissor(math.floor(sx), math.floor(sy), math.ceil(sw), math.ceil(sh))
    g.translate(r.x + r.w / 2, r.y + r.h / 2)
    g.scale(s, s)
    g.translate(-(bb.x + bb.w / 2), -(bb.y + bb.h / 2))
    W:drawWindow(ui, id, o)
    g.pop()
  end

  local function drawMenu(self, L, W, gd)
    local u = self.ui
    local st = menuState(self, W)
    local ui = GameUi.get(self.f)
    if not ui then return false end
    local dt = love.timer.getDelta()
    if not st.started then
      -- the controller's state 0: the window's opening + the chosen button's
      st.started = true
      play(W, st, FW.MENU_OPEN)
      local c = choiceEl(W, FW.MENU_WINDOW, u.sel)
      if c then play(W, st, FW.PICK, c) end
    end
    if gd and gd.state == "closing" and not st.closing then
      st.closing = true
      play(W, st, FW.MENU_CLOSE)
    end
    tick(st, dt)
    ui:begin(L)
    local o = { win = st.obj, els = st.els, label = menuLabel(self, W, u) }
    if gd and gd.screen and Gd.MODE == "all" then drawInto(ui, W, FW.MENU_WINDOW, o, gd.screen, 4)
    else W:drawWindow(ui, FW.MENU_WINDOW, o) end
    ui:finish()
    -- the money and the notes as before (reconstructed)
    local K = require("src.colosseum.field.FieldSkin")
    ui:begin(L)
    if gd and gd.device and gd.state == "open" then
      local mp = K.piece(ui, "MONEY")
      local shop = self:shop()
      if mp then
        local my = math.min(Gd.H - mp.h - 6, gd.device.y + gd.device.h + 4)
        K.moneyBar(ui, mp, (Gd.W - mp.w) / 2, my, tostring(shop and shop.st.money or 0))
      end
    end
    if u.note then K.descBox(ui, L, u.note) end
    ui:finish()
    return true
  end

  local function drawPda(self, L, W)
    local u = self.ui
    local st = pdaState(self, W, u)
    local ui = GameUi.get(self.f)
    if not ui then return false end
    ui:begin(L)
    local memoDone = u.page and u.page.name == "memo" and select(2, pcall(function() return require("src.colosseum.field.Memo2").draw(self, W, ui, u) end)) == true -- front: the Strategy Memo with every POKeMON (field/Memo2)
    if u.page and not memoDone then
      -- a page: its windows over the device, the list behind it hidden
      local g = love.graphics
      g.setColor(0, 0, 0, 0.55); g.rectangle("fill", 0, 0, 640, 480); g.setColor(1, 1, 1, 1)
      local rows = u.page.rows and FW.pageRows(self, u.page) or {}
      for _, id in ipairs(u.page.windows) do
        local k = 0
        W:drawWindow(ui, id, { label = function(el)
          if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), { 1, 1, 1, 1 }, 1, "left" end
          if id == u.page.rows and el.e.w > 0 and el.e.h > 0 then
            -- the list's rows top to bottom (the window lists them bottom first)
            k = k + 1
            local n = #W:elements(id)
            local text = rows[n - k + 1 - (u.page.skipFirst or 0)]
            if text then return text, { 1, 1, 1, 1 }, 1, "left" end
          end
        end })
      end
    elseif not memoDone then
      W:drawWindow(ui, FW.PDA_TOP, { label = function(el)
        if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), { 1, 1, 1, 1 }, 1, "left" end
      end })
      for _, id in ipairs(FW.PDA_EXTRA) do
        -- the row markers: only the chosen row's (reconstructed)
        local skip, els
        if id == 0x98 or id == 0x99 then
          skip, els = {}, {}
          local list = W:elements(id)
          for k, el in ipairs(list) do
            local row = id == 0x98 and k or math.floor((k - 1) / 3) + 1
            if row ~= u.sel then skip[el.i] = true
            elseif id == 0x99 then
              -- the rings: rows 2-4 get their sprite at run time; the first row's three
              local first = list[(k - 1) % 3 + 1]
              local o = GameWindows.newObj(el.e.x, el.e.y)
              o.sprite = first and first.e.s
              els[el.i] = o
            end
          end
        end
        W:drawWindow(ui, id, { skip = skip, els = els })
      end
      W:drawWindow(ui, FW.PDA_LIST, { label = function(el, k)
        if math.floor(el.e.f / 0x80) % 2 == 0 then return nil end
        return W:label(el.e.m, ui, 1), k == u.sel and { 1, 0.86, 0.35, 1 } or { 1, 1, 1, 1 }, 1, "left"
      end })
    end
    if u.note then require("src.colosseum.field.FieldSkin").descBox(ui, L, u.note) end
    ui:finish()
    return true
  end

  function B:draw(L)
    local W = wins(self)
    local u = self.ui
    if not (W and u and (u.kind == "menu" or u.kind == "pda")) then return oDraw(self, L) end
    if not W:window(u.kind == "menu" and FW.MENU_WINDOW or FW.PDA_LIST) then return oDraw(self, L) end
    local gd = Gd.get(self.f)
    local ui = GameUi.get(self.f)
    if not ui then return oDraw(self, L) end
    if gd and gd:shown() then
      gd:focus(0)
      gd:update(love.timer.getDelta())
      ui:begin(L); ui:finish()
      gd:draw(L, ui.s, ui.ox, ui.oy)
      -- the menu waits for the device's clip (native 27)
      if gd.state == "opening" or (gd.focusT or 0) > 0 then return end
      u = self.ui -- (the close may have finished in update)
      if not u then return end
    end
    if u.kind == "menu" then return drawMenu(self, L, W, gd) end
    if gd and gd.state == "closing" then return end
    return drawPda(self, L, W)
  end

  -- touch: the field menu's buttons where they are drawn
  function B:rects(L)
    local W = wins(self)
    local u = self.ui
    if not (W and u and u.kind == "menu" and W:window(FW.MENU_WINDOW)) then return oRects(self, L) end
    local ui = GameUi.get(self.f)
    if not ui then return oRects(self, L) end
    ui:begin(L); ui:finish()
    local gd = Gd.get(self.f)
    local rows = {}
    local bb = W:bounds(FW.MENU_WINDOW)
    local map = function(x, y, w, h) return { x = x, y = y, w = w, h = h } end
    if gd and gd.screen and Gd.MODE == "all" and bb then
      local r = gd.screen
      local s = math.min((r.w - 8) / bb.w, (r.h - 8) / bb.h)
      map = function(x, y, w, h)
        return { x = r.x + r.w / 2 + (x - bb.x - bb.w / 2) * s, y = r.y + r.h / 2 + (y - bb.y - bb.h / 2) * s, w = w * s, h = h * s }
      end
    end
    for k, c in ipairs(W:choices(FW.MENU_WINDOW)) do
      local b = map(c.e.x, c.e.y, math.abs(c.e.w), c.e.h)
      b.i = k
      rows[k] = ui:toScreen(b)
    end
    local p = bb and ui:toScreen(map(bb.x, bb.y, bb.w, bb.h)) or { x = 0, y = 0, w = 0, h = 0 }
    return { rows = rows, tabs = {}, lh = rows[1] and rows[1].h or 30, fn = self.f:font(19 * L.u), panel = p }
  end
end

return FW
