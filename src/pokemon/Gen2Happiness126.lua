-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 126: THE HAPPINESS A POKéMON STARTS WITH, BY ITS OWN ROM.
--
-- The port gave every new Gen 2 mon Evolution.BASE_HAPPINESS (a constant
-- typed from the disassembly), set a hatchling to a typed 120 and a traded-in
-- mon to the same constant.  The cartridge says each of them in code
-- (field.gen2RomTables.happy126, src/import/Gen2Parity126.lua):
--
--   base     GeneratePartyMonStats / TryAddMonToParty's store -- every mon
--            made for the player: a gift, a catch, a script's givepoke, an
--            NPC trade's new mon;
--   trainer  Polished's third arm of that pick: a trainer's party mon (the
--            trainer data's own happiness byte, when it has one, still wins);
--   hatch    HatchEggs' `ld [hl], n`;
--   traded   AddTempmonToParty's reset -- the link trade's receive.
--
-- Off Gen 2, or a cache imported before happy126: nil, and every caller
-- keeps its previous value.  Nothing here holds cartridge data.
local M = {}

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

function M.tables(data)
  if not data then
    local G = package.loaded["src.core.Game"]
    data = (type(G) == "table" and G.data) or package.loaded["src.core.Data"]
  end
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t.happy126 or nil
end

local function value(data, key)
  if not isGen2() then return nil end
  local t = M.tables(data)
  return t and tonumber(t[key]) or nil
end

function M.base(data) return value(data, "base") end
function M.hatch(data) return value(data, "hatch") end
function M.traded(data) return value(data, "traded") end
-- only a cartridge whose pick has a trainer arm answers (Polished)
function M.trainer(data) return value(data, "trainer") end

-- the link trade's receive (TradeSession:apply): AddTempmonToParty's reset
function M.onTraded(game, mon)
  if type(mon) ~= "table" or mon.isEgg then return end
  local v = M.traded(game and game.data)
  if v then mon.happiness = v end
end

return M
