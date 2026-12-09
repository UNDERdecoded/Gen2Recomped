-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 147: WHERE EACH YES/NO BOX SITS.
--
-- Every YES/NO a Gen 2 screen opened without its own spot fell back to the
-- port's shared box (Theme.choiceBox: 7x6 at 13,7).  The cartridges' is 6x5
-- at 14,7 -- YesNoBox's `ld bc`, used by Script_yesorno (the nurse, every
-- script question), the mart's price check, LearnMove, the nickname offer,
-- the PC's toss ...  A few callers hand PlaceYesNoBox their own spot:
-- AskUseNextPokemon / OfferSwitch (1,7 over the battle box on Gold / Silver /
-- Crystal / Prism; Polished asks through YesNoBox), the slots' play-again
-- (14,12), the Bill's PC release (14,11), the save question (0,7 -- round
-- 146).  All of it is field.gen2RomTables.yesNo147
-- (src/import/Gen2Parity147.lua); a game without the table keeps the theme's
-- box.  Nothing here holds cartridge data.
local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.yesNo147
  return type(T) == "table" and type(T.box) == "table" and T or nil
end

-- the box a caller (a pret routine name) opens; the shared one without it
function M.box(game, caller)
  local T = M.tables(game)
  if not T then return nil end
  local B = T.box
  local c = caller and T.callers and T.callers[caller]
  return { tx = c and c.x or B.x, ty = c and c.y or B.y, tw = B.w, th = B.h }
end

local function isBattle(state)
  local BS = package.loaded["src.battle.BattleState"]
  if type(BS) ~= "table" or type(state) ~= "table" then return false end
  -- the instance's class, then the classes it inherits from
  local mt = getmetatable(state)
  for _ = 1, 6 do
    if type(mt) ~= "table" then return false end
    if mt == BS or rawget(mt, "__index") == BS then return true end
    mt = getmetatable(mt)
  end
  return false
end
M._isBattle = isBattle

-- ChoiceBox.new's seam: the defaults for a box opened without its own spot.
-- Over the battle screen the two questions are OfferSwitch (a queued
-- question line) and AskUseNextPokemon.
function M.place(game, opts)
  if not M.tables(game) then return nil end
  local caller = opts and opts.yesNo147
  if not caller then
    local top = game and game.stack and game.stack.top and game.stack:top()
    if isBattle(top) then
      local cur = top.current
      caller = (cur and cur.yesNo147) or ((cur and cur.choice) and "OfferSwitch") or "AskUseNextPokemon"
    end
  end
  local b = M.box(game, caller)
  -- r148: Polished's GetYesNoBoxPosition steps the box left while the
  -- Pokegear is up (wInPokegear) -- src/import/Gen2Parity148.lua yesNo148
  if b and not caller then
    local f = game and game.data and game.data.field
    local Y = f and f.gen2RomTables and f.gen2RomTables.yesNo148
    if type(Y) == "table" and tonumber(Y.pokegearDx) and M.inPokegear(game) then b.tx = b.tx + Y.pokegearDx end
  end
  return b
end

-- the Pokegear is open somewhere under the box
function M.inPokegear(game)
  local PG = package.loaded["src.ui.PokegearMenu"]
  local st = game and game.stack and game.stack.states
  if type(PG) ~= "table" or type(st) ~= "table" then return false end
  for _, s in ipairs(st) do if getmetatable(s) == PG then return true end end
  return false
end

return M
