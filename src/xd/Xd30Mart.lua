-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 30 (XD-MENUS): THE MART'S WINDOWS FROM THEIR OWN DATA (start.dol), replacing round 20's
-- measured layouts (Xd20MenuMart keeps them as the fallback: M.ON = false, or a cache without window tables).
-- -- xd20 (r30 menus)
--
-- Read (kit xd24m tools/fx.py; docs/xd/FORMATS.md "Round 30 (XD-MENUS)"):
--   * THE FLOW 0x80063028 (title kinds 0 / 5 / 6, 0x8006314c): line 0 (the greeting, window style 2 = window 0x33)
--     with the CHOICE WINDOW 0x59 (0x80064ba0 (0, 0x803C25C0 = 15027 / 15028 / 15029, 3, x 70, y 60)): 0 BUY
--     (0x80062d08), 1 SELL (the bag, 0x8002658c (3, shop, 0)), 2 / B quit -> line 2; after BUY / SELL line 1.
--   * THE CHOICE WINDOW 0x59 (draw 0x8007D7B0; constants r13 - 0x7E38 .. - 0x7E28 = 12, 8, 5, 2, 5): every text
--     measured (0x80107554: w = widest - 1, h = 23 for a line); the frame N 4 (0x80063FBC) at (0, 0) of
--     W = widest + 26 + 8 by H = the heights + 12 between rows; row i's top r = 1 + i (h + 12); the text at (26, r);
--     the selected row (texts >= 20 tall): the capsule 0x8006439C (style 0 = part 0xBD's caps) at (0, r - 5),
--     W + 5 wide, and the cursor chain 0x7D at (5, r + 2). Wraps both ways (0x8007DBC4). Opens 0x24, closes 0x17B.
--   * THE LIST WINDOW 0x3C (group 1, open 0x78 / close 0x7C, sound set 1; data +0x08 the items, +0x0C the count,
--     +0x10 the slide offset, +0x14 "the list moved", +0x18 the blink, +0x1C the STATE (0 buy ...), +0x1D flags):
--     the pictures (frame 0xE1 / 0xE9 / 0xE8 / 0xDA / 0x150, the money plate 0xE1 / 0xE0 / 0xDF / 0xDE, the
--     description box, the held box); 0x67 the title (0x803C2598 [shop +1]) centred; 0x6E the money (message
--     17230, right-aligned; coupons in states 2 .. 4 with the picture 0x6F); 0x65 the ROWS (0x80061B2C): ten 30 px
--     rows clipped to 0x66, each the item's name at x 0, then "$" (17071) at w - width(99999) - width("$") and the
--     price right-aligned (or "OWN" 50667 for an owned TM), then a CANCEL row (15022); the slide: a move sets the
--     offset to -30 / +30 and each frame takes 7 off toward 0 (0x800622CC); the capsule 0x63 (part 0xC3) and the
--     cursor chain 0xC2 (at 0x64) sit on the cursor's row (+ the offset while the list itself did not scroll);
--     the arrows 0x68 / 0x69 (part 0x61) while there is more above / below, alpha 255 (1 - t), t += 1 / 15 a frame;
--     0x7C the description (the item's, "Quit shopping" 15023 on CANCEL, the "how many" line while the quantity
--     box is up); 0x7D .. 0x87 the held box: 15024 the name, 15025 "Quantity held x n".
--   * THE LIST'S KEYS (0x80061F90 / 0x800621B8): down / up stop at the ends (no wrap), ten rows (the list scrolls
--     past the tenth); A = the item (CANCEL = 0), B = 0. BUY (0x80062D08): 0x800625C8 = min(99, money / price)
--     <= 0 -> line 5; else line 12 ("how many", into the description) and the QUANTITY BOX 0x3D; 0 / B -> back to
--     the list; then line 3 + YES / NO (window 0x35 at its spot); bag room (0x8014C9F0) < n -> line 6; else sound
--     0x1A, the money, the items, line 4; a POKe BALL x >= 10 with room for one more PREMIER BALL -> line 7 + 1
--     PREMIER BALL. Lines 5 / 6 / 8 / 11 play 0x13 first (0x80060E80).
--   * THE QUANTITY BOX 0x3D (open 0x70 / close 0x74): two DIGITS (0x94 tens, 0x1A6 ones: message 17008, right
--     -aligned in 13 x 18) under / over the arrows 0x92 / 0x93 (part 0x63: shown only on the selected digit), the
--     total 0x91 (17231 "$n", right-aligned in 140); the dial 0x800245FC: up raises the selected digit (9 -> carry;
--     at the top -> 99; at the maximum -> 0), down lowers it (0 -> borrow; at 0 -> the maximum), then the value is
--     held to the maximum; left / right pick the digit; a change plays 0x10. Starts at 1 on the ones digit.

