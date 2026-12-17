-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 148: A THROWN BOMB'S FIRST ARC, ITS LANDINGS COUNT AND ITS SOUNDS.
--
-- Traced on the GBA (the bomb's carried / thrown routine 0x0811A234):
--   * the lift: the lift timer +0x1844 starts at the table at the literal of
--     0x0811A3F0 [0] (16); the next frame, with the step 0 and the timer at
--     `cmp r0, #0x10` (0x0811A456), starts `movs r1, #0xa` 0x0811A45C through
--     the ancilla pan wrapper (`bl` 0x0811A45E -> 0x080C19F8); at the last lift
--     step the altitude +0xA92 is `movs r1, #0x11` (0x0811A4C2).
--   * the throw (0x0811A51C): the direction = Link's facing (+0x16D5 >> 1);
--     the z speed +0xA88 = `movs r1, #0x18` (0x0811A538: 24 / 16 px), the y /
--     x speeds (+0xDED / +0xDF7, 1/16 px) from the tables at the literals of
--     0x0811A542 / 0x0811A550 by the direction (32 / 16 = 2 px a frame), the
--     landing count +0x1818 = `movs r1, #1` (0x0811A566), and `movs r1, #0xb`
--     (0x0811A58A) through the pan wrapper (`bl` 0x0811A58C); then each frame
--     the z speed - 2 (Bomb147's gravity) before the move.
-- Found: the port threw a bomb as a pot (Carry.lua: 4 px a frame, z 14 with
-- no rise, gravity 0.25), counted its landings from 0 (Bomb147: three landings,
-- two bounces -- the cartridge's count starts at 1: a bounce and the stop),
-- and played the sprites' lift / throw sounds (0x080C7D60 / 0x080C7DBE: the
-- carried sprite's code) for the bomb ancilla.
-- Now: a thrown bomb flies from the lifted altitude (its picture kept in place)
-- with the cartridge's speeds and gravity; the landing count starts at 1; the
-- bomb's own lift (a frame after the lift starts) and throw sounds at its spot.

local M = { NAME = "bomb148" }

M.SITES = {
  throwZ = 0x0811A538, yLit = 0x0811A542, xLit = 0x0811A550, count = 0x0811A566, throwSnd = 0x0811A58A, throwCall = 0x0811A58C,
  liftCmp = 0x0811A456, liftSnd = 0x0811A45C, liftCall = 0x0811A45E, liftZ = 0x0811A4C2, wrap = 0x080C19F8,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function s8(v) return v >= 128 and v - 256 or v end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  t.z0 = imm8(rom, S.throwZ, 0xFF00, 0x2100)
  local yl, xl = lit(rom, S.yLit), lit(rom, S.xLit)
  t.count = imm8(rom, S.count, 0xFF00, 0x2100)
  t.throwId = imm8(rom, S.throwSnd, 0xFF00, 0x2100)
  t.liftId = imm8(rom, S.liftSnd, 0xFF00, 0x2100)
  t.liftAt = imm8(rom, S.liftCmp, 0xFF00, 0x2800)
  t.zLift = imm8(rom, S.liftZ, 0xFF00, 0x2100)
  local ok = t.z0 and yl and xl and t.count and t.throwId and t.liftId and t.liftAt and t.zLift
    and blTarget(rom, S.throwCall) == S.wrap and blTarget(rom, S.liftCall) == S.wrap and true or false
  if ok then
    t.vy, t.vx = {}, {}
    for d = 0, 3 do
      t.vy[d] = s8(rom:u8(yl - 0x08000000 + d))
      t.vx[d] = s8(rom:u8(xl - 0x08000000 + d))
    end
    -- relations: up / down move on y only, left / right on x only
    ok = t.vy[0] < 0 and t.vy[1] > 0 and t.vx[0] == 0 and t.vx[1] == 0 and t.vx[2] < 0 and t.vx[3] > 0 and t.vy[2] == 0 and t.vy[3] == 0
  end
  if check then check(ok == true, "bomb148: a thrown bomb's first arc / count / sounds (immediates, speed tables via their literals, pan calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the thrown bomb's flight: speeds in px a frame (1/16 units / 16), Bomb147's gravity (g147)
function M.flight(t, dir)
  return { vx = t.vx[dir] / 16, vy = t.vy[dir] / 16, zv = t.z0 / 16, g147 = true, b148 = true }
end

local function snd(game, id, ev, a)
  local Sfx = require("src.zelda.alttp.Sfx")
  local P = require("src.zelda.alttp.Pan141")
  pcall(Sfx.start, game, id, ev, a and P.spot(game, a.x, a.y))
  game.bomb148Sounds = (game.bomb148Sounds or 0) + 1
end

function M.install(G)
  if G.bomb148Installed then return end
  G.bomb148Installed = true
  -- the sprites' lift / throw sounds are not the bomb's
  local Sfx = require("src.zelda.alttp.Sfx")
  if not Sfx.bomb148 then
    Sfx.bomb148 = true
    local play0 = Sfx.play
    Sfx.play = function(game, ev, ...)
      if game and game.bomb148Quiet and (ev == "throw" or ev == "lift") and T(game) then return nil end
      return play0(game, ev, ...)
    end
  end
  local lift0 = G.startLift
  if lift0 then
    function G:startLift(obj, ...)
      local t = not M.disabled and T(self)
      if not (t and type(obj) == "table" and obj.bomb) then return lift0(self, obj, ...) end
      self.bomb148Quiet = true
      local ok, r = pcall(lift0, self, obj, ...)
      self.bomb148Quiet = nil
      if not ok then error(r, 0) end
      obj.bomb.lift148 = 1   -- the sound on the next frame (the timer's compare)
      return r
    end
  end
  local th0 = G.throwCarried
  if th0 then
    function G:throwCarried(...)
      local t = not M.disabled and T(self)
      local c = self.carry
      local b = c and c.phase ~= "throw" and c.obj and c.obj.bomb
      if not (t and b) then return th0(self, ...) end
      self.bomb148Quiet = true
      local ok, r = pcall(th0, self, ...)
      self.bomb148Quiet = nil
      if not ok then error(r, 0) end
      if b.fly then
        local dir = math.floor((self.link.facing or 0) / 2) % 4
        b.fly = M.flight(t, dir)
        -- the lifted altitude (the picture kept where it was: y - z)
        local z = b.z or 0
        b.y = (b.y or 0) + (t.zLift - z)
        b.z = t.zLift
        b.n147 = t.count   -- Bomb147's landing count, from the throw's value
        snd(self, t.throwId, "bombThrow", b)
        self.bomb148Throws = (self.bomb148Throws or 0) + 1
      end
      return r
    end
  end
  local bf0 = G.bombFrame
  if bf0 then
    function G:bombFrame(a, ...)
      local t = not M.disabled and type(a) == "table" and T(self)
      if t and a.lift148 then
        a.lift148 = a.lift148 - 1
        if a.lift148 <= 0 then a.lift148 = nil; snd(self, t.liftId, "bombLift", a) end
      end
      -- the landing test is the altitude BELOW 0 (`ldrsb` / `cmp r1, #0` / `blt` 0x0811A63E..0x0811A644): a bounce that
      -- comes down to exactly 0 flies one more frame (Items.lua lands at <= 0)
      local f = a.fly
      local b47 = require("src.zelda.alttp.Bomb147").T(self)
      if t and f and f.g147 and b47 and not a.held then
        local z1 = (a.z or 0) + f.zv - b47.grav / 16
        if math.abs(z1) < 1e-9 then a.z = (a.z or 0) + 1e-6; self.bomb148Zero = (self.bomb148Zero or 0) + 1 end
      end
      return bf0(self, a, ...)
    end
  end
end

return M
