-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S VaryColorsByDVs (02:$7A3E), round 112.
--
-- With the wInitialOptions bit the import read (field.polished.judge112
-- .colorVary) set, a pic's two middle colours are nudged by the mon's six
-- DVs, one 5-bit channel per DV (GetColorChannelVariedByDV):
--   colour 1: red by HP, green by Atk, blue by Def
--   colour 2: red by Spe, green by SAt, blue by SDf
-- DV 2 adds 4, DV 8 takes 4, any other DV adds (dv & 3) and takes (dv >> 2);
-- a channel pushed past 31 comes back 5, one pushed below 0 goes up 5.
-- Smeargle's colour 2 is first replaced from its own table, picked by the low
-- two bits of Atk and Def (the shiny table for a shiny), then varied.
-- Answers the palette unchanged on every other cartridge.
local M = {}

local floor = math.floor

local function cfg(data)
  local f = data and data.field
  local p = f and f.polished
  local j = p and p.judge112
  return j and j.colorVary or nil
end

function M.active(data)
  if require("src.core.GameVersion").get() ~= "polishedcrystal" then return false end
  local c = cfg(data)
  if not c then return false end
  local okS, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
  local t = okS and PS.tables and PS.tables(data)
  local initial = t and t.options and tonumber(t.options.initial) or 0
  return floor(initial / 2 ^ (tonumber(c.optionBit) or 0)) % 2 == 1
end

-- GetColorChannelVariedByDV: channel d (0..31) by DV e (0..15)
function M.channel(d, e)
  local a
  if e == 2 then
    a = d + 4
    if a >= 32 then a = a - 5 end
    return a
  elseif e == 8 then
    a = d - 4
    if a < 0 then return a + 5 end
    if a >= 32 then a = a - 5 end
    return a
  end
  a = (e % 4) + d - floor(e / 4)
  if a < 0 then return a + 5 end
  if a >= 32 then a = a - 5 end
  return a
end

local function to5(c) return floor((tonumber(c) or 0) * 31 / 255 + 0.5) end
local function to8(v) return floor(v * 255 / 31 + 0.5) end

local function word5(w)
  return { w % 32, floor(w / 32) % 32, floor(w / 1024) % 32 }
end

-- a new 4-colour palette (0..255 channels) for `mon`, or `pal` itself
function M.vary(data, pal, mon)
  if not (type(pal) == "table" and pal[2] and pal[3] and type(mon) == "table") then return pal end
  if not M.active(data) then return pal end
  local d = mon.dvs
  if type(d) ~= "table" or d.spdef == nil then return pal end
  local function dv(k) return (tonumber(d[k]) or 0) % 16 end
  local c1 = { to5(pal[2][1]), to5(pal[2][2]), to5(pal[2][3]) }
  local c2 = { to5(pal[3][1]), to5(pal[3][2]), to5(pal[3][3]) }
  local c = cfg(data)
  local sm = c.smeargle
  local num = mon.species and tonumber(tostring(mon.species):match("(%d+)$"))
  if sm and num == sm.species then
    local list = require("src.pokemon.Pokemon").isShiny(mon) and sm.shiny or sm.normal
    local w = list and (list[(dv("attack") % 4) * 4 + dv("defense") % 4]
                     or list[tostring((dv("attack") % 4) * 4 + dv("defense") % 4)])
    if w then c2 = word5(w) end
  else
    c1[1] = M.channel(c1[1], dv("hp"))
    c1[2] = M.channel(c1[2], dv("attack"))
    c1[3] = M.channel(c1[3], dv("defense"))
  end
  c2[1] = M.channel(c2[1], dv("speed"))
  c2[2] = M.channel(c2[2], dv("spatk"))
  c2[3] = M.channel(c2[3], dv("spdef"))
  local out = { pal[1], { to8(c1[1]), to8(c1[2]), to8(c1[3]) }, { to8(c2[1]), to8(c2[2]), to8(c2[3]) }, pal[4] }
  return out
end

return M
