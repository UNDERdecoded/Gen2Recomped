-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 102: THE RAT 0x6D, THE ROPE 0x6E AND THE KEESE 0x6F (the castle
-- escape's sewers, the palaces), ported from the GBA (zelda3 names as a
-- guide). Before this the round-6 stand-in (Actors.critter: a random walk of
-- 1 px a frame, its own turn timer) moved them and the drawing guessed the
-- frames from the walk.
--
--   SpritePrep_Rat (0x0810DCF8) / _Rope (0x0810E060) / _Keese (0x080EADF8):
--     bump damage, health (and flags5) by world from 2-byte tables.
--   Sprite_6D_Rat (0x0810DAE8): graphics / OAM flags from kSpriteRat_Tab0 /
--     Tab1 [A]; the recoil, the touch, the move and the tile test; state 0
--     (0x0810DB88) stands: at delay 0 D = rng & 3, (rng & 0x7F) + 0x40
--     frames of walking; A = Tab2 [D * 2 + (frame & 8)]; state 1 (0x0810DC20)
--     walks at kSpriteRat_Xvel / Yvel [D], a wall turns it (Tab3), A = Tab4
--     [D * 2 + (frame & 4)]; at delay 0 the squeak (sound 0x55, Light World
--     only) and 0x50 frames of standing.
--   Sprite_6E_Rope (0x0810DD44): state 0 (0x0810DE94) stands 0x20 frames,
--     then picks D = rng & 3 for (rng & 0x7F) + 0x40 frames -- or, when Link
--     is within 0x10 rows / 0x18 columns (the low-byte distances + 0x10 /
--     + 0x18 below 0x20), faces him with G = 4 (the fast row of the speed
--     tables); state 1 (0x0810DF78) walks (a wall turns it, kSpriteRope_Tab0),
--     the frame clock halved on the slow row (j < 4). Falling from a snake
--     trap (E) is Traps27's.
--   Sprite_6F_Keese (0x080EAE58): asleep it checks every 4th frame by slot
--     for Link within 0x28 px on both axes: the cry (sound 0x64), 0x40
--     frames of flight, B 0x40, A = kSpriteKeese_Tab0 [the direction to
--     Link]; flying, every 8th frame A turns by Tab1 [B & 1] and B steps on
--     1 in 4; the speeds kSpriteKeese_Tab2 / Tab3 [A & 0xF]; graphics 1 / 2 by
--     frame & 4; at delay 0 it rests 0x40 frames (graphics 0).
-- Every table comes from the routines' literal pools at import; the
-- immediates are checked; the import is refused on a mismatch (the stand-in
-- stays).
-- OURS: the sprites run in the port's room list (not 16 slots); the keese's
-- OBJ priority bump (obj_prio |= 0x30) is not modelled (the port draws all
-- sprites over the room's BG1).

local bit = require("bit")
local band, bor, bxor, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.rshift, bit.lshift

local M = { NAME = "critter102" }

M.TYPES = { [0x6D] = "rat", [0x6E] = "rope", [0x6F] = "keese" }
M.ROUTINES = { [0x6D] = 0x0810DAE8, [0x6E] = 0x0810DD44, [0x6F] = 0x080EAE58 }
M.PREPS = { [0x6D] = 0x0810DCF8, [0x6E] = 0x0810E060, [0x6F] = 0x080EADF8 }
M.LITS = {
  routines = 0x080C3412,
  ratTab0 = 0x0810DAF8, ratTab1 = 0x0810DB14, ratTab2 = 0x0810DBD2, ratTab4 = 0x0810DC96,
  ratXv = 0x0810DC7A, ratYv = 0x0810DC88, ratTab3 = 0x0810DC6A, ratBump = 0x0810DD06, ratHp = 0x0810DD1A,
  ropeGfx = 0x0810DD5E, ropeFlags = 0x0810DD7A, ropeTab1 = 0x0810DF1E, ropeXv = 0x0810DFD2, ropeYv = 0x0810DFE0,
  ropeTab0 = 0x0810DFAC, ropeBump = 0x0810E06E, ropeHp = 0x0810E082, ropeF5 = 0x0810E092,
  kTab0 = 0x080EACDA, kTab1 = 0x080EAD5E, kTab2 = 0x080EAD9C, kTab3 = 0x080EADAA,
  kBump = 0x080EAE0C, kHp = 0x080EAE1A, kF5 = 0x080EAE28,
}
M.IMMS = {
  ratSfx = { 0x0810DC42, 0x2155 }, ratRest = { 0x0810DC50, 0x2050 }, ratMask = { 0x0810DBC4, 0x217F },
  ratAdd = { 0x0810DBC8, 0x3140 }, ratClk0 = { 0x0810DBE4, 0x2008 }, ratClk1 = { 0x0810DCA2, 0x2004 },
  ropeRest = { 0x0810DF96, 0x2020 }, ropeMask = { 0x0810DEDC, 0x217F }, ropeAdd = { 0x0810DEE0, 0x3140 },
  ropeNearY = { 0x0810DEF4, 0x3010 }, ropeNear = { 0x0810DEFA, 0x281F }, ropeNearX = { 0x0810DF04, 0x3018 },
  ropeFast = { 0x0810DF0E, 0x2004 }, ropeSlow = { 0x0810DFE8, 0x2903 },
  kNear = { 0x080EAC94, 0x3028 }, kNearMax = { 0x080EAC9A, 0x284F }, kSfx = { 0x080EACB0, 0x2164 },
  kFly = { 0x080EACC2, 0x2140 }, kRest = { 0x080EAD2E, 0x2040 }, kTurn = { 0x080EAD50, 0x2007 },
  kMask = { 0x080EAD92, 0x220F }, kSlot = { 0x080EAC76, 0x2103 },
}

local function off(a) return a - 0x08000000 end
function M.lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(band(off(a) + 4, bit.bnot(3)) + band(h, 0xFF) * 4)
end
local function u8s(rom, a, n, signed)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u8(off(a) + i)
    if signed and v >= 128 then v = v - 256 end
    t[i + 1] = v
  end
  return t
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok = true
  local L = {}
  for k, a in pairs(M.LITS) do
    L[k] = M.lit(rom, a)
    if not L[k] or L[k] < 0x08000000 then ok = false end
  end
  local I = {}
  for k, e in pairs(M.IMMS) do
    local h = rom:u16(off(e[1]))
    if h ~= e[2] then ok = false end
    I[k] = band(h, 0xFF)
  end
  if ok then
    for t, a in pairs(M.ROUTINES) do
      if rom:u32(off(L.routines) + t * 4) ~= a + 1 then ok = false end
    end
  end
  if check then check(ok, "critter102: the rat / rope / keese routines (literals, immediates, the routine table)") end
  if not ok then return {} end
  local t = {
    ratTab0 = u8s(rom, L.ratTab0, 16), ratTab1 = u8s(rom, L.ratTab1, 16), ratTab2 = u8s(rom, L.ratTab2, 8),
    ratTab4 = u8s(rom, L.ratTab4, 8), ratXv = u8s(rom, L.ratXv, 4, true), ratYv = u8s(rom, L.ratYv, 4, true),
    ratTab3 = u8s(rom, L.ratTab3, 4), ratBump = u8s(rom, L.ratBump, 2), ratHp = u8s(rom, L.ratHp, 2),
    ropeGfx = u8s(rom, L.ropeGfx, 8), ropeFlags = u8s(rom, L.ropeFlags, 8), ropeTab1 = u8s(rom, L.ropeTab1, 8),
    ropeXv = u8s(rom, L.ropeXv, 8, true), ropeYv = u8s(rom, L.ropeYv, 8, true), ropeTab0 = u8s(rom, L.ropeTab0, 4),
    ropeBump = u8s(rom, L.ropeBump, 2), ropeHp = u8s(rom, L.ropeHp, 2), ropeF5 = u8s(rom, L.ropeF5, 2),
    kTab0 = u8s(rom, L.kTab0, 4), kTab1 = u8s(rom, L.kTab1, 2, true), kTab2 = u8s(rom, L.kTab2, 16, true),
    kTab3 = u8s(rom, L.kTab3, 16, true), kBump = u8s(rom, L.kBump, 2), kHp = u8s(rom, L.kHp, 2), kF5 = u8s(rom, L.kF5, 2),
  }
  for k, v in pairs(I) do t[k] = v end
  local shape = t.ratXv[1] == -t.ratXv[2] and t.ropeXv[1] == -t.ropeXv[2] and t.kTab1[1] == -t.kTab1[2]
    and t.ratTab3[1] <= 3 and t.ropeTab0[1] <= 3 and t.ratHp[2] >= t.ratHp[1]
  if check then check(shape, "critter102: the tables' shapes (mirrored speeds, turns)") end
  if not shape then return {} end
  return t
end

-- ------------------------------------------------------------ run time

local function T(game)
  local t = game and game.data and game.data.t and game.data.t.critter102
  return t and t.ratTab0 and t or nil
end
M.tabs = T
local function rng(game) return require("src.zelda.alttp.Drops").rng(game:dropRng()) end
local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "critter102") end end
local OUR = { [0] = 3, 2, 1, 0 }
local function moveXY(a)
  local px = a.x * 16 + (a.fx or 0) + (a.vx or 0)
  local py = a.y * 16 + (a.fy or 0) + (a.vy or 0)
  a.x, a.fx = math.floor(px / 16), px % 16
  a.y, a.fy = math.floor(py / 16), py % 16
