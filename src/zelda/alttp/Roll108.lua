-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 108: WHERE THE STAFF ROLL'S LINES ARE ON THE GBA'S SCREEN.
--
-- Ending104 drew credit line i at y = 8i - scroll + 160 and Ending27 stopped
-- the roll at scroll = count * 8: every line entered at the screen's bottom
-- as it was "written", and the roll stopped with the last line (TOTAL LIVES
-- USED, two rows) half under the 160-line screen -- it showed below the cool
-- background in every display mode. The GBA (traced, kit r108/py108):
--
--   * THE SCROLL. Credits_FadeColorAndBeginAnimating (0x080B8DE4) moves
--     0x03002230 + 0x95A (`ldr r6, =0x95A` 0x080B8F26) by one every 4th frame;
--     the VBlank copy (default path, 0x08068978 `ldr r3, =0x95A`) writes it to
--     BG0VOFS -- BG0 is the text layer (map 64 x 64 at 0x06008000, cleared by
--     EndSequence_32's CpuSet 0x01001000).
--   * THE ROWS. Credits_AddNextAttribution (0x080BB340) writes line R (= the
--     scroll >> 3 when the scroll is a multiple of 8, `movs r0, #7` 0x080B8F72)
--     at the row address 0x0A02 (EndSequence_32 starts it at 0x6800, `movs r0,
--     #0x68` 0x080B8B6E; + 0x20 a line, `adds r2, #0x20` 0x080BB5BC). The SNES
--     word address becomes a GBA map offset: x = (row address + col + 0x400)
--     * 2 (`movs r4, #0x80; lsls r4, #3` 0x080BB5D2), offset = (x & 0x7FF) |
--     ((x & 0x800) << 1) (literal 0x7FF, `movs r4, #0x80; lsls r4, #4`
--     0x080BB5E2): the + 0x400 puts line 0 in the map's lower half (row 32),
--     so line i is at BG y = (8i + 256) mod 512 and on the screen at
--     (8i + 256 - scroll) mod 512: a line enters the 160-line screen 96 scroll
--     steps after it is written.
--   * THE STOP. The roll stops at scroll = count * 8 + 0xC0 (`lsls r0, r3, #3;
--     adds r0, #0xc0` 0x080B8F2E): the last line rests at y = 56.
--
-- Every number above is read at import ({} -> Ending104 / Ending27's own).
-- OURS: the scroll starts at 0 (0x95A is cleared at 0x080B6D96 before the
-- credits, and the roll's line numbers -- scroll >> 3 -- only follow on from 0).

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "roll108" }

M.CODE = {
  scrollLit = 0x080B8F26, vblankLit = 0x08068978, scrollVar = 0x95A,
  stopShift = { 0x080B8F2E, 0x00D8 },   -- lsls r0, r3, #3
  stopAdd = 0x080B8F30,                 -- adds r0, #imm
  mask7 = { 0x080B8F72, 0x2007 },       -- movs r0, #7 (a line every 8 steps)
  rowBase = 0x080B8B6E,                 -- movs r0, #imm (the row address' high byte)
  stride = 0x080BB5BC,                  -- adds r2, #imm
  plus = { 0x080BB5D2, 0x080BB5D4 },    -- movs r4, #0x80; lsls r4, r4, #3
  maskLit = 0x080BB5DA,                 -- ldr r5, =0x7FF
  half = { 0x080BB5E2, 0x080BB5E4 },    -- movs r4, #0x80; lsls r4, r4, #4
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
-- movs rd, #imm8 then lsls rd, rd, #n -> imm8 << n
local function movLsl(rom, a, b)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(b))
  if band(h1, 0xF800) ~= 0x2000 or band(h2, 0xF800) ~= 0x0000 then return nil end
  return lshift(band(h1, 0xFF), band(rshift(h2, 6), 31))
end
M.ldrLit, M.movLsl = ldrLit, movLsl

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = ldrLit(rom, C.scrollLit) == C.scrollVar and ldrLit(rom, C.vblankLit) == C.scrollVar
  ok = ok and rom:u16(off(C.stopShift[1])) == C.stopShift[2] and rom:u16(off(C.mask7[1])) == C.mask7[2]
  local h = rom:u16(off(C.stopAdd))
  if band(h, 0xFF00) ~= 0x3000 then ok = false end
  t.stopAdd = band(h, 0xFF)
  h = rom:u16(off(C.rowBase))
  if band(h, 0xF800) ~= 0x2000 then ok = false end
  t.rowBase = lshift(band(h, 0xFF), 8)
  h = rom:u16(off(C.stride))
  if band(h, 0xF800) ~= 0x3000 then ok = false end
  t.stride = band(h, 0xFF)
  t.plus = movLsl(rom, C.plus[1], C.plus[2])
  t.mask = ldrLit(rom, C.maskLit)
  t.half = movLsl(rom, C.half[1], C.half[2])
  ok = ok and t.plus and t.mask and t.half and t.stride == 0x20 and t.mask + 1 == t.half and true or false
  check(ok, "roll108: the staff roll's text rows (row address, GBA map offset, BG0 scroll, the stop)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.stride and t
end
M.T = T

-- line i's BG y (0..511) in the 64 x 64 text map
function M.bgY(t, i)
  local x = (t.rowBase + i * t.stride + t.plus) * 2
  local o = bor(band(x, t.mask), lshift(band(x, t.half), 1))
  -- 64 bytes a row in a 32-wide screen block; the second block row starts at 0x1000
  local row = band(rshift(o, 6), 31) + (band(o, 0x1000) ~= 0 and 32 or 0)
  return row * 8
end
-- line i's screen y for the BG0 scroll s (-512 < y; visible when -8 < y < 160)
function M.screenY(t, i, s)
  local y = (M.bgY(t, i) - s) % 512
  if y >= 512 - 8 then y = y - 512 end
  return y
end
function M.stop(t, count) return count * 8 + t.stopAdd end

-- the lines on the screen at scroll s (count n): { { i, y }, ... }. Line R is
-- written (its row cleared first) when the scroll reaches 8R, also past the
-- count, so a row holds only the last of the lines that share it
function M.lines(t, s, n)
  local out = {}
  local w = math.floor(s / 8)
  for i = math.max(0, w - 63), math.min(n - 1, w) do
    local y = M.screenY(t, i, s)
    if y > -8 and y < 160 then out[#out + 1] = { i, y } end
  end
  return out
end

function M.drawRoll(game, e)
  local t = T(game)
  local E104 = require("src.zelda.alttp.Ending104")
  local t4 = E104.T(game)
  if not (t and t4) then return false end
  for _, q in ipairs(M.lines(t, e.scroll or 0, t4.creditCount or 0)) do
    local l = t4.credits[q[1]]
    if l then
      local im = E104.rowImage(t4, "c" .. q[1], l.w)
      if im then love.graphics.draw(im, l.col * 8, q[2]) end
    end
  end
  game.roll108Draws = (game.roll108Draws or 0) + 1
  return true
end

function M.install(G)
  if G.roll108Installed then return end
  G.roll108Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local rs0 = E.rollStop
  function E.rollStop(game, count)
    local t = not M.disabled and T(game)
    if t then return M.stop(t, count) end
    if rs0 then return rs0(game, count) end
    return nil
  end
  local E104 = require("src.zelda.alttp.Ending104")
  local dr0 = E104.drawRoll
  function E104.drawRoll(game, e)
    if not M.disabled and T(game) and M.drawRoll(game, e) then return true end
    return dr0(game, e)
  end
end

return M
