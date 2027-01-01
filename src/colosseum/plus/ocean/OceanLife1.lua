-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ocean1 (OCEAN-SURFACE, 2026-12-31; user: "revamp ... the oceans to be more detailed and fitting for the game"): LIFE ON THE SEA, above water.
--   * the WAKE behind the ridden POKeMON: two arms of foam that spread and break up, churned water between them, a bow wave;
--   * FOAM ROUND what stands or floats in the sea (stacks, rocks, markers, boats, buoys): a ring that breathes with the swell;
--   * things ADRIFT that ride the swell: a fishing boat at anchor, a raft, lost cargo, logs, kelp, nets (library theme ocean1);
--   * WINGULL on the wing (the game's own model from the player's disc at run time, by reference; none without it), a fish that jumps, now and then a dark fin that cuts the water a long way off.
-- One room = one row of M.ROOMS (places in room units; a road room: road units). Everything is drawn from a clock and a few numbers, nothing is
-- saved, nothing can be bumped but the big boats (a circle on the room's collision). LOW: fewer WINGULL, no fin, shorter wake.
-- M.OFF = true: none of it. Original geometry and shader. Called from ocean/DiveMarks.draw3d (road rooms and rooms alike, after the waters).

local M = {}
M.OFF = false
M.N = 1
M.WINGULL, M.WINGULL_H = 309, 8 -- the disc's species row (dex 278); u tall beside Wes's 17
M.stats = { birds = 0, draws = 0, foam = 0, solid = 0, drift = 0, trail = 0, err = nil }
local sin, cos, pi, max, min, sqrt, floor, abs = math.sin, math.cos, math.pi, math.max, math.min, math.sqrt, math.floor, math.abs
local SG = require("src.colosseum.plus.water.SeaGlsl1")

-- drift = { piece, x, z, facing, bob (0 = it stands on the bed), scale?, solid = r?, foam = { rx, rz }? }, foam = { x, z, rx, rz } round pieces the
-- room's own data places, birds = { x, z, r, y, n }. sea_s1's `scatter`: M.scatter fills the rest of the open sea.
M.ROOMS = {
  ["plus:sea_s1"] = {
    level = 0, fish = true, fin = true, scatter = true,
    drift = {
      { "ocean1.fishing_boat", 330, 1080, 62, 1.0, solid = 24, foam = { 38, 15 } }, { "ocean1.fishing_boat", -620, 9060, 205, 1.0, solid = 24, foam = { 38, 15 } }, { "ocean1.raft", -1180, 3800, 30, 0.9, solid = 15, foam = { 20, 16 } },
      { "ocean1.drift_crates", 170, 3050, 20, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", -330, 6020, 140, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", 1500, 6500, 80, 0.8, foam = { 17, 14 } },
      { "ocean1.net_floats", -420, 1750, 12, 0.5 }, { "ocean1.net_floats", 640, 8950, 75, 0.5 }, { "ocean1.drift_log", -190, 4450, 35, 0.6, foam = { 24, 6 } },
      { "ocean1.drift_log", 330, 7300, 100, 0.6, foam = { 24, 6 } }, { "ocean1.drift_log", -2050, 4300, 10, 0.6, foam = { 24, 6 } }, { "ocean1.kelp_mat", 210, 2150, 0, 0.35 },
      { "ocean1.kelp_mat", 262, 2196, 130, 0.35, scale = 0.8 }, { "ocean1.kelp_mat", -1290, 7260, 40, 0.35 }, { "ocean1.kelp_mat", -1680, 7290, 200, 0.35, scale = 1.2 },
      { "ocean1.kelp_mat", -1240, 6900, 90, 0.35 }, { "ocean1.kelp_mat", -150, 7700, 60, 0.35 },
    },
    foam = { { -700, 3300, 50, 42 }, { 640, 5650, 44, 38 }, { -960, 5250, 44, 38 }, { 238, 6500, 30, 28 }, { 358, 6502, 30, 26 }, { -360, 2700, 34, 25 }, { 520, 3350, 34, 25 }, { -430, 7950, 36, 27 }, { 800, 8300, 34, 25 },
      { 1980, 5500, 34, 25 }, { 700, 4650, 40, 25 }, { 1240, 4930, 40, 25 }, { -860, 8420, 50, 43 }, { 130, 900, 9, 9 }, { -130, 2300, 9, 9 }, { 130, 3700, 9, 9 }, { -130, 5100, 9, 9 }, { 130, 6100, 9, 9 }, { -130, 7400, 9, 9 }, { 130, 8600, 9, 9 }, { 170, 9230, 8, 8 }, { -170, 9230, 8, 8 },
      { -560, 4300, 72, 32 }, { -800, 1400, 6, 6 } },
    birds = { { -1500, 2400, 150, 95, 4 }, { -700, 3300, 90, 135, 3 }, { 298, 6500, 100, 110, 3 }, { -860, 8420, 110, 118, 3 }, { 330, 1080, 80, 60, 3 }, { 0, 9500, 160, 85, 4 }, { 1300, 4300, 170, 80, 3 }, { -560, 4300, 110, 60, 3 } },
  },
  ["plus:saltwind_cove"] = {
    level = 0.2, fish = true, fin = false,
    drift = {
      { "ocean1.fishing_boat", -144, -369, 78, 1.0, solid = 24, foam = { 38, 15 } }, { "ocean1.fishing_boat", 186, -1134, 200, 1.0, solid = 24, foam = { 38, 15 } }, { "original2.rowboat", 351, -597, 40, 0.7, foam = { 17, 8 } },
      { "original2.rowboat", 150, -215, 130, 0.7, foam = { 17, 8 } }, { "ocean1.net_floats", 165, -390, 20, 0.5 }, { "ocean1.drift_crates", -124, -700, 60, 0.8, foam = { 17, 14 } },
      { "ocean1.kelp_mat", 82, -1010, 10, 0.35 }, { "ocean1.kelp_mat", 0, -865, 120, 0.35 }, { "ocean1.sea_stack", -420, -780, 0, 0, solid = 30, scale = 0.7, foam = { 35, 29 } },
      { "ocean1.sea_rocks", -124, -1134, 30, 0, solid = 28, foam = { 34, 25 } }, { "ocean1.reef_top", 420, -900, 80, 0, solid = 30, foam = { 40, 25 } }, { "ocean1.channel_marker", 62, -721, 0, 0, solid = 10, foam = { 9, 9 } },
      { "ocean1.gull_post", 186, -617, 40, 0, solid = 7, foam = { 8, 8 } }, { "ocean1.gull_post", -330, -420, 0, 0, solid = 7, foam = { 8, 8 } }, { "original2.buoy", -300, -1000, 0, 1.1, foam = { 6, 6 } },
      { "ocean1.drift_log", 300, -420, 100, 0.6, foam = { 24, 6 } },
    },
    birds = { { 60, -190, 90, 60, 3 }, { -260, -420, 130, 85, 3 } },
  },
  ["plus:driftwood_town"] = {
    level = 0.2, fish = true, fin = false,
    drift = {
      { "ocean1.fishing_boat", 130, -390, 100, 1.0, solid = 24, foam = { 38, 15 } }, { "original2.rowboat", 30, -320, 20, 0.7, foam = { 17, 8 } }, { "original2.rowboat", -150, -230, 160, 0.7, foam = { 17, 8 } },
      { "ocean1.net_floats", -140, -430, 60, 0.5 }, { "ocean1.drift_log", -200, -330, 60, 0.6, foam = { 24, 6 } }, { "ocean1.kelp_mat", 180, -490, 0, 0.35 },
      { "ocean1.drift_crates", 180, -290, 130, 0.8, foam = { 17, 14 } }, { "ocean1.gull_post", -80, -320, 20, 0, solid = 7, foam = { 8, 8 } }, { "ocean1.channel_marker", -30, -470, 0, 0, solid = 10, foam = { 9, 9 } },
      { "ocean1.sea_rocks", -200, -515, 10, 0, solid = 28, foam = { 34, 25 } },
    },
    birds = { { -60, -170, 80, 60, 3 }, { 90, -380, 110, 75, 2 } },
  },
  ["plus:saltwind_isles"] = {
    level = 0.8, fish = true, fin = true,
    drift = {
      { "ocean1.fishing_boat", 186, 453, 100, 1.0, solid = 24, foam = { 38, 15 } }, { "original2.rowboat", 426, 0, 30, 0.7, foam = { 17, 8 } }, { "ocean1.raft", 773, 79, 70, 0.9, solid = 15, foam = { 20, 16 } },
      { "ocean1.net_floats", -426, -53, 90, 0.5 }, { "ocean1.sandbar", 426, 453, 10, 0, solid = 50, foam = { 72, 32 } }, { "ocean1.sea_stack", 799, -266, 0, 0, solid = 35, scale = 0.8, foam = { 40, 33 } },
      { "ocean1.reef_top", -480, -266, 20, 0, solid = 30, foam = { 40, 25 } }, { "ocean1.sea_rocks", -80, 500, 200, 0, solid = 28, foam = { 34, 25 } }, { "ocean1.kelp_mat", 426, 213, 30, 0.35 },
      { "ocean1.kelp_mat", 480, 250, 150, 0.35, scale = 0.8 }, { "ocean1.drift_crates", -266, -746, 60, 0.8, foam = { 17, 14 } }, { "ocean1.channel_marker", 426, -800, 0, 0, solid = 10, foam = { 9, 9 } },
      { "ocean1.drift_log", 440, -260, 20, 0.6, foam = { 24, 6 } }, { "ocean1.gull_post", 300, 330, 0, 0, solid = 7, foam = { 8, 8 } }, { "ocean1.beacon", 800, 520, 0, 0, solid = 42, foam = { 50, 43 } },
    },
    birds = { { -170, -30, 110, 95, 3 }, { 420, 120, 110, 70, 3 } },
  },
  ["plus:tidewrack_atoll"] = {
    level = 2.6, fish = true, fin = true,
    drift = {
      { "ocean1.sea_stack", -560, -533, 40, 0, solid = 39, scale = 0.9, foam = { 45, 37 } }, { "ocean1.sea_arch", 639, -426, 60, 0 }, { "ocean1.sea_rocks", -640, 479, 0, 0, solid = 28, foam = { 34, 25 } },
      { "ocean1.reef_top", 533, 639, 30, 0, solid = 30, foam = { 40, 25 } }, { "ocean1.reef_top", -666, -320, 100, 0, solid = 30, foam = { 40, 25 } }, { "ocean1.sandbar", -480, 650, 160, 0, solid = 50, foam = { 72, 32 } },
      { "ocean1.drift_crates", 613, 453, 0, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", -373, -666, 80, 0.8, foam = { 17, 14 } }, { "ocean1.raft", 319, 680, 40, 0.9, solid = 15, foam = { 20, 16 } },
      { "ocean1.drift_log", 346, -666, 20, 0.6, foam = { 24, 6 } }, { "ocean1.kelp_mat", 559, -613, 0, 0.35 }, { "ocean1.kelp_mat", 666, 239, 90, 0.35 },
      { "ocean1.kelp_mat", -660, 120, 30, 0.35 }, { "original2.rowboat", 240, 720, 140, 0.7, foam = { 17, 8 } },
    },
    birds = { { 0, 0, 170, 80, 4 }, { -560, -533, 80, 120, 2 } },
  },
  ["plus:whirl_shoals"] = {
    level = 0.8, fish = false, fin = false,
    drift = {
      { "ocean1.sea_stack", -440, 500, 0, 0, solid = 35, scale = 0.8, foam = { 40, 33 } }, { "ocean1.sea_stack", 420, -560, 90, 0, solid = 35, scale = 0.8, foam = { 40, 33 } }, { "ocean1.sea_rocks", 410, 512, 0, 0, solid = 28, foam = { 34, 25 } },
      { "ocean1.sea_rocks", -410, 343, 120, 0, solid = 28, foam = { 34, 25 } }, { "ocean1.drift_crates", 168, 560, 40, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", 429, 82, 100, 0.8, foam = { 17, 14 } },
      { "ocean1.drift_log", -261, 575, 70, 0.6, foam = { 24, 6 } }, { "ocean1.channel_marker", 200, -520, 0, 0, solid = 10, foam = { 9, 9 } }, { "original2.buoy", 298, 605, 0, 1.1, foam = { 6, 6 } },
      { "original2.rowboat", -470, -560, 30, 0.7, foam = { 17, 8 } },
    },
    birds = {  },
  },
  ["plus:wreck_deck"] = {
    level = 0.8, fish = true, fin = true,
    drift = {
      { "ocean1.drift_crates", -225, -312, 0, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", -225, 294, 70, 0.8, foam = { 17, 14 } }, { "ocean1.drift_crates", 346, 155, 120, 0.8, foam = { 17, 14 } },
      { "ocean1.raft", -329, 190, 40, 0.9, solid = 15, foam = { 20, 16 } }, { "ocean1.drift_log", -329, -52, 80, 0.6, foam = { 24, 6 } }, { "ocean1.drift_log", 363, 17, 20, 0.6, foam = { 24, 6 } },
      { "ocean1.net_floats", 363, -312, 45, 0.5 }, { "ocean1.sea_rocks", -364, -364, 0, 0, solid = 28, foam = { 34, 25 } }, { "ocean1.reef_top", -370, 380, 60, 0, solid = 30, foam = { 40, 25 } },
      { "ocean1.sea_stack", 390, 400, 0, 0, solid = 30, scale = 0.7, foam = { 35, 29 } }, { "ocean1.kelp_mat", -329, -190, 0, 0.35 }, { "original2.buoy", 363, -173, 0, 1.1, foam = { 6, 6 } },
    },
    birds = { { 0, 0, 110, 120, 3 } },
  },
  ["plus:hollowmere"] = {
    level = 1.4, fish = true, fin = false,
    drift = {
      { "ocean1.raft", -87, 101, 60, 1.0, solid = 15, foam = { 20, 16 } }, { "original2.rowboat", 73, 86, 120, 0.7, foam = { 17, 8 } }, { "original2.rowboat", -146, -1, 40, 0.7, foam = { 17, 8 } },
      { "ocean1.gull_post", 117, 218, 0, 0, solid = 7, foam = { 8, 8 } }, { "ocean1.drift_log", -117, 218, 80, 0.6, foam = { 24, 6 } }, { "ocean1.channel_marker", 132, -15, 0, 0, solid = 10, foam = { 9, 9 } },
    },
    birds = { { 0, 60, 160, 110, 3 } },
  },
  ["plus:vr_lake"] = {
    level = 3, fish = true, fin = false,
    drift = {
      { "ocean1.drift_log", 20, 60, 30, 0.6, foam = { 24, 6 } }, { "original2.rowboat", 150, 90, 80, 0.7, foam = { 17, 8 } }, { "ocean1.raft", -160, -80, 20, 0.9, solid = 15, foam = { 20, 16 } },
      { "ocean1.drift_log", -190, 110, 120, 0.6, foam = { 24, 6 } }, { "ocean1.gull_post", 190, -90, 0, 0, solid = 7, foam = { 8, 8 } },
    },
    birds = {  },
  },
  ["plus:rl_mirrorlake"] = {
    level = 1.0, fish = true, fin = false,
    drift = {
      { "ocean1.drift_log", -74, -117, 20, 0.6, foam = { 24, 6 } }, { "original2.rowboat", 74, -117, 110, 0.7, foam = { 17, 8 } },
    },
    birds = {  },
  },
  ["plus:oasis_r2"] = {
    level = 0, fish = true, fin = false,
    drift = {
      { "ocean1.drift_log", -30, 88, 20, 0.6, foam = { 24, 6 } },
    },
    birds = {  },
  },
}

-- THE REST OF THE OPEN SEA (pure): one thing in every 880 u of it, by a hash (the same every time), never near a dive spot, an arrival, a
-- door, a stop, an island or anything placed by hand. S = road/RoadSea.prep; r = the room -> a list like `drift`
M.CELL = 880
M.KINDS = { -- piece, bob, solid, foam rx rz, scale lo, hi, room it needs
  { "ocean1.sea_rocks", 0, 28, 34, 25, 0.9, 1.2, 120 }, { "ocean1.kelp_mat", 0.35, nil, nil, nil, 0.8, 1.3, 60 }, { "ocean1.reef_top", 0, 30, 40, 25, 0.9, 1.2, 120 }, { "ocean1.drift_log", 0.6, nil, 24, 6, 0.9, 1.1, 60 },
  { "ocean1.drift_crates", 0.8, nil, 17, 14, 1, 1, 60 }, { "ocean1.net_floats", 0.5, nil, nil, nil, 1, 1, 110 }, { "ocean1.sea_stack", 0, 44, 50, 42, 0.6, 1.0, 170 }, { "original2.buoy", 1.1, nil, 6, 6, 1, 1, 40 },
  { "ocean1.raft", 0.9, 15, 20, 16, 1, 1, 80 }, { "ocean1.sandbar", 0, 50, 72, 32, 0.9, 1.1, 190 }, { "ocean1.gull_post", 0, 7, 8, 8, 1, 1, 60 }, { "original2.rowboat", 0.7, nil, 17, 8, 1, 1, 60 }, { "ocean1.fishing_boat", 1.0, 24, 38, 15, 1, 1, 110 },
}
function M.scatter(S, r)
  local RS = require("src.colosseum.plus.road.RoadSea")
  local keep = {}
  local function no(x, z, d) keep[#keep + 1] = { x, z, d } end
  for _, e in ipairs(r.entries or {}) do no(e[1], e[3], 170) end
  for _, d in ipairs(r.doors or {}) do no(d.x, d.z, 170) end
  for _, o in ipairs(r.obstacles or {}) do no(o.x, o.z, (o.r or 24) + 120) end
  for _, n in ipairs(r.npcs or {}) do no(n.x, n.z, 120) end
  for _, p in ipairs(((r.segment or {}).decor or {}).place or {}) do no(p[2], p[3], 260) end
  for _, d in ipairs(M.ROOMS[r.id] and M.ROOMS[r.id].drift or {}) do no(d[2], d[3], 260) end
  local out = {}
  local ch = r.segment.chunks
  local C = M.CELL
  local x0, x1, z0, z1 = ch.x0 * 2048 - 300, (ch.x1 + 1) * 2048 + 300, 300, (ch.z1 + 1) * 2048 - 200
  local i = 0
  for cz = 0, floor((z1 - z0) / C) - 1 do for cx = 0, floor((x1 - x0) / C) - 1 do
    i = i + 1
    local function h(k) return (sin(cx * 127.1 + cz * 311.7 + k * 74.7) * 43758.5453) % 1 end
    local kd = M.KINDS[floor(h(1) * #M.KINDS) + 1]
    for try = 0, 3 do
      local x, z = x0 + (cx + 0.15 + 0.7 * h(2 + try * 3)) * C, z0 + (cz + 0.15 + 0.7 * h(3 + try * 3)) * C
      local ok = abs(x) > 230
      for _, q in ipairs(keep) do if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < q[3] ^ 2 then ok = false; break end end
      if ok then for a = 0, 7 do local an = a / 8 * 2 * pi; for _, m in ipairs({ 0.5, 1 }) do if RS.classify(S, RS.height(S, x + cos(an) * kd[8] * m, z + sin(an) * kd[8] * m)) ~= "deep" then ok = false end end end end
      if ok then
        x, z = floor(x), floor(z)
        out[#out + 1] = { kd[1], x, z, floor(h(9) * 360), kd[2], solid = kd[3], scale = kd[6] + (kd[7] - kd[6]) * h(10), foam = kd[4] and { kd[4], kd[5] } or nil }
        no(x, z, 330)
        break
      end
    end
  end end
  return out
end

-- THE LAKES AND POOLS OF THE LAND ROADS (pure): reeds in the shallows, a log, on a wide one a rowboat and a post. p = a prepared pool of
-- road/RoadRiver, wet(x, z) = deep water there
function M.pool(p, wet)
  local out = {}
  local r = p.r or 0
  if r < 46 then return out end
  local function h(k) return (sin(p.x * 0.127 + p.z * 0.311 + k * 74.7) * 43758.5453) % 1 end
  local function at(rr, k, need)
    for t = 0, 5 do
      local a = (h(k) + t / 6) * 2 * pi
      local x, z = p.x + cos(a) * r * rr, p.z + sin(a) * r * rr
      if wet(x, z) and wet(x + need, z) and wet(x - need, z) and wet(x, z + need) and wet(x, z - need) then return floor(x), floor(z), floor(h(k + 5) * 360) end
    end
  end
  for k = 1, r >= 150 and 7 or r >= 90 and 5 or 3 do local x, z, f = at(0.80, k * 1.7, 5); if x then out[#out + 1] = { "original.reeds", x, z, f, 0, scale = 1 + 0.5 * h(k + 20) } end end
  if r >= 90 then local x, z, f = at(0.5, 31, 26); if x then out[#out + 1] = { "ocean1.drift_log", x, z, f, 0.4, scale = 0.8, foam = { 20, 5 } } end end
  if r >= 150 then
    local x, z, f = at(0.62, 41, 22); if x then out[#out + 1] = { "original2.rowboat", x, z, f, 0.5, foam = { 17, 8 } } end
    x, z, f = at(0.70, 51, 14); if x then out[#out + 1] = { "ocean1.gull_post", x, z, f, 0, solid = 7, foam = { 8, 8 } } end
  end
  return out
end

-- water2: what grows and lies along a road river's banks (every river of every road by itself): reeds in the quiet water, stones where it
-- runs; never at a crossing, a ford or the road. Road units, from the river's own line
function M.bank(rv, W, roadX, RR)
  local out = {}
  if rv.dry or rv.length < 80 or rv.hw < 16 then return out end
  local function h(k) return (sin(rv.length * 0.0137 + rv.hw * 3.1 + k * 74.7) * 43758.5453) % 1 end
  local step = max(95, rv.length / 60)
  local n = 0
  local s = 40 + 60 * h(1)
  while s < rv.length - 30 and n < 60 do
    n = n + 1
    local a, b
    for k = 1, #rv.pts - 1 do if rv.pts[k + 1][3] >= s then a, b = rv.pts[k], rv.pts[k + 1]; break end end
    if a then
      local t = (s - a[3]) / max(1e-6, b[3] - a[3])
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = sqrt(dx * dx + dz * dz); if l < 1e-6 then dx, dz, l = 0, 1, 1 end
      local side = h(n * 3.7) < 0.5 and -1 or 1
      local fast = false
      for _, r in ipairs(rv.rapids or {}) do if s > (r[1] or 0) - 20 and s < (r[2] or 0) + 20 then fast = true end end
      local stone = fast or h(n * 5.3) < 0.38
      local d = rv.hw - (stone and 9 + 14 * h(n * 2.9) or 7 + 6 * h(n * 2.9))
      if d < rv.hw * 0.45 then d = rv.hw * 0.45 end
      local x, z = a[1] + dx * t - dz / l * d * side, a[2] + dz * t + dx / l * d * side
      local ok = not roadX or math.abs(x - roadX(z)) > 150
      for _, r in ipairs(rv.fords or {}) do if s > (r[1] or 0) - 30 and s < (r[2] or 0) + 30 then ok = false end end
      for _, c in ipairs(W.crossings or {}) do if (c.z - z) ^ 2 + ((roadX and roadX(c.z) or 0) - x) ^ 2 < 160 ^ 2 then ok = false end end
      if ok and RR then local _, _, who = RR.waterAt(W, x, z); if who ~= rv then ok = false end end -- (not in another water's mouth)
      if ok then
        local y = RR and RR.level(rv, s) + 0.3 or 0
        if stone then -- alone, in twos or threes; big and small, some almost under
          for k = 1, 1 + floor(h(n * 9.7) * 2.99) do
            local q = n * 11.3 + k * 5.9
            local sc = 0.07 + (k == 1 and 0.30 or 0.13) * h(q) ^ 1.6
            local a2, r2 = h(q + 1) * 2 * pi, k == 1 and 0 or 7 + 15 * h(q + 2)
            out[#out + 1] = { "ocean1.sea_rocks", x + cos(a2) * r2, z + sin(a2) * r2, floor(h(q + 3) * 360), 0, scale = sc, near = true, y = y - 14 * sc * h(q + 4), foam = { 30, 24 } }
          end
        else
          for k = 1, 1 + floor(h(n * 9.7) * 1.99) do
            out[#out + 1] = { "original.reeds", x + (k - 1) * 9 * (h(n * 4.1) - 0.5) * 2, z + (k - 1) * 9, floor(h(n * 7.1 + k) * 360), 0, scale = 0.6 + 0.7 * h(n * 8.3 + k), near = true, y = y }
          end
        end
      end
    end
    s = s + step * (0.6 + 0.8 * h(n * 1.9))
  end
  return out
end

M.SHADER = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
varying LOVE_HIGHP_OR_MEDIUMP vec2 vUv;
varying LOVE_HIGHP_OR_MEDIUMP vec4 vCol;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float lift; // water2: the still rings' mesh lies at height 0: the water's height now
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz + vec3(0.0, lift, 0.0); vUv = VertexTexCoord.xy; vCol = VertexColor;
    vec4 p = viewProj * vec4(vWorld, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
]] .. SG.PRECISION .. [[
uniform vec4 rim; // water2: the still rings: Wes x z (near him the water itself laps), u they are seen from the eye, on
uniform vec2 rimEye;
uniform Image waveTex;
uniform float t;
uniform vec3 amb;
uniform vec3 sunCol;
uniform float foamOn;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    if (foamOn < 0.5) return vec4(vCol.rgb * min(vec3(1.25), amb + sunCol * 0.6), vCol.a);
    float still = 1.0;
    if (rim.w > 0.5) {
        vec2 d = abs(vWorld.xz - rim.xy);
        still = clamp((max(d.x, d.y) - 190.0) / 46.0, 0.0, 1.0) * (1.0 - smoothstep(rim.z * vCol.r * 0.8, rim.z * vCol.r, distance(vWorld.xz, rimEye))); // (r: the share of that way its thing is drawn: no ring without it)
        if (rim.z < 500.0 && vCol.g < 0.5) discard; // LOW draws only some of the small ones
        if (still <= 0.0) discard;
    }
    // u across the band (0 and 1 its edges, thick at vUv.y), alpha = how much foam
    vec2 p = vWorld.xz;
    float g = Texel(waveTex, p / 19.0 + vec2(t * 0.05, -t * 0.03)).a * 0.6 + Texel(waveTex, p / 47.0 - vec2(t * 0.02, t * 0.04)).a * 0.5;
    float across = 1.0 - abs(vUv.x - 0.5) * 2.0;
    float k = vCol.a * still * smoothstep(0.0, 0.7, across);
    float f = smoothstep(0.80 - 0.62 * k, 1.02 - 0.50 * k, g + 0.16 * k) * min(1.0, k * 2.4);
    return vec4(vec3(0.95, 0.985, 1.0) * (amb * 1.05 + sunCol * 0.72), f * 0.92);
}
#endif
]]
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local shader
local function getShader()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and s or false
    if not ok then M.stats.err = tostring(s) end
  end
  return shader or nil
end

-- vertex lists kept from frame to frame (no garbage)
local function list() return { v = {}, n = 0, mesh = nil, cap = 0 } end
local FOAM, SOLID = list(), list()
local function put(B, x, y, z, u, w, r, g, b, a)
  local n = B.n + 1; B.n = n
  local q = B.v[n]; if not q then q = {}; B.v[n] = q end
  q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8], q[9] = x, y, z, u, w, r, g, b, a
end
local function flush(B)
  local n = B.n
  if n == 0 then return end
  if not B.mesh or B.cap < n then
    if B.mesh then pcall(B.mesh.release, B.mesh) end
    B.cap = max(1024, floor(n * 1.4))
    B.mesh = love.graphics.newMesh(FMT, B.cap, "triangles", "stream")
  end
  B.mesh:setVertices(B.v, 1, n)
  B.mesh:setDrawRange(1, n)
  love.graphics.draw(B.mesh)
end

-- a ring of foam: an ellipse band, feather in and out
local RC, RS1 = {}, {}
for i = 0, 20 do RC[i], RS1[i] = cos(i / 20 * 2 * pi), sin(i / 20 * 2 * pi) end
function M.ring(x, y, z, rx, rz, yaw, wdt, a, t)
  local c, s = cos(yaw or 0), sin(yaw or 0)
  local br = 1 + 0.05 * sin(t * 1.1 + x * 0.01)
  local ix, iz, ox, oz = rx * br - wdt * 0.35, rz * br - wdt * 0.35, rx * br + wdt * 0.65, rz * br + wdt * 0.65
  local px0, pz0, qx0, qz0
  for i = 0, 20, M.N do -- (LOW: every other point)
    local ca, sa = RC[i], RS1[i]
    local px, pz, qx, qz = ca * ix, sa * iz, ca * ox, sa * oz
    px, pz = x + px * c + pz * s, z - px * s + pz * c
    qx, qz = x + qx * c + qz * s, z - qx * s + qz * c
    if i > 0 then
      put(FOAM, px0, y, pz0, 0, 0, 1, 1, 1, a); put(FOAM, px, y, pz, 0, 0, 1, 1, 1, a); put(FOAM, qx0, y, qz0, 1, 0, 1, 1, 1, a)
      put(FOAM, qx0, y, qz0, 1, 0, 1, 1, 1, a); put(FOAM, px, y, pz, 0, 0, 1, 1, 1, a); put(FOAM, qx, y, qz, 1, 0, 1, 1, 1, a)
    end
    px0, pz0, qx0, qz0 = px, pz, qx, qz
  end
end

-- ---- the wake --------------------------------------------------------------------------------------------------------------
-- the ridden POKeMON's size on the water (u): half its width, half its length, from its model as it is drawn (hm/Ride2's measured body x its
-- scale) - never a list of species. Without a measured body: Wes's old mount
function M.sizeOf(ride)
  local o = ride and ride.o
  local S1 = o and o.S
  local k = o and tonumber(o.scale) or 1
  local w, l = S1 and tonumber(S1.half), S1 and tonumber(S1.len)
  -- (S.half is the back under Wes: narrow on a whale. The body itself: 3 / 4 of the model's whole width, fins and all)
  if o and tonumber(o.wid) then w = max(w or 0, o.wid * 0.5 * 0.75) end
  if o and tonumber(o.len) then l = max(l or 0, o.len) end
  if not (w and l) or w <= 0 or l <= 0 then return 6, 9 end
  w, l = w * k, l * k * 0.5
  return max(2, min(60, w)), max(2.5, min(90, l))
end
-- water2: the wake and every ring live in water/WakeMap1 (the water itself moves; the foam stripes that lay on it are gone)
local WM = require("src.colosseum.plus.water.WakeMap1")
-- one ring that runs out over the water from (x, z): from s0 to s1 u in `life` s
function M.ripple(x, z, s0, s1, life, a, now) return WM.ring(x, z, s0, s1, life, a, now, 0.12) end
-- a splash the size of the body: mounting, landing, going under, coming up
function M.splash(x, z, w, now)
  now = now or love.timer.getTime()
  local m = WM.mass(w, w * 1.4)
  for i = 0, 2 do WM.ring(x, z, w * (0.4 + 0.25 * i), w * (1.9 + 1.0 * i) + 6 * m, 1.0 + 0.45 * i + 0.3 * m, 0.95 - 0.18 * i, now + i * 0.13, i == 0 and 0.6 or 0.22) end
  M.drops = { x = x, z = z, w = w, t = now }
end
local seat = { on = false }
-- the ridden POKeMON (called by WakeMap1 before the scene is drawn)
function M.wake(f, now)
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  local p = f.player
  if not (HS and HS.surfing and HS.surfing(f) and p) then
    if seat.on then seat.on = false; if seat.f == f and seat.x then M.splash(seat.x, seat.z, seat.w or 6, now) end end
    return
  end
  local ride = HS.state and HS.state.ride2
  local w, l = M.sizeOf(ride)
  M.stats.w, M.stats.l = w, l
  local hop = ride and tonumber(ride.hop) or 1 -- (0 .. 1: still in the air on its way on)
  if hop < 1 then return end
  if not seat.on or seat.f ~= f then seat.on, seat.f = true, f; M.splash(p.x, p.z, w, now) end
  seat.x, seat.z, seat.w = p.x, p.z, w
  local b = WM.body("wes", p.x, p.z, w, l, p.facing, now)
  M.stats.trail = b and #b.trail or 0
end
-- water2: everybody else who moves water, near Wes only (the picture is 520 u wide): swimming wild POKeMON, the one that follows, other
-- players over water, and what stands or floats there
local NEAR = 236
local wetFn
local S
local BMV, BVP = {}, {}
local BOPT = { flipY = -1, texMatrix = true, noSort = true }
local DRAWOPT = { flipY = -1, texMatrix = true } -- (read only)
function M.others(f, now, px, pz)
  local function near(x, z) return x and math.abs(x - px) < NEAR and math.abs(z - pz) < NEAR end
  local W = package.loaded["src.colosseum.plus.wild.WildField"]
  for _, r in ipairs(W and W.state and W.state.f == f and W.state.mons or {}) do
    if r.plan == "swim" and r.water and not r.battling and near(r.x, r.z) then
      local h = r.h or 11
      if (r.leap or 0) == 0 then -- (in the air: its rings only)
        if r._lept then r._lept = nil; M.splash(r.x, r.z, h * 0.42, now) end
        WM.body(r, r.x, r.z, h * 0.36, h * 0.5, r.facing, now)
      elseif not r._lept then r._lept = true; M.splash(r.x, r.z, h * 0.42, now) end
    end
  end
  local Fo = package.loaded["src.colosseum.follow.Follow"]
  local st = Fo and Fo.state
  local fo = st and st.f == f and st.fo
  if fo and fo.visible and fo.mode == "surf" and fo.body and near(fo.x, fo.z) then
    local h = max(6, min(34, ((fo.body.rig and fo.body.rig.height) or 8) * (fo.body.scale or 1)))
    WM.body("follow", fo.x, fo.z, h * 0.34, h * 0.48, fo.facing or (fo.body.actor and fo.body.actor.facing) or 0, now)
  end
  if S and S.f == f then
    local CP = package.loaded["src.colosseum.online.ColoPresence"]
    if CP and CP.ghosts then
      S.wet = S.wet or wetFn(f)
      for pid, q in pairs(CP.ghosts(f) or {}) do
        local a = type(q) == "table" and (q.x and q or q.actor)
        if a and near(a.x, a.z) and S.wet(a.x, a.z) then WM.body("net" .. tostring(pid), a.x, a.z, 6.5, 9, a.facing or 0, now) end
      end
    end
    -- waterspeed: what laps near Wes is looked up only every 24 u he goes, and stands still in the picture (WakeMap1.still)
    local l = S.laps
    if not l or math.abs(px - l.px) > 24 or math.abs(pz - l.pz) > 24 then
      l = { px = px, pz = pz }; S.laps = l
      local far = NEAR + 24
      local function add(x, z, rx, rz, yaw, a, fo) if math.abs(x - px) < far and math.abs(z - pz) < far then l[#l + 1] = { x, z, rx, rz, yaw, a, fo } end end
      for _, e in ipairs(S.items) do if e.d.foam then local k = e.d.scale or 1; add(e.x, e.z, e.d.foam[1] * k * 0.86, e.d.foam[2] * k * 0.86, math.rad(e.f0 or 0), 0.42, 0.42) end end
      for _, q in ipairs(S.R and S.R.foam or {}) do local x, z = S.W(q[1], q[2]); add(x, z, q[3] * 0.9, q[4] * 0.9, 0, 0.45, 0.5) end
    end
    for i = 1, #l do local q = l[i]; if near(q[1], q[2]) then WM.still(q[1], q[2], q[3], q[4], q[5], q[6], q[7]) end end
  end
end
require("src.colosseum.plus.water.ReflectMap1").more.adrift = function(f)
  if not (S and S.f == f) then return nil end
  return S.acts -- (those near the eye: M.nearList)
end
WM.sources.others = function(f, now, px, pz) if not (M.OFF or SG.OFF) then M.others(f, now, px, pz) end end
WM.sources.wes = function(f, now) if not (M.OFF or SG.OFF) then M.wake(f, now) end end
local function drawRings(y, now)
  local d = M.drops
  if d then
    local u = (now - d.t) / 0.8
    if u >= 1 then M.drops = nil
    elseif u > 0 then
      local K = require("src.colosseum.plus.fx.FieldFx")
      if K.on() then local n = max(8, min(22, floor(d.w * 1.6)))
        for i = 1, n do local an = i / n * 2 * pi; local r = d.w * (0.7 + 0.9 * u); local h = 3 + d.w * 0.7 * (0.7 + 0.3 * (i % 3)); K.sprite("water", d.x + cos(an) * r, y + 4 * h * u * (1 - u), d.z + sin(an) * r, 0.5 + min(1.6, d.w * 0.07), u, 0.92, 0.98, 1, 0.95, i + 300, cos(an) * d.w * 1.2, 5 * h * (1 - 2 * u), sin(an) * d.w * 1.2) end end
    end
  end
end

-- ---- solid little things ------------------------------------------------------------------------------------------------------
local function tri(a, b, c, col, k) for _, p in ipairs({ a, b, c }) do put(SOLID, p[1], p[2], p[3], 0, 0, col[1] * k, col[2] * k, col[3] * k, 1) end end
-- a fish in the air: pitch along its flight
function M.fish(x, y, z, yaw, pitch, s)
  local c, sn, cp, sp = cos(yaw), sin(yaw), cos(pitch), sin(pitch)
  local function W(a, b, d) local A, B = a * cp - b * sp, a * sp + b * cp; return { x + (A * sn + d * c) * s, y + B * s, z + (A * c - d * sn) * s } end
  local back, side, belly = { 0.22, 0.42, 0.52 }, { 0.72, 0.80, 0.82 }, { 0.95, 0.93, 0.86 }
  for sd = -1, 1, 2 do
    tri(W(4.4, 0, 0), W(0.6, 1.4, 0), W(0.6, 0, 0.8 * sd), back, 1); tri(W(4.4, 0, 0), W(0.6, 0, 0.8 * sd), W(0.6, -1.3, 0), belly, 1)
    tri(W(0.6, 1.4, 0), W(-3.2, 0.1, 0), W(0.6, 0, 0.8 * sd), side, 1); tri(W(0.6, -1.3, 0), W(0.6, 0, 0.8 * sd), W(-3.2, 0.1, 0), belly, 0.95)
    tri(W(-3.0, 0.1, 0.06 * sd), W(-5.4, 1.7, 0.06 * sd), W(-4.4, 0.1, 0.06 * sd), back, 0.9); tri(W(-3.0, 0.1, 0.06 * sd), W(-4.4, 0.1, 0.06 * sd), W(-5.4, -1.5, 0.06 * sd), back, 0.9)
    tri(W(1.6, 1.2, 0.05 * sd), W(-0.6, 2.6, 0.05 * sd), W(-1.2, 0.9, 0.05 * sd), back, 0.85)
  end
end
-- a fin that cuts the water
function M.finAt(x, y, z, yaw, s, sink)
  local c, sn = cos(yaw), sin(yaw)
  local function W(a, b, d) return { x + (a * sn + d * c) * s, y + (b - sink) * s, z + (a * c - d * sn) * s } end
  for sd = -1, 1, 2 do
    tri(W(4.4, -1, 0), W(-2.6, 8, 0), W(-1.0, -1, 0.9 * sd), { 0.24, 0.30, 0.36 }, sd > 0 and 1 or 0.8); tri(W(-2.6, 8, 0), W(-3.4, 2.6, 0), W(-1.0, -1, 0.9 * sd), { 0.20, 0.26, 0.32 }, 1); tri(W(-3.4, 2.6, 0), W(-4.6, -1, 0), W(-1.0, -1, 0.9 * sd), { 0.20, 0.26, 0.32 }, 0.9)
  end
end

-- ---- the room -------------------------------------------------------------------------------------------------------------------
-- (S = { f, id, R, items, wet }: declared above, M.others reads it)
wetFn = function(f)
  local HS, HO = package.loaded["src.colosseum.plus.hm.HmSurf"], package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (HS and st and HS.waterDefs) then return function() return false end end
  return function(x, z) return HS.inWater(HS.waterDefs(st), x, z) ~= nil end
end
local function enter(f)
  if S and S.one then require("src.colosseum.plus.ocean.GullOne1").free(S.one) end
  local id = f.rec and f.rec.name
  S = { f = f, models = f.models, id = id, rec = f.rec, R = M.ROOMS[id], items = {} }
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local list = {}
  for _, d in ipairs(S.R and S.R.drift or {}) do list[#list + 1] = d end
  if st and st.f == f and st.isSegment and st.seg and st.seg.water then
    local W = st.seg.water
    if S.R and S.R.scatter and st.seg.sea then for _, d in ipairs(M.scatter(st.seg.sea, f.rec.plusRoom)) do list[#list + 1] = d end end
    if not st.seg.sea and not st.seg.seabed then
      local RR = require("src.colosseum.plus.road.RoadRiver")
      for _, p in ipairs(W.pools or {}) do if p.level and not p.def.srcOf then
        for _, d in ipairs(M.pool(p, function(x, z) return RR.waterAt(W, x, z) == "deep" end)) do d.y = p.level + 0.4; list[#list + 1] = d end
      end end
      for _, rv in ipairs(W.rivers or {}) do local okB, l = pcall(M.bank, rv, W, st.seg.roadX, RR); if okB then for _, d in ipairs(l) do list[#list + 1] = d end else M.stats.err = "bank: " .. tostring(l) end end -- water2
      if #list > 0 then S.R = { level = 0, drift = list, birds = {}, fish = false, fin = false } end
    end
  end
  if not S.R then return end
  S.frame = st and st.f == f and st.isSegment and st.frame or nil
  local function W(x, z) if S.frame then return S.frame:toWorld(x, z) end return x, z end
  S.W = W
  S.turn = S.frame and S.frame.facingToWorld and function(a) return S.frame:facingToWorld(a) end or function(a) return a end
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  local content = PB and PB.active and PB.active.watcher and PB.active.watcher.content
  for i, d in ipairs(list) do
    local ok, err = pcall(function()
      local m = require("src.colosseum.plus.assets.Pieces").fieldModel(f, d[1], 1, content)
      if not (m and m.mesh) then return end
      local x, z = W(d[2], d[3])
      local a = require("src.colosseum.field.FieldActor").new(m, nil, x, d.y or S.R.level, z, S.turn(d[4] or 0))
      local k = d.scale or 1
      if k ~= 1 then a.world = function(self) local r = math.rad(self.facing); local cc, sn = cos(r) * k, sin(r) * k; return { cc, 0, sn, self.x, 0, k, 0, self.y, -sn, 0, cc, self.z, 0, 0, 0, 1 } end end
      a.plus = { id = "adrift" .. i }
      S.items[#S.items + 1] = { a = a, d = d, x = x, z = z, f0 = a.facing, i = i }
      if d.solid and f.coll then if f.coll.addCircle and S.frame then f.coll:addCircle(x, z, d.solid) elseif f.coll.setDyn then f.coll:setDyn("adrift_" .. i, { x = x, z = z, r = d.solid }) end end
    end)
    if not ok then M.stats.err = tostring(err) end
  end
  local okB, eB = pcall(require("src.colosseum.plus.ocean.DriftBatch1").enter, S, f, content) -- waterspeed: far off they are one mesh
  if not okB then M.stats.err = "batch: " .. tostring(eB) end
end

local function lowNow() return WM.isLow() end -- waterspeed

-- water2: is a ball r u wide at (x, y, z) in the picture? (nothing behind the camera is drawn, posed or ringed: it cost a tenth of LOW's frame)
local function seen(vp, x, y, z, r)
  local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if w < -r then return false end
  local cx, cy = vp[1] * x + vp[2] * y + vp[3] * z + vp[4], vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local m = w + r * 2.6
  return cx < m and cx > -m and cy < m and cy > -m
end
M.seen = seen
-- the rings of a room, built once: around every thing adrift and every rock of the room's list (heights over the room's water)
local RIM, REYE = { 0, 0, 0, 0 }, { 0, 0 }
local function halfSize(e)
  local q = e.a.m and e.a.m.rec
  return q and q.bmax and q.bmin and 0.5 * (e.d.scale or 1) * max(q.bmax[1] - q.bmin[1], q.bmax[2] - q.bmin[2], q.bmax[3] - q.bmin[3]) or 20
end
function M.stillRings()
  if S.rings ~= nil then return S.rings or nil end
  S.rings, S.rr = false, {} -- waterspeed: S.rr = each ring's { first point, points, x, z, reach, share of the way it is seen, small }
  FOAM.n = 0
  local N0 = M.N; M.N = 1
  for _, e in ipairs(S.items) do
    local from = FOAM.n
    if e.d.foam and not e.d.near then local k = e.d.scale or 1; M.ring(e.x, e.d.y and e.d.y - S.R.level or 0, e.z, e.d.foam[1] * k, e.d.foam[2] * k, math.rad(e.f0 or 0), 7, 0.56, 0)
      local cut = min(1, halfSize(e) * 165 / 1500)
      for i = from + 1, FOAM.n do FOAM.v[i][6], FOAM.v[i][7] = cut, e.d.solid and 1 or 0 end
      S.rr[#S.rr + 1] = { from, FOAM.n - from, e.x, e.z, max(e.d.foam[1], e.d.foam[2]) * k + 6, cut, not e.d.solid }
    end
  end
  for _, q in ipairs(S.R.foam or {}) do local x, z = S.W(q[1], q[2]); local from = FOAM.n; M.ring(x, 0, z, q[3], q[4], 0, 5 + q[3] * 0.18, 0.75, 0); S.rr[#S.rr + 1] = { from, FOAM.n - from, x, z, max(q[3], q[4]) * 1.2 + 8, 1, false } end
  M.N = N0
  local cnt = FOAM.n
  if cnt > 0 then
    local v = {}; for i = 1, cnt do local q = FOAM.v[i]; v[i] = { q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8], q[9] } end
    S.rings = love.graphics.newMesh(FMT, v, "triangles", "static")
    M.stats.still = cnt
  end
  FOAM.n = 0 -- (this one frame goes without its splashes)
  return S.rings or nil
end
-- waterspeed: which rings can show (the way they are seen, not all inside the square round Wes where the water itself laps): looked up every
-- 30 u the eye or Wes goes; only those are in the mesh's index, and with none on the screen nothing is drawn at all
local RI = {}
function M.ringsNear(ex, ez, px, pz, way, low)
  local q = S.rq
  if not q or abs(ex - q.ex) > 30 or abs(ez - q.ez) > 30 or abs(px - q.px) > 20 or abs(pz - q.pz) > 20 or q.way ~= way then
    q = q or {}; S.rq = q
    q.ex, q.ez, q.px, q.pz, q.way = ex, ez, px, pz, way
    local n, was = 0, q.n or 0
    local new = false
    for _, r in ipairs(S.rr) do
      local w = way * r[6] + r[5] + 45
      if (r[3] - ex) ^ 2 + (r[4] - ez) ^ 2 < w * w and not (low and r[7]) and max(abs(r[3] - px), abs(r[4] - pz)) + r[5] + 20 > 190 then
        n = n + 1; if q[n] ~= r then q[n] = r; new = true end
      end
    end
    for i = n + 1, was do q[i] = nil end
    q.n = n
    if n > 0 and (new or n ~= was) then
      local k = 0
      for i = 1, n do local r = q[i]; for v = r[1] + 1, r[1] + r[2] do k = k + 1; RI[k] = v end end
      for i = #RI, k + 1, -1 do RI[i] = nil end
      S.rings:setVertexMap(RI); S.rings:setDrawRange(1, k)
    end
  end
  return q
end
-- waterspeed: the things within reach of the eye, looked up every 40 u it goes (a road has some hundred of them)
function M.nearList(ex, ez, low)
  local l = S.near
  if not l or abs(ex - l.ex) > 40 or abs(ez - l.ez) > 40 or l.low ~= low then
    l = { ex = ex, ez = ez, low = low }; S.near = l
    local acts = {}
    for _, e in ipairs(S.items) do
      local br = e.r; if not br then br = halfSize(e); e.r = br end
      -- its half size: past the way where that is 4 or 5 pixels it is not drawn (posing and drawing it cost as much as a near one)
      e.way = min(e.d.near and (low and 330 or 950) or (low and 520 or 2600), br * 165)
      if (e.x - ex) ^ 2 + (e.z - ez) ^ 2 < (e.way + 60) ^ 2 then l[#l + 1] = e; acts[#acts + 1] = e.a end
    end
    S.acts = acts
  end
  return l
end
local ROWS = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } }
function M.draw3d(f, vp, view)
  if M.OFF or SG.OFF or not (f and vp and f.rec and love and love.graphics) then return end
  if not (S and S.f == f and S.rec == f.rec and S.models == f.models) then enter(f) end -- (waterspeed: the same room entered again has let go of its models: its boats were gone)
  local R = S.R
  local now = love.timer.getTime()
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  local riding = HS and HS.surfing and HS.surfing(f)
  if not R and not riding and not seat.on and not M.drops then return end
  local sh = getShader()
  if not sh then return end
  local g = love.graphics
  local low = lowNow()
  FOAM.n, SOLID.n = 0, 0
  local ex, ey, ez = SG.eyeOf(f)
  ex, ey, ez = ex or 0, ey or 300, ez or 0
  local level = R and R.level or (f.player and f.player.y or 0) + 0.8
  local fy = level + 1.0
  drawRings(R and fy or level + 0.6, now) -- water2: (the wake itself: WakeMap1)
  local shown = 0
  if R then
    local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]
    if OF and OF.state and OF.state.f == f and f.rec.plusRoom and f.rec.plusRoom.ocean and f.rec.plusRoom.ocean.lake then
      level = require("src.colosseum.plus.ocean.OceanLook").lakeY(f.rec.plusRoom.ocean, OF.state.tideLevel); fy = level + 0.7
    end
    M.N = low and 2 or 1
    local DB = require("src.colosseum.plus.ocean.DriftBatch1")
    DB.begin()
    local cx, cz, lod -- (render/gfx/Gfx.lodSkip's rule: LOW and MEDIUM draw no single thing past that way from what the camera looks at)
    do local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]; local st = Gx and Gx.frame; lod = st and st.kind == "field" and st.eff and st.eff.lod or 0; if lod > 0 and f.camTarget then cx, cz = f.camTarget[1], f.camTarget[3] else lod = 0 end end
    for _, e in ipairs(M.nearList(ex, ez, low)) do
      local dx, dz = e.x - ex, e.z - ez
      local rc = e.way
      if dx * dx + dz * dz < rc * rc and (lod == 0 or (e.x - cx) ^ 2 + (e.z - cz) ^ 2 <= lod * lod) and (not low or shown < 3 or e.d.solid) and seen(vp, e.x, level + 10, e.z, 60) then
        local b = e.d[5] or 0.8 -- (0: it stands on the bed)
        local lv = e.d.y or level
        e.a.y = lv + b * (sin(now * 0.9 + e.i * 1.7) * 0.8 + sin(now * 0.53 + e.i) * 0.5)
        e.a.facing = e.f0 + (b > 0 and 3.5 or 0) * sin(now * 0.21 + e.i * 2.1)
        if not (DB.far(e, dx * dx + dz * dz, low) and DB.add(e, e.a.y, e.a.facing)) then pcall(e.a.draw, e.a, vp, view, DRAWOPT) end
        shown = shown + 1
      end
    end
    if S.batch then local okB, eB = pcall(DB.draw, S, vp, view); if not okB then M.stats.err = "batch: " .. tostring(eB) end end
    -- (the foam round what stands and floats: one still mesh of the room, M.stillRings; near Wes the water itself laps: M.others)
    -- WINGULL: one model of the player's own disc, posed once a frame, drawn where each bird is
    if #(R.birds or {}) > 0 and S.bird ~= false then
      if not S.bird then
        local okB, e = pcall(function()
          local W = require("src.colosseum.plus.wild.WildField")
          local mdl = W.modelReady(f, M.WINGULL)
          if not mdl then if f._wildModels and f._wildModels[M.WINGULL] == false then S.bird = false end return end
          local A = require("src.colosseum.field.FieldActor")
          local a = A.new(mdl.m, nil, 0, 0, 0, 0)
          local info = mdl.info
          if info and info.idle and mdl.m.anims and info.idle + 1 <= #mdl.m.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl.m, a.clipIx) or false end
          local rc = mdl.m.rec
          local k = M.WINGULL_H / max(1, rc and rc.bmax and rc.bmin and rc.bmax[2] - rc.bmin[2] or 12)
          a.world = function(self) local r = math.rad(self.facing); local cc, sn = cos(r) * k, sin(r) * k; return { cc, 0, sn, self.x, 0, k, 0, self.y, -sn, 0, cc, self.z, 0, 0, 0, 1 } end
          a.plus = { id = "wingull" }
          S.bird = a
          local GO = require("src.colosseum.plus.ocean.GullOne1") -- waterspeed: its seven materials laid into one: a bird is one draw
          S.one = GO.make(f, mdl.m)
          M.stats.one = S.one and true or GO.err
        end)
        if not okB then M.stats.err = tostring(e); S.bird = false end
      end
      local bird = S.bird
      if bird then
        pcall(bird.update, bird, min(0.05, now - (S.birdT or now))); S.birdT = now
        local nb = 0
        for gi, q in ipairs(R.birds) do
          local x, z = S.W(q[1], q[2])
          if (x - ex) ^ 2 + (z - ez) ^ 2 < (low and 600 or 1500) ^ 2 and seen(vp, x, level + q[4] * 0.7, z, q[3] + 40) then
            for n = 1, low and 1 or q[5] do
              local h = (sin(gi * 12.9898 + n * 78.233) * 43758.5453) % 1
              local dir = n % 2 == 0 and 1 or -1
              local a = h * 2 * pi + now * dir * (0.13 + 0.07 * h)
              local r = q[3] * (0.55 + 0.5 * h) * (1 + 0.12 * sin(now * 0.3 + n))
              bird.x, bird.z = x + cos(a) * r, z + sin(a) * r
              bird.y = level + q[4] * (0.55 + 0.4 * h) + 4 * sin(now * 0.5 + h * 7)
              bird.facing = math.deg(math.atan2(-sin(a) * dir, cos(a) * dir))
              if seen(vp, bird.x, bird.y, bird.z, 8) then
                local one = S.one
                if one then
                  if nb == 0 then pcall(bird.m.mesh.setPose, bird.m.mesh, bird.clip, bird.frame) end
                  local mul = bird._mul4into
                  local w = bird:world()
                  BOPT.view, BOPT.lights = mul(BMV, view, w), DB.birdLight(bird, bird.m.rec and bird.m.rec.lights, 0.42) -- (by night the dark set: they shone white)
                  pcall(one.draw, one, mul(BVP, vp, w), BOPT)
                elseif nb == 0 then pcall(bird.draw, bird, vp, view, DRAWOPT) -- (poses the one model for this frame)
                else -- the same pose at the next place: no posing again
                  pcall(function()
                    local MM = require("src.colosseum.render.ModelMesh")
                    local w = bird:world()
                    BOPT.view, BOPT.lights = MM.mul4(view, w), DB.birdLight(bird, bird.m.rec and bird.m.rec.lights, 0.42)
                    bird.m.mesh:draw(MM.mul4(vp, w), BOPT)
                  end)
                end
                nb = nb + 1
              end
            end
          end
        end
        M.stats.birds = nb
      end
    end
    -- the fish and the fin: a place in the open near the picture's middle, every so often
    S.wet = S.wet or wetFn(f)
    local K = require("src.colosseum.plus.fx.FieldFx")
    local tx, tz = f.camTarget and f.camTarget[1] or ex, f.camTarget and f.camTarget[3] or ez
    if R.fish then
      local slot = floor(now / 5.5)
      if S.fishSlot ~= slot then
        S.fishSlot = slot
        local h = (sin(slot * 12.9898) * 43758.5453) % 1
        local h2 = (h * 91.7) % 1
        local a, r = h * 2 * pi, 55 + 170 * h2
        local x, z = tx + cos(a) * r, tz + sin(a) * r
        S.fish = S.wet(x, z) and S.wet(x + 26, z) and S.wet(x - 26, z) and S.wet(x, z + 26) and S.wet(x, z - 26) and { x = x, z = z, yaw = h2 * 2 * pi, t0 = slot * 5.5 + 1 + h2, h = 11 + 8 * h, s = 0.8 + 0.5 * h2 } or nil
      end
      local q = S.fish
      if q then
        local u = (now - q.t0) / 1.05
        if u > 0 and u < 1 then
          local d = (u - 0.5) * 34
          M.fish(q.x + sin(q.yaw) * d, level + 4 * q.h * u * (1 - u) - 1.5, q.z + cos(q.yaw) * d, q.yaw, math.atan2(4 * q.h * (1 - 2 * u), 34), q.s)
        end
        for e = 0, 1 do -- the splash out and in
          local w = (now - q.t0 - e * 1.02) / 0.75
          if w > 0 and w < 1 then
            local sx, sz = q.x + sin(q.yaw) * (e - 0.5) * 34, q.z + cos(q.yaw) * (e - 0.5) * 34
            M.ring(sx, fy, sz, 2 + 13 * w, 2 + 13 * w, 0, 4, 0.8 * (1 - w), now)
            if K.on() then for k = 1, 7 do local an = k / 7 * 2 * pi + e; K.sprite("water", sx + cos(an) * 6 * w, level + 1 + 14 * w * (1 - w) * (1 + 0.4 * (k % 3)), sz + sin(an) * 6 * w, 0.6 + 0.25 * (k % 3), w, 0.92, 0.98, 1, 0.95, k + slot * 8, cos(an) * 14, 14 * (1 - 2 * w), sin(an) * 14) end end
          end
        end
      end
    end
    if R.fin and not low then
      local slot = floor(now / 23)
      if S.finSlot ~= slot then
        S.finSlot = slot
        local h = (sin(slot * 78.233 + 4) * 43758.5453) % 1
        local a = h * 2 * pi
        S.fin = { x = tx + cos(a) * 420, z = tz + sin(a) * 420, yaw = a + pi / 2 + (h - 0.5), t0 = slot * 23 + 3 }
      end
      local q = S.fin
      local u = (now - q.t0) / 13
      if u > 0 and u < 1 then
        local d = (u - 0.5) * 420
        local yaw = q.yaw + 0.25 * sin(now * 0.7)
        local x, z = q.x + sin(q.yaw) * d, q.z + cos(q.yaw) * d
        if S.wet(x, z) and S.wet(x + sin(q.yaw) * 30, z + cos(q.yaw) * 30) then
          M.finAt(x, level, z, yaw, 1.5, 9 * (max(0, 1 - u * 8) + max(0, u * 8 - 7)))
          for k = 0, 5 do local b = 6 + k * 9; M.ring(x - sin(yaw) * b, fy, z - cos(yaw) * b, 2 + k * 1.6, 2 + k * 1.6, 0, 4, 0.6 * (1 - k / 6), now) end
        end
      end
    end
  end
  M.stats.drift, M.stats.foam, M.stats.solid = shown, FOAM.n, SOLID.n
  local still = R and M.stillRings()
  if still then
    local q = M.ringsNear(ex, ez, WM.OFF and -1e6 or f.player.x, f.player.z, low and 420 or 1500, low)
    local see = false
    for i = 1, q.n do local r = q[i]; if seen(vp, r[3], fy, r[4], r[5]) then see = true; break end end
    if not see then still = nil end
  end
  if FOAM.n + SOLID.n == 0 and not still then return end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local HG = package.loaded["src.colosseum.plus.hm.HmGround"]
  local light = (S.frame and RP and RP.state and RP.state.light) or (HG and HG.state and HG.state.f == f and HG.state.light) or nil
  g.push("all")
  g.setShader(sh)
  for i = 1, 4 do local r, o = ROWS[i], i * 4 - 4; r[1], r[2], r[3], r[4] = vp[o + 1], vp[o + 2], vp[o + 3], vp[o + 4] end
  sh:send("viewProj", "row", ROWS)
  sh:send("flipY", -1)
  SG.sendLight(sh, light, nil, now)
  g.setMeshCullMode("none"); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
  g.setDepthMode("lequal", true); SG.send(sh, "foamOn", 0); flush(SOLID)
  g.setDepthMode("lequal", false); SG.send(sh, "foamOn", 1); flush(FOAM)
  if still then
    SG.send(sh, "lift", fy); RIM[1], RIM[2], RIM[3], RIM[4] = WM.OFF and -1e6 or f.player.x, f.player.z, low and 420 or 1500, 1
    REYE[1], REYE[2] = ex, ez; SG.send(sh, "rim", RIM); SG.send(sh, "rimEye", REYE); g.draw(still)
    RIM[4] = 0; SG.send(sh, "rim", RIM); SG.send(sh, "lift", 0)
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
end

return M
