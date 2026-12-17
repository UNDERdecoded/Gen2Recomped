-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 143: THE PARTY MENU WHERE THE CARTRIDGE PUTS IT.
--
-- PartyMenu drew every Gen 2 party on Red's grid (name and level on the top
-- row, HP bar from tile 5 and the numbers from tile 13 under it, the message
-- box from row 12).  Gold / Silver / Crystal / Prism / Polished all lay the
-- screen out with WritePartyMenuTilemap instead: each mon two rows from row
-- 1, the name at (3, 1) with the HP numbers at (13, 1) on the same row, the
-- HP bar at (11, 2) under them, the level and status left of the bar, and a
-- two-line box at row 14.  Polished adds the gender at (10, 2), prints the
-- slash with its own tile, and on the Battle Tower / Factory picker swaps the
-- HP cells for BT_CheckEnterState's Able / Banned / First / Second / Third /
-- Last foe (the BTLTower quality list).
--
-- Every cell, the slash tile, the quality lists, the box and the strings are
-- read off the ROM (field.gen2RomTables.party143, src/import/Gen2Parity143.lua);
-- without them PartyMenu keeps its old grid.  The digit widths (PrintNum's
-- two-byte, three-digit HP) and the <LV> tile id the port's HUD sheet uses
-- are code constants.  Nothing here holds cartridge data.
local Font = require("src.render.Font")
local Strings = require("src.core.Strings")
local Theme = require("src.ui.Theme")

local M = {}

