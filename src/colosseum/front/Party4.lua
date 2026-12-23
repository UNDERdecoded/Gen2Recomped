-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTY PAGE'S MEMBER PANELS (front round 4, user goal 2): the game's
-- own panel windows instead of round 12's green stand-in boxes, with the
-- Shadow POKeMON's rows and the RED Hyper Mode draw.
--
-- FROM CODE (start.dol, USA):
--   * each party slot is a panel window: 0x64 / 0x65 for the two big slots
--     (window 0x63's choosable elements 0x3B0 / 0x3B1, 241 x 96), 0x66..0x69
--     for the four small ones (0x3B2..0x3B5, 257 x 58); every element's
--     callback is 0x80019F6C (the slot's data: 0x30 bytes, as the battle's
--     HP box - +0x17 level, +0x18 max HP, +0x1A HP, +0x24 status, +0x26 the
--     face, +0x28 gender, +0x29 the Shadow kind, +0x2A item).
--   * the Shadow kind +0x29 (0 plain, 1 Shadow, 2 Hyper Mode): the Shadow
--     rows 0x3B8 / 0x3B9 (big: body, frame) and 0x3C3 / 0x3C7 / 0x3C8
--     (small: face frame, body, frame) show for kind 1; for kind 2 they are
--     drawn by 0x8001DACC (front/HyperHud3: red vertex colour minus half of
--     the drifting caustic) with t = the page's counter r13 - 0x6518
--     modulo 1000 / 1000.0 - and not the plain way; the plain rows 0x129D /
--     0x129E (big) and 0x3C2 / 0x3C5 / 0x3C6 (small) show for kind 0 only.
--   * the other elements: the name 0x3C1 / 0x547 (+ the gender sign, message
--     0xD67 / 0xD68 by +0x28), the level 0x3C0 / 0x546 (+0x17), HP "cur / max"
--     0x3BF / 0x545, the HP bar 0x3BE / 0x12A2 (green / yellow / red at > 50 %
--     / > 20 % / else, (HP x width + max - 1) / max wide), the face 0x12A0 /
--     0x3C4 (0x8010B9E8, the battle HUD's face pictures), the item mark
--     0x3BB / 0x3CA (shown when +0x2A is not 0), the status 0x3BA / 0x3CB
--     (+0x24), the cursor's highlight 0x542 / 0x12A3 (the slot under the
--     cursor) and the switch's mark 0x543 / 0x12A4 (the slot being moved).
-- RECONSTRUCTED: the panel's place (the slot element's top-left corner; the
-- page copies its six slot rows' x / y, 0x80019754, the table not read
-- through), the HP bar's sprites (the battle box's green / yellow / red
-- rows; the panel's ids 0x64..0x66 go through 0x80104160, not read), the
-- highlight's own animation (0x80107E78 anim 0x2D / 0x20D: drawn still), the
-- fonts (the port's), the hand cursor (the port's, for keyboard / pad
-- players), the counter's start (when the page opens).

local M = {}
M.OFF = false
M.stats = { panels = 0, hyper = 0, shadow = 0, plain = 0 }
M.BIG = { 0x64, 0x65 }
M.SMALL = { 0x66, 0x67, 0x68, 0x69 }
M.PERIOD = 1000 -- frames (0x80019F6C: r13 - 0x6518 / 1000.0)
M.SHADOW_ONLY = { [0x3B8] = true, [0x3B9] = true, [0x3C3] = true, [0x3C7] = true, [0x3C8] = true }
M.PLAIN_ONLY = { [0x129D] = true, [0x129E] = true, [0x3C2] = true, [0x3C5] = true, [0x3C6] = true }
M.EL = {
  name = { [0x3C1] = true, [0x547] = true }, level = { [0x3C0] = true, [0x546] = true },
  hp = { [0x3BF] = true, [0x545] = true }, bar = { [0x3BE] = true, [0x12A2] = true },
  face = { [0x12A0] = true, [0x3C4] = true }, item = { [0x3BB] = true, [0x3CA] = true },
  status = { [0x3BA] = true, [0x3CB] = true }, cursor = { [0x542] = true, [0x12A3] = true },
  swap = { [0x543] = true, [0x12A4] = true }, none = { [0x544] = true, [0x12A5] = true },
}
M.GENDER_MSG = { [0] = 0xD67, [1] = 0xD68 }
M.NAME_FONT, M.NUM_FONT = 3, 3 -- uifx1: Dolphin's party panels print name / level / HP in the narrow 18 px font

