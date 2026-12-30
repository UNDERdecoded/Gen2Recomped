-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- BLACK / WHITE'S AREA LIGHTS: dawn, day, dusk and night.  -- bwlight1
--
-- /a/0/6/1 holds 56 members, each 15 templates of 52 bytes:
--   +0x00 u16 the period of the day it ENDS in (0 morning, 1 day, 2 evening,
--         3 night, 4 the small hours), +0x02 s16 minutes from that period's start
--   +0x04 u8 x 4  which of the four lights are on
--   +0x08 u16 x 4 their colours (RGB555), +0x10 fx16 x 3 x 4 their directions
--   +0x28 u16 x 4 diffuse, ambient, specular, emission
--   +0x30 u16 fog colour, +0x32 u16 clear colour
-- An area's record (/a/0/1/3, 10 bytes) names its member in byte 7; a place
-- with seasons has four records in a row, and four members.
--
-- READ FROM CODE (ov21, Black): 0x021A0748 reads the member and makes the
-- directions unit vectors, 0x021A07F8 says when a template ends: the hour
-- its period begins at in this season (arm9 0x02011400, a table of 4 x 5
-- bytes) * 3600 + minutes * 60. Drawn by src/render/Gen5Light.lua.

local M = {}

M.PATH, M.AREAS = "/a/0/6/1", "/a/0/1/3"
M.WEATHERS = "/a/0/6/2" -- bwlight2
M.TEMPLATE, M.AREA = 52, 10
M.PERIODS = 5

local function u16(d, o) return d:byte(o + 1) + d:byte(o + 2) * 256 end
local function s16(d, o) local v = u16(d, o) return v >= 32768 and v - 65536 or v end
local function rgb(d, o)
  local v = u16(d, o)
  return { v % 32, math.floor(v / 32) % 32, math.floor(v / 1024) % 32 }
end

-- ONE WHOLE IS MINUS ONE. The DS takes a light's direction as three 10-bit
-- numbers with nine places after the point, so +1.0 does not fit and comes out
-- as -1.0. The window light is stored as (0, 0, 1) and shines on the walls that
-- face the camera: seen on the real game, whose windows are lit at night.
function M.axis(v)
  if v >= 511.5 / 512 then return -1 end
  return v
end

-- member(bytes) -> { template, ... } in the cartridge's order
function M.member(d)
  if type(d) ~= "string" or #d < M.TEMPLATE or #d % M.TEMPLATE ~= 0 then return nil end
  local out = {}
  for t = 0, #d / M.TEMPLATE - 1 do
    local o = t * M.TEMPLATE
    local e = { period = u16(d, o), minutes = s16(d, o + 2), lights = {},
                diffuse = rgb(d, o + 0x28), ambient = rgb(d, o + 0x2A), specular = rgb(d, o + 0x2C),
                emission = rgb(d, o + 0x2E), fog = rgb(d, o + 0x30), clear = rgb(d, o + 0x32) }
    for i = 0, 3 do
      local x, y, z = s16(d, o + 0x10 + i * 6) / 4096, s16(d, o + 0x12 + i * 6) / 4096, s16(d, o + 0x14 + i * 6) / 4096
      local n = math.sqrt(x * x + y * y + z * z)
      if n <= 0 then n = 1 end
      e.lights[i + 1] = { on = d:byte(o + 5 + i) == 1, colour = rgb(d, o + 8 + i * 2), dir = { M.axis(x / n), M.axis(y / n), M.axis(z / n) } }
    end
    if e.period >= M.PERIODS then return nil end
    out[t + 1] = e
  end
  return out
end

-- hours(arm9) -> { [season 0..3] = { [period 0..4] = hour } }, found by the
-- reader's own code (season * 5 + period, one byte a period) and not by an
-- address, so the other version and language are read the same way
function M.hours(arm9)
  if type(arm9) ~= "string" then return nil end
  -- lsl r2, r0, #2 / add r2, r0, r2 / ldr r0, [pc, #4] / add r0, r0, r2 / ldrb r0, [r1, r0] / bx lr
  local code = "\130\0\130\24\1\72\128\24\8\92\112\71"
  local at = arm9:find(code, 1, true)
  while at do
    local lit = at - 1 + 12
    if (at - 1) % 4 == 0 and lit + 4 <= #arm9 then
      local p = u16(arm9, lit) + u16(arm9, lit + 2) * 65536 - 0x02004000
      if p >= 0 and p + 20 <= #arm9 then
        local out, good = {}, true
        for s = 0, 3 do
          out[s] = {}
          for k = 0, 4 do out[s][k] = arm9:byte(p + s * 5 + k + 1) end
          local h = out[s]
          good = good and h[4] == 0 and h[0] < h[1] and h[1] < h[2] and h[2] < h[3] and h[3] < 24
        end
        if good then return out end
      end
    end
    at = arm9:find(code, at + 1, true)
  end
  return nil
end

-- build(rom) -> { members = { [i] = templates }, areas = { [area] = member }, hours }
function M.build(rom)
  local Narc = require("src.import.NarcArchive")
  local bytes, table_ = rom:read(M.PATH), rom:read(M.AREAS)
  local arc = bytes and Narc.parse(bytes)
  if not (arc and table_) then return nil, "no area lights" end
  local out = { members = {}, areas = {} }
  for i = 0, arc.count - 1 do out.members[i] = M.member(arc:get(i)) end
  for a = 0, math.floor(#table_ / M.AREA) - 1 do
    local m = table_:byte(a * M.AREA + 8)
    if out.members[m] then out.areas[a] = m end
  end
  -- the weathers' own members, in the same shape: while one of them is on, its
  -- program puts its member in the area's place (0x021A2108 -> 0x021A0590, over
  -- 60 field frames) and the area's back after it (0x021A05D8) -- bwlight2
  local sky = rom:read(M.WEATHERS)
  local warc = sky and Narc.parse(sky)
  if warc then
    out.weather = {}
    for i = 0, warc.count - 1 do out.weather[i] = M.member(warc:get(i)) end
  end
  local ok, arm9 = pcall(function()
    local raw = rom.arm9 and rom:arm9()
    return raw
  end)
  out.hours = ok and M.hours(arm9) or nil
  if not next(out.members) then return nil, "no light member read" end
  return out
end

return M
