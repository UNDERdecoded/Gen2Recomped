-- Adventure Red Chapter's title screen.
--
-- The ROM uses a single full-screen illustration.  A/START runs FireRed's
-- main menu code unchanged (main_menu.c, byte-identical in the patched ROM):
-- with no save it goes straight to NEW GAME (the name prompt), with a save it
-- offers CONTINUE / NEW GAME -- measured in BizHawk, see
-- tools/adventure_red/main_menu_probe.lua.  The port always shows the menu so
-- OPTION and EXIT GAME (launcher rows, as on every other game) are reachable.

local Assets = require("src.render.Assets")
local Music = require("src.core.Music")
local Gen3Wide = require("src.ui.Gen3Wide")

local Title = {}
Title.__index = Title
Title.isOpaque = true

local W, H = 240, 160
-- extracted from the ROM at import (RomExtractorGen3:extractAdventureRedTitle);
local ART = "assets/generated/adventure_red/title.png"

function Title.new(game, opts)
  local self = setmetatable({}, Title)
  self.game = game
  self.onNewGame = opts and opts.onNewGame
  self.onContinue = opts and opts.onContinue
  self.image = nil
  self.blink = 0
  return self
end

-- A WIDE WINDOW GETS A WIDER PICTURE.  The illustration is 240 columns; on a
-- phone held sideways its outermost column was pulled out to the screen's edge
-- as streaks.  The picture stands at the left, where Red is cut by its frame
-- anyway, and its evening sky goes on to the right (skyData).
function Title:uiSize()
  local w, h = Gen3Wide.uiSize()
  -- (the sky can go on as far as the widest phone; the shared limit left black bars there)
  local ok, ww, wh = pcall(love.graphics.getDimensions)
  if ok and wh and wh > 0 then w = math.max(w, math.min(400, math.floor(H * ww / wh / 4 + 0.5) * 4)) end
  return w, h
end
function Title:wantsFillScale() return true end
function Title:wantsEdgeBleed() return false end

function Title:sgbPalettes()
  local P = require("src.render.PaletteFX")
  return { P.trueColorZone(0, 0, math.ceil(select(1, self:uiSize()) / 8) - 1,
                           math.ceil(H / 8) - 1) }
end

-- the picture lies between two black bars (rows 0-14 and 145-159); from column
-- 226 on it is nothing but sky
local SKY_X, SKY_TOP, SKY_BOTTOM = 226, 15, 144
local BLEND, SMOOTH = 20, 5
-- one wisp of its cloud (free of the logo and the TM) put into the new sky:
-- { source x, y, w, h, target x, y, strength }
local WISPS = { { 200, 40, 20, 22, 36, 30, 0.75 }, { 200, 40, 20, 22, 84, 52, 0.5 } }

-- `extra` columns of sky to stand beside the picture `src` (an ImageData)
function Title.skyData(src, extra)
  local out = love.image.newImageData(extra, H)
  out:mapPixel(function() return 0, 0, 0, 1 end)
  local rows, n = {}, W - SKY_X
  for y = SKY_TOP, SKY_BOTTOM do
    local c = { 0, 0, 0 }
    for x = SKY_X, W - 1 do
      local r, g, b = src:getPixel(x, y)
      c[1], c[2], c[3] = c[1] + r / n, c[2] + g / n, c[3] + b / n
    end
    rows[y] = c
  end
  local even = {}
  for y = SKY_TOP, SKY_BOTTOM do
    local c, k = { 0, 0, 0 }, 0
    for q = math.max(SKY_TOP, y - SMOOTH), math.min(SKY_BOTTOM, y + SMOOTH) do
      k = k + 1
      for i = 1, 3 do c[i] = c[i] + rows[q][i] end
    end
    even[y] = { c[1] / k, c[2] / k, c[3] / k }
  end
  for x = 0, extra - 1 do
    -- the last clean columns, there and back, dissolving into the even sky
    local k = x % (2 * n)
    local sx = k < n and W - 1 - k or SKY_X + (k - n)
    local t = math.min(1, (x + 1) / BLEND)
    for y = SKY_TOP, SKY_BOTTOM do
      local r, g, b = src:getPixel(sx, y)
      local e = even[y]
      out:setPixel(x, y, r + (e[1] - r) * t, g + (e[2] - g) * t, b + (e[3] - b) * t, 1)
    end
  end
  for _, w in ipairs(WISPS) do
    for dy = 0, w[4] - 1 do
      for dx = 0, w[3] - 1 do
        local x, y = w[5] + (w[3] - 1 - dx), w[6] + dy
        if w[5] + w[3] <= extra - 4 then
          local edge = math.min(dx, w[3] - 1 - dx, dy, w[4] - 1 - dy) / 4
          local a = math.min(1, edge) * w[7]
          local r, g, b = src:getPixel(w[1] + dx, w[2] + dy)
          local e = even[w[2] + dy]
          local r0, g0, b0 = out:getPixel(x, y)
          local function mix(c0, c, base) return math.max(0, math.min(1, c0 + math.min(0, c - base) * a)) end
          out:setPixel(x, y, mix(r0, r, e[1]), mix(g0, g, e[2]), mix(b0, b, e[3]), 1)
        end
      end
    end
  end
  return out
end

function Title:sky(extra)
  if self.skyImage == nil or self.skyExtra ~= extra then
    self.skyExtra = extra
    local ok, img = pcall(function()
      local src = self.source or Assets.imageData(ART)
      self.source = src
      local i = love.graphics.newImage(Title.skyData(src, extra))
      i:setFilter("nearest", "nearest")
      return i
    end)
    self.skyImage = ok and img or false
  end
  return self.skyImage
end

function Title:enter()
  if not self.image then
    self.image = Assets.image(ART)
  end
  local data = self.game.data
  local song = Music.special(data, "title")
  if song and data.audio and data.audio.songs and data.audio.songs[song] then
    pcall(Music.play, data, song)
  end
end

function Title:update()
  self.blink = (self.blink + 1) % 90
  local input = self.game.input
  if input and (input:wasPressed("a") or input:wasPressed("start")) then
    -- B in the menu pops back here, like the cartridge's return to title
    require("src.ui.Screens").push(self.game, "Gen3MainMenu", {
      onNewGame = self.onNewGame, onContinue = self.onContinue,
    })
  end
end

function Title:draw()
  love.graphics.setColor(1, 1, 1, 1)
  if self.image then
    local extra = select(1, self:uiSize()) - W
    if extra > 0 then
      local sky = self:sky(extra)
      if sky then love.graphics.draw(sky, W, 0) end
    end
    love.graphics.draw(self.image, 0, 0)
  else
    love.graphics.setColor(0.04, 0.05, 0.08, 1)
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Title