-- pure: the slot's Shadow kind (+0x29: 0x80019F6C's 0 / 1 / 2)
function M.kind(m)
  if not (m and (m.shadow or m.shadowId)) then return 0 end
  if m.shadow == 0 or m.shadow == false then return 0 end
  return m.hyper and 2 or 1
end

-- pure: is element id visible for a kind (nil = not a Shadow / plain row)
function M.rowVisible(id, kind)
  if M.SHADOW_ONLY[id] then return kind ~= 0 end
  if M.PLAIN_ONLY[id] then return kind == 0 end
  return nil
end

-- pure: does element id take the Hyper Mode draw
function M.hyperRow(id, kind) return kind == 2 and M.SHADOW_ONLY[id] == true end

-- pure: the page counter's phase (frames since the page opened)
function M.phase(frames) return (math.floor(frames or 0) % M.PERIOD) / M.PERIOD end

-- pure: the panel window for slot i of n (slots 1 / 2 big, 3..6 small)
function M.window(i)
  if i <= 2 then return M.BIG[i] end
  return M.SMALL[i - 2]
end

-- pure: HP bar width / band (as the battle box: 0x80019F6C at 0x8001A6E8)
function M.barWidth(hp, max, w)
  if not max or max <= 0 or not hp or hp <= 0 then return 0 end
  return math.floor((hp * w + max - 1) / max)
end
function M.band(hp, max)
  if hp <= max * 20 / 100 then return 2 end
  if hp <= max * 50 / 100 then return 1 end
  return 0
end

local function gender(m)
  local gd = m.gender
  if gd == "m" or gd == "M" or gd == 0 then return 0 end
  if gd == "f" or gd == "F" or gd == 1 then return 1 end
  return nil
end

