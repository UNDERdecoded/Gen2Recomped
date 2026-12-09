-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 121: the 12 / 24-hour clock is an OPTIONS row on the
-- cartridge.  Prism's paged OptionsMenu has a row on the bit PrintHoursMins
-- tests (OptionsMenu_Options: address + bit, two value strings); round 120
-- assumed a time-set screen and left save.prismClock12 with no way to set
-- it.  The row's label and values are field.gen2RomTables.clockOption121
-- (src/import/Gen2Parity121.lua), stored in save.prismClock12 -- the
-- cartridge keeps its options in the save, so the choice follows the save
-- (the START menu clock, src/ui/Gen2PrismStartBox120.lua, reads it).
local M = {}

local function rules(game)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "prism") then return nil end
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  local R = t and t.clockOption121
  if R and type(R.values) == "table" and #R.values >= 2 then return R end
  return nil
end
M.rules = rules

-- the row for src/ui/OptionsMenu.lua (nil on any other cartridge)
function M.optionRow(game, Strings)
  local R = rules(game)
  if not R then return nil end
  -- the ROM's own letters (Prism prints its option labels in mixed case)
  local label = tostring(R.label or Strings("CLOCK"))
  return {
    id = "prismClock12", label = label,
    value = function(g)
      local on = g.save and g.save.prismClock12
      return tostring(R.values[on and ((R.twelve or 1) + 1) or 1] or "")
    end,
    step = function(g)
      if not g.save then return false end
      g.save.prismClock12 = not g.save.prismClock12 or nil
      return true
    end,
  }
end

return M
