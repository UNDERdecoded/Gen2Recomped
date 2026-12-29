-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- BLACK / WHITE'S LIGHT, by the clock and the season.  -- bwlight1
--
-- At night the real Castelia City is dark blue; the port drew every place of
-- these games at full brightness, day and night. The data is the cartridge's
-- (`gen5_area_light`, src/import/Gen5AreaLight.lua). An import from before it
-- was read has none, and is drawn exactly as it always was.
--
-- READ FROM CODE (ov21, Black):
--   * 0x021A07B4 picks the first template whose time still lies ahead (it is
--     the time a template ENDS); 0x021A0458 steps it: when that comes, every
--     colour and direction goes to the next one's in 60 field frames,
--     straight (0x021A0974)
--   * 0x021A066C sends the lights, and the template's own diffuse, ambient,
--     specular and emission as the GLOBAL ones -- which land and buildings do
--     not use: MEASURED (Nuvema's path, grass and roof at four hours), they
--     are drawn with their materials' own colours (`shape.mat`)
--   * which of the four lights reach a material is its polygon attribute's bits
--     0-3 (`shape.lights`): the sun for nearly all, the second light for
--     windows (yellow at night, orange at dusk). With none its own COLOR is
--     drawn and no hour changes it: lamps, light cones
--
-- The sum is the DS's own (GBATEK "3D Polygon Light Parameters"): emission,
-- and for each light diffuse x facing + specular x shine + ambient, each
-- times the light's colour, cut off at full. It is worked out in the mesh
-- shader (Gen4Model), so the hour turns without a mesh being built again.
--
-- One light for the whole picture: the player's own zone's, as on the DS.

local M = {}

M.ENABLED = true
M.FADE = 60 / 30          -- seconds: 60 field frames

local STEADY = { 5, 10, 17, 20, 0 }

local function game() return package.loaded["src.core.Game"] end

function M.data(data)
  local G = game()
  data = data or (G and G.data)
  local t = data and rawget(data, "gen5_area_light")
  return type(t) == "table" and t.members and t or nil
end

-- when template `t` ENDS in `season`, in seconds from midnight
function M.endOf(t, hours, season)
  local h = hours and hours[season or 0]
  local hour = h and h[t.period] or (not h and STEADY[t.period + 1]) or 0
  return hour * 3600 + t.minutes * 60
end

-- pick(templates, hours, season, seconds) -> index, seconds since it started
-- (0x021A07B4: the first whose end lies ahead; after them all the first, whose
-- end is midnight)
function M.pick(templates, hours, season, now)
  local best = 1
  for i = 1, #templates do
    if M.endOf(templates[i], hours, season) > now then best = i break end
  end
  local since = now - M.endOf(templates[best > 1 and best - 1 or #templates], hours, season)
  if since < 0 then since = since + 86400 end
  return best, since
end

local function lerp(a, b, t) return a + (b - a) * t end
local function mix3(a, b, t) return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) } end

function M.blend(a, b, t)
  if t >= 1 or a == b then return b end
  local out = { lights = {} }
  for i = 1, 4 do
    local p, q = a.lights[i], b.lights[i]
    -- (which lights are on changes at once, 0x021A09F6)
    out.lights[i] = { on = q.on, colour = mix3(p.colour, q.colour, t), dir = mix3(p.dir, q.dir, t) }
  end
  return out
end

-- the member an area is lit by in a season
function M.memberOf(D, area, season)
  area = tonumber(area)
  if not (D and area and D.areas) then return nil end
  local a = require("src.render.Gen5Seasons").areaFor(area, season)
  return D.members[D.areas[a] or D.areas[area] or -1]
end

-- at(D, area, season, seconds) -> the light then: a template, or two mixed
function M.at(D, area, season, now)
  local member = M.memberOf(D, area, season)
  if not member or #member == 0 then return nil end
  local i, since = M.pick(member, D.hours, season, now)
  local t = member[i]
  if since >= M.FADE then return t, i end
  return M.blend(member[i > 1 and i - 1 or #member], t, since / M.FADE), i
end

-- ---- the frame ----------------------------------------------------------

local function seconds()
  local d = os.date("*t")
  local s = d.hour * 3600 + d.min * 60 + d.sec
  -- the seconds in between, so that the two seconds of a change are smooth
  local clock = love and love.timer and love.timer.getTime and love.timer.getTime()
  if clock then
    if M._sec ~= s then M._sec, M._clock = s, clock end
    s = s + math.min(0.99, clock - M._clock)
  end
  return s
end

-- the light of the player's zone now; nil = none known, drawn as before
local kept = {}
function M.now()
  if not M.ENABLED then return nil end
  local G = game()
  local D = M.data(G and G.data)
  local ow = G and G.overworld
  local def = ow and ow.map and ow.map.def
  if not (D and def and def.gen5) then return nil end
  local terrain = rawget(G.data, "gen4_terrain")
  local record = terrain and terrain.maps and terrain.maps[def.id]
  local area = record and record.area
  if not area then return nil end
  local season = require("src.render.Gen5Seasons").current()
  local now = seconds()
  if kept.area == area and kept.season == season and kept.D == D and math.abs(now - kept.at) < 1 / 60 then return kept.light end
  local light, index = M.at(D, area, season, now)
  -- a template that stands is one and the same table, so what was worked out
  -- from it is still good
  kept = { area = area, season = season, D = D, at = now, light = light, index = index }
  return light
end

-- whether the ground of `def` is lit this way at all (asked as a mesh is built)
function M.lights(def)
  if not (M.ENABLED and def and def.gen5) then return false end
  return M.data() ~= nil
end

-- a material's own colours: { diffuse | ambient << 16, specular | emission << 16 }
-- (Gen4ModelPack `mat`), RGB555; bit 15 of the first is not a colour
local function rgb555(v)
  v = v % 32768
  return { v % 32, math.floor(v / 32) % 32, math.floor(v / 1024) % 32 }
end
local colours = {}
function M.material(mat)
  local key = mat[1] * 4294967296 + mat[2]
  local m = colours[key]
  if not m then
    m = { key = key, diffuse = rgb555(mat[1]), ambient = rgb555(math.floor(mat[1] / 65536)),
          specular = rgb555(mat[2]), emission = rgb555(math.floor(mat[2] / 65536)) }
    colours[key] = m
  end
  return m
end

-- terms(light, mask, material) -> { base, diff[4], spec[4] }, 0..1 a channel
local byLight = setmetatable({}, { __mode = "k" })
function M.terms(light, mask, own)
  mask = (tonumber(mask) or 15) % 16
  local cache = byLight[light]
  if not cache then cache = {} byLight[light] = cache end
  local byMask = cache[own]
  if not byMask then byMask = {} cache[own] = byMask end
  local out = byMask[mask]
  if out then return out end
  out = { base = { 0, 0, 0 }, diff = {}, spec = {} }
  for c = 1, 3 do out.base[c] = own.emission[c] / 31 end
  for i = 1, 4 do
    local L = light.lights[i]
    out.diff[i], out.spec[i] = { 0, 0, 0 }, { 0, 0, 0 }
    if L.on and math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then
      for c = 1, 3 do
        local k = L.colour[c] / 31
        out.base[c] = out.base[c] + k * own.ambient[c] / 31
        out.diff[i][c] = k * own.diffuse[c] / 31
        out.spec[i][c] = k * own.specular[c] / 31
      end
    end
  end
  byMask[mask] = out
  return out
end

-- colour(light, mask, material, n, look) -> r, g, b: the shader's sum in Lua
-- (the characters, and the tests). `look`: the way the camera looks, a unit vector
function M.colour(light, mask, own, n, look)
  local t = M.terms(light, mask, own)
  local r, g, b = t.base[1], t.base[2], t.base[3]
  for i = 1, 4 do
    local d = light.lights[i].dir
    local f = math.max(0, -(n[1] * d[1] + n[2] * d[2] + n[3] * d[3]))
    local h = look and math.max(0, -(n[1] * (d[1] + look[1]) + n[2] * (d[2] + look[2]) + n[3] * (d[3] + look[3])) / 2) or 0
    local s = math.max(0, 2 * h * h - 1)
    r, g, b = r + t.diff[i][1] * f + t.spec[i][1] * s, g + t.diff[i][2] * f + t.spec[i][2] * s, b + t.diff[i][3] * f + t.spec[i][3] * s
  end
  return math.min(1, r), math.min(1, g), math.min(1, b)
end

-- WHAT A CHARACTER'S PICTURE IS DRAWN IN. MEASURED on the real game (the white
-- of the player's cap, 5 bits a channel): in the open 22 24 31 and 23 24 31 at
-- night, 31 31 27 at dusk, full in the morning and at noon; on Castelia's ring,
-- where the turned view turns the picture away from the sun, 26 26 31 in the
-- morning. The first light alone, on a picture that faces the camera, over a
-- glow of its own: these colours give all of it.
M.PERSON = { diffuse = { 31, 31, 31 }, ambient = { 28, 28, 28 }, specular = { 0, 0, 0 }, emission = { 8, 8, 8 } }
local FIELD = { 0, -0.8, -0.6 }   -- the field camera's own way, for a camera the player turns
function M.people(light, look)
  look = look or FIELD
  return M.colour(light, 1, M.PERSON, { -look[1], -look[2], -look[3] })
end

-- how much of the night there is, 0..1, for the sky behind a free camera (the
-- port's own): it falls over the last half hour of the evening, so that it is
-- there when the night's light is, and lifts over the first hour of the morning
function M.nightness(def)
  local D = M.lights(def) and M.data()
  if not D then return nil end
  local h = D.hours and D.hours[require("src.render.Gen5Seasons").current()] or { [0] = 5, 10, 17, 20, 0 }
  local t = seconds() / 3600
  if t >= h[3] or t < h[0] then return 1 end
  if t > h[3] - 0.5 then return (t - h[3] + 0.5) * 2 end
  return math.max(0, 1 - (t - h[0]))
end

return M
