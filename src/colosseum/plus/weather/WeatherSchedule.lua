-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER, round 1: WHERE the wind blows and WHEN the sandstorms come (pure: no love.*; tests).
--
-- AREAS: every open-road segment (road/RoadPatch: a room with `segment.id`) is an area; its entry says how
-- sandy it is (`sand` 0..1: the ground streaks / dust bunnies' density), the prevailing wind (`wind`, degrees
-- in ROAD units: 0 = toward the segment's end b, 90 = to its right) and, for the desert segments picked for
-- them, `storm` = its SANDSTORM schedule. + rooms join an area with `weather = { area = "R2" }` in their data
-- (or by the AREA_OF_ROOM table below).
--
-- THE SCHEDULE (user 2026-12-16: intermittent, ~10 minutes, different areas): the weather clock is the + save's
-- play time (PlusSave doc.time, seconds: kept in the save, runs only while the + game runs - "real time"
-- minutes of play). Time is cut in SLOTS (`slot` s, by area); slot k of an area holds at most one storm,
-- decided by a hash of (save seed, area, k): with chance `chance` a storm of `min`..`max` s (about 10 min)
-- starts at a random offset inside the slot (the slot's tail never cuts it). So gaps are random (from
-- `slot - max` up to several slots), every storm is ~10 minutes, and the same save always sees the same storms
-- (fair, reproducible); a new save (a new seed) sees others. Each slot's last `gap` s stay clear, so two storms
-- are never closer than `gap` s. A storm fades in over `rampIn` s and out over
-- `rampOut` s (the visuals' / the battles' strength); a battle starts IN the storm while strength >= 0.5.

local M = {}

M.AREAS = {
  -- R1 The Long Road (Outskirt Stand -> Phenac): dunes + hardpan; P2's story sandstorm road -> frequent
  R1 = { title = "R1 THE LONG ROAD", sand = 1.0, wind = 70, bunnies = 3,
    storm = { chance = 0.6, min = 540, max = 660, slot = 2700, rampIn = 45, rampOut = 60, phase = 600, gap = 900 } },
  -- R2 The Wash Road (Phenac -> Pyrite): the wash and its dunes
  R2 = { title = "R2 THE WASH ROAD", sand = 0.85, wind = 105, bunnies = 3,
    storm = { chance = 0.5, min = 540, max = 660, slot = 3000, rampIn = 45, rampOut = 60, phase = 1500, gap = 900 } },
  -- R4 The Mine Road: canyon and mesas -> dust, no storms
  R4 = { title = "R4 THE MINE ROAD", sand = 0.55, wind = 80, bunnies = 2 },
  -- R5 The Valley Road: green scrub foothills -> a light breeze only
  R5 = { title = "R5 THE VALLEY ROAD", sand = 0.12, wind = 60, bunnies = 0 },
  -- R6 The Lab Track: the open salt pan -> salt-sand storms
  R6 = { title = "R6 THE LAB TRACK", sand = 0.8, wind = 120, bunnies = 2,
    storm = { chance = 0.45, min = 540, max = 660, slot = 3300, rampIn = 45, rampOut = 60, phase = 300, gap = 900 } },
  -- R8 The Tower Road: the paved highway (sand drifts over the asphalt, no storms near the tower)
  R8 = { title = "R8 THE TOWER ROAD", sand = 0.6, wind = 95, bunnies = 2 },
  -- R9 The Canyon Road: the deep canyon funnels the wind -> rarer storms, a north wind down the canyon
  R9 = { title = "R9 THE CANYON ROAD", sand = 0.7, wind = 10, bunnies = 2,
    storm = { chance = 0.35, min = 540, max = 660, slot = 3600, rampIn = 40, rampOut = 50, phase = 2100, gap = 900 } },
}
M.ORDER = { "R1", "R2", "R4", "R5", "R6", "R8", "R9" }
-- + rooms that belong to a road's area (their own `weather.area` wins)
M.AREA_OF_ROOM = { ["plus:oasis_r2"] = "R2", ["plus:oasis_r2_deep"] = false }
M.BATTLE_MIN = 0.5 -- strength from which a battle starts in the sandstorm

-- ---- a small deterministic hash / generator (pure arithmetic, LuaJIT and Lua 5.1 alike) ----------------------
local MOD = 2147483647
function M.hashString(s)
  local h = 2166136261 % MOD
  for i = 1, #(s or "") do h = (h * 31 + s:byte(i)) % MOD end
  return h
end

-- a generator over (seed, area, k): returns r() -> [0, 1)
function M.gen(seed, area, k)
  local s = ((tonumber(seed) or 1) % MOD + M.hashString(area) * 7919 + (k or 0) * 104729) % MOD
  s = (s * 48271 + 12345) % MOD
  if s <= 0 then s = s + 1 end
  return function()
    s = (s * 16807) % MOD
    return s / MOD
  end
end

-- slot k's storm of an area: start, stop (clock seconds) or nil
function M.window(seed, area, k, def)
  def = def or (M.AREAS[area] and M.AREAS[area].storm)
  if not def then return nil end
  local r = M.gen(seed, area, k)
  r(); r() -- warm the generator (neighbouring seeds drift apart)
  if r() >= (def.chance or 0.5) then return nil end
  local dur = def.min + (def.max - def.min) * r()
  local slot = def.slot or 3000
  local off = math.max(0, slot - dur - (def.gap or 0)) * r() -- the slot's tail keeps `gap` s clear before the next one
  local t0 = k * slot + off - (def.phase or 0)
  return t0, t0 + dur
end

-- the storm state of an area at clock t: { active, strength 0..1, t0, t1, left (s), nextAt (s from now) }
function M.at(seed, area, t, def)
  def = def or (M.AREAS[area] and M.AREAS[area].storm)
  local out = { active = false, strength = 0 }
  if not def then return out end
  local slot = def.slot or 3000
  local k = math.floor((t + (def.phase or 0)) / slot)
  -- this slot's or the previous one's (a storm never spans two slots, but the phase shifts them)
  for kk = k - 1, k do
    local a, b = M.window(seed, area, kk, def)
    if a and t >= a and t < b then
      local s = 1
      if t - a < def.rampIn then s = (t - a) / def.rampIn end
      if b - t < def.rampOut then s = math.min(s, (b - t) / def.rampOut) end
      out.active, out.strength, out.t0, out.t1, out.left = true, math.max(0, math.min(1, s)), a, b, b - t
    end
  end
  if not out.active then
    for kk = k, k + 12 do
      local a = M.window(seed, area, kk, def)
      if a and a > t then out.nextAt = a - t; break end
    end
  end
  return out
end

-- every storm of an area between two clock times (tests, the journal)
function M.list(seed, area, from, to, def)
  def = def or (M.AREAS[area] and M.AREAS[area].storm)
  local out = {}
  if not def then return out end
  local slot = def.slot or 3000
  for k = math.floor((from + (def.phase or 0)) / slot) - 1, math.floor((to + (def.phase or 0)) / slot) + 1 do
    local a, b = M.window(seed, area, k, def)
    if a and b > from and a < to then out[#out + 1] = { a, b } end
  end
  return out
end

-- the wind of an area at clock t: dirDeg (road units), strength 0..1 (+ gusts); storm strength s pushes it up
function M.wind(area, t, s)
  local A = M.AREAS[area] or {}
  local base = A.wind or 90
  local swing = 22 * math.sin(t * 2 * math.pi / 1030 + M.hashString(area) % 7) + 9 * math.sin(t * 2 * math.pi / 211)
  local gust = math.max(0, math.sin(t * 2 * math.pi / 37) * math.sin(t * 2 * math.pi / 13.7))
  local strength = 0.45 + 0.15 * math.sin(t * 2 * math.pi / 610) + 0.25 * gust
  s = s or 0
  strength = strength + (1.0 - strength) * s
  return base + swing * (1 - 0.6 * s), math.max(0.1, math.min(1.2, strength + 0.2 * s * gust))
end

-- a + room's / a road room's area id (nil = no weather there)
function M.areaOfRoom(rec)
  if not rec then return nil end
  local pr = rec.plusRoom
  if type(pr) == "table" then
    local w = pr.weather
    if type(w) == "table" and type(w.area) == "string" then return M.AREAS[w.area] and w.area or nil end
    local seg = pr.segment
    if type(seg) == "table" and type(seg.id) == "string" and M.AREAS[seg.id] then return seg.id end
  end
  local a = rec.name and M.AREA_OF_ROOM[rec.name]
  if a then return a end
  return nil
end

return M
