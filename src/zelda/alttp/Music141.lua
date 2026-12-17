-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 141: THE MUSIC OF A CONTINUE AT A STARTING POINT (the house's
-- music byte 3 before the sword).
--
-- Traced on the GBA: the starting-point loader 0x08078F64 takes the music
-- request +0xA46 (the literal of 0x08079156) from the record's byte `adds r0,
-- #n` (0x08079152); with progress (+0x165E) `cmp r0, #0` (0x08079168) it is
-- the literal of 0x0807916C (none); with progress `cmp r0, #n` (0x080791C2)
-- and which_starting_point `cmp r0, #n` (0x080791CC: record 7, Start140's
-- house record a file saved before the sword continues at) it is `movs r0,
-- #n` (0x080791D4).
-- Found: the port's G:enterStart started no music (a continue in the house
-- kept the front end's silence).
-- Now: G:enterStart plays the request: the record's own byte past progress
-- 0, the house record's value at progress 1 (the save makes a file saved
-- before the sword progress 1).
-- OURS: the port keeps no progress byte; a game at the port's level 0 that
-- entered record `which` came from such a save (Start140), so it counts as
-- progress 1; other starting points keep the port's music.

local bit = require("bit")
local band = bit.band

local M = { NAME = "music141" }

M.SITES = { reqLit = 0x08079156, recByte = 0x08079152, prog0 = 0x08079168, noneLit = 0x0807916C,
            prog1 = 0x080791C2, which = 0x080791CC, value = 0x080791D4, reqLit2 = 0x080791D0 }

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  t.prog = imm8(rom, S.prog1, 0xFF00, 0x2800)
  t.which = imm8(rom, S.which, 0xFF00, 0x2800)
  t.music = imm8(rom, S.value, 0xFF00, 0x2000)
  t.recOff = imm8(rom, S.recByte, 0xFF00, 0x3000)
  t.none = lit(rom, S.noneLit)
  local ok = t.prog and t.which and t.music and t.recOff and t.none == 0xFFFF
    and lit(rom, S.reqLit) == 0xA46 and lit(rom, S.reqLit2) == 0xA46 and imm8(rom, S.prog0, 0xFF00, 0x2800) == 0
  if check then check(ok == true, "music141: the starting-point loader's music request (record byte, progress / record compares, value)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the request for starting point i at the port's progress level lv (nil: the port's own)
function M.request(t, i, lv)
  if not t then return nil end
  if i == t.which and lv <= t.prog then return t.music end
  return nil
end

function M.install(G)
  if G.music141Installed then return end
  G.music141Installed = true
  local es0 = G.enterStart
  function G:enterStart(i, ...)
    local r = es0(self, i, ...)
    local t = T(self)
    if t and not M.disabled then
      local lv = require("src.zelda.alttp.Death104").progressLevel(self.progress)
      local m = M.request(t, i, lv)
      if m and self.music and self.music.playId then
        self.music:playId(m)
        self.music141 = (self.music141 or 0) + 1
      end
    end
    return r
  end
end

return M
