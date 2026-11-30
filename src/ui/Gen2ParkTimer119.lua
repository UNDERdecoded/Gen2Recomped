-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 119: the park game's clock in the START menu.  While the park
-- flag is up the menu clears a strip at the bottom of the screen and prints,
-- every frame, CalculateRemainingParkMinigameTime's answer the way
-- _PrintFormattedStopwatchValue does:
--
--     minutes left   "MM:SS.cc"   (the tens of minutes blank when 0)
--     under a minute "   S.cc"    (three blanks, the tens of seconds blank
--                                  when 0)
--
-- with the ROM's own label on the line below.  Where they go, the label and
-- the strip are field.prismParity.park119.timer (src/import/
-- Gen2PrismField119.lua); nothing here holds cartridge data.  The port's park
-- clock counts whole seconds (Gen2PrismField118.remaining); the hundredths
-- are run off the frame clock so the display keeps moving the way the
-- cartridge's does.
local M = {}

local function timerOf(game)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "prism") then return nil end
  local data = game and game.data
  local f = data and data.field
  local p = f and f.prismParity
  local P = p and p.park119
  return P and P.timer or nil
end

local function blank(n) return n == 0 and " " or tostring(n) end

-- the 8 characters _PrintFormattedStopwatchValue writes
function M.format(centis)
  centis = math.max(0, math.floor(centis or 0))
  local minutes = math.floor(centis / 6000)
  local seconds = math.floor(centis / 100) % 60
  local cs = centis % 100
  local tail = string.format(".%02d", cs)
  if minutes == 0 then
    return "   " .. blank(math.floor(seconds / 10)) .. tostring(seconds % 10) .. tail
  end
  minutes = minutes % 100
  return blank(math.floor(minutes / 10)) .. tostring(minutes % 10) .. string.format(":%02d", seconds) .. tail
end

-- centiseconds left on the park clock
function M.remaining(save)
  local s = save and save.g2Park
  if not s then return nil end
  local secs = require("src.script.Gen2PrismField118").remaining(s)
  if secs <= 0 then return 0 end
  local frac = love and love.timer and love.timer.getTime and (love.timer.getTime() % 1) or 0
  return math.max(0, (secs - 1) * 100 + (99 - math.floor(frac * 100)))
end

function M.decorate(game, menu)
  local t = timerOf(game)
  if not (t and menu and game.save and game.save.g2Park) then return end
  local Font = require("src.render.Font")
  local baseDraw = menu.draw
  menu.draw = function(self)
    baseDraw(self)
    -- (round 120) moved off a START menu taller than the cartridge's
    -- (src/ui/Gen2PrismStartBox120.lua)
    local t = (M.layout and M.layout(game, self, t)) or t
    local left = M.remaining(game.save)
    if not left then return end
    local c = t.clear
    if c then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", c[1] * 8, c[2] * 8, c[3] * 8, c[4] * 8)
    end
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(M.format(left), t.time[1] * 8, t.time[2] * 8)
    Font.draw(t.label, t.labelAt[1] * 8, t.labelAt[2] * 8)
    love.graphics.setColor(1, 1, 1, 1)
  end
end

return M
