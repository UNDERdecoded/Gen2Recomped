-- THE POKé FINDER (Start menu > Finder): which wild Pokémon live where the player stands (src/world/ArFinder.lua).
-- LEFT/RIGHT turn between grass, surfing and the rods, UP/DOWN the pages of a long list, B closes.  A Pokémon that was never
-- met is a dark shape with no name; one that is caught carries a ball.
local Font = require("src.render.Font")
local S = require("src.ui.ArStyle")

local ArFinder = {}
ArFinder.__index = ArFinder
ArFinder.PER_PAGE = 6

local TONE = { grass = { 0.27, 0.60, 0.30 }, water = { 0.22, 0.47, 0.80 }, rock = { 0.60, 0.43, 0.26 } }
local ROD = { 0.16, 0.55, 0.62 }

function ArFinder.new(game, opts)
  local self = setmetatable({}, ArFinder)
  self.game, self.onCancel = game, opts and opts.onCancel
  local map = game.overworld and game.overworld.map
  local def = map and map.def or {}
  self.pages, self.caught, self.total = require("src.world.ArFinder").pages(game.data, game.save, def, map and map.id)
  local c = game.data.constants or {}
  local section = tonumber(def.regionMapSection)
  local frlg = c.gen3FRLGRegionMap
  self.place = section and ((frlg and frlg.names or {})[section] or (c.gen3MapSections or {})[section]) or "This place"
  self.page, self.sheet, self.t = 1, 0, 0
  return self
end

function ArFinder:uiSize() return 240, 160 end

function ArFinder:sheets()
  local p = self.pages[self.page]
  return p and math.max(1, math.ceil(#p.rows / ArFinder.PER_PAGE)) or 1
end

function ArFinder:update()
  local input, n = self.game.input, #self.pages
  self.t = self.t + 1
  local beep = false
  if n > 1 and (input:wasPressed("left") or input:wasPressed("l")) then self.page = (self.page - 2) % n + 1; self.sheet = 0; beep = true
  elseif n > 1 and (input:wasPressed("right") or input:wasPressed("r")) then self.page = self.page % n + 1; self.sheet = 0; beep = true
  elseif self:sheets() > 1 and input:wasPressed("up") then self.sheet = (self.sheet - 1) % self:sheets(); beep = true
  elseif self:sheets() > 1 and input:wasPressed("down") then self.sheet = (self.sheet + 1) % self:sheets(); beep = true
  elseif input:wasPressed("a") or input:wasPressed("b") or input:wasPressed("start") then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:pop()
    if self.onCancel then self.onCancel() end
    return
  end
  if beep then require("src.core.Sound").play(self.game.data, "Press_AB") end
end

local function ball(x, y, on)
  local top = on and { 0.90, 0.22, 0.20 } or { 0.72, 0.74, 0.78 }
  S.panel(S.EDGE, x, y, 11, 11, 4); S.panel(on and S.WHITE or { 0.88, 0.89, 0.91 }, x + 1, y + 1, 9, 9, 3)
  S.panel(top, x + 1, y + 1, 9, 5, 3); S.rect(top, x + 1, y + 3, 9, 2); S.rect(S.EDGE, x + 1, y + 5, 9, 1)
  S.rect(S.WHITE, x + 4, y + 4, 3, 3); S.rect(S.EDGE, x + 5, y + 5, 1, 1)
end

function ArFinder:drawMon(row, x, y, tone)
  S.card(row.caught and { 1, 0.97, 0.86 } or S.CARD, S.EDGE, x, y, 75, 56, 3)
  S.panel(S.shade(tone, 1.15), x + 3, y + 3, 34, 34, 3); S.panel({ 1, 1, 1 }, x + 3, y + 26, 34, 11, 3, 0.18)
  local ok, img, fh = pcall(require("src.ui.Gen3PartyMenu").iconFor, self, { species = row.species })
  if ok and img then
    local iw, ih = img:getDimensions()
    fh = math.min(fh or ih, ih)
    local frames = math.max(1, math.floor(ih / fh))
    local f = row.seen and math.floor(self.t / 20) % frames or 0
    if row.seen then love.graphics.setColor(1, 1, 1, 1) else love.graphics.setColor(0.05, 0.07, 0.12, 0.8) end
    love.graphics.draw(img, love.graphics.newQuad(0, f * fh, iw, fh, iw, ih), x + 20 - math.floor(iw / 2), y + 19 - math.floor(fh / 2))
  end
  S.small(function()
    S.dark(("%d%%"):format(math.floor(row.share + 0.5)), x + 39, y + 13)
    S.dark(row.min == row.max and ("Lv%d"):format(row.min) or ("Lv%d-%d"):format(row.min, row.max), x + 38, y + 25)
    S.dark(row.seen and row.name or "???", x + 5, y + 40)
  end)
  if row.caught then ball(x + 60, y + 4, true) elseif row.seen then ball(x + 60, y + 4, false) end
end

function ArFinder:draw()
  local p = self.pages[self.page]
  local tone = p and (TONE[p.key] or ROD) or S.GREY
  for i = 0, 9 do S.rect(S.shade(tone, 0.66 - i * 0.035), 0, i * 16, 240, 16) end
  for y = 0, 156, 8 do for x = (y / 8 % 2) * 8, 239, 16 do S.rect(S.WHITE, x, y, 2, 2, 0.05) end end
  S.rect(tone, 0, 0, 240, 20); S.rect(S.WHITE, 0, 0, 240, 1, 0.35); S.rect(S.shade(tone, 0.5), 0, 20, 240, 1)
  S.light(self.place, 8, 2, tone)
  local count = ("%d/%d"):format(self.caught, self.total)
  if self.total > 0 then S.light(count, 220 - Font.width(count), 2, tone); ball(224, 5, self.caught == self.total) end
  if not p then
    S.card(S.CARD, S.EDGE, 20, 58, 200, 44, 3)
    for i, line in ipairs({ "No wild Pokémon live here.", "Try a route or a cave." }) do S.dark(line, 120 - math.floor(Font.width(line) / 2), 63 + (i - 1) * 16) end
    love.graphics.setColor(1, 1, 1, 1)
    return
  end
  local x = 5
  for i, way in ipairs(self.pages) do
    local c = i == self.page and S.GOLD or S.shade(tone, 0.75)
    S.small(function()
      local w = Font.width(way.name) + 6
      S.panel(S.EDGE, x, 23, w, 13, 2); S.panel(c, x + 1, 24, w - 2, 11, 1)
      if i == self.page then S.dark(way.name, x + 3, 23) else S.light(way.name, x + 3, 23, c) end
      x = x + w + 2
    end)
  end
  for i = 1, ArFinder.PER_PAGE do
    local row = p.rows[self.sheet * ArFinder.PER_PAGE + i]
    if row then self:drawMon(row, 5 + (i - 1) % 3 * 78, 40 + math.floor((i - 1) / 3) * 59, tone) end
  end
  for i = 1, self:sheets() > 1 and self:sheets() or 0 do S.panel(i == self.sheet + 1 and S.WHITE or S.shade(tone, 0.5), 230, 20 + i * 8, 5, 5, 1) end
  love.graphics.setColor(1, 1, 1, 1)
end

return ArFinder
