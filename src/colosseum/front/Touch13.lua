-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GAMECUBE-STYLE TOUCH CONTROLS FOR COLOSSEUM / COLOSSEUM+ (front round 13,
-- a user request): the big green A, the small red B, the two grey kidney
-- buttons X (right of A) and Y (above A), the purple Z, START, the L / R
-- triggers, the grey CONTROL STICK in its octagonal gate and the small
-- + CONTROL PAD. ALL ART IS DRAWN HERE IN CODE (shapes + the font): no
-- Nintendo artwork, no disc data.
--
-- What a control does goes through the button mapping (front/Remap13: touch
-- button -> function); the press reaches the game as a press of the touch
-- pad's button (a virtual gamepad that front/Input13 also lists among
-- love.joystick.getJoysticks while the overlay is up), so every screen that
-- reads a pad - field, battle, menus, the bike (RoadPatch.readRide polls the
-- triggers / A / X / left stick) - serves touch too. The stick is that pad's
-- left stick (the field walks / runs by its tilt; menus get D-pad presses
-- from PadInput41); L / R are its trigger axes (coordinator 2026-12-18: both
-- triggers zoom, L out / R in).
--
-- Multitouch: each finger owns one control until it lifts (the pad and the
-- stick follow it). Where it sits / its size / opacity / hidden come from
-- front/TouchLayout13 (edited in the launcher's Touch Controls screen).
-- Haptics: love.system.vibrate when the profile's HAPTICS is on (the
-- launcher has no haptics of its own; off by default).

local TL = require("src.colosseum.front.TouchLayout13")

local T = {}
T.stats = { presses = 0, draws = 0 }
T.SLOP = 1.2      -- buttons answer a little past their drawn edge
T.DEAD = 0.18     -- the + pad's dead centre (fraction of its width)
T.STICK_DEAD = 0.12

local COL = {
  a = { 0.16, 0.68, 0.42 }, aRim = { 0.06, 0.38, 0.22 },
  b = { 0.86, 0.20, 0.22 }, bRim = { 0.52, 0.08, 0.10 },
  grey = { 0.80, 0.80, 0.84 }, greyRim = { 0.42, 0.42, 0.48 },
  z = { 0.50, 0.36, 0.82 }, zRim = { 0.27, 0.17, 0.50 },
  dark = { 0.16, 0.16, 0.20 }, white = { 1, 1, 1 },
}

-- ---- state -------------------------------------------------------------------------------------
function T.new(emit)
  return setmetatable({ emit = emit, touches = {}, held = {}, stickTouch = nil, dpadTouch = nil, fonts = {} }, { __index = T })
end

function T.wants()
  local env = os.getenv("POKEPORT_TOUCH") or os.getenv("COLO_TOUCH")
  if env == "1" then return true end
  if env == "0" then return false end
  local ok, osName = pcall(function() return love.system.getOS() end)
  return ok and (osName == "Android" or osName == "iOS")
end

function T:rect()
  local ok, ox, oy, sw, sh = pcall(function() return require("src.core.SafeArea").rect() end)
  if ok and sw and sw > 0 then return ox, oy, sw, sh end
  local w, h = love.graphics.getDimensions()
  return 0, 0, w, h
end

function T:profileName() return (self.emit and self.emit.plus and self.emit.plus()) and "plus" or "colosseum" end
function T:profile()
  local doc = TL.doc()
  return (TL.profile(doc, self:profileName()))
end

function T:layout()
  local ox, oy, sw, sh = self:rect()
  return TL.layout(self:profile(), ox, oy, sw, sh)
end

-- ---- hit tests ---------------------------------------------------------------------------------
local function inEllipse(c, x, y, slop)
  local rx, ry = c.w * 0.5 * slop, c.h * 0.5 * slop
  local dx, dy = (x - c.cx) / rx, (y - c.cy) / ry
  return dx * dx + dy * dy <= 1, dx * dx + dy * dy
