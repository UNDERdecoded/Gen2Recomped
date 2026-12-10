-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 123: THE FAIRY LET OUT OF A BOTTLE FLIES (ReleaseFairy).
--
-- The bottle item (0x080A2CE0; its jump table at the literal of 0x080A2D50,
-- one entry per bottle value) sends a fairy (`cmp r1, #6` 0x080A2D48 picks
-- the table, entry 6 = 0x080A2EB8) to ReleaseFairy (bl at 0x080A2EC0 ->
-- 0x080CFD60); only when that returns a slot is the bottle emptied (`movs
-- r0, #2` 0x080A2ED6) -- no health test: a fairy can be let out at full
-- health. ReleaseFairy spawns sprite `movs r0, #type` (0x080CFD62, the
-- spawner 0x080CA538) at Link's x `adds r2, #dx` (0x080CFD96) / y `adds r2,
-- #dy` (0x080CFDB2), on Link's floor, its target B (+0xFB2) 0 and its
-- +0x10E2 = `movs r1, #n` (0x080CFDD4): a timer the sprite timers count down
-- (0x080C1F00, only while the game is not paused) and that the fairy's state
-- 0 tests before anything else (0x080CFA3A): while it runs the fairy cannot
-- be touched or netted; then touching Link absorbs it (0x080CF418: the
-- absorbable's hearts into the filler, Absorb120 / Fill121) like a room's
-- fairy, and until then it flies (Fairy_HandleMovement, Fairy94) round a
-- point in Link's quarter. No sound; no lifetime (the absorbable phase-out is
-- not called by Sprite_E3_Fairy).
-- All of it is read at import (data.t.fairy123) and checked: the literal of
-- the timer's field in ReleaseFairy, in the timer count and in state 0, the
-- bottle routine's call and jump table entry.
-- The port let the fairy heal 7 hearts at once (Cape.drink). Now a drop of
-- that type is spawned there with the timer as its pickup delay and no
-- lifetime; Drops' pickup test and absorb (Fill121's filler) do the rest.

local bit = require("bit")
local band = bit.band

local M = { NAME = "fairy123" }

M.SITES = {
  bottle = 0x080A2CE0, bottleCmp = 0x080A2D48, bottleJump = 0x080A2D50, caseCall = 0x080A2EC0, empty = 0x080A2ED6,
  release = 0x080CFD60, type = 0x080CFD62, dx = 0x080CFD96, dy = 0x080CFDB2, timerLit = 0x080CFDCE, timer = 0x080CFDD4,
  countLit = 0x080C1F00, testLit = 0x080CFA3A,
}

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, mask, op)
  local h = rom:u16(off(a))
  if band(h, mask) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end
M.blTarget, M.imm8, M.lit = blTarget, imm8, lit

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    value = imm8(rom, S.bottleCmp, 0xF800, 0x2800),     -- cmp r1, #fairy
    empty = imm8(rom, S.empty, 0xF800, 0x2000),
    type = imm8(rom, S.type, 0xF800, 0x2000),
    dx = imm8(rom, S.dx, 0xF800, 0x3000), dy = imm8(rom, S.dy, 0xF800, 0x3000),
    timer = imm8(rom, S.timer, 0xF800, 0x2000),
  }
  local field = lit(rom, S.timerLit)
  local ok = t.value and t.empty and t.type and t.dx and t.dy and t.timer and t.timer > 0 and field
    and lit(rom, S.countLit) == field and lit(rom, S.testLit) == field
    and blTarget(rom, S.caseCall) == S.release
  -- the bottle routine's jump table: the fairy's entry is the case that calls ReleaseFairy
  if ok then
    local tab = lit(rom, S.bottleJump)
    local e = tab and rom:u32(off(tab) + t.value * 4)
    ok = e ~= nil and band(e, 0xFFFFFFFE) < S.caseCall and S.caseCall - band(e, 0xFFFFFFFE) < 0x10
  end
  if not ok then check(false, "fairy123: ReleaseFairy") return {} end
  check(true, "fairy123: ReleaseFairy")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.type and t
end
M.T = T

-- the fairy let out at Link (true when it was)
function M.release(game)
  local t = T(game)
  if M.disabled or not t or not game.spawnDrop or not (game.state == "play" or game.state == "room") then return false end
  local lk = game.link
  local n0 = #(game.drops or {})
  game:spawnDrop(t.type, lk.x + t.dx, lk.y + t.dy)
  local d = game.drops and game.drops[#game.drops]
  if not d or #game.drops == n0 or d.type ~= t.type then return false end
  d.delay = t.timer        -- +0x10E2: not touchable while it runs
  d.life = nil             -- no phase-out
  d.released123 = true
  d.ai = 3                 -- Fairy94 flies it (the drop's own glide off)
  d.lower = game.state == "room" and game.interior and game.interior.lower or false
  game.fairiesReleased123 = (game.fairiesReleased123 or 0) + 1
  return true
end

function M.install(G)
  if G.fairy123Installed then return end
  G.fairy123Installed = true
  local CP = require("src.zelda.alttp.Cape")
  local drink0 = CP.drink
  function CP.drink(game, slot)
    local t = T(game)
    local b = CP.BOTTLE_SLOTS[slot]
    local iv = require("src.zelda.alttp.Menu").inventory(game)
    if t and not M.disabled and b and (iv[b] or 0) == t.value then
      if not M.release(game) then return false end
      game.progress.inv = game.progress.inv or {}
      game.progress.inv[b] = t.empty
      game.progress.inv[tostring(b)] = nil
      game.bottlesDrunk = (game.bottlesDrunk or 0) + 1
      return true
    end
    return drink0(game, slot)
  end
end

return M
