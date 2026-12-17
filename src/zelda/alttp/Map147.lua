-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: THE WORLD MAP'S MIRROR-PORTAL MARKER (OAM slot 15).
--
-- Read on the GBA (the marker routine 0x080B23F8, after Link's head): when
-- the overworld area +0x9C6 is under `cmp r0, #0x3f` + 1 (the Light World)
-- and the spot at index `movs r2, #0xf` (0x080B2468) of the four byte arrays
-- at the literals of 0x080B246A / 0x080B2472 / 0x080B247A (+0x10: x low / x
-- high / y low / y high -- the SNES' bird_travel_x / y [15], the mirror
-- portal's spot, which DarkWorld.lua keeps as game.portalPos) is not 0, the
-- spot goes through the projection 0x080B2C34 (as Link's) and, if on the
-- map, OAM slot `movs r0, #0xf` (0x080B24F2) gets char `movs r0, #0xca`
-- (0x080B24D2), size `movs r0, #2` (0x080B24EE, 16 x 16) and the flags byte
-- the table at the literal of 0x080B24DE [(frame >> 1) & 3] (the palette
-- cycles every 2 frames; no blink) through 0x080B2E5C (the spot - 4). It is
-- drawn before the hole / indicator test, so it shows whatever the map
-- indicator.
-- Found: OwMap146 left it out (r146 OURS): the portal's spot was not marked.
-- Now: OwMap146.marks gets the slot-15 entry from the portal's spot.
-- Checked against the cartridge's routine on made-up states (scratch mk147).

local bit = require("bit")
local band, rshift, bor, lshift = bit.band, bit.rshift, bit.bor, bit.lshift

local M = { NAME = "map147" }

M.SITES = {
  areaCmp = 0x080B2464, idx = 0x080B2468, xlo = 0x080B246A, xhi = 0x080B2472, ylo = 0x080B247A,
  calc = 0x080B24C4, char = 0x080B24D2, shift = 0x080B24D8, mask = 0x080B24DA, flagLit = 0x080B24DE,
  ext = 0x080B24EE, slot = 0x080B24F2, oamCall = 0x080B24F4, calcFn = 0x080B2C34, oamFn = 0x080B2E5C,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local area = imm8(rom, S.areaCmp, 0xFF00, 0x2800)
  local idx = imm8(rom, S.idx, 0xFF00, 0x2200)
  local xl, xh, yl = lit(rom, S.xlo), lit(rom, S.xhi), lit(rom, S.ylo)
  local char = imm8(rom, S.char, 0xFF00, 0x2000)
  local mask = imm8(rom, S.mask, 0xFF00, 0x2100)
  local fl = lit(rom, S.flagLit)
  local ext = imm8(rom, S.ext, 0xFF00, 0x2000)
  local slot = imm8(rom, S.slot, 0xFF00, 0x2000)
  local ok = area ~= nil and idx ~= nil and xl ~= nil and xh == xl + 0x10 and yl == xl + 0x20 and char ~= nil
    and rom:u16(off(S.shift)) == 0x0840 and mask ~= nil and fl ~= nil and ext ~= nil and slot == idx
    and blTarget(rom, S.calc) == S.calcFn and blTarget(rom, S.oamCall) == S.oamFn
  local t = { ok = false }
  if ok then
    t.areaMax, t.char, t.mask, t.ext, t.slot = area, char, mask, ext, slot
    t.flags = {}
    for i = 0, mask do t.flags[i] = rom:u8(off(fl) + i) end
  end
  if check then check(ok == true, "map147: the world map's slot-15 marker (the area compare, the spot arrays via their literals, char / size / slot, the flag table via its literal, the projection / OAM calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the slot-15 entry for a state (st.area = the overworld area index, st.px / st.py = the spot) or nil
function M.entry(t, t6, st)
  if (st.area or 0x40) > t.areaMax then return nil end
  local px, py = (st.px or 0) % 65536, (st.py or 0) % 65536
  if px == 0 and py == 0 then return nil end
  local OW = require("src.zelda.alttp.OwMap146")
  local x, y = OW.project(t6, st, px, py)
  if not x then return nil end
  local fr = band(st.frame or 0, 0xFF)
  local flags = t.flags[band(rshift(fr, 1), t.mask)] or 0
  -- 0x080B2E5C: the char is not the sparkle's, so the spot - 4; 0x080C6368's y rule
  local yy = (y - 4) % 65536
  if (yy + 0x40) % 65536 > 0xFF then yy = 0xC0 end
  return { slot = t.slot, x = band(x - 4, 0x1FF), y = band(yy, 0xFF), tile = band(t.char, 0x1FF), flags = flags, ext = t.ext, map147 = true }
end

function M.install(G)
  if G.map147Installed then return end
  G.map147Installed = true
  local OW = require("src.zelda.alttp.OwMap146")
  if OW.map147 then return end
  OW.map147 = true
  local st0 = OW.state
  OW.state = function(game, om, ...)
    local st = st0(game, om, ...)
    if st and not M.disabled and T(game) then
      local p = game.portalPos
      local a = game.area and game.area.parent
      if type(a) == "number" then
        if game.link and game.link.world == "dw" and a < 0x40 then a = a + 0x40 end
        st.area = a
      end
      if p then st.px, st.py = math.floor(p.x), math.floor(p.y) end
      st.t147 = T(game)
    end
    return st
  end
  local mk0 = OW.marks
  OW.marks = function(t6, st, ...)
    local list = mk0(t6, st, ...)
    local t = st and st.t147
    if t and not M.disabled then
      local e = M.entry(t, t6, st)
      if e then list[#list + 1] = e; M.drawn = (M.drawn or 0) + 1 end
    end
    return list
  end
end

return M
