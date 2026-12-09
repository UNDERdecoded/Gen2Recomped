-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 137: A BOUGHT SHIELD IS LINK'S SHIELD.
--
-- A ware goes through ShopKeeper_GiveItem (0x0810EF44) -> Link_ReceiveItem,
-- whose kValueToGiveItemTo entry stores the shield's level in the shield
-- byte (+0x3E of the inventory; Gear.lua's import: data.t.gear.addr /
-- value) -- the byte the shield's picture, Palette_Shield and the fireball /
-- laser tests read.
--
-- Found (the fire shield bought in the Village of Outcasts, played): Shop.lua
-- set only the port's old progress.shield; the inventory byte stayed 1, so
-- Link kept drawing the fighter's shield and Fire85 / OwEnemies27's shield
-- tests (progress.shieldLevel) still saw level 1 -- the fire shield did not
-- block a fireball. Now a bought shield ware sets the byte (and
-- shieldLevel) as Gear's receipt does, never lowering a better shield.
-- No import data (Gear's tables).

local M = { NAME = "shop137" }

function M.extract() return {} end

-- the shield byte and level a receipt item gives (nil: not a shield)
function M.shieldOf(game, item)
  local g = game and game.data and game.data.t and game.data.t.gear
  if not (g and g.addr and g.value and item) then return nil end
  local addr, v = g.addr[item + 1], g.value[item + 1]
  if addr == 0x3E and v and v > 0 then return addr, v end
  return nil
end

function M.give(game, item)
  local addr, v = M.shieldOf(game, item)
  if not addr then return false end
  local p = game.progress
  p.inv = p.inv or {}
  local cur = require("src.zelda.alttp.Menu").inventory(game)[addr] or 0
  if cur >= v then return false end
  p.inv[addr] = v
  p.inv[tostring(addr)] = nil
  p.shieldLevel = v
  game.shields137 = (game.shields137 or 0) + 1
  return true
end

function M.install(G)
  if G.shop137Installed then return end
  G.shop137Installed = true
  local Shop = require("src.zelda.alttp.Shop")
  local upd0 = Shop.update
  function Shop.update(actors, a, lk, ...)
    local game = actors and actors.game
    local n0 = game and game.shopBought or 0
    local res = upd0(actors, a, lk, ...)
    if game and not M.disabled and a and a.shopItem and (game.shopBought or 0) > n0 then
      local it = Shop.ITEMS[a.shopItem]
      if it and it.shield and it.item then M.give(game, it.item) end
    end
    return res
  end
end

return M
