-- COLOSSEUM+ POSTGAME round 10: road segment R13 "THE STAR TRAIL", WATCHTOWER MESA -> STARFALL BASIN (COLOSSEUM_PLUS.md
-- 15.3: "open desert under the sky - the meteor scar, an astronomer's van"; chapter E8 STAR WATCH). ORIGINAL data only (the
-- terrain is generated from these numbers; the bike, music, battle stage, people and library / disc pieces by reference;
-- the stargazers' van is an original model, library_pg10). ROAD units: z along the road from the mesa's foot, x across
-- (+ = the rider's left riding toward the basin).
-- The way: out of R3's STAR TRAIL mouth (quests/r13.lua: the gate opens with E8) round the foot of WATCHTOWER MESA (a `mesa`
-- region, the mesa's bulk on the left), across OPEN DESERT under the sky - the STARGAZERS' VAN (rest + save, FLY), THE METEOR SCAR (a sunken impact pit with the fallen stone at its heart, an overlook stop), three roadside
-- trainers, five finds - then the BASIN RIM (red rim rock, a `mesa` region, and a rim gap the road drops through) into STARFALL BASIN.
-- Not a DRIVE segment between two world-map places: both ends are + places. RoadNet.validate needs a disc place at each
-- end, so `a` / `b` name the Outskirt Stand only for validation; umbral/R13Road keeps RoadNet.between off this road, hands
-- the a end back to R3's trail mouth and the b end into STARFALL BASIN (its east gate), and leaves out the two town vistas.
-- Wild POKeMON: DEX's own R13 tables (dex_roads.r13_sand / r13_night - the plan's Seviper / Arbok / Sandslash by day,
-- Cacturne / Mightyena / Golbat by night; no other road has them).
local room = {
  kind = "room",
  id = "plus:road_r13",
  base = "S1_out",
  title = "R13 The Star Trail",
  road = "R13",
  entries = {
    { 0, 0, 1150, 0 },          -- 1 the a end (riding out of the mesa's foot)
    { 0, 0, 9090, 180 },        -- 2 the b end (riding out of the basin's rim gap)
    { -400, 0, 3600, 270 },     -- 3 FLY: THE STARGAZERS' VAN (on the road side, looking in)
    { 70, 0, 1700, 0 },         -- 4 on foot in from R3's STAR TRAIL mouth (the bike waits beside; 700 u inside the a gate: room to turn the bike)
    { 20, 0, 8560, 180 },       -- 5 on foot in from STARFALL BASIN's east gate (680 u inside the b gate)
  },
  segment = {
    id = "R13",
    title = "R13 THE STAR TRAIL",
    seed = 131,
    grade = 170,
    dir = -30,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 4 },  -- 8,192 x 10,240 u, 20 chunks
    curve = { { 0, 0 }, { 1500, 0 }, { 3000, 240 }, { 4600, -200 }, { 6400, 260 }, { 8000, -80 }, { 9090, 0 }, { 10240, 0 } },
    a = { place = "S1_out", entry = 1, title = "R3 THE DUST ROAD", impostor = { pieces = false } },
    b = { place = "S1_out", entry = 1, title = "STARFALL BASIN", impostor = { pieces = false } },
    stage = "S1_out_bf",
    -- open desert: low relief, long dunes, a few red outcrops; the road a pale sand track
    terrain = { outcrop = 0.46, outcropH = 150, relief = 1.0, dunes = 0.8, tint = { [4] = { 178, 104, 76 } } },
    canyons = { { 8350, 9650, wall = 190, half = 260 } },   -- the BASIN RIM's gap the road drops through
    decor = { style = "desert", every = 520, flavour = "desert", place = {
      -- WATCHTOWER MESA's bulk on the left as the trail leaves its foot, a far butte ahead
      { "desert.stone_peak_a", 1900, 600, 0, 24 }, { "desert.stone_peak_b", 2600, 2200, 30, 16 },
      { "desert.stone_peak_c", -3000, 7000, 0, 18 }, { "desert.stone_peak_a", 2900, 8600, 200, 15 },
      -- the trail's head by the mesa: a sighting stone and a signpost
      { "legends.sighting_stone", -150, 1500, 90, 0.8 }, { "desert.hoodoo_pair", -260, 1700, 0, 1.6 },
      -- THE METEOR SCAR (postgame12): the crater is the GROUND itself (segment.craters below, road/RoadCrater: bowl, a raised
      -- shattered rim, an ejecta apron, soot and rays in the ground's colour); on it the FALLEN STONE half-buried with glowing
      -- seams (original, pg10.meteor_core), fused-glass shards on the floor, broken rock on the rim and out on the apron
      { "pg10.meteor_core", 930, 6580, 30, 1.0 },
      { "glasslab.shards", 880, 6560, 20, 0.45 }, { "glasslab.shards", 960, 6650, 140, 0.4 }, { "glasslab.shards", 850, 6650, 260, 0.35 },
      { "glasslab.shards", 1000, 6540, 80, 0.4 }, { "glasslab.shards", 820, 6600, 0, 0.35 }, { "glasslab.shards", 990, 6700, 120, 0.3 }, { "glasslab.shards", 905, 6500, 200, 0.3 },
      { "desert.rock_shards", 1130, 6560, 0, 1.3 }, { "desert.rock_shards", 1040, 6800, 60, 1.2 }, { "desert.rock_shards", 760, 6790, 120, 1.2 },
      { "desert.rock_shards", 1060, 6390, 200, 1.3 }, { "desert.boulder_f", 1135, 6700, 30, 1.1 }, { "desert.rock_split", 900, 6845, 90, 1.0 },
      { "desert.boulder_e", 1080, 6420, 150, 0.9 }, { "desert.rock_flat_b", 720, 6440, 200, 1.0 },
      { "legends.meteorite", 1180, 6480, 140, 0.8 }, { "legends.meteorite", 1210, 6760, 300, 0.7 }, { "legends.meteorite", 640, 6820, 60, 0.6 },      -- the BASIN RIM: hoodoos at the gap
      { "desert.hoodoo_a", -330, 8500, 0, 1.8 }, { "desert.hoodoo_b", 340, 8700, 0, 1.6 }, { "desert.rock_arch", -380, 9300, 90, 1.4 },
      { "legends.meteorite", 120, 9500, 0, 0.9 },
    } },
    -- (postgame11: no dry wash - RoadRiver's dry bed drew flat sand-coloured shards across the road here; OFFROAD r5's report)
    biomes = {
      sand = { table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.05 },
      rock = { table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.06 },
      wash = { table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.05 },
    },
    regions = {
      { id = "r13_mesa", kind = "mesa", z0 = 0, z1 = 2600, blend = 900 },
      { id = "r13_rim", kind = "mesa", z0 = 7800, z1 = 10240, blend = 1200 },   -- (red rim rock; `foothill` greened the land)
    },
    stops = {
      { id = "star_van", title = "THE STARGAZERS' VAN", kind = "camp", x = -540, z = 3600, r = 300, fly = 3,
        decor = { { "pg10.star_van", -40, 0, 90, 1.0 }, { "original.camp_tent", -90, 110, 70, 1.0 }, { "original.campfire", 40, 80, 0, 1.0 },
          { "legends.scope_small", 60, -70, 60, 1.0 }, { "legends.scope_small", 20, -120, 120, 0.9 },
          { "original3.lantern_post", 70, 40, 90, 1.0 }, { "outskirt.drums_green_pair", -110, -60, 20, 0.9 }, { "original3.workbench", 10, 130, 90, 0.8 } } },
      { id = "meteor_scar", title = "THE METEOR SCAR", kind = "overlook", x = 900, z = 6600, r = 320 },
      { id = "basin_rim", title = "THE BASIN RIM", kind = "overlook", x = 0, z = 8700, r = 260 },
    },
    -- THE METEOR SCAR in the ground (road/RoadCrater): bowl radius 230 to the crest, 46 deep, the rim 26 over the land
    craters = { { x = 900, z = 6600, r = 230, depth = 46, rim = 26, rimW = 42, ejecta = 240, rays = 9, seed = 13 } },
    -- level ground: the van's camp
    flats = {
      { id = "star_van", x = -540, z = 3600, r = 200, ramp = 300, y = 0, road = false },
    },
  },
  npcs = {
    { id = "r13_keeper", char = 52, x = -470, y = 18, z = 3540, f = 90, talk = "r13.talk_keeper", name = "r13.keeper_name" },
    { id = "r13_nell", char = 23, x = 300, y = 18, z = 2400, f = 270, trainer = "r13.nell", sight = 70, name = "r13.nell_name" },
    { id = "r13_brice", char = 12, x = -150, y = 18, z = 5700, f = 90, trainer = "r13.brice", sight = 70, name = "r13.brice_name" },
    { id = "r13_tess", char = 20, x = 160, y = 18, z = 8300, f = 270, trainer = "r13.tess", sight = 70, name = "r13.tess_name" },
  },
  obstacles = {
    { id = "r13_scar_sign", kind = "sign", x = 680, y = 0, z = 6430, f = 60, look = "r13.scar_sign", piece = "original3.signpost_old", _legendSign = "r13" },
    { id = "r13_trail_sign", kind = "sign", x = 140, y = 0, z = 1500, f = 270, look = "r13.sign_trail", piece = "original3.signpost_old", _legendSign = "r13" },
  },
  finds = {
    { id = "r13_box1", x = -170, z = 2900, item = 21, n = 1, f = 90 },               -- by the trail: a HYPER POTION
    { id = "r13_box2", x = -640, z = 3470, item = 108, n = 2, f = 90 },              -- at the van: STARDUST x2
    { id = "r13_hid1", x = 900, z = 6600, item = 109, n = 1, hidden = true },        -- in the scar's heart: a STAR PIECE
    { id = "r13_hid2", x = 420, z = 4700, item = 94, n = 1, hidden = true },         -- in the open desert: a MOON STONE
    { id = "r13_box3", x = -110, z = 8950, item = 2, n = 2, f = 90 },                -- in the rim gap (inside the b gate): ULTRA BALL x2
  },
}

return room
