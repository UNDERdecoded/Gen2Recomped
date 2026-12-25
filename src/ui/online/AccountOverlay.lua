-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct2: LINK HUB ACCOUNT / FRIENDS hosted anywhere without a game screen
-- stack (the launcher's hub screen): the shared AccountScreen / FriendsScreen
-- drawn into a 320 x 240 canvas, scaled to fit a rectangle, with their own
-- tiny stack (AccountScreen > FRIENDS). Closed when that stack empties.
--
--   local o = AccountOverlay.open(start)  -- nil | "friends" | "recovery"
--   o:update(dt); o:draw(x, y, w, h); o.closed
--   o:mousepressed(x, y) / o:keypressed(key) / o:textinput(t) / o:gamepadpressed(b) / o:wheelmoved(dy)
--
-- Keys: arrows / Enter / Escape / Backspace / typing / Ctrl+V; pad: d-pad, A,
-- B, START, BACK (= select: paste / refresh); touch / mouse: taps.

local O = {}
O.__index = O

O.W, O.H = 320, 240

function O.open(start, opts)
  opts = opts or {}
  local self = setmetatable({ closed = false }, O)
  local st = { items = {} }
  function st:push(s) self.items[#self.items + 1] = s end
  function st:pop() self.items[#self.items] = nil end
  function st:top() return self.items[#self.items] end
  self.game = { stack = st }
  local sopts = { style = "neutral", width = O.W, height = O.H, surfacePointer = true, mobile = opts.mobile }
  local Account = require("src.online.accounts.Account")
  if start == "friends" and Account.current() then
    require("src.ui.online.FriendsScreen").open(self.game, sopts)
  else
    local scr = require("src.ui.online.AccountScreen").open(self.game, sopts)
    if start == "recovery" and Account.current() then
      if scr.page == "menu" then scr:activate(scr:rowById("show")) else scr.wantShow = true end
    end
  end
  return self
end

function O:top() return self.game.stack:top() end

function O:update(dt)
  local s = self:top()
  if s then pcall(s.update, s, dt) end
  if not self:top() then self.closed = true end
end

function O:press(b)
  local s = self:top()
  if s then pcall(s.press, s, b) end
  if not self:top() then self.closed = true end
end

local ARROWS = { up = "up", down = "down", left = "left", right = "right" }

function O:keypressed(key)
  local s = self:top()
  if not s then return false end
  if ARROWS[key] then self:press(ARROWS[key]) return true end -- the list / the key grid
  pcall(s.onKeyPressed, s, key)
  if not self:top() then self.closed = true end
  return true -- the overlay is modal: every key is its own
end

local PAD = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", start = "start", back = "select" }
function O:gamepadpressed(b)
  if PAD[b] then self:press(PAD[b]) return true end
  return false
end

function O:textinput(t)
  local s = self:top()
  if s then pcall(s.onTextInput, s, t) end
  return true
end

function O:wheelmoved(dy)
  local s = self:top()
  if s and s.wheelmoved then pcall(s.wheelmoved, s, 0, dy) end
end

function O:mousepressed(x, y)
  local s = self:top()
  if not (s and self.rw) then return false end
  if x < self.rx or y < self.ry or x >= self.rx + self.rw or y >= self.ry + self.rh then return false end
  pcall(s.tap, s, (x - self.rx) / self.rw * O.W, (y - self.ry) / self.rh * O.H)
  if not self:top() then self.closed = true end
  return true
end

function O:draw(x, y, w, h)
  local s = self:top()
  if not s then return 0 end
  local g = love.graphics
  if not self.canvas then self.canvas = g.newCanvas(O.W, O.H, { dpiscale = 1 }) end
  g.push("all")
  g.setCanvas(self.canvas)
  g.origin()
  g.setScissor()
  g.clear(0, 0, 0, 1)
  pcall(s.draw, s)
  g.setCanvas()
  g.pop()
  local sc = math.min(w / O.W, h / O.H)
  local k = math.floor(sc)
  if k >= 1 then sc = k end -- whole steps keep the pixel font sharp
  self.rw, self.rh = O.W * sc, O.H * sc
  self.rx, self.ry = x + (w - self.rw) / 2, y
  self.canvas:setFilter("nearest", "nearest")
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, self.rx, self.ry, 0, sc, sc)
  return self.rh
end

return O
