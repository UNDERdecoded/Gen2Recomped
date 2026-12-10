-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 132: THE CONTACT ABILITIES' ODDS.
--
-- Polished's Static / Poison Point / Flame Body (AfflictStatusAbility) and
-- Cute Charm roll BattleRandomRange and act below a threshold -- k in n,
-- field.gen2RomTables.contact132 (src/import/Gen2Parity132.lua) -- where the
-- port rolled Hoenn's one in three.  Wrapped around Abilities.onContact the
-- way Gen45Abilities wraps it; every other cartridge, and a cache without the
-- table, keeps the old answer.  Nothing here holds cartridge data.
local M = {}

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

function M.odds(kind)
  if not polished() then return nil end
  local okH, H = pcall(require, "src.battle.Gen2HackEffects131")
  local T = okH and H.tables(nil, "contact132") or nil
  local o = type(T) == "table" and T[kind] or nil
  if type(o) == "table" and tonumber(o.k) and tonumber(o.n) and o.n > 0 then return o end
  return nil
end

-- the act with the cartridge's odds (a percentage BattleState rolls)
function M.adjust(act)
  if type(act) ~= "table" then return act end
  local o
  if act.kind == "status" then o = M.odds("status")
  elseif act.kind == "infatuate" then o = M.odds("cuteCharm") end
  if o then act.pct, act.oneIn = o.k * 100 / o.n, nil end
  return act
end

function M.install(Abilities)
  local base = Abilities.onContact
  Abilities.onContact = function(defender, move)
    return M.adjust(base(defender, move))
  end
end

return M
