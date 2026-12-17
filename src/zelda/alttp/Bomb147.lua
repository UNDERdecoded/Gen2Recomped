-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: A THROWN BOMB'S LANDINGS -- THE SOUND AND THE TWO BOUNCES.
--
-- Traced on the GBA: the bomb ancilla 0x0811AC24 keeps the result of
-- 0x0811A234 (`bl` 0x0811ACC2, `mov sb, r0`) and, when it is `cmp r1, #1`
-- (0x0811B08C), starts `movs r1, #n` 0x0811B092 through the ancilla pan
-- wrapper 0x080C19F8 (the bomb's spot; Sfx "bombLand"). 0x0811A234's throw
-- state: the z speed +0xA88 loses `subs r0, #2` (0x0811A5A8) a frame; when the
-- altitude +0xA92 goes below 0 it is set to 0 and the landing count +0x1818
-- goes up; at `cmp r0, #n` 0x0811A662 (3) the bomb stops (speeds 0); else both
-- speeds (+0xDED y, +0xDF7 x, 1/16 px) keep their sign with half their size
-- (`lsrs r1, r1, #1` 0x0811A680 / 0x0811A6A8) and the z speed is the table
-- at the literal of 0x0811A6BC [x speed < 0] -- a bounce. Every landing
-- (both bounces and the stop) returns `movs r0, #1` (0x0811A6D2): three
-- landing sounds.
-- Found: the port's thrown bomb landed once, silently, and lay still.
-- Now: each landing starts the landing sound at the bomb's spot; the first
-- two bounce with the halved speeds, the table's z speed and the cartridge's
-- 2 / 16 a frame; the third stops it.
-- OURS: the throw's first arc is the port's (Carry.lua's speed / gravity).

local bit = require("bit")
local band = bit.band

local M = { NAME = "bomb147" }

M.SITES = {
  call = 0x0811ACC2, fn = 0x0811A234, keep = 0x0811ACCA, cmp1 = 0x0811B08C, id = 0x0811B092, wrapCall = 0x0811B094,
  wrap = 0x080C19F8, grav = 0x0811A5A8, stop = 0x0811A662, half1 = 0x0811A680, half2 = 0x0811A6A8, zLit = 0x0811A6BC,
  ret1 = 0x0811A6D2,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local id = imm8(rom, S.id, 0xFF00, 0x2100)          -- movs r1, #n
  local grav = imm8(rom, S.grav, 0xFF00, 0x3800)      -- subs r0, #n
  local stop = imm8(rom, S.stop, 0xFF00, 0x2800)      -- cmp r0, #n
  local zl = lit(rom, S.zLit)
  local ok = id ~= nil and grav ~= nil and stop ~= nil and zl ~= nil
    and blTarget(rom, S.call) == S.fn and rom:u16(off(S.keep)) == 0x4681 and imm8(rom, S.cmp1, 0xFF00, 0x2900) == 1
    and blTarget(rom, S.wrapCall) == S.wrap and rom:u16(off(S.half1)) == 0x0849 and rom:u16(off(S.half2)) == 0x0849
    and imm8(rom, S.ret1, 0xFF00, 0x2000) == 1
  if check then check(ok == true, "bomb147: a thrown bomb's landings (the result's keep / compare, the sound id and pan wrapper, gravity, the stop count, the halving, the z speed table via its literal, the return checked)") end
  if not ok then return {} end
  return { ok = true, id = id, grav = grav, stop = stop, zv = { [0] = rom:u8(off(zl)), rom:u8(off(zl) + 1) } }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- a speed (px a frame) with half its size in 1/16 px, the sign kept (0x0811A66E..)
function M.half(v)
  local s = math.floor(math.abs(v) * 16 + 1e-9)
  s = math.floor(s / 2)
  return (v < 0 and -s or s) / 16
end

-- one landing of a thrown bomb: the sound, then a bounce or the stop; returns the new flight or nil
function M.landed(game, t, a, f0)
  a.n147 = (a.n147 or 0) + 1
  local Sfx = require("src.zelda.alttp.Sfx")
  local P = require("src.zelda.alttp.Pan141")
  pcall(Sfx.start, game, t.id, "bombLand", P.spot(game, a.x, a.y))
  game.bomb147Landings = (game.bomb147Landings or 0) + 1
  if a.n147 >= t.stop then return nil end
  local vx = f0.vx or 0
  return { vx = M.half(vx), vy = M.half(f0.vy or 0), zv = (t.zv[vx < 0 and 1 or 0] or 0) / 16, g147 = true }
end

function M.install(G)
  if G.bomb147Installed then return end
  G.bomb147Installed = true
  local bf0 = G.bombFrame
  if not bf0 then return end
  function G:bombFrame(a, ...)
    local t = not M.disabled and type(a) == "table" and T(self)
    if not t then return bf0(self, a, ...) end
    local f0 = a.fly
    if f0 and f0.g147 then
      -- the bounce flies on the cartridge's gravity (Items.lua takes Carry's off)
      local Cy = require("src.zelda.alttp.Carry")
      f0.zv = f0.zv + Cy.GRAVITY - t.grav / 16
    end
    local r = bf0(self, a, ...)
    if f0 and a.fly == nil and not a.gone and not a.held then
      a.fly = M.landed(self, t, a, f0)
    end
    return r
  end
end

return M
