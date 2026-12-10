-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 120: the START menu's clock.  While the menu is open Prism
-- clears a box at the bottom left (ClearBox, no frame -- TextBoxPalette only
-- colours it) and, every frame of the menu's input loop, prints into it:
--
--     the weekday   PlaceWeekday's three letters
--     the date      MainMenu_PrintDate: the day (two places, blank-padded),
--                   a space, PlaceMonthName's three letters
--     the time      PrintHoursMins: "HH:MM", then -- the 24-hour setting --
--                   ":SS", or -- the 12-hour one -- " AM" / " PM" (the tens
--                   of the hour blank when 0, 0 o'clock shown as 12)
--
-- Where each goes, the names and letters are field.gen2RomTables.startBox120
-- (src/import/Gen2Battle120.lua); nothing here holds cartridge data.  The
-- 12 / 24-hour choice is wOptions2 bit 3 (zero on a new game: 24 hours), set
-- by OPTIONS' Time Format row (round 121, src/ui/Gen2PrismClock121.lua);
-- save.prismClock12 holds it.
--
-- THE MENU takes the cartridge's columns (StartMenu's menu header, 10..19)
-- when its rows fit them -- the app's own START box is a column wider and hid
-- the month's last letter.
--
-- THE PARK CLOCK (round 119, src/ui/Gen2ParkTimer119.lua) sits under the
-- ROM's START menu at the bottom right.  The app's menu has more rows than
-- the cartridge's and reaches the bottom of the screen, which put the park
-- clock on top of its last rows; when the menu box would cover the park
-- strip, the strip moves to the left column, straight above this clock box.
local M = {}

local function rules(game)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "prism") then return nil end
  local data = game and game.data
  local f = data and data.field
  local t = f and f.gen2RomTables
  return t and t.startBox120 or nil
end
M.rules = rules

-- the strings the ROM prints for `now` (an os.date("*t") table)
function M.lines(R, now, twelve)
  local wd = R.weekdays and R.weekdays[((now.wday or 1) - 1) % 7 + 1] or ""
  local mo = R.months and R.months[((now.month or 1) - 1) % 12 + 1] or ""
  local date = string.format("%2d", now.day or 1) .. " " .. mo
  local h, m, s = now.hour or 0, now.min or 0, now.sec or 0
  local time
  if twelve and R.twelveHour then
    local suffix = (h >= (R.noon or 12)) and (R.pm or "P") or (R.am or "A")
    if h >= (R.noon or 12) then h = h - (R.noon or 12) end
    if h == 0 then h = R.noon or 12 end
    time = (h >= 10 and tostring(math.floor(h / 10)) or " ") .. tostring(h % 10)
           .. string.format(":%02d", m) .. " " .. suffix .. (R.meridiem or "M")
  else
    time = (h >= 10 and tostring(math.floor(h / 10)) or " ") .. tostring(h % 10) .. string.format(":%02d", m)
    if R.seconds then time = time .. string.format(":%02d", s) end
  end
  return wd, date, time
end

-- the menu's frame, in tiles
local function frame(menu)
  local tx, ty, tw, th = menu.tx or 0, menu.ty or 0, menu.tw or 0, menu.th or 0
  if menu.gbaWindow then tx, ty, tw, th = tx - 1, ty - 1, tw + 2, th + 2 end
  return tx, ty, tw, th
end

-- Gen2ParkTimer119's strip, moved off the menu when the menu covers it
function M.parkLayout(game, menu, t)
  local R = rules(game)
  if not (R and t and t.clear and menu) then return t end
  local tx, ty, tw, th = frame(menu)
  local c = t.clear
  local overlap = c[1] < tx + tw and c[1] + c[3] > tx and c[2] < ty + th and c[2] + c[4] > ty
  if not overlap then return t end
  local box = R.clear
  local nx, ny = box[1], box[2] - c[4]
  local dx, dy = nx - c[1], ny - c[2]
  local out = {}
  for k, v in pairs(t) do out[k] = v end
  -- kept clear of the menu's frame where they share a column
  local w = c[3]
  if ny < ty + th and ny + c[4] > ty and nx + w > tx then w = math.max(0, tx - nx) end
  out.clear = { c[1] + dx, c[2] + dy, w, c[4] }
  if t.time then out.time = { t.time[1] + dx, t.time[2] + dy } end
  if t.labelAt then out.labelAt = { t.labelAt[1] + dx, t.labelAt[2] + dy } end
  return out
end

-- the cartridge's menu columns (StartMenu's menu header) when every row
-- fits them: the app's default box is a column wider and covered the last
-- letter of the month
function M.fitMenu(R, menu)
  local m = R and R.menu
  if not (m and menu and not menu.gbaWindow) then return false end
  local Font = require("src.render.Font")
  local widest = 0
  for _, it in ipairs(menu.items or {}) do
    if it.label then widest = math.max(widest, #Font.split(it.label)) end
  end
  local tw = m[3] - m[1] + 1
  if widest + 3 > tw then return false end
  menu.tx, menu.tw = m[1], tw
  return true
end

function M.decorate(game, menu)
  local R = rules(game)
  if not (R and menu) then return end
  M.fitMenu(R, menu)
  local ok, P119 = pcall(require, "src.ui.Gen2ParkTimer119")
  if ok and P119 then P119.layout = M.parkLayout end
  local Font = require("src.render.Font")
  local baseDraw = menu.draw
  menu.draw = function(self)
    -- under the menu: the app's box is a column wider than the cartridge's
    -- and would otherwise lose its left frame where the two meet
    local wd, date, time = M.lines(R, os.date("*t"), game.save and game.save.prismClock12)
    local c = R.clear
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", c[1] * 8, c[2] * 8, c[3] * 8, c[4] * 8)
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(wd, R.weekday[1] * 8, R.weekday[2] * 8)
    Font.draw(date, R.date[1] * 8, R.date[2] * 8)
    Font.draw(time, R.time[1] * 8, R.time[2] * 8)
    love.graphics.setColor(1, 1, 1, 1)
    baseDraw(self)
  end
end

return M
