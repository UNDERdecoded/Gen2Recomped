-- COLOSSEUM+ NORTHERN ICE REGION, round 1 (user request 2026-12-17: "Above AGATE on the map create a NEW AREA, which you're
-- told about AFTER BEATING THE GAME in a MAIN QUEST, that is an ICE BIOME to the NORTH of Agate"). COLOSSEUM_PLUS.md 15.23.
-- ORIGINAL data only: the terrain is generated from these numbers at run time (road/Terrain), Agate is the disc room named by
-- reference, the bike / music / battle stage / people / pieces are the player's own disc data by reference; the ice, snow,
-- glaciers, frozen falls and the sky's aurora are ORIGINAL geometry / shaders made at run time (plus/ice/IceRegion).
--
-- "R15 THE FROSTLINE ROAD" leaves Agate Village northward (the road's z runs north; x across, + = the rider's left riding
-- north). It climbs out of Agate's pine forest (a `forest` region, its green fading out over the snowline ~5,000 u) into
-- THE NORTHREACH: snowfields between icy crags, two FROZEN LAKES (ice to walk and slide on), the RIMEFALL and the
-- HANGING FALLS (frozen waterfalls on ice cliffs), the white glacier tongue with the RIMEGLASS CAVERN's mouth, and the
-- outpost RIMEHOLD (POKeMON rest house, supply store, the warden's lodge). The road ends at the great glacier (no far
-- place: `b` names Agate only for RoadNet's validation - plus/ice/IceRegion keeps the far gate shut, the glacier wall holds Wes).
-- Not a DRIVE segment between two world-map places: it is entered from AGATE's map edge (the
-- FROSTLINE ROAD choice once HILDE has opened it, plus/ice/IceRegion) and by FLY / FAST TRAVEL to the NORTHREACH marker
-- (`townMap`, plus/town/TownMap) once visited.
local GATE_SNOW = 5600   -- u: the snowline (the forest region's end)
local room = {
  kind = "room",
  id = "plus:ice_road",
  base = "M3_out",
  title = "THE NORTHREACH",
  road = "R15",
  outdoors = true,
  entries = {
    { 0, 0, 1150, 0 },          -- 1 from Agate Village (the a end: riding north)
    { 0, 0, 16200, 180 },       -- 2 (unused: no b end - kept so no door ever asks for the far end)
    { 1110, 0, 12240, 90 },     -- 3 FLY / FAST TRAVEL: RIMEHOLD, on the road side looking in
    { -500, 0, 16380, 90 },     -- 4 back out of the RIMEGLASS CAVERN (the glacier mouth); polish6: 200 u out of the mouth (was -640: the
                                --   arrival camera, 95 u behind Wes, sat inside the glacier's face - a black screen)
    { 1352, 0, 12090, 90 },     -- 5 back from the rest house
    { 1352, 0, 12240, 90 },     -- 6 back from the supply store
    { 1352, 0, 12390, 90 },     -- 7 back from the warden's lodge
    { -1240, 0, 9020, 90 },     -- 8 FLY: GLASSWATER (the big frozen lake's east shore)
  },
  -- the world map (plus/town/TownMap): a marker of its own north of Agate's once visited; the pick lands at RIMEHOLD
  townMap = { near = "M3_out", dx = -6, dy = -30, entry = 3, blurb = "mapmarks.northreach", icon = "snow", at = { 98, 40 } }, -- mapmarks1: north of Agate on the world map, the disc's marker
  segment = {
    id = "R15",
    title = "R15 THE FROSTLINE ROAD",
    seed = 151,
    grade = 120,
    dir = 180,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 8 },  -- 8,192 x 18,432 u, 36 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 3200, -260 }, { 5200, 180 }, { 7000, 120 }, { 9000, -220 }, { 11000, 60 },
      { 12240, 120 }, { 13800, -80 }, { 15400, 140 }, { 16600, 0 }, { 18432, 0 } },
    a = { place = "M3_out", entry = 1, title = "AGATE VILLAGE", impostor = { style = "village" } },
    -- the far end: the road ends at the great glacier. RoadNet.validate needs a disc place at both ends, so `b` names Agate
    -- again (a loop no DRIVE pick ever takes: plus/ice/IceRegion keeps RoadNet.between off this road, the far gate shut
    -- and its impostor / vista out - the glacier wall stands there)
    b = { place = "M3_out", entry = 1, title = "THE GREAT GLACIER", impostor = { pieces = false } },
    stage = "D2_cloud_1_bf",
    bike = true,
    -- snow country: high relief, icy crags (the outcrops = rock), the sand / hardpan kinds tinted to SNOW and packed snow,
    -- the rock blue-grey; the road a pale packed-snow gravel
    terrain = { relief = 1.75, dunes = 0.3, outcrop = 0.6, outcropH = 230, hardpan = 0.93,
      tint = { [1] = { 236, 240, 248 }, [2] = { 214, 222, 234 }, [4] = { 132, 142, 158 }, [7] = { 204, 212, 224 }, [8] = { 196, 214, 206 } },
      road = { 198, 200, 206 },
      texk = { [1] = 5, [2] = 5, [7] = 5, [8] = 5 } }, -- polish5: the snow kinds wear SNOW (road/TerrainTex kind 5), not the desert's cracked crust
    regions = {
      -- Agate's pine forest the road climbs out of (its palette greens the snow kinds; the forest decor kit)
      { id = "ice_forest", kind = "forest", z0 = 0, z1 = GATE_SNOW - 1400, blend = 1400,
        biomes = { sand = { table = "ice.forest", night = "ice.forest_night", rate = 0.05 }, hardpan = { table = "ice.forest", night = "ice.forest_night", rate = 0.05 },
          rock = { table = "ice.crags", rate = 0.05 }, green = { table = "ice.forest", night = "ice.forest_night", rate = 0.05 },
          forest = { table = "ice.forest", night = "ice.forest_night", rate = 0.05 } } },
    },
    decor = { style = "snow", every = 560, flavour = "snow",
      scatter = { "original3.basalt_rock", "original3.basalt_rock", "desert.stone_c", "original3.fallen_log", "original3.orre_pine", "agate.spire_tree_a",
        "original3.orre_pine", "desert.rock_flat_b" },
      place = {} },
    biomes = {
      sand = { table = "ice.snowfield", night = "ice.snow_night", rate = 0.06 },
      hardpan = { table = "ice.snowfield", night = "ice.snow_night", rate = 0.06 },
      rock = { table = "ice.crags", rate = 0.07 },
      green = { table = "ice.snowfield", night = "ice.snow_night", rate = 0.06 },
    },
    stops = {
      { id = "rimehold", title = "RIMEHOLD", kind = "outpost", x = 1300, z = 12240, r = 460, fly = 3 },
      { id = "glasswater", title = "GLASSWATER (FROZEN LAKE)", kind = "overlook", x = -1600, z = 9020, r = 420, fly = 8 },
      { id = "rimefall", title = "THE RIMEFALL", kind = "overlook", x = -2050, z = 11150, r = 300 },
      { id = "rimeglass", title = "RIMEGLASS CAVERN", kind = "cave", x = -700, z = 16380, r = 220 },
      { id = "snowline", title = "THE SNOWLINE", kind = "overlook", x = 0, z = GATE_SNOW, r = 260 },
    },
    -- level ground (road/Terrain `flats`): the outpost's plaza, the frozen lakes' beds (plus/ice/IceRegion lays the ice
    -- 1 u over them), the cavern's apron, the truck's lay-by
    flats = {
      { id = "rimehold", x = 1330, z = 12240, r = 300, ramp = 420, y = 0, road = false },
      { id = "glasswater", x = -1600, z = 9020, r = 470, ramp = 380, y = -18, road = false },
      { id = "little_tarn", x = -1300, z = 13900, r = 300, ramp = 320, y = 150, road = false },
      { id = "rimefall_pool", x = -2050, z = 11150, r = 150, ramp = 200, y = 226, road = false },
      { id = "hanging_pool", x = 2130, z = 15150, r = 120, ramp = 200, y = 124, road = false },
      { id = "rimeglass_apron", x = -700, z = 16380, r = 170, ramp = 260, y = 0, road = false },
      { id = "laybay", x = 330, z = 6900, r = 110, ramp = 220, y = -45, road = false },
    },
  },
  -- the NORTHREACH's own look (plus/ice/IceRegion; road units): frozen lakes, ice cliffs + frozen falls, the glacier tongue,
  -- the great glacier wall at the road's end, ice crystals, snow drifts, snow-capped rocks; the snowline (z) where the snow
  -- (falling + on screen) starts
  ice = {
    snowline = GATE_SNOW,
    lakes = {
      { id = "glasswater", x = -1600, z = 9020, r = 440, y = -18, lobes = 0.16, seed = 3, wild = "ice.lake", rate = 0.07 },
      { id = "little_tarn", x = -1300, z = 13900, r = 270, y = 150, lobes = 0.2, seed = 5, wild = "ice.lake", rate = 0.07 },
      { id = "rimefall_pool", x = -2050, z = 11150, r = 120, y = 226, lobes = 0.1, seed = 7 },
      { id = "hanging_pool", x = 2130, z = 15150, r = 100, y = 124, lobes = 0.1, seed = 9 },
    },
    -- ice cliffs: { id, x, z (the face's centre), f (the face's front, deg road units: 90 = toward +x), w (u along), h }
    cliffs = {
      { id = "rimefall_cliff", x = -2220, z = 11150, f = 90, w = 520, h = 190, seed = 11 },
      { id = "hanging_cliff", x = 2290, z = 15150, f = 270, w = 440, h = 170, seed = 13 },
      { id = "west_wall", x = -3500, z = 13000, f = 90, w = 2600, h = 260, seed = 15 },
      { id = "east_wall", x = 3500, z = 10500, f = 270, w = 3000, h = 240, seed = 17 },
    },
    -- frozen waterfalls on those faces: { id, x, z (the lip's centre), f (the way it fell), w, h }
    falls = {
      { id = "rimefall", x = -2180, z = 11150, f = 90, w = 90, h = 186, title = "THE RIMEFALL" },
      { id = "hanging_falls", x = 2250, z = 15150, f = 270, w = 64, h = 166, title = "THE HANGING FALLS" },
    },
    -- the glacier tongue (a ridge along pts, w wide, h tall) and the great glacier at the road's end (across the road)
    glaciers = {
      { id = "tongue", pts = { { -3900, 16900 }, { -2600, 16700 }, { -1500, 16500 }, { -780, 16380 } }, w = 560, h = 170, mouth = { x = -700, z = 16380, f = 90, w = 46, h = 40 } },
      { id = "great", pts = { { -4100, 17950 }, { -2000, 17720 }, { 0, 17680 }, { 2000, 17720 }, { 4100, 17950 } }, w = 700, h = 250, wall = true },
    },
    crystals = { n = 70, seed = 21, z0 = 6500, z1 = 17000, keep = 260 },
    drifts = { n = 90, seed = 23, z0 = 6000, z1 = 17200, keep = 200 },
    rocks = { n = 60, seed = 25, z0 = 5800, z1 = 17000, keep = 240 },
    -- the snow (falling flakes from the snowline on; the BLIZZARD schedule: plus/ice/IceRegion.STORM)
    snow = { rate = 1.0 },
  },
  npcs = {
    -- the snowbound supply truck's driver (main quest step 3): his rig stuck behind a drift on the lay-by
    { id = "ice_brann", char = 28, x = 300, y = 0, z = 6960, f = 270, talk = "ice.talk_brann", name = "ice.brann_name", when = { flag = "ice.asked" } },
    -- trainers along the snow road (+ trainers, sight lines)
    { id = "ice_tr_skier", char = 5, x = -260, y = 0, z = 8200, f = 90, trainer = "ice.skier_rolf", sight = 70, name = "ice.skier_rolf_name" },
    { id = "ice_tr_climber", char = 18, x = 280, y = 0, z = 10400, f = 270, trainer = "ice.climber_maud", sight = 70, name = "ice.climber_maud_name" },
    { id = "ice_tr_ranger", char = 19, x = -1260, y = 0, z = 9200, f = 270, trainer = "ice.ranger_tove", sight = 60, name = "ice.ranger_tove_name" },
    { id = "ice_tr_skier2", char = 6, x = 240, y = 0, z = 14600, f = 270, trainer = "ice.skier_ilse", sight = 70, name = "ice.skier_ilse_name" },
    -- RIMEHOLD (the outpost; ROAD's outpost convention: the plaza at y 0, the door row's fronts to the arrival camera)
    { id = "ice_eska", char = 13, x = 1250, y = 0, z = 12330, f = 270, talk = "ice.talk_eska", name = "ice.eska_name" },
    { id = "ice_folk1", char = 52, x = 1180, y = 0, z = 12120, f = 270, talk = "ice.line_folk1", name = "ice.folk1_name",
      routine = { kind = "look", faces = { 270, 320, 220 }, every = 4 } },
    { id = "ice_folk2", char = 49, x = 1260, y = 0, z = 12180, f = 0, talk = "ice.line_folk2", name = "ice.folk2_name",
      routine = { kind = "walk", pts = { { 1260, 12180 }, { 1260, 12300 }, { 1200, 12300 }, { 1200, 12180 } }, pause = { 2, 4 } } },
    { id = "ice_folk3", char = 18, x = 1380, y = 0, z = 12470, f = 270, talk = "ice.line_folk3", name = "ice.folk3_name" },
    { id = "ice_folk4", char = 25, x = 1160, y = 0, z = 12420, f = 270, talk = "ice.line_folk4", name = "ice.folk4_name",
      routine = { kind = "look", faces = { 270, 240, 300 }, every = 5 } },
    { id = "ice_worker", char = 43, x = 1440, y = 0, z = 12000, f = 270, routine = { kind = "work", clips = { { 0, 2.5 }, { 5, 2.5 } } } },
    -- by the frozen lake: an ice fisher
    { id = "ice_fisher", char = 11, x = -1150, y = 0, z = 8880, f = 270, talk = "ice.line_fisher", name = "ice.fisher_name" },
  },
  -- the snowbound truck's drift: a TYPE PUZZLE (FIRE melts it; plus/puzzle/TypePuzzle `snow_pile`) - stood on the land by
  -- legends/LegendField.roadPieces (`_legendMark`)
  obstacles = {
    { id = "ice_drift", kind = "type", thing = "snow_pile", x = 250, y = 0, z = 6900, f = 270, w = 34, d = 30, h = 20,
      flag = "ice.drift_melted", look = "ice.tp_drift", when = { flag = "ice.asked" }, _legendMark = "ice" },
  },
  doors = {
    { id = "to_rimeglass", x = -700, y = 0, z = 16380, r = 18, h = 4000, to = { room = "plus:ice_cave1", entry = 1 } },
  },
  props = {
    { id = "ice_truck", piece = "cipher_lab.cipher_truck", x = 360, y = 0, z = 6880, f = 180 },
    { id = "ice_truck_crates", piece = "outskirt.crate_weathered_b", x = 330, y = 0, z = 6820, f = 30 },
    { id = "ice_sign_snowline", piece = "original3.village_sign", x = 200, y = 0, z = GATE_SNOW, f = 270 },
    { id = "ice_sign_rimeglass", piece = "original3.signpost_old", x = -560, y = 0, z = 16300, f = 90 },
    { id = "ice_lantern_cave", piece = "original3.lantern_post", x = -610, y = 0, z = 16460, f = 90 },
    { id = "ice_fisher_hut", piece = "original.camp_tent", x = -1080, y = 0, z = 8820, f = 270 },
    { id = "ice_fisher_fire", piece = "original.campfire", x = -1120, y = 0, z = 8960, f = 0 },
  },
  zones = {
    { id = "glasswater_ice", x = -1600, y = -18, z = 9020, w = 760, d = 760, h = 4000, table = "ice.lake", rate = 0.06 },
    { id = "little_tarn_ice", x = -1300, y = 150, z = 13900, w = 460, d = 460, h = 4000, table = "ice.lake", rate = 0.06 },
  },
  finds = {
    { id = "ice_f1", x = 420, z = 6780, item = 15 + 1, n = 3 },                 -- ICE HEAL x3 by the truck
    { id = "ice_f2", x = -1720, z = 9300, item = 212, n = 1, hidden = true },   -- NEVERMELTICE on the frozen lake
    { id = "ice_f3", x = -2020, z = 11080, item = 302, n = 1 },                 -- TM14 BLIZZARD at the Rimefall's foot
    { id = "ice_f4", x = 2100, z = 15080, item = 97, n = 1, hidden = true },    -- WATER STONE under the Hanging Falls
    { id = "ice_f5", x = -1160, z = 13820, item = 106, n = 2, hidden = true },   -- PEARL x2 in the little tarn's ice
    { id = "ice_f6", x = 640, z = 15900, item = 68, n = 1, hidden = true },     -- RARE CANDY in a snow drift
    { id = "ice_f7", x = -300, z = 11600, item = 84, n = 2 },                   -- MAX REPEL x2
  },
  buildings = {
    {
      id = "rimehold_rest", style = "north", kit = "shell_shop", x = 1420, y = 0, z = 12090, f = 270,
      door = { at = 0, to = { room = "plus:rimehold_rest", entry = 1 }, back = 5, r = 22 },
      interior = {
        room = "plus:rimehold_rest", title = "RIMEHOLD REST HOUSE", w = 140, d = 100, dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
        },
        npcs = { { id = "rimehold_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "ice.rest", name = "ice.nurse_name" } },
      },
    },
    {
      id = "rimehold_mart", style = "north", kit = "shell_shop", x = 1440, y = 0, z = 12240, f = 270,
      door = { at = 0, to = { room = "plus:rimehold_mart", entry = 1 }, back = 6, r = 22 },
      interior = {
        room = "plus:rimehold_mart", title = "RIMEHOLD SUPPLY", w = 140, d = 100, dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "rimehold_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "ice.mart", name = "ice.clerk_name" } },
      },
    },
    {
      id = "rimehold_lodge", style = "north", kit = "shell_house", x = 1420, y = 0, z = 12390, f = 270,
      door = { at = 0, to = { room = "plus:rimehold_lodge", entry = 1 }, back = 7, r = 22 },
      interior = {
        room = "plus:rimehold_lodge", title = "THE WARDEN'S LODGE", w = 140, d = 100, dress = "home_phenac",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
        },
        npcs = { { id = "rimehold_elder", char = 14, x = 20, y = 0, z = -26, f = 180, talk = "ice_key.talk_vidar", name = "ice_key.vidar_name" } },
      },
    },
    { id = "rimehold_side1", style = "north", kit = "shell_tower", x = 1560, y = 0, z = 12170, f = 270, door = false },
    { id = "rimehold_side2", style = "north", kit = "shell_house2", x = 1560, y = 0, z = 12330, f = 270, door = false },
    { id = "rimehold_side3", style = "north", kit = "shell_hut", x = 1300, y = 0, z = 11980, f = 270, door = false },
    { id = "rimehold_side4", style = "north", kit = "shell_hut", x = 1300, y = 0, z = 12510, f = 270, door = false },
  },
}

-- RIMEHOLD's look: the door row turned in toward the middle (fronts still to the arrival camera, ROAD round 7's ANGLES
-- convention: Buildings.expandRecord moves each door / exit with its building), the side houses at angles; the outpost's
-- dressing: lantern posts, a stone bench, a woodpile (fallen logs), a sledge of crates, the village sign, a workbench
do
  -- polish5: RIMEHOLD in the NORTH style (assets/catalog/bk_north: timber, stone foot, steep tin roofs) - every roof a steep
  -- gable for the snow (plus/ice/IceRegion lays the snow caps, icicles and wall-foot banks on them); the side houses vary
  local NORTH = { rimehold_rest = { rise = 22 }, rimehold_mart = { rise = 22 }, rimehold_lodge = { rise = 24, kit = "shell_cottage", porch = 12 },
    rimehold_side1 = { roof = "gable", rise = 20, setback = 2 }, rimehold_side2 = { rise = 24 }, rimehold_side3 = { rise = 16, kit = "shell_cottage" }, rimehold_side4 = { rise = 16 } }
  for _, b in ipairs(room.buildings) do for k, v in pairs(NORTH[b.id] or {}) do b[k] = v end end
  -- polish5: drifts wind-piled round the outpost's edges and between its houses (plus/polish/PolishSnow; the ways to the
  -- doors, the arrival spot and the people's walks stay clear): { x, z, rx, rz, h, axis deg, seed }
  room.ice.snowDrifts = {
    { 1240, 11935, 56, 22, 9, 0, 1 }, { 1190, 12560, 64, 24, 10, 8, 2 }, { 1370, 11905, 44, 18, 8, 20, 3 }, { 1640, 12440, 54, 22, 11, 80, 4 },
    { 1070, 11990, 40, 18, 7, -20, 5 }, { 1060, 12500, 46, 18, 7, 15, 6 }, { 1500, 12575, 40, 16, 8, 0, 7 }, { 1650, 12080, 48, 20, 10, 95, 8 },
  }
  -- polish5: the outpost's rooms inside in warm timber (Agate's own house BY REFERENCE, M3_houseA_1F: the parquet floor,
  -- the bark-log walls, the woven band, the planed boards) instead of the desert town's sandstone presets; a lantern each
  local AH = function(mat, px, tile, extra) local r = { room = "M3_houseA_1F", mat = mat, px = px, tile = tile }; for k, v in pairs(extra or {}) do r[k] = v end; return r end
  local NORTH_IN = { floor = AH(1, { 2, 2, 124, 124 }, 30), wall = AH(1, { 322, 386, 60, 124 }, 18), band = AH(1, { 2, 290, 252, 56 }, 40, { h = 7 }),
    trim = AH(3, { 2, 130, 124, 124 }, 30), plate = AH(1, { 386, 194, 124, 124 }, 34) }
  for _, b in ipairs(room.buildings) do
    local it = b.interior
    if it then
      it.dress = NORTH_IN
      it.props = it.props or {}
      it.props[#it.props + 1] = { id = "p5_lantern", piece = "lights.barrel_lantern", x = 56, y = 0, z = -40, f = 0, solid = false }
    end
  end
  local turn = { rimehold_rest = 16, rimehold_lodge = -16, rimehold_side1 = 26, rimehold_side2 = -20, rimehold_side3 = 32, rimehold_side4 = -24 }
  for _, b in ipairs(room.buildings) do local t = turn[b.id]; if t then b.f = (b.f + t) % 360 end end
  local P = room.props
  local function add(id, piece, x, z, f) P[#P + 1] = { id = id, piece = piece, x = x, y = 0, z = z, f = f } end
  add("rh_sign", "original3.village_sign", 1135, 12070, 270)
  add("rh_lamp1", "original3.lantern_post", 1370, 12010, 270)
  add("rh_lamp2", "original3.lantern_post", 1370, 12470, 270)
  add("rh_lamp3", "original3.lantern_post", 1180, 12010, 270)
  add("rh_lamp4", "original3.lantern_post", 1180, 12470, 270)
  add("rh_bench", "original2.stone_bench", 1372, 12165, 270)
  add("rh_logs", "original3.fallen_log", 1505, 11990, 300)
  add("rh_logs2", "original3.fallen_log", 1520, 12020, 280)
  add("rh_bench2", "original3.workbench", 1310, 12455, 270)
  add("rh_crates", "outskirt.crate_weathered_a", 1500, 12470, 20)
  add("rh_drums", "outskirt.drums_green_pair", 1480, 12500, 0)
  add("rh_stall", "original2.market_stall", 1372, 12316, 270)
  add("rh_pine1", "original3.orre_pine", 1650, 11960, 270)
  add("rh_pine2", "original3.orre_pine", 1690, 12560, 270)
  add("rh_pine3", "agate.spire_tree_b", 1620, 12260, 270)
end

-- the forest the road climbs out of, thinning past the snowline, and lone pines up the snowfields: conifers BY REFERENCE
-- (the round-3 original conifer and Agate's own mossy spire trees), fronts toward the road (CAMERA RULE), deterministic
do
  local place = room.segment.decor.place
  local pines = { "original3.orre_pine", "original3.orre_pine", "original3.orre_pine", "agate.spire_tree_a", "agate.spire_tree_b" }
  local function h(i, s)
    local v = (i * 73856093 + s * 19349663 + 83492791) % 2147483647
    v = (v * 48271 + 11) % 2147483647
    v = (v * 48271) % 2147483647
    return v / 2147483647
  end
  local n, i = 0, 0
  while n < 150 and i < 900 do
    i = i + 1
    local z = 1600 + h(i, 31) * 15200
    local side = h(i, 37) < 0.5 and -1 or 1
    local x = side * (260 + h(i, 41) ^ 1.6 * 3400)
    -- dense in the forest, thin past the snowline
    local keep = z < GATE_SNOW and 1 or (0.32 - (z - GATE_SNOW) / 40000)
    local clear = true
    for _, fl in ipairs(room.segment.flats) do if (fl.x - x) ^ 2 + (fl.z - z) ^ 2 < (fl.r + 120) ^ 2 then clear = false end end
    for _, g in ipairs(room.ice.glaciers) do for _, q in ipairs(g.pts) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (g.w * 0.8) ^ 2 then clear = false end end end
    for _, c in ipairs(room.ice.cliffs) do if math.abs(c.z - z) < c.w * 0.6 and math.abs(c.x - x) < 260 then clear = false end end
    if clear and h(i, 43) < keep then
      local piece = pines[1 + math.floor(h(i, 47) * #pines) % #pines]
      local f = (side > 0 and 225 or 135) + math.floor((h(i, 53) - 0.5) * 40)
      place[#place + 1] = { piece, math.floor(x), math.floor(z), f, math.floor((0.9 + h(i, 59) * 0.6) * 100) / 100 }
      n = n + 1
    end
  end
end

return room
