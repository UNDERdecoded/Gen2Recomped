-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 138: THE STAIRS' DESTINATION ROOM ABOVE 0xFF, +0xB1E AS THE
-- CARTRIDGE KEEPS IT, THE LEVEL OFFSET'S BRANCH CHECKED.
--
-- 1. The stair test (0x08084B34..0x08084B58) builds the destination room
--    as (+0x9DA & 0xFF00) | the header's travel byte (+0xCF1 + (+0xB0A & 3)):
--    `movs r3, #0xFF` / `lsls r3, r3, #8` / `ands r3, r0` / `orrs r0, r3`.
--    Interior:staircase returned the byte alone, so the stairs of the
--    0x100+ rooms (Blind's house 0x119 <-> its cellar 0x11D) led into
--    dungeon room 0x1D / 0x19. Now the room's high byte is kept.
-- 2. +0xB1E (link_is_on_lower_level_mirror): every store in the ROM
--    (straight-line scan of base 0x03002230 + 0xB1E, scratch): the
--    in-room stairs (0x0806DE22 / 0x0806DE9C, 0x0806E76E / 0x0806E7E8:
--    0 / 1 with +0xA10), the spiral stairs' step 19 (0x0806E4D6) and the
--    inter-room stairs (0x0806EA18) from the plane table, the four doorway
--    transitions when the door swaps the level (0x0806F5B0 / 0x0806F800 /
--    0x0806FAA8 / 0x0806FDAC: +0xA10 ^= 1, +0xB1E = +0xA10, only when
--    +0xA11 & 1), the entrance / starting-point loads (0x080739C0,
--    0x08073FD0, 0x08078A26, 0x08078DEC, 0x0807911A), a room tag
--    (0x0808B1B2: 1 with +0xA10), the hole to the room below (0x0809BE7E
--    toggles it, 0x0809E510 from the pit plane table). Link's own level
--    writers (ledges and the like, 0x08099xxx / 0x0809Fxxx: +0xA10 only)
--    never touch it. So +0xB1E is the level of the last room-level event:
--    a plain doorway keeps it, a ledge drop keeps it, in-room stairs /
--    level-swapping doors / stairs / holes / entrances set it.
--    Stair137 took the level Link had on entering the room; here it is
--    kept across plain doorways and ledge hops and set by the in-room
--    stairs. OURS: an entrance's own +0xB1E byte is taken as the level it
--    starts on; a room change that keeps the level is taken as a plain
--    doorway (a hole to the same level keeps it too).
-- 3. RepositionLinkAfterSpiralStairs' level offset: with TM's OBJ bit (set
--    by step 7) the block at 0x0806E626 runs when +0xB32 IS 2 (`cmp r6, #2`
--    0x0806E622, `bne` past it 0x0806E624): only a plane-2 stair (the one
--    that ends on the lower level) adds 0x18 (unless +0xB3A is 2). Stair137
--    read it the other way round (the offset for planes 0 / 1), which put
--    Link 24 px low after Agahnim's Tower C0 -> D0 and into a wall after
--    33 of the 105 stairs' round trips (scratch survey). Stair137.rule is
--    corrected; this module checks the branch at import.

local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = { NAME = "stair138" }

M.SITES = {
  roomLit = 0x08084B36, hiMovs = 0x08084B3C, hiLsl = 0x08084B3E, hiAnd = 0x08084B40,
  travLit = 0x08084B4C, hiOrr = 0x08084B54,
  offCmp = 0x0806E622, offBne = 0x0806E624, offElseCmp = 0x0806E67C, offElseBeq = 0x0806E67E,
  -- +0xB1E's writers the scan found (each `ldr rX, =0xB1E` checked)
  b1eLits = { 0x0806DE1E, 0x0806DE96, 0x0806E4CC, 0x0806E768, 0x0806E7E2, 0x0806F5AC, 0x0806F7FC, 0x0806FAA4, 0x0806FDA8,
              0x080739BC, 0x08073FCC, 0x08078A22, 0x08078DE8, 0x0808B1AC, 0x0809BE74, 0x0809E50C },
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit
local MOVS, CMP = 0x2000, 0x2800

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local function h(a) return rom:u16(a - 0x08000000) end
  local ok = lit(rom, S.roomLit) == 0x9DA and lit(rom, S.travLit) == 0xCF1
    and imm8(rom, S.hiMovs, 0xF800, MOVS) == 0xFF
    and h(S.hiLsl) == 0x021B    -- lsls r3, r3, #8
    and h(S.hiAnd) == 0x4003    -- ands r3, r0
    and h(S.hiOrr) == 0x4318    -- orrs r0, r3
  local t = {}
  -- the level offset's branch: cmp r6, #2 / bne (plane 2 runs the block);
  -- the other branch: cmp r6, #2 / beq (plane 2 skips it)
  t.offPlane = imm8(rom, S.offCmp, 0xF800, CMP)
  ok = ok and t.offPlane == 2 and band(h(S.offBne), 0xFF00) == 0xD100
    and imm8(rom, S.offElseCmp, 0xF800, CMP) == 2 and band(h(S.offElseBeq), 0xFF00) == 0xD000
  local n = 0
  for _, a in ipairs(S.b1eLits) do if lit(rom, a) == 0xB1E then n = n + 1 end end
  t.b1eWriters = n
  ok = ok and n == #S.b1eLits
  if not ok then if check then check(false, "stair138: the stairs' room high byte, +0xB1E's writers, the offset branch") end return {} end
  if check then check(true, "stair138: the stairs' room high byte, +0xB1E's writers, the offset branch") end
  t.ok = true
  t.hiMask = 0xFF00
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T
function M.on(game) return not M.disabled and T(game) ~= nil end

-- the destination room of a stair in `room` with header byte `b`
function M.dest(t, room, b)
  if not b then return b end
  return bor(band(room or 0, t.hiMask), band(b, 0xFF))
end

-- one frame's +0xB1E bookkeeping (outside the spiral module):
-- prev = { obj, room, lower, hops } from the last frame or nil
function M.track(prev, b1e, obj, room, lower, hops)
  if not prev or prev.obj ~= obj then return lower end   -- a new interior: an entrance / continue
  if prev.room ~= room then
    if prev.lower ~= lower then return lower end         -- a level-swapping door / stairs / hole
    return b1e                                           -- a plain doorway keeps it
  end
  if prev.lower ~= lower and prev.hops == hops then return lower end   -- in-room stairs
  return b1e                                             -- a ledge hop (Link's own +0xA10) keeps it
end

function M.install(G)
  if G.stair138Installed then return end
  G.stair138Installed = true
  local I = require("src.zelda.alttp.Interior")
  local sc0 = I.staircase
  function I:staircase(lx, ly, dir)
    local target, at, lower = sc0(self, lx, ly, dir)
    local t = (not M.disabled) and self.data and self.data.t and self.data.t[M.NAME]
    if target and t and t.ok and (self.room or 0) > 0xFF then target = M.dest(t, self.room, target) end
    return target, at, lower
  end
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    local inside = self.interior
    if not (inside and M.on(self)) then return ur0(self, ...) end
    if not self.spiral135 then
      local lower = inside.lower and 1 or 0
      local hops = self.ledgeHops or 0
      local b = M.track(self.b1e138Prev, self.b1e138 or lower, inside, inside.room, lower, hops)
      if b ~= self.b1e138 then self.b1e138Changes = (self.b1e138Changes or 0) + 1 end
      self.b1e138 = b
      self.b1e138Prev = { obj = inside, room = inside.room, lower = lower, hops = hops }
      -- Stair137 reads its +0xB1E from here (and sees no new room)
      self.room137, self.b1e137 = inside.room, b
    end
    local done0 = self.stair137Done or 0
    local r = ur0(self, ...)
    if (self.stair137Done or 0) ~= done0 then
      -- step 19 stored the plane table's +0xB1E; the level is its +0xA10
      inside = self.interior
      self.b1e138 = self.b1e137 or self.b1e138
      if inside then
        self.b1e138Prev = { obj = inside, room = inside.room, lower = inside.lower and 1 or 0, hops = self.ledgeHops or 0 }
      end
    end
    return r
  end
end

return M
