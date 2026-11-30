-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 102: the pit fall's sounds (r101 left them out of Fall101).
-- Traced on the GBA:
--   SpriteModule_Fall2 (0x080C8784), the standing part (delay >= 0x40, not
--     OAM flags 5): on frames where (delay & 7) | +0x9AD (submodule) |
--     +0x1605 is 0 the distress cry (`movs r1, #0x65` 0x080C87EE, the
--     panned sfx3 call 0x080CF140; the SNES's 0x31); then at delay 0x3D
--     (`cmp r0, #0x3d` 0x080C8846) the fall (`movs r1, #0x6c` 0x080C884C,
--     0x080CF0AC; the SNES's 0x20).
--   Sprite_Func8 (0x080C8094, the overworld fall): the fall sound at once
--     (`movs r1, #0x6c` 0x080C80B0).
-- The immediates and the two calls are checked at import.
-- OURS: the sounds play without pan (as every port sound).

local bit = require("bit")
local band = bit.band

local M = { NAME = "fall102" }

M.IMMS = {
  mask = { 0x080C87D4, 0x2007 }, cry = { 0x080C87EE, 0x2165 }, at = { 0x080C8846, 0x283D },
  fall = { 0x080C884C, 0x216C }, owFall = { 0x080C80B0, 0x216C },
}
M.CALLS = { { 0x080C87F0, 0x080CF140 }, { 0x080C884E, 0x080CF0AC }, { 0x080C80B2, 0x080CF0AC } }

local function off(a) return a - 0x08000000 end
local function bl(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h1, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(h2, 0x7FF) * 2
end
M.bl = bl

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok, t = true, {}
  for k, e in pairs(M.IMMS) do
    local h = rom:u16(off(e[1]))
    if h ~= e[2] then ok = false end
    t[k] = band(h, 0xFF)
  end
  for _, c in ipairs(M.CALLS) do if bl(rom, c[1]) ~= c[2] then ok = false end end
  if check then check(ok, "fall102: the fall sounds (immediates, calls)") end
  if not ok then return {} end
  return t
end

local function T(game) local t = game and game.data and game.data.t and game.data.t.fall102 return t and t.cry and t or nil end
M.tabs = T
local function sfx(game, id, ev) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, ev) end end

-- after one frame of the fall (Fall101.fallFrame): the sounds by the delay it left
function M.after(actors, a)
  local game = actors.game
  local t = T(game)
  local f = a.fall101
  if not (t and f) or f.ow then return end
  local FT = require("src.zelda.alttp.Fall101").tabs(game)
  local d = f.delay
  if FT and d >= FT.stand then
    if band(d, t.mask) == 0 then sfx(game, t.cry, "fallcry"); game.fallCries102 = (game.fallCries102 or 0) + 1 end
  elseif d == t.at then
    sfx(game, t.fall, "fall"); game.fallSounds102 = (game.fallSounds102 or 0) + 1
  end
end

function M.install(G)
  if G.fall102Installed then return end
  G.fall102Installed = true
  local F = require("src.zelda.alttp.Fall101")
  local ff0 = F.fallFrame
  function F.fallFrame(actors, a)
    local r = ff0(actors, a)
    if not M.disabled then M.after(actors, a) end
    return r
  end
  local fl0 = F.floor
  function F.floor(actors, a)
    local r = fl0(actors, a)
    if r and not M.disabled and a.fall101 and a.fall101.ow then
      local t = T(actors.game)
      if t then sfx(actors.game, t.owFall, "fall"); actors.game.fallSounds102 = (actors.game.fallSounds102 or 0) + 1 end
    end
    return r
  end
end

return M
