-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S ABILITY BANNER SOUND (round 134).  PerformAbilityGFX
-- plays one sound effect (`ld de, n / call WaitPlaySFX`) as the overlay
-- slides in; field.gen2RomTables.polishedBanner134.sfx is that row of the
-- SFX table, audio.sfxIndex names it, and this plays it the frame round
-- 133's banner (src/battle/Gen2PolishedBanner133.lua) goes up.  Polished
-- only; nothing on a cache from before polished-parity134-v1.
local M = {}
local installed = false

function M.sfxName(data)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get and GV.get() == "polishedcrystal") then return nil end
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.polishedBanner134
  local id = t and tonumber(t.sfx)
  local idx = data and data.audio and data.audio.sfxIndex
  return id and idx and idx[tostring(id)] or nil
end

function M.install(BattleState)
  if installed then return end
  installed = true
  local baseUpdate = BattleState.update
  BattleState.update = function(self, dt)
    local banner = self.banner133
    if banner and self.banner134Played ~= banner then
      self.banner134Played = banner
      local name = M.sfxName(self.data)
      if name then pcall(function() require("src.core.Sound").play(self.data, name) end) end
    end
    return baseUpdate(self, dt)
  end
end

return M
