-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA FILLS THE SCREEN (round 13, the user's correction), over
-- field/FieldBag (installed after FieldWindows, before FieldMenuFlow).
--
-- The user's reference (a frame of the real game) shows the open P*DA as a
-- full-screen page: a metal title bar ("P*DA" in green on the left, the B
-- button + "Cancel" on the right), the entries on the left with a green
-- arrow after each and a green ring on the chosen one, the trainer card on
-- the right (portrait, name, IDNo., money, coupons, play time), a
-- description line at the bottom, all over a dark green screen.
--
-- FROM THE GAME'S CODE (native 27 = start.dol 0x8004B7EC):
--   * the device's 29-frame clip + the camera's dolly (eye 133.4 -> 71 along
--     its path), sound 0x448, a wait for the clip's end; then the scene's
--     three lights are switched off (0x800DCC34 (light, 0)) and the windows
--     come: 0xF0 and 0x10D (each ONE full-screen 640 x 480 element), 0x71
--     (the title bar) run with the title's message id (r13 - 0x6324 =
--     14002 "P*DA"; a page stores its own: 14004 / 14005 / 14003) in RGB
--     0, 255, 0, then 0x97 (the card) / 0x98 (arrows) / 0x99 (rings) / 0x9A
--     (the bottom lines and box) and 0x72 (the entries) is run;
--   * 0x8004A47C lays the entries out by story flag 0x3F0 (the Strategy
--     Memo): set - Snag List, Strategy Memo, e-mail, Cancel at y 149 / 205 /
--     261 / 317; unset - the Strategy Memo goes to 317 and e-mail / Cancel
--     move up to 205 / 261 (the rings and arrows follow: two tables of y's);
--   * choices 0 / 1 / 2 call the Snag List (0x8003C7C0), the Strategy Memo
--     (0x80044630: the only code that loads pda_bg / pda2_bg) and the e-mail
--     (0x8004C120); leaving fades to black (native 28's code, kind 3, 0.8 s).
--   * sprite row 480 (the title bar, 640 x 100) names texture 0x0810
--     (menu_037: 558 x 601, the PC box's art - the rectangle does not fit);
--     the bar is the top of menu_043 (640 x 176, pda_menu), the atlas of the
--     same window's B / X buttons: a sprite whose rectangle does not fit its
--     texture borrows the window's atlas that holds it.
-- RECONSTRUCTED (the user's reference; the code that draws them is not
-- read): the camera ends close - after the clip the eye moves on into the
-- device's main screen until it covers the view (0.25 s, FieldGadget's
-- focus) and the screen's green becomes the page's backdrop (RGB 1, 33, 12
-- from the reference, faint scan lines); the X / Search pair is hidden on
-- the main page; the arrows sit after each entry's text; the entries and the
-- card's values are white, the card's labels and name green; the
-- description line starts at x 42; the card's money is grouped by commas.

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")
local Card = require("src.colosseum.field.FieldCard")

local P = {}
P.DISABLE = false            -- harnesses: round 12's P*DA (side-by-side shots)
P.TOP, P.LIST, P.CARD, P.ARROWS, P.RINGS, P.LINES = 0x71, 0x72, 0x97, 0x98, 0x99, 0x9a
P.TITLE = 14002               -- r13 - 0x6324 (native 27)
P.TITLE_COLOR = { 0, 1, 0, 1 } -- native 27's colour bytes 0, 255, 0
P.PAGE_TITLE = { [14035] = 14004, [14033] = 14005, [14034] = 14003 } -- 0x36B4 / 0x36B5 / 0x36B3
P.DESC = { [14035] = 14038, [14033] = 14039, [14034] = 14040, [14032] = 14041 }
P.MEMO, P.CANCEL = 14033, 14032
P.MEMO_FLAG = 0x3f0
P.LEAVE_SECONDS = 0.8         -- native 28 kind 3
P.IN_SECONDS = 10 / 60        -- the page's fade in (reconstructed)
P.BACK_SECONDS = 20 / 60      -- the field menu's return from black (reconstructed)
P.BACKDROP = { 1 / 255, 33 / 255, 12 / 255 }
P.SCAN = 0.05                 -- scan line strength (reconstructed)
P.WHITE, P.GREEN = { 1, 1, 1, 1 }, { 30 / 255, 240 / 255, 0, 1 }
P.HIDE_TOP = { [1075] = true, [1078] = true } -- X + "Search" (main page)
P.DESC_X = 42
-- fonts: the messages' code 0x07 argument (read on the disc this round; the cache's
-- text drops it): entries, title, ID and values font 1; the bar's captions (Search,
-- Cancel) and the card's three labels font 3; the name (no 0x07) the default 1
P.FONT, P.FONT_LABEL = 1, 3
P.COVER = 1.12               -- how far past the screen's edges the dive ends
P.FIT_BASE = 1000000         -- borrowed sprites: this + the row
P.LIFT = 6                   -- 0x8004A47C: entries / arrows at the slot's y - 6
P.SEGMENT = 0.45             -- the bottom lines' short segments (reconstructed)
-- round 17: the entries' column (text, arrows, rings) sits this far left of the rows' x in the
-- user's reference (measured: 18 units; no code moving them was found - reconstructed)
P.LIST_DX = -18