end
local function dark(game) return game.link and game.link.world == "dw" end

-- SpritePrep_Rat / _Rope / _Keese
function M.prep(game, a, k)
  local t = T(game)
  a.critter102 = true
  a.k = a.k or k or a.index or 0
  a.ai, a.delay, a.A, a.B, a.G, a.D, a.gfx = 0, 0, 0, 0, 0, 0, 0
  a.vx, a.vy, a.fx, a.fy, a.wall = 0, 0, 0, 0, 0
  a.subtype = 0
  local j = dark(game) and 2 or 1
  if a.type == 0x6D then a.bump, a.hp = t.ratBump[j], t.ratHp[j]
  elseif a.type == 0x6E then a.bump, a.hp, a.flags5 = t.ropeBump[j], t.ropeHp[j], t.ropeF5[j]
  else a.bump, a.hp, a.flags5 = t.kBump[j], t.kHp[j], t.kF5[j] end
end

local function rat(self, a, lk, t)
  local game = self.game
  moveXY(a)
  require("src.zelda.alttp.Fall101").tileCollision(self, a)
  if a.ai ~= 0 then
    if a.delay == 0 then
      if not dark(game) then sfx(game, t.ratSfx) end
      a.ai, a.delay = 0, t.ratRest
    end
    if (a.wall or 0) ~= 0 then a.D = t.ratTab3[a.D + 1] end
    a.vx, a.vy = t.ratXv[a.D + 1], t.ratYv[a.D + 1]
    a.A = t.ratTab4[a.D * 2 + ((band(self.frame, t.ratClk1) ~= 0) and 1 or 0) + 1]
  else
    a.vx, a.vy = 0, 0
    if a.delay == 0 then
      local r = rng(game)
      a.D = band(r, 3)
      a.ai = a.ai + 1
      a.delay = band(r, t.ratMask) + t.ratAdd
    end
    a.A = t.ratTab2[a.D * 2 + ((band(self.frame, t.ratClk0) ~= 0) and 1 or 0) + 1]
  end