local M = { ON = true, stats = { menu = 0, list = 0, qty = 0, lines = 0, slides = 0, dials = 0, buys = 0 } }

M.MENU_WIN, M.LIST_WIN, M.QTY_WIN, M.LINE_WIN = 0x59, 0x3C, 0x3D, 0x33
M.MENU_AT = { 70, 60 }
M.MENU_TEXTS = { 15027, 15028, 15029 } -- 0x803C25C0
M.MENU_K = { gap = 12, extra = 8, csrX = 5, dy = 2, capW = 5, textX = 26, tall = 20 } -- r13 - 0x7E38 .. 0x7E28; 0x1A
M.MENU_CAP, M.MENU_CSR, M.LIST_CSR, M.LIST_CAP = 0xBD, 0x7D, 0xC2, 0xC3
M.ROW, M.ROWS, M.SLIDE, M.BLINK = 30, 10, 7, 1 / 15
M.EL = { cap = 0x63, csr = 0x64, rows = 0x65, clip = 0x66, title = 0x67, up = 0x68, down = 0x69, money = 0x6E,
  coupon = 0x6F, coins = { [0x70] = true, [0x71] = true }, desc = 0x7C, name = 0x86, held = 0x87 }
M.QTY_EL = { total = 0x91, digits = { 0x94, 0x1A6 }, arrows = { 0x92, 0x93 } }
M.TEXT = { cancel = 15022, quit = 15023, name = 15024, held = 15025, own = 50667, dollar = 17071, total = 17231 }
M.SND = { buy = 0x1A, err = 0x13, dial = 0x10 }
M.ERR_LINES = { noMoney = true, noRoom = true, scent = true, cantBuy = true } -- lines 5 / 6 / 8 / 11
M.MAX = 99
-- the list / quantity windows' face: their text elements are 18 tall (the title 0x67, the money 0x6E, the digits,
-- the total) = start.dol's font 1 (18 px cell); a new line = cell + 6 (0x80108264 for fonts 1 / 3) - the disc's own
-- descriptions break into three lines for the 70-tall box 0x7C (24 x 2 + 18 = 66). RECONSTRUCTED: the face by the
-- elements' height (the window text context's font selection not read); the choice window 0x59 keeps font 0 (its
-- measure takes the >= 20 "tall" branch: part 0x7D's cursor, as the YES / NO window's 22-tall labels)
M.FONT, M.PITCH = 1, 24

local function W() return require("src.xd.Xd21Win") end
local function X() return require("src.xd.Xd24Msg") end
local function Hm() return require("src.xd.Xd20Menu") end
local function Mart() return require("src.xd.Xd20MenuMart") end
local function trunc(v) if v >= 0 then return math.floor(v) end return -math.floor(-v) end

-- ---- pure rules ------------------------------------------------------------------------------------------------
-- 0x800625C8: the most a purchase can take
function M.maxBuy(price, money)
  if not price or price <= 0 then return M.MAX end
  return math.min(M.MAX, math.floor((money or 0) / price))
end

-- 0x800245FC: the dial. v the value, max the maximum, cur the digit (1 = the leftmost of `digits`), dir +1 / -1
function M.dial(v, max, cur, digits, dir)
  digits = digits or 2
  if not max or max == 0 then return v end
  local place = digits - cur          -- 0 = the ones
  local p = 10 ^ place
  local function dig(k) return math.floor(v / 10 ^ k) % 10 end
  local all9 = 10 ^ digits - 1
  local out = v
  if dir > 0 then
    if v == max then out = 0
    else
      local done = false
      for k = place, digits - 1 do
        if dig(k) < 9 then out = v + p; done = true; break end
        if k >= digits - 1 then out = all9; done = true; break end
      end
      if not done then out = 0 end
    end
    if out > max then out = max end
  else
    if v == 0 then out = max
    else
      local done = false
      for k = place, digits - 1 do
        if dig(k) >= 1 then out = v - p; done = true; break end
        if k >= digits - 1 then out = 0; done = true; break end
      end
      if not done then out = max end
    end
  end
  return out
