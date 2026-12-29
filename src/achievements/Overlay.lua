-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the popup and the in-game list, drawn over every game at the
-- window's own size (ach1).
--
--   Overlay.install()   once, from main.lua's love.load: ticks the engine and
--                       draws over love.draw; input passes straight through
--                       unless the list is open
--   Overlay.openList(onClose)
--
-- The popup sits top centre inside the safe area, or lower / to a side when an
-- on-screen touch button is there. The list takes presses only; releases still
-- reach the game so no button can stick. The game underneath keeps running (a
-- link or an online world must not stop), so the caller opens it from a menu.

local A = require("src.achievements.Achievements")
local View = require("src.achievements.View")
local Icons = require("src.achievements.Icons")
local Strings = require("src.core.Strings")

local O = { SHOW = 4.2, IN = 0.28, OUT = 0.35 }

local queue, live = {}, nil
local list          -- the open list, or nil
local wall

local fonts = {}
local function font(px)
  px = math.max(9, math.floor(px + 0.5))
  if not fonts[px] then fonts[px] = love.graphics.newFont(px) end
  return fonts[px]
end
local function fontSet(s) return { title = font(16 * s), body = font(13 * s), small = font(11.5 * s), head = font(21 * s) } end

local function safe()
  local x, y, w, h = require("src.core.SafeArea").rect()
  if love.graphics.getCanvas() == nil then
    local gw, gh = love.graphics.getDimensions()
    w, h = math.min(w, gw - x), math.min(h, gh - y)
  end
  return x, y, w, h
end

-- readable on a phone and on a 4K desktop: by the short side, and by the
-- screen's density where the platform reports one
local function scale(w, h)
  local s = math.min(w, h) / 620
  local dpi = love.window and love.window.getDPIScale and love.window.getDPIScale() or 1
  local px = love.graphics.getDPIScale and love.graphics.getDPIScale() or 1
  if px > 0 and dpi > px then s = math.max(s, dpi / px * 0.95) end
  return math.max(0.95, math.min(3, s))
end

------------------------------------------------------------------ sound

local chime
local function play()
  if not (love.sound and love.audio) then return end
  if chime == nil then
    local ok, src = pcall(function()
      local rate = 44100
      local sd = love.sound.newSoundData(math.floor(rate * 0.9), rate, 16, 1)
      local notes = { { 0, 587.33 }, { 0.09, 880 }, { 0.18, 1174.66 }, { 0.30, 1479.98 } }
      for i = 0, sd:getSampleCount() - 1 do
        local t, v = i / rate, 0
        for _, n in ipairs(notes) do
          local d = t - n[1]
          if d >= 0 then
            local env = math.min(1, d * 200) * math.exp(-d * 6.5)
            v = v + (math.sin(2 * math.pi * n[2] * d) + 0.35 * math.sin(4 * math.pi * n[2] * d)) * env * 0.14
          end
        end
        sd:setSample(i, math.max(-1, math.min(1, v)))
      end
      return love.audio.newSource(sd, "static")
    end)
    chime = ok and src or false
  end
  if not chime then return end
  local vol = 1
  -- the running game's own SOUND EFFECTS level (a family's adapter.volume: 0..1)
  pcall(function()
    local S = A.session()
    local v = S and S.adapter.volume and S.adapter.volume(S.save())
    if type(v) == "number" then vol = math.max(0, math.min(1, v)) end
  end)
  chime:stop(); chime:setVolume(0.7 * vol); chime:play()
end

------------------------------------------------------------------ popup

local function pushToast(t)
  if A.quiet() then return end
  if #queue < 40 then queue[#queue + 1] = t end
end
A.listeners.toast = function(e, info) pushToast({ e = e, casual = info.casual }) end
A.listeners.many = function(n, info) pushToast({ many = n, casual = info.casual }) end

local function hits(ax, ay, aw, ah, b) return ax < b.x + b.w and b.x < ax + aw and ay < b.y + b.h and b.y < ay + ah end

