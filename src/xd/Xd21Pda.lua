-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 21 (XD-MENUS): THE P*DA'S TOP PAGE FROM ITS OWN WINDOW (start.dol window 0x6B,
-- element group 4, sound set 9; read at import by Xd21MenuImport, run by Xd21Win). The window's
-- elements, at their own places on the 640 x 480 frame:
--   * the CARD (left): the player's name (15191 "\1+", x 77 y 132), ID No. (15192) and its number
--     (an element with no text, x 201 y 151), POKeMON Dollars (15193) / $ (15196), POKe Coupons
--     (15194) / pts (15197), Play Time (15195) / the time (15198 "\1L"), the portrait spot
--     (x 56 y 189, 130 x 104: uv_pda_top_00's first frame);
--   * the MENU (right, on a curve): Shadow Monitor (15184, x 370 y 145), Strategy Memo (15182,
--     x 385 y 190), Mailbox (15183, x 388 y 236), Spot Monitor (15361, x 383 y 281), Cancel (15181,
--     x 368 y 326) - the five cursor rows (flag 0x80);
--   * the HELP bar: uv_pda_all_00's parts 0x221 (x 34 w 572) and 0x222 (its ends, mirrored at x 606),
--     y 404 h 45; the help line's element x 32 y 418 w 576;
--   * the backdrops: the picture sets pda_add_func_00 / pda_switch_00 (parts 0x340 / 0x382, kind 3,
--     full screen) - not drawn here (the round-7 backdrop and the device model stay);
--   * open / close: the window's animations 0x132 / 0x136 (fade in / out over 20 frames).
-- The rows' callback 0x80038FAC decides what each row shows (not read): RECONSTRUCTED - Spot Monitor
-- is hidden (its unlock is not read), the selected row lit, the others dimmed.

local D = {}
D.WIN = 0x6B
D.TEXT = { name = 15191, id = 15192, money = 15193, coupons = 15194, time = 15195, moneyV = 15196, couponsV = 15197, timeV = 15198,
  shadow = 15184, memo = 15182, mailbox = 15183, spot = 15361, cancel = 15181 }
D.ROWS = { [15184] = "shadow", [15182] = "memo", [15183] = "mailbox", [15361] = "spot", [15181] = "cancel" }
D.ORDER = { "shadow", "memo", "mailbox", "cancel" } -- the window's order without the Spot Monitor

local GREEN = { 0.35, 0.95, 0.4 }
D.BACKDROPS = nil -- xd44m: { 0x340, 0x382 } = pda_add_func_00 / pda_switch_00 (kind 3 parts of window 0x6B) drew only the Spot Monitor's small switch pieces - not the device: off
D.ROW_SIZE, D.CARD_SIZE, D.HELP_SIZE = 22, 19, 21 -- xd44m: Dolphin f451's menu rows / card / help line sizes (round 21's 17 / 17 / 16 were ~25 % small)
D.BAR, D.BAR_W, D.ROW_OFF = { 0.42, 0.62, 0.36, 0.95 }, 150, { 1, 1, 1 } -- xd44m: the chosen row's green bar (f451), the others white
D.LABEL, D.VALUE_SIZE = { 0.21, 0.61, 0.51 }, 21 -- xd46m: Dolphin f451's card - teal labels / name (~ 52, 155, 128), the values in font 0
D.CARD47 = { dy = { [15191] = -1, [15192] = -2, [15193] = -2, [15194] = -2, [15195] = -2, [15196] = -6, [15197] = -6, [15198] = -6 }, idDy = -6 } -- xd47m: the card's text as Dolphin f451 (Xd47Pda: label / value fonts; dy = per-text offsets in 640 x 480 units)
D.DEVICE = true -- xd44m: the device model behind the window, framed as Dolphin p44 f451 (XdPda.drawDevice44)
D.stats = {}

function D.inst(p)
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(p.f and p.f.cache)
  if not doc then return nil end
  if p.win21 == nil then p.win21 = W.open(doc, D.WIN) or false end
  return p.win21 or nil
end