end

local function rope(self, a, lk, t)
  local game = self.game
  moveXY(a)
  require("src.zelda.alttp.Fall101").tileCollision(self, a)
  if a.ai ~= 0 then
    if a.delay == 0 then a.ai, a.delay = 0, t.ropeRest end
    if (a.wall or 0) ~= 0 then a.D = t.ropeTab0[a.D + 1] end
    local j = a.D + (a.G or 0)
    a.vx, a.vy = t.ropeXv[j + 1], t.ropeYv[j + 1]
    local i = self.frame
    if j <= t.ropeSlow then i = rshift(i, 1) end
    a.A = t.ropeTab1[a.D * 2 + band(rshift(i, 1), 1) + 1]
  else
    a.vx, a.vy = 0, 0
    if a.delay == 0 then
      a.G = 0
      local r = rng(game)
      a.D = band(r, 3)
      a.ai = a.ai + 1
      a.delay = band(r, t.ropeMask) + t.ropeAdd
      local OE = require("src.zelda.alttp.OwEnemies")
      local dir, rB, bB = OE.H.faceLink(a, lk)
      if band(bB + t.ropeNearY, 0xFF) <= t.ropeNear or band(rB + t.ropeNearX, 0xFF) <= t.ropeNear then
        a.G, a.D = t.ropeFast, dir
      end
    end
    a.A = t.ropeTab1[a.D * 2 + band(rshift(self.frame, 3), 1) + 1]
  end
