-- ADVENTURE RED'S LENS (key item 46, Erika's gift in Chapter 16): the "EV-IV DISPLAY".  The patched ROM gives the item a
-- screen of its own (09A6BC3C): the six party icons in two rows of three under a hand, and the effort and individual
-- values of the one it points at.  Everything below is that routine's: the windows, the text positions, the icons' and the
-- hand's places (09A6CB4C), and its keys -- the arrows move one place, never round the edge and never onto an empty
-- place, B leaves, and the START MENU is open again afterwards.  The page itself (the diploma's backdrop with the two
-- see-through panels and the message box) is composed by the importer: constants.gen3FRLGArt.arLens.
local Font = require("src.render.Font")

local ArLens = {}
ArLens.__index = ArLens
ArLens.isOpaque = true

ArLens.PLACES = { { 154, 72 }, { 186, 72 }, { 218, 72 }, { 154, 104 }, { 186, 104 }, { 218, 104 } }
ArLens.FADE = 0.27          -- BeginNormalPaletteFade, 16 steps
ArLens.FRAME = 8 / 60       -- both sprites' animation: two pictures, eight frames each

local STATS = { { "hp", "hp" }, { "atk", "attack" }, { "def", "defense" }, { "spd", "speed" }, { "sat", "spatk" }, { "sde", "spdef" } }

--- The four lines of numbers for a Pokemon: EVs in threes, then IVs, written as the ROM writes them (leading zeros).
function ArLens.lines(mon)
  local evs, ivs = mon.evs or {}, mon.ivs or {}
  local function row(values, from, form, gap)
    local out = {}
    for i = from, from + 2 do
      out[#out + 1] = STATS[i][1] .. ":" .. form:format(math.floor(tonumber(values[STATS[i][2]]) or 0))
    end
    return table.concat(out, gap)
  end
  return { row(evs, 1, "%03d", ""), row(evs, 4, "%03d", ""), row(ivs, 1, "%02d", " "), row(ivs, 4, "%02d", " ") }
end

--- `opts.reopen` brings the Start menu back (see Gen3BagMenu:act).
function ArLens.new(game, opts)
  local self = setmetatable({}, ArLens)
  self.game = game
  self.reopen = opts and opts.reopen
  self.index = 1
  self.t = 0
  self.fade = 1            -- 1 = black
  return self
end

function ArLens:uiSize() return 240, 160 end

function ArLens:move(dx, dy)
  local col, row = (self.index - 1) % 3 + dx, math.floor((self.index - 1) / 3) + dy
  local to = row * 3 + col + 1
  if col < 0 or col > 2 or row < 0 or row > 1 or not (self.game.save.party or {})[to] then return false end
  self.index = to
  return true
end

function ArLens:update(dt)
  dt = dt or 1 / 60
  self.t = self.t + dt
  if self.leaving then
    self.fade = math.min(1, self.fade + dt / ArLens.FADE)
    if self.fade >= 1 then
      self.game.stack:pop()
      if self.reopen then self.reopen() end
    end
    return
  end
  self.fade = math.max(0, self.fade - dt / ArLens.FADE)
  if self.fade > 0 then return end
  local input = self.game.input
  if input:wasPressed("b") then self.leaving = true
  elseif input:wasPressed("right") then self:move(1, 0)
  elseif input:wasPressed("left") then self:move(-1, 0)
  elseif input:wasPressed("down") then self:move(0, 1)
  elseif input:wasPressed("up") then self:move(0, -1) end
end

function ArLens:image(key)
  self.images = self.images or {}
  if self.images[key] == nil then
    local rec = ((self.game.data.constants or {}).gen3FRLGArt or {}).arLens or {}
    local ok, img = pcall(function() return love.graphics.newImage(require("src.render.Assets").resolve(rec[key])) end)
    if ok and img then img:setFilter("nearest", "nearest") end
    self.images[key] = ok and img or false
  end
  return self.images[key] or nil
end

local WHITE, BLACK = { 1, 1, 1, 1 }, { 0, 0, 0, 1 }
local GREY, PALE = { 99 / 255, 99 / 255, 99 / 255, 1 }, { 214 / 255, 214 / 255, 206 / 255, 1 }

local function write(text, x, y, ink, shadow, small)
  local faced = small and Font.hasFace("small") and Font.pushFace("small")
  local two = Font.beginTwoTone(ink, shadow)
  if not two then love.graphics.setColor(ink) end
  Font.draw(text, x, y)
  if two then Font.endTwoTone() end
  if faced then Font.popFace() end
  love.graphics.setColor(1, 1, 1, 1)
end

function ArLens:draw()
  love.graphics.setColor(1, 1, 1, 1)
  local page = self:image("page")
  if page then love.graphics.draw(page, 0, 0) else love.graphics.clear(0, 0, 0, 1) end
  write("EV-IV DISPLAY", 83, 19, GREY, PALE)
  write("POKéMON", 161, 40, WHITE, BLACK)
  -- the four arrows are the font's own pictures 79-7C, which the port's character map has no letters for
  local x, two = 23, Font.beginTwoTone(GREY, PALE)
  for code = 0x79, 0x7C do Font.drawCode(code, x, 136); x = x + Font.advanceOf(code) end
  if two then Font.endTwoTone() end
  love.graphics.setColor(1, 1, 1, 1)
  write(" to move and B to quit.", x, 136, GREY, PALE)
  local party = self.game.save.party or {}
  local mon = party[self.index]
  if mon then
    local l = ArLens.lines(mon)
    write("EVs:", 8, 40, WHITE, BLACK)
    write(l[1], 8, 54, WHITE, BLACK, true)
    write(l[2], 8, 66, WHITE, BLACK, true)
    write("IVs:", 8, 80, WHITE, BLACK)
    write(l[3], 8, 94, WHITE, BLACK, true)
    write(l[4], 8, 106, WHITE, BLACK, true)
  end
  local frame = math.floor(self.t / ArLens.FRAME) % 2
  local iconFor = require("src.ui.Gen3PartyMenu").iconFor
  for i, m in ipairs(party) do
    local at = ArLens.PLACES[i]
    local img, h = iconFor({ game = self.game }, m)
    if at and img then
      local iw, ih = img:getDimensions()
      h = math.min(h or ih, ih)
      love.graphics.draw(img, love.graphics.newQuad(0, (ih >= h * 2) and frame * h or 0, iw, h, iw, ih),
                         at[1] - 2 - math.floor(iw / 2), at[2] - math.floor(h / 2))
    end
  end
  -- Pikachu of the first pages of the game, over the page's top left corner (its body, ears and eyes)
  if self.pikachu == nil then
    local Speech = require("src.ui.Gen3OakSpeechFRLG")
    local rec = (self.game.data.constants or {}).gen3FRLGOakSpeech
    self.pikachu = rec and Speech.drawPikachuAt and setmetatable({ rec = rec, images = {} }, Speech) or false
  end
  if self.pikachu then self.pikachu:drawPikachuAt(math.floor(self.t * 2) % 2) end
  local hand, at = self:image("cursor"), ArLens.PLACES[self.index]
  if hand then
    love.graphics.draw(hand, love.graphics.newQuad(frame * 32, 0, 32, 32, hand:getDimensions()), at[1] - 16, at[2] - 16)
  end
  if self.fade > 0 then
    love.graphics.setColor(0, 0, 0, self.fade)
    love.graphics.rectangle("fill", 0, 0, 240, 160)
    love.graphics.setColor(1, 1, 1, 1)
  end
end

return ArLens