-- draw one member's panel at the slot rectangle b (game space); returns true when drawn
function M.drawSlot(bag, W, ui, b, m, sel, frames)
  if M.OFF or not (W and ui and m) then return false end
  local win = M.window(b.i)
  local wd = win and W:window(win)
  if not wd then return false end
  local g = love.graphics
  local K = require("src.colosseum.field.FieldSkin")
  local B19 = require("src.colosseum.battle.Battle19")
  local kind = M.kind(m)
  local t = M.phase(frames)
  local ox, oy = b.x, b.y
  do local A7 = require("src.colosseum.front.WinAnim7"); local dx, dy = A7.slot(W, b.i, b.x, function() return M.drawSlot(bag, W, ui, b, m, sel, frames) end); ox, oy = ox + dx, oy + dy end -- round 7: the slot window's slide (0x8001AF44: 0x11E / 0x116 by its x, closes 0x122 / 0x11A)
  local winTex = W:windowTexture(win)
  local u = bag.ui or {}
  local white = { 1, 1, 1, 1 }
  local shadowCol = { 0, 0, 0, 0.6 }
  M.stats.panels = M.stats.panels + 1
  if kind == 2 then M.stats.hyper = M.stats.hyper + 1 elseif kind == 1 then M.stats.shadow = M.stats.shadow + 1 else M.stats.plain = M.stats.plain + 1 end
  local hp, max = m.hp or 0, math.max(1, m.max or 1)
  for _, el in ipairs(W:elements(win)) do
    local id, e = el.i, el.e
    local x, y, ew = ox + e.x, oy + e.y, math.abs(e.w)
    local tex, sp = W:sprite(e.s, winTex)
    local show = M.rowVisible(id, kind)
    if m.egg and ({ [0x3BC] = true, [0x3BD] = true, [0x3C9] = true, [0x12A1] = true })[id] then show = false end -- r50: an EGG's slot has no "Lv" label (sprite 424) and no HP bar frame (423), as Gen 3's party
    if show == nil then
      if M.EL.cursor[id] then show = sel
      elseif M.EL.swap[id] then show = (u.swap ~= nil and u.swap == b.i)
      elseif M.EL.item[id] then show = (m.item ~= nil and m.item ~= 0 and m.item ~= false)
      elseif M.EL.none[id] or M.EL.bar[id] or M.EL.face[id] or M.EL.status[id] or M.EL.name[id] or M.EL.level[id] or M.EL.hp[id] then show = "special"
      else show = true end
    end
    if show == "special" then
      if M.EL.bar[id] then
        local bw = M.barWidth(hp, max, ew)
        local s = ({ B19.SPR.GREEN, B19.SPR.YELLOW, B19.SPR.RED })[M.band(hp, max) + 1]
        local t2, sp2 = W:sprite(s, winTex)
        if bw > 0 and t2 and sp2 then g.setColor(1, 1, 1, e.a / 255); ui:drawRect(t2, sp2.x, sp2.y, sp2.w, sp2.h, x, y, bw, e.h) end
      elseif M.EL.face[id] then
        local okF, img = pcall(B19.faceImage, { f = bag.f }, m)
        if okF and img then
          g.setColor(1, 1, 1, 1)
          local q = ui:quad(img, 0, 0, math.min(42, img:getWidth()), math.min(42, img:getHeight()))
          g.draw(img, q, x, y, 0, ew / 42, e.h / 42)
        end
      elseif M.EL.status[id] then
        local s = m.status and B19.STATUS_SPRITE[m.status]
        local t2, sp2 = W:sprite(s, winTex)
        if t2 and sp2 then g.setColor(1, 1, 1, 1); ui:drawRect(t2, sp2.x, sp2.y, sp2.w, sp2.h, x, y, math.min(ew, sp2.w), math.min(e.h, sp2.h)) end
      elseif M.EL.name[id] then
        local name = m.name or "?"
        local gi = gender(m)
        local sign, signCol = require("src.colosseum.front.Gender50").sign(W, gi, ui, K.F_MENU) -- r50: the sign message's colour code has 4 argument bytes (was drawn as "??")
        local th = ui:lineHeight(K.F_MENU)
        -- the element's width is the name's room (the port's font is wider than the game's: condensed to fit)
        local NF = M.NAME_FONT or K.F_MENU -- uifx1: the narrow font (Dolphin)
        local nw = ui:textWidth(NF, name) + (sign and ui:textWidth(K.F_MENU, sign) + 2 or 0)
        local sc = (nw > ew and nw > 0) and ew / nw or 1
        local ty = y + math.floor((e.h - th * sc) / 2)
        g.push(); g.translate(x, ty); g.scale(sc, 1)
        ui:text(NF, name, 0, 0, { color = (sel and not M.NAME_FONT) and { 1, 0.86, 0.35, 1 } or white, shadow = shadowCol }) -- uifx1: white (Dolphin: the red frame marks the slot)
        if sign then ui:text(K.F_MENU, sign, ui:textWidth(NF, name) + 2, 0, { color = signCol or white, shadow = shadowCol }) end -- r50: in the message's own colour
        g.pop()
      elseif M.EL.level[id] then
        local th = ui:lineHeight(K.F_SMALL)
        local LF = M.NUM_FONT or K.F_SMALL; th = ui:lineHeight(LF) -- uifx1
        if m.level then ui:text(LF, tostring(m.level), x, y + math.floor((e.h - th) / 2), { color = white, shadow = shadowCol, align = "right", w = ew }) end
      elseif M.EL.hp[id] then
        local th = ui:lineHeight(K.F_SMALL)
        local LF = M.NUM_FONT or K.F_SMALL; th = ui:lineHeight(LF) -- uifx1: Dolphin "91/ 93" in the narrow font
        ui:text(LF, (M.NUM_FONT and "%d/%3d" or "%d/%d"):format(hp, m.max or 0), x, y + math.floor((e.h - th) / 2), { color = white, shadow = shadowCol, align = "right", w = ew - 2 })
      end
    elseif show and tex and sp and e.w ~= 0 and e.h ~= 0 then
      g.setColor(1, 1, 1, e.a / 255)
      local lo = M.EL.cursor[id] and require("src.colosseum.front.WinAnim7").loopObj(W, "p4cursor", e.s) -- round 7: the cursor frame's sprite animation (0x2D: 95 -> 105 % while fading, a 40-frame loop)
      if lo then g.setColor(lo.r / 255, lo.g / 255, lo.b / 255, e.a / 255 * lo.a / 255); g.push(); g.translate(x + ew / 2, y + e.h / 2); g.scale(lo.sx, lo.sy); g.translate(-(x + ew / 2), -(y + e.h / 2)) end
      if M.hyperRow(id, kind) then
        require("src.colosseum.front.HyperHud3").hyperRect(ui, tex, sp.x, sp.y, sp.w, sp.h, x, y, ew, e.h, t)
      elseif e.w < 0 then
        g.push(); g.translate(x + ew, y); g.scale(-1, 1)
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, ew, e.h)
        g.pop()
      else
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, ew, e.h)
      end
      if lo then g.pop() end -- round 7
    end
  end
  g.setColor(1, 1, 1, 1)
  -- the port's hand on the slot (keyboard / pad players)
  if sel then K.hand(ui, ox + 10, oy + b.h / 2, 0.5) end -- round 7: moves with the slot window
  return true