end

-- 0x80061F90: the list cursor. li = 1 .. n (n = the items + CANCEL), top = the scroll (0-based).
-- returns li, top, slide (-30 / +30 / nil), scrolled
function M.listMove(li, top, n, dir)
  local k = li - 1 - top
  if dir > 0 then
    if top + k + 1 >= n then return li, top, nil, false end
    k = k + 1
    local scrolled = false
    if k >= M.ROWS then top, k, scrolled = top + 1, M.ROWS - 1, true end
    return top + k + 1, top, -M.ROW, scrolled
  end
  if not (k > 0 or top > 0) then return li, top, nil, false end
  k = k - 1
  local scrolled = false
  if k < 0 then k, top, scrolled = 0, top - 1, true end
  return top + k + 1, top, M.ROW, scrolled
end

-- 0x800622CC: the slide's offset one frame on (7 toward 0); the blink (1 / 15 a frame, back to 0 past 1)
function M.slideStep(off)
  if off > 0 then off = off - M.SLIDE; if off < 0 then off = 0 end
  elseif off < 0 then off = off + M.SLIDE; if off > 0 then off = 0 end end
  return off
end
function M.blinkStep(t) t = t + M.BLINK; if t > 1 then t = 0 end; return t end
function M.arrowAlpha(t) return trunc(255 * (1 - t)) end

-- 0x8007D7B0: the choice window's box and rows from the texts' measures { w, h }
function M.menuBox(measures)
  local K = M.MENU_K
  local wmax, hmax, sum = 0, 0, 0
  for _, m in ipairs(measures) do
    if m[1] > wmax then wmax = m[1] end
    if m[2] > hmax then hmax = m[2] end
    sum = sum + m[2] + K.gap
  end
  local box = { w = wmax + K.textX + K.extra, h = sum - K.gap, rows = {}, tall = hmax >= K.tall }
  local r = 1
  for i, m in ipairs(measures) do
    local rh = m[2] + K.gap
    if box.tall then
      box.rows[i] = { text = { K.textX, r }, cap = { K.csrX - 5, r + K.dy - 7, box.w + K.capW }, csr = { K.csrX, r + K.dy } }
    else
      box.rows[i] = { text = { K.textX, r }, cap = { K.csrX - 6, r - 6, box.w + K.capW }, csr = { K.csrX, r } }
    end
    r = r + rh
  end
  return box
end

-- ---- the state the draw keeps (slide / blink at 60 frames a second) ---------------------------------------------
local function frames(u)
  local now = love and love.timer and love.timer.getTime() or 0
  local t0 = u._t30 or now
  u._t30 = now
  local n = math.floor((now - t0) * 60 + (u._acc30 or 0))
  u._acc30 = ((now - t0) * 60 + (u._acc30 or 0)) - n
  return math.min(n, 30)
end
local function tick(u)
  local n = frames(u)
  for _ = 1, n do
    u.off30 = M.slideStep(u.off30 or 0)
    u.blink30 = M.blinkStep(u.blink30 or 0)
  end
  if (u.off30 or 0) == 0 then u.mov30 = false end
end

-- ---- keys --------------------------------------------------------------------------------------------------------
local function play(bag, id) pcall(Hm().play, bag.f, id) end
-- (Xd20MenuMart.say) a line about to show: lines 5 / 6 / 8 / 11 play 0x13 first (0x80060E80)
function M.errKey(lines, id)
  for k, v in pairs(lines or {}) do if v == id and M.ERR_LINES[k] then return k end end
  return nil
end
function M.onSay(bag, id)
  local u = bag and bag.ui
  if M.ON and id and u and M.errKey(u.lines, id) then M.stats.errs = (M.stats.errs or 0) + 1; play(bag, M.SND.err) end
end
-- (Xd20MenuMart.buy) the purchase's sound 0x1A (0x80062F14: 0x801851A0 (0x1A, 0, 0))
function M.onBuy(bag) if M.ON then play(bag, M.SND.buy) end end

