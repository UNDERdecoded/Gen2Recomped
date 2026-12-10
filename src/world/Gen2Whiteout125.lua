-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 125: A BLACKOUT LANDS WHERE THE CARTRIDGE SAYS.
--
-- Reported from play (Prism, a lost trainer battle on ROUTE_3_4): the screen
-- faded and the game died in MapLoader with "unknown map: NEW_BARK_TOWN".
-- Prism has no New Bark Town.  The heal point came from the Gen2Online mod
-- (mods/gen2recomped-online, installed by hand), which wraps SaveData.newGame
-- and writes lastHeal / lastOutdoor = NEW_BARK_TOWN (14,8) on EVERY Gen 2
-- cartridge.  The NEW GAME screen repairs that (src/core/Gen2StartGuard.lua)
-- but every other way a save is born -- the mod's own online-account path,
-- a save built by a tool -- kept it, and the first whiteout tried to load it.
--
-- What the cartridge does (GetWhiteoutSpawn, the same three lines on Gold,
-- Silver, Crystal, Polished Crystal and Prism): look wLastSpawnMap up in
-- SpawnPoints; when it is not a spawn point, use spawn 0 (SPAWN_HOME) -- the
-- new-game start the importer already reads out of SpawnPoints into
-- field.boot.  wLastSpawnMap only ever changes when the player steps out of
-- a Pokemon Center (OverworldState:noteGen2Spawn), so:
--
--   * a heal point naming a map this cartridge does not have is spawn 0;
--   * the mod's fixed New Bark cell is spawn 0 too, unless it IS one of the
--     ROM's spawn points (map_scripts.spawns.points) -- no Gen 2 cartridge
--     has New Bark (14,8) as one, so a fresh Gold save no longer wakes up
--     outside instead of in the bedroom the ROM names.
--
-- Anything else -- a Pokemon Center town the player walked out of, a
-- warp the scripts set -- is left alone.  Not Gen 2: nothing here runs.
-- Nothing here holds cartridge data.
local M = {}

M.MOD_CELL = { map = "NEW_BARK_TOWN", x = 14, y = 8 }

local function isGen2()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.isGen2 and GV.isGen2() or false
end

local function known(data, id)
  return type(id) == "string" and type(data) == "table" and type(data.maps) == "table" and data.maps[id] ~= nil
end

-- the ROM's spawn 0: field.boot's start cell (SaveData.defaultHeal)
function M.spawnZero(data)
  local boot = type(data) == "table" and type(data.field) == "table" and data.field.boot or {}
  local SaveData = require("src.core.SaveData")
  local h = SaveData.defaultHeal(boot)
  return { map = h.map, x = h.x, y = h.y }
end

-- is `h` the mod's fixed cell and not a spawn point of this cartridge?
function M.isModCell(data, h)
  if type(h) ~= "table" then return false end
  local c = M.MOD_CELL
  if not (h.map == c.map and tonumber(h.x) == c.x and tonumber(h.y) == c.y) then return false end
  local ms = type(data) == "table" and data.map_scripts
  local pts = type(ms) == "table" and type(ms.spawns) == "table" and ms.spawns.points
  local p = type(pts) == "table" and pts[c.map]
  if p and tonumber(p.x) == c.x and tonumber(p.y) == c.y then return false end
  return true
end

-- the heal point a save should use, or nil when its own is fine.  Repairs
-- save.lastHeal (and an unknown lastOutdoor) in place.
function M.resolve(data, save, gen2)
  if gen2 == nil then gen2 = isGen2() end
  if not gen2 or type(save) ~= "table" then return nil end
  local h = save.lastHeal
  local fixed
  if type(h) == "table" and (not known(data, h.map) or M.isModCell(data, h)) then
    local z = M.spawnZero(data)
    if known(data, z.map) then
      fixed = z
      save.lastHeal = { map = z.map, x = z.x, y = z.y }
      pcall(function()
        require("src.core.Logger").info("gen2 whiteout: heal point %s (%s,%s) is not this cartridge's; using spawn 0 %s (%d,%d)",
          tostring(h.map), tostring(h.x), tostring(h.y), z.map, z.x or 0, z.y or 0)
      end)
    end
  end
  local o = save.lastOutdoor
  if type(o) == "table" and not known(data, o.id or o.map) then
    local z = fixed or M.spawnZero(data)
    if known(data, z.map) then save.lastOutdoor = { id = z.map, x = z.x, y = z.y } end
  end
  return fixed
end

-- OverworldState:healPoint's hook
function M.heal(game)
  if not (game and game.save) then return nil end
  return M.resolve(game.data, game.save)
end

return M
