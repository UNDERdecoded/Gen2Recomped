-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct2: LINK HUB ACCOUNT and FRIENDS in Colosseum, Colosseum+ and XD (they
-- share ColoOnline's window stack: LINK, the OPTIONS > ONLINE rows, XD's
-- START > OPTIONS). The shared AccountScreen / FriendsScreen are drawn into a
-- 320 x 240 canvas and scaled into the view, like ColoScreens.settings; they
-- keep a tiny stack of their own (AccountScreen > FRIENDS), and the window
-- closes when that stack empties.
--
--   co:push(ColoAccount.screen())             LINK HUB ACCOUNT
--   co:push(ColoAccount.screen("friends"))    straight to FRIENDS
--   co:push(ColoAccount.screen("recovery"))   SHOW RECOVERY CODE (behind its confirm)
--   ColoAccount.linkRows(co, out)             LINK's rows: LINK HUB NAME, FRIENDS
--
-- Pad: the window gets up/down/left/right/a/b/start (+ select where the pad
-- sends it); keyboard keys and typed text go to the open field; touch taps
-- map from 640 x 480 into the screen's own 320 x 240. While a name / code
-- field is open, `typing` is set so ColoOnline hands it every typed key.

local S = {}

S.W, S.H = 320, 240

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- a fake "game" with a stack for the shared screens
local function host(onEmpty)
  local st = { items = {} }
  function st:push(s) self.items[#self.items + 1] = s end
  function st:pop()
    self.items[#self.items] = nil
    if #self.items == 0 and onEmpty then onEmpty() end
  end
  function st:top() return self.items[#self.items] end
  return { stack = st }
end
S._host = host

function S.screen(start)
  local self = { kind = "account", modal = true, t0 = now(), sel = 1, typing = false }
  local closed = false
  self.game = host(function() closed = true end)
  local opts = { style = "neutral", width = S.W, height = S.H, surfacePointer = true }
  local AS = require("src.ui.online.AccountScreen")
  local Account = require("src.online.accounts.Account")
  if start == "friends" and Account.current() then
    require("src.ui.online.FriendsScreen").open(self.game, opts)
  else
    local scr = AS.open(self.game, opts)
    if start == "recovery" then
      if not Account.current() then scr:say("Not signed in on this device: CREATE A NAME or RECOVER WITH CODE first.", true)
      elseif scr.page == "menu" then scr:activate(scr:rowById("show"))
      else scr.wantShow = true end
    end
  end
  local function top() return self.game.stack:top() end
  function self.update(_, co, dt)
    local s = top()
    if s then pcall(s.update, s, dt) end
    s = top()
    self.typing = s ~= nil and s.page == "field"
    if closed or not s then co:pop(self) end
  end
  function self.button(_, co, b)
    local s = top()
    if s then pcall(s.press, s, b) end
  end
  function self.key(_, co, key)
    local s = top()
    if not s then return false end
    local ok, used = pcall(s.onKeyPressed, s, key)
    return ok and used or false
  end
  function self.text(_, co, t)
    local s = top()
    if s then pcall(s.onTextInput, s, t) end
  end
  function self.tap(_, co, x, y)
    local s = top()
    if not (s and self.rw) then return true end
    local sx, sy = (x - self.rx) / self.rw * S.W, (y - self.ry) / self.rh * S.H
    pcall(s.tap, s, sx, sy)
    return true
  end
  function self.wheel(_, co, dy)
    local s = top()
    if s and s.wheelmoved then pcall(s.wheelmoved, s, 0, dy) end
  end
  function self.draw(_, co, ctx)
    local s = top()
    if not s then return end
    local g = love.graphics
    if not self.canvas then self.canvas = g.newCanvas(S.W, S.H, { dpiscale = 1 }) end
    g.push("all")
    g.setCanvas(self.canvas)
    g.origin()
    g.clear(0, 0, 0, 1)
    pcall(s.draw, s)
    g.setCanvas()
    g.pop()
    local x0, y0, x1, y1 = require("src.ui.online.colosseum.ColoUi").space(ctx)
    local sc = math.min((x1 - x0 - 40) / S.W, (math.min(y1, 480) - math.max(y0, 0) - 40) / S.H)
    self.rw, self.rh = S.W * sc, S.H * sc
    self.rx, self.ry = (640 - self.rw) / 2, math.max(y0, 0) + 20
    self.canvas:setFilter("nearest", "nearest")
    g.setColor(1, 1, 1, 1)
    g.draw(self.canvas, self.rx, self.ry, 0, sc, sc)
  end
  return self
end

-- LINK's rows (ColoScreens.link): the name (or NONE) and FRIENDS (online count)
function S.linkRows(co, out)
  local okA, Account = pcall(require, "src.online.accounts.Account")
  local rec = okA and Account.current() or nil
  local U = require("src.ui.online.colosseum.ColoUi")
  out[#out + 1] = { label = "LINK HUB NAME", value = rec and rec.name or "NONE", valueColor = rec and U.GREEN or nil,
                    act = function(c) c:push(S.screen()) end }
  if rec then
    local on = 0
    local okF, F = pcall(require, "src.online.accounts.Friends")
    if okF then for _, e in ipairs(F.state().list or {}) do if e.online then on = on + 1 end end end
    out[#out + 1] = { label = "FRIENDS", value = on > 0 and (tostring(on) .. " ON") or nil, valueColor = U.GREEN,
                      act = function(c) c:push(S.screen("friends")) end }
  end
end

return S
