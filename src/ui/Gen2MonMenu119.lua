-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 119: the party menu's field moves are the cartridge's own
-- MonMenuOptions rows (field.gen2RomTables.fieldMoves, src/import/
-- Gen2RomTables119.lua), not Crystal's list.  Polished Crystal has no Sweet
-- Scent or Milk Drink row; Prism has no Waterfall, Whirlpool or Milk Drink
-- row -- the port offered all of them on every Gen 2 cartridge.  Without the
-- table (another generation, an older cache) the moves pass unchanged.
local M = {}

-- the move ids MonMenuOptions lists, or nil
function M.allowed(game)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.isGen2()) then return nil end
  local list = require("src.import.Gen2RomTables").get(game, "fieldMoves")
  if type(list) ~= "table" then return nil end
  local moves = game and game.data and game.data.moves
  if type(moves) ~= "table" then return nil end
  local byIndex = {}
  for id, def in pairs(moves) do
    if type(def) == "table" and tonumber(def.index) then byIndex[tonumber(def.index)] = def.id or id end
  end
  local out = {}
  for _, n in ipairs(list) do
    local id = byIndex[n]
    if id then out[id] = true end
  end
  return next(out) and out or nil
end

-- the mon's moves the menu may turn into field-move rows
function M.filter(game, moves)
  local ok, allowed = pcall(M.allowed, game)
  if not (ok and allowed) then return moves or {} end
  local out = {}
  for _, mv in ipairs(moves or {}) do
    if allowed[mv.id] then out[#out + 1] = mv end
  end
  return out
end

return M
