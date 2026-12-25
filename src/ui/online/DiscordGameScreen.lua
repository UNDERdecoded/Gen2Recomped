-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LINK > DISCORD inside a Gen 1-5 game (discord r4): the pages of
-- DiscordMenu drawn in the running game's OWN font and window frame (WorldUi
-- on CodeStyle "game": Red's tiles, Crystal's frame, Emerald's face, a
-- Platinum / Black window), with the game's select sound and the drawn
-- cursor every world screen uses. The player's Discord picture sits in the
-- title box (scaled to the cartridge's line). Long lists scroll; names are
-- shortened to fit the box. A / B / d-pad, the keyboard, and touch (the
-- game's touch controls; a tap on a row also picks it).
--
--   DiscordGameScreen.open(game)

local WorldUi = require("src.ui.online.WorldUi")
local Menu = require("src.ui.online.DiscordMenu")

local M = {}
M.__index = M
M.isOpaque = true
M.isWorldUi = true

function M.open(game)
  local self = setmetatable({ game = game }, M)
  self.width, self.height = WorldUi.surface()
  self.style = WorldUi.style(game)
  local narrow = self.width <= 176 -- a Game Boy line (20 tiles)
  self.menu = Menu.new({ maxName = narrow and 8 or 12, narrow = narrow,
    openAccount = function() require("src.ui.online.AccountScreen").open(game, {}) end, -- acct2: LINK HUB NAME
    -- dinv1: SEARCH types on this cartridge's own naming keyboard (Red's /
    -- Crystal's grid, Emerald's / FireRed's pages, Platinum's, Black's)
    keyboard = function(spec, done)
      require("src.ui.Screens").push(game, "NamingScreen", { title = spec.title, maxLen = spec.max or 10,
        default = "", onDone = function(name) done(name) end })
    end })
  game.stack:push(self)
  return self
end

function M:uiSize() return self.width, self.height end

function M:close()
  if self.game.stack:top() == self then self.game.stack:pop() end
end

function M:activate(row)
  local r = self.menu:press(row)
  if r == "close" then self:close() end
end

function M:update(dt)
  local input = self.game.input
  local rows = self.menu:clamp()
  local step = 0
  if input then
    if input:wasPressed("down") then step = 1 elseif input:wasPressed("up") then step = -1 end
  end
  if step ~= 0 and self.menu:move(step) then WorldUi.sound(self.game, "Select") end
  if not input then return end
  if input:wasPressed("a") then
    local row = rows[self.menu.index]
    if row and not row.disabled then
      WorldUi.sound(self.game, "Select")
      self:activate(row)
    end
  elseif input:wasPressed("b") then
    if self.menu:back() then self:close() end
  end
end

function M:onKeyPressed(key)
  local input = self.game and self.game.input
  if input and input.keypressed then input:keypressed(key) end
end

-- a tap on a row (surface coordinates): first tap selects, second picks
function M:onTouch(x, y)
  for _, r in ipairs(self.rects or {}) do
    if y >= r.y and y < r.y + r.h then
      if self.menu.index == r.i then self:activate(self.menu:rows()[r.i]) else self.menu.index = r.i end
      return true
    end
  end
  return false
end

-- the player's picture, small, in the frame's title line
local avatar = { v = -1 }
local function avatarImage()
  local okA, Auth = pcall(require, "src.online.discord.Auth")
  local v = okA and Auth.avatarVersion() or 0
  if avatar.v == v then return avatar.img end
  avatar.v, avatar.img = v, nil
  local bytes = require("src.online.discord.TokenStore").loadAvatar()
  if bytes then
    pcall(function()
      avatar.img = love.graphics.newImage(love.filesystem.newFileData(bytes, "a.png"))
      avatar.img:setFilter("nearest", "nearest")
    end)
  end
  return avatar.img
end

function M:draw()
  local st = self.style
  local W, H = self.width, self.height
  st:clear(W, H)
  local rows = self.menu:clamp()
  local lh = st:lineHeight()
  local info = self.menu:info()
  local reserve = info and (3 * lh + 16) or 0
  local room = H - 4 - 10 - (lh + 4) - 2 - reserve
  local rowH = lh + 2
  if #rows * rowH > room and #rows * lh <= room then rowH = lh end
  local visible = math.max(3, math.floor(room / rowH))
  local first = self.menu.index > visible and (self.menu.index - visible + 1) or 1
  -- values that don't fit beside the label are shortened, never clipped
  local maxW = W - 8 - 22
  local shown = {}
  for i, r in ipairs(rows) do
    local c = {}
    for k, v in pairs(r) do c[k] = v end
    if c.value and st:width(c.label) + st:width(tostring(c.value)) + 8 > maxW then
      local room2 = maxW - st:width(c.label) - 8
      local v = tostring(c.value)
      while #v > 2 and st:width(v .. ".") > room2 do v = v:sub(1, -2) end
      c.value = v .. "."
    end
    c.disabled = r.disabled or r.dim
    shown[i] = c
  end
  -- the title, fitted beside the picture
  local img = self.menu.page == "root" and avatarImage() or nil
  local size = math.max(8, lh + 2)
  local title = self.menu:title()
  local tmax = W - 8 - 16 - (img and (size + 6) or 0)
  while #title > 2 and st:width(title) > tmax do title = title:sub(1, -3) .. "." end
  local h = WorldUi.drawList(st, 4, 4, W - 8, shown, self.menu.index, title,
                             { first = first, visible = visible, rowH = rowH })
  -- touch rows
  self.rects = {}
  local ty = 4 + 6 + lh + 4
  for i = first, math.min(#rows, first + visible - 1) do
    self.rects[#self.rects + 1] = { i = i, y = ty, h = rowH }
    ty = ty + rowH
  end
  -- the picture beside the title
  if img then
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, W - 8 - size - 4, 4 + 4, 0, size / img:getWidth(), size / img:getHeight())
  end
  if info then
    local C = require("src.ui.online.CodeStyle").colors
    local okO, OH = pcall(require, "src.online.OfficialHub")
    WorldUi.drawText(st, 4, 8 + h, W - 8, okO and OH.mask(info) or info, C.dim)
  end
end

return M
