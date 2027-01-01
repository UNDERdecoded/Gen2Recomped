-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- under1 (user 2026-12-31: "revamp the underwater areas and the oceans to be more detailed and fitting for the game"): THE LOOK OF THE
-- WORLD BELOW THE WATER as plain settings. PURE (tests). under/UnderFx1 draws it.
--
-- HOW A ROOM SWITCHES IT ON: a + room with `underwater = true` has it at once (preset "reef"). To choose, one line in the room file:
-- (cool: how far the yellow of sand is taken out, 0..1, 0.55 when a look says nothing)
--     underLook = "deep"                                        a named preset
--     underLook = { "ruin", surface = 220, fish = 2 }           a preset with changes (any key of a preset below)
--     underLook = { "reef", regions = { trench = "deep" } }     a seabed segment: another look per region id (blended as Wes swims over)
-- Heights are in field units over the room's own floor (y = 0): `surface` = where the light comes from, `base` = where it is darkest.
local M = {}
M.PRESETS = {
  -- shallow: clear turquoise, strong moving light, beams, many fish
  reef = { near = { 0.17, 0.60, 0.66 }, deep = { 0.03, 0.20, 0.38 }, keep = { 0.74, 0.97, 1.0 }, dens = 0.00085, caus = 0.36, beams = 0.34, surface = 190, base = -40,
    amb = { 0.38, 0.52, 0.60 }, key = { 0.52, 0.72, 0.80 }, grass = 1.0, grassKit = "green", fish = 3, fishKit = "silver" },
  -- a kelp forest: green light, softer beams between the plants
  kelp = { near = { 0.20, 0.52, 0.42 }, deep = { 0.02, 0.17, 0.22 }, keep = { 0.62, 0.96, 0.98 }, cool = 0.7, dens = 0.0011, caus = 0.30, beams = 0.46, surface = 190, base = -40,
    amb = { 0.36, 0.52, 0.48 }, key = { 0.54, 0.72, 0.62 }, grass = 1.3, grassKit = "olive", fish = 3, fishKit = "gold" },
  -- a fresh spring under the desert: the clearest water of all, warm sand
  spring = { near = { 0.26, 0.66, 0.62 }, deep = { 0.05, 0.27, 0.36 }, keep = { 0.70, 0.96, 1.0 }, cool = 0.8, dens = 0.0007, caus = 0.36, beams = 0.40, surface = 150, base = -50,
    amb = { 0.36, 0.48, 0.52 }, key = { 0.46, 0.62, 0.66 }, grass = 1.2, grassKit = "green", fish = 2, fishKit = "gold" },
  -- old stones: pale blue-green, still, dusty light
  ruin = { near = { 0.18, 0.50, 0.54 }, deep = { 0.02, 0.15, 0.27 }, keep = { 0.74, 0.95, 0.98 }, dens = 0.0010, caus = 0.32, beams = 0.44, surface = 200, base = -40,
    amb = { 0.36, 0.47, 0.52 }, key = { 0.50, 0.66, 0.70 }, grass = 0.6, grassKit = "olive", fish = 2, fishKit = "silver" },
  -- a wreck: grey-green, dim, silt in the water
  wreck = { near = { 0.14, 0.44, 0.48 }, deep = { 0.02, 0.13, 0.22 }, keep = { 0.70, 0.93, 0.95 }, dens = 0.0013, caus = 0.26, beams = 0.36, surface = 200, base = -40,
    amb = { 0.33, 0.44, 0.48 }, key = { 0.44, 0.60, 0.64 }, grass = 0.7, grassKit = "olive", fish = 2, fishKit = "silver" },
  -- a cave with some daylight somewhere
  cave = { near = { 0.08, 0.36, 0.44 }, deep = { 0.01, 0.08, 0.17 }, keep = { 0.68, 0.92, 1.0 }, dens = 0.0010, caus = 0.26, beams = 0.14, surface = 240, base = -30,
    amb = { 0.30, 0.42, 0.52 }, key = { 0.34, 0.50, 0.58 }, grass = 0.5, grassKit = "glow", fish = 1, fishKit = "silver" },
  -- the deep: dark blue, hardly any light from above
  deep = { near = { 0.05, 0.26, 0.44 }, deep = { 0.008, 0.06, 0.17 }, keep = { 0.50, 0.74, 0.92 }, dens = 0.0014, caus = 0.05, beams = 0.08, surface = 320, base = -60,
    amb = { 0.27, 0.38, 0.52 }, key = { 0.26, 0.42, 0.56 }, grass = 0.5, grassKit = "glow", fish = 1, fishKit = "deep" },
  -- the deep where the plants shine
  glow = { near = { 0.07, 0.30, 0.46 }, deep = { 0.02, 0.05, 0.18 }, keep = { 0.66, 0.88, 1.0 }, dens = 0.0012, caus = 0.10, beams = 0.06, surface = 340, base = -60,
    amb = { 0.28, 0.36, 0.52 }, key = { 0.24, 0.38, 0.54 }, grass = 1.1, grassKit = "glow", fish = 2, fishKit = "deep" },
  -- pipes and steel under the sea (nothing grows)
  steel = { near = { 0.08, 0.32, 0.42 }, deep = { 0.01, 0.08, 0.15 }, keep = { 0.70, 0.92, 1.0 }, dens = 0.0012, caus = 0.10, beams = 0.0, surface = 260, base = -30,
    amb = { 0.30, 0.40, 0.48 }, key = { 0.30, 0.44, 0.52 }, grass = 0, grassKit = "olive", fish = 0, fishKit = "deep" },
}
M.DEFAULT = "reef"
M.BLEND = { "near", "deep", "keep", "amb", "key", "dens", "caus", "beams", "surface", "base" } -- (what fades from one region's look to the next)

local function copy(v) if type(v) ~= "table" then return v end; local o = {}; for k, x in pairs(v) do o[k] = copy(x) end; return o end
-- a room's setting -> a full look (a new table); an unknown name gives the default and says so in .unknown
function M.resolve(u)
  local name, over = u, nil
  if type(u) == "table" then name, over = u[1] or u.preset, u end
  local p = M.PRESETS[name or M.DEFAULT]
  local l = copy(p or M.PRESETS[M.DEFAULT])
  l.name = p and (name or M.DEFAULT) or M.DEFAULT
  if not p then l.unknown = tostring(name) end
  for k, v in pairs(over or {}) do if k ~= 1 and k ~= "preset" and k ~= "regions" then l[k] = copy(v) end end
  return l
end
-- the look of a room (its def), at a region id of a seabed segment
function M.of(room, region)
  local u = room and room.underLook
  if region and type(u) == "table" and u.regions and u.regions[region] then
    local r = u.regions[region]
    local l = M.resolve(r)
    if u.surface and not (type(r) == "table" and r.surface) then l.surface = u.surface end
    if u.base and not (type(r) == "table" and r.base) then l.base = u.base end
    return l
  end
  return M.resolve(u)
end
-- a step k (0..1) from look a toward look b, in place
function M.toward(a, b, k)
  for _, key in ipairs(M.BLEND) do
    local x, y = a[key], b[key]
    if type(x) == "table" then for i = 1, 3 do x[i] = x[i] + (y[i] - x[i]) * k end else a[key] = x + (y - x) * k end
  end
  for _, key in ipairs({ "name", "grass", "grassKit", "fish", "fishKit" }) do a[key] = b[key] end
  return a
end

-- the light record of an underwater room (hm/HmUnderwater.light) from its look
function M.light(room)
  local l = M.of(room)
  local inf = { { 0.18, 0.93, 0.32, l.key[1], l.key[2], l.key[3] } }
  local d, n = l.deep, l.near
  return { phase = "underwater", lights = { amb = copy(l.amb), inf = inf }, sky = { n[1] * 0.45, n[2] * 0.5, n[3] * 0.6 }, low = { d[1], d[2] * 0.8, d[3] * 0.8 } },
    { amb = copy(l.amb), inf = copy(inf), pts = {}, spots = {}, fog = { start = 260, stop = 1500, d[1] * 1.2, d[2] * 1.15, d[3] * 1.15 }, plusHm = true }
end

-- the plants that sway (drawn by under/UnderFx1 instead of standing stiff): how far their tops go (u per u of height)
M.SWAY = { ["original3.kelp_tall"] = 0.13, ["original.seaweed"] = 0.17, ["reef1.kelp_short"] = 0.15, ["reef1.kelp_mid"] = 0.13, ["reef1.kelp_giant"] = 0.11,
  ["reef1.sea_fan"] = 0.05, ["reef1.anemone"] = 0.10, ["reef1.glow_whips"] = 0.07, ["reef1.glow_bulbs"] = 0.06 }
M.GLOWS = { ["reef1.glow_whips"] = 1, ["reef1.glow_bulbs"] = 1 } -- (their pale parts shine by themselves)
return M
