-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MART (round 20, XD-MENUS) - native 40.39 (shop id).
--
-- From the disc (the player's cache): the shop's item list, its lines and its title
-- (Xd20MenuData: pocket_menu's REL tables), the item names / prices / descriptions (XD's
-- item table, Xd6Import), the windows' words (pocket_menu: BUY 15027 / SELL 15028 / QUIT
-- 15029, CANCEL 15006, "Quit shopping" 15023, "Return to the POKé MART." 15016, "Quantity
-- held x" 15025; the YES / NO of start.dol's table 17002 / 17003). The flow is the lines'
-- order: greet + BUY / SELL / QUIT, the list, how many, "x, and you wanted n, $K?" YES / NO,
-- thanks / no money / no room, the PREMIER BALL bonus (10 or more POKé BALLs: RECONSTRUCTED
-- rule, its line is the disc's), "anything else?", goodbye; SELL: the bag's pockets, how many,
-- the offer (half the price: RECONSTRUCTED), the sale line; an item with no price "can't buy".
-- RECONSTRUCTED: the screens' places (the mart floor 0x3A4's own window rows are in its code,
-- not read) - drawn in the ITEMS screen's style (Xd11Bag) over the field.

local M = { stats = { bought = 0, sold = 0, spent = 0, earned = 0, bonus = 0 } }

M.POKE_BALL, M.PREMIER_BALL, M.BONUS_AT = 4, 12, 10
M.MAX_QTY = 99
M.MENU_TEXT = { 15027, 15028, 15029 }
M.MENU_TEXT_STYLE1 = { 50662, 50663, 50664 } -- the lines row's style 1 (BUY / SELL / SEE YA): RECONSTRUCTED pairing
M.LIST = { 30, 92, 328, 348 }
M.ROW = { 45, 104, 298, 26 }
M.PITCH = 28
M.ROWS = 11
M.MONEY = { 400, 40, 210, 48 }
M.HELD = { 400, 96, 210, 40 }
M.HELP = { 363, 150, 245, 110 }
M.QTY = { 400, 264, 210, 64 }
M.MENU = { 430, 100, 190, 120 }

local function D() return require("src.xd.Xd20MenuData") end
local function H() return require("src.xd.Xd20Menu") end
local function shopOf(bag) return bag:shop() end

function M.open(bag, shopId)
  local marts = D().marts(bag.f)
  local shop = marts and marts.shops[shopId]
  if not shop then return false end
  local lines = marts.lines[shop.lines] or marts.lines[0] or {}
  bag.ui = { kind = "mart20", shop = shopId, row = shop, lines = lines, phase = "menu", sel = 1, t20 = love and love.timer and love.timer.getTime() or 0 }
  M.say(bag, lines.greet)
  return true
end

-- a line in the talk box (pages), then `after` (a phase name)
function M.say(bag, id, vars, after)
  local u = bag.ui
  local raw = id and H().pm(bag.f, id) or ""
  pcall(function() require("src.xd.Xd30Mart").onSay(bag, id) end) -- xd20 (r30 menus): lines 5 / 6 / 8 / 11 play 0x13 first
  do local okY, mk = pcall(function() local T = require("src.xd.Xd47Talk"); local ui = bag.f and bag.f.xd7ui; local fonts = ui and ui.g and ui.g.fonts; return T.ON and fonts and T.hasGlyph(fonts[0]) and T.MARK_UTF8 or nil end); if okY and mk and not (vars and vars.Y) then local v = {}; for a, b in pairs(vars or {}) do v[a] = b end; v.Y = mk; vars = v end end -- xd48m: the clerk's "\1Y: " = the speech-bubble mark (Dolphin g48mart f1445 / 1535)
  u.pages = H().fmt(raw, vars)
  u.noArrow49 = type(raw) == "string" and raw:find("\1\2%s*$") ~= nil -- xd49m: a line ending 0x02 waits with no page arrow (Dolphin g48mart f1535 "Thank you very much.")
  u.page = 1
  u.after = after
end
local function wrap(i, n) return n > 0 and ((i - 1) % n + 1) or 1 end
function M.price(bag, id) local sh = shopOf(bag); return sh and sh:price(id) or 0 end
function M.money(bag) local sh = shopOf(bag); return sh and sh.st.money or 0 end
function M.held(bag, id) local sh = shopOf(bag); return sh and sh.st.bag[id] or 0 end

-- (pure) the PREMIER BALL bonus for a purchase
function M.bonus(id, n) return id == M.POKE_BALL and n >= M.BONUS_AT end
-- (pure) the most a purchase can take
function M.maxQty(price, money, held)
  if price <= 0 then return 0 end
  return math.max(0, math.min(M.MAX_QTY - (held or 0), math.floor(money / price)))
end

function M.buy(bag, id, n)
  local sh = shopOf(bag)
  local u = bag.ui
  local cost = M.price(bag, id) * n
  if M.money(bag) < cost then M.say(bag, u.lines.noMoney, nil, "list"); return false end
  if M.held(bag, id) + n > M.MAX_QTY then M.say(bag, u.lines.noRoom, nil, "list"); return false end
  sh.st.money = M.money(bag) - cost
  pcall(function() require("src.xd.Xd30Mart").onBuy(bag) end) -- xd20 (r30 menus): the purchase's sound 0x1A
  sh:add(id, n)
  M.stats.bought, M.stats.spent = M.stats.bought + n, M.stats.spent + cost
  if M.bonus(id, n) and u.lines.bonus then
    sh:add(M.PREMIER_BALL, 1)
    M.stats.bonus = M.stats.bonus + 1
    M.say(bag, u.lines.thanks, nil, "bonus")
  else
    M.say(bag, u.lines.thanks, nil, "list")
  end
  pcall(sh.save, sh)
  return true
end

function M.sell(bag, id, n)
  local sh = shopOf(bag)
  local get = math.floor(M.price(bag, id) / 2) * n
  sh:add(id, -n)
  sh.st.money = M.money(bag) + get
  M.stats.sold, M.stats.earned = M.stats.sold + n, M.stats.earned + get
  pcall(sh.save, sh)
  M.say(bag, bag.ui.lines.sold, { K = get, ["-"] = sh:itemName(id) }, "sell")
end

-- ---- keys ---------------------------------------------------------------------------------------
function M.key(bag, key)
  local u = bag.ui
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  local sh = shopOf(bag)
  do local ok30, h30 = pcall(require("src.xd.Xd30Mart").key, bag, key); if ok30 and h30 then return true end end -- xd20 (r30 menus): the list / quantity keys of windows 0x3C / 0x3D
  -- a line that ends (u.after set): A / B turn the page, then its continuation
  if u.pages and u.after and not u.ask then
    if not (A or B) then return true end
    if u.page < #u.pages then u.page = u.page + 1; return true end
    local nxt = u.after
    u.pages, u.after = nil, nil
    if nxt == "close" then bag.ui = nil
    elseif nxt == "bonus" then M.say(bag, u.lines.bonus, nil, "list")
    else u.phase = nxt end
    return true
  end
  if u.ask then -- YES / NO under a question
    if up or down then u.ask.yes = not u.ask.yes; return true end
    if A or B then
      local yes = A and u.ask.yes
      local job = u.job
      u.ask, u.pages, u.job = nil, nil, nil
      u.phase = (u.phase == "sellqty" and "sell") or "list"
      u.qty = nil
      if job and yes then job() end
    end
    return true
  end
  if u.phase == "menu" then
    if up then u.sel = wrap(u.sel - 1, 3) elseif down then u.sel = wrap(u.sel + 1, 3)
    elseif B or (A and u.sel == 3) then M.say(bag, u.lines.bye, nil, "close")
    elseif A and u.sel == 1 then u.phase, u.li, u.pages = "list", 1, nil
    elseif A and u.sel == 2 then u.phase, u.tab, u.si, u.pages = "sell", 1, 1, nil end
    return true
  end
  if u.phase == "list" then
    local items = u.row.items
    local n = #items + 1
    u.li = u.li or 1
    if up then u.li = wrap(u.li - 1, n) elseif down then u.li = wrap(u.li + 1, n)
    elseif B or (A and u.li == n) then u.phase = "menu"; M.say(bag, u.lines.more)
    elseif A then
      local id = items[u.li]
      u.qty = { id = id, n = 1 }
      u.phase = "qty"
      M.say(bag, u.lines.howMany, { ["-"] = sh:itemName(id) })
    end
    return true
  end
  if u.phase == "qty" or u.phase == "sellqty" then
    local q = u.qty
    local selling = u.phase == "sellqty"
    local most = selling and M.held(bag, q.id) or M.maxQty(M.price(bag, q.id), M.money(bag), M.held(bag, q.id))
    most = math.max(1, most)
    if up then q.n = wrap(q.n + 1, most) elseif down then q.n = wrap(q.n - 1, most)
    elseif right then q.n = math.min(most, q.n + 10) elseif left then q.n = math.max(1, q.n - 10)
    elseif B then u.phase, u.qty, u.pages = selling and "sell" or "list", nil, nil
    elseif A then
      local name = sh:itemName(q.id)
      if selling then
        local get = math.floor(M.price(bag, q.id) / 2) * q.n
        M.say(bag, u.lines.offer, { K = get, ["-"] = name })
        u.ask = { yes = true }
        local id, n = q.id, q.n
        u.job = function() M.sell(bag, id, n) end
      else
        M.say(bag, u.lines.confirm, { ["-"] = name, ["/"] = q.n, K = M.price(bag, q.id) * q.n })
        u.ask = { yes = true }
        local id, n = q.id, q.n
        u.job = function() M.buy(bag, id, n) end
      end
    end
    return true
  end
  if u.phase == "sell" then
    local list = bag:tabItems(u.tab or 1)
    local n = #list + 1
    u.si = u.si or 1
    if left then u.tab, u.si = wrap((u.tab or 1) - 1, 5), 1
    elseif right then u.tab, u.si = wrap((u.tab or 1) + 1, 5), 1
    elseif up then u.si = wrap(u.si - 1, n) elseif down then u.si = wrap(u.si + 1, n)
    elseif B or (A and u.si == n) then u.phase = "menu"; M.say(bag, u.lines.more)
    elseif A then
      local id = list[u.si]
      local it = bag:item(id)
      if M.price(bag, id) <= 0 or (it and (it.b == 5 or it.b == 6)) then M.say(bag, u.lines.cantBuy, nil, "sell")
      else
        u.qty = { id = id, n = 1 }
        u.phase = "sellqty"
        M.say(bag, u.lines.howManySell, { ["-"] = sh:itemName(id) })
      end
    end
    return true
  end
  return true
end

-- ---- drawing ------------------------------------------------------------------------------------
function M.draw(ui, bag, L)
  do local ok30, d30 = pcall(require("src.xd.Xd30Mart").draw, ui, bag, L); if ok30 and d30 then return true end; if not ok30 then M.err30 = d30 end end -- xd20 (r30 menus): windows 0x59 / 0x3C / 0x3D / 0x33 from their data (round 20's below = the fallback)
  local u = bag.ui
  local f = ui.f
  local g = love.graphics
  local Hm = H()
  local ox, oy, s = Hm.view(L)
  local function R(b) return ox + b[1] * s, oy + b[2] * s, b[3] * s, b[4] * s end
  local function say(t, x, y, sc, col) ui.g:text(0, tostring(t), x, y, { scale = (sc or 0.9) * s, color = col or { 1, 1, 1, 1 } }) end
  local function sayR(t, x, y, sc, col) t = tostring(t); ui.g:text(0, t, x - ui.g:textWidth(0, t) * (sc or 0.9) * s, y, { scale = (sc or 0.9) * s, color = col or { 1, 1, 1, 1 } }) end
  local sh = shopOf(bag)
  local Bg = require("src.xd.Xd11Bag")
  local title = u.row.titleId and Hm.pm(f, u.row.titleId)
  -- the money window (always)
  local sell49 = u.phase == "sell" or u.phase == "sellqty" -- xd49m: SELL shows the list window's money plate (drawn after the bag)
  if not sell49 then
    local x, y, w, h = R(M.MONEY)
    Hm.frame(s, x, y, w, h, 12)
    say("$", x + 18 * s, y + 13 * s, 0.95, { 1, 0.75, 0.2, 1 })
    sayR(tostring(M.money(bag)), x + w - 18 * s, y + 13 * s, 0.95)
  end
  if u.phase == "list" or u.phase == "qty" then
    local x, y, w, h = R(M.LIST)
    Hm.frame(s, x, y, w, h, 12)
    local hx, hy, hw, hh = R(Bg.HEAD)
    Hm.frame(s, hx, hy, hw, hh, 18)
    local tt = title and Hm.flat(title) or "POKé MART"
    say(tt, hx + (hw - ui.g:textWidth(0, tt) * 0.9 * s) / 2, hy + 7 * s)
    local items = u.row.items
    local n = #items + 1
    local first = math.max(1, math.min((u.li or 1) - math.floor(M.ROWS / 2), n - M.ROWS + 1))
    for i = first, math.min(n, first + M.ROWS - 1) do
      local rx, ry, rw, rh = R({ M.ROW[1], M.ROW[2] + (i - first) * M.PITCH, M.ROW[3], M.ROW[4] })
      local id = items[i]
      if i == (u.li or 1) then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", rx, ry, rw, rh, rh / 2, rh / 2); g.setLineWidth(1)
        require("src.xd.Xd10Menu").cursor(ui, rx + 3 * s, ry + 3 * s, rh - 6 * s)
      end
      if id then
        say(sh:itemName(id), rx + 22 * s, ry + 2 * s)
        sayR("$" .. tostring(M.price(bag, id)), rx + rw - 12 * s, ry + 2 * s)
      else say(Bg.text(f, 15006, "CANCEL"), rx + 22 * s, ry + 2 * s) end
    end
    -- quantity held + the description
    local id = items[u.li or 1]
    local px, py, pw, ph = R(M.HELP)
    Hm.frame(s, px, py, pw, ph, 12)
    local help = Hm.flat(Hm.pm(f, 15023) or "Quit shopping")
    if id then
      local hx2, hy2, hw2, hh2 = R(M.HELD)
      Hm.frame(s, hx2, hy2, hw2, hh2, 12)
      say(Hm.flat(Hm.pm(f, 15025) or "Quantity held x", { a = "" }), hx2 + 16 * s, hy2 + 9 * s, 0.85)
      sayR(tostring(M.held(bag, id)), hx2 + hw2 - 16 * s, hy2 + 9 * s, 0.85)
      local it = bag:item(id)
      local d = it and it.d and Hm.pm(f, it.d)
      if d then help = Hm.flat(d) end
    end
    for k, l in ipairs(ui.g:wrap(0, help, (M.HELP[3] - 28) / 0.85)) do say(l, px + 14 * s, py + (12 + (k - 1) * 22) * s, 0.85) end
  elseif u.phase == "sell" or u.phase == "sellqty" then
    -- the bag's pockets in SELL mode (Xd11Bag's screen with this round's selection)
    local fake = { f = bag.f, ui = { kind = "bag", tab = u.tab or 1, sel = u.si or 1, sell49 = true }, shop = bag.shop, tabItems = bag.tabItems, item = bag.item } -- xd49m: + sell49 (no X MOVE / R SORT: Dolphin g49s2)
    setmetatable(fake, { __index = bag })
    pcall(Bg.draw, ui, fake, L)
    local okM49, dM49 = pcall(require("src.xd.Xd30Mart").drawMoney49, ui, bag, L) -- xd49m: the coin plate (Dolphin g49s2 f200)
    if not (okM49 and dM49) then local x, y, w, h = R(M.MONEY); Hm.frame(s, x, y, w, h, 12); say("$", x + 18 * s, y + 13 * s, 0.95, { 1, 0.75, 0.2, 1 }); sayR(tostring(M.money(bag)), x + w - 18 * s, y + 13 * s, 0.95) end
  else
    -- the BUY / SELL / QUIT window
    local texts = u.lines.style == 1 and M.MENU_TEXT_STYLE1 or M.MENU_TEXT
    local labels = {}
    for i, id in ipairs(texts) do labels[i] = Hm.flat(Hm.pm(f, id) or ({ "BUY", "SELL", "QUIT" })[i]) end
    local E = { frame = M.MENU, row = { M.MENU[1] + 14, M.MENU[2] + 12, M.MENU[3] - 28, 28 }, csr = { M.MENU[1] + 20, M.MENU[2] + 18, 16 },
      label = { M.MENU[1] + 44, M.MENU[2] + 17 }, pitch = 32 }
    Hm.rowsWindow(ui, E, labels, u.phase == "menu" and u.sel or 0, ox, oy, s)
  end
  if u.phase == "qty" or u.phase == "sellqty" then
    local q = u.qty
    local x, y, w, h = R(M.QTY)
    Hm.frame(s, x, y, w, h, 12)
    say(("x%02d"):format(q.n), x + 20 * s, y + 20 * s, 1.0)
    local p = M.price(bag, q.id) * q.n
    if u.phase == "sellqty" then p = math.floor(M.price(bag, q.id) / 2) * q.n end
    sayR("$" .. tostring(p), x + w - 20 * s, y + 20 * s, 1.0)
  end
  if u.pages and u.pages[u.page or 1] then Hm.talk(ui, u.pages[u.page or 1], ox, oy, s) end
  if u.ask then Hm.yesNo(ui, f, u.ask.yes, ox, oy, s, u.ask) end -- xd20 (r21 menus): + the state (window 0x35 from its own data) -- the YES / NO window (0x35) at the SAVE spot
  return true
end

return M