-- the jumptable index -> cell key (pret order; Gen2Parity143 records ids)
local function keysOf(L, list)
  local byId = {}
  for k, id in pairs(L.ids or {}) do byId[id] = k end
  local out = {}
  for _, id in ipairs(list or {}) do
    local k = byId[id]
    if k and L.cells[k] then out[#out + 1] = k end
  end
  return out
end

function M.layout(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local L = f and f.gen2RomTables and f.gen2RomTables.party143
  if type(L) ~= "table" or type(L.cells) ~= "table" then return nil end
  local c = L.cells
  if not (c.names and c.hpbar and c.hpdigits) then return nil end
  return L
end

-- which cells this menu prints, in the cartridge's order
function M.qualities(menu, L)
  if menu.tmhm then
    local k = keysOf(L, L.tmhmList)
    if #k > 0 then return k end
    return { "names", "level", "status" }
  end
  if menu.btState and L.btList then return keysOf(L, L.btList) end
  local k = keysOf(L, L.default)
  if #k > 0 then return k end
  return { "names", "hpbar", "hpdigits", "level", "status" }
end

local function has(list, key)
  for _, k in ipairs(list) do if k == key then return true end end
  return false
end

-- the palette zones for this layout (PartyMenu:sgbPalettes' Gen 2 branch)
function M.zones(menu, game)
  local L = M.layout(game)
  if not L then return nil end
  local P = require("src.render.PaletteFX")
  local base = P.pal(game.data, "GREENBAR")
  if not base then return nil end
  local zones = { P.whole(base) }
  local n = L.cells.names
  zones[#zones + 1] = P.zone(false, 1, n.row, 2, n.row + 11)
  if has(M.qualities(menu, L), "hpbar") then
    local b = L.cells.hpbar
    local party = menu.party or (game.save and game.save.party) or {}
    for i, mon in ipairs(party) do
      local hp = mon.hp
      if menu.heal and menu.heal.mon == mon then hp = menu.heal.from end
      local bar = mon.stats and P.pal(game.data, P.barPalName(hp, mon.stats.hp))
      if bar then
        local row = b.row + (i - 1) * 2
        zones[#zones + 1] = P.zone(bar, b.col + 1, row, b.col + 1 + (tonumber(L.barTiles) or 6), row)
      end
    end
  end
  -- r144: the gender column's palette (Polished, src/ui/Gen2PartyGender144.lua)
  if has(M.qualities(menu, L), "gender") then
    local gz = require("src.ui.Gen2PartyGender144").zone(game, L)
    if gz then zones[#zones + 1] = gz end
  end
  return zones
end

-- the bottom line(s) this menu prints
local function message(menu)
  -- r145: the cartridge's PartyMenuStrings line (src/ui/Gen2PartyText145.lua)
  local okT, t145 = pcall(require("src.ui.Gen2PartyText145").message, menu)
  if okT and t145 then return t145 end
  if menu.swapFrom then return Strings("Move to where?") end
  if menu.softboiledFrom then return Strings("Use on which one?") end
  if menu.tmhm then
    return menu.game.data.text._PartyMenuUseTMText or Strings("Use TM on which\nPOKéMON?")
  end
  if menu.pickOnly then return menu.pickPrompt or Strings("Use on which one?") end
  return menu:bottomMessage()
end

local function drawLines(text, col, row)
  local lines = {}
  for line in (tostring(text) .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
  local top = row - (#lines - 1)
  for i, line in ipairs(lines) do Font.draw(line, col * 8, (top + i - 1) * 8) end
end

-- draws the whole screen; false when this game has no imported layout
function M.draw(menu, drawIcon)
  local game = menu.game
  local L = M.layout(game)
  if not L then return false end
  local data = game.data
  local HudTiles = require("src.render.HudTiles")
  local PaletteFX = require("src.render.PaletteFX")
  local Party = require("src.pokemon.Party")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.setColor(0, 0, 0, 1)
  local party = menu.party or game.save.party
  local cells = L.cells
  local quals = M.qualities(menu, L)
  local barZoned = PaletteFX.shader() ~= nil and PaletteFX.pal(data, "GREENBAR") ~= nil
  for i, mon in ipairs(party) do
    local def = data.pokemon[mon.species] or {}
    local dy = (i - 1) * 2
    local nameRow = cells.names.row + dy
    love.graphics.setColor(1, 1, 1, 1)
    if drawIcon then drawIcon(game, mon, 8, nameRow * 8, i == menu.index, menu.blink or 0) end
    love.graphics.setColor(0, 0, 0, 1)
    local egg = Party.isEgg(mon)
    for _, k in ipairs(quals) do
      local c = cells[k]
      local x, y = c.col * 8, (c.row + dy) * 8
      if k == "names" then
        -- r154: an egg is never shown by its species (the cartridge names
        -- every egg "EGG"; one placed without a nickname used to read
        -- TOTODILE)
        local nm = mon.nickname
        if egg and not nm then nm = ((data.field or {}).egg or {}).name or "EGG" end
        Font.draw(nm or def.name or "", x, y)
      elseif egg then -- PartyMenuCheckEgg: an EGG shows its name only
      elseif k == "hpbar" then
        local shown = mon
        if menu.heal and menu.heal.mon == mon then
          shown = { hp = math.floor(menu.heal.shown), stats = mon.stats }
        end
        love.graphics.setColor(1, 1, 1, 1)
        HudTiles.drawHPBar(data, c.col, c.row + dy, shown, nil, barZoned, tonumber(L.barTiles))
        love.graphics.setColor(0, 0, 0, 1)
      elseif k == "hpdigits" then
        local hp = mon.hp
        if menu.heal and menu.heal.mon == mon then hp = math.floor(menu.heal.shown) end
        Font.draw(("%3d"):format(hp), x, y)
        if L.slash then Font.drawCode(L.slash, x + 24, y) else Font.draw("/", x + 24, y) end
        Font.draw(("%3d"):format(mon.stats.hp), x + 32, y)
      elseif k == "level" then
        if mon.level < 100 then
          HudTiles.tile(0x6E, x, y) -- <LV>
          Font.draw(tostring(mon.level), x + 8, y)
        else
          Font.draw(tostring(mon.level), x, y)
        end
      elseif k == "status" then
        if mon.hp <= 0 then Font.draw(Strings("FNT"), x, y)
        elseif mon.status then Font.draw(mon.status, x, y) end
      elseif k == "gender" then
        local g = require("src.pokemon.Pokemon").genderOf(data, mon)
        -- r144: Polished's own $5F / $60 tiles (src/ui/Gen2PartyGender144.lua)
        if require("src.ui.Gen2PartyGender144").draw(data, L, g, x, y) then
        elseif g == "male" then Font.draw("\226\153\130", x, y)
        elseif g == "female" then Font.draw("\226\153\128", x, y) end
      elseif k == "bt" and menu.btState then
        local st = menu.btState(i, mon)
        local s = L.btStrings and L.btStrings[st]
        if s then Font.draw(s, x, y) end
      elseif k == "tmhm" and menu.tmhm then
        local can = false
        for _, m in ipairs(def.tmhm or {}) do if m == menu.tmhm.move then can = true break end end
        Font.draw(can and Strings("ABLE") or Strings("NOT ABLE"), x, y)
      end
    end
    if i == menu.index then Font.drawCode(Theme.cursor, 0, nameRow * 8) end
    if i == menu.swapFrom or i == menu.softboiledFrom or i == menu.hollow143 then
      Font.drawCode(Theme.cursorHollow, 0, nameRow * 8)
    end
  end
  -- the message box and its line (PlacePartyMenuText)
  local box, line = L.box, L.line or { col = 1, row = 16 }
  if box then
    Font.drawBox(box.col, box.row, box.cols + 2, box.rows + 2)
    love.graphics.setColor(0, 0, 0, 1)
  end
  if #party == 0 then
    drawLines(Strings("No POKéMON!"), line.col, line.row)
  else
    local msg = message(menu)
    if type(msg) == "table" then
      Font.draw(msg.text or "", line.col * 8, line.row * 8)
      local w = #Font.split(msg.text or "") * 8
      for ci, code in ipairs(msg.codes or {}) do Font.drawCode(code, line.col * 8 + w + (ci - 1) * 8, line.row * 8) end
    elseif msg then
      drawLines(msg, line.col, line.row)
    end
  end
  if menu.submenu then
    local n = #menu.subItems
    -- r154: MonSubmenu's own box (monMenuBox154: columns 6-19 on all five
    -- cartridges, labels two in / two down, rows two apart)
    local B = data.field and data.field.gen2RomTables and data.field.gen2RomTables.monMenuBox154
    if type(B) == "table" and tonumber(B.left) and tonumber(B.right) then
      local bottom, step = tonumber(B.bottom) or 17, tonumber(B.step) or 2
      local top = bottom - step * (n + 1) + 1
      local dx, dy = tonumber(B.labelDx) or 2, tonumber(B.labelDy) or 2
      Font.drawBox(B.left, top, B.right - B.left + 1, bottom - top + 1)
      local y0 = (top + dy) * 8
      for si, entry in ipairs(menu.subItems) do Font.draw(entry.label, (B.left + dx) * 8, y0 + (si - 1) * step * 8) end
      Font.drawCode(Theme.cursor, (B.left + dx - 1) * 8, y0 + (menu.subIndex - 1) * step * 8)
    else
    Font.drawBox(9, 17 - n * 2 - 1, 11, n * 2 + 1)
    local y0 = (17 - n * 2) * 8
    for si, entry in ipairs(menu.subItems) do Font.draw(entry.label, 88, y0 + (si - 1) * 16) end
    Font.drawCode(Theme.cursor, 80, y0 + (menu.subIndex - 1) * 16)
    end
  end
  if menu.overlay then pcall(menu.overlay, menu) end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
