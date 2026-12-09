-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 119: THE DOORS' FINAL TYPES FROM THE CARTRIDGE'S OWN DRAWERS.
--
-- Interior.lua carried a hand-written FINAL map (the type a door word's type
-- becomes once drawn, per wall): 0x36 / 0x38 (one-sided shutters), 0x48 /
-- 0x4A (trap shutters) and the south wall's 0x1E. On the GBA the room loader
-- (0x0807FBC4) sets +0x964 (position * 2), +0x968 and +0x974 (the type) and
-- calls the wall's dispatcher from the table at the literal of 0x0807FBF4
-- (north / south / west / east); the drawer flags the slot through
-- RoomDraw_FlagDoorsAndGetFinalType (0x0807E398: +0x18B0[slot] = slot << 8 |
-- type, +0x18F0[slot] = the wall) and the high-range drawers (0x0807E8C0 /
-- 0x0807EA94 / 0x0807EB24 / 0x0807EC0C, the compares at 0x0807E92A /
-- 0x0807EAB4 / 0x0807EB8E / 0x0807EC34) and the low-range ones then patch
-- the slot's low byte with the final type.
--
-- Here each wall's dispatcher runs at import (FrontRun) once per even type
-- 0x00..0x4E with a closed door at a position without a mirror (the
-- adjacent-opened mask 0): the slot's low byte is the final type; the types
-- whose final differs are kept, by wall (data.t.door119.final). The run also
-- answers the mirrored case (a north / west door at positions 6-11 draws its
-- south / east mirror first, through the same south / east drawer).
--
-- Found: the south wall's trap shutters are 0x48 -> 0x40, 0x4A -> 0x44 (the
-- drawer at 0x0807EA94 stores 0x40 first and keeps it for 0x48); the old map
-- had them the other way round (0x44 / 0x40), so a north trap shutter's south
-- mirror and every south trap shutter took the other final type.

local bit = require("bit")
local band = bit.band

local M = { NAME = "door119" }

M.A = {
  base = 0x03002230,
  loader = 0x0807FBC4, dispLit = 0x0807FBF4,
  flag = 0x0807E398,
  pos = 0x964, type = 0x968, type2 = 0x974, slotCtr = 0xB08, opened = 0xBFE,
  slots = 0x18B0, walls = 0x18F0,
}

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

-- the four dispatchers (the loader's table)
function M.dispatchers(rom)
  local t = lit(rom, M.A.dispLit)
  if not t then return nil end
  local d = {}
  for w = 0, 3 do d[w] = rom:u32(off(t) + w * 4) end
  return d
end

-- one drawer run: the slot words written (low byte = the final type)
function M.run(romStr, disp, wall, t, pos)
  local FR = require("src.zelda.alttp.FrontRun")
  local A = M.A
  local S = FR.new(romStr)
  local B = A.base
  S.w16(B + A.type, t); S.w16(B + A.type2, t); S.w16(B + A.pos, pos)
  S.w16(B + A.slotCtr, 0); S.w16(B + A.opened, 0)
  for k = 0, 15 do S.w16(B + A.slots + k * 2, 0xEEEE) end
  pcall(S.call, disp, 400000)
  local out = {}
  for k = 0, 15 do
    local w = S.r16(B + A.slots + k * 2)
    if w ~= 0xEEEE then out[k] = { final = band(w, 0xFF), wall = S.r16(B + A.walls + k * 2) } end
  end
  return out
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local d = M.dispatchers(rom)
  local ok = d ~= nil and rom:u16(off(M.A.flag)) == 0xB5F0
  if ok then for w = 0, 3 do ok = ok and d[w] >= 0x08000000 and d[w] < 0x08100000 and d[w] % 2 == 1 end end
  if not ok then check(false, "door119: the door dispatchers / flag routine") return {} end
  local s = rom.data
  local final, mirror = {}, {}
  local n = 0
  for w = 0, 3 do
    final[w] = {}
    for t = 0, 0x4E, 2 do
      local o = M.run(s, d[w], w, t, 4)
      local sl = o[0]
      if sl and sl.wall == w and sl.final ~= t then final[w][t] = sl.final; n = n + 1 end
    end
  end
  -- the mirrored case (north / west at position 7): the mirror slot (| 8) is the opposite wall's final
  for _, w in ipairs({ 0, 2 }) do
    for t in pairs(final[w]) do
      local o = M.run(s, d[w], w, t, 14)
      local m = o[8]
      if m then mirror[#mirror + 1] = { wall = w, type = t, mwall = m.wall, final = m.final } end
    end
  end
  -- the mirror goes through the opposite wall's drawer: its final must be that wall's
  for _, e in ipairs(mirror) do
    ok = ok and e.mwall == e.wall + 1 and e.final == (final[e.mwall][e.type] or e.type)
  end
  ok = ok and n >= 4 and #mirror >= 2
  if not ok then check(false, "door119: the doors' final types") return {} end
  check(true, "door119: the doors' final types")
  return { final = final }
end

-- the imported finals into Interior's FINAL (in place); data = the game's data
function M.bind(data)
  local t = data and data.t and data.t.door119
  if not (t and t.final) or M.bound == t then return t end
  M.bound = t
  local I = require("src.zelda.alttp.Interior")
  local F = I.FINAL
  if not F then return t end
  for w = 0, 3 do
    F[w] = F[w] or {}
    for k in pairs(F[w]) do F[w][k] = nil end
    for k, v in pairs(t.final[w] or t.final[tostring(w)] or {}) do F[w][tonumber(k) or k] = v end
  end
  return t
end

function M.install(G) end

return M
