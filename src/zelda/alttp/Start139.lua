-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 139: THE STARTING POINTS' PALACE AND LEVEL BYTES, AND +0xB1E FROM
-- THE ENTRANCE'S LOW NIBBLE.
--
-- The two room loaders read their records differently (traced on the GBA):
--   * the entrance loader (record = 0x08150EC4 + n * 0x2C, `mov ip`
--     0x08078AD2): +0x20 (`adds r0, #0x20` 0x08078DB8, `ldrsb`) -> +0xAB2
--     (the palace, the literal at 0x08078DBE), +0x22 (`adds r2, #0x22`
--     0x08078DD2) -> +0xA10 = byte >> 4 (0x08078DD6), +0xB1E = byte & 0xF
--     (`movs r2, #0xF` 0x08078DE2, the literal 0xB1E at 0x08078DE8);
--   * the starting-point loader 0x08078F64 (record = the literal at
--     0x08078F7A + which * `movs r0, #0x2C` 0x08078F74): a halfword at +0x20
--     (`ldrh [ip, #0x20]` 0x080790E4) -> +0x9DE, +0x22 (`adds r0, #0x22`
--     0x080790EE) -> +0xAB2 (the literal at 0x080790F2), +0x23 (`adds r2,
--     #0x23` 0x08079100) -> +0xA10 = byte >> 4 (0x08079104), +0xB1E =
--     byte & 0xF (`movs r2, #0xF` 0x08079110, +0xAB2 + `adds r5, #0x6C`
--     0x08079116).
-- Found (r139, goal 4's check of Stair138's entrance approximation): the
-- port read the starting points with the entrance layout -- the palace at
-- +0x20 (the low byte of the halfword) and the level byte at +0x22 (the
-- palace). Staged (probe139c): a continue at Link's house started on the
-- LOWER level with palace 0 (the HUD's key counter shown in the house); the
-- Sanctuary's / the mountain caves' / the castle's starting points had wrong
-- palace bytes too. And Stair138 took +0xB1E on an entrance / continue as
-- the level Link starts on (the high nibble); the cartridge stores the low
-- nibble, which differs for 15 of the 137 entrances (the high nibble 0, the
-- low 1) and for four starting points -- room 0xFD's spiral stairs then
-- take RepositionLinkAfterSpiralStairs' other table entry.
-- Now: the starting point records get the palace / level bytes from the
-- import (the loader's offsets read from its code, the bytes from the
-- records), patched once into roomIdx.startPoints before Game:enterStart;
-- Stair138's +0xB1E on a new interior is the entrance's (or starting
-- point's) level byte & 0xF.
-- OURS: the starting point's +0x9DE halfword is not used by the port.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "start139" }

M.SITES = {
  entIp = 0x08078AD2, entBaseLit = 0x08078ACE,
  entPalAdd = 0x08078DB8, entPalLit = 0x08078DBE, entPlaneAdd = 0x08078DD2, entShift = 0x08078DD6,
  entMask = 0x08078DE2, entB1eLit = 0x08078DE8,
  spBaseLit = 0x08078F7A, spStride = 0x08078F74,
  spPalAdd = 0x080790EE, spPalLit = 0x080790F2, spPlaneAdd = 0x08079100, spShift = 0x08079104,
  spMask = 0x08079110, spB1eAdd = 0x08079116,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32 and R and R.startPoints and R.startPointCount) then return {} end
  local S = M.SITES
  local function h(a) return rom:u16(a - 0x08000000) end
  local t = {}
  t.entPal = imm8(rom, S.entPalAdd, 0xFF00, 0x3000)        -- adds r0, #n
  t.entPlane = imm8(rom, S.entPlaneAdd, 0xFF00, 0x3200)    -- adds r2, #n
  t.spPal = imm8(rom, S.spPalAdd, 0xFF00, 0x3000)
  t.spPlane = imm8(rom, S.spPlaneAdd, 0xFF00, 0x3200)
  t.stride = imm8(rom, S.spStride, 0xFF00, 0x2000)          -- movs r0, #n
  local spBase = lit(rom, S.spBaseLit)
  local entBase = lit(rom, S.entBaseLit)
  local b1eAdd = imm8(rom, S.spB1eAdd, 0xFF00, 0x3500)       -- adds r5, #n
  local ok = t.entPal and t.entPlane and t.spPal and t.spPlane and t.stride and spBase and entBase and b1eAdd
    and h(S.entIp) == 0x468C                                  -- mov ip, r1
    and lit(rom, S.entPalLit) == 0xAB2 and lit(rom, S.spPalLit) == 0xAB2
    and lit(rom, S.entB1eLit) == 0xB1E and 0xAB2 + b1eAdd == 0xB1E
    and band(h(S.entShift), 0xFFC0) == 0x0900 and band(h(S.spShift), 0xFFC0) == 0x0900   -- lsrs #4
    and imm8(rom, S.entMask, 0xFF00, 0x2200) == 0xF and imm8(rom, S.spMask, 0xFF00, 0x2200) == 0xF
    and spBase - 0x08000000 == R.startPoints and entBase - 0x08000000 == R.entrances
    and t.stride == R.entranceLen
  if ok then
    t.palace, t.plane = {}, {}
    for i = 0, R.startPointCount - 1 do
      local o = R.startPoints + i * t.stride
      t.palace[i + 1] = rom:u8(o + t.spPal)
      t.plane[i + 1] = rom:u8(o + t.spPlane)
    end
  end
  if check then check(ok, "start139: the entrance / starting-point loaders' palace and level offsets") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function tab(game) return game and game.data and game.data.t and game.data.t[M.NAME] end
M.tab = tab
function M.on(game) local t = tab(game) return not M.disabled and t ~= nil and t.ok == true end

-- the starting point records as the cartridge's loader reads them (once per record)
function M.fixStartPoints(game)
  local t = tab(game)
  local sps = game.data.roomIdx and game.data.roomIdx.startPoints
  if not (M.on(game) and sps) then return 0 end
  local n = 0
  for i, sp in ipairs(sps) do
    if not sp.start139 and t.palace[i] and t.plane[i] then
      sp.palaceOld, sp.planeOld = sp.palace, sp.plane
      sp.palace, sp.plane, sp.start139 = t.palace[i], t.plane[i], true
      n = n + 1
    end
  end
  return n
end

-- +0xB1E as an entrance / starting point leaves it: the level byte's low nibble
function M.b1e(entrance)
  local p = entrance and entrance.plane
  if not p then return nil end
  return band(p, 0xF)
end
function M.level(entrance)
  local p = entrance and entrance.plane
  if not p then return nil end
  return rshift(p, 4)
end

function M.install(G)
  if G.start139Installed then return end
  G.start139Installed = true
  local es0 = G.enterStart
  function G:enterStart(i, entranceId)
    M.fixStartPoints(self)
    return es0(self, i, entranceId)
  end
  local S138 = require("src.zelda.alttp.Stair138")
  local tr0 = S138.track
  S138.track = function(prev, b1e, obj, room, lower, hops)
    if (not prev or prev.obj ~= obj) and obj and obj.entrance and not M.disabled
       and obj.data and obj.data.t and obj.data.t[M.NAME] and obj.data.t[M.NAME].ok then
      local b = M.b1e(obj.entrance)
      if b then return b end
    end
    return tr0(prev, b1e, obj, room, lower, hops)
  end
end

return M