-- (pure) a value's text: \1P = the number, \1L = h:mm, \1+ = the player's name
function D.fill(raw, vars)
  return (tostring(raw or ""):gsub("\1(.)", function(c)
    if c == "P" then return tostring(vars.P or "") end
    if c == "L" then return tostring(vars.L or "") end
    if c == "+" then return tostring(vars.name or "") end
    return ""
  end):gsub("[%z\1-\31]", ""))
end

-- the top page; true = drawn (XdPda:draw skips its own card and list)
function D.drawTop(p, L)
  local W = require("src.xd.Xd21Win")
  local inst = D.inst(p)
  if not inst then return false end
  if p.phase == "out" and not inst.closing then W.close(inst) end
  W.clock(inst, love.timer.getTime())
  local ox, oy, s = require("src.xd.Xd20Menu").view(L)
  local st = p.st or {}
  local secs = math.floor(st.playSeconds or 0)
  local vars = { name = p.player or "", L = ("%d:%02d"):format(math.floor(secs / 3600), math.floor(secs / 60) % 60) }
  local sel = D.ORDER[p.sel or 1]
  local g = love.graphics
  p.rects = {}
  local idValue = ("%05d"):format((st.trainerId or (st.party and st.party[1] and st.party[1].otId) or 0) % 65536)
  if D.BACKDROPS then -- xd44m: the window's full-screen picture sets (the device's two round screens and frame; Dolphin p44 f451)
    local X24 = require("src.xd.Xd24Msg")
    local now = love.timer.getTime()
    local dt = p._bd44 and math.min(0.1, now - p._bd44) or 0
    p._bd44 = now
    g.setColor(0, 0, 0, 1); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
    for _, part in ipairs(D.BACKDROPS) do
      if pcall(X24.drawBackdrop, p.f, W.doc(p.f.cache), part, 0, 0, 640, 480, { 255, 255, 255, 255 }, ox, oy, s, dt) then D.stats.backdrops = (D.stats.backdrops or 0) + 1 end
    end
  end
  if D.DEVICE and p.drawDevice44 then pcall(p.drawDevice44, p, L, ox, oy, s) end -- xd44m
  if D.DEVICE and p.dev then pcall(require("src.xd.Xd46Pda").drawLamp, p, ox, oy, s, sel) end -- xd46m: the chosen row's lamp lit (Dolphin p44 f451 / 851 / 1301)
  W.draw(p.f, inst, ox, oy, s, {
    show = function(el) local r = D.ROWS[el.e.text]; return r ~= "spot" end,
    text = function(el, x, y, w, h, a)
      local id = el.e.text
      local row = D.ROWS[id]
      local raw = p:msg(id) or ""
      local t = raw
      if id == D.TEXT.moneyV then t = D.fill(p.text[id], { P = require("src.xd.Xd46Pda").commas(st.money or 0) }) -- xd46m: "5,000" as Dolphin f451
      elseif id == D.TEXT.couponsV then t = D.fill(p.text[id], { P = st.coupons or 0 })
      elseif id == D.TEXT.timeV then t = D.fill(p.text[id], vars)
      elseif id == D.TEXT.name then t = D.fill(p.text[id], vars) end
      local col = { 1, 1, 1, a }
      if row then
        local on = row == sel
        col = on and { 1, 1, 1, a } or (D.ROW_OFF or { 0.6, 0.75, 0.7, a }) -- xd44m: Dolphin f451: the rows white, the chosen on a green bar
        if D.ROW_OFF then col = { D.ROW_OFF[1], D.ROW_OFF[2], D.ROW_OFF[3], a } end
        if on then
          local bc = D.BAR or { 0.1, 0.45, 0.42, 0.55 }
          local ok48, d48 = pcall(require("src.xd.Xd48Pda").bar, ox, oy, s, y - 4, h + 8, a) -- xd48m: the bar between the two screens' rims (Dolphin p44)
          if not (ok48 and d48) then g.setColor(bc[1], bc[2], bc[3], bc[4] * a); g.rectangle("fill", ox + (x - 8) * s, oy + (y - 4) * s, (D.BAR_W or (w + 16)) * s, (h + 8) * s, (D.BAR and 0 or 6) * s) end
        end
        for k, r in ipairs(D.ORDER) do if r == row then p.rects[k] = { x = ox + (x - 8) * s, y = oy + (y - 6) * s, w = (w + 16) * s, h = (h + 12) * s } end end
      elseif id == D.TEXT.id or id == D.TEXT.money or id == D.TEXT.coupons or id == D.TEXT.time or id == D.TEXT.name then
        col = { GREEN[1], GREEN[2], GREEN[3], a }
        if D.LABEL then col = { D.LABEL[1], D.LABEL[2], D.LABEL[3], a } end -- xd46m
      end
      local sz = row and (D.ROW_SIZE or 17) or (D.CARD_SIZE or 17) -- xd44m
      if not row and D.VALUE_SIZE and (id == D.TEXT.moneyV or id == D.TEXT.couponsV or id == D.TEXT.timeV or id == D.TEXT.name) then sz = D.VALUE_SIZE end -- xd46m: the values in the large font (Dolphin f451)
      local X47 = D.CARD47 and require("src.xd.Xd47Pda")
      if X47 and not row then -- xd47m: Dolphin f451's card - labels font 1 condensed, values / name font 0 at 22, tops at y + TEXT_DY
        local dy = (D.CARD47.dy or {})[id] or 0
        if id == D.TEXT.id or id == D.TEXT.money or id == D.TEXT.coupons or id == D.TEXT.time then
          if X47.label(p, t, ox + x * s, oy + (y + dy) * s, s, col) then return end
        else sz = X47.VALUE_SIZE end
        p:tx(t, ox + x * s, oy + (y + dy) * s, sz * s, col)
        return
      end
      if row then local ok48, d48 = pcall(require("src.xd.Xd48Pda").rowText, p, t, ox + x * s, oy + (y + (h - 18) / 2) * s, sz * s, s, col); if ok48 and d48 then return end end -- xd48m: the rows' tops / width as Dolphin p44
      p:tx(t, ox + x * s, oy + (y + (h - 18) / 2) * s, sz * s, col)
    end,
    other = function(el, x, y, w, h, a)
      local e = el.e
      if e.text == 0 and e.w == 90 and e.h == 18 and e.y == 151 then if D.CARD47 then local X47 = require("src.xd.Xd47Pda"); p:tx(idValue, ox + (x + X47.ID_INDENT) * s, oy + (y + (D.CARD47.idDy or 0)) * s, X47.VALUE_SIZE * s, { 1, 1, 1, a }) else p:tx(idValue, ox + (x + (D.VALUE_SIZE and 20 or 0)) * s, oy + y * s, (D.VALUE_SIZE or 17) * s, { 1, 1, 1, a }) end end -- xd47m: CARD47 -- ID No.'s number (xd46m: the large font, indented as Dolphin f451)
      if e.part == 0 and e.w == 130 and e.h == 104 and p.portrait then -- the portrait spot
        local _, _, _, qh = p.portraitQuad:getViewport()
        local _, _, qw = p.portraitQuad:getViewport()
        g.setColor(1, 1, 1, a); g.draw(p.portrait, p.portraitQuad, ox + x * s, oy + y * s, 0, w * s / qw, h * s / qh)
      end
      if e.part == 0 and e.w == 576 and e.h == 22 then -- the help line
        local k = D.ORDER[p.sel or 1]
        local help = ({ shadow = p.MSGHELP and p.MSGHELP.shadow })[k]
        local P = require("src.xd.XdPda")
        local hid = ({ shadow = P.MSG.helpShadow, memo = P.MSG.helpMemo, mailbox = P.MSG.helpMail, cancel = P.MSG.helpCancel })[k]
        p:tx(help or p:msg(hid) or "", ox + x * s, oy + y * s, (D.HELP_SIZE or 16) * s, { 1, 1, 1, a }) -- xd44m
      end
    end })
  return true
end

return D
