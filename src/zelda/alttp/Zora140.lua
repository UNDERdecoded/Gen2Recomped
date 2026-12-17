-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 140: WHERE THE ZORA TESTS THE WATER BEFORE IT SURFACES.
--
-- Traced on the GBA: the Zora's state 0 (0x080E85D0) moves it to home +
-- the random offsets, `bl` 0x080C79F8 (0x080E8668) and surfaces only when
-- the halfword +0x15E2 (sprite_tiletype, the literal at 0x080E866C) is
-- `cmp r0, #8` (0x080E8672: deep water). 0x080C79F8 -> 0x080C6F48
-- (Sprite_CheckTileCollision) -> 0x080C7014 (one layer outdoors): with
-- flags2 bit 0x20 (+0x1012, `movs r0, #0x20` 0x080C7024) it checks ONE point,
-- Sprite_CheckTileProperty(k, 0x6A) (the index = the literal of 0x080C702C -
-- the literal of 0x080C702E), and 0x080C7490 reads the point's attribute
-- into +0x15E2: x + the X table (the literal of 0x080C74FC, + the index),
-- y + the Y table (the literal of 0x080C74BE). Without the bit the last
-- check is the centre point 0x68 (0x080C70E8: the literals of 0x080C7110 /
-- 0x080C7112) after the directional ones (none for a standing sprite).
-- The Zora's flags2 has the bit (live: 0x21), so its point is (x + 3, y + 4)
-- with the import's tables.
-- Found (r140, goal 3): OwEnemies27 tested (x + 8, y + 8). On a lake's edge
-- the two points can disagree, so the port surfaced Zoras where the cartridge
-- does not and the other way round.
-- Now OwEnemies27's surfacing test asks M.attr (anchored edit there).
-- OURS: 0x080C7490's special tile ids (it remaps a few map16 tiles' types)
-- are not looked at: the port's attribute at the point is used.

local bit = require("bit")
local band = bit.band

local M = { NAME = "zora140" }

M.SITES = {
  call = 0x080E8668, target = 0x080C79F8, typeLit = 0x080E866C, deep = 0x080E8672,
  flag = 0x080C7024, idxA = 0x080C702C, idxB = 0x080C702E, cA = 0x080C7110, cB = 0x080C7112,
  xLit = 0x080C74FC, yLit = 0x080C74BE,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local t = {}
  local a, b = lit(rom, S.idxA), lit(rom, S.idxB)
  local c1, c2 = lit(rom, S.cA), lit(rom, S.cB)
  local xb, yb = lit(rom, S.xLit), lit(rom, S.yLit)
  t.flag = imm8(rom, S.flag, 0xFF00, 0x2000)
  t.deep = imm8(rom, S.deep, 0xFF00, 0x2800)
  local ok = a and b and c1 and c2 and xb and yb and t.flag and t.deep
    and blTarget(rom, S.call) == S.target and lit(rom, S.typeLit) == 0x15E2
    and b == xb and c2 == xb and a > b and c1 > c2 and a - b < 0x80 and c1 - c2 < 0x80
  if ok then
    local function s16(o) local v = rom:u16(o - 0x08000000) return v >= 0x8000 and v - 0x10000 or v end
    local one, mid = a - b, c1 - c2
    t.one = { x = s16(xb + one), y = s16(yb + one) }
    t.mid = { x = s16(xb + mid), y = s16(yb + mid) }
    ok = math.abs(t.one.x) < 32 and math.abs(t.one.y) < 32 and math.abs(t.mid.x) < 32 and math.abs(t.mid.y) < 32
  end
  if check then check(ok == true, "zora140: the Zora's water test (Sprite_CheckTileCollision's point, its tables via literals, the deep compare)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function tab(game) return game and game.data and game.data.t and game.data.t[M.NAME] end
M.tab = tab

-- the point the cartridge tests for this sprite (nil without the import)
function M.point(t, a)
  if not (t and t.ok) then return nil end
  local p = (band(a.flags2 or 0, t.flag) ~= 0) and t.one or t.mid
  return a.x + p.x, a.y + p.y
end

-- the attribute the surfacing test compares (the port's old point without the import)
function M.attr(game, a)
  local x, y
  if not M.disabled then x, y = M.point(tab(game), a) end
  if not x then x, y = a.x + 8, a.y + 8 end
  M.tests = (M.tests or 0) + 1
  return game.ow:attrAt(game.link.world, x, y)
end

-- the deep-water value the Zora compares with (8 without the import)
function M.deep(game)
  local t = tab(game)
  return (not M.disabled and t and t.ok and t.deep) or 8
end

function M.install(G)
  if G.zora140Installed then return end
  G.zora140Installed = true
end

return M
