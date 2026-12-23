-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER round 2 (user 2026-12-22): WHERE the new weathers stand and WHEN (pure: no love.*; tests).
-- "In the desert also add a mirage effect and some areas with excessive heat that have it with sunny day active in battle
-- the whole time in those areas, and do the same with rain: create some areas with rain where rain dance is active in
-- battle the whole time. Same with hail in the snowy area: create hailstorms that are active the whole time in battle.
-- Similar to the sandstorms we have already."
--
-- ZONES: ellipses in a road segment's own ROAD units (x across, z along: the DesertLink way - the road files stay ROAD's,
-- nothing is placed in them), by road room id. kind = "heat" | "rain" | "hail"; mode:
--   * "always"   - permanent (the caldera rim's ground heat, the rain woods, the glacier's hail);
--   * "day"      - the sun-baked flats: EXTREME HEAT from mid-morning to early evening by the road's clock (RoadPatch's
--                  clock: the device's time, as the road's light set), cool at night (the long cycle);
--   * "schedule" - showers / squalls on the sandstorms' schedule (WeatherSchedule.window / at with the zone's own record,
--                  the + save's weather seed and play clock: same save, same weather).
-- k = the zone's share at a point (1 inside `core`, 0 at `edge`, smooth) x the time factor. A battle started where
-- k >= BATTLE_MIN begins in the zone's weather for the WHOLE battle (battle/Weather1: permanent, no countdown; a weather
-- move replaces it as the Gen 3 rules do - the sandstorm zones' rule). `wild` = the zone's own encounter tables
-- (encounters/weather2.lua) while k >= BATTLE_MIN.
-- ROOMS: + rooms (not roads) with a standing weather of their own: WHIRL SHOALS' storm (KYOGRE r11's look: rain until
-- LUGIA is won back - `calmFlag`), battles there begin in the rain. Weather is never in interiors.

local M = {}
M.BATTLE_MIN = 0.5
M.EDGE, M.CORE = 1.3, 0.85 -- default ellipse metric: nothing past EDGE, full inside CORE
M.KIND = {
  heat = { battle = "sun", label = "EXTREME HEAT", short = "HEAT" },
  rain = { battle = "rain", label = "RAIN", short = "RAIN" },
  hail = { battle = "hail", label = "HAILSTORM", short = "HAIL" },
}
-- "day" mode: minutes of the road clock (ramps in / out)
M.DAY = { 450, 540, 1050, 1140 } -- 7:30 .. 9:00 full .. 17:30 .. 19:00 gone

M.ZONES = {
  -- R3 THE DUST ROAD: the dry wash the road dips through in mesa country - a sun-baked basin (mirages on the hardpan)
  ["plus:road_r3"] = {
    { id = "scorch_wash", kind = "heat", title = "THE SCORCH WASH", x = 40, z = 9800, rx = 1250, rz = 1050, mode = "day",
      wild = { day = "weather2.scorch_day" } },
  },
  -- R8 THE TOWER ROAD: the paved highway over the open flats - heat shimmer and mirage pools on the asphalt
  ["plus:road_r8"] = {
    { id = "glare_flats", kind = "heat", title = "THE GLARE FLATS", x = 250, z = 3500, rx = 1500, rz = 1450, mode = "day",
      wild = { day = "weather2.glare_day" } },
  },
  -- R5 THE VALLEY ROAD: the volcano's lava field below Mt. Battle (the ground's own heat, day and night) and the Tobin
  -- highlands' showers round the rapids
  ["plus:road_r5"] = {
    { id = "ember_rim", kind = "heat", title = "THE EMBER RIM", x = 0, z = 23900, rx = 1500, rz = 950, mode = "always",
      wild = { day = "weather2.ember_day", night = "weather2.ember_night" } },
    { id = "tobin_highlands", kind = "rain", title = "THE TOBIN HIGHLANDS", x = -900, z = 13600, rx = 1800, rz = 2000,
      mode = "schedule", heavy = true,
      storm = { chance = 0.65, min = 480, max = 720, slot = 1800, rampIn = 35, rampOut = 45, phase = 700, gap = 420 },
      wild = { day = "weather2.tobin_rain", night = "weather2.tobin_rain" } },
  },
  -- R4 THE MINE ROAD: the forest stretch into Agate with MIRROR MERE and the brook - it always rains in the RAINWOOD
  ["plus:road_r4"] = {
    { id = "rainwood", kind = "rain", title = "THE RAINWOOD", x = 500, z = 20500, rx = 2400, rz = 1500, mode = "always",
      wild = { day = "weather2.rainwood_day", night = "weather2.rainwood_night" } },
  },
  -- SALTWIND SEA: a squall line over the middle of the route (LOOKOUT ISLET / the TWINS) - surf tables stay the sea's
  ["plus:sea_s1"] = {
    { id = "squall", kind = "rain", title = "THE SQUALL LINE", x = 0, z = 7000, rx = 2700, rz = 1300, mode = "schedule", heavy = true,
      storm = { chance = 0.6, min = 420, max = 660, slot = 1500, rampIn = 30, rampOut = 40, phase = 300, gap = 360 } },
  },
  -- THE NORTHREACH (R15): two permanent HAILSTORMS - the high snowfield east of the road and the glacier tongue at the
  -- Rimeglass Cavern (the region's scheduled BLIZZARDS, plus/ice/IceRegion, blow over all of it as before)
  ["plus:ice_road"] = {
    { id = "hailfield", kind = "hail", title = "THE HAILFIELD", x = 1900, z = 8700, rx = 1250, rz = 1500, mode = "always",
      wild = { day = "weather2.hailfield", night = "weather2.hailfield" } },
    { id = "glacier_tongue", kind = "hail", title = "THE GLACIER TONGUE", x = -500, z = 15700, rx = 1500, rz = 950, mode = "always",
      wild = { day = "weather2.glacier", night = "weather2.glacier" } },
  },
}
M.ORDER = { "plus:road_r3", "plus:road_r8", "plus:road_r5", "plus:road_r4", "plus:sea_s1", "plus:ice_road" }
M.ROAD_TITLE = { ["plus:road_r3"] = "R3 THE DUST ROAD", ["plus:road_r8"] = "R8 THE TOWER ROAD", ["plus:road_r5"] = "R5 THE VALLEY ROAD",
  ["plus:road_r4"] = "R4 THE MINE ROAD", ["plus:sea_s1"] = "SALTWIND SEA", ["plus:ice_road"] = "THE NORTHREACH" }

