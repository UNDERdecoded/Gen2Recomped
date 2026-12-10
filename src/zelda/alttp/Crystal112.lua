-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 112: WHERE THE CRYSTAL MAIDEN'S CRYSTAL LIES (r110's open "the
-- crystal BG's place"), traced with the r112 kit.
--
--   The crystal is a 64 x 64 bitmap of BG3 chars (the polyhedral thread's,
--   tiles 0x380.. `=0x7380` / `=0x7388` at char base 1) whose 8 x 8 map words
--   the dungeon routine 0x0806EEE0 writes into BG3's map: the room is looked up
--   in the 7 maiden rooms (`ldr r3, =0x0814CB7C`, from the last entry down),
--   its kCrystal_Tab0 word (`ldr r2, =0x0814CDA0` at 0x0806EF1C) is a SNES
--   tilemap offset turned into the GBA's 64 x 64 map by 0x08080380 (the call
--   at 0x0806EF4C: (w & `=0x303F`) | (w & 0x40) << 5 | (w & 0xF80) >> 1), 8
--   columns (`movs r5, #7`) by 2 x 4 rows (`movs r0, #4` to +0x978, the second
--   row 0x100 bytes below). With BG1 / BG2 off (CrystalCutscene_Initialize's
--   DISPCNT & `=0xF9FF`) the VBlank copy's 0x1900 branch (0x08068758) scrolls
--   BG3 by BG1's scroll (+0xA2E / +0xA32), the room's camera.
--   So the bitmap's top-left is the room point of that map cell -- the
--   quadrant's (96, 96) for every maiden room -- and not r110's "model centre
--   on the maiden" (one pixel left, four low).
--
-- OURS: only the place changes (Crystal110 still draws the bitmap); the room
-- BGs turned off during the cutscene (DISPCNT & 0xF9FF) are not followed.

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "crystal112" }

M.SITES = { rooms = 0x0806EF00, words = 0x0806EF1C, call = 0x0806EF4C, conv = 0x08080380,
            colImm = { 0x0806EF42, 0x2500 }, rowImm = { 0x0806EF32, 0x2000 },
            m40 = { 0x08080382, 0x2200 }, mF8 = { 0x08080388, 0x2100 }, mLit = 0x08080390,
            dispLit = 0x0812720A }

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end

-- 0x08080380 and the GBA 64 x 64 map: a SNES tilemap offset -> the room point
function M.place(w, m)
  local o = bor(band(w, m.keep), lshift(band(w, m.bit), m.bitShift), rshift(band(w, m.rows), 1))
  local hw = rshift(o, 1)
  local block, within = math.floor(hw / 1024), hw % 1024
  return (block % 2) * 256 + (within % 32) * 8, math.floor(block / 2) * 256 + math.floor(within / 32) * 8
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local S = M.SITES
  local Tri = require("src.zelda.alttp.Tri112")
  local ra, wa, keep, disp = lit(rom, S.rooms), lit(rom, S.words), lit(rom, S.mLit), lit(rom, S.dispLit)
  local col, row = imm8(rom, S.colImm[1], S.colImm[2]), imm8(rom, S.rowImm[1], S.rowImm[2])
  local b40, f8 = imm8(rom, S.m40[1], S.m40[2]), imm8(rom, S.mF8[1], S.mF8[2])
  local ok = ra and wa and keep and disp and col and row and b40 and f8 and Tri.blTarget(rom, S.call) == S.conv
             and rom:u16(off(S.conv + 6)) == 0x0152 and rom:u16(off(S.conv + 10)) == 0x0109   -- lsls r2, #5 / lsls r1, #4
  if not ok then check(false, "crystal112: the maiden crystal's map placement (code)") return {} end
  local m = { keep = keep, bit = b40, bitShift = 5, rows = f8 * 16 }
  local t = { rooms = {}, words = {}, x = {}, y = {}, cols = col + 1, rows = row * 2, hideBg = band(disp, 0x600) == 0 }
  for i = 0, 6 do
    t.rooms[i + 1] = rom:u16(off(ra) + i * 2)
    t.words[i + 1] = rom:u16(off(wa) + i * 2)
    t.x[i + 1], t.y[i + 1] = M.place(t.words[i + 1], m)
  end
  ok = t.cols == 8 and t.rows == 8 and t.hideBg
  for i = 1, 7 do ok = ok and t.rooms[i] < 0x128 and t.x[i] % 256 == t.x[1] % 256 and t.y[i] % 256 == t.y[1] % 256 end
  check(ok, "crystal112: the maiden rooms / crystal cells")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.rooms and t.rooms[1] and t
end
M.T = T

-- the bitmap's room point for a room (the last match from the end, as the GBA's
-- search); nil when the room is not one of them
function M.cell(t, room)
  for i = 7, 1, -1 do if t.rooms[i] == room then return t.x[i], t.y[i] end end
  return nil
end

function M.install(G)
  if G.crystal112Installed then return end
  G.crystal112Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local C110 = require("src.zelda.alttp.Crystal110")
  local d0 = E.crystalDraw
  if not d0 then return end
  E.crystalDraw = function(game, a, sx, sy, when)
    local t = T(game)
    local t110 = C110.T and C110.T(game)
    local room = game.interior and game.interior.room
    local cx, cy
    if t and t110 and room and not M.disabled then cx, cy = M.cell(t, room) end
    if cx then
      -- Crystal110 draws at (sx + 8 - (base + 1), sy + 8 - base); the camera is a - (sx, sy)
      local camX, camY = a.x - sx, a.y - sy
      sx = cx - camX - 8 + t110.base + 1
      sy = cy - camY - 8 + t110.base
      game.crystal112Places = (game.crystal112Places or 0) + 1
    end
    return d0(game, a, sx, sy, when)
  end
end

return M