-- true = handled (Xd20MenuMart.key asks first)
function M.key(bag, key)
  if not M.ON then return false end
  local u = bag.ui
  if not u or u.kind ~= "mart20" then return false end
  if u.ask or (u.pages and u.after) then return false end -- a line / YES / NO: round 20's flow
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  local Mm = Mart()
  local sh = bag:shop()
  if u.phase == "list" then
    local items = u.row.items
    local n = #items + 1
    u.li, u.top30 = u.li or 1, u.top30 or 0
    if up or down then
      local li, top, slide, scrolled = M.listMove(u.li, u.top30, n, down and 1 or -1)
      if slide then u.li, u.top30, u.off30, u.mov30 = li, top, slide, scrolled; M.stats.slides = M.stats.slides + 1 end
      return true
    end
    if B or (A and not items[u.li]) then u.phase, u.desc30 = "menu", nil; Mm.say(bag, u.lines.more); return true end
    if A then
      local id = items[u.li]
      local most = M.maxBuy(Mm.price(bag, id), Mm.money(bag))
      if most <= 0 then Mm.say(bag, u.lines.noMoney, nil, "list"); return true end
      u.qty = { id = id, n = 1, cur = 2, most = most }
      u.phase, u.pages = "qty", nil
      local okD, dsc = pcall(Hm().pm, bag.f, u.lines.howMany)
      u.desc30 = okD and dsc or nil
      u.desc30v = { ["-"] = sh and sh:itemName(id) or "" }
      u.qtyw30 = nil
      return true
    end
    return true
  end
  if u.phase == "qty" then
    local q = u.qty
    if not q then u.phase = "list"; return true end
    local most = q.most or M.maxBuy(Mm.price(bag, q.id), Mm.money(bag))
    if up or down then
      local v = M.dial(q.n, most, q.cur or 2, 2, up and 1 or -1)
      if v ~= q.n then q.n = v; M.stats.dials = M.stats.dials + 1; play(bag, M.SND.dial) end
      return true
    end
    if left then q.cur = math.max(1, (q.cur or 2) - 1); return true end
    if right then q.cur = math.min(2, (q.cur or 2) + 1); return true end
    if B or (A and q.n == 0) then u.phase, u.qty, u.desc30 = "list", nil, nil; return true end
    if A then
      local name = sh and sh:itemName(q.id) or ""
      Mm.say(bag, u.lines.confirm, { ["-"] = name, ["/"] = q.n, K = Mm.price(bag, q.id) * q.n })
      u.ask = { yes = true }
      local id, nn = q.id, q.n
      u.job = function() u.desc30 = nil; M.stats.buys = M.stats.buys + 1; Mm.buy(bag, id, nn) end
      return true
    end
    return true
  end
  return false
end

-- ---- drawing -----------------------------------------------------------------------------------------------------
local function inst(u, doc, id)
  u._w30 = u._w30 or {}
  local i = u._w30[id]
  if i == nil then
    i = W().open(doc, id) or false
    u._w30[id] = i
  end
  if i then W().clock(i, love.timer.getTime()) end
  return i or nil
end
local function byI(i)
  if i._byI then return i._byI end
  local t = {}
  for _, el in ipairs(i.els) do t[el.i] = el end
  i._byI = t
  return t
end
local function textOf(f, id) return Hm().sys(f, id) or Hm().pm(f, id) end
local function flat(raw, vars) return raw and Hm().flat(raw, vars) or "" end

local function chain(f, doc, pid, x, y, a, ox, oy, s)
  local n = 0
  while pid and pid ~= 0 and n < 8 do
    local p = doc.parts[pid]
    if not p then break end
    W().drawPart(f, doc, pid, x + (p.dx or 0), y + (p.dy or 0), p.w, p.h, { 255, 255, 255, a or 255 }, ox, oy, s)
    if p.f >= 128 then break end
    pid, n = p.next, n + 1
  end
end

