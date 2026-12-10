-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 103: the ZELDA RANDOMIZER's item drops in The Minish Cap (OURS; the
-- setting, modes and safety rules are in src/zelda/ZeldaRando.lua).
--
-- The seam: every random drop of the port goes through Drops.randomDrop
-- (CreateRandomItemDrop: enemy deaths, Drops.fxDrop for cut grass / bushes,
-- lifted and thrown bushes / rocks / signs (Carry95 / Lift98), pots
-- (BreakPot's FX_POT_SHATTER), bombed / dashed / mitts tiles, skulls,
-- furniture, masks).  This module wraps it (guard Drops.rando103Installed):
--   off      -> the original routine, untouched;
--   shuffle  -> table n is replaced by perm[n] (a seeded permutation of the
--               tables 1-12 and 15-23), the rest is the cartridge's roll;
--   chaos    -> the cartridge's roll on table n decides whether something
--               drops (slot 0 = nothing); the item is then any eligible pool
--               item, evenly.
-- Both on-modes roll the cartridge's Random() exactly as the original does
-- (one Drops.random per roll) and create the item through Drops.createItemDrop
-- (its gates: bombs need the bag, arrows the bow, shells the Earth Element,
-- Kinstones the bag).  A fairy only drops when table n itself has a fairy
-- weight; otherwise (shuffle) it becomes a heart.
-- Listed in R27A.MODULES (installs on require).  No game data here.
local Z = require("src.zelda.ZeldaRando")

local M = {}

M.TABLES = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20, 21, 22, 23 }
M.ITEM = { RUPEE1 = 0x54, RUPEE5 = 0x55, RUPEE20 = 0x56, RUPEE50 = 0x57, RUPEE100 = 0x58, RUPEE200 = 0x59,
           HEART = 0x5F, FAIRY = 0x60, BOMBS5 = 0x5D, ARROWS5 = 0x5E, SHELLS = 0x3F,
           KINSTONE_RED = 0xFC, KINSTONE_BLUE = 0xFD, KINSTONE_GREEN = 0xFE,
           BOW = 0x09, BOMBBAG = 0x65, KINSTONE_BAG = 0x67, EARTH = 0x40 }
local IT = M.ITEM

-- the table a source uses under SHUFFLE TABLES (n outside the shuffled set stays)
function M.shuffled(seed, n)
  local map = Z.perm(seed or 0, "tmc-tables", M.TABLES)
  return map[n] or n
end

-- does table n give a fairy on the cartridge (its summed weight for the fairy slot)?
function M.fairyAllowed(f, n, D)
  local Drops = require("src.zelda.tmc.Drops")
  local t = Drops.table(f, n)
  if not t then return false end
  for k = 0, 15 do
    if D.slotItems[k] == IT.FAIRY and (t[k] or 0) > 0 then return true end
  end
  return false
end

-- the CHAOS pool for this field (only items that are useful / allowed now)
function M.pool(f, fairyOk)
  local p = { IT.RUPEE1, IT.RUPEE5, IT.RUPEE20, IT.RUPEE50, IT.RUPEE100, IT.RUPEE200, IT.HEART }
  if fairyOk then p[#p + 1] = IT.FAIRY end
  if f:inventory(IT.BOMBBAG) ~= 0 then p[#p + 1] = IT.BOMBS5 end
  if f:inventory(IT.BOW) ~= 0 then p[#p + 1] = IT.ARROWS5 end
  if f:inventory(IT.EARTH) ~= 0 then p[#p + 1] = IT.SHELLS end
  if f:inventory(IT.KINSTONE_BAG) ~= 0 then
    p[#p + 1] = IT.KINSTONE_RED; p[#p + 1] = IT.KINSTONE_BLUE; p[#p + 1] = IT.KINSTONE_GREEN
  end
  return p
end

function M.install()
  local Drops = require("src.zelda.tmc.Drops")
  if Drops.rando103Installed then return end
  Drops.rando103Installed = true
  local rd0 = Drops.randomDrop
  M.original = rd0
  function Drops.randomDrop(f, src, n, O)
    local game = f.game
    local mode = Z.mode(game)
    if mode == "off" then return rd0(f, src, n, O) end
    if f.randomDropsDisabled then return 0 end
    local D = f.assets.manifest.drops
    local n2 = n
    if mode == "shuffle" then n2 = M.shuffled(Z.seed(game), n) end
    local t, sum = Drops.table(f, n2)
    if not t or sum <= 0 then return 0 end
    local r = Drops.random(Drops.rngOf(f))
    local slot = Drops.pick(t, sum, r)
    local id = D.slotItems[slot] or 0
    if id == 0 then return 0 end
    local orig = id
    local fairyOk = M.fairyAllowed(f, n, D)
    if mode == "shuffle" then
      if id == IT.FAIRY and not fairyOk then id = IT.HEART end
    else
      local p = M.pool(f, fairyOk)
      id = p[Z.pick(game, #p)]
    end
    Z.note(game, { mode = mode, n = n, n2 = n2, slotItem = orig, item = id })
    return Drops.createItemDrop(f, src, id, 0, O)
  end
end

M.install()

return M
