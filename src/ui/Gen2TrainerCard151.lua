-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 151: the trainer card's pages answer the joypad the way the
-- cartridge's TrainerCard_PageN_Joypad does (engine/menus/trainer_card.asm).
-- On Gold / Silver / Crystal page 1 goes to the badges on A or RIGHT (the app
-- closed the card on A), the badge page closes on A and goes back on LEFT,
-- and RIGHT does nothing there -- .KantoBadgeCheck is unreferenced, so the
-- Kanto page is never reached.  Polished reaches it behind its own badge test.
-- B closes the card on every page (TrainerCard's loop), as before.
--
-- The rules are field.gen2RomTables.trainerCard151 (src/import/
-- Gen2Parity151.lua); nothing here holds cartridge data.  The joypad bits are
-- the Game Boy's hJoyLast layout (A 1, B 2, SELECT 4, START 8, RIGHT $10,
-- LEFT $20, UP $40, DOWN $80) -- hardware, not cartridge data.
local M = {}

local BITS = { a = 0x01, b = 0x02, select = 0x04, start = 0x08, right = 0x10, left = 0x20, up = 0x40, down = 0x80 }

local function rules(game)
  local data = game and game.data
  local t = data and data.field and data.field.gen2RomTables
  local R = t and t.trainerCard151
  return R and R.pages and R or nil
end
M.rules = rules

local function band(a, b)
  local r, bit = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + bit end
    a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
  end
  return r
end

local function hasKanto(game)
  local Badges = require("src.inventory.Badges")
  local list = Badges.list(game.data)
  for i = 9, #list do
    if Badges.has(game.save, list[i]) then return true end
  end
  return false
end

-- true when the card's input was handled here
function M.update(card)
  local game = card and card.game
  local R = rules(game)
  if not (R and card.gen2) then return false end
  local list = require("src.inventory.Badges").list(game.data)
  if #list > 16 then return false end
  local input = game.input
  if input:wasPressed("b") then return false end -- the card's own B: close
  local pressed = 0
  for k, bit in pairs(BITS) do if input:wasPressed(k) then pressed = pressed + bit end end
  if pressed == 0 then return true end
  for _, r in ipairs(R.pages[card.page or 0] or {}) do
    if band(r.mask or 0, pressed) ~= 0 then
      local to = r.to
      if r.needsKanto and not hasKanto(game) then to = r.otherwise end
      if to == "quit" then
        game.stack:pop()
        if card.onCancel then card.onCancel() end
      elseif type(to) == "number" then
        card.page = to
      end
      return true
    end
  end
  return true
end

return M
