-- COLOSSEUM+ CPLUS-LEAGUE-4 (tag "-- league4") room "plus:league_plaza": THE LEAGUE PLAZA on the crown of Watchtower Mesa
-- (COLOSSEUM_PLUS.md 50.4). Out of VICTORY ROAD's cave mouth (south-west, in a sandstone outcrop) the PROCESSIONAL WAY runs
-- between fire-bowl pylons to the GRAND STAIR and the PODIUM (12 u) of THE ORRE LEAGUE HALL: a long sandstone hall of
-- marble pilasters and teal glass, the raised marble portal with its bronze arch and the gold League medallion, a glass
-- dome with a beacon, two corner towers hung with the League's banners. The door in the portal leads to THE LOBBY
-- (plus:league_lobby). A LEAGUE GUARD by the stair, RANGER BRYCE by the mouth, the HALL OF FAME tablet, a sign.
-- A NEW outdoor layout (hm/HmGround `canyon`: the mesa's crown, the podium a level, the stair a ramp) ASSEMBLED BY REFERENCE
-- (Phenac's sand and paving, Pyrite's rock tinted to sandstone; the library's cave mouth, mesa cliffs, hoodoos, palms,
-- planters, lamps) with ORIGINAL pieces (library_league4: the hall, portal, dome, towers, stair, pylons). Original data only.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }          -- Phenac's desert sand
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }       -- Pyrite's cliff rock (tinted)
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }       -- Phenac's paving (the way, the podium)
local P = 12 -- the podium's height
return {
  kind = "room",
  id = "plus:league_plaza",
  base = "M1_houseA_1F",
  title = "THE ORRE LEAGUE",
  densityClass = "outdoor town", -- (a built plaza before a building, not a wild road: the town standard)
  -- 1 = out of VICTORY ROAD's mouth (south-west); 2 = out of the HALL's door (the portal, on the podium)
  entries = { { -150, 0, 236, 90 }, { 0, P, -232, 0 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -260, z0 = -400, x1 = 260, z1 = 300,
    camCut = { h = 12 },
    blocks = {
      { -260, 276, 260, 300 },                                  -- the crown's south rim
      { -110, -362, 110, -252 },                                -- THE HALL (body + portal; the door at its front)
      { -140, -300, -104, -262 }, { 104, -300, 140, -262 },     -- the corner towers
      { -260, -400, 260, -364 },                                -- behind the hall (the mesa's far rim)
    },
    levels = { { -160, -400, 160, -194, P } },                  -- THE PODIUM
    ramps = { { -40, -194, 40, -170, P, 0, axis = "z" } },       -- THE GRAND STAIR (piece lp_stair)
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 4, tint = { 178, 142, 112 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { way = PAVE },
      trails = {
        { pts = { { -150, 236 }, { -100, 200 }, { -40, 150 }, { 0, 100 }, { 0, -170 } }, w = 40, lift = 1.0, s = "way", tint = { 226, 210, 182 } },
      },
      relief = { seed = 404, noise = { amp = 1.2, scale = 50 }, trails = 0.9,
        mounds = { { -210, 120, 34, 30, 8, 10 }, { 210, 140, 36, 28, 9, -20 }, { 220, -60, 30, 36, 7, 0 }, { -220, -60, 34, 40, 8, 0 } },
        flat = { { -150, 236, 30 }, { 0, -180, 60 }, { 0, 60, 40 }, { 60, -150, 30 } },
        shade = { k = 0.3 } } },
    clear = { 0.62, 0.72, 0.86 },
    light = { amb = { 0.64, 0.58, 0.52 }, inf = { { 0.35, 0.85, 0.4, 1.0, 0.92, 0.8 } },
      pts = { { 0, 60, -230, 1.0, 0.86, 0.6, k = { 1, 0.003, 0.00006 } } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, way = PAVE }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.9, 0.84, 0.76, 0.04 } },
  look = {
    pools = { { 0, -230, 60, c = { 1.0, 0.86, 0.6 }, a = 0.16 }, { 0, 40, 40, c = { 1.0, 0.8, 0.5 }, a = 0.1 } },
    birds = { { 0, -120, 220, 180, n = 4, speed = 0.24, c = { 52, 40, 36 } } },
    dust = { rate = 8, x0 = -260, z0 = -400, x1 = 260, z1 = 300, h = 30, c = { 1.0, 0.92, 0.78 }, a = 0.36, wind = 5 },
    flags = { { -122, 150, -262, w = 14, h = 6, f = 0, c = { 168, 48, 44 }, c2 = { 216, 176, 80 }, wind = 1.2 }, { 122, 150, -262, w = 14, h = 6, f = 0, c = { 168, 48, 44 }, c2 = { 216, 176, 80 }, wind = 1.2 } },
    grade = { 1.0, 0.94, 0.82, 0.04, vignette = 0.18 },
    glows = {
      { 0, 132, -312, 10, c = { 1.0, 0.9, 0.5 }, a = 0.7, pulse = 2.4 },     -- the dome's beacon
      { -30, P + 26, -248, 6, c = { 0.7, 1.0, 1.0 }, a = 0.4 }, { 30, P + 26, -248, 6, c = { 0.7, 1.0, 1.0 }, a = 0.4 }, -- the portal's lamps
    },
  },
  obstacles = {
    { id = "lp_sign", kind = "sign", x = -70, y = 0, z = 186, f = 0, look = "league.plaza_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "lp_guard", char = 9, x = 58, y = 0, z = -150, f = 0, talk = "league.lp_guard", name = "league.lp_guard_name" },
    { id = "lp_ranger", char = 12, x = -96, y = 0, z = 250, f = 270, talk = "league.lp_ranger", name = "league.lp_ranger_name" },
  },
  triggers = {
    { id = "lp_in", x = -150, y = 0, z = 236, w = 40, d = 30, script = "league.plaza_in", walkIn = true, when = { flag = "league.plaza", is = false } },
    { id = "lp_stone", x = -80, y = 0, z = -120, w = 16, d = 12, script = "league.plaza_stone", uxHint = { icon = "look" } },
  },
  props = {
    -- THE ORRE LEAGUE HALL (original, library_league4) on its podium
    { id = "lp_hall", piece = "league4.hall", x = 0, y = P, z = -250, f = 0, solid = false },
    { id = "lp_portal", piece = "league4.portal", x = 0, y = P, z = -250, f = 0, solid = false },
    { id = "lp_dome", piece = "league4.dome", x = 0, y = P + 83, z = -312, f = 0, solid = false },
    { id = "lp_tower_w", piece = "league4.tower", x = -122, y = P, z = -281, f = 0, solid = false },
    { id = "lp_tower_e", piece = "league4.tower", x = 122, y = P, z = -281, f = 0, solid = false },
    { id = "lp_stair", piece = "league4.stair", x = 0, y = 0, z = -194, f = 0, solid = false },
    -- the podium's dress: planters and palms along its front, lamps by the door
    { id = "lp_palm_w", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = -80, y = P, z = -214, f = 0, scale = 0.9 },
    { id = "lp_palm_e", piece = "phenac.palm_planter", coll = { "cyl", r = 11 }, x = 80, y = P, z = -214, f = 0, scale = 0.9 },
    { id = "lp_plant_w", piece = "outbuild13.stone_planter", coll = "auto", x = -136, y = P, z = -214, f = 0, scale = 0.9 },
    { id = "lp_plant_e", piece = "outbuild13.stone_planter", coll = "auto", x = 136, y = P, z = -214, f = 0, scale = 0.9 },
    { id = "lp_lamp_w", piece = "lights.street_lamp", x = -44, y = P, z = -232, f = 0 },
    { id = "lp_lamp_e", piece = "lights.street_lamp", x = 44, y = P, z = -232, f = 0 },
    -- THE PROCESSIONAL WAY: fire-bowl pylons in pairs, the fountain where the way turns
    { id = "lp_py1w", piece = "league4.pylon", x = -36, y = 0, z = -130, f = 0 }, { id = "lp_py1e", piece = "league4.pylon", x = 36, y = 0, z = -130, f = 0 },
    { id = "lp_py2w", piece = "league4.pylon", x = -36, y = 0, z = -60, f = 0 }, { id = "lp_py2e", piece = "league4.pylon", x = 36, y = 0, z = -60, f = 0 },
    { id = "lp_py3w", piece = "league4.pylon", x = -36, y = 0, z = 10, f = 0 }, { id = "lp_py3e", piece = "league4.pylon", x = 36, y = 0, z = 10, f = 0 },
    { id = "lp_fount", piece = "outbuild13.fountain", coll = "auto", x = 60, y = 0, z = 110, f = 0, scale = 1.0 }, -- (league4 c4a: the catalog's coll "none" let Wes walk through planters / this fountain: "auto" = the model's footprint)
    -- br4a (near 42, no landmark at the way's middle): the CHAMPIONS' FOUNTAIN where the way parts round it, planters
    { id = "lp_centre", piece = "realgam2.statue_fountain", x = 0, y = 0, z = 44, f = 180, scale = 1.85, coll = { "cyl", r = 19 } }, -- (league4 br4d: not sunk - the basin) -- (faces the arrivals, south; coll = the basin's rim, not the catalog's r 13)
    { id = "lp_bed1", piece = "mp_town2.planter_bed", x = -26, y = 0, z = 84, f = 0, scale = 0.8 }, -- br4b (zoom walk 0.92): beds round the fountain
    { id = "lp_bed2", piece = "mp_town2.planter_bed", x = 26, y = 0, z = 84, f = 0, scale = 0.8 },
    { id = "lp_bed3", piece = "mp_town2.planter_bed", x = -26, y = 0, z = 6, f = 0, scale = 0.8 },
    { id = "lp_bed4", piece = "mp_town2.planter_bed", x = 26, y = 0, z = 6, f = 0, scale = 0.8 },
    { id = "lp_bed5", piece = "mp_town2.planter_bed", x = -62, y = 0, z = 44, f = 90, scale = 0.9 },  -- br4c (zoom walk 0.90 at -24,56)
    { id = "lp_bed6", piece = "mp_town2.planter_bed", x = 62, y = 0, z = 44, f = 90, scale = 0.9 },
    { id = "lp_seat1", piece = "original2.stone_bench", x = -50, y = 0, z = 44, f = 90 }, -- league4 br4d (zoom walk 0.85): the fountain up to x1.85, the benches out to +-50 (a clear ring path)
    { id = "lp_seat2", piece = "original2.stone_bench", x = 50, y = 0, z = 44, f = 270 },
    { id = "lp_post1", piece = "original3.lantern_post", x = -30, y = 0, z = 100, f = 0 },
    { id = "lp_post2", piece = "original3.lantern_post", x = 30, y = 0, z = 100, f = 0 },
    { id = "lp_pl1", piece = "outbuild13.stone_planter", coll = "auto", x = -46, y = 0, z = 80, f = 0, scale = 0.8 },
    { id = "lp_pl2", piece = "outbuild13.stone_planter", coll = "auto", x = 46, y = 0, z = 80, f = 0, scale = 0.8 },
    { id = "lp_pl3", piece = "outbuild13.stone_planter", coll = "auto", x = -66, y = 0, z = -24, f = 0, scale = 0.8 },
    { id = "lp_pl4", piece = "outbuild13.stone_planter", coll = "auto", x = 66, y = 0, z = -24, f = 0, scale = 0.8 },
    { id = "lp_bench1", piece = "original2.stone_bench", x = 100, y = 0, z = 60, f = 270 },
    { id = "lp_bench2", piece = "original2.stone_bench", x = -100, y = 0, z = 0, f = 90 },
    { id = "lp_tablet", piece = "original3.ruin_column", x = -84, y = 0, z = -132, f = 0, scale = 0.9 },
    { id = "lp_statue_w", piece = "glasslab.statue", x = -120, y = 0, z = -150, f = 0, scale = 0.8 },
    { id = "lp_statue_e", piece = "glasslab.statue", x = 120, y = 0, z = -150, f = 0, scale = 0.8 },
    -- VICTORY ROAD's mouth in its sandstone outcrop (south-west), the rangers' marker lanterns
    { id = "lp_mouth", piece = "road_pola.cave_mouth_sand", x = -206, y = 0, z = 236, f = 90, scale = 1.3, solid = false },
    { id = "lp_lan1", piece = "original3.lantern_post", x = -170, y = 0, z = 210, f = 0, solid = false },
    { id = "lp_lan2", piece = "original3.lantern_post", x = -170, y = 0, z = 262, f = 0, solid = false },
    -- the crown's edges: sandstone cliffs, hoodoos, rocks, scrub (the rim and the outcrops)
    { id = "lp_w0", piece = "legends.mesa_wall", x = -254, y = 0, z = 130, f = 90, scale = 1.0, solid = false },
    { id = "lp_w1", piece = "legends.mesa_wall", x = -254, y = 0, z = 20, f = 90, scale = 1.0, solid = false },
    { id = "lp_w2", piece = "legends.mesa_wall", x = -254, y = 0, z = -90, f = 90, scale = 1.0, solid = false },
    { id = "lp_e0", piece = "legends.mesa_wall", x = 254, y = 0, z = 130, f = 270, scale = 1.0, solid = false },
    { id = "lp_e1", piece = "legends.mesa_wall", x = 254, y = 0, z = 20, f = 270, scale = 1.0, solid = false },
    { id = "lp_e2", piece = "legends.mesa_wall", x = 254, y = 0, z = -90, f = 270, scale = 1.0, solid = false },
    { id = "lp_hoodoo1", piece = "desert.hoodoo_a", x = 210, y = 0, z = 220, f = 0, scale = 1.1 },
    { id = "lp_hoodoo2", piece = "desert.hoodoo_pair", x = -210, y = 0, z = -170, f = 0, scale = 0.9 },
    { id = "lp_hoodoo3", piece = "desert.hoodoo_a", x = 220, y = 0, z = -180, f = 40, scale = 0.9 },
    { id = "lp_rock1", piece = "desert.rock_cluster", x = 160, y = 0, z = 200, f = 0 },
    { id = "lp_rock2", piece = "desert.rock_blocks", x = -200, y = 0, z = 100, f = 20, scale = 0.7 },
    { id = "lp_rock3", piece = "desert.rock_trio", x = 180, y = 0, z = -20, f = 0 },
    { id = "lp_rock4", piece = "desert.rock_split", x = -190, y = 0, z = -40, f = 0 },
    { id = "lp_shrub1", piece = "original.desert_shrub", x = -130, y = 0, z = 120, f = 0, solid = false },
    { id = "lp_shrub2", piece = "original.desert_shrub", x = 140, y = 0, z = 130, f = 0, solid = false },
    { id = "lp_cact1", piece = "original3.cactus_saguaro", x = 200, y = 0, z = 80, f = 0 },
    { id = "lp_grass1", piece = "original3.dry_grass", x = -150, y = 0, z = 60, f = 0, solid = false },
    { id = "lp_grass2", piece = "original3.dry_grass", x = 120, y = 0, z = -100, f = 90, solid = false },
  },
  doors = {
    { id = "lp_back", x = -190, y = 0, z = 236, r = 12, to = { room = "plus:vr_exit", entry = 2 } },
    { id = "lp_door", stepIn = true, look = { room = "M4_out", set = 2, x = 0, y = P, z = -247, f = 0, w = 28, h = 36 }, x = 0, y = P, z = -246, r = 12, -- cpdoor1: in the portal's 28 x 36 opening (was z -256, inside the hall's body: never seen)

      to = { room = "plus:league_lobby", entry = 1 } },
  },
  finds = {
    { id = "lp_f1", x = 196, z = 236, item = 22, n = 3, hidden = true },     -- SUPER POTION x3 by the hoodoo (hidden)
  },
}
