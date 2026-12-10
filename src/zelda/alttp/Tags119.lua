-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 119: TWO SMALL ID MAPS FROM THE CARTRIDGE'S CODE.
--
--   overlay   Dungeons26.OVERLAY_TAG (room tag -> the base overlay of
--             Dung_TagRoutine_Func2, 0x0807B074). The tag routine table
--             (kDungTagroutines, the literal of the tag dispatcher 0x0807B564)
--             holds, for these tags, a three-instruction routine `push {lr};
--             movs r0, #av; bl Func2`: every entry of that shape is read.
--             The GBA's tag 0x24 is one of them (Func2 with overlay 1, like
--             0x21); no room uses 0x24, so the port's own 0x24 branch
--             (overlay 5 once) is never reached either way.
--   roller    Traps27's roller directions (sprite_D at SpritePrep_Roller_*):
--             the prep table (the literal at 0x080C38E0, entry = sprite type)
--             gives each roller's prep, `movs r2, #d` then a call of the
--             common prep (the same routine for all four) -- d is kept by
--             type.

local bit = require("bit")
local band = bit.band

local M = { NAME = "tags119" }

M.A = {
  tagLit = 0x0807B564, func2 = 0x0807B074,
  prepTabLit = 0x080C38E0, rollerFirst = 0x5D, rollerLast = 0x60,   -- Traps27's roller range
}

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end

-- a tag routine of the shape push {lr}; movs r0, #n; bl Func2 -> n
local function overlayOf(rom, entry)
  local a = band(entry, 0xFFFFFFFE)
  if a < 0x08000000 or a >= 0x08200000 then return nil end
  if rom:u16(off(a)) ~= 0xB500 then return nil end
  local mv = rom:u16(off(a) + 2)
  if band(mv, 0xFF00) ~= 0x2000 then return nil end
  if blTarget(rom, a + 4) ~= M.A.func2 then return nil end
  return band(mv, 0xFF)
end

-- a roller's prep: `movs r2, #d` followed by a bl (the common prep) within its first instructions
local function rollerOf(rom, entry)
  local a = band(entry, 0xFFFFFFFE)
  if a < 0x08000000 or a >= 0x08200000 then return nil end
  for k = 0, 16 do
    local h = rom:u16(off(a + k * 2))
    if band(h, 0xFF00) == 0x2200 then
      local tgt = blTarget(rom, a + k * 2 + 2)
      if tgt then return band(h, 0xFF), tgt end
    end
  end
  return nil
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local A = M.A
  local t = { overlay = {}, roller = {} }
  local tagTab = lit(rom, A.tagLit)
  local ok = tagTab ~= nil and tagTab >= 0x08000000 and rom:u16(off(A.func2)) == 0xB5F0
  local n = 0
  if ok then
    for tag = 0, 0x3F do
      local av = overlayOf(rom, rom:u32(off(tagTab) + tag * 4))
      if av then t.overlay[tag] = av; n = n + 1 end
    end
  end
  ok = ok and n >= 4
  -- the prep table: read through the literal word itself (it is the pool entry of the sprite prep's `ldr`)
  local prep = ok and rom:u32(off(A.prepTabLit)) or nil
  local common
  if prep and prep >= 0x08000000 and prep < 0x08200000 then
    for ty = A.rollerFirst, A.rollerLast do
      local d, tgt = rollerOf(rom, rom:u32(off(prep) + ty * 4))
      if not d then ok = false break end
      common = common or tgt
      ok = ok and tgt == common and d < 4
      t.roller[ty] = d
    end
  else ok = false end
  if not ok then check(false, "tags119: the overlay tag routines / the roller preps") return {} end
  check(true, "tags119: the overlay tag routines / the roller preps")
  return t
end

-- ------------------------------------------------------------ run time
local function T(data) return data and data.t and data.t.tags119 end

-- Dungeons26.OVERLAY_TAG filled in place (data = the game's data)
function M.bind(data)
  local t = T(data)
  if not (t and t.overlay) or M.bound == t then return t end
  M.bound = t
  local O = require("src.zelda.alttp.Dungeons26").OVERLAY_TAG
  for k in pairs(O) do O[k] = nil end
  for k, v in pairs(t.overlay) do O[tonumber(k) or k] = v end
  return t
end

-- a roller's direction by sprite type (nil without the import)
function M.rollerD(data, ty)
  local t = T(data)
  local r = t and t.roller
  return r and (r[ty] or r[tostring(ty)])
end

function M.install(G)
  if G.tags119Installed then return end
  G.tags119Installed = true
  local D = require("src.zelda.alttp.Dungeons26")
  if D.tags119Wrapped then return end
  D.tags119Wrapped = true
  local tags0 = D.overlayTags
  -- Holes90 / others call D.overlayTags through the module table: bind first
  function D.overlayTags(game)
    M.bind(game.data)
    return tags0(game)
  end
end

return M