-- the line window 0x33 (style 2) with the page's lines; the page arrow 0xBA when the line waits
function M.drawLine(ui, u, doc, ox, oy, s, gu)
  local f = ui.f
  local i = inst(u, doc, M.LINE_WIN)
  if not i then return false end
  W().draw(f, i, ox, oy, s, {})
  local el
  for _, e in ipairs(i.els) do if e.e.part == 0 and e.e.w > 0 then el = { x = e.e.x, y = e.e.y, w = e.e.w, h = e.e.h } end end
  local G = X().talkGeometry(el or { x = 52, y = 305, w = 535, h = 121 })
  local lines = u.pages[u.page or 1] or {}
  local L = X().LINE
  local px, py = 0, 0
  for k, l in ipairs(lines) do
    gu:text(0, l, ox + G.ox * s, oy + (G.oy + (k - 1) * L) * s, { scale = s, color = { 1, 1, 1, 1 } })
    px, py = gu:textWidth(0, l), (k - 1) * L
  end
  if (u.after and not u.noArrow49) or (u.page or 1) < #u.pages then -- xd49m: no arrow on a 0x02 line's last page
    local ax, ay = X().arrowSpot(G.ox + px, G.oy + py, X().frameCount())
    local p = doc.parts[X().ARROW_PART]
    if p then W().drawPart(f, doc, X().ARROW_PART, ax, ay, math.abs(p.w), math.abs(p.h), { 255, 255, 255, 255 }, ox, oy, s) end
  end
  M.stats.lines = M.stats.lines + 1
  return true
end

-- the choice window 0x59 (BUY / SELL / QUIT) at (70, 60)
function M.drawMenu(ui, u, doc, ox, oy, s, gu)
  local f = ui.f
  local labels, ms = {}, {}
  for k, id in ipairs(M.MENU_TEXTS) do
    labels[k] = flat(textOf(f, id)) ~= "" and flat(textOf(f, id)) or ({ "BUY", "SELL", "QUIT" })[k]
    ms[k] = { math.max(0, gu:textWidth(0, labels[k]) - 1), X().CELL_H + 1 }
  end
  local box = M.menuBox(ms)
  local w0 = W().window(doc, M.MENU_WIN)
  u._mw30 = u._mw30 or { st = W().start(nil, doc.anims, w0 and w0.open or 0x24), obj = W().obj(0, 0, 0) }
  local a = 255
  do -- the open fade (0x24: colour to opaque in 10 frames) on the window's own object
    local mw = u._mw30
    local n = frames(mw)
    for _ = 1, math.max(1, n) do W().tick(mw.st, mw.obj, { 0, 0 }) end
    a = mw.obj.col[4]
  end
  local x0, y0 = M.MENU_AT[1], M.MENU_AT[2]
  local col = { 255, 255, 255, a }
  if not X().drawShape(f, doc, 4, nil, x0, y0, box.w, box.h, col, ox, oy, s) then return false end
  local sel = u.phase == "menu" and (u.sel or 1) or nil
  for k, r in ipairs(box.rows) do
    if k == sel then
      W().drawCapsule(f, doc, box.tall and M.MENU_CAP or M.LIST_CAP, x0 + r.cap[1], y0 + r.cap[2], r.cap[3], a, true, love.timer.getTime(), ox, oy, s)
      chain(f, doc, box.tall and M.MENU_CSR or M.LIST_CSR, x0 + r.csr[1], y0 + r.csr[2], a, ox, oy, s)
    end
    gu:text(0, labels[k], ox + (x0 + r.text[1]) * s, oy + (y0 + r.text[2]) * s, { scale = s, color = { 1, 1, 1, a / 255 } })
  end
  M.stats.menu = M.stats.menu + 1
  M.stats.menuBox = box
  return true
end