end
T.BUTTONS = { a = true, b = true, x = true, y = true, z = true, start = true, l = true, r = true }

-- the control under (x, y), or nil (the nearest of several, buttons before the pad / stick)
function T.hit(L, x, y)
  local best, bd
  for _, c in ipairs(L.list) do
    if not c.hidden then
      local ok, d
      if T.BUTTONS[c.name] then ok, d = inEllipse(c, x, y, c.name == "start" and 1.45 or T.SLOP)
      elseif c.name == "dpad" then
        d = math.max(math.abs(x - c.cx), math.abs(y - c.cy)) / (c.w * 0.6)
        ok = d <= 1; d = d * d + 0.5
      else
        d = math.sqrt((x - c.cx) ^ 2 + (y - c.cy) ^ 2) / (c.w * 0.6)
        ok = d <= 1; d = d * d + 0.8
      end
      if ok and (not bd or d < bd) then best, bd = c, d end
    end
  end
  return best
end

local function dpadDir(c, x, y)
  local dx, dy = x - c.cx, y - c.cy
  local dead = c.w * T.DEAD
  if math.abs(dx) < dead and math.abs(dy) < dead then return nil end
  if math.abs(dx) >= math.abs(dy) then return dx > 0 and "dpright" or "dpleft" end
  return dy > 0 and "dpdown" or "dpup"
end

-- ---- input -------------------------------------------------------------------------------------
function T:haptic()
  local prof = self:profile()
  if prof and prof.haptics then pcall(function() love.system.vibrate(0.012) end) end
end

local function fnOf(name)
  local R = require("src.colosseum.front.Remap13")
  R.load()
  return R.t and R.t.touchFn[name] or nil
end

-- returns true when the press landed on a control (the game never sees it)
function T:touchpressed(id, x, y)
  if self.touches[id] then self:touchreleased(id, x, y) end
  local L = self:layout()
  local c = T.hit(L, x, y)
  if not c then return false end
  T.stats.presses = T.stats.presses + 1
  do local I = package.loaded["src.colosseum.front.Input13"] -- the mapping screen waiting for "tap the new button"
    if I and I.capture and T.BUTTONS[c.name] and I.capture("touch", c.name) then self.touches[id] = { control = "capture" }; return true end end
  if T.BUTTONS[c.name] then
    local fn = fnOf(c.name)
    self.touches[id] = { control = c.name, fn = fn }
    self.held[c.name] = (self.held[c.name] or 0) + 1
    if fn then self.emit.down(fn) end
    self:haptic()
  elseif c.name == "dpad" then
    if self.dpadTouch then return true end
    self.dpadTouch = id
    local t = { control = "dpad" }
    self.touches[id] = t
    self:setDir(t, dpadDir(c, x, y))
  else -- the stick
    if self.stickTouch then return true end
    self.stickTouch = id
    self.touches[id] = { control = "stick" }
    self:moveStick(c, x, y)
    self:haptic()
  end
  if self.onPress then pcall(self.onPress, c.name, id) end
  return true
end

function T:setDir(t, dir)
  if t.dir == dir then return end
  if t.dir then self.emit.up(t.dir) end
  t.dir = dir
  if dir then self.emit.down(dir); self:haptic() end
end

function T:moveStick(c, x, y)
  local r = c.w * 0.5
  local dx, dy = (x - c.cx) / r, (y - c.cy) / r
  local m = math.sqrt(dx * dx + dy * dy)
  if m > 1 then dx, dy, m = dx / m, dy / m, 1 end
  if m < T.STICK_DEAD then dx, dy = 0, 0 end
  self.stick = { dx = dx, dy = dy }
  self.emit.axis("leftx", dx)
  self.emit.axis("lefty", dy)
end

function T:owns(id) return self.touches[id] ~= nil end

