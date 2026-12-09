-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 143: WINLOSSTEXT'S SECOND LINE.
--
-- `winlosstext <win>, <loss>` stored both pointers (ctx.g2LossText) and the
-- port only ever used the first.  LostBattle decides when the second prints:
--   Gold / Silver / Crystal / Prism -- only in a BATTLETYPE_CANLOSE battle
--     (`loadvar` wBattleType first, the Cherrygrove rival): the trainer slides
--     back in, says it, and the battle returns to the script -- no blackout;
--   Polished Crystal -- any trainer battle whose loss pointer is set: the
--     trainer says it, then a can-lose battle returns and any other blacks
--     out as usual.
-- The rule and the can-lose value are read off LostBattle
-- (field.gen2RomTables.lossRule143, src/import/Gen2Parity143.lua); without
-- them nothing changes.  Nothing here holds cartridge data.
local M = {}

function M.rule(game)
  local f = game and game.data and game.data.field
  local R = f and f.gen2RomTables and f.gen2RomTables.lossRule143
  return type(R) == "table" and R or nil
end

-- the start_battle opts for a scripted trainer battle
function M.opts(ctx, battleType, resolve)
  local out = {}
  local R = M.rule(ctx and ctx.game)
  local loss = ctx and ctx.g2LossText
  if ctx then ctx.g2LossText = nil end
  if not R then return out end
  out.canLose = (battleType ~= nil and tonumber(battleType) == tonumber(R.canLose)) or nil
  if loss and (out.canLose or R.always) then
    local ok, t = pcall(resolve, ctx, loss)
    if ok and type(t) == "string" and t ~= "" then out.lossText = t end
  end
  return out
end

return M
