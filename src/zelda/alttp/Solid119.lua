-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 119: WHAT AN OVERWORLD TILE ATTRIBUTE DOES TO LINK, FROM ITS HANDLER.
--
-- Overworld.lua's O.SOLID was a hand-written attribute list. On the GBA the
-- outdoor tile test (0x080A05A8) reads the attribute under a probe (0x080691D8,
-- stored at +0x96C) and calls its handler from the table at the literal of
-- 0x080A05EA; every handler ORs the probe's bit (+0x974) into the bitmask of
-- its class: +0x97C the walls (the doorways put it in the high nibble),
-- +0x978 the diagonal walls, +0x17D0 deep water, +0x1802 the ledge-flag tiles,
-- +0x17D2 plain ground, and so on.
--
-- Here each attribute's handler runs at import (FrontRun, the probe bit 1,
-- the attribute hooked in): the classes are which of those bitmasks it set.
--   wall     +0x97C & 0x0F   (the doorways' +0x97C & 0xF0 is not a wall)
--   diag     +0x978
--   water    +0x17D0          (deep water; Swim.lua lets the swimmer in)
--   ledge    +0x1802          (the ledge-flag tiles the port keeps walls)
-- O.SOLID is their union (filled in place when the overworld is made). The
-- union is the port's: its one "solid" test stands for the walk's four
-- separate bitmasks (Walk80 / Doors.move, the hookshot, the lift / throw
-- tests, actors); the ledges' hop directions (O.LEDGE) stay the port's.
--
-- Against the old list: the same, except 0x6C-0x6F (the plain ground handler
-- on the GBA; no overworld map uses them) are no longer walls and 0x46, 0x67,
-- 0xC0-0xCF, 0xF0-0xFF (wall handlers) are -- of those only 0x46 is on a map
-- (four cells of the desert's screen 0x30).

local bit = require("bit")
local band = bit.band

local M = { NAME = "solid119" }

M.A = {
  base = 0x03002230,
  test = 0x080A05A8, attr = 0x080691D8, tabLit = 0x080A05EA,
  bit = 0x974, attrVar = 0x96C,
  wall = 0x97C, diag = 0x978, water = 0x17D0, ledge = 0x1802, ground = 0x17D2,
}

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

-- one attribute through the outdoor tile test: the class bitmasks after it
function M.run(romStr, a)
  local FR = require("src.zelda.alttp.FrontRun")
  local A = M.A
  local S = FR.new(romStr)
  local r = S.r
  S.hooks[A.attr] = function() r[0] = a; r[15] = r[14] - r[14] % 2; return true end
  S.w16(A.base + A.bit, 1)
  pcall(S.call, A.test + 1, 200000)
  local B = A.base
  return { wall = S.r16(B + A.wall), diag = S.r16(B + A.diag), water = S.r16(B + A.water),
           ledge = S.r8(B + A.ledge), ground = S.r16(B + A.ground), seen = S.r16(B + A.attrVar) }
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local A = M.A
  local tab = lit(rom, A.tabLit)
  local ok = tab ~= nil and tab >= 0x08000000 and tab < 0x08200000 and rom:u16(off(A.test)) == 0xB500
  if not ok then check(false, "solid119: the outdoor tile test's site") return {} end
  local t = { wall = {}, diag = {}, water = {}, ledge = {} }
  local seen, ground = 0, 0
  for a = 0, 255 do
    local o = M.run(rom.data, a)
    if o.seen == a then seen = seen + 1 end
    if band(o.wall, 0x0F) ~= 0 then t.wall[#t.wall + 1] = a end
    if o.diag ~= 0 then t.diag[#t.diag + 1] = a end
    if o.water ~= 0 then t.water[#t.water + 1] = a end
    if o.ledge ~= 0 then t.ledge[#t.ledge + 1] = a end
    if o.ground ~= 0 then ground = ground + 1 end
  end
  -- every attribute went through the table; the plain ground handler has many
  ok = seen == 256 and #t.wall >= 8 and #t.diag >= 4 and #t.water >= 1 and #t.ledge >= 1 and ground >= 16
  local isWall = {}
  for _, a in ipairs(t.wall) do isWall[a] = true end
  ok = ok and not isWall[0] and isWall[1]
  if not ok then check(false, "solid119: the outdoor tile classes") return {} end
  check(true, "solid119: the outdoor tile classes")
  return t
end

-- the union into Overworld's O.SOLID (in place); data = the game's data
function M.bind(data)
  local t = data and data.t and data.t.solid119
  if not (t and t.wall) or M.bound == t then return t end
  M.bound = t
  local O = require("src.zelda.alttp.Overworld")
  local S = O.SOLID
  for k in pairs(S) do S[k] = nil end
  for _, cls in ipairs({ "wall", "diag", "water", "ledge" }) do
    for _, a in pairs(t[cls] or {}) do S[a] = true end
  end
  return t
end

function M.install(G) end

return M
