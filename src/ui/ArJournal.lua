-- ADVENTURE RED'S JOURNAL SCREEN (Start menu > JOURNAL): how far the story is and what to do next.
-- LEFT/RIGHT turn the page (Kanto, Orange Islands, Bonus, Tips), UP/DOWN pick a chapter, A shows its place on the map (a bonus
-- chapter: its guide, src/ui/ArBonusGuide.lua), B closes.
-- Everything shown comes from src/world/AdventureRedJournal.lua, which reads the save's own story flags.
local Font = require("src.render.Font")
local S = require("src.ui.ArStyle")
local Journal = require("src.world.AdventureRedJournal")

local ArJournal = {}
ArJournal.__index = ArJournal

ArJournal.PAGES = { { "kanto", "KANTO SAGA" }, { "orange", "ORANGE ISLANDS" }, { "bonus", "BONUS CHAPTERS" }, { "tips", "TIPS" } }
ArJournal.VISIBLE = 5
local ROW0_Y, PITCH, TEXT_Y, TEXT_W = 34, 14, 118, 220

--- Break `text` into lines of at most `width` pixels at spaces.
function ArJournal.wrap(text, width, measure)
  measure = measure or Font.width
  local lines, line = {}, nil
  for word in tostring(text):gmatch("%S+") do
    local try = line and (line .. " " .. word) or word
    if line and measure(try) > width then lines[#lines + 1] = line; line = word else line = try end
  end
  if line then lines[#lines + 1] = line end
  return lines
end

function ArJournal.new(game, opts)
  local self = setmetatable({}, ArJournal)
  self.game = game
  self.onCancel = opts and opts.onCancel
  local at = Journal.current(game.save)
  self:turn(at <= #Journal.KANTO and 1 or at <= #Journal.main() and Journal.ORANGE_READY and 2 or 3)
  return self
end

function ArJournal:turn(page)
  self.page = (page - 1) % #ArJournal.PAGES + 1
  local key = ArJournal.PAGES[self.page][1]
  self.rows = Journal.rows(self.game.save, key)
  self.done, self.total = Journal.count(self.game.save, key)
  self.index = 1
  for i, row in ipairs(self.rows) do if row.state == "now" then self.index = i break end end
  if key == "bonus" and self.rows[self.index].state ~= "now" then
    for i, row in ipairs(self.rows) do if row.state == "open" then self.index = i break end end
  end
  self.top = 1
  self:follow()
end

-- keep the picked row inside the window, with one row of view beyond it
function ArJournal:follow()
  local v, n = ArJournal.VISIBLE, #self.rows
  if self.index - 1 < self.top then self.top = self.index - 1 end
  if self.index + 1 > self.top + v - 1 then self.top = self.index + 2 - v end
  self.top = math.max(1, math.min(self.top, math.max(1, n - v + 1)))
end

function ArJournal:guided(row) return row.bonus ~= nil and row.state ~= "later" and Journal.GUIDE[row.bonus] ~= nil end

function ArJournal:uiSize() return 240, 160 end

function ArJournal:update()
  local input = self.game.input
  local n = #self.rows
  for _, b in ipairs({ "left", "right", "l", "r", "up", "down" }) do
    if input:wasPressed(b) then require("src.core.Sound").play(self.game.data, "Press_AB") break end
  end
  if input:wasPressed("left") or input:wasPressed("l") then self:turn(self.page - 1)
  elseif input:wasPressed("right") or input:wasPressed("r") then self:turn(self.page + 1)
  elseif input:wasPressed("up") then self.index = self.index > 1 and self.index - 1 or n; self:follow()
  elseif input:wasPressed("down") then self.index = self.index < n and self.index + 1 or 1; self:follow()
  elseif input:wasPressed("a") and self:guided(self.rows[self.index]) then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:push(require("src.ui.ArBonusGuide").new(self.game, self.rows[self.index]))
  elseif input:wasPressed("a") and self.rows[self.index].place then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:push(require("src.ui.Gen3RegionMap").new(self.game, { at = self.rows[self.index].place }))
  elseif input:wasPressed("a") or input:wasPressed("b") or input:wasPressed("start") then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:pop()
    if self.onCancel then self.onCancel() end
  end
end

-- { colour of the page, icon and colour of a row's badge }
local TONE = { kanto = { 0.80, 0.25, 0.24 }, orange = { 0.89, 0.50, 0.14 }, bonus = { 0.47, 0.34, 0.74 }, tips = { 0.16, 0.55, 0.62 } }
local BADGE = { done = { S.TICK, S.GREEN }, now = { S.PLAY, { 0.86, 0.30, 0.22 } }, open = { S.DOT, { 0.25, 0.48, 0.85 } }, locked = { S.LOCK, S.GREY },
  tip = { S.INFO, { 0.16, 0.55, 0.62 } } }
local TAG = { done = "FINISHED", now = "WHAT TO DO NEXT", open = "YOU CAN START THIS", locked = "NOT YET", tip = "GOOD TO KNOW" }

-- a page that is not made yet: an island in the evening sun and two words
function ArJournal:drawSoon(tone)
  S.card(S.CARD, S.EDGE, 5, 32, 230, 126, 3)
  for i = 0, 8 do S.rect({ 1, 0.80 - i * 0.035, 0.52 - i * 0.03 }, 8, 35 + i * 7, 224, 7) end
  S.panel({ 1, 0.94, 0.70 }, 104, 58, 32, 32, 12)
  for i = 0, 3 do S.rect({ 0.20 + i * 0.04, 0.48 + i * 0.05, 0.70 + i * 0.04 }, 8, 84 + i * 4, 224, 5) end
  for i = 0, 6 do S.rect(S.WHITE, 16 + i * 32 + math.floor((self.clock or 0) / 20 + i * 3) % 12, 87 + (i % 3) * 4, 10, 1, 0.6) end
  for i = 0, 4 do S.rect({ 0.93, 0.82, 0.55 }, 150 - i * 6, 80 + i, 26 + i * 12, 1) end
  S.rect({ 0.50, 0.33, 0.20 }, 164, 62, 2, 18)
  for _, l in ipairs({ { 154, 62, 10 }, { 166, 62, 10 }, { 156, 59, 8 }, { 166, 59, 8 }, { 152, 65, 6 }, { 172, 65, 6 } }) do S.rect({ 0.22, 0.52, 0.28 }, l[1], l[2], l[3], 2) end
  S.chip("COMING SOON", tone, 120 - math.floor((Font.width("COMING SOON") + 10) / 2), 104)
  for i, line in ipairs(ArJournal.wrap(self.rows[1].text, 210)) do S.dark(line, 120 - math.floor(Font.width(line) / 2), 118 + (i - 1) * 13) end
  love.graphics.setColor(1, 1, 1, 1)
end

function ArJournal:draw()
  local tone = TONE[ArJournal.PAGES[self.page][1]]
  self.clock = (self.clock or 0) + 1
  -- the back: the page's colour, darkening downwards, with a soft weave
  for i = 0, 9 do S.rect(S.shade(tone, 0.62 - i * 0.035), 0, i * 16, 240, 16) end
  for y = 0, 156, 8 do for x = (y / 8 % 2) * 8, 239, 16 do S.rect(S.WHITE, x, y, 2, 2, 0.05) end end
  -- the header: name between the two page arrows, one dot per page
  S.rect(tone, 0, 0, 240, 20); S.rect(S.WHITE, 0, 0, 240, 1, 0.35); S.rect(S.shade(tone, 0.5), 0, 20, 240, 1)
  local name = ArJournal.PAGES[self.page][2]
  local nudge = math.floor(self.clock / 24) % 2
  for i = 0, 4 do
    S.rect(S.WHITE, 6 + i - nudge, 9 - i, 1, 1 + 2 * i); S.rect(S.WHITE, 233 - i + nudge, 9 - i, 1, 1 + 2 * i)
  end
  S.light(name, 18, 2, tone)
  local soon = self.rows[1].state == "soon"
  if ArJournal.PAGES[self.page][1] == "tips" then self.done, self.total = self.index, #self.rows end   -- which tip this is
  local count = soon and "SOON" or ("%d/%d"):format(self.done, self.total)
  S.light(count, 224 - Font.width(count), 2, tone)
  for i = 1, #ArJournal.PAGES do S.panel(i == self.page and S.WHITE or S.shade(tone, 0.6), 100 + i * 10, 7, 6, 6, 1) end
  S.bar(S.GOLD, 8, 23, 224, 6, self.done / math.max(1, self.total))
  if soon then return self:drawSoon(tone) end
  -- the chapters
  S.card(S.CARD, S.EDGE, 5, 32, 230, 5 * PITCH + 4, 3)
  for i = 0, ArJournal.VISIBLE - 1 do
    local row, y = self.rows[self.top + i], ROW0_Y + i * PITCH
    if row then
      local picked = self.top + i == self.index
      local badge = BADGE[row.state] or BADGE.locked
      if picked then S.panel({ 1, 0.91, 0.62 }, 7, y, 219, PITCH, 1); S.rect(tone, 7, y + 1, 2, PITCH - 2)
      elseif (self.top + i) % 2 == 0 then S.rect({ 0.93, 0.94, 0.93 }, 7, y, 219, PITCH) end
      S.panel(badge[2], 13, y + 1, 13, 12, 2)
      S.icon(badge[1], 15, y + 3, S.WHITE)
      local ink = (row.state == "locked" or not BADGE[row.state]) and S.GREY or S.INK
      S.text(row.label, 31, y - 1, ink, picked and { 0.90, 0.80, 0.52 } or { 0.84, 0.85, 0.85 })
      S.text(row.title, 52, y - 1, ink, picked and { 0.90, 0.80, 0.52 } or { 0.84, 0.85, 0.85 })
      if row.night then S.panel({ 0.24, 0.22, 0.48 }, 211, y + 1, 13, 12, 2); S.icon(S.MOON, 213, y + 3, S.GOLD) end
    end
  end
  -- how far down the list this is
  local n, v, track = #self.rows, ArJournal.VISIBLE, 5 * PITCH - 2
  if n > v then
    local len = math.max(8, math.floor(track * v / n))
    S.rect({ 0.86, 0.87, 0.88 }, 229, 35, 3, track)
    S.rect(tone, 229, 35 + math.floor((track - len) * (self.top - 1) / (n - v) + 0.5), 3, len)
  end
  -- what to do
  local row = self.rows[self.index]
  local badge = BADGE[row.state] or BADGE.locked
  S.card(S.CARD, S.EDGE, 5, 112, 230, 46, 3)
  S.chip(TAG[row.state] or TAG.locked, badge[2], 11, 106)
  local key = self:guided(row) and "A: GUIDE" or row.place and "A: MAP"
  if key then S.chip(key, S.shade(tone, 0.8), 219 - Font.width(key), 106) end
  local lines = ArJournal.wrap(row.text, TEXT_W)
  if #lines > 3 then lines[3] = lines[3]:gsub("%s*%S+$", "") .. " ..." end   -- (the whole step is in the guide)
  for i, line in ipairs(lines) do
    if i <= 3 then S.dark(line, 11, TEXT_Y + (i - 1) * 13) end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return ArJournal
