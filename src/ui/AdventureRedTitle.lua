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

function Title:uiSize() return W, H end
function Title:wantsFillScale() return true end

function Title:sgbPalettes()
  local P = require("src.render.PaletteFX")
  return { P.trueColorZone(0, 0, math.ceil(W / 8) - 1,
                           math.ceil(H / 8) - 1) }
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
    love.graphics.draw(self.image, 0, 0)
  else
    love.graphics.setColor(0.04, 0.05, 0.08, 1)
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Title
