-- THE CARTRIDGE'S NEW-GAME START, KEPT ON GEN 2 HACKS.
--
-- The Gen2Online mod (mods/gen2recomped-online, installed by hand, not shipped)
-- wraps SaveData.newGame and, on every cart GameVersion calls Gen 2, rewrites
-- the fresh save's start to Johto's: player PLAYERS_HOUSE2_F (3,3), blackout
-- point and last outdoor map NEW_BARK_TOWN (14,8)  (its gen2_compat.lua
-- Compat.ensureGen2Start / defaultSpawn).  It was written for Gold, Silver and
-- Crystal, and on those the maps exist.  Pokemon Prism has neither map -- it
-- starts at INTRO_OUTSIDE, read out of the ROM's SpawnPoints by
-- RomExtractorGen2:extractField -- so:
--
--   * NEW GAME pushed the overworld at PLAYERS_HOUSE2_F and died in MapLoader
--     ("unknown map: PLAYERS_HOUSE2_F");
--   * a save built through that path carried lastHeal / lastOutdoor on
--     NEW_BARK_TOWN, which SaveData.validate quarantined on the next CONTINUE
--     and reported as "Location reset: NEW_BARK_TOWN ...".
--
-- Polished Crystal has both maps, so it loaded fine, but its blackout point
-- became New Bark (14,8) instead of the bedroom the cartridge's SPAWN_HOME
-- names.
--
-- Two entry points, both no-ops on Gold/Silver/Crystal (the carts the mod
-- claims) and on every other generation:
--
--   Guard.newGame(save, boot, data)  -- right after SaveData.newGame on the
--     NEW GAME path: a field the mod rewrote to one of its own fixed cells is
--     put back to what the engine computed from the cartridge.  A brand-new
--     save has nothing to lose.
--
--   Guard.repairLoaded(save, boot, data) -- on CONTINUE, before validation:
--     ONLY a field that still holds the mod's exact cell AND names a map this
--     dataset does not have is repaired, to the same cartridge default the
--     new game would have written.  That is the value validate would fall
--     back to anyway for lastHeal; doing it here keeps it silent and keeps
--     lastOutdoor instead of dropping it.  A field naming a real map, or any
--     other cell, is never touched -- a nurse, a fly point or a walk outdoors
--     has already replaced the mod's value with the player's own.

local GameVersion = require("src.core.GameVersion")
local Logger = require("src.core.Logger")

local Guard = {}

-- The carts the mod was written for: their start stays its business.
Guard.MOD_CLAIMED = { gold = true, silver = true, crystal = true }

-- The fixed cells Compat.defaultSpawn / Compat.defaultHeal write.
Guard.MOD_PLAYER_CELLS = {
  { map = "PLAYERS_HOUSE2_F", x = 3, y = 3 },
  { map = "PLAYERS_HOUSE1_F", x = 7, y = 4 },
  { map = "NEW_BARK_TOWN", x = 14, y = 8 },
}
Guard.MOD_HEAL_CELL = { map = "NEW_BARK_TOWN", x = 14, y = 8 }

local function known(data, id)
  local maps = type(data) == "table" and data.maps
  return type(id) == "string" and type(maps) == "table" and maps[id] ~= nil
end

local function sameCell(map, x, y, cell)
  return map == cell.map and tonumber(x) == cell.x and tonumber(y) == cell.y
end

local function isModPlayerCell(p)
  if type(p) ~= "table" then return false end
  for _, cell in ipairs(Guard.MOD_PLAYER_CELLS) do
    if sameCell(p.map, p.x, p.y, cell) then return true end
  end
  return false
end

local function isModHeal(h)
  return type(h) == "table" and sameCell(h.map, h.x, h.y, Guard.MOD_HEAL_CELL)
end

local function isModOutdoor(o)
  return type(o) == "table"
    and sameCell(o.id or o.map, o.x, o.y, Guard.MOD_HEAL_CELL)
end

-- Gen 2, not a cart the mod claims, and a cartridge start this dataset has.
function Guard.applies(boot, data, version)
  version = version or GameVersion.get()
  if not GameVersion.isGen2(version) then return false end
  if Guard.MOD_CLAIMED[tostring(version or ""):lower()] then return false end
  return type(boot) == "table" and known(data, boot.startMap)
end

-- What SaveData.newGame computes from the cartridge, without the mod.
local function cartStart(boot)
  local SaveData = require("src.core.SaveData")
  local heal = SaveData.defaultHeal(boot)
  return {
    map = boot.startMap, x = boot.startX or 0, y = boot.startY or 0,
    facing = boot.startFacing or "down",
    heal = { map = heal.map, x = heal.x, y = heal.y },
  }
end

function Guard.newGame(save, boot, data, version)
  if type(save) ~= "table" or not Guard.applies(boot, data, version) then
    return 0
  end
  local start, fixed = cartStart(boot), 0
  local p = save.player
  if type(p) == "table" and p.map ~= start.map and isModPlayerCell(p) then
    p.map, p.x, p.y, p.facing = start.map, start.x, start.y, start.facing
    fixed = fixed + 1
  end
  if isModHeal(save.lastHeal) and save.lastHeal.map ~= start.heal.map then
    save.lastHeal = { map = start.heal.map, x = start.heal.x, y = start.heal.y }
    fixed = fixed + 1
  end
  if isModOutdoor(save.lastOutdoor)
     and (save.lastOutdoor.id or save.lastOutdoor.map) ~= start.heal.map then
    save.lastOutdoor = { id = start.heal.map, x = start.heal.x, y = start.heal.y }
    fixed = fixed + 1
  end
  if fixed > 0 then
    Logger.info("gen2 start: kept the cartridge's new-game start %s (%d,%d); "
                .. "%d field(s) a mod had moved to New Bark were put back",
                start.map, start.x, start.y, fixed)
  end
  return fixed
end

function Guard.repairLoaded(save, boot, data, version)
  if type(save) ~= "table" or not Guard.applies(boot, data, version) then
    return 0
  end
  local start, fixed = cartStart(boot), 0
  if not known(data, start.heal.map) then return 0 end
  local p = save.player
  if type(p) == "table" and not known(data, p.map) and isModPlayerCell(p) then
    p.map, p.x, p.y, p.facing = start.map, start.x, start.y, start.facing
    fixed = fixed + 1
  end
  local h = save.lastHeal
  if isModHeal(h) and not known(data, h.map) then
    save.lastHeal = { map = start.heal.map, x = start.heal.x, y = start.heal.y }
    fixed = fixed + 1
  end
  local o = save.lastOutdoor
  if isModOutdoor(o) and not known(data, o.id or o.map) then
    save.lastOutdoor = { id = start.heal.map, x = start.heal.x, y = start.heal.y }
    fixed = fixed + 1
  end
  if fixed > 0 then
    Logger.info("gen2 save repair: %d start field(s) pointed at New Bark, which "
                .. "this cartridge does not have; restored the cartridge's "
                .. "new-game values (%s)", fixed, start.heal.map)
  end
  return fixed
end

return Guard