function T:touchmoved(id, x, y)
  local t = self.touches[id]
  if not t then return false end
  if t.control == "dpad" then
    local c = self:layout().dpad
    local inside = math.abs(x - c.cx) <= c.w * 0.75 and math.abs(y - c.cy) <= c.w * 0.75
    self:setDir(t, inside and dpadDir(c, x, y) or nil)
  elseif t.control == "stick" then
    self:moveStick(self:layout().stick, x, y)
  end
  return true
end

function T:touchreleased(id)
  local t = self.touches[id]
  if not t then return false end
  self.touches[id] = nil
  if t.control == "dpad" then self:setDir(t, nil); self.dpadTouch = nil
  elseif t.control == "stick" then
    self.stickTouch = nil
    self.stick = nil
    self.emit.axis("leftx", 0)
    self.emit.axis("lefty", 0)
  else
    local n = (self.held[t.control] or 1) - 1
    self.held[t.control] = n > 0 and n or nil
    if t.fn then self.emit.up(t.fn) end
  end
  return true
end

-- every finger let go (focus lost, the overlay hidden by a pad / key)
function T:reset()
  local ids = {}
  for id in pairs(self.touches) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do self:touchreleased(id) end
end

-- LÖVE has no touchcancelled: a finger the OS took never releases
function T:poll()
  if not (love.touch and love.touch.getTouches) then return end
  local ok, ids = pcall(love.touch.getTouches)
  if not ok or type(ids) ~= "table" then return end
  local live = {}
  for _, id in ipairs(ids) do live[id] = true end
  local gone = {}
  for id in pairs(self.touches) do if id ~= "mouse" and not live[id] then gone[#gone + 1] = id end end
  for _, id in ipairs(gone) do self:touchreleased(id) end
end

-- ---- art (code-drawn) --------------------------------------------------------------------------
function T:font(px)
  px = math.max(8, math.floor(px + 0.5))
  local f = self.fonts[px]
  if not f then f = love.graphics.newFont(px); self.fonts[px] = f end
  return f
end

local function setC(c, a, k) k = k or 1; love.graphics.setColor(math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), a) end

-- a filled concave outline (triangulated: no overlapping layers, so the opacity is even)
local function fillPoly(pts)
  local ok, tris = pcall(love.math.triangulate, pts)
  if ok and tris then for _, t in ipairs(tris) do love.graphics.polygon("fill", t) end
  else pcall(love.graphics.polygon, "fill", pts) end
end