end

-- uifx1: an EMPTY slot (Dolphin: the four right-hand panels show with no member): the slot window's plain pieces
-- (frame, face box, panel) without the member's data rows (name, level, HP, bar, face, item, status, cursor, swap)
M.EMPTY_ON = true
function M.drawEmpty(bag, W, ui, b)
  if not M.EMPTY_ON then return false end
  local win = M.window(b.i)
  local wd = win and W:window(win)
  if not wd then return false end
  local g = love.graphics
  local winTex = W:windowTexture(win)
  local skip = { M.EL.name, M.EL.level, M.EL.hp, M.EL.bar, M.EL.face, M.EL.item, M.EL.status, M.EL.cursor, M.EL.swap }
  for _, el in ipairs(W:elements(win)) do
    local id, e = el.i, el.e
    local drop = M.rowVisible(id, 0) == false or M.PLAIN_ONLY[id] == nil and M.SHADOW_ONLY[id]
    for _, set in ipairs(skip) do if set[id] then drop = true end end
    if ({ [0x3BC] = true, [0x3BD] = true, [0x3C9] = true, [0x12A1] = true })[id] then drop = true end -- the "Lv" label and the HP frame
    local tex, sp = W:sprite(e.s, winTex)
    if not drop and tex and sp and e.w ~= 0 and e.h ~= 0 then
      local ew = math.abs(e.w)
      g.setColor(1, 1, 1, e.a / 255)
      if e.w < 0 then g.push(); g.translate(b.x + e.x + ew, b.y + e.y); g.scale(-1, 1); ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, 0, 0, ew, e.h); g.pop()
      else ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, b.x + e.x, b.y + e.y, ew, e.h) end
    end
  end
  g.setColor(1, 1, 1, 1)
  return true
end

-- FieldPartyWindows' slot hook ("-- front"): the page's counter runs from the page's first draw
function M.install()
  if M._installed then return end
  local okP, PW = pcall(require, "src.colosseum.field.FieldPartyWindows")
  if not (okP and type(PW) == "table") then return end
  M._installed = true
  PW.drawSlot = function(bag, W, ui, b, m, sel)
    if M.OFF then return false end
    local now = love.timer.getTime()
    local u = bag.ui
    if u and (not u.front4t0 or (M.lastDraw and now - M.lastDraw > 0.5)) then u.front4t0 = now end
    M.lastDraw = now
    local frames = u and u.front4t0 and (now - u.front4t0) * 60 or 0
    local ok, r = pcall(M.drawSlot, bag, W, ui, b, m, sel, frames)
    if not ok then M.stats.err = tostring(r); return false end
    return r
  end
  -- front round 9: while the action window (0x6B ..) is up, the party page under it is drawn without the port's
  -- own CANCEL row (window 0x63 has none in the game; it showed through the action window's see-through box)
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if okB and type(B) == "table" and type(B.draw) == "function" and not B._front9 then
    B._front9 = true
    local oDraw = B.draw
    B.draw = function(self, L)
      local u = self.ui
      local back = M.CANCEL_UNDER ~= true and u and u.kind == "partyAction" and type(u.back) == "table" and u.back or nil
      if back then back.under9 = true end
      local ok, e = pcall(oDraw, self, L)
      if back then back.under9 = nil end
      if not ok then error(e, 0) end
    end
  end
end

return M