-- the on-screen buttons' boxes, while they are showing
local function touchBoxes()
  if O.extraBoxes then local own = {}; pcall(O.extraBoxes, own); return own end -- ach3: a host with buttons of its own
  local TC = package.loaded["src.core.TouchControls"]
  if not (TC and TC.visible) then return {} end
  local ok, out = pcall(function()
    local r = {}
    if not TC:visible() then return r end
    for _, z in pairs(TC:layout()) do
      if type(z) == "table" and z.cx and z.cy then
        local zw = z.w or (z.r and z.r * 2) or 0
        local zh = z.h or (z.r and z.r * 2) or zw
        r[#r + 1] = { x = z.cx - zw / 2, y = z.cy - zh / 2, w = zw, h = zh }
      end
    end
    return r
  end)
  return ok and out or {}
end

function O.place(sx, sy, sw, sh, w, h, boxes, m)
  local spots = { { sx + (sw - w) / 2, sy + m }, { sx + m, sy + m }, { sx + sw - w - m, sy + m } }
  for i = 1, 8 do spots[#spots + 1] = { sx + (sw - w) / 2, sy + m + i * h * 0.5 } end
  for _, p in ipairs(spots) do
    local clear = p[2] + h <= sy + sh
    for _, b in ipairs(boxes) do if hits(p[1], p[2], w, h, b) then clear = false break end end
    if clear then return p[1], p[2] end
  end
  return spots[1][1], spots[1][2]
end

local function drawToast()
  if not live then return end
  local g = love.graphics
  local sx, sy, sw, sh = safe()
  local s = scale(sw, sh)
  local F, C = fontSet(s), View.DARK
  local t = live
  local head, title, sub, icon
  if t.many then
    head, title = Strings("Achievements"), Strings("%d earned from your save", t.many)
    sub, icon = Strings("See OPTIONS or the launcher for the list."), "trophy:gold"
  else
    head = Strings("Achievement unlocked")
    title, sub, icon = Strings(t.e.title), Strings(t.e.desc), t.e.icon
  end
  if t.casual then head = head .. "  -  " .. Strings("Casual") end
  local pad, ir = 12 * s, 24 * s
  local textW = math.max(F.small:getWidth(head) + (t.e and 60 * s or 0), F.title:getWidth(title), math.min(F.small:getWidth(sub), 480 * s))
  local w = math.min(sw - 16 * s, textW + ir * 2 + pad * 3 + 6 * s)
  local h = pad * 2 + F.small:getHeight() * 2 + F.title:getHeight() + 6 * s
  local x, y = O.place(sx, sy, sw, sh, w, h, touchBoxes(), 10 * s)
  local inK = math.min(1, t.age / O.IN); inK = 1 - (1 - inK) ^ 3
  local outK = math.max(0, (t.age - O.SHOW) / O.OUT)
  local a = inK * (1 - outK)
  y = y - (1 - inK) * h * 0.6
  g.setColor(0, 0, 0, 0.35 * a); g.rectangle("fill", x + 2 * s, y + 4 * s, w, h, 14 * s, 14 * s)
  g.setColor(0.08, 0.10, 0.16, 0.96 * a); g.rectangle("fill", x, y, w, h, 14 * s, 14 * s)
  g.setLineWidth(math.max(1, 1.5 * s)); g.setColor(C.gold[1], C.gold[2], C.gold[3], 0.8 * a)
  g.rectangle("line", x, y, w, h, 14 * s, 14 * s); g.setLineWidth(1)
  Icons.draw(icon, x + pad + ir, y + h / 2, ir, false, a)
  local tx, tw = x + pad * 2 + ir * 2, w - pad * 3 - ir * 2
  g.setFont(F.small); g.setColor(C.gold[1], C.gold[2], C.gold[3], a)
  g.print(View.fit(F.small, head, tw - (t.e and 50 * s or 0)), tx, y + pad)
  if t.e then
    local p = "+" .. t.e.points
    g.print(p, x + w - pad - F.small:getWidth(p), y + pad)
  end
  g.setFont(F.title); g.setColor(1, 1, 1, a); g.print(View.fit(F.title, title, tw), tx, y + pad + F.small:getHeight() + 2 * s)
  g.setFont(F.small); g.setColor(C.dim[1], C.dim[2], C.dim[3], a)
  g.print(View.fit(F.small, sub, tw), tx, y + pad + F.small:getHeight() + F.title:getHeight() + 5 * s)
  g.setColor(1, 1, 1, 1)
end

local function tickToast(dt)
  if A.quiet() then queue, live = {}, nil return end
  if live then
    live.age = live.age + dt
    if live.age > O.SHOW + O.OUT then live = nil end
  end
  if not live and #queue > 0 then live = table.remove(queue, 1); live.age = 0; play() end
  if live then
    local LI = package.loaded["src.core.LauncherIdle"]
    if LI and LI.request then LI.request(0.3) end
  end
end

------------------------------------------------------------------ the list

function O.openList(onClose)
  local S = A.session()
  local sum = S and A.summary(S.game, true)
  if not sum then return false end
  list = { sum = sum, rows = View.order(sum.rows), at = 1, scroll = 0, onClose = onClose, follow = true, age = 0 }
  return true
end

function O.isOpen() return list ~= nil end

function O.closeList()
  local l = list
  list = nil
  if l and l.onClose then pcall(l.onClose) end
end

local function drawList()
  local g = love.graphics
  local L = list
  local sx, sy, sw, sh = safe()
  local ww, wh = g.getDimensions()
  local s = scale(sw, sh)
  local F, C = fontSet(s), View.DARK
  g.setColor(0.04, 0.05, 0.09, 0.97); g.rectangle("fill", 0, 0, ww, wh)
  local m = 14 * s
  local w = math.min(sw - m * 2, 1100 * s)
  local x, y = sx + (sw - w) / 2, sy + m
  local bs = math.max(40 * s, F.head:getHeight() + 8 * s)
  L.back = { x = x + w - bs, y = y, w = bs, h = bs }
  g.setColor(1, 1, 1, 0.1); g.rectangle("fill", L.back.x, y, bs, bs, 9 * s, 9 * s)
  g.setColor(1, 1, 1, 0.9); g.setLineWidth(2.5 * s)
  local q = bs * 0.2
  g.line(L.back.x + bs / 2 - q, y + bs / 2 - q, L.back.x + bs / 2 + q, y + bs / 2 + q)
  g.line(L.back.x + bs / 2 + q, y + bs / 2 - q, L.back.x + bs / 2 - q, y + bs / 2 + q)
  g.setLineWidth(1)
  g.setFont(F.head); g.setColor(1, 1, 1, 1)
  g.print(View.fit(F.head, Strings("Achievements") .. "  -  " .. L.sum.name, w - bs - 12 * s), x, y + (bs - F.head:getHeight()) / 2)
  y = y + bs + 8 * s
  y = y + View.totals(L.sum, x, y, w, F, C, s) + 10 * s
  local top, viewH = y, sy + sh - m - y
  -- cards: one column on a phone upright, two where there is room
  local cols = w >= 760 * s and 2 or 1
  local gap = 9 * s
  local cw = (w - gap * (cols - 1)) / cols
  L.cols, L.view = cols, { x = x, y = top, w = w, h = viewH }
  local pos, cy = {}, 0
  for i = 1, #L.rows, cols do
    local rh = 0
    for c = 0, cols - 1 do
      local r = L.rows[i + c]
      if r then rh = math.max(rh, View.rowHeight(r, cw, F, s)); pos[i + c] = cy end
    end
    for c = 0, cols - 1 do if L.rows[i + c] then L.rows[i + c]._rh = rh end end
    cy = cy + rh + gap
  end
  L.max = math.max(0, cy - gap - viewH)
  if L.follow then
    L.follow = nil
    local p, rh = pos[L.at], L.rows[L.at]._rh
    if p < L.scroll then L.scroll = p elseif p + rh > L.scroll + viewH then L.scroll = p + rh - viewH end
  end
  L.scroll = math.max(0, math.min(L.max, L.scroll))
  g.setScissor(math.floor(x - 3 * s), math.floor(top), math.ceil(w + 6 * s), math.max(1, math.floor(viewH)))
  for i, r in ipairs(L.rows) do
    local ry = top + pos[i] - L.scroll
    if ry < top + viewH and ry + r._rh > top then
      View.row(r, x + ((i - 1) % cols) * (cw + gap), ry, cw, F, C, s, i == L.at and L.keys)
    end
  end
  g.setScissor()
  if L.max > 0 then
    local bh = math.max(24 * s, viewH * viewH / (viewH + L.max))
    g.setColor(1, 1, 1, 0.3)
    g.rectangle("fill", x + w + 4 * s, top + (viewH - bh) * L.scroll / L.max, 4 * s, bh, 2 * s, 2 * s)
  end
  g.setColor(1, 1, 1, 1)
end

-- "up" "down" "left" "right" "a" "b" "l" "r"; true = used
function O.action(act)
  if not list then return false end
  local L, n = list, #list.rows
  L.keys = true
  local step = ({ up = -(L.cols or 1), down = L.cols or 1, left = -1, right = 1, l = -8, r = 8 })[act]
  if step then
    L.at = math.max(1, math.min(n, L.at + step)); L.follow = true
  elseif act == "b" or act == "a" or act == "start" then O.closeList() end
  return true
end

local KEYS = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
  pageup = "l", pagedown = "r", escape = "b", backspace = "b", x = "b", z = "a", ["return"] = "a", space = "a", kpenter = "a" }

local function press(x, y)
  local b = list.back
  if b and x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h then O.closeList() return end
  list.drag = { y = y, scroll = list.scroll }
end
local function move(y)
  if list.drag then list.scroll = list.drag.scroll - (y - list.drag.y); list.keys = nil end
end

local function tickList(dt)
  list.age = list.age + dt
  if not A.session() then list = nil return end
  -- a held direction: keyboard arrows, a pad's d-pad, or a stick
  local dir
  if love.keyboard.isDown("up", "w") then dir = "up" elseif love.keyboard.isDown("down", "s") then dir = "down" end
  for _, j in ipairs(love.joystick and love.joystick.getJoysticks() or {}) do
    if j:isGamepad() then
      local v = j:getGamepadAxis("lefty")
      if j:isGamepadDown("dpup") or v < -0.5 then dir = "up" elseif j:isGamepadDown("dpdown") or v > 0.5 then dir = "down" end
      if v ~= 0 and math.abs(v) > 0.5 and list.stick ~= dir then O.action(dir); if not list then return end end
      list.stick = math.abs(v) > 0.5 and dir or nil
      local rv = j:getGamepadAxis("righty")
      if math.abs(rv) > 0.25 then list.scroll = list.scroll + rv * dt * 900 end
    end
  end
  if dir ~= list.held then list.held, list.rep = dir, 0.38
  elseif dir then
    list.rep = list.rep - dt
    if list.rep <= 0 then list.rep = 0.07; O.action(dir) end
  end
end

------------------------------------------------------------------ install

-- presses the open list takes: love callback -> what to do with it
local EAT = {
  keypressed = function(k) if KEYS[k] then O.action(KEYS[k]) end end,
  textinput = function() end,
  gamepadpressed = function(_, b)
    local act = ({ dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", leftshoulder = "l", rightshoulder = "r" })[b]
      or require("src.core.GamepadMap").mapGamepadButton(b)
    O.action(act)
  end,
  joystickpressed = function(j, b)
    local GM = require("src.core.GamepadMap")
    if not GM.ignoreRawForJoystick(j) then O.action(GM.mapRawButton(b)) end
  end,
  joystickhat = function(_, _, d) O.action(({ u = "up", d = "down", l = "left", r = "right" })[d]) end,
  mousepressed = function(x, y, b, istouch) if b == 1 and not istouch then press(x, y) elseif b == 2 then O.closeList() end end,
  mousemoved = function(_, y, _, _, istouch) if not istouch then move(y) end end,
  wheelmoved = function(_, dy) list.scroll = list.scroll - dy * 60; list.keys = nil end,
  touchpressed = function(_, x, y) press(x, y) end,
  touchmoved = function(_, _, y) move(y) end,
}

function O.install()
  if O._installed or not love then return end
  O._installed = true
  local oUpdate, oDraw = love.update, love.draw
  love.update = function(dt, ...)
    if oUpdate then oUpdate(dt, ...) end
    A.tick(dt)
    -- the popup goes by the wall clock: a sped-up game must not shorten it
    local now = love.timer.getTime()
    local step = math.min(0.25, math.max(0, now - (wall or now)))
    wall = now
    if live or #queue > 0 then pcall(tickToast, step) end
    if list then local ok = pcall(tickList, step); if not ok then O.closeList() end end
  end
  love.draw = function(...)
    if oDraw then oDraw(...) end
    if not (live or list) then return end
    love.graphics.push("all")
    love.graphics.origin()
    love.graphics.setScissor(); love.graphics.setShader(); love.graphics.setBlendMode("alpha")
    local ok, err = true, nil
    if list then ok, err = pcall(drawList) end
    if ok and live then ok, err = pcall(drawToast) end
    love.graphics.pop()
    if not ok then
      O.lastError = tostring(err)
      print("achievements: overlay " .. O.lastError)
      live, queue = nil, {}
      if list then O.closeList() end
    end
  end
  for name, fn in pairs(EAT) do
    local orig = love[name]
    love[name] = function(...)
      if list then
        local ok = pcall(fn, ...)
        if not ok and list then O.closeList() end
        return
      end
      if orig then return orig(...) end
    end
  end
  for _, name in ipairs({ "mousereleased", "touchreleased" }) do
    local orig = love[name]
    love[name] = function(...)
      if list then list.drag = nil end
      if orig then return orig(...) end
    end
  end
end

function O._state() return queue, live, list end
return O
