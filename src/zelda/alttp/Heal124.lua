-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 124: THE CRYSTAL MAIDEN'S VICTORY HEAL, THE POTION'S HEART COUNTDOWN,
-- LINK CARRIED BY THE BIRD.
--
-- 1. PrepareDungeonExitFromBossFight (0x080758F0..): a palace above `cmp r2,
--    #2` (0x0807591C) gets module `movs r0, #0x16` (0x08075932), the others
--    `movs r0, #0x13` (0x08075948), stored at the literal of 0x08075944. The
--    crystal maiden's last state calls it. Module 0x16's routine reads its
--    table at the literal of 0x0806C1E6; entry 0 is the both-refill routine
--    0x0806AE18 (Heal123's: Hud_RefillMagic and Hud_RefillHealth every frame
--    with the game held, then Link faces down). The port left the palace at
--    once after the maiden's last text. Now the held refill (Refill122
--    "both") first, Link faces down (Heal123's facing), then the exit.
--    (Heal123's pendant heal is kept off the crystals: their receipt text.)
-- 2. The potions (the bottle routine 0x080A2CE0's red / green / blue cases)
--    also set the heart animation's countdown +0xA54 (the literals of
--    0x080A2DC8 / 0x080A2E28 / 0x080A2E8E) = `movs r0, #n` (0x080A2DCC /
--    0x080A2E2C / 0x080A2E92) when the drink starts. It matters while the
--    HUD's heart-refill picture runs (0x080A797C counts +0xA54 down): that
--    step restarts at n. Here Refill122's picture (heartPic122.cd) and
--    Fill121's gap (heartAnim121) move by the same amount.
-- 3. The travel bird (0x08122B54: +0x175F = `movs r1, #1` 0x08122B58) gives
--    Link the receipt pose 1, which LinkOam draws as Pose123's row1 (the
--    literal of 0x080A4280, `movs r5, #n` 0x080A4298) at step 0. Bird34 drew
--    row 0x23 ("the SNES's 0x1D + 6": wrong, the GBA's rows are not
--    shifted). Now the imported row.
-- All read at import (data.t.heal124) and checked.

local bit = require("bit")
local band = bit.band

local M = { NAME = "heal124" }

M.SITES = {
  palCmp = 0x0807591C, mod16 = 0x08075932, mod13 = 0x08075948, modLit = 0x08075944,
  m16Lit = 0x0806C1E6,
  drinks = { { lit = 0x080A2DC8, n = 0x080A2DCC }, { lit = 0x080A2E28, n = 0x080A2E2C }, { lit = 0x080A2E8E, n = 0x080A2E92 } },
  birdLit = 0x08122B54, birdPose = 0x08122B58,
}
M.MODULE, M.ANIM_T, M.POSE = 0x9AC, 0xA54, 0x175F

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local H = require("src.zelda.alttp.Heal123")
  local t = {
    pal = imm8(rom, S.palCmp, 0xF800, 0x2800), m16 = imm8(rom, S.mod16, 0xF800, 0x2000), m13 = imm8(rom, S.mod13, 0xF800, 0x2000),
    birdPose = imm8(rom, S.birdPose, 0xF800, 0x2000),
  }
  local ok = t.pal and t.m16 and t.m13 and t.m16 ~= t.m13 and lit(rom, S.modLit) == M.MODULE
    and t.birdPose and lit(rom, S.birdLit) == M.POSE
  -- module 0x16's table: the both-refill routine's entry
  if ok then
    local tab = lit(rom, S.m16Lit)
    if tab then
      for i = 0, 15 do
        if band(rom:u32(tab - 0x08000000 + i * 4), 0xFFFFFFFE) == H.SITES.both then t.heal16 = i break end
      end
    end
    ok = t.heal16 ~= nil
  end
  -- the potions' countdown: one value at the three sites
  if ok then
    for _, d in ipairs(S.drinks) do
      local n = imm8(rom, d.n, 0xF800, 0x2000)
      ok = ok and n ~= nil and lit(rom, d.lit) == M.ANIM_T and (t.drinkCd == nil or t.drinkCd == n)
      t.drinkCd = t.drinkCd or n
    end
  end
  if not ok then check(false, "heal124: the crystal maiden's heal, the potion's countdown, the bird's pose") return {} end
  check(true, "heal124: the crystal maiden's heal, the potion's countdown, the bird's pose")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.drinkCd and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end
local function R122() return require("src.zelda.alttp.Refill122") end

-- the bird's pose row (nil: not carried / no import)
function M.birdRow(game)
  if not (on(game) and game.bird34Pose) then return nil end
  local P = require("src.zelda.alttp.Pose123")
  local pt = P.T(game)
  if not pt or P.disabled then return nil end
  return (T(game).birdPose == pt.v2) and pt.row2 or pt.row1
end

-- a potion's drink: the running heart picture's countdown restarts at n
function M.drinkCountdown(game)
  local t = T(game)
  local p = game.heartPic122
  if not (t and p) then return false end
  local d = t.drinkCd - (p.cd or 0)
  p.cd = t.drinkCd
  game.heartAnim121 = math.max(0, (game.heartAnim121 or 0) + d)
  game.drinkCountdowns124 = (game.drinkCountdowns124 or 0) + 1
  return true
end

-- the maiden's last state: the held refill before the exit (true while it holds the exit)
function M.maidenHeal(game, a)
  if not (on(game) and R122().available(game)) then return false end
  if a.heal124 then return false end
  a.heal124 = true
  R122().start(game, "both")
  game.victoryFace123 = true
  game.maidenHeals124 = (game.maidenHeals124 or 0) + 1
  return true
end

function M.install(G)
  if G.heal124Installed then return end
  G.heal124Installed = true
  -- the crystal maiden (Ending27's update; state 8 leaves the palace)
  local E = require("src.zelda.alttp.Ending27")
  local eu0 = E.update
  function E.update(self, a, lk)
    if a.type == E.MAIDEN and a.ai == 8 and self.game and M.maidenHeal(self.game, a) then return end
    return eu0(self, a, lk)
  end
  -- the potions
  local CP = require("src.zelda.alttp.Cape")
  local drink0 = CP.drink
  function CP.drink(game, slot, ...)
    local had = game.refill122
    local r = drink0(game, slot, ...)
    if on(game) and game.refill122 and game.refill122 ~= had then M.drinkCountdown(game) end
    return r
  end
  -- Link carried by the bird
  local pose0 = G.linkPose
  function G:linkPose(...)
    local row = M.birdRow(self)
    if row then return row, 0 end
    return pose0(self, ...)
  end
end

return M
