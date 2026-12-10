-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 141: THE HUD TILES ROUND 140 LEFT (field.gen2RomTables.hud141,
-- src/import/Gen2Parity141.lua).
--
--   enemyCaught  DrawEnemyHUD's caught-before ball (`call CheckCaughtMon /
--                jr z / ld hl, coord / ld [hl], n`) in a wild battle: no Gen 2
--                HUD the port drew had it (Polished keeps its own, Gen2Hud140)
--   covers /     DrawPlayerHUD's own fixed tiles (Prism: $74 at 9,11 where the
--   playerFixed  port drew Crystal's $6F corner; $73 / $5E at the bar's end),
--                skipping any on the HP bar's row (the bar overwrites them)
--   zones        Polished's BG attribute boxes (_CGB_FinishBattleScreenLayout)
--                as colour zones: its palette 2 (the foe's HP colours) over
--                the foe's HUD block, palette 3 (the player's) over rows 7-11,
--                palette 4 (exp / gender) on the exp row and the single tiles
--                -- the HP / XP boxes take their colours from the cartridge's
--                own boxes rather than the port's SGB bar zones
local HudTiles = require("src.render.HudTiles")

local M = {}

local function tables(data)
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.hud141
  return type(t) == "table" and t or nil
end
M.tables = tables

local function caughtBefore(battle, mon)
  local ok, caught = pcall(function()
    local dex = battle.game and battle.game.save and battle.game.save.pokedex
    local c = dex and (dex.caught or dex.owned)
    return type(c) == "table" and (c[mon.species] == true or c[mon.dexNumber or -1] == true)
  end)
  return ok and caught
end

function M.enemyCaught(battle)
  local T = tables(battle.data)
  local C = T and T.caught
  if not C or battle.kind == "trainer" or battle.kind == "link" then return false end
  local mon = battle.enemy and battle.enemy.mon
  if not (mon and caughtBefore(battle, mon)) then return false end
  love.graphics.setColor(1, 1, 1, 1)
  HudTiles.tile(C.code, C.x * 8, C.y * 8)
  return true
end

local function fixedTiles(battle)
  local T = tables(battle.data)
  local F = T and T.fixed
  if not (F and F.tiles) then return nil end
  return F
end

-- true when DrawPlayerHUD writes its own tile at (x, y)
function M.covers(battle, x, y)
  local F = fixedTiles(battle)
  if not F then return false end
  for _, t in ipairs(F.tiles) do
    if t.x == x and t.y == y and t.y ~= F.barRow then return true end
  end
  return false
end

function M.playerFixed(battle)
  local F = fixedTiles(battle)
  if not F then return false end
  love.graphics.setColor(1, 1, 1, 1)
  for _, t in ipairs(F.tiles) do
    if t.y ~= F.barRow then HudTiles.tile(t.code, t.x * 8, t.y * 8) end
  end
  return true
end

-- the cartridge's palette numbers as the port's battle zones: 2 = the foe's
-- HP-bar colours (port zone 1), 3 = the player's (port zone 0), 4 = exp /
-- gender (port zone 4).  The exp row comes first (BattleState's
-- gen2ExpZone takes the head) and again last so the box does not cover it.
local MAP = { [2] = 1, [3] = 0, [4] = 4 }
function M.zones(data)
  local T = tables(data)
  local A = T and T.attr
  if type(A) ~= "table" then return nil end
  local exp, boxes, singles = nil, {}, {}
  for _, b in ipairs(A) do
    local pal = MAP[b.pal]
    if pal then
      local z = { pal = pal, b.x, b.y, b.x + b.w - 1, b.y + b.h - 1 }
      if b.pal == 4 and b.w > 1 and b.h == 1 and not exp then exp = z
      elseif b.pal == 4 then singles[#singles + 1] = z
      else boxes[#boxes + 1] = z end
    end
  end
  if not exp then return nil end
  local out = { exp }
  for _, z in ipairs(boxes) do out[#out + 1] = z end
  out[#out + 1] = exp
  for _, z in ipairs(singles) do out[#out + 1] = z end
  return out
end

return M