-- a thick arc with round ends (the kidney buttons): centre (ax, ay), radius r, angles a0..a1, thickness th
local function kidney(ax, ay, r, a0, a1, th)
  local pts = {}
  local n = 14
  local ro, ri = r + th / 2, r - th / 2
  for i = 0, n do local a = a0 + (a1 - a0) * i / n; pts[#pts + 1] = ax + math.cos(a) * ro; pts[#pts + 1] = ay + math.sin(a) * ro end
  local ex, ey = ax + math.cos(a1) * r, ay + math.sin(a1) * r
  for i = 1, 7 do local a = a1 + math.pi * i / 8; pts[#pts + 1] = ex + math.cos(a) * th / 2; pts[#pts + 1] = ey + math.sin(a) * th / 2 end
  for i = n, 0, -1 do local a = a0 + (a1 - a0) * i / n; pts[#pts + 1] = ax + math.cos(a) * ri; pts[#pts + 1] = ay + math.sin(a) * ri end
  local sx, sy = ax + math.cos(a0) * r, ay + math.sin(a0) * r
  for i = 1, 7 do local a = a0 + math.pi + math.pi * i / 8; pts[#pts + 1] = sx + math.cos(a) * th / 2; pts[#pts + 1] = sy + math.sin(a) * th / 2 end
  return pts
end

local function letter(self, s, cx, cy, px, a)
  local f = self:font(px)
  love.graphics.setFont(f)
  love.graphics.setColor(0, 0, 0, 0.35 * a)
  love.graphics.print(s, math.floor(cx - f:getWidth(s) / 2 + 1), math.floor(cy - f:getHeight() / 2 + 1))
  love.graphics.setColor(1, 1, 1, 0.95 * a)
  love.graphics.print(s, math.floor(cx - f:getWidth(s) / 2), math.floor(cy - f:getHeight() / 2))
end

local function roundButton(self, c, face, rim, txt, a, pressed)
  local g = love.graphics
  local r = math.min(c.w, c.h) * 0.5 * (pressed and 0.94 or 1)
  setC(rim, a)
  g.circle("fill", c.cx, c.cy, r)
  setC(face, a, pressed and 1.25 or 1)
  g.circle("fill", c.cx, c.cy - r * 0.04, r * 0.86)
  g.setColor(1, 1, 1, 0.22 * a)
  g.arc("fill", c.cx, c.cy - r * 0.04, r * 0.80, math.pi * 1.08, math.pi * 1.92)
  if txt then letter(self, txt, c.cx, c.cy, r * 0.95, a) end
end

function T:drawControl(c, pressed, alphaMul, label)
  local g = love.graphics
  local a = (c.alpha or TL.ALPHA_DEFAULT) * (alphaMul or 1)
  local name = c.name
  if name == "a" then roundButton(self, c, COL.a, COL.aRim, label or "A", a, pressed)
  elseif name == "b" then roundButton(self, c, COL.b, COL.bRim, label or "B", a, pressed)
  elseif name == "start" then
    roundButton(self, c, COL.grey, COL.greyRim, nil, a, pressed)
    local f = self:font(math.max(9, c.w * 0.26))
    g.setFont(f)
    g.setColor(1, 1, 1, 0.9 * a)
    local s = label or "START"
    local lx, ly = c.cx - f:getWidth(s) / 2, c.cy + c.h * 0.5 + 2
    if ly + f:getHeight() > g.getHeight() then lx, ly = c.cx + c.w * 0.5 + 4, c.cy - f:getHeight() / 2 end -- at the screen's bottom: the label beside it
    g.print(s, math.floor(lx), math.floor(ly))
  elseif name == "x" or name == "y" then
    -- the kidney: an arc band around where A would be (X on A's right, Y above it)
    local th = (name == "x") and c.w * 0.92 or c.h * 0.92
    local len = (name == "x") and c.h or c.w
    local r = len * 0.72
    local ax, ay, a0, a1
    if name == "x" then ax, ay = c.cx - r, c.cy; a0, a1 = -0.5 * (len - th) / r, 0.5 * (len - th) / r
    else ax, ay = c.cx, c.cy + r; a0, a1 = -math.pi / 2 - 0.5 * (len - th) / r, -math.pi / 2 + 0.5 * (len - th) / r end
    local k = pressed and 0.94 or 1
    setC(COL.greyRim, a)
    fillPoly(kidney(ax, ay, r, a0, a1, th * k))
    setC(COL.grey, a, pressed and 1.15 or 1)
    fillPoly(kidney(ax, ay, r, a0 + 0.02, a1 - 0.02, th * k * 0.78))
    letter(self, label or name:upper(), c.cx, c.cy, th * 0.62, a)
  elseif name == "z" then
    local k = pressed and 0.94 or 1
    local w, h = c.w * k, c.h * k
    setC(COL.zRim, a)
    g.rectangle("fill", c.cx - w / 2, c.cy - h / 2, w, h, h / 2, h / 2)
    setC(COL.z, a, pressed and 1.25 or 1)
    g.rectangle("fill", c.cx - w / 2 + 2, c.cy - h / 2 + 2, w - 4, h - 4, h / 2 - 2, h / 2 - 2)
    letter(self, label or "Z", c.cx, c.cy, h * 0.75, a)
  elseif name == "l" or name == "r" then
    -- a trigger: a wide grey key, the far top corner rounded (as the pad's shoulders)
    local k = pressed and 0.94 or 1
    local w, h = c.w * k, c.h * k
    local x0, y0 = c.cx - w / 2, c.cy - h / 2
    setC(COL.greyRim, a)
    g.rectangle("fill", x0, y0, w, h, h * 0.45, h * 0.45)
    setC(COL.grey, a, pressed and 1.15 or 0.95)
    g.rectangle("fill", x0 + 3, y0 + 3, w - 6, h - 6, h * 0.38, h * 0.38)
    g.setColor(1, 1, 1, 0.25 * a)
    g.rectangle("fill", x0 + 6, y0 + 5, w - 12, (h - 10) * 0.35, h * 0.2, h * 0.2)
    letter(self, label or name:upper(), c.cx, c.cy, h * 0.62, a)
  elseif name == "dpad" then
    local s = c.w * 0.5
    local t = c.w * 0.17
    local pts = { -t, -s, t, -s, t, -t, s, -t, s, t, t, t, t, s, -t, s, -t, t, -s, t, -s, -t, -t, -t }
    local P = {}
    for i = 1, #pts, 2 do P[#P + 1] = c.cx + pts[i]; P[#P + 1] = c.cy + pts[i + 1] end
    setC(COL.greyRim, a)
    fillPoly(P)
    local Q = {}
    for i = 1, #pts, 2 do Q[#Q + 1] = c.cx + pts[i] * 0.84; Q[#Q + 1] = c.cy + pts[i + 1] * 0.84 end
    setC(COL.grey, a)
    fillPoly(Q)
    local dir = self.dpadTouch and self.touches[self.dpadTouch] and self.touches[self.dpadTouch].dir
    if dir then
      local d = { dpup = { 0, -1 }, dpdown = { 0, 1 }, dpleft = { -1, 0 }, dpright = { 1, 0 } }
      local v = d[dir]
      g.setColor(1, 1, 1, 0.45 * a)
      g.circle("fill", c.cx + v[1] * s * 0.6, c.cy + v[2] * s * 0.6, t * 0.8)
    end
  elseif name == "stick" then
    local r = c.w * 0.5
    -- the octagonal gate
    local P = {}
    for i = 0, 7 do local an = math.pi / 8 + i * math.pi / 4; P[#P + 1] = c.cx + math.cos(an) * r; P[#P + 1] = c.cy + math.sin(an) * r end
    setC(COL.dark, a * 0.75)
    g.polygon("fill", P)
    setC(COL.greyRim, a)
    g.setLineWidth(math.max(2, r * 0.06))
    g.polygon("line", P)
    g.setLineWidth(1)
    -- the knob (grey, ridged)
    local dx, dy = 0, 0
    if self.stick then dx, dy = self.stick.dx, self.stick.dy end
    local kx, ky = c.cx + dx * r * 0.55, c.cy + dy * r * 0.55
    local kr = r * 0.46
    setC(COL.greyRim, a)
    g.circle("fill", kx, ky, kr)
    setC(COL.grey, a, self.stick and 1.12 or 1)
    g.circle("fill", kx, ky, kr * 0.84)
    setC(COL.greyRim, a * 0.8)
    for i = 0, 7 do
      local an = i * math.pi / 4
      g.circle("fill", kx + math.cos(an) * kr * 0.55, ky + math.sin(an) * kr * 0.55, kr * 0.08)
    end
  end
end

-- the overlay (screen space, on top of everything)
function T:draw(alphaMul)
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setShader()
  g.setCanvas()
  local L = self:layout()
  for _, c in ipairs(L.list) do
    if not c.hidden then
      local pressed = (self.held[c.name] ~= nil) or (c.name == "stick" and self.stick ~= nil)
      self:drawControl(c, pressed, alphaMul)
    end
  end
  g.pop()
  T.stats.draws = T.stats.draws + 1
end

return T
