-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- START > DISCORD in Pokemon XD (discord r4): DiscordMenu's pages drawn with
-- XD's own menu pieces from the player's disc (Xd10Menu: uv_str_root_00's
-- brushed-metal plate, grey row capsules, the red selected capsule and the
-- red-dot cursor; XD's bitmap font through Xd7Ui; the talk box's dark body
-- for the help line; the menu's cursor / decide / cancel sounds, sound set 1).
-- It rides the START menu's screen slot (Xd12Menu's "options22" kind: update /
-- draw / keypressed / touchpressed, back to START on close). The player's
-- Discord picture sits on the plate's head. Long lists scroll (L / R page).
--
--   XdDiscord.open(bag, back)        (Xd12Menu's DISCORD row)

local Menu = require("src.ui.online.DiscordMenu")

local X = {}
X.__index = X

X.SET1 = { cursor = 0x10, decide = 0x11, cancel = 0x12 }
-- the layout in XD's 640 x 480 frame: rows like the START menu's (Xd10Menu.START), wider
X.L = { x = 150, y = 70, w = 400, rowH = 34, pitch = 38, visible = 7, title = 34, textScale = 0.8 }

function X.open(bag, back)
  local self = setmetatable({ f = bag.f, bag = bag, back = back, t = 0 }, X)
  self.menu = Menu.new({ maxName = 12, onClose = function() self:finish() end,
    keyboard = function(spec, done) self:openKeys(spec, done) end }) -- dinv1
  pcall(function() self.ui = require("src.xd.Xd7Ui").get(bag.f) end)
  bag.ui = { kind = "options22", scr = self, back = back }
  return self
end

function X:finish()
  if self.bag and self.bag.ui and self.bag.ui.scr == self then self.bag.ui = self.back end
end

function X:sound(what)
  local id = X.SET1[what]
  if id then pcall(function() require("src.xd.Xd20Menu").play(self.f, id) end) end
end

function X:frame()
  local w, h = love.graphics.getDimensions()
  local s = math.min(w / 640, h / 480)
  return (w - 640 * s) / 2, (h - 480 * s) / 2, s
end

-- dinv1: SEARCH opens XD's own name entry (XdName, the NEW GAME keyboard);
-- while it is up it gets every key / tap and draws; B on an empty name
-- leaves it without searching
function X:openKeys(spec, done)
  local N = require("src.xd.XdName")
  local f = self.f
  local okT, txt = pcall(function() return f.cache:loadLua(N.TEXT) end)
  local me = self
  local text = {} -- a copy (the cache's table is shared with NEW GAME), with this screen's question
  for k, v in pairs(okT and type(txt) == "table" and txt or {}) do text[k] = v end
  text[N.MSG.TITLE] = spec and spec.title and (spec.title:sub(1, 1) .. spec.title:sub(2):lower()) or text[N.MSG.TITLE]
  local e = N.new({ text = text, defaults = {}, done = function(name)
    me.keys = nil
    done(name)
  end })
  pcall(e.loadArt, e, f.cache, f.index)
  self.keys = e
end

function X:closeKeys()
  self.keys = nil
  self:sound("cancel")
end

function X:update(dt)
  self.t = self.t + (dt or 0)
  if self.keys then pcall(self.keys.update, self.keys, dt) end -- dinv1
end

function X:press()
  local rows = self.menu:clamp()
  local r = rows[self.menu.index]
  if not r or r.disabled then self:sound("cancel") return end
  self:sound("decide")
  local res = self.menu:press(r)
  if res == "close" then self:finish() end
end

function X:keypressed(key)
  local k = self.keys -- dinv1
  if k then
    if (key == "escape" or key == "backspace") and k.phase == "keys" and #k.name == 0 then self:closeKeys() return true end
    if k.phase ~= "out" then k:keypressed(key) end
    return true
  end
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  if key == "up" or key == "w" then if self.menu:move(-1) then self:sound("cursor") end
  elseif key == "down" or key == "s" then if self.menu:move(1) then self:sound("cursor") end
  elseif key == "q" or key == "pageup" or key == "e" or key == "pagedown" then
    local n = #self.menu:clamp()
    self.menu.index = math.max(1, math.min(n, self.menu.index + ((key == "q" or key == "pageup") and -6 or 6)))
    self:sound("cursor")
  elseif A then self:press()
  elseif B then self:sound("cancel"); self.menu:back()
  end
  return true
end

function X:gamepadpressed(b)
  local k = self.keys -- dinv1: the keyboard's own pad map (D-pad, A, B, X / Y page, START)
  if k then
    if b == "b" and k.phase == "keys" and #k.name == 0 then self:closeKeys() return true end
    if k.phase ~= "out" then k:gamepadpressed(nil, b) end
    return true
  end
  local map = { dpup = "up", dpdown = "down", a = "return", b = "escape", leftshoulder = "q", rightshoulder = "e" }
  if map[b] then return self:keypressed(map[b]) end
  return true
end

function X:touchpressed(x, y)
  if self.keys then if self.keys.phase ~= "out" then self.keys:touchpressed(nil, x, y) end return true end -- dinv1
  for _, r in ipairs(self.rects or {}) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
      if self.menu.index == r.i then self:press() else self.menu.index = r.i; self:sound("cursor") end
      return true
    end
  end
  return true
end

local avatar = { v = -1 }
local function avatarImage()
  local okA, Auth = pcall(require, "src.online.discord.Auth")
  local v = okA and Auth.avatarVersion() or 0
  if avatar.v == v then return avatar.img end
  avatar.v, avatar.img = v, nil
  local bytes = require("src.online.discord.TokenStore").loadAvatar()
  if bytes then pcall(function() avatar.img = love.graphics.newImage(love.filesystem.newFileData(bytes, "a.png")) end) end
  return avatar.img
end

function X:text(s, x, y, sc, col)
  local ui = self.ui
  if ui and ui.g then
    ui.g:text(0, s, x, y, { scale = sc, color = col or { 0xF0 / 255, 0xF0 / 255, 0xF0 / 255, 1 } })
    return ui.g:textWidth(0, s) * sc
  end
  love.graphics.setColor(col or { 1, 1, 1, 1 })
  love.graphics.print(s, x, y, 0, sc * 1.4, sc * 1.4)
  return love.graphics.getFont():getWidth(s) * sc * 1.4
end

function X:textWidth(s, sc)
  local ui = self.ui
  if ui and ui.g then return ui.g:textWidth(0, s) * sc end
  return love.graphics.getFont():getWidth(s) * sc * 1.4
end

-- shortened to w (whole characters), never clipped
function X:fit(s, w, sc)
  s = tostring(s or "")
  if self:textWidth(s, sc) <= w then return s end
  while #s > 1 and self:textWidth(s .. ".", sc) > w do s = s:gsub("[%z\1-\127\194-\244][\128-\191]*$", "") end
  return s .. "."
end

function X:draw()
  local g = love.graphics
  if self.keys then -- dinv1: XD's keyboard, full screen
    g.push("all"); g.origin(); g.setShader()
    local ok = pcall(self.keys.draw, self.keys)
    g.pop()
    if ok then return end
    self.keys = nil
  end
  g.push("all")
  g.origin()
  g.setShader()
  local ox, oy, s = self:frame()
  local Mn = require("src.xd.Xd10Menu")
  local m = self.ui and Mn.get(self.ui) or nil
  local L = X.L
  local rows = self.menu:clamp()
  local first = 1
  if self.menu.index > L.visible then first = self.menu.index - L.visible + 1 end
  local n = math.min(L.visible, #rows)
  local function px(v) return ox + v * s end
  local function py(v) return oy + v * s end
  -- dim the field a little, like the START menu's world behind it
  g.setColor(0, 0, 0, 0.45)
  g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight())
  local plateH = L.title + n * L.pitch + 24
  g.setColor(1, 1, 1, 1)
  if m then
    Mn.plate(m, "HEAD", px(L.x - 20), py(L.y - 12), (L.w + 40) * s, plateH * s)
  else
    g.setColor(0.12, 0.13, 0.16, 0.95)
    g.rectangle("fill", px(L.x - 20), py(L.y - 12), (L.w + 40) * s, plateH * s, 10 * s, 10 * s)
  end
  local sc = L.textScale * s
  -- title (+ the picture on the root page)
  local tx = px(L.x + 6)
  local img = self.menu.page == "root" and avatarImage() or nil
  if img then
    local size = 26 * s
    g.setColor(1, 1, 1, 1)
    g.draw(img, tx, py(L.y - 4), 0, size / img:getWidth(), size / img:getHeight())
    tx = tx + size + 8 * s
  end
  self:text(self:fit(self.menu:title(), (L.w - 20) * s - (tx - px(L.x)), sc), tx, py(L.y - 2), sc)
  self.rects = {}
  for k = 0, n - 1 do
    local i = first + k
    local r = rows[i]
    local ry = L.y + L.title + k * L.pitch
    g.setColor(1, 1, 1, 1)
    if m then
      Mn.capsule(m, "ROW", px(L.x), py(ry), L.w * s, L.rowH * s)
      if i == self.menu.index then Mn.capsule(m, "SEL", px(L.x + 34), py(ry + 4), (L.w - 40) * s, (L.rowH - 8) * s) end
    end
    if i == self.menu.index then
      if not (self.ui and Mn.cursor(self.ui, px(L.x + 6), py(ry + 4), (L.rowH - 8) * s)) then
        g.setColor(0.9, 0.15, 0.15, 1)
        g.circle("fill", px(L.x + 18), py(ry + L.rowH / 2), 8 * s)
      end
    end
    local on = (i == self.menu.index) and 1 or (0x80 / 255)
    local col = r.disabled and { 0.6, 0.6, 0.6, on } or (r.hot and { 0.55, 1, 0.6, 1 } or { 0xF0 / 255, 0xF0 / 255, 0xF0 / 255, math.max(on, 0.85) })
    local valueW = r.value and math.min(150 * s, self:textWidth(r.value, sc) + 4) or 0
    local labelW = (L.w - 60) * s - valueW - 10 * s
    local ty = py(ry) + (L.rowH * s - 22 * sc) / 2 - 2 * s
    self:text(self:fit(r.label, labelW, sc), px(L.x + 50), ty, sc, col)
    if r.value then
      local v = self:fit(r.value, valueW, sc)
      self:text(v, px(L.x + L.w - 16) - self:textWidth(v, sc), ty, sc, r.hot and { 0.55, 1, 0.6, 1 } or { 1, 0.85, 0.35, 1 })
    end
    self.rects[#self.rects + 1] = { i = i, x = px(L.x), y = py(ry), w = L.w * s, h = L.rowH * s }
  end
  -- scroll marks
  if first > 1 then self:text("^", px(L.x + L.w - 20), py(L.y + 6), sc) end
  if first + n - 1 < #rows then self:text("v", px(L.x + L.w - 20), py(L.y + plateH - 40), sc) end
  -- the help line in a talk-box body
  local info = self.menu:info()
  if info then
    info = require("src.online.OfficialHub").mask(info)
    local bx, by, bw = 40, 380, 560
    g.setColor(0.04, 0.05, 0.07, 0.82)
    g.rectangle("fill", px(bx), py(by), bw * s, 70 * s, 8 * s, 8 * s)
    g.setColor(0.55, 0.58, 0.64, 0.9)
    g.setLineWidth(math.max(1, 2 * s))
    g.rectangle("line", px(bx), py(by), bw * s, 70 * s, 8 * s, 8 * s)
    local hs = 0.72 * s
    local words, line, lines = {}, "", {}
    for w in info:gmatch("%S+") do words[#words + 1] = w end
    for _, w in ipairs(words) do
      local t = line == "" and w or (line .. " " .. w)
      if self:textWidth(t, hs) > (bw - 28) * s and line ~= "" then lines[#lines + 1] = line; line = w else line = t end
    end
    if line ~= "" then lines[#lines + 1] = line end
    for li = 1, math.min(2, #lines) do self:text(lines[li], px(bx + 14), py(by + 10 + (li - 1) * 26), hs) end
  end
  g.pop()
end

return X
