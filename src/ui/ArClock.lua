-- Adventure Red's Start menu corner: the time, the part of the day the story goes by, and the chapter being played.
local Font = require("src.render.Font")
local S = require("src.ui.ArStyle")
local Journal = require("src.world.AdventureRedJournal")
local M = {}

local STAGE = { Dawn = { { 0.93, 0.58, 0.36 }, S.DUSK }, Day = { { 0.24, 0.56, 0.86 }, S.SUN }, Sunset = { { 0.90, 0.45, 0.25 }, S.DUSK }, Dusk = { { 0.60, 0.32, 0.48 }, S.DUSK }, Night = { { 0.22, 0.22, 0.48 }, S.MOON } }

--- "Chapter 12 of 29" and the part of the story it belongs to, or nil once the main story is over.
function M.chapter(save)
  local at, kanto, all = Journal.current(save), #Journal.KANTO, #Journal.main()
  if at <= kanto then return ("Kanto %d/%d"):format(at, kanto), at / kanto end
  if not Journal.ORANGE_READY then return "Kanto complete", 1 end
  if at <= all then return ("Orange %d/%d"):format(at - kanto, all - kanto), (at - kanto) / (all - kanto) end
end

function M.draw(game)
  local time, stage = require("src.world.ArQol").clock()
  local look = STAGE[stage] or STAGE.Day
  local chapter, part = M.chapter(game.save)
  S.card(look[1], S.EDGE, 4, 4, 84, chapter and 40 or 21, 3)
  S.rect(S.WHITE, 7, 5, 78, 1, 0.35)
  S.icon(look[2], 10, 10, S.GOLD)
  S.light(time, 24, 6, look[1])
  S.small(function() S.light(stage, 83 - Font.width(stage), 7, look[1]) end)
  if chapter then
    S.panel(S.CARD, 6, 23, 80, 19, 2)
    S.small(function() S.dark(chapter, 10, 23) end)
    S.bar(S.GREEN, 10, 36, 72, 4, part)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
