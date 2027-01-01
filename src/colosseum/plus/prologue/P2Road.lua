-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 17: chapter P2 "THE LONG ROAD" placed on R1 (COLOSSEUM_PLUS.md 3.4 P2, 9 #2).
--
-- A CONTENT PASS over the loaded road room `plus:road_r1` (the TownLink / LegendRoad way: PlusContent.load calls M.apply
-- once the rooms are loaded, one "-- plus17" line; the road's own file is not edited). Everything is in ROAD UNITS
-- (x across, z along R1 from the Stand), at the ground's own height (Terrain.heightL, read once per place below) or on
-- a FLAT the pass adds where the scene needs level ground (the convoy, the relay hut):
--   * THE SABLE DRIFT (z ~2500, west of the road): HALE's truck, NESS's van, TOMAS's water cart, half buried (sand
--     drifts that go once each is dug out), the three drivers, a DRIFT RIDER (sight trainer), SQ04's fuel cans;
--   * THE SABLE FLATS RELAY HUT (ROAD's stop at z 9000): the hut itself (the Stand's building kit), its generator
--     (SQ04), radio mast, water tank, lamps, bench, drums and fence; CORRA VELL by her cart; the OLD WILD TRAIL behind
--     the hut (the first wild-trail encounter); a SAND HIKER;
--   * SABLE RANCH (z 15500): RANCHER BRIGG by the laundry line and his three blown-off FENCE POSTS (SQ05);
--   * three old drivers' CAIRNS beside the road, ~90 u off its centre line (SQ06).
-- M.tick: while P2's warden has closed the road and the lead truck is still buried, the WEATHER system's sandstorm blows
-- over the drift (Weather.force[area], its own seam; only this module's key, cleared as Wes leaves or once dug out).

local M = {}
M.ROOM = "plus:road_r1"
M.DRIFT = { z0 = 1700, z1 = 3400 }   -- the storm's stretch of road (road z)
M.STORM = 0.75
M.stats = { applied = 0, storms = 0 }

local DRIFT_Y, RELAY_Y, RANCH_Y = -6, 14, -60
local NOT_DUG = { flag = "p2.dug", is = false }
local ASKED = { flag = "p2.asked" }
local DIG_HINT = { icon = "hand", verb = "DIG", y = 18 } -- sanddig1: the drifts' object hint (plus/ux/ObjectHints override)

-- the pass's records (road units). Ids carry the p2_ / sq0x_ prefixes (the road's own ids are never reused).
M.FLATS = {
  { id = "p2_drift", x = 20, z = 2520, r = 120, ramp = 170, y = DRIFT_Y, road = false, ground = "sand" }, -- offroad2: the buried convoy stands in SAND (was r1_stand_grass green; road/RoadOffroad1.groundFor)
  { id = "p2_relay", x = 450, z = 9000, r = 110, ramp = 160, y = RELAY_Y, road = false },
}
M.NPCS = {
  -- the drift
  { id = "p2_hale", char = 24, x = -14, y = DRIFT_Y, z = 2506, f = 90, talk = "p2.talk_hale", name = "p2.hale_name", when = ASKED },
  { id = "sq03_ness", char = 25, x = 86, y = DRIFT_Y, z = 2470, f = 270, talk = "sq03.talk_ness", name = "sq03.ness_name", when = ASKED },
  { id = "sq03_tomas", char = 12, x = -52, y = DRIFT_Y, z = 2566, f = 0, talk = "sq03.talk_tomas", name = "sq03.tomas_name", when = ASKED },
  { id = "p2_rider", char = 21, x = 104, y = DRIFT_Y, z = 2600, f = 270, trainer = "p2.rider", sight = 50, name = "p2.rider_name" }, -- plus18: (no talk: the trainer flow speaks; its talk line hid the battle)
  -- the relay hut
  { id = "p2_corra", char = 18, x = 420, y = RELAY_Y, z = 8958, f = 270, talk = "p2.talk_corra", name = "p2.corra_name" },
  { id = "p2_hiker", char = 20, x = 392, y = RELAY_Y, z = 9086, f = 270, trainer = "p2.hiker", sight = 40, name = "p2.hiker_name" }, -- plus18: (no talk: the trainer flow speaks)
  -- the ranch
  { id = "sq05_brigg", char = 11, x = 560, y = RANCH_Y, z = 15250, f = 270, talk = "sq05.talk_brigg", name = "sq05.brigg_name" },
}
M.PROPS = {
  -- THE SABLE DRIFT: the convoy and its drifts
  { id = "p2_truck_hale", piece = "cipher_lab.cipher_truck", x = 0, y = DRIFT_Y, z = 2470, f = 20, scale = 0.9 },
  { id = "p2_van_ness", piece = "cipher_lab.cipher_truck", x = 66, y = DRIFT_Y, z = 2440, f = 340, scale = 0.7 },
  { id = "p2_cart_tomas", piece = "outskirt.crate_wheel", x = -40, y = DRIFT_Y, z = 2596, f = 10, scale = 1.1 },
  { id = "p2_cart_barrel", piece = "pyrite.barrel_lying", x = -26, y = DRIFT_Y, z = 2600, f = 80, scale = 0.9 },
  -- sanddig1: the three drifts are SCULPTED SAND MOUNDS (plus/desert/SandDrift1: terrain-hugging, the road's sand map, a shovel, collision)
  -- piled against each vehicle's side (lean -1 = the crest on the vehicle side); they were a dune-skirt edge piece (a flat "plane")
  { id = "p2_drift_hale", sandDrift = { w = 20, d = 40, h = 12, lean = -1, seed = 3, wind = 200 }, x = 22, y = DRIFT_Y, z = 2474, f = 20, when = NOT_DUG }, -- sanddig1
  { id = "p2_drift_ness", sandDrift = { w = 16, d = 30, h = 8, lean = -1, seed = 9, wind = 200 }, x = 81, y = DRIFT_Y, z = 2442, f = 340, when = { flag = "sq03.van", is = false } }, -- sanddig1
  { id = "p2_drift_tomas", sandDrift = { w = 18, d = 30, h = 9, lean = 1, seed = 14, wind = 200 }, x = -32, y = DRIFT_Y, z = 2622, f = 100, when = { flag = "sq03.cart", is = false } }, -- sanddig1
  { id = "p2_fuel", piece = "outskirt.drums_green_pair", x = -18, y = DRIFT_Y, z = 2448, f = 0, scale = 0.8 },
  { id = "p2_crates_d", piece = "outskirt.crate_weathered_a", x = 40, y = DRIFT_Y, z = 2580, f = 30, scale = 0.6 },
  { id = "p2_drift_rock", piece = "desert.rock_cluster", x = -80, y = DRIFT_Y, z = 2470, f = 0, scale = 0.9 },
  { id = "p2_drift_bones", piece = "original3.bones", x = 120, y = DRIFT_Y, z = 2530, f = 60, scale = 0.8, solid = false },
  { id = "p2_drift_lamp", piece = "lights.barrel_lantern", x = 30, y = DRIFT_Y, z = 2540, f = 0 },
  -- THE RELAY HUT's yard (the hut itself is a building below)
  { id = "p2_generator", piece = "outskirt.generator_slab", x = 456, y = RELAY_Y, z = 9012, f = 270, scale = 0.8 },
  { id = "p2_mast", piece = "under.girder_tower", x = 530, y = RELAY_Y, z = 8946, f = 0, scale = 0.28 },
  { id = "p2_tank", piece = "pyrite.water_tank", x = 506, y = RELAY_Y, z = 9064, f = 0, scale = 0.4 },
  { id = "p2_lamp_r1", piece = "original3.lantern_post", x = 444, y = RELAY_Y, z = 8974, f = 270 },
  { id = "p2_lamp_r2", piece = "original3.lantern_post", x = 444, y = RELAY_Y, z = 9036, f = 270 },
  { id = "p2_bench_r", piece = "original2.stone_bench", x = 470, y = RELAY_Y, z = 9046, f = 270 },
  { id = "p2_drums_r", piece = "outskirt.drums_green_trio", x = 486, y = RELAY_Y, z = 9046, f = 270, scale = 0.9 },
  { id = "p2_fence_r1", piece = "outskirt.fence_run_b", x = 550, y = RELAY_Y, z = 8990, f = 0, scale = 0.7 },
  { id = "p2_fence_r2", piece = "outskirt.fence_run_b", x = 520, y = RELAY_Y, z = 8900, f = 90, scale = 0.7 },
  { id = "p2_cart_corra", piece = "outskirt.crate_wheel", x = 470, y = RELAY_Y, z = 9088, f = 0, scale = 1.0 }, -- smallbugs: (was 440, 8934: right in front of the camera by CORRA)
  { id = "p2_parcels", piece = "outskirt.crate_weathered_b", x = 450, y = RELAY_Y, z = 9080, f = 20, scale = 0.6 },
  -- fix-plus 1 (the prologue audit, ground probe on R1): the cactus off the relay flat stood 20 u in the air (y -6 = its ground);
  -- the two cairns sat 3-4 u in the ground (y = the ground there)
  { id = "p2_cactus_r", piece = "original3.cactus_saguaro", x = 572, y = -6, z = 8890, f = 0, scale = 0.9 },
  { id = "p2_grass_r", piece = "original3.dry_grass", x = 560, y = RELAY_Y, z = 9050, f = 0, solid = false },
  { id = "p2_shrub_r", piece = "original.desert_shrub", x = 576, y = RELAY_Y, z = 9030, f = 0, solid = false },
  -- SABLE RANCH: the three blown-off fence posts
  { id = "sq05_post1", piece = "original.road_gate_post", x = 430, y = RANCH_Y, z = 15760, f = 70, scale = 0.6, when = { flag = "sq05.post1", is = false } },
  { id = "sq05_post2", piece = "original.road_gate_post", x = 360, y = RANCH_Y, z = 15330, f = 20, scale = 0.6, when = { flag = "sq05.post2", is = false } },
  { id = "sq05_post3", piece = "original.road_gate_post", x = 330, y = RANCH_Y, z = 15640, f = 120, scale = 0.6, when = { flag = "sq05.post3", is = false } },
  -- the old drivers' cairns (SQ06)
  { id = "sq06_cairn1", piece = "desert.rock_stack", x = 752, y = 4, z = 5200, f = 0, scale = 0.55 },
  { id = "sq06_cairn2", piece = "desert.rock_stack", x = 851, y = -25, z = 7000, f = 40, scale = 0.55 },
  { id = "sq06_cairn3", piece = "desert.rock_stack", x = -888, y = 79, z = 11400, f = 80, scale = 0.6 },
}
M.BUILDINGS = {
  { id = "p2_relay_hut", style = "outskirt", kit = "shell_hut", x = 506, y = RELAY_Y, z = 9000, f = 270, door = false },
}
M.TRIGGERS = {
  { id = "p2_drift_t", x = 20, y = DRIFT_Y, z = 2520, w = 90, d = 90, script = "p2.drift", when = ASKED },
  -- sanddig1: each dig box covers its drift (A facing it within reach; never on bump), the hand icon + "DIG" under the A
  { id = "p2_dig_lead", x = 22, y = DRIFT_Y, z = 2474, w = 12, d = 20, script = "p2.dig_lead", walkIn = false, uxHint = DIG_HINT, when = { all = { ASKED, NOT_DUG } } }, -- sanddig1
  { id = "sq03_dig_van", x = 81, y = DRIFT_Y, z = 2442, w = 9, d = 15, script = "sq03.dig_van", walkIn = false, uxHint = DIG_HINT, when = { all = { ASKED, { flag = "sq03.van", is = false } } } }, -- sanddig1
  { id = "sq03_dig_cart", x = -32, y = DRIFT_Y, z = 2622, w = 15, d = 10, script = "sq03.dig_cart", walkIn = false, uxHint = DIG_HINT, when = { all = { ASKED, { flag = "sq03.cart", is = false } } } }, -- sanddig1
  { id = "sq04_can", x = -18, y = DRIFT_Y, z = 2460, w = 8, d = 8, script = "sq04.can", when = { all = { { flag = "sq04.asked" }, { flag = "sq04.can", is = false } } } },
  { id = "p2_relay_t", x = 404, y = RELAY_Y, z = 9000, w = 30, d = 60, script = "p2.relay", when = { flag = "p2.relay", is = false } },
  { id = "sq04_gen", x = 442, y = RELAY_Y, z = 9012, w = 7, d = 8, script = "sq04.generator" },
  { id = "p2_trail_t", x = 562, y = RELAY_Y, z = 9040, w = 14, d = 16, script = "p2.trail", when = { all = { { flag = "p2.met_corra" }, { flag = "p2.trail", is = false } } } },
  { id = "sq05_post1_t", x = 430, y = RANCH_Y, z = 15750, w = 9, d = 9, script = "sq05.post1", when = { all = { { flag = "sq05.asked" }, { flag = "sq05.post1", is = false } } } },
  { id = "sq05_post2_t", x = 370, y = RANCH_Y, z = 15330, w = 9, d = 9, script = "sq05.post2", when = { all = { { flag = "sq05.asked" }, { flag = "sq05.post2", is = false } } } },
  { id = "sq05_post3_t", x = 340, y = RANCH_Y, z = 15640, w = 9, d = 9, script = "sq05.post3", when = { all = { { flag = "sq05.asked" }, { flag = "sq05.post3", is = false } } } },
  { id = "sq06_cairn1_t", x = 766, y = 1, z = 5200, w = 9, d = 9, script = "sq06.cairn1" },
  { id = "sq06_cairn2_t", x = 837, y = -29, z = 7000, w = 9, d = 9, script = "sq06.cairn2" },
  { id = "sq06_cairn3_t", x = -874, y = 79, z = 11400, w = 9, d = 9, script = "sq06.cairn3" },
}

local function has(list, id) for _, e in ipairs(list or {}) do if e.id == id then return true end end end
local function add(list, recs)
  local n = 0
  for _, e in ipairs(recs) do if not has(list, e.id) then local c = {}; for k, v in pairs(e) do c[k] = v end; list[#list + 1] = c; n = n + 1 end end
  return n
end

-- PlusContent.load: onto the loaded R1 record (idempotent: ids already there are skipped)
function M.apply(c)
  local road = c and c.rooms and c.rooms[M.ROOM]
  if not (road and type(road.segment) == "table") then return false, "no " .. M.ROOM end
  road.npcs = road.npcs or {}; road.props = road.props or {}; road.triggers = road.triggers or {}; road.buildings = road.buildings or {}
  road.segment.flats = road.segment.flats or {}
  local n = add(road.segment.flats, M.FLATS) + add(road.npcs, M.NPCS) + add(road.props, M.PROPS) + add(road.buildings, M.BUILDINGS) + add(road.triggers, M.TRIGGERS)
  if n > 0 then M.stats.applied = M.stats.applied + 1 end
  pcall(function() require("src.colosseum.plus.desert.SandDrift1").install() end) -- sanddig1: the drifts' model builder in before the first room inject
  return true, n
end

-- the drift's sandstorm while the road is closed (Weather's force seam, this module's key only)
function M.tick(session, f)
  local W = package.loaded["src.colosseum.plus.weather.Weather"]
  if not W then return end
  local want = false
  local area
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if f and f.rec and f.rec.name == M.ROOM and st and st.f == f and st.frame and f.player and session and session.store then
    local s = session.store
    if s:flag("p2.asked") and not s:flag("p2.dug") then
      local okL, lx, lz = pcall(st.frame.toLocal, st.frame, f.player.x, f.player.z)
      if okL and lz and lz >= M.DRIFT.z0 and lz <= M.DRIFT.z1 then want = true end
    end
    local okA, Sched = pcall(require, "src.colosseum.plus.weather.WeatherSchedule")
    area = okA and Sched.areaOfRoom and Sched.areaOfRoom(f.rec) or nil
  end
  if want and area then
    W.force = W.force or {}
    if M.forced ~= area then M.stats.storms = M.stats.storms + 1 end
    W.force[area] = M.STORM
    M.forced = area
  elseif M.forced then
    if W.force and W.force[M.forced] == M.STORM then W.force[M.forced] = nil end
    M.forced = nil
  end
end

return M
