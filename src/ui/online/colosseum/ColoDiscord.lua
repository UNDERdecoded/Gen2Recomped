-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LINK > DISCORD in Colosseum and Colosseum+ (discord r4): DiscordMenu's
-- pages in the disc's own window piece, pointing hand, font and menu sounds
-- (ColoUi / FieldSkin, co:sound), on ColoOnline's window stack -- the same
-- contract as ColoScreens (button / key / tap / draw in the 640 x 480
-- space). The player's Discord picture sits in a small window beside the
-- list; names are fitted to the window (U.fit), long lists scroll (and L / R
-- page them), a tap picks a row.
--
--   co:push(ColoDiscord.screen())      (ColoScreens.link's DISCORD row)

local U = require("src.ui.online.colosseum.ColoUi")
local Menu = require("src.ui.online.DiscordMenu")

local S = {}

local function now() return love.timer.getTime() end

local avatar = { v = -1 }
local function avatarImage()
  local okA, Auth = pcall(require, "src.online.discord.Auth")
  local v = okA and Auth.avatarVersion() or 0
  if avatar.v == v then return avatar.img end
  avatar.v, avatar.img = v, nil
  local bytes = require("src.online.discord.TokenStore").loadAvatar()
  if bytes then
    pcall(function() avatar.img = love.graphics.newImage(love.filesystem.newFileData(bytes, "a.png")) end)
  end
  return avatar.img
end

local function colours(r)
  if r.hot then return U.GREEN end
  if r.dim then return U.DIM end
  return nil
end

function S.screen()
  local self = { kind = "discord", modal = true, t0 = now() }
  -- dinv1: SEARCH opens the disc's own name entry (Name31, the nickname
  -- keyboard) over the field; while it is up this window hands it the keys,
  -- the pad, typed letters and taps, and draws nothing
  local N31 = require("src.colosseum.field.Name31")
  local function keysOn()
    local f = self.keysF
    if f and self.keys and f.name31 == self.keys then return f end
    self.keys, self.keysF, self.typing = nil, nil, nil
    return nil
  end
  self.menu = Menu.new({ maxName = 14, keyboard = function(spec, done)
    local f = self.co and self.co:field()
    if not f then error("no field") end
    local e = N31.open(f, { name = "" }, function(changed, name)
      self.keys, self.keysF, self.typing = nil, nil, nil
      done(changed and name or nil)
    end)
    e.titleText = spec.title
    self.keys, self.keysF, self.typing = e, f, true
  end })

  local function rows() return self.menu:clamp() end

  -- B / Backspace on an empty name leaves the keyboard without searching
  local function keysKey(kf, key)
    local e, ev = self.keys, kf.events
    if (key == "escape" or key == "backspace") and e.phase == "keys" and #e.name == 0 and not (ev and (ev.box or ev.choiceBox)) then
      kf.name31 = nil
      pcall(function() require("src.colosseum.ColosseumAudio").play(N31.SND.DELETE) end)
      if e.done then e.done(false, "") end
      return true
    end
    return N31.key(kf, key)
  end

  -- the pad's buttons -> Name31's keys
  local PAD31 = { up = "up", down = "down", left = "left", right = "right", a = "return", b = "escape", start = "m",
                  l = "tab", r = "e" }

  function self.button(_, co, b)
    self.co = co
    local kf = keysOn()
    if kf then if PAD31[b] then keysKey(kf, PAD31[b]) end return end
    local m = self.menu
    if b == "up" then if m:move(-1) then co:sound("move") end
    elseif b == "down" then if m:move(1) then co:sound("move") end
    elseif b == "l" or b == "r" then
      local n = #rows()
      m.index = math.max(1, math.min(n, m.index + (b == "l" and -8 or 8))); co:sound("move")
    elseif b == "a" then
      local r = rows()[m.index]
      if r and not r.disabled then
        co:sound("decide")
        if m:press(r) == "close" then co:pop(self) end
      elseif r then co:sound("cancel") end
    elseif b == "b" then
      co:sound("cancel")
      if m:back() then co:pop(self) end
    end
  end

  function self.key(_, co, key)
    self.co = co
    local kf = keysOn() -- dinv1: the keyboard: letters come as text (below), the rest as Name31's keys
    if kf then
      if (#key == 1 and key:match("[%w%.]")) or key == "space" then return true end
      keysKey(kf, key)
      return true
    end
    return false -- ColoOnline maps keys to buttons
  end

  function self.text(_, co, t) -- dinv1: a PC keyboard types straight into the name
    local kf = keysOn()
    if kf then for ch in tostring(t):gmatch(".") do N31.typeChar(kf, ch) end end
  end

  function self.tap(_, co, x, y)
    self.co = co
    local kf = keysOn() -- dinv1
    if kf then N31.tap(kf, x, y) return true end
    for _, r in ipairs(self.rects or {}) do
      if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
        if self.menu.index == r.i then self.button(self, co, "a") else self.menu.index = r.i; co:sound("move") end
        return true
      end
    end
    return false
  end

  function self.draw(_, co, ctx)
    self.co = co
    if keysOn() then return end -- dinv1: the field draws the name entry
    local list = rows()
    local shown = {}
    for i, r in ipairs(list) do
      shown[i] = { label = r.label, value = r.value, disabled = r.disabled, color = colours(r),
                   valueColor = r.hot and U.GREEN or nil }
    end
    local B = require("src.ui.online.colosseum.ColoCodeBox")
    local bx0, by0, bx1, by1 = B.bounds(ctx)
    local w = math.min(470, bx1 - bx0 - 16)
    local lx, ly = bx1 - w - 16, math.max(by0 + 12, 40)
    local info = self.menu:info()
    local infoLines = info and U.wrap(ctx, require("src.online.OfficialHub").mask(info), bx1 - bx0 - 40) or {}
    local lineH = U.lineHeight(ctx) + 2
    local infoH = #infoLines > 0 and (math.min(3, #infoLines) * lineH + 24) or 0
    local lh, top = B.listMetrics(ctx, true)
    local visible = B.listRows(ctx, by1 - infoH - 12 - ly, #shown, 3)
    local t = now() - self.t0
    local rects, h = U.list(ctx, lx, ly, w, self.menu:title(), shown, self.menu.index, t, { visible = visible })
    self.rects = rects
    -- the picture, in its own small window left of the list (root page)
    local img = self.menu.page == "root" and avatarImage() or nil
    if img and lx - bx0 > 110 then
      local size = 72
      local wx, wy = lx - size - 36, ly
      U.window(ctx, wx, wy, size + 20, size + 20, t)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, wx + 10, wy + 10, 0, size / img:getWidth(), size / img:getHeight())
    end
    if #infoLines > 0 then
      local iy = math.min(by1 - infoH, ly + h + 8)
      U.window(ctx, bx0 + 8, iy, bx1 - bx0 - 16, infoH, t)
      for i = 1, math.min(3, #infoLines) do
        U.text(ctx, infoLines[i], bx0 + 22, iy + 12 + (i - 1) * lineH, U.WHITE)
      end
    end
  end

  function self.update() end
  return self
end

-- ColoScreens.link: the DISCORD row
function S.linkRows(co, out)
  local okD, D = pcall(require, "src.online.discord.Discord")
  local value
  if okD then
    local st = D.state()
    if #st.invites > 0 then value = tostring(#st.invites) .. " NEW" end
  end
  out[#out + 1] = { label = "DISCORD", value = value, valueColor = U.GREEN,
                    act = function(c) c:push(S.screen()) end }
end

return S
