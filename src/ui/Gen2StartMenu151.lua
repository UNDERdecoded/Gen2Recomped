-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 151: the START menu as the cartridge builds it
-- (engine/menus/start_menu.asm), on Gold, Silver, Crystal and Polished.
--
--   ROWS     each of the app's rows that is one of the cartridge's takes the
--            cartridge's own string (StartMenu.Items: "PACK" where the app
--            said ITEM, Polished's mixed-case names), in .SetUpMenuItems'
--            order (POKéGEAR after PACK, not after the DEX).  The app's own
--            rows (online, version, mods, LINK, back-to-title) follow the
--            cartridge's, and the cartridge's EXIT -- which only closes the
--            menu -- is the last row, as on the cartridge.
--   ACCOUNT  MENU ACCOUNT (wOptions2 bit 0, on in DefaultOptions): while the
--            menu waits for input ._DrawMenuAccount clears a box at the
--            bottom left (ClearBox, no frame; TextboxPalette colours it) and
--            .PrintMenuAccount prints the row's two-line description in it.
--            The app's own rows have none, so the box stays blank on them.
--            save.menuAccountOff151 turns it off (the option row, OPTIONS).
--
-- PARTY     the party menu's option rows take MonMenuOptionStrings' names.
--
-- Everything cartridge-derived is field.gen2RomTables.startMenu151
-- (src/import/Gen2Parity151.lua); nothing here holds cartridge data.
local M = {}

local function rules(game)
  local data = game and game.data
  local f = data and data.field
  local t = f and f.gen2RomTables
  local R = t and t.startMenu151
  if not (R and R.labels) then return nil end
  return R
end
M.rules = rules

-- STARTMENUITEM_* (constants/menu_constants.asm): the slot each app row is
local DEX, MON, PACK, STATUS, SAVE, OPTION, EXIT, GEAR, QUIT = 0, 1, 2, 3, 4, 5, 6, 7, 8

-- a string the app can print: not a RAM token, and not one whose ligature
-- tiles the importer decoded as the contraction glyphs ('d 'l ...) --
-- Polished's "Pokégear" -- which no START / party row contains
local function usable(s)
  return type(s) == "string" and s ~= "" and not s:find("[<{']")
end

function M.rows(game, items, inContest)
  local R = rules(game)
  if not (R and type(items) == "table") then return items end
  local Strings = require("src.core.Strings")
  local name = game.save and game.save.player and game.save.player.name
  local slotOf = {
    [Strings("POKéDEX")] = DEX, [Strings("POKéMON")] = MON, [Strings("ITEM")] = PACK,
    [Strings("SAVE")] = SAVE, [Strings("OPTION")] = OPTION, [Strings("POKéGEAR")] = GEAR,
  }
  if inContest then slotOf[Strings("QUIT")] = QUIT slotOf[Strings("EXIT")] = EXIT end
  local rank = {}
  for i, slot in ipairs(R.order or {}) do rank[slot] = rank[slot] or i end
  local rom, extra, exit = {}, {}, nil
  for _, it in ipairs(items) do
    local slot = slotOf[it.label]
    if slot == nil and name and it.label == name then slot = STATUS end
    if slot ~= nil then
      it.romSlot151 = slot
      if slot ~= STATUS and usable(R.labels[slot]) then it.label = R.labels[slot] end
      it.desc151 = R.descs and R.descs[slot] or nil
      if slot == EXIT then exit = it else rom[#rom + 1] = it end
    else
      extra[#extra + 1] = it
    end
  end
  table.sort(rom, function(a, b)
    local ra, rb = rank[a.romSlot151] or 99, rank[b.romSlot151] or 99
    if ra ~= rb then return ra < rb end
    return a.romSlot151 < b.romSlot151
  end)
  if not exit and usable(R.labels[EXIT]) then
    -- StartMenu_Exit: the menu closes (the generic Menu pops itself on a pick)
    exit = { label = R.labels[EXIT], romSlot151 = EXIT, desc151 = R.descs and R.descs[EXIT] or nil, onSelect = function() end }
  end
  local out = {}
  for _, it in ipairs(rom) do out[#out + 1] = it end
  for _, it in ipairs(extra) do out[#out + 1] = it end
  if exit then out[#out + 1] = exit end
  return out
end

-- the party menu's STATS / SWITCH / ITEM / CANCEL rows: MonMenuOptionStrings
-- (field.gen2RomTables.monMenu151) -- the app said QUIT where every cartridge
-- says CANCEL, and upper case where Prism and Polished do not
local MON_ACTION = { stats = "stats", switch = "switch", item = "item", quit = "cancel" }
function M.monRows(game, items)
  local data = game and game.data
  local t = data and data.field and data.field.gen2RomTables
  local R = t and t.monMenu151
  if not (R and type(items) == "table") then return end
  for _, it in ipairs(items) do
    local key = MON_ACTION[it.action]
    if key and usable(R[key]) then it.label = R[key] end
  end
end

function M.accountOn(game)
  return not (game.save and game.save.menuAccountOff151)
end

function M.decorate(game, menu)
  local R = rules(game)
  local A = R and R.account
  if not (A and R.descs and menu) or not M.accountOn(game) then return end
  local Font = require("src.render.Font")
  local baseDraw = menu.draw
  menu.draw = function(self)
    baseDraw(self)
    local b = A.box
    -- ClearBox: cleared to the blank tile, no frame; drawn over the field but
    -- kept off the menu's own frame when the app's box is wider
    local w = b[3]
    if self.tx and b[1] + w > self.tx then w = math.max(0, self.tx - b[1]) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", b[1] * 8, b[2] * 8, w * 8, b[4] * 8)
    local it = self.items and self.items[self.index]
    local d = it and it.desc151
    if type(d) == "string" then
      love.graphics.setColor(0, 0, 0, 1)
      local y = A.at[2]
      -- <PKMN> ("Party <PKMN> status") is the battle menu's two-tile glyph
      local f = game.data and game.data.field
      local codes = f and type(f.gen2BattleMenuMon) == "table" and #f.gen2BattleMenuMon > 0
        and f.gen2BattleMenuMon or { 0xE1, 0xE2 }
      for line in (d .. "\n"):gmatch("(.-)\n") do
        local x = A.at[1] * 8
        for text, tok in (line .. "{END}"):gmatch("(.-)(%b{})") do
          if text ~= "" then Font.draw(text, x, y * 8) x = x + Font.width(text) end
          if tok == "{PKMN}" then
            for i = 1, #codes do Font.drawCode(codes[i], x, y * 8) x = x + 8 end
          end
        end
        y = y + 2 -- "next": two rows down (NextLineChar)
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
end

return M
