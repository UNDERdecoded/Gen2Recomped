-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BADGE-SCALED LEVELS (AdjustLevelForBadges 0C:$46cf,
-- SetBadgeBaseLevel 0C:$46ab).  A level byte at or above the ROM's `min` is
-- an offset from BadgeBaseLevels[badges]: wild grass / water slots, headbutt
-- and rock rows, grottoes and trainer parties all carry them.  The numbers
-- are field.polished.wild113.levels (src/import/Gen2PolishedWild.lua); with
-- no such table (every other cartridge) each call hands its input back.
local M = {}

function M.rules(data)
  local f = data and data.field and data.field.polished
  local w = f and f.wild113
  return w and w.levels or nil
end

local function active(data)
  return M.rules(data) ~= nil and require("src.core.GameVersion").get() == "polishedcrystal"
end
M.active = active

-- SetBadgeBaseLevel: CountSetBits over the badge bytes, one table row each
function M.base(data, save)
  local r = M.rules(data)
  if not (r and r.base) then return nil end
  local badges = require("src.inventory.Badges").count(data, save) or 0
  return r.base[math.max(0, math.min(badges, #r.base - 1)) + 1]
end

-- the byte -> level step, 8-bit as the cartridge does it
function M.adjust(data, save, level)
  local r = M.rules(data)
  level = tonumber(level)
  if not (r and level) or not active(data) or level < r.min then return level end
  local a = ((level - r.offset) % 256 + (M.base(data, save) or 0)) % 256
  if a < r.floorCmp then return r.floor end
  if a < r.cap then return a end
  if a < r.wrap then return r.ceil end
  return r.floor
end

function M.isScaled(data, level)
  local r = active(data) and M.rules(data)
  return r and tonumber(level) and tonumber(level) >= r.min or false
end

-- _ChooseWildEncounter: the surf bump on the raw byte, then the badge step
function M.wild(data, save, enc, terrain, rng)
  if not (enc and enc.level and active(data)) then return enc end
  local w = data.field.polished.wild113
  local level = enc.level
  if terrain == "water" and w.water then
    local roll = (rng or love.math.random)(0, 255)
    for _, t in ipairs(w.water) do
      if roll < t then break end
      level = level + 1
    end
    level = level % 256
  end
  local out = {}
  for k, v in pairs(enc) do out[k] = v end
  out.level = M.adjust(data, save, level)
  return out
end

-- ReadTrainerParty -> AdjustLevelForBadges: the import keeps a scaled
-- slot's offset (levelOffset) next to a stand-in level
function M.trainerSlot(data, save, slot)
  if not (type(slot) == "table" and slot.scaledLevel and slot.levelOffset and active(data)) then
    return slot
  end
  local r = M.rules(data)
  local copy = {}
  for k, v in pairs(slot) do copy[k] = v end
  copy.level = M.adjust(data, save, (slot.levelOffset + r.offset) % 256)
  return copy
end

return M
