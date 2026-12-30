-- Adventure Red Chapter's new-game questions.
--
-- The GBA title goes directly to the FireRed naming keyboard, then asks the
-- two ROM questions that decide whether the Kanto and Orange sagas are
-- skipped.  The overworld is already below this state, but the cloud plate
-- keeps it covered until the questions are finished.

local Assets = require("src.render.Assets")
local NamingScreen = require("src.ui.NamingScreen")
local TextBox = require("src.render.TextBox")

local Start = {}
Start.__index = Start
Start.isOpaque = true

local W, H = 240, 160
local CLOUDS = "assets/generated/adventure_red/clouds.png"

local function romText(game, key, fallback)
  local text = game and game.data and game.data.text
  return (text and (text[key] or text[tostring(key)])) or fallback
end

function Start.new(game)
  local self = setmetatable({}, Start)
  self.game = game
  self.background = nil
  self.choice = {}
  return self
end

function Start:uiSize() return W, H end
function Start:wantsFillScale() return true end

-- Beside the 240 x 160 plate the clouds go on: they repeat every 64 columns.
-- (Renderer: this instead of pulling the outermost pixels out to the window's
-- edge.)  x, y: where the plate stands in the window; sx, sy: its scale.
local PERIOD = 64
function Start:drawBackdrop(x, y, sx, sy, ww, wh)
  if self.tile == nil then
    local ok, img = pcall(function()
      local part = love.image.newImageData(PERIOD, H)
      part:paste(Assets.imageData(CLOUDS), 0, 0, 0, 0, PERIOD, H)
      local i = love.graphics.newImage(part)
      i:setFilter("nearest", "nearest")
      i:setWrap("repeat", "mirroredrepeat")
      return i
    end)
    self.tile = ok and img or false
  end
  if not self.tile then return false end
  local left, top = math.ceil(x / sx / PERIOD) * PERIOD, math.ceil(y / sy / H / 2) * H * 2
  local quad = love.graphics.newQuad(0, 0, left + math.ceil((ww - x) / sx), top + math.ceil((wh - y) / sy), PERIOD, H)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.tile, quad, x - left * sx, y - top * sy, 0, sx, sy)
  return true
end

function Start:sgbPalettes()
  local P = require("src.render.PaletteFX")
  return { P.trueColorZone(0, 0, math.ceil(W / 8) - 1,
                           math.ceil(H / 8) - 1) }
end

function Start:enter()
  self.background = self.background or Assets.image(CLOUDS)
  self:askName()
end

function Start:askName()
  self.game.stack:push(TextBox.new(self.game,
    romText(self.game, "TEXT_170F344", "What is your name?"), function()
      self.game.stack:push(NamingScreen.new(self.game, {
        title = "Your Name?",
        maxLen = 10,
        kind = "player",
        onDone = function(name)
          self.game.save.player.name = name
          -- (with the Orange Islands closed there is nothing to skip to: the game starts at the beginning)
          if require("src.world.AdventureRedJournal").ORANGE_READY then self:askFirstTime() else self:finish() end
        end,
      }))
    end))
end

function Start:askFirstTime()
  self.game.stack:push(TextBox.new(self.game,
    romText(self.game, "TEXT_1710F6C",
            "Is this your first time playing\nthis game?"), nil, {
      choice = function(firstTime)
        self.choice.firstTime = firstTime
        if firstTime then
          self:finish()
        else
          self:askSkipKanto()
        end
      end,
    }))
end

function Start:askSkipKanto()
  self.game.stack:push(TextBox.new(self.game,
    romText(self.game, "TEXT_1710F99",
            "Do you want to skip the Kanto\nSaga?"), nil, {
      choice = function(skip)
        if skip then
          self:askSkipOrange()
        else
          self:finish()
        end
      end,
    }))
end

function Start:askSkipOrange()
  self.game.stack:push(TextBox.new(self.game,
    romText(self.game, "TEXT_17111A3",
            "Do you also want to skip the\nOrange Archipelago Saga?"), nil, {
      choice = function(skip)
        self:confirmSkip(skip)
      end,
    }))
