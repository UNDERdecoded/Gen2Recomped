-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 140: THE BATTLE TOWER MART (type 11, BTMart).
--
-- The port opened it as the standard BUY / SELL / QUIT counter at money
-- prices.  On the cartridge it is the Battle Points exchange: the intro line,
-- straight into the list, the cost column in BP (PrintPointCosts), the
-- balance box top right (PlaceBattlePointsTopRight), a quantity capped by what
-- the points buy (CalculateMaximumBTQuantity) and by 99, MartConfirmPurchase,
-- BTMartCompareBP, then wBattlePoints debited (SubtractFunds).  BP itself is
-- save.battlePoints, the counter the cartridge's own givebp / takebp /
-- checkbp script commands already move (Gen2Commands.g2_give_bp).
--
-- field.gen2RomTables.polishedBT140 (src/import/Gen2Parity140.lua) carries
-- everything read; Gen2PolishedMarts131.open runs the flow with kind "bp".
-- Nothing here holds cartridge data.
local M = {}

local function tables(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedBT140
  return type(T) == "table" and T or nil
end

function M.spec(game, mtype)
  local T = tables(game)
  if T and tonumber(mtype) == tonumber(T.type) then return T end
  return nil
end

-- the rows of the Marts row the script named
function M.rows(s, index)
  local b = s and s.byIndex
  if type(b) ~= "table" then return nil end
  return b[tonumber(index) or -1] or b[tostring(index)]
end

function M.balance(save)
  return math.max(0, math.floor(tonumber(save and save.battlePoints) or 0))
end

function M.spend(save, n)
  save.battlePoints = math.max(0, M.balance(save) - (tonumber(n) or 0))
end

-- the cost column: PrintNum's digits, right-aligned, then " BP"
function M.cost(s, price)
  local d = tonumber(s.costDigits) or 3
  local n = tostring(math.max(0, math.floor(tonumber(price) or 0)))
  return string.rep(" ", math.max(0, d - #n)) .. n .. (s.costSuffix or "")
end

-- CalculateMaximumBTQuantity: what the points buy, never past 99
function M.maxQty(save, price)
  price = tonumber(price) or 0
  if price <= 0 then return 99 end
  return math.max(1, math.min(99, math.floor(M.balance(save) / price)))
end

-- the balance box (PlaceBattlePointsTopRight): a Textbox of rows x cols
-- inside the frame, the number right-aligned in `digits`, then " BP"
function M.drawer(game, s)
  local B = s and s.balance
  if not (B and B.box and B.at) then return nil end
  return function()
    local Font = require("src.render.Font")
    Font.drawBox(B.box.x, B.box.y, (B.box.cols or 8) + 2, (B.box.rows or 1) + 2)
    love.graphics.setColor(0, 0, 0, 1)
    local digits = tonumber(B.digits) or 5
    local num = tostring(M.balance(game.save))
    local right = (B.at.x + digits) * 8
    Font.draw(num, right - Font.width(num), B.at.y * 8)
    if B.suffix and B.suffix ~= "" then Font.draw(B.suffix, right, B.at.y * 8) end
  end
end

return M
