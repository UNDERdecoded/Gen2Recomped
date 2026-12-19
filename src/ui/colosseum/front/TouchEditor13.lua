-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S TOUCH CONTROLS SCREEN FOR POKEMON COLOSSEUM / COLOSSEUM+
-- (front round 13, a user request). The same screen as the launcher's other
-- games (src/ui/TouchControlsEditor: the navy field, the chrome cards, drag a
-- control to move it, -/+ size, Reset, Done, the ON / OFF switch, portrait
-- and landscape kept apart) for the GameCube layout (front/TouchLayout13),
-- plus what that layout has per control: SIZE, OPACITY and HIDE, per game
-- (COLOSSEUM / COLOSSEUM+; COLOSSEUM+ follows COLOSSEUM until it is edited
-- or SAME AS COLOSSEUM is turned off) and the HAPTICS switch.
--
-- Opened by main.lua's Touch Controls handler when the game is Colosseum
-- (the Colosseum card's Touch Controls button), or from the other games'
-- editor by its COLOSSEUM button; ALL GAMES goes back to that editor.
-- Saved on Done (colosseum_touch.lua in the save dir).

local TL = require("src.colosseum.front.TouchLayout13")
local Touch = require("src.colosseum.front.Touch13")

local E = {}

local PAL = {
  bgTop = { 8, 14, 36 }, bgBot = { 4, 8, 22 }, white = { 245, 248, 255 }, label = { 160, 175, 210 },
  green = { 80, 220, 140 }, red = { 240, 90, 110 }, card = { 18, 28, 58 }, stroke = { 120, 150, 220 },
  btn = { 60, 70, 110 }, gold = { 255, 210, 90 },
}
local function col(c, a) love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end
local function inside(r, x, y) return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end

function E.load(opts)
  opts = opts or {}
  E.onClose, E.onSwitch = opts.onClose, opts.onSwitch
  E.drag, E.rects = nil, {}
  E.doc = TL.load(true)
  E.profileName = opts.profile == "plus" and "plus" or "colosseum"
  E.sel = "a"
  E.fonts = { title = love.graphics.newFont(24), body = love.graphics.newFont(14), btn = love.graphics.newFont(15) }
  E.art = Touch.new({ down = function() end, up = function() end, axis = function() end })
  E.dirty = false
end

function E.unload()
  E.drag = nil
  E.onClose, E.onSwitch = nil, nil
end

local function persist() if E.dirty then TL.save(); E.dirty = false end end

-- the profile being edited (a COLOSSEUM+ that inherits shows COLOSSEUM's; the first edit copies it)
local function prof() return (TL.profile(E.doc, E.profileName)) end
local function editable()
  if E.profileName == "plus" then TL.detach(E.doc, "plus") end
  E.dirty = true
  return E.doc.profiles[E.profileName]
end

local function rect()
  local ok, ox, oy, sw, sh = pcall(function() return require("src.core.SafeArea").rect() end)
  if ok and sw and sw > 0 then return ox, oy, sw, sh end
  local w, h = love.graphics.getDimensions()
  return 0, 0, w, h
end

local function layout()
  local ox, oy, sw, sh = rect()
  return TL.layout(prof(), ox, oy, sw, sh), ox, oy, sw, sh
end

local function close()
  persist()
  local cb = E.onClose
  E.unload()
  if cb then cb() end
end

-- ---- drawing ---------------------------------------------------------------------------------------
local function chromeBtn(r, label, fill, font)
  col(fill, 0.92)
  love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, 8, 8)
  col(PAL.white, 0.2)
  love.graphics.rectangle("line", r.x, r.y, r.w, r.h, 8, 8)
  font = font or E.fonts.btn
  love.graphics.setFont(font)
  col(PAL.white)
  local tw = font:getWidth(label)
  local k = math.min(1, (r.w - 8) / math.max(1, tw))
  love.graphics.print(label, r.x + (r.w - tw * k) / 2, r.y + (r.h - font:getHeight() * k) / 2, 0, k, k)
end

function E.draw()
  local g = love.graphics
  local W, H = g.getDimensions()
  local L, ox, oy, sw, sh = layout()
  local s = math.max(0.75, math.min(1.35, math.min(sw, sh) / 420))
  E.rects = {}
  col(PAL.bgBot)
  g.rectangle("fill", 0, 0, W, H)
  col(PAL.bgTop, 0.85)
  g.circle("fill", ox + sw * 0.5, oy + sh * 0.15, math.max(sw, sh) * 0.55)
  -- a faint 4:3 frame: where the game's picture sits (the controls ride over it)
  do
    local gs = math.min(sw / 640, sh / 480)
    col(PAL.stroke, 0.18)
    g.rectangle("line", ox + (sw - 640 * gs) / 2, oy + (sh - 480 * gs) / 2, 640 * gs, 480 * gs)
  end

  -- the chrome column: between the triggers in landscape, the top of the screen in portrait
  local land = sw > sh
  local cx0 = land and (ox + sw * 0.21) or (ox + 10 * s)
  local cw = land and (sw * 0.58) or (sw - 20 * s)
  local pad, rowH, gap = 8 * s, 34 * s, 6 * s
  local y = oy + pad
  -- row 1: title + ALL GAMES + Done
  g.setFont(E.fonts.title)
  col(PAL.white)
  local title = "Touch Controls"
  local tk = math.min(1, (cw * 0.5) / E.fonts.title:getWidth(title))
  g.print(title, cx0, y + (rowH - E.fonts.title:getHeight() * tk) / 2, 0, tk, tk)
  local bw = math.min(96 * s, cw * 0.22)
  E.rects.done = { x = cx0 + cw - bw, y = y, w = bw, h = rowH }
  E.rects.all = { x = E.rects.done.x - gap - bw, y = y, w = bw, h = rowH }
  chromeBtn(E.rects.done, "Done", PAL.green)
  if E.onSwitch then chromeBtn(E.rects.all, "All games", PAL.btn) else E.rects.all = nil end
  y = y + rowH + gap
  -- row 2: the game + Reset
  local p = prof()
  local half = (cw - gap) / 2
  E.rects.game = { x = cx0, y = y, w = half, h = rowH }
  chromeBtn(E.rects.game, "< " .. TL.PROFILE_NAMES[E.profileName] .. " >", { 40, 60, 120 })
  E.rects.reset = { x = cx0 + half + gap, y = y, w = half, h = rowH }
  chromeBtn(E.rects.reset, "Reset " .. (L.orientation == "landscape" and "landscape" or "portrait"), PAL.btn)
  y = y + rowH + gap
  -- row 3: ON / OFF, haptics, (COLOSSEUM+) same as COLOSSEUM
  local n = E.profileName == "plus" and 3 or 2
  local w3 = (cw - gap * (n - 1)) / n
  E.rects.toggle = { x = cx0, y = y, w = w3, h = rowH }
  chromeBtn(E.rects.toggle, "Controls: " .. (p.enabled ~= false and "ON" or "OFF"), p.enabled ~= false and { 40, 130, 90 } or { 150, 50, 70 })
  E.rects.haptics = { x = cx0 + w3 + gap, y = y, w = w3, h = rowH }
  chromeBtn(E.rects.haptics, "Haptics: " .. (p.haptics and "ON" or "OFF"), p.haptics and { 40, 130, 90 } or PAL.btn)
  if n == 3 then
    local inh = E.doc.profiles.plus.inherit
    E.rects.inherit = { x = cx0 + 2 * (w3 + gap), y = y, w = w3, h = rowH }
    chromeBtn(E.rects.inherit, "Same as Colosseum: " .. (inh and "ON" or "OFF"), inh and { 40, 130, 90 } or PAL.btn)
  else E.rects.inherit = nil end
  y = y + rowH + gap
  -- row 4: the chosen control: size, opacity, hide
  local c = L[E.sel]
  col(PAL.card, 0.9)
  g.rectangle("fill", cx0, y, cw, rowH, 8, 8)
  col(PAL.stroke, 0.4)
  g.rectangle("line", cx0, y, cw, rowH, 8, 8)
  g.setFont(E.fonts.body)
  col(PAL.gold)
  local nameW = math.min(cw * 0.26, 120 * s)
  local nm = TL.LABELS[E.sel] or E.sel
  local nk = math.min(1, (nameW - 8) / E.fonts.body:getWidth(nm))
  g.print(nm, cx0 + 8, y + (rowH - E.fonts.body:getHeight() * nk) / 2, 0, nk, nk)
  local x = cx0 + nameW
  local unit = (cw - nameW - 8) / 7.6
  local function small(id, label, fill) E.rects[id] = { x = x + 2, y = y + 3, w = unit - 4, h = rowH - 6 }; chromeBtn(E.rects[id], label, fill or PAL.btn); x = x + unit end
  local function txt(label) g.setFont(E.fonts.body); col(PAL.white); local k = math.min(1, (unit * 1.2 - 4) / E.fonts.body:getWidth(label)); g.print(label, x + 2, y + (rowH - E.fonts.body:getHeight() * k) / 2, 0, k, k); x = x + unit * 1.2 end
  small("sizeDown", "-")
  txt((cw < 560 and "%d%%" or "size %d%%"):format(math.floor((c.scale or 1) * 100 + 0.5)))
  small("sizeUp", "+")
  small("alphaDown", "-")
  txt((cw < 560 and "%d%%" or "opacity %d%%"):format(math.floor((c.alpha or TL.ALPHA_DEFAULT) * 100 + 0.5)))
  small("alphaUp", "+")
  E.rects.hide = { x = x + 2, y = y + 3, w = unit * 1.2 - 4, h = rowH - 6 }
  chromeBtn(E.rects.hide, c.hidden and "Show" or "Hide", c.hidden and PAL.green or PAL.red)
  y = y + rowH + 2
  g.setFont(E.fonts.body)
  col(PAL.label, 0.9)
  local hint = p.enabled ~= false
    and "Drag a control to move it; tap one to choose it. Size | opacity | hide apply to the chosen control. Portrait and landscape are saved separately."
    or "The touch controls are off in this game. Turn them on to use and edit them."
  g.printf(hint, cx0, y, cw, "left")
  E.chromeBottom = y + E.fonts.body:getHeight() * 3

  -- the controls (dimmed when the profile's controls are off; hidden ones faint)
  local base = p.enabled ~= false and 1 or 0.45
  for _, cc in ipairs(L.list) do
    E.art:drawControl(cc, false, base * (cc.hidden and 0.4 or 1))
    if cc.hidden then
      g.setFont(E.fonts.body); col(PAL.red, 0.9)
      g.printf("HIDDEN", cc.cx - 50, cc.cy - E.fonts.body:getHeight() / 2, 100, "center")
    end
  end
  local sc = L[E.sel]
  if sc then
    g.setLineWidth(3)
    col(E.drag and PAL.green or PAL.gold, 0.9)
    g.rectangle("line", sc.cx - sc.w / 2 - 6, sc.cy - sc.h / 2 - 6, sc.w + 12, sc.h + 12, 10, 10)
    g.setLineWidth(1)
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- input -----------------------------------------------------------------------------------------
local function hitControl(x, y)
  local L = layout()
  local best, bd
  for _, c in ipairs(L.list) do
    local rx, ry = math.max(c.w, 30) * 0.55, math.max(c.h, 30) * 0.55
    local dx, dy = (x - c.cx) / rx, (y - c.cy) / ry
    local d = dx * dx + dy * dy
    if d <= 1 and (not bd or d < bd) then best, bd = c, d end
  end
  return best
end

local function chrome(x, y)
  local r = E.rects
  if inside(r.done, x, y) then close(); return true end
  if inside(r.all, x, y) then persist(); local cb = E.onSwitch; E.unload(); if cb then cb() end; return true end
  if inside(r.game, x, y) then E.profileName = E.profileName == "colosseum" and "plus" or "colosseum"; return true end
  if inside(r.reset, x, y) then
    local _, _, _, sw, sh = layout()
    TL.resetOrientation(editable(), TL.orientationFor(sw, sh)); return true
  end
  if inside(r.toggle, x, y) then local p = editable(); p.enabled = not (p.enabled ~= false); return true end
  if inside(r.haptics, x, y) then
    local p = editable(); p.haptics = not p.haptics
    if p.haptics then pcall(function() love.system.vibrate(0.03) end) end
    return true
  end
  if inside(r.inherit, x, y) then
    local pp = E.doc.profiles.plus
    if pp.inherit then TL.detach(E.doc, "plus") else pp.inherit = true end
    E.dirty = true
    return true
  end
  local L, _, _, sw, sh = layout()
  local o = TL.orientationFor(sw, sh)
  if inside(r.sizeDown, x, y) then TL.nudgeScale(editable(), o, E.sel, -TL.SCALE_STEP); return true end
  if inside(r.sizeUp, x, y) then TL.nudgeScale(editable(), o, E.sel, TL.SCALE_STEP); return true end
  if inside(r.alphaDown, x, y) then TL.nudgeAlpha(editable(), o, E.sel, -TL.ALPHA_STEP); return true end
  if inside(r.alphaUp, x, y) then TL.nudgeAlpha(editable(), o, E.sel, TL.ALPHA_STEP); return true end
  if inside(r.hide, x, y) then TL.toggleHidden(editable(), o, E.sel); return true end
  return false
end

local function begin(id, x, y)
  if chrome(x, y) then return end
  local c = hitControl(x, y)
  if not c then return end
  E.sel = c.name
  E.drag = { id = id, name = c.name, offX = x - c.cx, offY = y - c.cy }
end

local function move(id, x, y)
  local d = E.drag
  if not d or (d.id ~= id) then return end
  local ox, oy, sw, sh = rect()
  local p = editable()
  TL.setCenter(p, TL.orientationFor(sw, sh), d.name, (x - d.offX - ox) / sw, (y - d.offY - oy) / sh)
end

local function finish(id) if E.drag and E.drag.id == id then E.drag = nil end end

function E.update() end
function E.mousepressed(x, y, b) if b == 1 then begin("mouse", x, y) end end
function E.mousemoved(x, y) if love.mouse.isDown(1) then move("mouse", x, y) end end
function E.mousereleased(_, _, b) if b == 1 then finish("mouse") end end
function E.touchpressed(id, x, y) begin(id, x, y) end
function E.touchmoved(id, x, y) move(id, x, y) end
function E.touchreleased(id) finish(id) end

function E.keypressed(key)
  local _, _, _, sw, sh = layout()
  local o = TL.orientationFor(sw, sh)
  if key == "escape" or key == "return" then return close() end
  if key == "r" then TL.resetOrientation(editable(), o)
  elseif key == "tab" then
    local list = TL.CONTROLS
    for i, n in ipairs(list) do if n == E.sel then E.sel = list[i % #list + 1]; break end end
  elseif key == "-" or key == "kp-" then TL.nudgeScale(editable(), o, E.sel, -TL.SCALE_STEP)
  elseif key == "=" or key == "+" or key == "kp+" then TL.nudgeScale(editable(), o, E.sel, TL.SCALE_STEP)
  elseif key == "[" then TL.nudgeAlpha(editable(), o, E.sel, -TL.ALPHA_STEP)
  elseif key == "]" then TL.nudgeAlpha(editable(), o, E.sel, TL.ALPHA_STEP)
  elseif key == "h" then TL.toggleHidden(editable(), o, E.sel)
  elseif key == "g" then E.profileName = E.profileName == "colosseum" and "plus" or "colosseum"
  end
end

return E