end

-- "You'll start with all the storyline Pokemon and story key items ... okay?"  NO goes back to the first saga question
-- (S170F37C / S170F3A9 -> S170F359).
function Start:confirmSkip(both)
  local key = both and "TEXT_1711042" or "TEXT_1710FBF"
  self.game.stack:push(TextBox.new(self.game, romText(self.game, key,
    "You'll start with all the\nstoryline Pokemon and story key\011items. Are you okay with this?"), nil, {
      choice = function(yes)
        if not yes then return self:askSkipKanto() end
        self.choice.skipKanto, self.choice.skipOrange = true, both
        self:finish()
      end,
    }))
end

-- The patched ROM's two "start later" scripts: hundreds of story flags, the story party and key items, then a warp to where
-- that saga begins.  They run in the questionnaire's own map (4.12), whose map script is held off by VAR_0x4034 = 1.
local SKIP = { kanto = "S170F3C3", both = "S17100AC" }

function Start:runSkip(label)
  local ow = self.game.overworld
  if not (ow and ow.setMap and ow.gen3RunFieldScript) then return end
  local Vars = require("src.script.Gen3Commands")
  Vars.setVar(self.game.save, 0x4034, 1)
  if self.game.data.maps and self.game.data.maps.MAP_G04_N12 then ow:setMap("MAP_G04_N12", 0, 0, "down") end
  ow:gen3RunFieldScript(label, "saga skip")
end

function Start:finish()
  local save = self.game.save
  save.adventureRed = {
    storyPhase = "opening_confrontation",
    storyPhaseBasis = "new_game",
    firstTime = self.choice.firstTime ~= false,
    skipKanto = self.choice.skipKanto == true,
    skipOrange = self.choice.skipOrange == true,
  }
  -- This state is the only thing between the title and the opening map.  The
  -- dialogue/naming screens have popped themselves by the time this runs.
  if self.game.stack:top() == self then self.game.stack:pop() end
  if self.choice.skipKanto then self:runSkip(self.choice.skipOrange and SKIP.both or SKIP.kanto) end
end

function Start:draw()
  love.graphics.setColor(1, 1, 1, 1)
  if self.background then
    love.graphics.draw(self.background, 0, 0)
  else
    love.graphics.setColor(0.62, 0.62, 0.62, 1)
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
  love.graphics.setColor(1, 1, 1, 1)

  -- The cloud plate contains the same 16x32 Red standing frame as the
  -- overworld.  Keep it centered above the dialogue box, matching the ROM's
  -- name and saga question screens.
  local data = self.game.data
  local FieldDefaults = require("src.world.FieldDefaults")
  local Sprites = require("src.pokemon.Sprites")
  local walkId = FieldDefaults.fieldValue(data, "playerSprites", "walk")
  -- This screen is the present-day questionnaire.  Do not inherit the
  -- child Red / FireRed gender-form sheet that the shared field defaults may
  -- expose while the new save has no story phase yet.
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local adventureRed = okVersion and GameVersion.get() == "adventure_red"
  if adventureRed and data.sprites and data.sprites.SPRITE_ADVENTURE_RED then
    walkId = "SPRITE_ADVENTURE_RED"
  end
  local ok, form = pcall(Sprites.playerForm, data)
  if (not adventureRed) and ok and form and form.walk then walkId = form.walk end
  local def = data.sprites and data.sprites[walkId]
  if def and def.image then
    local image = Assets.image(def.image)
    local tw = math.floor(tonumber(def.frameWidth) or 16)
    local th = math.floor(tonumber(def.frameHeight) or 32)
    local iw, ih = image:getDimensions()
    if tw > 0 and th > 0 and tw <= iw and th <= ih then
      local quad = love.graphics.newQuad(0, 0, tw, th, iw, ih)
      love.graphics.draw(image, quad, (W - tw) / 2, 52)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Start
