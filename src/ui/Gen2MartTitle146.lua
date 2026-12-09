-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GOLD / SILVER / CRYSTAL, ROUND 146: NO "BUY" IN THE CORNER.
--
-- ListMenu prints its title top-left, and every buy list is titled "BUY" --
-- which Gold, Silver and Crystal never draw: BuyMenuLoop places the money box
-- (PlaceMoneyTopRight) and the list MenuHeader_Buy describes, whose menu data
-- carries no title, and nothing else.  Prism's corner is its "Pack x" box
-- (src/ui/Gen2MartTop144.lua) and Polished draws its own screen (r137), so
-- this answers only for the three cartridges, and only once the import has
-- read their MenuHeader_Buy (field.gen2RomTables.martDesc145) -- a cache
-- without it keeps the old title.  Nothing here holds cartridge data.
local M = {}

local GSC = { gold = true, silver = true, crystal = true }

-- true when the title must not be drawn
function M.suppress(list)
  if not (list and list.title == "BUY" and list.dialogue) then return false end
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.get and GSC[GV.get()]) then return false end
  local game = list.game
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.martDesc145
  return type(T) == "table" and T.desc == true
end

return M
