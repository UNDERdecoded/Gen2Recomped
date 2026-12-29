-- ADVENTURE RED'S MONEY AND COIN WINDOWS (`showmoneybox`, `showcoinsbox`).
--
-- DrawMoneyBox (0809FFB8) and ShowCoinsWindow (080D072C) make the same window: eight by three tiles at (x + 1, y + 1) in the
-- standard frame, its word at the top left and the amount in the small face, right-aligned to 64 at y 12.  The amount is what
-- was held when the script last drew it: only `updatemoneybox` / `updatecoinsbox` changes it.
local Font = require("src.render.Font")
local Box = {}

local function word(game, address, fallback)
  local text = (game.data.text or {})[("TEXT_%X"):format(address)]
  return type(text) == "string" and text ~= "" and text or fallback
end

function Box.panel(game, kind, x, y)
  local save = game.save or {}
  local coins = kind == "coins"
  local amount = math.floor(tonumber(coins and save.coins or save.money) or 0)
  return { x = tonumber(x) or 0, y = tonumber(y) or 0,
           title = coins and word(game, 0x417C2D, "Coins") or word(game, 0x419CE7, "Money"),
           amount = coins and ("%d Coins"):format(amount) or ("₽%d"):format(amount) }
end

function Box.draw(panel)
  love.graphics.setColor(1, 1, 1, 1)
  Font.drawBox(panel.x, panel.y, 10, 5)
  local left, top = (panel.x + 1) * 8, (panel.y + 1) * 8
  Font.draw(panel.title, left, top)
  local faced = Font.hasFace and Font.hasFace("small") and Font.pushFace("small")
  Font.draw(panel.amount, left + 64 - Font.width(panel.amount), top + 12)
  if faced then Font.popFace() end
  love.graphics.setColor(1, 1, 1, 1)
end

return Box
