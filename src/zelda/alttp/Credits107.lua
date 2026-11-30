-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 107: THE ENDING SCENES' SPRITES (Credits_PrepAndLoadSprites and the
-- per-scene part of Credits_HandleSceneFade).
--
-- Ending104 drew the 16 credit scenes without their people / animals. The GBA
-- keeps the SNES routines (zelda3 names; the GBA's own tables, traced with the
-- r107 kit py107):
--
--   * WHO AND WHERE. Credits_PrepAndLoadSprites' loop (0x080B9454): the scene's
--     x / y lists through two pointer tables (`ldr r1, =0x08170DEC` / `ldr r1,
--     =0x08170E84`, 16 pointers each) and the count - 1 (`ldr r1,
--     =0x08170F1C`); x = (swap16(area << 1) & 0xF00) + px, y = (swap16(area >>
--     2) & 0xE00) + py outdoors, the room's 512 x 512 indoors. The sprite set /
--     palette per scene: kEnding_SpritePack / kEnding_SpritePal (literals at
--     0x080B8250 / 0x080B8258).
--   * HOW THEY LOOK. Credits_SpriteDraw_Single: kEndSequence_Dmds (32
--     pointers, literal 0x080BD8BC) to GBA draw records (8 bytes: x, y s16,
--     char, flags, -, size: the port's DMD form), a * sprite_graphics on.
--   * WHAT THEY DO. Each scene's case (the tables via their literals, below):
--     the soldiers' blink (scene 0), the birds circling (Credits_SpriteDraw_
--     CirclingBirds), the kids / dogs (Case4's delay / speed table), the
--     sparkles (Credits_SpriteDraw_AddSparkle), Ending_Func2's frame / delay
--     tables, the squirrels (MoveSquirrel), Link walking away from the
--     pedestal (Credits_SpriteDraw_WalkLinkAwayFromPedestal: Link's DMA index
--     table), scene 15's sparkle spot = frame & 3 (the GBA, 0x080BAC66; the
--     SNES read a code table), Case15's squirrel delays (GBA values).
--
-- A scene's own sprites that the cartridge runs through their AI
-- (Credits_SpriteDraw_PreexistingSpriteDraw / ActivateAndRunSprite: the
-- priest, the Zora king, the witch, the lumberjacks, the fairies, the smiths,
-- the chickens, the bee...) are drawn by the port's own sprite drawing when it
-- has one for that type (Sprites:drawActor), still (OURS: their AI's motion /
-- animation is not run here; the smiths' sparks need it and are not drawn).
-- Link's sword / shield chars in scene 5 are not drawn (OURS).

local bit = require("bit")
local band, bor, bxor, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.rshift, bit.lshift

local M = { NAME = "credits107" }

-- { literal pool address, table address, count, kind }
M.TABS = {
  pack = { 0x080B8250, 0x08170698, 17, "u8" }, pal = { 0x080B8258, 0x081706BE, 17, "u8" },
  xptr = { 0x080B9550, 0x08170DEC, 16, "ptr" }, yptr = { 0x080B9554, 0x08170E84, 16, "ptr" },
  cnt = { 0x080B9558, 0x08170F1C, 16, "u8" }, dmds = { 0x080BD8BC, 0x0817171C, 32, "ptr" },
  f2Delay = { 0x080B9248, 0x08170AF8, 27, "u8" }, f2Gfx = { 0x080B924C, 0x08170B13, 29, "s8" },
  birdAcc = { 0x080B92FC, 0x08170B2E, 2, "s8" }, birdTX = { 0x080B9300, 0x08170B30, 2, "s8" },
  birdTY = { 0x080B9310, 0x08170B32, 2, "s8" }, f5X = { 0x080B9398, 0x08170B34, 4, "s8" },
  f5Y = { 0x080B93A0, 0x08170B38, 4, "s8" }, f3Delay = { 0x080B9450, 0x08170B3C, 6, "u8" },
  c15X = { 0x080BAD38, 0x08170B42, 4, "u8" }, c15Y = { 0x080BAD3C, 0x08170B46, 4, "u8" },
  c0Tab1 = { 0x080B9970, 0x08170F47, 12, "u8" }, c0Tab0 = { 0x080B9974, 0x08170F53, 12, "u8" },
  c0Oam = { 0x080B996C, 0x08170F5F, 12, "u8" }, c2Delay = { 0x080B9B4C, 0x08170F6B, 2, "u8" },
  c2Tab2 = { 0x080B9B60, 0x08170F6D, 5, "u8" }, c2Tab3 = { 0x080B9B64, 0x08170F72, 5, "u8" },
  c2Tab1 = { 0x080B9B3C, 0x08170F7B, 2, "s8" }, c3Gfx = { 0x080B9C18, 0x08170F7D, 4, "u8" },
  c4Tab1 = { 0x080B9DD4, 0x08170F81, 2, "u8" }, c4Tab0 = { 0x080B9DD8, 0x08170F83, 2, "u8" },
  c4Ctr = { 0x080B9DB8, 0x08170F86, 2, "u8" }, c4XY = { 0x080B9DD0, 0x08170F8A, 10, "s8" },
  c4DV = { 0x080B9DC4, 0x08170F94, 24, "u8" }, c5Tab0 = { 0x080B9F0C, 0x08170FAC, 2, "u8" },
  c5Tab1 = { 0x080B9F14, 0x08170FAE, 2, "u16" }, c5Tab2 = { 0x080B9F18, 0x08170FB2, 2, "u8" },
  c6Type = { 0x080B9FBC, 0x08170FB4, 3, "u8" }, c6State = { 0x080B9FC4, 0x08170FBA, 3, "u8" },
  c6Gfx = { 0x080BA020, 0x08170FBD, 6, "u8" }, c7Gfx = { 0x080BA150, 0x08170FC3, 2, "s8" },
  c9Vx = { 0x080BA2D0, 0x08170FC5, 2, "s8" },
  c8D1 = { 0x080BA2DC, 0x08170FC7, 4, "u8" }, c8D2 = { 0x080BA330, 0x08170FCB, 4, "u8" },
  c8Tab0 = { 0x080BA3E4, 0x08170FCF, 4, "u8" }, c8Oam = { 0x080BA3D8, 0x08170FD3, 4, "u8" },
  c8D = { 0x080BA3E0, 0x08170FD7, 4, "u8" }, wishX = { 0x080BA510, 0x08170FDB, 8, "u8" },
  wishY = { 0x080BA518, 0x08170FE3, 8, "u8" }, c11Gfx = { 0x080BD91C, 0x08170FEB, 16, "u8" },
  c12Tab = { 0x080BA920, 0x08170FFB, 3, "u8" }, c12Z = { 0x080BA9B8, 0x08170FFE, 15, "u8" },
  c14Tab1 = { 0x080BAC50, 0x0817100D, 4, "u8" }, c14Tab0 = { 0x080BAC3C, 0x08171011, 4, "u8" },
  f6Dma = { 0x080BAE80, 0x08171016, 8, "u16" }, c15Oam = { 0x080BAD5C, 0x08171026, 4, "u8" },
  c15Delay = { 0x080BAE70, 0x0817102A, 8, "u8" },
}

local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not rom then return {} end
  local t = {}
  local ok = true
  for name, s in pairs(M.TABS) do
    if rom:u32(off(s[1])) ~= s[2] then ok = false break end
    local o, r = off(s[2]), {}
    for i = 0, s[3] - 1 do
      if s[4] == "u8" then r[i] = rom:u8(o + i)
      elseif s[4] == "s8" then r[i] = rom:s8(o + i)
      elseif s[4] == "u16" then r[i] = rom:u16(o + i * 2)
      else r[i] = rom:u32(o + i * 4) end
    end
    t[name] = r
  end
  if ok then
    -- the positions: x then y lists per scene
    t.pos = {}
    for k = 0, 15 do
      local n = t.cnt[k] + 1
      local px, py = t.xptr[k], t.yptr[k]
      if n > 16 or px < 0x08000000 or py < 0x08000000 then ok = false break end
      local list = {}
      for i = 0, n - 1 do list[i] = { rom:u16(off(px) + i * 2), rom:u16(off(py) + i * 2) } end
      t.pos[k] = list
    end
    t.xptr, t.yptr = nil, nil
  end
  if ok then
    -- the draw records (8 bytes: x, y s16, char, flags, -, size), up to the next table
    local starts = {}
    for i = 0, 31 do starts[#starts + 1] = t.dmds[i] end
    table.sort(starts)
    t.dmd = {}
    for i = 0, 31 do
      local p = t.dmds[i]
      local nxt = p + 8 * 24
      for _, q in ipairs(starts) do if q > p and q < nxt then nxt = q end end
      local list = {}
      for j = 0, math.floor((nxt - p) / 8) - 1 do
        local o = off(p) + j * 8
        local x, y = rom:u16(o), rom:u16(o + 2)
        list[j + 1] = { x >= 0x8000 and x - 0x10000 or x, y >= 0x8000 and y - 0x10000 or y, rom:u8(o + 4), rom:u8(o + 5), rom:u8(o + 7) }
      end
      t.dmd[i] = list
    end
    t.dmds = nil
    ok = #t.dmd[0] >= 12 and t.pos[0][11] ~= nil and t.pos[0][12] == nil and t.pos[8][0] ~= nil and t.pos[8][1] == nil and t.f6Dma[0] > 0 and t.f2Delay[26] == 0
  end
  check(ok, "credits107: the ending scenes' sprite tables (positions, sets, draw records, per-scene tables)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.pos and t
end
M.T = T

-- ------------------------------------------------------------ the sprite slots
local function s8(v) v = band(v, 0xFF) return v >= 128 and v - 256 or v end
local function u8(v) return band(v, 0xFF) end
M.s8, M.u8 = s8, u8

local function newSlot()
  return { x = 0, y = 0, xs = 0, ys = 0, xv = 0, yv = 0, z = 0, gfx = 0, oam = 0, dm = 0, da = 0,
           A = 0, B = 0, C = 0, D = 0, hd = 0, E = 0, type = 0, f2 = 0, f3 = 0, st = 0, ai = 0 }
end
-- Sprite_MoveXY: 8.8 with the speed << 4
local function moveXY(s)
  if s.xv ~= 0 then
    local v = s.xs + s.x * 256 + s8(s.xv) * 16
    s.x, s.xs = band(math.floor(v / 256), 0xFFFF), v % 256
  end
  if s.yv ~= 0 then
    local v = s.ys + s.y * 256 + s8(s.yv) * 16
    s.y, s.ys = band(math.floor(v / 256), 0xFFFF), v % 256
  end
end
M.moveXY = moveXY

-- Credits_PrepAndLoadSprites
function M.prep(t, k, s104)
  local S = {}
  for i = 0, 15 do S[i] = newSlot() end
  local bx, by = 0, 0
  if s104 and s104.kind == "dungeon" then
    local room = s104.room or 0
    bx, by = (room % 16) * 512, math.floor(room / 16) * 512   -- r108: rooms 0x100.. too (Ending104's camera: the smithy 0x121, the wishing well)
  elseif s104 then
    local area = s104.screen or 0
    bx, by = band(area, 7) * 512, band(rshift(area, 3), 7) * 512
  end
  for i, p in pairs(t.pos[k] or {}) do
    S[i].x, S[i].y = band(bx + p[1], 0xFFFF), band(by + p[2], 0xFFFF)
  end
  if k == 2 then S[6].yv = u8(-16)
  elseif k == 3 then
    S[5].A = 22; S[0].yv = u8(-16); S[1].yv = 16; S[1].hd = 1
    for j = 2, 4 do S[j].type, S[j].oam = 0x57, 0x31 end
  elseif k == 6 then S[0].dm, S[1].dm, S[2].dm = 255, 255, 255
  elseif k == 7 then S[1].dm = 255
  elseif k == 9 then
    for j = 0, 4 do S[j].dm, S[j].st = j * 19, 0 end
    S[5].type = 0x2E
    for j = 0, 1 do
      S[7 + j].type, S[9 + j].type = 0x9F, 0xA0
      S[7 + j].f2, S[9 + j].f2 = 1, 2
      S[7 + j].f3, S[9 + j].f3 = 0x10, 0x10
    end
  elseif k == 10 then S[1].dm, S[2].dm, S[3].oam, S[4].oam = 0x10, 0x20, 8, 8
  elseif k == 11 then S[4].oam, S[5].oam, S[1].D, S[1].A = 0x79, 0x39, 1, 4
  elseif k == 12 then
    for j = 0, 1 do S[j + 3].oam, S[j + 3].type, S[j + 3].f3, S[j + 3].f2 = 0x39, 0x0B, 0x10, 1 end
    S[5].type, S[6].type, S[6].ai, S[6].z = 0x2A, 0x79, 1, 5
  elseif k == 14 then
    S[5].yv, S[6].yv, S[6].hd, S[0].A = u8(-16), 16, 1, 8
    for j = 1, 4 do S[j].yv = 4 end
  elseif k == 15 then S[4].C, S[5].yv, S[1].dm, S[4].dm = 2, 8, 0x13, 0x40 end
  return S
end

-- ------------------------------------------------------------ one frame
-- c = { t, S, R, fc, out = draw list }
local function single(c, k, a, j, link)
  local s = c.S[k]
  local list = c.t.dmd[rshift(j, 1)]
  if not list then return end
  local base = a * s.gfx
  for i = 0, a - 1 do
    local e = list[base + i + 1]
    if e then
      c.out[#c.out + 1] = { "oam", s.x + e[1], s.y - s.z + e[2], e[3], bxor(e[4], s.oam), e[5], link = link and c.linkDma }
    end
  end
end
local function shadow(c, k)
  local s = c.S[k]
  c.out[#c.out + 1] = { "shadow", s.x, s.y + 10 }
end
local function drawShadow(c, k) c.S[k].oam = 0x30; shadow(c, k) end
local function pre(c, k)
  local s = c.S[k]
  c.out[#c.out + 1] = { "actor", s.x, s.y - s.z, type = s.type, gfx = s.gfx, oam = s.oam, D = s.D, ai = s.ai, k = k }   -- r108: the slot (Credits108)
end
local function shadowProp(c, k, a) c.S[k].f2, c.S[k].f3 = a, 16 end

local function circling(c, k)
  local s, t = c.S[k], c.t
  local j = band(s.D, 1)
  s.xv = u8(s.xv + t.birdAcc[j])
  if s.xv == u8(t.birdTX[j]) then s.D = s.D + 1 end
  if band(c.fc, 1) == 0 then
    j = band(s.hd, 1)
    s.yv = u8(s.yv + t.birdAcc[j])
    if s.yv == u8(t.birdTY[j]) then s.hd = s.hd + 1 end
  end
  moveXY(s)
end
local function func2(c, k, ain)
  local s, t = c.S[k], c.t
  s.oam = ain
  shadow(c, k)
  local j = s.A
  if s.dm == 0 then
    j = j + 1
    if j == 8 then j = 6 elseif j == 22 then j = 21 elseif j == 28 then j = 27 end
    s.A = j
    s.dm = t.f2Delay[j - 1] or 0
  end
  local a = t.f2Gfx[j - 1]
  if a == nil then a = 0 end
  s.gfx = (a == -1) and band(rshift(c.fc, 3), 1) or band(a, 0xFF)
  if (j < 5 or (j >= 10 and j < 15)) and band(c.fc, 1) == 0 then
    s.y = bor(band(s.y, 0xFF00), band(s.y + 1, 0xFF))
  end
end
local function sparkle(c, n, xb, yb)
  local t = c.t
  c.S[0].C = n
  for k = 0, n - 1 do
    local s = c.S[k]
    local j = s.gfx
    if s.dm == 0 then
      j = j + 1
      if j >= 6 then
        s.x = bor(band(s.x, 0xFF00), band(xb, 0xFF))
        s.y = bor(band(s.y, 0xFF00), band(yb, 0xFF))
        j = 0
      end
      s.gfx = j
      s.dm = t.f3Delay[j] or 0
    end
    if j ~= 0 then single(c, k, 1, 0x1C) end
  end
end
local function squirrel(c, k)
  local s, t = c.S[k], c.t
  if s.dm < 64 then
    s.C = band(s.C + 1, 3); s.A = s.A + 1
  else
    s.xv, s.yv = u8(t.f5X[s.C]), u8(t.f5Y[s.C])
    moveXY(s)
  end
end
local function walkLink(c, k)
  local s, t = c.S[k], c.t
  if s.dm == 0 then s.gfx = band(s.gfx + 1, 7); s.dm = 4 end
  c.linkDma = t.f6Dma[s.gfx]
  s.oam = 32
  single(c, k, 2, 26, true)
  shadow(c, k)
  moveXY(s)
end

local CASE = {}
CASE[0] = function(c)
  local t, S = c.t, c.S
  for k = 11, 8, -1 do S[k].oam = t.c0Oam[k]; single(c, k, t.c0Tab0[k], t.c0Tab1[k]) end
  for k = 7, 2, -1 do S[k].oam = bor(t.c0Oam[k], band(lshift(c.fc, 2), 0x40)); single(c, k, t.c0Tab0[k], t.c0Tab1[k]) end
  for k = 1, 0, -1 do S[k].oam = t.c0Oam[k]; single(c, k, t.c0Tab0[k], t.c0Tab1[k]) end
end
CASE[1] = function(c)
  single(c, 0, 3, 12); drawShadow(c, 0)
  local s = c.S[1]
  s.type, s.oam, s.E = 0x73, 0x27, 2
  pre(c, 1)
end
CASE[2] = function(c)
  local t, S = c.t, c.S
  local s = S[6]
  local j = band(rshift(s.xv, 7), 1)
  s.oam = bor(band(rshift(s.xv + t.c2Tab1[j], 1), 0x40), 0x32)
  single(c, 6, 2, 0x24)
  circling(c, 6)
  s = S[5]
  s.oam = 0x31
  if s.dm == 0 then
    j = s.A
    s.A = bxor(s.A, 1)
    s.dm = t.c2Delay[j] or 0
    s.gfx = band(s.gfx + 1, 3)
  end
  single(c, 5, 2, 0x26)
  for k = 4, 0, -1 do
    s = S[k]
    if band(c.fc, 15) == 0 then s.gfx = bxor(s.gfx, 1) end
    s.oam = 0x31
    single(c, k, t.c2Tab3[k], t.c2Tab2[k])
    shadow(c, k)
  end
end
CASE[3] = function(c)
  local t, S = c.t, c.S
  for k = 0, 4 do
    local s = S[k]
    if k < 2 then
      s.type, s.oam = 1, 0x0B
      shadowProp(c, k, 2)
      s.z = 48
      local j = band(rshift(c.fc + (k ~= 0 and 0x5F or 0x7D), 2), 3)
      s.gfx = t.c3Gfx[j]
      circling(c, k)
    end
    pre(c, k)
  end
  single(c, 5, 2, 0x38)
  func2(c, 5, 0x30)
  single(c, 6, 3, 0x3A)
end
CASE[4] = function(c)
  local t, S = c.t, c.S
  S[2].oam = 0x35
  single(c, 2, 1, 0x3C)
  for k = 1, 0, -1 do
    local s = S[k]
    s.oam = bxor(band(rshift(s.xv - 1, 1), 0x40), 0x71)
    s.gfx = band(rshift(c.fc, 3), 1)
    if c.R >= t.c4Ctr[k] and s.dm == 0 then
      local a = t.c4DV[s.A]
      if a then
        s.dm = band(a, 0xF8)
        s.yv = u8(t.c4XY[band(a, 7) + 2])
        s.xv = u8(t.c4XY[band(a, 7)])
        s.A = s.A + 1
      end
    end
    single(c, k, t.c4Tab0[k], t.c4Tab1[k])
    shadow(c, k)
    moveXY(s)
  end
end
CASE[5] = function(c)
  local t, S = c.t, c.S
  if c.R - 0x208 >= 0 and c.R - 0x208 < 0x30 then sparkle(c, 2, 10, c.R - 0x208) end
  local s = S[3]
  if c.R >= 0x200 then s.gfx = 1 end
  s.oam = 0x31
  single(c, 3, 4, 8)
  shadow(c, 3)
  local j = s.gfx
  S[2].gfx = j
  S[2].oam = 0x30
  c.linkDma = t.c5Tab1[j]
  single(c, 2, 5, t.c5Tab2[j] or 10, true)
  shadow(c, 2)
end
CASE[6] = function(c)
  local t, S = c.t, c.S
  for k = t.cnt[6], 0, -1 do
    local s = S[k]
    s.type = t.c6Type[k]
    s.ai = t.c6State[k]
    local j = c.R >= 0x26F and k + 3 or k
    s.gfx = t.c6Gfx[j]
    s.oam = 0x33
    pre(c, k)
  end
end
CASE[7] = function(c)
  local t, S = c.t, c.S
  local s = S[1]
  shadowProp(c, 1, 2)
  s.type, s.oam = 0xE9, 0x37
  if band(c.fc, 15) == 0 then s.gfx = bxor(s.gfx, 1) end
  pre(c, 1)
  if c.R >= 0x180 then
    s.yv = 4
    if band(s.y, 0xFF) ~= 0x7C then moveXY(s) end
  end
  s = S[0]
  s.type, s.oam = 0x36, 0x39
  if s.dm == 0 then
    s.dm = 4
    s.gfx = band(s.gfx + t.c7Gfx[band(rshift(c.R, 9), 1)], 7)
  end
  pre(c, 0)
end
CASE[8] = function(c)
  local s = c.S[0]
  s.type, s.oam = 0x2C, 0x3B
  s.gfx = c.R < 0x1C0 and band(rshift(c.R, 5), 1) or 2
  pre(c, 0)
end
CASE[9] = function(c)
  local t, S = c.t, c.S
  for k = 0, 4 do
    local s = S[k]
    if s.dm == 0 then
      s.dm, s.st, s.xv = 96, 96, 0
      s.x, s.y = 0x4EE, 0xB18
    end
    if s.st ~= 0 then
      s.yv = u8(-8)
      moveXY(s)
      if band(c.fc, 1) == 0 then
        local i = band(bxor(rshift(c.fc, 5), k), 1)
        s.xv = u8(s.xv + t.c9Vx[i])
      end
      single(c, k, 1, 0x10)
    end
  end
  for k = 5, 6 do
    local s = S[k]
    if s.dm == 0 then
      s.dm = (k == 5) and t.c8D1[s.A] or t.c8D2[s.A]
      s.A = band(s.A + 1, 3)
      s.gfx = bxor(s.gfx, 1)
    end
    if k == 5 then s.oam = 0x31; pre(c, 5) else single(c, 6, 2, 0x12) end
  end
  for k = 7, 10 do
    local s = S[k]
    s.oam = t.c8Oam[k - 7]
    s.D = t.c8D[k - 7]
    pre(c, k)
  end
end
CASE[10] = function(c)
  local t, S = c.t, c.S
  local s5 = S[5]
  local r1, r2 = c.rand(), c.rand()
  sparkle(c, 3, t.wishX[band(r1, 7)] + s5.x, t.wishY[band(r2, 7)] + s5.y)
  for k = 3, 4 do
    local s = S[k]
    if s.da > 0 then s.da = s.da - 1 end
    s.type = 0xE3
    shadowProp(c, k, 1)
    pre(c, k)
  end
  s5.type, s5.oam, s5.st, s5.B = 0x72, 0x3B, 9, 9
  pre(c, 5)
end
CASE[11] = function(c)
  local t, S = c.t, c.S
  if c.R >= 0x170 then
    for k = 4, 5 do single(c, k, 1, 0x3E) end
    local s = S[0]
    s.oam = 0x39
    if c.R < 0x1C0 then s.gfx = 2
    elseif s.dm == 0 then s.dm = 0x20; s.gfx = band(bxor(s.gfx, 1), 1) end
    single(c, 0, 4, 6)
  else
    for k = 0, 1 do
      local s = S[k]
      s.type, s.oam = 0x1A, 0x39
      shadowProp(c, k, 2)
      pre(c, k)
      local j = S[k + 2].dm
      if j ~= 0 then
        S[k + 2].oam = 2
        S[k + 2].gfx = t.c11Gfx[j] or 0
        single(c, k + 2, 2, 0x36)
      end
    end
  end
end
CASE[12] = function(c)
  local t, S = c.t, c.S
  local s = S[6]
  s.gfx = band(c.fc, 1)
  if s.gfx == 0 then
    s.xv = u8(s.xv + (s8(band(s.x, 0xFF) - 0x80) < 0 and 1 or -1))
    s.yv = u8(s.yv + (s8(band(s.y, 0xFF) - 0xB0) < 0 and 1 or -1))
    moveXY(s)
  end
  s.oam = bxor(band(rshift(s.xv, 1), 0x40), 0x7E)
  s.f2, s.f3, s.z = 1, 0x30, 16
  pre(c, 6)
  S[5].oam = 0x37
  shadowProp(c, 5, 2)
  pre(c, 5); pre(c, 4); pre(c, 3)
  for k = 2, 0, -1 do
    s = S[k]
    single(c, k, t.c12Tab[k], k * 2)
    if k == 0 then func2(c, 0, 0x30)
    elseif k == 2 then s.gfx = band(rshift(c.fc, 3), 1)
    else
      local j = band(c.fc, 0x1F)
      if j < 0x0F then s.z = t.c12Z[j] end
      s.gfx = (j < 0x0F) and 1 or 0
      drawShadow(c, k)
    end
  end
end
CASE[13] = function(c)
  local s = c.S[0]
  if c.R == 0x200 then s.xv = u8(-4) end
  s.gfx = band(rshift(c.fc, 4), 1)
  if band(s.x, 0xFF) == 56 then s.xv = 0; s.gfx = s.gfx + 2 end
  single(c, 0, 3, 0x34)
  moveXY(s)
end
CASE[14] = function(c)
  local t, S = c.t, c.S
  for k = 6, 1, -1 do
    local s = S[k]
    if k >= 5 then
      s.type = 0
      shadowProp(c, k, 1)
      s.gfx = rshift(band(c.fc + 0x4A, 8), 3)
      s.z = 32
      circling(c, k)
      s.oam = bxor(band(rshift(s.xv, 1), 0x40), 0x0F)
      pre(c, k)
    else
      s.type = 0x0D
      if k == 1 then s.hd = 0x0D end
      shadowProp(c, k, 3)
      s.oam = 0x2B
      local a = s.dm
      if a == 0 then s.dm = 0xC0; a = 0xC0 end
      a = rshift(a, 1)
      if a == 0 then s.yv, s.xv = 0, 0
      elseif a < (t.c14Tab0[k - 1] or 0) and band(c.fc, 3) == 0 and s.yv ~= 0 then
        s.yv = u8(s.yv - 1)
        local v = s8(s.yv) - 4
        if k < 3 then v = -v end
        s.xv = u8(v)
      end
      moveXY(s)
      s.gfx = t.c14Tab1[band(rshift(c.fc, 3), 3)]
      pre(c, k)
    end
  end
  single(c, 0, 3, 0x18)
  func2(c, 0, 0x20)
end
CASE[15] = function(c)
  local t, S = c.t, c.S
  local j = band(c.fc, 3)
  sparkle(c, 2, t.c15X[j], t.c15Y[j])
  local s = S[2]
  s.type, s.oam = 0x62, 0x39
  pre(c, 2)
  local k = 2
  for jj = 1, 0, -1 do
    k = k + 1
    s = S[k]
    if s.da > 0 then s.da = s.da - 1 end
    s.oam = bxor(band(rshift(s.xv, 1), 0x40), t.c15Oam[jj])
    if s.dm == 0 then s.dm, s.A = 128, 0 end
    if s.A == 0 then
      s.gfx = band(rshift(c.fc, 2), 1) + 2
      squirrel(c, k)
    elseif s.da == 0 then
      if s.B == 8 then s.B = 0 end
      s.da = t.c15Delay[band(s.B, 7)]
      s.gfx = bxor(band(s.gfx, 1), 1)
      s.B = s.B + 1
    end
    single(c, k, 1, 20)
    shadow(c, k)
  end
  walkLink(c, k + 1)
end
M.CASE = CASE

-- one frame of scene k: the delays, then the scene's case -> a draw list
function M.frame(game, st, R)
  local t = T(game)
  if not (t and st) then return end
  for i = 0, 15 do if st.S[i].dm > 0 then st.S[i].dm = st.S[i].dm - 1 end end
  local c = { t = t, S = st.S, R = R or 0, fc = band(game.frame or 0, 0xFF), out = {} }
  c.rand = function()
    st.rng = band(st.rng * 0x41C6 + 0x3039, 0xFFFF)
    return rshift(st.rng, 8)
  end
  local f = CASE[st.k]
  if f then
    local ok, err = pcall(f, c)
    if not ok and not M.err then M.err = tostring(err); print("credits107: scene " .. st.k .. ": " .. M.err) end
  end
  st.out = c.out
  st.frames = (st.frames or 0) + 1
end

-- ------------------------------------------------------------ drawing
local function sprites(game, st)
  local t = T(game)
  local S = require("src.zelda.alttp.Sprites")
  if not S.available(game.data) then return nil end
  M._spr = M._spr or S.new(game.data)
  local spr = M._spr
  local pack, pal = t.pack[st.k], t.pal[st.k]
  if st.kind == "dungeon" then
    spr:setRoom({ 0, 0, 0, pack - 0x40 }, band(pal, 0x3F), game.data.roomIdx and game.data.roomIdx.palSets or {})
  else
    spr:setOverworld(false, pack, pal)
  end
  return spr
end

function M.draw(game, e)
  local st = game.credits107
  local s = e and e.s104
  if not (st and s and st.out and st.k == e.scene) then return false end
  local ok, spr = pcall(sprites, game, st)
  if not (ok and spr) then return false end
  local lg = love.graphics
  local sx, sy = s.sx or 0, s.sy or 0
  local list = st.out
  for i = #list, 1, -1 do
    local d = list[i]
    local x, y = d[2] - sx, d[3] - sy
    if x > -64 and x < 304 and y > -64 and y < 224 then
      if d[1] == "oam" then
        if d.link and band(d[5], 1) == 0 and (d[4] == 0x00 or d[4] == 0x02) then
          -- Link's DMA'd head (char 0x00) / body (0x02): kLinkDmaSources[index >> 1]
          local tt = game.data.t
          local j = rshift(d.link, 1)
          local src = d[4] == 0 and tt.linkDmaSrc1 or tt.linkDmaSrc2
          local cell = src and src[j + 1] and src[j + 1] - 0x8000
          if cell and cell >= 0 and game.view and game.linkPal then
            local okc, im = pcall(game.view.linkCell, game.view, cell, game.linkPal, game.linkPalKey or "green")
            if okc and im then
              local hf, vf = band(d[5], 0x40) ~= 0, band(d[5], 0x80) ~= 0
              lg.draw(im, x + (hf and 16 or 0), y + (vf and 16 or 0), 0, hf and -1 or 1, vf and -1 or 1)
            end
          end
        elseif d.link and M.linkWeapon and band(d[5], 1) == 0 and d[4] < 0x40 and M.linkWeapon(game, d, x, y) then
          -- r108: Link's sword / shield chars (Credits108)
        elseif not (band(d[5], 1) == 0 and d[4] < 0x40 and rshift(d[4], 4) < 2) then
          pcall(spr.oam, spr, x, y, d[4], d[5], d[6])
        end
      elseif d[1] == "shadow" then
        pcall(spr.drawShadow, spr, x, y - 10, nil, 10)
      elseif d[1] == "actor" then
        local a = { type = d.type, x = d[2], y = d[3], gfx = d.gfx, D = d.D, flip = band(d.oam or 0, 0x40) ~= 0, k = d.k, oam = d.oam,
                    ai = d.ai, credits = true }
        local okd, drawn = pcall(spr.drawActor, spr, a, x, y, game.frame or 0, s.room or -1)
        if okd and drawn ~= false then game.credits107Actors = (game.credits107Actors or 0) + 1 end
      end
    end
  end
  game.credits107Draws = (game.credits107Draws or 0) + 1
  return true
end

-- ------------------------------------------------------------ install
function M.install(G)
  if G.credits107Installed then return end
  G.credits107Installed = true
  local E = require("src.zelda.alttp.Ending27")
  local up0 = E.endingUpdate
  if up0 then
    function E.endingUpdate(game, ...)
      local r = up0(game, ...)
      local e = game.ending27
      local t = not M.disabled and e and T(game)
      if t and e.phase == "scene" and e.s104 then
        local st = game.credits107
        if not st or st.k ~= e.scene then
          st = { k = e.scene, kind = e.s104.kind, S = M.prep(t, e.scene, e.s104), rng = 0x1234 + e.scene }
          game.credits107 = st
          game.credits107Scenes = (game.credits107Scenes or 0) + 1
        end
        M.frame(game, st, math.max(0, (e.R or 1) - 1))
      elseif e and e.phase ~= "scene" then
        game.credits107 = nil
      end
      return r
    end
  end
  local E104 = require("src.zelda.alttp.Ending104")
  local ds0 = E104.drawScene
  function E104.drawScene(game, e)
    local r = ds0(game, e)
    if r and not M.disabled then
      local ok, err = pcall(M.draw, game, e)
      if not ok and not M.drawErr then M.drawErr = tostring(err); print("credits107: draw: " .. M.drawErr) end
    end
    return r
  end
end

return M
