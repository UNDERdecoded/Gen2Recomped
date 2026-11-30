-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 103: the ZELDA RANDOMIZER's item drops in A Link to the Past (OURS;
-- the setting, modes and safety rules are in src/zelda/ZeldaRando.lua).
--
-- The seams (no edit in the shared files; wrappers installed from Game.lua
-- after ExtractA27.install, so they sit outside every other wrapper):
--   G:terrainDrop  grass / bushes / rocks / pots (indoors and out), dashed,
--                  hammered, bombed tiles (Drops.lua: Sprite_SpawnSecret);
--   Actors:died    an enemy's prize pack (Sprite_DoTheDeath: kPrizeItems);
--   G:spawnDrop    where the item is made: an absorbable (0xD8-0xE3) spawned
--                  inside one of the two above is replaced.  Keys (0xE4),
--                  enemies and critters a secret holds, placed room prizes,
--                  bottle fairies and every other spawnDrop are untouched.
--   off      -> each wrapper calls the original with the same arguments.
--   shuffle  -> prize pack p gives kPrizeItems[perm[p] * 8 + its counter]
--               (packs permuted from the seed; the pack's drop chance, its
--               counter and the cartridge's RNG use are unchanged); a
--               terrain item is swapped by a seeded permutation of the twelve
--               absorbables.
--   chaos    -> the item is any eligible pool item, evenly.
-- Afterwards: no bow -> arrows become green / blue rupees (the GBA's own
-- 0x080C382C rule); a fairy only where the source can give one (a pack that
-- holds 0xE3, a terrain secret that was a fairy), else a heart.  CHAOS leaves
-- arrows out without the bow.
local Z = require("src.zelda.ZeldaRando")

local M = {}

M.ABSORB = { 0xD8, 0xD9, 0xDA, 0xDB, 0xDC, 0xDD, 0xDE, 0xDF, 0xE0, 0xE1, 0xE2, 0xE3 }
M.HEART, M.FAIRY, M.ARROW5, M.ARROW10, M.RUPEE1, M.RUPEE5 = 0xD8, 0xE3, 0xE1, 0xE2, 0xD9, 0xDA
M.PACKS = { 0, 1, 2, 3, 4, 5, 6 }

local function isAbsorb(item) return type(item) == "number" and item >= 0xD8 and item <= 0xE3 end

function M.hasBow(game)
  for _, id in ipairs((game.progress and game.progress.items) or {}) do
    if id == 0x0B or id == 0x3A or id == 0x3B then return true end
  end
  return false
end

local function bowRule(game, item)
  if (item == M.ARROW5 or item == M.ARROW10) and not M.hasBow(game) then
    return item == M.ARROW5 and M.RUPEE1 or M.RUPEE5
  end
  return item
end

function M.pool(game, fairyOk)
  local p = {}
  for _, it in ipairs(M.ABSORB) do
    if it == M.FAIRY then
      if fairyOk then p[#p + 1] = it end
    elseif it == M.ARROW5 or it == M.ARROW10 then
      if M.hasBow(game) then p[#p + 1] = it end
    else
      p[#p + 1] = it
    end
  end
  return p
end

function M.packHasFairy(tabs, pack)
  for c = 0, 7 do if tabs.prizeItems[pack * 8 + c + 1] == M.FAIRY then return true end end
  return false
end

-- the replacement item for a drop made inside a hooked source (ctx), or the item itself
function M.replace(game, item, ctx)
  local mode = Z.mode(game)
  if mode == "off" or not ctx or not isAbsorb(item) then return item end
  local seed = Z.seed(game) or 0
  local tabs = game.data and game.data.t and game.data.t.drops
  local out, fairyOk = item, item == M.FAIRY
  if ctx.src == "prize" then
    if not (tabs and tabs.prizeItems and ctx.pack) then return item end
    fairyOk = M.packHasFairy(tabs, ctx.pack)
    if mode == "shuffle" then
      local p2 = Z.perm(seed, "alttp-packs", M.PACKS)[ctx.pack] or ctx.pack
      out = tabs.prizeItems[p2 * 8 + (ctx.c or 0) + 1] or item
    end
  elseif mode == "shuffle" then
    out = Z.perm(seed, "alttp-terrain", M.ABSORB)[item] or item
  end
  if mode == "chaos" then
    local p = M.pool(game, fairyOk)
    out = p[Z.pick(game, #p)]
  end
  if out == M.FAIRY and not fairyOk then out = M.HEART end
  out = bowRule(game, out)
  Z.note(game, { mode = mode, src = ctx.src, pack = ctx.pack, from = item, item = out })
  return out
end

function M.install(G)
  if G.rando103Installed then return end
  G.rando103Installed = true

  local td0 = G.terrainDrop
  function G:terrainDrop(what, secret, x, y)
    if Z.mode(self) == "off" then return td0(self, what, secret, x, y) end
    local prev = self.rando103Ctx
    self.rando103Ctx = { src = "terrain" }
    local ok, r = pcall(td0, self, what, secret, x, y)
    self.rando103Ctx = prev
    if not ok then error(r, 0) end
    return r
  end

  local sd0 = G.spawnDrop
  function G:spawnDrop(item, x, y, row)
    local ctx = self.rando103Ctx
    if not ctx or Z.mode(self) == "off" then return sd0(self, item, x, y, row) end
    if ctx.src == "prize" then
      -- the prize itself: the pack whose counter Sprite_DoTheDeath just stepped, and the counter it used
      -- (anything spawned before it -- a boss's own drop -- passes untouched)
      for p = 0, 6 do
        local before = ctx.snap and ctx.snap[p] or 0
        local now = self.prizeCtr and self.prizeCtr[p] or 0
        if now ~= before then ctx.pack, ctx.c = p, before end
      end
      if not ctx.pack then return sd0(self, item, x, y, row) end
    end
    self.rando103Ctx = nil -- one item per source
    return sd0(self, M.replace(self, item, ctx), x, y, row)
  end

  local A = require("src.zelda.alttp.Actors")
  local died0 = A.died
  function A:died(a, ...)
    local game = self.game
    if not game or Z.mode(game) == "off" then return died0(self, a, ...) end
    local snap = {}
    for p = 0, 6 do snap[p] = game.prizeCtr and game.prizeCtr[p] or 0 end
    local prev = game.rando103Ctx
    game.rando103Ctx = { src = "prize", snap = snap }
    local ok, r = pcall(died0, self, a, ...)
    game.rando103Ctx = prev
    if not ok then error(r, 0) end
    return r
  end
end

return M