end

local function keese(self, a, lk, t)
  local game = self.game
  moveXY(a)
  if a.ai ~= 0 then
    if a.delay == 0 then
      a.ai, a.delay, a.gfx = 0, t.kRest, 0
      a.vx, a.vy = 0, 0
    else
      if band(a.delay, t.kTurn) == 0 then
        a.A = band(a.A + t.kTab1[band(a.B, 1) + 1], 0xFF)
        if band(rng(game), 3) == 0 then a.B = band(a.B + 1, 0xFF) end
      end
      local j = band(a.A, t.kMask)
      a.vx, a.vy = t.kTab2[j + 1], t.kTab3[j + 1]
      a.gfx = band(rshift(self.frame, 2), 1) + 1
    end
  else
    if band(bxor(a.k or 0, self.frame), t.kSlot) ~= 0 or a.delay ~= 0 then return end
    local OE = require("src.zelda.alttp.OwEnemies")
    local dir, rB, bB = OE.H.faceLink(a, lk)
    if band(bB + t.kNear, 0xFF) > t.kNearMax or band(rB + t.kNear, 0xFF) > t.kNearMax then return end
    sfx(game, t.kSfx)
    a.ai, a.delay, a.B = 1, t.kFly, t.kFly
    a.A = t.kTab0[dir + 1]
    game.keeseWake102 = (game.keeseWake102 or 0) + 1
  end
end

-- one frame (Actors' critter branch: the recoil, the hit timer and the
-- touch are the shared code's, as the routines' ReturnIfRecoiling /
-- CheckDamageToAndFromLink)
function M.update(self, a, lk)
  local t = T(self.game)
  if not t then return false end
  if not a.critter102 then M.prep(self.game, a, a.index) end
  if a.delay > 0 then a.delay = a.delay - 1 end
  local ty = a.type
  if ty == 0x6D then rat(self, a, lk, t)
  elseif ty == 0x6E then rope(self, a, lk, t)
  else keese(self, a, lk, t) end
  a.dir = OUR[a.D] or 1
  return true
end

function M.draw(spr, a, x, y)
  local t = spr.data and spr.data.t and spr.data.t.critter102
  if not (t and t.ratTab0) then return false end
  local A = a.A or 0
  if a.type == 0x6D then
    spr:single(a, x, y, t.ratTab0[A + 1] or 0, band(t.ratTab1[A + 1] or 0, 0xC0))
  elseif a.type == 0x6E then
    spr:single(a, x, y, t.ropeGfx[A + 1] or 0, band(t.ropeFlags[A + 1] or 0, 0xC0))
  else
    spr:single(a, x, y, a.gfx or 0, 0)
  end
  return true
end

function M.install(G)
  if G.critter102Installed then return end
  G.critter102Installed = true
  local A = require("src.zelda.alttp.Actors")
  local cr0 = A.critter
  function A:critter(a)
    if not M.disabled and M.TYPES[a.type] and T(self.game) and self.game.link and require("src.zelda.alttp.Fall101").ready(self.game) then
      return M.update(self, a, self.game.link)
    end
    return cr0(self, a)
  end
  local S = require("src.zelda.alttp.Sprites")
  local da0 = S.drawActor
  function S:drawActor(a, x, y, frame, room)
    if a.critter102 and not M.disabled and not a.fall101 then
      local ok, r = pcall(M.draw, self, a, x, y)
      if ok and r then return true end
    end
    return da0(self, a, x, y, frame, room)
  end
end

return M
