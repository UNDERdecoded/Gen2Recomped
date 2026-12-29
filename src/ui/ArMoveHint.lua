-- Adventure Red's move hints in battle: the little arrows beside the PP, and the page shown while L is held.
local Font = require("src.render.Font")
local M = {}

local INK = { ultra = { 0.1, 0.55, 0.2 }, super = { 0.1, 0.55, 0.2 }, weak = { 0.8, 0.35, 0.1 }, feeble = { 0.8, 0.35, 0.1 }, none = { 0.4, 0.4, 0.45 } }

--- Arrows up = super effective (two for 4x), down = not very effective, a cross = no effect.  16 x 8 pixels at (x, y).
function M.mark(battle, move, x, y)
  local hint = require("src.world.ArQol").moveHint(battle, move)
  if not hint then return end
  local g, ink = love.graphics, INK[hint]
  g.setColor(ink[1], ink[2], ink[3], 1)
  if hint == "none" then
    g.setLineWidth(2); g.line(x + 4, y, x + 11, y + 7); g.line(x + 11, y, x + 4, y + 7); g.setLineWidth(1)
  else
    local n, up = (hint == "ultra" or hint == "feeble") and 2 or 1, hint == "ultra" or hint == "super"
    for i = 0, n - 1 do
      local ax = x + (n == 1 and 4 or 0) + i * 8
      if up then g.polygon("fill", ax, y + 7, ax + 7, y + 7, ax + 3.5, y) else g.polygon("fill", ax, y, ax + 7, y, ax + 3.5, y + 7) end
    end
  end
  g.setColor(1, 1, 1, 1)
end

local WORD = { ultra = "Super effective x4", super = "Super effective", weak = "Not very effective", feeble = "Barely effective", none = "No effect" }

--- Type, kind, power, accuracy and what the move does, over the whole bottom strip.
function M.page(battle, move, s)
  local def = battle.data.moves[move.id]
  if not def then return end
  local TypeChart = require("src.battle.TypeChart")
  local S = require("src.ui.ArStyle")
  local colour = S.typeColour(def.type)
  local x, y, w, h = s.tx * 8, s.ty * 8, 240, s.th * 8
  S.card(S.CARD, S.EDGE, x, y, w, h, 3)
  S.panel(colour, x + 2, y + 2, w - 4, 15, 2); S.rect(S.WHITE, x + 4, y + 2, w - 8, 1, 0.35)
  local category = tostring(def.category or TypeChart.category(def.type) or ""):lower()
  local acc = (def.accuracy or 0) > 0 and def.accuracy <= 100 and tostring(def.accuracy) or "-"
  local power = (def.power or 0) > 1 and tostring(def.power) or "-"
  local hint = require("src.world.ArQol").moveHint(battle, move)
  S.small(function()
    S.light(tostring(def.name or move.id), x + 7, y + 3, colour)
    local stats = ("Power %s   Acc. %s"):format(power, acc)
    S.light(stats, x + w - 8 - Font.width(stats), y + 3, colour)
    -- how much of the description there is room for decides whether the last line carries the hint
    local text = tostring(def.description or ""):gsub("%s+", " ")
    for i, line in ipairs(require("src.ui.ArJournal").wrap(text, 226)) do
      if i <= 2 then S.dark(line, x + 7, y + 17 + (i - 1) * 11) end
    end
  end)
  -- (above the strip, so the two lines of description keep their room)
  local cx = x + 3
  cx = cx + S.chip(tostring(TypeChart.displayName(def.type)):lower():gsub("^%l", string.upper), colour, cx, y - 14) + 2
  if category ~= "" then cx = cx + S.chip((category:gsub("^%l", string.upper)), S.CATEGORY[category] or S.CATEGORY.status, cx, y - 14) + 2 end
  if hint then local ink = INK[hint]; S.chip(WORD[hint], ink, cx, y - 14) end
  love.graphics.setColor(1, 1, 1, 1)
end

--- The buttons that do something here, on a small strip over the message box: L in the move list, R on the action menu.
function M.buttons(battle, s, moves)
  local Qol, S = require("src.world.ArQol"), require("src.ui.ArStyle")
  if not Qol.active() then return end
  if moves then S.button("L", "Move info", s.tx * 8 + 2, s.ty * 8 - 16)
  else
    local ball = Qol.quickBall(battle)
    if ball then
      local def = battle.data.items[ball]
      S.button("R", ("%s x%d"):format(def and def.name or ball, battle.game.save.inventory[ball] or 0), s.tx * 8 + 2, s.ty * 8 - 16)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