local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

-- ---- helpers --------------------------------------------------------------------------------
-- text up to the first control code we do not draw (0x27 ends a card label)
local function cut(s) return s and (s:match("^(.-)\1'") or s) or nil end

-- a sprite whose rectangle does not fit its texture: the window's atlas that holds it
function P.fitSprite(W, ui, id, s)
  local doc = W.doc
  local sp = doc.sprites[s]
  if not sp or type(sp.t) ~= "string" then return s end
  local t = ui.doc.textures[sp.t]
  if t and t.w and sp.x + sp.w <= t.w and sp.y + sp.h <= t.h then return s end
  local key = P.FIT_BASE + s -- (a number: GameWindows indexes sprites by number)
  if doc.sprites[key] then return key end
  for _, el in ipairs(W:elements(id)) do
    local o = doc.sprites[el.e.s]
    local ot = o and type(o.t) == "string" and o.t ~= sp.t and ui.doc.textures[o.t]
    if ot and ot.w and sp.x + sp.w <= ot.w and sp.y + sp.h <= ot.h then
      local c = {}
      for k, v in pairs(sp) do c[k] = v end
      c.t = o.t
      doc.sprites[key] = c
      return key
    end
  end
  return s
end

-- the entries on show, in the game's layout for the story flag
function P.rows(W, flags)
  local memo = flags and flags.test and flags:test(P.MEMO_FLAG)
  local ch = W:choices(P.LIST)
  local ys = {}
  for i, c in ipairs(ch) do ys[i] = c.e.y end
  table.sort(ys)
  local out = {}
  for _, c in ipairs(ch) do
    if memo or c.e.m ~= P.MEMO then out[#out + 1] = { el = c, m = c.e.m } end
  end
  -- 0x8004A47C writes the slot's y - 6 into the entries and the arrows (the rings keep theirs)
  for k, r in ipairs(out) do r.base = ys[k] or r.el.e.y; r.y = r.base - P.LIFT; r.slot = k end
  return out
end

-- the card's lines (element index -> text, colour, align)
function P.cardText(bag, W, ui)
  local f = bag.f
  local card = Card.get(f)
  local shop = bag:shop()
  local st = shop and shop.st or { money = 0, coupons = 0 }
  local N = require("src.colosseum.field.FieldNames").get(f)
  local function raw(m) return W:text(m) end
  local out = {}
  for _, el in ipairs(W:elements(P.CARD)) do
    local m = el.e.m
    local s = m and m > 0 and raw(m)
    if s then
      local green = s:find("\0018", 1, true) ~= nil
      local right = s:find("\1S", 1, true) ~= nil
      s = cut(s)
      s = s:gsub("\1%+", N.player or "WES")
      s = s:gsub("\1P", function()
        if s:find("pts") then return tostring(st.coupons or 0) end
        return Card.grouped(st.money or 0)
      end)
      s = s:gsub("\1L", card:time())
      s = s:gsub("\1.", ""):gsub("[%z\2-\31]", "")
      if m == 14043 then s = s .. " " .. card:idText() end
      local label = green and not raw(m):find("\1+", 1, true) -- (the name is green too)
      out[el.i] = { text = s, color = green and P.GREEN or P.WHITE, align = right and "right" or "left", font = label and P.FONT_LABEL or P.FONT }
    end
  end
  return out
end

-- a window's draw options: sprites that do not fit their texture borrow one (fitSprite);
-- rows with flag 0x10 (the bottom lines' two long highlights: moved by animation, not
-- seen in the reference) are left out
function P.windowOpts(W, ui, id, o)
  o = o or {}
  o.els, o.skip = o.els or {}, o.skip or {}
  for _, el in ipairs(W:elements(id)) do
    if math.floor(el.e.f / 0x10) % 2 == 1 and math.floor(el.e.f / 0x80) % 2 == 0 then o.skip[el.i] = true end
    if el.e.s and el.e.s > 0 and not o.els[el.i] then
      local s = P.fitSprite(W, ui, id, el.e.s)
      if s ~= el.e.s then
        local ob = GameWindows.newObj(el.e.x, el.e.y)
        ob.sprite = s
        o.els[el.i] = ob
      end
    end
  end
  return o
end

function P.install(B)
  pcall(require, "src.colosseum.field.FieldPda17") -- round 17: the card's coupon icon
  local oKey, oDraw, oRects, oHud = B.keypressed, B.draw, B.rects, B.hudLine
  local Gd = require("src.colosseum.field.FieldGadget")

  local function wins(self)
    if P.DISABLE then return nil end
    local W = GameWindows.get(self.f)
    if W and W:window(P.LIST) and W:window(P.TOP) then return W end
    return nil
  end

  local function now() return love.timer.getTime() end

  local function state(self, u, W)
    if not u.pda then
      u.pda = { phase = "device", t0 = now(), rows = P.rows(W, self.f.flags), sel = 1, opened = now() }
      local card = Card.get(self.f)
      if card then card:save() end
    end
    return u.pda
  end

  -- leave: the fade to black, then the field menu (its window runs again)
  local function leave(self, u)
    local ps = u.pda
    if ps.phase == "leave" then return end
    ps.phase, ps.t0 = "leave", now()
    ps.stats = (ps.stats or 0) + 1
  end
  local function finishLeave(self, u)
    local gd = Gd.get(self.f)
    if gd then
      gd.state, gd.frame, gd.after = "closed", 0, nil
      gd.focusWant, gd.focusT = 0, 0
      if gd.coverSaved then gd.focusK, gd.focusX, gd.focusY, gd.coverSaved = gd.coverSaved[1], gd.coverSaved[2], gd.coverSaved[3], nil end
      gd.dirty = true
      gd.stats.closed = gd.stats.closed + 1
    end
    local card = Card.get(self.f)
    if card then card:save() end
    self.pdaStats = self.pdaStats or { opened = 0, left = 0 }
    self.pdaStats.left = self.pdaStats.left + 1
    self.pdaBack = now()
    self.ui = u.back
  end

  function B:keypressed(key)
    local u = self.ui
    local W = u and u.kind == "pda" and wins(self)
    if not W then return oKey(self, key) end
    local ps = state(self, u, W)
    if ps.phase ~= "page" then return true end -- the page waits for the device (native 27)
    local n = #ps.rows
    if u.sel and u.sel ~= ps.sel and ps.rows[u.sel] then ps.sel = u.sel end -- (a touch)
    if u.page then
      if u.page.name == "memo" then local okM, r = pcall(function() return require("src.colosseum.field.Memo2").key(self, u, key) end); if okM and r then return true end end
      if u.page.name == "snag" then local okS, r = pcall(function() return require("src.colosseum.field.SnagList1").key(self, u, key) end); if okS and r then return true end end -- fixcore2: the Snag List (field/SnagList1) -- front: the Strategy Memo's list (field/Memo2)
      if AK[key] or BK[key] then u.page = nil end
      return true
    end
    if key == "up" or key == "w" then ps.sel = (ps.sel - 2) % n + 1
    elseif key == "down" or key == "s" then ps.sel = ps.sel % n + 1
    elseif BK[key] or (AK[key] and ps.rows[ps.sel].m == P.CANCEL) then leave(self, u)
    elseif AK[key] then
      local FW = require("src.colosseum.field.FieldWindows")
      local m = ps.rows[ps.sel].m
      if FW.PAGES[m] then u.page = FW.PAGES[m]; u.pageT = 0; u.pageId = m
      else u.note = (W:label(m) or "?") .. ": no mail yet." end
    end
    u.sel = ps.sel
    return true
  end

  -- ---- drawing ------------------------------------------------------------------------------
  local function backdrop(L, a)
    local g = love.graphics
    g.push("all")
    g.origin()
    local v = L.view
    g.setColor(P.BACKDROP[1], P.BACKDROP[2], P.BACKDROP[3], a)
    g.rectangle("fill", v.x, v.y, v.w, v.h)
    g.pop()
  end
  -- the scan lines, in the 640 x 480 space (every 4 units: reconstructed)
  local function scan(a)
    local g = love.graphics
    g.setColor(0, 0, 0, P.SCAN * 4 * a)
    for y = 0, 479, 4 do g.rectangle("fill", -2000, y, 4640, 1) end
    g.setColor(1, 1, 1, 1)
  end

  local function drawTop(self, ui, W, u, a)
    local o = { skip = {}, els = {}, win = GameWindows.newObj(0, 0) }
    o.win.a = 255 * a
    local snagFits = u.page and u.page.name == "snag" and u.snag1 and (u.snag1.n or 0) <= 10 -- r94: Dolphin snag93b (2 rows): no X / Search on the Snag List when it fits
    local areaUp = u.page and u.memo and u.memo.area -- dexw1: no Search on the memo's AREA page
    if not u.page or snagFits or areaUp then for k in pairs(P.HIDE_TOP) do o.skip[k] = true end end
    for _, el in ipairs(W:elements(P.TOP)) do
      if el.e.s and el.e.s > 0 then
        local s = P.fitSprite(W, ui, P.TOP, el.e.s)
        if s ~= el.e.s then
          local ob = GameWindows.newObj(el.e.x, el.e.y)
          ob.sprite = s
          o.els[el.i] = ob
        end
      end
    end
    local title = u.page and P.PAGE_TITLE[u.pageId or 0] or P.TITLE
    o.label = function(el)
      -- the title's element: the bar's one text box with no message of its own
      if el.e.m == 0 and el.e.s == 0 and el.e.h > 0 and el.e.h < 40 then
        return W:label(title, ui, 1), P.TITLE_COLOR, 1, "left"
      end
      if el.e.m and el.e.m > 0 and not o.skip[el.i] then
        return W:label(el.e.m, ui, P.FONT_LABEL), P.WHITE, P.FONT_LABEL, "left"
      end
    end
    if u.page and u.page.name == "memo" then local ol = o.label; o.label = function(el, ...) if el.i == 0x435 then return nil end return ol(el, ...) end end -- front: the memo's tabs take the bar (0x800499BC hides the title; field/Memo2)
    W:drawWindow(ui, P.TOP, o)
  end

  local function drawMain(self, ui, W, u, ps, a)
    local g = love.graphics
    local win = GameWindows.newObj(0, 0)
    win.a = 255 * a
    -- the card (frame + portrait from the rows; its lines from the field state)
    local lines = P.cardText(self, W, ui)
    local skip = {}
    for i in pairs(lines) do skip[i] = true end
    W:drawWindow(ui, P.CARD, P.windowOpts(W, ui, P.CARD, { win = win, skip = skip }))
    for _, el in ipairs(W:elements(P.CARD)) do
      local ln = lines[el.i]
      if ln then
        local e = el.e
        local th = ui:lineHeight(ln.font)
        local c = ln.color
        ui:text(ln.font, ln.text, e.x, e.y + (e.h - th) / 2, { color = { c[1], c[2], c[3], a }, align = ln.align, w = math.abs(e.w) })
      end
    end
    if P.card17 then P.card17(self, W, ui, a) end -- round 17: the coupon rank icon (FieldPda17)
    -- the bottom lines + description box
    -- the bottom lines (reconstructed from the reference: the short segments dim, the two
    -- long rows with flag 0x10 - the moving highlights - added on top in the entries' green)
    local lo = P.windowOpts(W, ui, P.LINES, { win = win })
    local hi = { win = win, skip = {}, els = {} }
    for _, el in ipairs(W:elements(P.LINES)) do
      local e = el.e
      if lo.skip[el.i] then
        local ob = GameWindows.newObj(e.x, e.y)
        ob.r, ob.g, ob.b = P.GREEN[1] * 255, P.GREEN[2] * 255, P.GREEN[3] * 255
        hi.els[el.i] = ob
      else
        hi.skip[el.i] = true
        if e.h <= 4 and e.s > 0 then
          local ob = lo.els[el.i] or GameWindows.newObj(e.x, e.y)
          ob.a = 255 * P.SEGMENT
          lo.els[el.i] = ob
        end
      end
    end
    W:drawWindow(ui, P.LINES, lo)
    g.setBlendMode("add")
    W:drawWindow(ui, P.LINES, hi)
    g.setBlendMode("alpha")
    -- the entries: text, an arrow after each, the ring on the chosen one
    local arrows = W:elements(P.ARROWS)
    local asp = arrows[1] and W.doc.sprites[P.fitSprite(W, ui, P.ARROWS, arrows[1].e.s)]
    local rings = W:elements(P.RINGS)
    local th = ui:lineHeight(1)
    local rows1 = ps.rows[1] and ps.rows[1].base or 0
    for k, r in ipairs(ps.rows) do
      local e = r.el.e
      local text = W:label(r.m, ui, 1) or "?"
      local ty = r.y + (e.h - th) / 2
      ui:text(1, text, e.x + P.LIST_DX, ty, { color = { 1, 1, 1, a } })
      if asp and type(asp.t) == "string" then
        local ae = arrows[1].e
        g.setColor(1, 1, 1, a)
        ui:drawRect(asp.t, asp.x, asp.y, asp.w, asp.h, e.x + P.LIST_DX + ui:textWidth(1, text) + 6, r.y, ae.w, ae.h) -- (0x8004A47C: the slot's y - 6)
      end
      if k == ps.sel then
        -- the first row's three rings, moved to this row (0x8004A47C's y tables)
        g.setColor(1, 1, 1, a)
        for j = 1, 3 do
          local re = rings[j] and rings[j].e
          local sp = re and W.doc.sprites[P.fitSprite(W, ui, P.RINGS, re.s)]
          if sp and type(sp.t) == "string" then ui:drawRect(sp.t, sp.x, sp.y, sp.w, sp.h, re.x + P.LIST_DX, re.y + (r.base - rows1), re.w, re.h) end
        end
      end
    end
    g.setColor(1, 1, 1, 1)
    -- the description of the chosen entry
    local d = P.DESC[ps.rows[ps.sel] and ps.rows[ps.sel].m or 0]
    local ds = u.note or (d and W:label(d, ui, 1))
    local de
    -- the box's text line: the window's element with no sprite
    for _, el in ipairs(W:elements(P.LINES)) do if el.e.s == 0 and el.e.w > 0 and el.e.h > 0 then de = el.e end end
    if ds and de then require("src.colosseum.front.PlusMenu11").descText(ui, ds, P.DESC_X, de.y + (de.h - th) / 2, { 1, 1, 1, a }) end -- front r11: a longer (+ / online) description squeezed to the line
  end

  local function drawPage(self, ui, W, u, a)
    if u.page.name == "memo" then local okM, r = pcall(function() return require("src.colosseum.field.Memo2").draw(self, W, ui, u, { alpha = a }) end); if okM and r then return end end
    if u.page.name == "snag" then local okS, r = pcall(function() return require("src.colosseum.field.SnagList1").draw(self, W, ui, u, { alpha = a }) end); if okS and r then return end end -- fixcore2: the Snag List (field/SnagList1) -- front: the Strategy Memo with every POKeMON (field/Memo2)
    local rows = u.page.rows and require("src.colosseum.field.FieldWindows").pageRows(self, u.page) or {}
    for _, id in ipairs(u.page.windows) do
      local k = 0
      W:drawWindow(ui, id, { label = function(el)
        if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), { 1, 1, 1, a }, 1, "left" end
        if id == u.page.rows and el.e.w > 0 and el.e.h > 0 then
          k = k + 1
          local n = #W:elements(id)
          local text = rows[n - k + 1]
          if text then return text, { 1, 1, 1, a }, 1, "left" end
        end
      end })
    end
  end

  function B:draw(L)
    local card = self.f and Card.get(self.f)
    if card then card:tick(love.timer.getDelta()) end
    local u = self.ui
    local W = u and u.kind == "pda" and wins(self)
    local ui = W and GameUi.get(self.f)
    if not (W and ui) then
      oDraw(self, L)
      -- back from the P*DA: the field menu comes out of the black (reconstructed)
      if self.pdaBack then
        local k = (now() - self.pdaBack) / P.BACK_SECONDS
        if k >= 1 then self.pdaBack = nil
        else
          local g = love.graphics
          g.push("all"); g.origin(); g.setColor(0, 0, 0, 1 - k); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h); g.pop()
        end
      end
      return
    end
    local ps = state(self, u, W)
    if u.sel and u.sel ~= ps.sel and ps.rows[u.sel] then ps.sel = u.sel end -- (a touch)
    local gd = Gd.get(self.f)
    local dt = love.timer.getDelta()
    ui:begin(L); ui:finish()
    if ps.phase == "device" or ps.phase == "dive" then
      if not gd or not gd:shown() then ps.phase, ps.t0 = "page", now()
      else
        gd:update(dt)
        if ps.phase == "device" and gd.state == "open" then
          -- the dive: on past the main screen's edges (FieldGadget's focus, cover not fit)
          if gd.screen and gd.focusK then
            gd.coverSaved = gd.coverSaved or { gd.focusK, gd.focusX, gd.focusY }
            local sc = gd.screen
            gd.focusK = math.max(Gd.W / sc.w, Gd.H / sc.h) * P.COVER
          end
          gd:focus(1)
          ps.phase, ps.t0 = "dive", now()
        end
        gd:draw(L, ui.s, ui.ox, ui.oy)
        if ps.phase == "dive" then
          local f = gd.focusT or 0
          backdrop(L, f * f)
          if f >= 1 or not gd.screen then ps.phase, ps.t0 = "page", now() end
        end
        if ps.phase ~= "page" then return end
      end
    end
    -- the page
    backdrop(L, 1)
    local a = 1
    if ps.phase == "page" then a = math.min(1, (now() - ps.t0) / P.IN_SECONDS) end
    ui:begin(L)
    scan(1)
    drawTop(self, ui, W, u, a)
    if u.page then drawPage(self, ui, W, u, a) else drawMain(self, ui, W, u, ps, a) end
    ui:finish()
    if ps.phase == "leave" then
      local k = math.min(1, (now() - ps.t0) / P.LEAVE_SECONDS)
      local g = love.graphics
      g.push("all"); g.origin(); g.setColor(0, 0, 0, k); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h); g.pop()
      if k >= 1 then finishLeave(self, u) end
    end
  end

  -- dexw1: a tap on the Strategy Memo / the Snag List as the full dex goes to the page (it fell through to the P*DA's
  -- hidden entries behind it: a tap on the list closed the page)
  local oTouch1 = B.touchpressed
  function B:touchpressed(L, x, y)
    local u = self.ui
    local W = u and u.kind == "pda" and wins(self)
    local ui = W and GameUi.get(self.f)
    if ui and u.page and u.pda and u.pda.phase == "page" then
      local dexPage = u.page.name == "memo"
      if u.page.name == "snag" then pcall(function() dexPage = require("src.colosseum.field.SnagList1").mode() == "dex" end) end
      if dexPage then
        ui:begin(L); ui:finish()
        local own = u.page
        local ok, r = pcall(function() return require("src.colosseum.field.Memo2").touch(self, u, (x - ui.ox) / ui.s, (y - ui.oy) / ui.s) end)
        if not ok then self.memoTouchErr = tostring(r) end
        if ok and r then return true end
        u.page = own
      end
    end
    return oTouch1(self, L, x, y)
  end

  -- touch: the entries where they are drawn
  function B:rects(L)
    local u = self.ui
    local W = u and u.kind == "pda" and wins(self)
    local ui = W and GameUi.get(self.f)
    if not (W and ui) then return oRects(self, L) end
    local ps = state(self, u, W)
    ui:begin(L); ui:finish()
    local rows = {}
    for k, r in ipairs(ps.rows) do
      local e = r.el.e
      local b = ui:toScreen({ x = e.x - 50, y = r.y - 14, w = 260, h = e.h + 28 })
      b.i = k
      rows[k] = b
    end
    return { rows = rows, tabs = {}, lh = rows[1] and rows[1].h or 30, fn = self.f:font(19 * L.u), panel = ui:toScreen({ x = 0, y = 0, w = 640, h = 480 }) }
  end

  function B:hudLine()
    local s = oHud and oHud(self) or ""
    local u = self.ui
    if u and u.pda then s = s .. ("  pda %s sel %d/%d"):format(u.pda.phase, u.pda.sel, #u.pda.rows) end
    return s
  end
end

return P
