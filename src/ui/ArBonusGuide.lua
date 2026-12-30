-- ADVENTURE RED: THE GUIDE OF ONE BONUS CHAPTER (Journal > Bonus chapters > A): one card per step, ticked off by the game's own
-- story flags.  LEFT/RIGHT turn the cards.  A step still to come stays hidden until A asks for it, so nobody is spoiled by
-- accident; on the other cards A shows the place on the Town Map.  B goes back to the journal.
local Font = require("src.render.Font")
local S = require("src.ui.ArStyle")
local Journal = require("src.world.AdventureRedJournal")

local Guide = {}
Guide.__index = Guide

Guide.LINES, Guide.TEXT_W = 7, 216
local TONE = { 0.47, 0.34, 0.74 }
local LOOK = { need = { "BEFORE YOU START", { 0.16, 0.55, 0.62 }, S.INFO }, done = { "DONE", S.GREEN, S.TICK },
  now = { "DO THIS NOW", { 0.86, 0.30, 0.22 }, S.PLAY }, later = { "LATER", S.GREY, S.LOCK } }

function Guide.new(game, row)
  local self = setmetatable({ game = game, row = row, peek = {}, clock = 0 }, Guide)
  local g = Journal.guide(game.save, row.bonus)
  self.cards = {}
  if g.need then self.cards[1] = { state = "need", text = g.need } end
  for i, s in ipairs(g.steps) do self.cards[#self.cards + 1] = { state = s.state, text = s.text, place = s.place, n = i } end
  self.steps = #g.steps
  -- open on what to do now; a chapter that has not begun opens on what it asks for
  self.index = 1
  if g.now and not (g.need and g.now == 1) then self.index = g.now + (g.need and 1 or 0) end
  return self
end

function Guide:uiSize() return 240, 160 end

function Guide:hidden(card) return card.state == "later" and not self.peek[card] end

function Guide:update()
  local input, n = self.game.input, #self.cards
  local card = self.cards[self.index]
  local function click() require("src.core.Sound").play(self.game.data, "Press_AB") end
  if input:wasPressed("left") or input:wasPressed("l") or input:wasPressed("up") then click(); self.index = (self.index - 2) % n + 1
  elseif input:wasPressed("right") or input:wasPressed("r") or input:wasPressed("down") then click(); self.index = self.index % n + 1
  elseif input:wasPressed("a") then
    if self:hidden(card) then click(); self.peek[card] = true
    elseif card.place then click(); self.game.stack:push(require("src.ui.Gen3RegionMap").new(self.game, { at = card.place })) end
  elseif input:wasPressed("b") or input:wasPressed("start") then click(); self.game.stack:pop() end
end

function Guide:draw()
  self.clock = self.clock + 1
  for i = 0, 9 do S.rect(S.shade(TONE, 0.62 - i * 0.035), 0, i * 16, 240, 16) end
  for y = 0, 156, 8 do for x = (y / 8 % 2) * 8, 239, 16 do S.rect(S.WHITE, x, y, 2, 2, 0.05) end end
  S.rect(TONE, 0, 0, 240, 20); S.rect(S.WHITE, 0, 0, 240, 1, 0.35); S.rect(S.shade(TONE, 0.5), 0, 20, 240, 1)
  S.light(self.row.label .. "  " .. self.row.title, 8, 2, TONE)
  local card = self.cards[self.index]
  local look = LOOK[card.state]
  local count = card.n and ("%d/%d"):format(card.n, self.steps) or ""
  S.light(count, 232 - Font.width(count), 2, TONE)
  -- one box per card, in its colour; the shown one stands taller
  local n = #self.cards
  local w = math.min(26, math.floor((224 + 2) / n) - 2)
  local x0 = 120 - math.floor((n * (w + 2) - 2) / 2)
  for i, c in ipairs(self.cards) do
    local x, on = x0 + (i - 1) * (w + 2), i == self.index
    S.rect(S.shade(LOOK[c.state][2], 0.55), x, on and 23 or 25, w, on and 9 or 5)
    S.rect(LOOK[c.state][2], x, on and 23 or 25, w, on and 8 or 4)
    if on then S.rect(S.WHITE, x, 23, w, 1, 0.8) end
  end
  -- the card
  S.card(S.CARD, S.EDGE, 5, 43, 230, 99, 3)
  S.panel(look[2], 11, 37, 13, 12, 2); S.icon(look[3], 13, 39, S.WHITE)
  S.chip(look[1], look[2], 27, 37)
  local hidden = self:hidden(card)
  local text = hidden and "This step comes later. Press A if you want to read it now." or card.text
  for i, line in ipairs(require("src.ui.ArJournal").wrap(text, Guide.TEXT_W)) do
    if i <= Guide.LINES then
      S.text(line, 12, 49 + (i - 1) * 13, hidden and S.GREY or S.INK, { 0.84, 0.85, 0.85 })
    end
  end
  -- the keys
  local keys = "Left/Right: steps   " .. (hidden and "A: read   " or card.place and "A: map   " or "") .. "B: back"
  S.light(keys, 120 - math.floor(Font.width(keys) / 2), 144, S.shade(TONE, 0.4))
  love.graphics.setColor(1, 1, 1, 1)
end

return Guide
