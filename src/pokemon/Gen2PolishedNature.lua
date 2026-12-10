-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S NATURES.
--
-- The hack keeps a nature in the low five bits of every mon's personality
-- byte (MON_NATURE) and CalcPkmnStatC (14:$4dda) ends every stat but HP with
--
--     stat = stat * GetNatureStatMultiplier(nature, c) / 10
--
-- GetNatureStatMultiplier (14:$4ef2), c = 1 HP .. 6 Sp.Def in the hack's
-- order (HP, Atk, Def, Spe, SAt, SDf):
--   * HP, or nature $19 (GetNature answers $19 with the natures option off):
--     10, neutral;
--   * otherwise the bonus stat is c = nature / 5 + 2 and the penalty stat
--     c = nature % 5 + 2; the penalty is tested first, and a nature whose
--     bonus and penalty land on the same stat (Hardy, Docile, Serious,
--     Bashful, Quirky) is neutral; bonus 11, penalty 9.
--
-- TryAddMonToParty (03:$5840) draws the nature with RandomRange(25) for every
-- mon it builds.  The port keeps it as `mon.pcNature` (0..24) so Crystal,
-- Gold and Silver mons -- which never carry one -- never reach this file, and
-- `active()` refuses on any other cartridge as well.

local M = {}

-- the stat keys in the hack's c = 2..6 order
M.KEYS = { "attack", "defense", "speed", "spatk", "spdef" }

function M.active()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV and GV.get and GV.get() == "polishedcrystal" or false
end

-- multiplier (9, 10 or 11) for stat c (1 = HP .. 6 = Sp.Def)
function M.multiplier(nature, c)
  nature = tonumber(nature)
  if c == 1 or nature == nil or nature < 0 or nature >= 25 then return 10 end
  local bonus = math.floor(nature / 5) + 2
  local penalty = nature % 5 + 2
  if c == penalty then
    if c == bonus then return 10 end
    return 9
  end
  if c == bonus then return 11 end
  return 10
end

-- applies the nature to a finished Gen 2 stat block, in place
function M.apply(stats, nature)
  if type(stats) ~= "table" or tonumber(nature) == nil or not M.active() then return stats end
  for i, key in ipairs(M.KEYS) do
    local v = tonumber(stats[key])
    if v then
      stats[key] = math.floor(v * M.multiplier(nature, i + 1) / 10)
    end
  end
  -- the Gen 1 alias the older screens read
  if stats.spatk then stats.special = stats.spatk end
  return stats
end

-- RandomRange(25)
function M.roll(rng)
  rng = rng or love.math.random
  return rng(0, 24)
end

return M