-- the list window 0x3C
function M.drawList(ui, bag, u, doc, ox, oy, s, gu)
  local f = ui.f
  local Mm = Mart()
  local sh = bag:shop()
  local i = inst(u, doc, M.LIST_WIN)
  if not i then return false end
  local E = byI(i)
  if not (E[M.EL.rows] and E[M.EL.clip] and E[M.EL.cap]) then return false end
  tick(u)
  local items = u.row.items
  local n = #items + 1
  u.li = u.li or 1
  u.top30 = u.top30 or 0
  if u.li - 1 < u.top30 then u.top30 = u.li - 1 elseif u.li - 1 > u.top30 + M.ROWS - 1 then u.top30 = u.li - M.ROWS end
  local top, k = u.top30, u.li - 1 - u.top30
  local off = u.off30 or 0
  local state = 0
  local listActive = u.phase == "list" and not u.ask and not (u.pages and u.after)
  -- the arrows' alpha (0x80061AD0 / 0x80061A38): shown while not chosen and there is more above / below
  local chosen = u.phase ~= "list"
  local blinkA = M.arrowAlpha(u.blink30 or 0)
  if E[M.EL.up] then E[M.EL.up].obj.col[4] = (top > 0 and not chosen) and blinkA or 0 end
  if E[M.EL.down] then E[M.EL.down].obj.col[4] = (top + M.ROWS < n and not chosen) and blinkA or 0 end
  local function rt(t, x, y, wdt, col) gu:text(M.FONT, t, ox + (x + wdt - gu:textWidth(M.FONT, t)) * s, oy + y * s, { scale = s, color = col or { 1, 1, 1, 1 } }) end
  local function lt(t, x, y, col) gu:text(M.FONT, t, ox + x * s, oy + y * s, { scale = s, color = col or { 1, 1, 1, 1 } }) end
  local cur = items[u.li]
  W().draw(f, i, ox, oy, s, {
    show = function(el)
      if el.i == M.EL.csr or M.EL.coins[el.i] then return false end
      if el.i == M.EL.coupon then return state >= 2 and state <= 4 end
      return true
    end,
    other = function(el, x, y, w, h, a)
      local id = el.i
      if id == M.EL.cap then
        local cy = y + k * M.ROW + (u.mov30 and 0 or trunc(off))
        W().drawCapsule(f, doc, el.e.part, x, cy, w, 255, listActive, love.timer.getTime(), ox, oy, s)
      elseif id == M.EL.title then
        local t = flat(u.row.titleId and Hm().pm(f, u.row.titleId))
        lt(t, x + trunc((math.abs(w) - gu:textWidth(M.FONT, t)) / 2), y)
      elseif id == M.EL.money then
        rt(require("src.xd.Xd46Pda").commas(Mm.money(bag) or 0), x, y, math.abs(w)) -- xd48m: "4,900" as Dolphin g48mart f1535 (was "4900")
      elseif id == M.EL.rows then
        local c = E[M.EL.clip].e
        local g = love.graphics
        local sx, sy, sw, shh = g.getScissor()
        g.intersectScissor(ox + c.x * s, oy + c.y * s, c.w * s, c.h * s)
        local dollar = flat(textOf(f, M.TEXT.dollar)); if dollar == "" then dollar = "$" end
        local dx = math.abs(w) - gu:textWidth(M.FONT, "99999") - gu:textWidth(M.FONT, dollar)
        local first, last = 0, M.ROWS - 1
        if off > 0 and u.mov30 then first = -1 elseif off < 0 and u.mov30 then last = M.ROWS end
        for r = first, last do
          local idx = top + r + 1
          if idx >= 1 and idx <= n then
            local ry = y + r * M.ROW + (u.mov30 and trunc(off) or 0)
            local it = items[idx]
            if it then
              lt(sh and sh:itemName(it) or "", x, ry)
              lt(dollar, x + dx, ry)
              rt(tostring(Mm.price(bag, it)), x, ry, math.abs(w))
            else
              lt(flat(textOf(f, M.TEXT.cancel)) ~= "" and flat(textOf(f, M.TEXT.cancel)) or "CANCEL", x, ry)
            end
          end
        end
        if sx then g.setScissor(sx, sy, sw, shh) else g.setScissor() end
      elseif id == M.EL.desc then
        local raw, vars
        if u.desc30 then raw, vars = u.desc30, u.desc30v
        elseif cur then local itr = bag:item(cur); raw = itr and itr.d and Hm().pm(f, itr.d)
        else raw = textOf(f, M.TEXT.quit) end
        local pg = raw and Hm().fmt(raw, vars)[1] or {}
        for li2, l in ipairs(pg) do lt(l, x, y + (li2 - 1) * M.PITCH) end
      elseif id == M.EL.name and cur then
        lt(sh and sh:itemName(cur) or "", x, y)
      elseif id == M.EL.held and cur then
        lt(flat(textOf(f, M.TEXT.held), { a = Mm.held(bag, cur) }), x, y)
      end
    end })
  -- the cursor chain 0xC2 on the cursor's row (0x80061DF4: element 0x64 hidden, the chain drawn)
  local ce = E[M.EL.csr]
  if ce then
    local cy = ce.e.y + k * M.ROW + (u.mov30 and 0 or trunc(off))
    chain(f, doc, M.LIST_CSR, ce.e.x, cy, 255, ox, oy, s)
  end
  M.stats.list = M.stats.list + 1
  M.stats.top, M.stats.k = top, k
  return true
end

