-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- BUTTON MAPPING (front round 13, a user request): OPTIONS > CONTROLS >
-- BUTTON MAPPING. Drawn in the game's OPTIONS page style from the game's
-- own window art (the cache's menu textures, the same pieces front/Options2
-- draws): the title bar (sprite 611, window 0x7C), the row bars (sprites
-- 407 / 405 / 406: base, chosen, other - window 0x80's rows), the value
-- frame (sprite 0x192) and the help box (sprites 412 / 411 / 410, window
-- 0x7F) with the game's font. The rows are the PORT's (the game has no
-- button mapping): RECONSTRUCTED layout - five rows of the game's bars
-- (44 px instead of 53, every 48 px) with a scroll, the device chosen in the
-- title bar.
--
-- Rows: DEVICE (PAD / KEYBOARD / TOUCH), the 12 functions (front/Remap13),
-- DEFAULTS (this device's mapping back), DONE. Up / down choose; left /
-- right change (DEVICE: the device; a function: the next button, swapping
-- with the function that had it); A on a function waits for the new button
-- (pad: press it; keyboard: press the key; touch: tap the on-screen button;
-- 6 s or Escape cancels); L / R (shoulders, triggers, Q / E) change device;
-- B closes. Saved at once (colosseum_buttons.lua). A tap on a row chooses it,
-- a tap on its value changes it. Navigation itself goes through the mapping
-- (a swapped A / B swaps here too); a tap or the keyboard arrows always work.

local Remap = require("src.colosseum.front.Remap13")

local S = {}
S.__index = S
S.DEVICES = { "pad", "key", "touch" }
S.DEVICE_NAMES = { pad = "PAD", key = "KEYBOARD", touch = "TOUCH" }
S.ROW_Y, S.ROW_STEP, S.ROW_H, S.VISIBLE = 108, 48, 44, 5
S.VALUE = { x = 420, w = 196 }
S.CAPTURE_SECONDS = 6
S.SPR = { BAR = 407, HI = 405, DIM = 406, FRAME = 0x192, TITLE = 611, HELP_L = 412, HELP_M = 411, HELP_R = 410 }

function S.new(opts)
  opts = opts or {}
  local field = opts.field
  if not (type(field) == "table" and field.cache) then -- (F10 from a scene: the hub may have none) the game's field
    local ok, f = pcall(function() local h = require("src.colosseum.front.Input13").current.host; local g = h.game; return g and (g.screen or g.field) end)
    field = ok and type(f) == "table" and f.cache and f or nil
  end
  local self = setmetatable({ field = field, onClose = opts.onClose, device = 1, sel = 1, top = 1, t = 0, touches = {} }, S)
  self:rebuild()
  return self
end

function S:dev() return S.DEVICES[self.device] end

function S:rebuild()
  local rows = { { kind = "device", label = "DEVICE" } }
  for _, f in ipairs(Remap.FUNCS) do rows[#rows + 1] = { kind = "func", f = f, label = f.label } end
  rows[#rows + 1] = { kind = "defaults", label = "DEFAULTS" }
  rows[#rows + 1] = { kind = "done", label = "DONE" }
  self.rows = rows
end

-- the game's menu sounds (the field menu's sound set, as FieldMenuFlow plays them)
function S:sound(what)
  local f = self.field
  if not f then return end
  pcall(function()
    local MF = require("src.colosseum.field.FieldMenuFlow")
    local doc = MF.tables(f)
    local set = (doc and doc.soundSets and doc.soundSets[MF.SOUND_SET]) or MF.FALLBACK
    local id = set and set[what] or 0
    if id and id > 0 then require("src.colosseum.ColosseumAudio").play(id, f.cache) end
  end)
end

function S:value(r)
  local doc = Remap.doc()
  if r.kind == "device" then return S.DEVICE_NAMES[self:dev()] end
  if r.kind == "func" then return Remap.sourceName(self:dev(), doc[self:dev()][r.f.id]) end
  if r.kind == "defaults" then return Remap.isDefault(doc, self:dev()) and "(DEFAULT)" or "RESET " .. S.DEVICE_NAMES[self:dev()] end
  return ""
end

function S:help()
  if self.wait then
    local dev = self.wait.device
    local what = dev == "pad" and "Press the pad button" or (dev == "key" and "Press the key" or "Tap the on-screen button")
    return what .. " for " .. self.wait.f.label .. ".\n(" .. math.max(0, math.ceil(self.wait.left)) .. " s - Escape cancels)"
  end
  if self.note then return self.note end
  local r = self.rows[self.sel]
  if r.kind == "device" then return "Which controls to map: the pad, the keyboard or the touch buttons.\n< > or L / R change it." end
  if r.kind == "func" then return r.f.what .. "\nA: press a new one.  < >: step through them." end
  if r.kind == "defaults" then return "Put this device's buttons back as they were." end
  return "Leave (every change is saved at once)."
end

-- ---- actions ------------------------------------------------------------------------------------------
function S:close()
  self:stopWait()
  self.closed = true
  self:sound("cancel")
  if self.onClose then self.onClose() end
end

function S:move(d)
  local n = #self.rows
  self.sel = ((self.sel - 1 + d) % n) + 1
  if self.sel < self.top then self.top = self.sel end
  if self.sel > self.top + S.VISIBLE - 1 then self.top = self.sel - S.VISIBLE + 1 end
  self.note = nil
  self:sound("move")
end

function S:setDevice(d)
  self.device = ((self.device - 1 + d) % #S.DEVICES) + 1
  self.note = nil
  self:sound("move")
end

local function swapNote(other, dev)
  if not other then return nil end
  local f = Remap.BY_ID[other]
  return ("Swapped: %s now uses %s."):format(f and f.label or other, Remap.sourceName(dev, Remap.doc()[dev][other]))
end

function S:change(d)
  local r = self.rows[self.sel]
  if r.kind == "device" then return self:setDevice(d) end
  if r.kind == "func" then
    local ok, other, why = Remap.cycle(Remap.doc(), self:dev(), r.f.id, d)
    if ok then Remap.save(); self.note = swapNote(other, self:dev()); self:sound("move") else self.note = why end
  end
end

function S:decide()
  local r = self.rows[self.sel]
  if r.kind == "device" then return self:setDevice(1) end
  if r.kind == "func" then return self:startWait(r.f) end
  if r.kind == "defaults" then
    Remap.resetDevice(Remap.doc(), self:dev())
    Remap.save()
    self.note = S.DEVICE_NAMES[self:dev()] .. " buttons are back to the defaults."
    self:sound("decide")
    return
  end
  if r.kind == "done" then self:sound("decide"); self.closed = true; if self.onClose then self.onClose() end end
end

-- waiting for the new button: Input13.capture sees the raw press first
function S:startWait(f)
  local I = require("src.colosseum.front.Input13")
  self.wait = { f = f, device = self:dev(), left = S.CAPTURE_SECONDS }
  self.note = nil
  self:sound("decide")
  local me = self
  I.capture = function(kind, name) return me:captured(kind, name) end
end
function S:stopWait()
  self.wait = nil
  local ok, I = pcall(require, "src.colosseum.front.Input13")
  if ok and I.capture then I.capture = nil end
end

function S:captured(kind, name)
  local w = self.wait
  if not w then return false end
  if kind == "key" and name == "escape" then self:stopWait(); self.note = "Cancelled."; self:sound("cancel"); return true end
  if kind ~= w.device then return true end -- another device: ignored while waiting
  local src = name
  if kind == "pad" and not Remap.PAD_NAMES[src] then return true end -- the D-pad / a stick push: not mappable
  local ok, other, why = Remap.bind(Remap.doc(), kind, w.f.id, src)
  self:stopWait()
  if ok then
    Remap.save()
    self.note = swapNote(other, kind) or (w.f.label .. " is now " .. Remap.sourceName(kind, src) .. ".")
    self:sound("decide")
  else
    self.note = why
    self:sound("cancel")
  end
  return true
end

-- ---- input (through the OPTIONS hub) -----------------------------------------------------------------
function S:update(dt)
  self.t = self.t + (dt or 0)
  if self.wait then
    self.wait.left = self.wait.left - (dt or 0)
    if self.wait.left <= 0 then self:stopWait(); self.note = "Nothing pressed: unchanged." end
  end
end

function S:keypressed(key)
  if self.wait then return end
  if key == "escape" or key == "backspace" or key == "x" then return self:close() end
  if key == "up" or key == "w" then return self:move(-1) end
  if key == "down" or key == "s" then return self:move(1) end
  if key == "left" or key == "a" then return self:change(-1) end
  if key == "right" or key == "d" then return self:change(1) end
  if key == "q" or key == "pageup" then return self:setDevice(-1) end
  if key == "e" or key == "pagedown" or key == "tab" then return self:setDevice(1) end
  if key == "return" or key == "space" or key == "z" or key == "kpenter" then return self:decide() end
end

function S:gamepadpressed(b)
  if self.wait then return end
  if b == "b" or b == "back" then return self:close() end
  if b == "start" then return self:close() end
  if b == "dpup" then return self:move(-1) end
  if b == "dpdown" then return self:move(1) end
  if b == "dpleft" then return self:change(-1) end
  if b == "dpright" then return self:change(1) end
  if b == "leftshoulder" or b == "triggerleft" then return self:setDevice(-1) end
  if b == "rightshoulder" or b == "triggerright" then return self:setDevice(1) end
  if b == "a" then return self:decide() end
end

function S:wheelmoved(_, y)
  self:move(y > 0 and -1 or 1)
end

-- the screen rects of the visible rows (game units -> screen through the ui)
function S:rowRect(k) -- k = 0.. visible slot
  return { x = 0, y = S.ROW_Y + k * S.ROW_STEP, w = 640, h = S.ROW_H }
end

function S:toScreen(r)
  if self.ui and self.ui.toScreen then return self.ui:toScreen(r) end
  local s, ox, oy = self.fs or 1, self.fox or 0, self.foy or 0
  return { x = ox + r.x * s, y = oy + r.y * s, w = r.w * s, h = r.h * s }
end

local function inR(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

function S:touchpressed(id, x, y) self.touches[id] = { x0 = x, y0 = y, y = y, moved = false } end
function S:touchmoved(id, x, y)
  local t = self.touches[id]
  if not t then return end
  local step = self:toScreen({ x = 0, y = 0, w = 1, h = S.ROW_STEP }).h
  if math.abs(y - t.y) > step * 0.8 then
    t.moved = true
    local d = y > t.y and -1 or 1
    self.top = math.max(1, math.min(#self.rows - S.VISIBLE + 1, self.top + d))
    t.y = y
  end
end
function S:touchreleased(id, x, y)
  local t = self.touches[id]
  self.touches[id] = nil
  if not t or t.moved then return end
  if self.wait then self:stopWait(); self.note = "Cancelled."; return end
  for i, tab in ipairs(self.tabRects or {}) do
    if inR(self:toScreen(tab), x, y) then self.device = i; self.note = nil; self:sound("move"); return end
  end
  for k = 0, S.VISIBLE - 1 do
    local i = self.top + k
    local r = self.rows[i]
    if r then
      local q = self:toScreen(self:rowRect(k))
      if inR(q, x, y) then
        self.sel = i
        local vx = self:toScreen({ x = S.VALUE.x, y = 0, w = S.VALUE.w, h = 1 })
        if r.kind == "func" or r.kind == "device" then
          if x >= vx.x then return self:change(x < vx.x + vx.w / 2 and -1 or 1) end
          if r.kind == "func" then return self:startWait(r.f) end
          return
        end
        return self:decide()
      end
    end
  end
  -- the help box closes
  local hb = self:toScreen({ x = 0, y = 349, w = 640, h = 131 })
  if inR(hb, x, y) and not self.note then return end
end

-- ---- drawing (the game's window art; a plain fallback without a field) ---------------------------------
function S:spr(id, x, y, w, h, a)
  local W, ui = self.W, self.ui
  if not (W and ui) then return false end
  local tex, sp = W:sprite(id)
  if not (tex and sp) then return false end
  love.graphics.setColor(1, 1, 1, a or 1)
  return ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, y, w or sp.w, h or sp.h)
end

function S:txt(s, x, y, opts)
  opts = opts or {}
  if self.ui and self.ui:font(1) then return self.ui:text(1, s, x, y, opts) end
  local f = self.pf
  love.graphics.setFont(f)
  love.graphics.setColor(opts.color or { 1, 1, 1, 1 })
  if opts.align == "center" and opts.w then love.graphics.printf(s, x, y, opts.w, "center") else love.graphics.print(s, x, y) end
  return f:getWidth(s)
end
function S:lh() return (self.ui and self.ui:font(1)) and self.ui:lineHeight(1) or self.pf:getHeight() end

function S:draw()
  local g = love.graphics
  local w, h = g.getDimensions()
  g.push("all")
  g.origin()
  g.setShader()
  g.setCanvas()
  g.setColor(0, 0, 0, 0.95) -- (the hub under it: its rows must not read through the translucent bars)
  g.rectangle("fill", 0, 0, w, h)
  if self.field and not self.ui then
    pcall(function()
      self.ui = require("src.colosseum.field.GameUi").get(self.field)
      self.W = require("src.colosseum.field.GameWindows").get(self.field)
    end)
  end
  local vh = h
  if h > w then vh = math.max(w * 0.75, math.floor(h * 0.5)) end -- portrait: the screen in the top half (the touch controls sit in the bottom one)
  local L = { view = { x = 0, y = 0, w = w, h = vh } }
  local s = math.min(w / 640, vh / 480)
  self.fs, self.fox, self.foy = s, (w - 640 * s) / 2, (vh - 480 * s) / 2
  if not self.pf then self.pf = g.newFont(18) end
  if self.ui then self.ui:begin(L) else g.translate(self.fox, self.foy); g.scale(s, s) end
  local art = self.ui and self.W and true or false
  local lh = self:lh()
  -- the title bar + the devices
  if not self:spr(S.SPR.TITLE, 0, 40, 640, 56) then g.setColor(0.12, 0.2, 0.45, 1); g.rectangle("fill", 0, 40, 640, 56) end
  self:txt("BUTTON MAPPING", 59, 52, { color = { 1, 1, 1, 1 }, shadow = { 0.05, 0.05, 0.3, 1 } })
  self.tabRects = {}
  local tx = 640 - 24
  for i = #S.DEVICES, 1, -1 do
    local name = S.DEVICE_NAMES[S.DEVICES[i]]
    local tw = (self.ui and self.ui:font(1)) and self.ui:textWidth(1, name) or self.pf:getWidth(name)
    tx = tx - tw - 20
    local on = i == self.device
    local r = { x = tx - 8, y = 48, w = tw + 16, h = 40 }
    self.tabRects[i] = r
    if on then
      if not self:spr(S.SPR.FRAME, r.x, r.y + 2, r.w, r.h - 4) then g.setColor(1, 1, 1, 0.3); g.rectangle("line", r.x, r.y, r.w, r.h) end
    end
    self:txt(name, tx, 52 + (40 - lh) / 2 - 2, { color = on and { 1, 1, 1, 1 } or { 0.65, 0.7, 0.85, 1 } })
  end
  -- the rows
  for k = 0, S.VISIBLE - 1 do
    local i = self.top + k
    local r = self.rows[i]
    if r then
      local q = self:rowRect(k)
      local on = i == self.sel
      if not self:spr(S.SPR.BAR, 0, q.y, 627, q.h, 128 / 255) then g.setColor(0.15, 0.2, 0.4, 0.6); g.rectangle("fill", 0, q.y, 627, q.h) end
      if on then
        local p = 0.85 + 0.15 * math.sin(self.t * 2 * math.pi)
        if not self:spr(S.SPR.HI, -3, q.y - 1, 643, q.h + 2, (212 / 255) * p) then g.setColor(0.35, 0.55, 1, 0.5 * p); g.rectangle("fill", 0, q.y, 627, q.h) end
      else
        self:spr(S.SPR.DIM, -3, q.y, 627, q.h, 66 / 255)
      end
      self:txt(r.label, 44, q.y + (q.h - lh) / 2, { color = { 1, 1, 1, 1 }, shadow = { 0.1, 0.1, 0.35, 1 } })
      local v = self:value(r)
      if self.wait and r.kind == "func" and self.wait.f == r.f then v = "PRESS ..." end
      if v ~= "" then
        local vr = { x = S.VALUE.x, y = q.y + 3, w = S.VALUE.w, h = q.h - 6 }
        if not self:spr(S.SPR.FRAME, vr.x, vr.y, vr.w, vr.h) then g.setColor(1, 1, 1, 0.25); g.rectangle("line", vr.x, vr.y, vr.w, vr.h) end
        self:txt(v, vr.x, vr.y + (vr.h - lh) / 2, { color = { 1, 1, 1, 1 }, align = "center", w = vr.w })
        if on and (r.kind == "func" or r.kind == "device") then
          self:txt("<", vr.x - 22, vr.y + (vr.h - lh) / 2, { color = { 1, 0.9, 0.4, 1 } })
          self:txt(">", vr.x + vr.w + 6, vr.y + (vr.h - lh) / 2, { color = { 1, 0.9, 0.4, 1 } })
        end
      end
    end
  end
  -- scroll marks
  g.setColor(1, 1, 1, 0.8)
  if self.top > 1 then g.polygon("fill", 620, S.ROW_Y - 6, 628, S.ROW_Y - 6, 624, S.ROW_Y - 13) end
  local bottom = S.ROW_Y + S.VISIBLE * S.ROW_STEP - 4
  if self.top + S.VISIBLE - 1 < #self.rows then g.polygon("fill", 620, bottom, 628, bottom, 624, bottom + 7) end
  -- the help box
  if not (self:spr(S.SPR.HELP_L, 35, 349) and self:spr(S.SPR.HELP_M, 98, 349, 463, 119) and self:spr(S.SPR.HELP_R, 561, 349)) then
    g.setColor(0.1, 0.15, 0.35, 0.95); g.rectangle("fill", 35, 349, 581, 119, 12, 12)
  end
  local y = 375
  for part in (self:help() .. "\n"):gmatch("([^\n]*)\n") do
    local lines = (self.ui and self.ui:font(1)) and self.ui:wrap(1, part, 470) or select(2, self.pf:getWrap(part, 470))
    for _, ln in ipairs(lines) do
      if y < 468 - lh then self:txt(ln, 95, y, { color = self.note and not self.wait and { 1, 0.92, 0.5, 1 } or { 1, 1, 1, 1 } }) end
      y = y + 32
    end
  end
  if self.ui then self.ui:finish() end
  g.pop()
  self.art = art
end

return S