M.ROOMS = {
  ["plus:whirl_shoals"] = { id = "whirl_storm", kind = "rain", title = "WHIRL SHOALS", calmFlag = "lq08.done" },
}

local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
M.sstep = sstep

function M.metric(z, x, zz)
  local dx, dz = (x - z.x) / z.rx, (zz - z.z) / z.rz
  return math.sqrt(dx * dx + dz * dz)
end

-- the zone's share in space (0 outside edge .. 1 inside core)
function M.space(z, e) return sstep(z.edge or M.EDGE, z.core or M.CORE, e) end

-- the "day" factor at a clock minute
function M.dayFactor(minute)
  local D = M.DAY
  local m = (minute or 720) % 1440
  if m <= D[1] or m >= D[4] then return 0 end
  if m < D[2] then return sstep(D[1], D[2], m) end
  if m > D[3] then return 1 - sstep(D[3], D[4], m) end
  return 1
end

-- the zone's time factor (+ the schedule record when scheduled)
function M.timeFactor(z, seed, t, minute)
  if z.mode == "day" then return M.dayFactor(minute) end
  if z.mode == "schedule" then
    local Sched = require("src.colosseum.plus.weather.WeatherSchedule")
    local r = Sched.at(seed or 1, "W2_" .. z.id, t or 0, z.storm)
    return r.strength or 0, r
  end
  return 1
end

-- the strongest zone of a road room at a road point -> zone, k, e, time record
function M.at(roomName, lx, lz, seed, t, minute)
  local list = M.ZONES[roomName]
  if not list then return nil, 0 end
  local best, bk, be, brec = nil, 0, nil, nil
  for _, z in ipairs(list) do
    local e = M.metric(z, lx, lz)
    local sp = M.space(z, e)
    if sp > 0 then
      local tf, rec = M.timeFactor(z, seed, t, minute)
      local k = sp * tf
      if not best or k > bk then best, bk, be, brec = z, k, e, rec end
    end
  end
  if not best then return nil, 0 end
  return best, bk, be, brec
end

-- a + room's own standing weather (flag = function(name) -> bool)
function M.room(roomName, flag)
  local r = M.ROOMS[roomName]
  if not r then return nil end
  if r.calmFlag and flag and flag(r.calmFlag) then return nil end
  return r
end

-- the battle kind of a zone (Weather1's names)
function M.battleKind(z) return z and M.KIND[z.kind] and M.KIND[z.kind].battle or nil end

-- the encounter table of a zone for a clock phase ("night" or other)
function M.wildTable(z, phase)
  local w = z and z.wild
  if not w then return nil end
  if phase == "night" and w.night then return w.night end
  return w.day
end

-- every zone (forecast / tests): { room, zone }
function M.all()
  local out = {}
  for _, room in ipairs(M.ORDER) do for _, z in ipairs(M.ZONES[room] or {}) do out[#out + 1] = { room = room, zone = z } end end
  return out
end

-- a zone's forecast line (seed / play clock t / road minute)
local function mmss(s) s = math.max(0, math.floor(s or 0)); return ("%d:%02d"):format(math.floor(s / 60), s % 60) end
M.mmss = mmss
M.ROAD_SHORT = { ["plus:road_r3"] = "R3", ["plus:road_r8"] = "R8", ["plus:road_r5"] = "R5", ["plus:road_r4"] = "R4",
  ["plus:sea_s1"] = "SEA", ["plus:ice_road"] = "R15" }
function M.forecast(room, z, seed, t, minute)
  local K = M.KIND[z.kind]
  local where = ("%s (%s)"):format((z.title or z.id):gsub("^THE ", ""), M.ROAD_SHORT[room] or M.ROAD_TITLE[room] or room)
  if z.mode == "always" then return ("%s: %s, always"):format(where, K.label), true end
  if z.mode == "day" then
    local f = M.dayFactor(minute)
    if f >= M.BATTLE_MIN then return ("%s: %s now (by day 9:00-17:30)"):format(where, K.label), true end
    return ("%s: cool - %s by day (9:00-17:30)"):format(where, K.label), false
  end
  local tf, r = M.timeFactor(z, seed, t, minute)
  if r and r.active then return ("%s: %s now, %s left"):format(where, K.label, mmss(r.left)), tf >= M.BATTLE_MIN end
  if r and r.nextAt then return ("%s: clear, %s likely in %s"):format(where, K.label, mmss(r.nextAt)), false end
  return ("%s: clear"):format(where), false
end

return M