-- xd49m: SELL's money plate - the list window 0x3C's plate elements 106 .. 110 alone (the coin, "5,000"; Dolphin g49s2 f200, kit
-- xd/menus49), drawn over the bag's SELL screen in place of round 20's framed "$ n"
M.MONEY49 = { 106, 110 }
function M.drawMoney49(ui, bag, L)
  if not M.ON then return false end
  local u = bag.ui
  local f = ui.f
  local doc = f and W().doc(f.cache)
  local gu = X().fontUi(ui)
  if not (doc and gu and gu:font(M.FONT)) then return false end
  local ox, oy, s = Hm().view(L)
  u._w49 = u._w49 or {}
  local i = inst(u._w49, doc, M.LIST_WIN)
  if not i then return false end
  local Mm = Mart()
  W().draw(f, i, ox, oy, s, {
    show = function(el) return el.i >= M.MONEY49[1] and el.i <= M.MONEY49[2] end,
    other = function(el, x, y, w, h, a)
      if el.i == M.EL.money then
        local t = require("src.xd.Xd46Pda").commas(Mm.money(bag) or 0)
        gu:text(M.FONT, t, ox + (x + math.abs(w) - gu:textWidth(M.FONT, t)) * s, oy + y * s, { scale = s, color = { 1, 1, 1, 1 } })
      end
    end })
  return true
end

-- the quantity box 0x3D
function M.drawQty(ui, bag, u, doc, ox, oy, s, gu)
  local f = ui.f
  local Mm = Mart()
  local q = u.qty
  if not q then return false end
  u.qtyw30 = u.qtyw30 or W().open(doc, M.QTY_WIN)
  local i = u.qtyw30
  if not i then return false end
  W().clock(i, love.timer.getTime())
  local E = byI(i)
  for k2, aid in ipairs(M.QTY_EL.arrows) do if E[aid] then E[aid].obj.col[4] = (k2 == (q.cur or 2)) and 255 or 0 end end
  W().draw(f, i, ox, oy, s, {
    other = function(el, x, y, w, h, a)
      if el.i == M.QTY_EL.total then
        local t = flat(textOf(f, M.TEXT.total), { i = Mm.price(bag, q.id) * q.n })
        if not t:find("%d") then t = "$" .. tostring(Mm.price(bag, q.id) * q.n) end
        gu:text(M.FONT, t, ox + (x + math.abs(w) - gu:textWidth(M.FONT, t)) * s, oy + y * s, { scale = s, color = { 1, 1, 1, a } })
      else
        for k2, did in ipairs(M.QTY_EL.digits) do
          if el.i == did then
            local d = tostring(math.floor(q.n / 10 ^ (2 - k2)) % 10)
            gu:text(M.FONT, d, ox + (x + math.abs(w) - gu:textWidth(M.FONT, d)) * s, oy + y * s, { scale = s, color = { 1, 1, 1, a } })
          end
        end
      end
    end })
  M.stats.qty = M.stats.qty + 1
  return true
end

-- the screen: true = drawn (the SELL phases stay round 20's: the bag in SELL mode)
function M.draw(ui, bag, L)
  if not M.ON then return false end
  local u = bag.ui
  if not u or u.kind ~= "mart20" then return false end
  if u.phase ~= "menu" and u.phase ~= "list" and u.phase ~= "qty" then return false end
  local f = ui.f
  local doc = f and W().doc(f.cache)
  local gu = X().fontUi(ui)
  if not (doc and gu and gu:font(0) and gu:font(M.FONT) and W().window(doc, M.LIST_WIN) and W().window(doc, M.QTY_WIN)) then return false end
  local ox, oy, s = Hm().view(L)
  local ok = true
  if u.phase == "menu" then
    if u._w30 then u._w30[M.LIST_WIN] = nil end -- the list closes (0x7C) when BUY ends
    ok = M.drawMenu(ui, u, doc, ox, oy, s, gu)
  else
    u._mw30 = nil
    ok = M.drawList(ui, bag, u, doc, ox, oy, s, gu)
    if ok and u.phase == "qty" and not u.ask then ok = M.drawQty(ui, bag, u, doc, ox, oy, s, gu) end
  end
  if not ok then return false end
  if u.pages and u.pages[u.page or 1] then M.drawLine(ui, u, doc, ox, oy, s, gu) end
  if u.ask then Hm().yesNo(ui, f, u.ask.yes, ox, oy, s, u.ask) end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
