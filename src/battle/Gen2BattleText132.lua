-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 132: THE STATUS LINES BY THE CARTRIDGE.
--
-- src/battle/Status.lua prints the status lines in one English shared by Red
-- and Gold.  On a Gen 2 cartridge three of them were not the ROM's at all --
-- "paralyzed! It may not attack!" (Gold / Crystal / Prism say "Maybe it
-- can't attack!"), "snapped out of confusion!" ("confused no more!"), "hurt
-- by the burn!" ("hurt by its burn!") -- and Polished Crystal rewords most
-- of them ("X is paralyzed! It might not attack!", "X is fully paralyzed!",
-- "X is hurt by poison!" ...).  Each line the port prints is matched here and
-- swapped for the cartridge's own text of that name (read off the ROM at
-- import, field.gen2RomTables.statusText132), {USER} / {TARGET} filled with
-- the same name.  A cartridge
-- whose cache lacks the text keeps the port's line.  Hooked where
-- BattleState starts a message, as Black and White's Gen5BattleText is.
-- Nothing here holds cartridge data: the left column is the port's own
-- strings, the right the ROM labels they stand for.
local M = {}

-- { port pattern (one capture: the name), ROM text label, the token the name fills }
M.RULES = {
  { "^(.-)\nwoke up!$", "WokeUpText", "USER" },
  { "^(.-)\nis fast asleep!$", "FastAsleepText", "USER" },
  { "^(.-)\nfell asleep!$", "FellAsleepText", "TARGET" },
  { "^(.-)\nwas defrosted!$", "WasDefrostedText", "USER" },
  { "^(.-)\nis frozen solid!$", "FrozenSolidText", "USER" },
  { "^(.-)\nwas frozen solid!$", "WasFrozenText", "TARGET" },
  { "^(.-)'s\nbadly poisoned!$", "BadlyPoisonedText", "TARGET" },
  { "^(.-)\nwas poisoned!$", "WasPoisonedText", "TARGET" },
  { "^(.-)\nwas burned!$", "WasBurnedText", "TARGET" },
  { "^(.-)'s\nfully paralyzed!$", "FullyParalyzedText", "USER" },
  { "^(.-)'s\nparalyzed! It may\nnot attack!$", "ParalyzedText", "TARGET" },
  { "^(.-)\nflinched!$", "FlinchedText", "USER" },
  { "^(.-)'s\ndisabled no more!$", "DisabledNoMoreText", "USER" },
  { "^(.-)\nsnapped out of\nconfusion!$", "ConfusedNoMoreText", "USER" },
  { "^(.-)\nis confused!$", "IsConfusedText", "USER" },
  { "^LEECH SEED saps\n(.-)!$", "LeechSeedSapsText", "USER" },
  { "^(.-)'s\nhurt by poison!$", "HurtByPoisonText", "USER" },
  { "^(.-)'s\nhurt by the burn!$", "HurtByBurnText", "USER" },
}

local function gen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

-- the cartridge's line for a port line, or the line unchanged
function M.translate(battle, text, force)
  if type(text) ~= "string" or text == "" then return text end
  if not (force or gen2()) then return text end
  -- field.gen2RomTables.statusText132 (src/import/Gen2Parity132.lua): the
  -- lines with their {USER} / {TARGET} kept (data.text drops them at load)
  local data = battle and battle.data
  local f = type(data) == "table" and data.field
  local T = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.statusText132 or nil
  if type(T) ~= "table" then return text end
  for _, r in ipairs(M.RULES) do
    local name = text:match(r[1])
    if name and name ~= "" and not name:find("\n") then
      local rom = T[r[2]]
      if type(rom) == "string" and rom:find("{" .. r[3] .. "}", 1, true) then
        local out = rom:gsub("{" .. r[3] .. "}", function() return name end)
        -- the ROM's para (\012) inside a battle line reads as a scroll
        out = out:gsub("\012", "\v")
        return out
      end
      return text
    end
  end
  return text
end

return M
