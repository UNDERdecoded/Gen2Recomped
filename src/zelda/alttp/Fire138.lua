-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 138: THE FIREBALL'S SHIELD TEST OUTDOORS IS FIRE85'S.
--
-- The Zora's fireball outdoors (0x55 with sprite_E, Sprite_SpawnFireball)
-- runs the same routine as the Medusa's indoors (0x080E8334, Fire85): the
-- contact, the move, the tile check indoors only, then the shield test --
-- link_shield_type above `cmp r0, #1` (0x080E83FC), the facing through the
-- remap table while button_b_frames is set (`ldr` 0x080E8430), Link's box
-- from the four tables, the repulse spark (`bl` 0x080C444C at 0x080E84BA)
-- and the sound (`movs r1, #n` 0x080E84C8). OwEnemies27's outdoor copy
-- (r27) took the facing alone and, on a block, only removed the fireball:
-- no spark, no sound. Played (r138, a staged fireball in the Village of
-- Outcasts): the Fire Shield blocked it from the front, silently.
-- Now the outdoor fireball takes Fire85.test after OwEnemies27's frame
-- (its own test held off for that frame), so the spark (Spark108 draws it)
-- and the sound come as indoors. No import data (Fire85's tables).

local M = { NAME = "fire138" }

function M.extract() return {} end

function M.on(game)
  if M.disabled or not game then return false end
  local F = require("src.zelda.alttp.Fire85")
  local t = F.tab(game)
  return t ~= nil and t.level ~= nil
end

function M.install(G)
  if G.fire138Installed then return end
  G.fire138Installed = true
  local OE27 = require("src.zelda.alttp.OwEnemies27")
  local F = require("src.zelda.alttp.Fire85")
  local up0 = OE27.update
  OE27.update = function(self, a, lk)
    local game = self and self.game
    if not (a and a.type == 0x55 and a.fire and game and game.progress and M.on(game)) then
      return up0(self, a, lk)
    end
    -- OwEnemies27's frame (contact, move) without its own shield test
    local p = game.progress
    local lvl = p.shieldLevel
    p.shieldLevel = 0
    local ok, r = pcall(up0, self, a, lk)
    p.shieldLevel = lvl
    if not ok then error(r) end
    if not a.dead and not a.gone and F.test(game, nil, a, lk) then
      a.gone = true
      game.fireballsBlocked = (game.fireballsBlocked or 0) + 1
      game.fireballsBlocked138 = (game.fireballsBlocked138 or 0) + 1
    end
    return r
  end
end

return M
