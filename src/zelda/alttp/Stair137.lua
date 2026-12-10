-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 137: THE SPIRAL STAIRS' LANDING AND SOUNDS (Stair135 / Stair136's module).
--
-- 1. RepositionLinkAfterSpiralStairs (0x0806E5A0, called at the walk's end
--    0x0809DF40) as the cartridge does it:
--      i = (+0xB32 == 0 and +0xB3A != 0) and 1 or 0, + 2 when +0xB0A & 4;
--      x += the table at the literal of 0x0806E5EE [i], y += 0x0806E604's [i];
--      if +0x9B4 (TM) & 0x10 (`movs` 0x0806E61A): unless +0xB32 is 2
--      (`cmp` 0x0806E622) +0xA10 = 3, TM &= 0x0F, TS |= 0x10 and, unless
--      +0xB3A is 2 (`cmp` 0x0806E648), y += `adds` 0x0806E64E; else unless
--      +0xB32 is 2 (0x0806E67C) TM |= 0x10, TS &= 0x0F and, unless +0xB3A is
--      2 (0x0806E698), y -= `subs` 0x0806E69E.
--    +0xB32 (literal of 0x0806E5BC) is the stair's plane: the stair test
--    stores +0xBBB[n] (0x08084B62), the header loader's byte 7 >> 2n+2 & 3
--    (byte 8 & 3 for the fourth) -- Interior:staircase's planes. +0xB3A
--    (literal of 0x0806E5C6) is set by the stair test (0x08084B68..0x08084B8C):
--    2 when Link is on the lower level (+0xA10) or +0xB1E is not 0, else 0.
--    +0xB1E is the level the last room change left (step 19 0x0806E4B8:
--    the table at the literal of 0x0806E4C0 [+0xB32]; the doorway / stair /
--    entrance transitions store theirs). TM: step 7 (0x0806E234, after the
--    load) stores `movs` 0x0806E2CE (0x16) or 0x0806E2E6 (0x17), both with
--    the OBJ bit, so at the walk's end the first branch is the one taken
--    (step 0 clears it only when +0xA10 is set, which also makes +0xB3A 2).
--    Step 19 then sets +0xA10 = the table at the literal of 0x0806E4D8
--    [+0xB32].
-- 2. The stairs' sounds (0x0812A324): the walk's setup 0x0809DC94 plays
--    `movs` 0x0809DD24 (up, +0xB0A & 4) or 0x0809DD86 (down); the walk's end
--    (after the reposition) `movs` 0x0809E018 (up) or 0x0809DFBE (down);
--    step 7 `movs` 0x0806E36C.
-- 3. Link's shadow: kLinkShadows_Chardata (0x169774) is drawn with OBJ
--    palette 4 (its attribute's bits 1-3), a row the stairs' filter steps
--    (0x100 + 0x40 .. 0x4F inside 0xCC..0x157): it darkens with the field.
--    The port draws it with the field (Stair136's capture) -- checked here,
--    no change.
--
-- Found: Stair136 aimed the walk's end at the port's landing
-- (Interior:spiralLanding, the stair's last row - 6); the cartridge keeps
-- Link's own coordinates through the load and moves him by the table and
-- the level offset only. Now the walk's end is the cartridge's; the port's
-- landing is used only when the walk did not end (a disabled module).
-- OURS: +0xB1E is the level Link had when this room was entered (or the
-- last stair's table value); the sounds are not panned by Link's screen spot.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "stair137" }

M.SITES = {
  rep = 0x0806E5A0, repCall = 0x0809DF40,
  b32Lit = 0x0806E5BC, b3aLit = 0x0806E5C6, idxBit = 0x0806E5D2,
  tmLit = 0x0806E610, tmBit = 0x0806E61A,
  cmp32a = 0x0806E622, cmp3Aa = 0x0806E648, addLvl = 0x0806E64E,
  cmp32b = 0x0806E67C, cmp3Ab = 0x0806E698, subLvl = 0x0806E69E,
  testB32 = 0x08084B62, testTwo = 0x08084B68, testB1E = 0x08084B78, testB3A = 0x08084B88, bbbLit = 0x08084B5A,
  hdrBBB = 0x08080EF0,
  s7Tm16 = 0x0806E2CE, s7Tm17 = 0x0806E2E6, s7TmLit = 0x0806E2F0,
  s19B1E = 0x0806E4C0, s19A10 = 0x0806E4D8,
  sndUpStart = 0x0809DD24, sndDnStart = 0x0809DD86, sndDnEnd = 0x0809DFBE, sndUpEnd = 0x0809E018,
  snd7 = 0x0806E36C, player = 0x0812A324,
  shadow = 0x169774,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, blTarget, lit = F.imm8, F.blTarget, F.lit
local MOVS, CMP, ADDI, SUBI = 0x2000, 0x2800, 0x3000, 0x3800
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local ok = blTarget(rom, S.repCall) == S.rep
  local function need(v) if v == nil then ok = false end return v end
  local t = {}
  -- the variables the reposition reads, the same as the stair test writes
  ok = ok and lit(rom, S.b32Lit) == 0xB32 and lit(rom, S.testB32) == 0xB32
    and lit(rom, S.b3aLit) == 0xB3A and lit(rom, S.testB3A) == 0xB3A
    and lit(rom, S.testB1E) == 0xB1E and lit(rom, S.tmLit) == 0x9B4 and lit(rom, S.s7TmLit) == 0x9B4
    and lit(rom, S.bbbLit) == 0xBBB and lit(rom, S.hdrBBB) == 0xBBB
  t.idxBit = need(imm8(rom, S.idxBit, 0xF800, MOVS))       -- (2: one table entry on)
  t.tmBit = need(imm8(rom, S.tmBit, 0xF800, MOVS))
  t.planeSkip = need(imm8(rom, S.cmp32a, 0xF800, CMP))
  ok = ok and imm8(rom, S.cmp32b, 0xF800, CMP) == t.planeSkip
  t.b3aSkip = need(imm8(rom, S.cmp3Aa, 0xF800, CMP))
  ok = ok and imm8(rom, S.cmp3Ab, 0xF800, CMP) == t.b3aSkip
  ok = ok and imm8(rom, S.testTwo, 0xF800, MOVS) == t.b3aSkip
  t.lvlDown = need(imm8(rom, S.addLvl, 0xF800, ADDI))
  t.lvlUp = need(imm8(rom, S.subLvl, 0xF800, SUBI))
  local tm16, tm17 = need(imm8(rom, S.s7Tm16, 0xF800, MOVS)), need(imm8(rom, S.s7Tm17, 0xF800, MOVS))
  t.tmAfterLoad = tm16 and tm17 and t.tmBit and band(tm16, t.tmBit) ~= 0 and band(tm17, t.tmBit) ~= 0
  local b1eT, a10T = need(lit(rom, S.s19B1E)), need(lit(rom, S.s19A10))
  local inRom = function(a) return a and a >= 0x08000000 and a < 0x08400000 end
  if ok and inRom(b1eT) and inRom(a10T) then
    t.b1eOf, t.a10Of = {}, {}
    for i = 0, 3 do
      t.b1eOf[i] = rom.data:byte(off(b1eT) + i + 1)
      t.a10Of[i] = rom.data:byte(off(a10T) + i + 1)
    end
  else ok = false end
  -- the sounds and their player
  t.snd = {}
  for k, a in pairs({ upStart = S.sndUpStart, dnStart = S.sndDnStart, dnEnd = S.sndDnEnd, upEnd = S.sndUpEnd, load = S.snd7 }) do
    t.snd[k] = need(imm8(rom, a, 0xF800, MOVS))
    -- (the call right after, or after a `mov r1, sp` for the screen spot)
    if blTarget(rom, a + 2) ~= S.player and blTarget(rom, a + 4) ~= S.player then ok = false end
  end
  -- Link's shadow: its OAM attribute's palette (SNES layout, the high byte)
  local sw = rom:u16(S.shadow)
  t.shadowRow = band(rshift(sw, 9), 7)
  local first = 0x100 + t.shadowRow * 16
  t.shadowFiltered = first >= 0xCC and first + 15 <= 0x157
  ok = ok and t.tmAfterLoad and (t.lvlDown or 0) > 0 and t.lvlDown == t.lvlUp and t.planeSkip == 2
  if not ok then if check then check(false, "stair137: the spiral stairs' reposition and sounds") end return {} end
  if check then check(true, "stair137: the spiral stairs' reposition and sounds") end
  t.ok = true
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T
function M.on(game)
  if M.disabled or T(game) == nil then return false end
  local S6 = require("src.zelda.alttp.Stair136")
  return S6.on(game)
end

-- the stair's plane (+0xB32) from a room header (1-based bytes, as Interior)
function M.plane(hdr, n)
  n = band(n or 0, 3)
  local planes = (n < 3) and rshift((hdr and hdr[8]) or 0, 2 * (n + 1)) or ((hdr and hdr[9]) or 0)
  return band(planes, 3)
end

-- the reposition's index and level offset (y) for a stair
-- (up: +0xB0A & 4; b32: the plane; a10: Link on the lower level; b1e)
function M.rule(t, up, b32, a10, b1e)
  local b3a = ((a10 or 0) ~= 0 or (b1e or 0) ~= 0) and t.b3aSkip or 0
  local i = ((b32 == 0 and b3a ~= 0) and rshift(t.idxBit, 1) or 0) + (up and 2 or 0)
  local dy = 0
  -- r138 (Stair138): TM's OBJ bit is set by step 7 (0x16 / 0x17): the first
  -- branch, whose block runs when +0xB32 IS 2 (`cmp` 0x0806E622 then `bne`
  -- past it); r137 read it the other way round
  if b32 == t.planeSkip and b3a ~= t.b3aSkip then
    dy = t.lvlDown
  end
  return i, dy, b3a
end

local function sfx(game, id)
  if not id then return end
  pcall(function() require("src.zelda.alttp.Sfx").start(game, id, "stair137") end)
  game.stair137Sounds = game.stair137Sounds or {}
  local l = game.stair137Sounds
  l[#l + 1] = { id = id, frame = game.frame or 0 }
  if #l > 16 then table.remove(l, 1) end
end

function M.install(G)
  if G.stair137Installed then return end
  G.stair137Installed = true
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    local st = self.spiral135
    local inside = self.interior
    if not (st and inside and M.on(self)) then
      -- +0xB1E: the level Link had when this room was entered
      if inside and self.room137 ~= inside.room then
        self.room137 = inside.room
        self.b1e137 = inside.lower and 1 or 0
      end
      return ur0(self, ...)
    end
    local t = T(self)
    local t6 = require("src.zelda.alttp.Stair136").T(self)
    local c = st.c137
    if not c then
      local up = band(st.b0a or 0, 4) ~= 0
      local b32 = M.plane(inside.hdr, st.b0a or 0)
      -- Link's level at the stair test (Stair135 keeps it: the stair's own
      -- test already set the destination's level)
      local before = st.lowerBefore
      if before == nil then before = inside.lower end
      local a10 = before and 1 or 0
      local i, dy, b3a = M.rule(t, up, b32, a10, self.b1e137 or a10)
      c = { up = up, b32 = b32, a10 = a10, b3a = b3a, i = i, dy = dy, from = inside.room }
      st.c137 = c
      self.stair137Last = c
      sfx(self, up and t.snd.upStart or t.snd.dnStart)
    end
    local s0 = st.s
    local ends0, loads0 = self.stair136Ends or 0, self.spiral135Loads or 0
    local r = ur0(self, ...)
    local w = st.walk136
    local lk = self.link
    if s0 == 7 and not c.s7 then c.s7 = true; sfx(self, t.snd.load) end
    -- the load frame: Stair136 aimed the walk at the port's landing; the
    -- cartridge moves Link by the table entry and the level offset only
    if w and t6 and (self.spiral135Loads or 0) ~= loads0 and w.landX then
      local i6 = c.up and 2 or 0
      local cx = (t6.repX[c.i] or 0) - (t6.repX[i6] or 0)
      local cy = (t6.repY[c.i] or 0) - (t6.repY[i6] or 0) + c.dy
      c.portCorr = { w.corrX or 0, w.corrY or 0 }
      if w.ended then
        w.x = w.x - (w.corrX or 0) + cx
        w.y = w.y - (w.corrY or 0) + cy
        w.tgt = w.tgt - (w.corrX or 0) + cx
        lk.x, lk.y = w.x, w.y
      end
      w.corrX, w.corrY = cx, cy
      c.land = { w.landX, w.landY }
    end
    if (self.stair136Ends or 0) ~= ends0 then sfx(self, c.up and t.snd.upEnd or t.snd.dnEnd) end
    if not self.spiral135 then
      -- step 19: +0xB1E and +0xA10 by the stair's plane
      c.done = { lk.x, lk.y }
      self.stair137Done = (self.stair137Done or 0) + 1
      inside = self.interior
      if inside then
        self.room137 = inside.room
        self.b1e137 = t.b1eOf[c.b32] or 0
        c.a10End = t.a10Of[c.b32] or 0
        c.lowerEnd = inside.lower and 1 or 0
      end
    end
    return r
  end
end

return M
