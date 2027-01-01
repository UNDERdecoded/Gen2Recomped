-- COLOSSEUM+ KYOGRE round 1 room "plus:lq05_trench": THE DEEP, zone 2 - THE BLACKWATER TRENCH (LQ05 "The Tide Cave";
-- COLOSSEUM_PLUS.md, LQ05 as built). Below the Kelp Steps the light gives out: the deep's PRESSURE-DARK closes round Wes
-- (plus/ocean: the circle he can see is the LEAD's - a plain lead sees a few steps, a WATER type further, a LIGHT / RADIANT /
-- IRIDESCENT POKeMON furthest). An ORGANIC room (plus/ocean/OceanShape):
--   * THE LIP (40 u, north): the way in from the Kelp Steps; a slope down its west end;
--   * THE BLACKWATER FLATS (PUZZLE 2, SONAR): the trench floor is laced with UNDERTOWS - wrong water sweeps Wes back to the
--     last beacon (never a fall); one safe lane winds through. Two SONAR BUOYS (the remnant's own) answer a ping by lighting
--     the lane's beacons - bright for a while, faint for good. The second buoy is the half-way checkpoint;
--   * THE FORK: DIVER CORVO (+ Shadow SHARPEDO, Ondra's divers, sh28) watches it;
--       west - the BLACKWATER: a wall of crushing dark across the throat that only a WATER type or a LIGHT POKeMON in the
--              lead holds back (a WATER type is what dove Wes down here: never a soft-lock) -> THE MERE TUNNEL;
--       east - the remnant's PRESSURE HATCH, sealed from below (the seabed lab - round 2 - and the key quest's TIDE BELL).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local LANE = { { -124, -160 }, { -60, -122 }, { -150, -64 }, { -40, -12 }, { 100, -58 }, { 180, 12 }, { 60, 62 }, { 0, 104 } }
return {
  kind = "room",
  id = "plus:lq05_trench",
  base = "M1_houseA_1F",
  title = "THE BLACKWATER TRENCH",
  underwater = true,
  underLook = "glow", -- under1: the look below the water (plus/under/UnderLook1)
  -- 1 = from the Kelp Steps (the lip, facing the camera); 2 = back from the Mere Tunnel (the west throat); 3 = the hatch
  entries = { { 40, 40, -262, 0 }, { -190, 0, 262, 180 }, { 168, 0, 262, 180 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -270, z0 = -320, x1 = 270, z1 = 310,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = SAND },
    clear = { 0.0, 0.02, 0.05 },
  },
  ocean = {
    fog = { 220, 1100, 0.01, 0.05, 0.1 },   -- the water's depth (plus/ocean: the deep reads further than the shallows' haze)
    shape = {
      cell = 8,
      areas = {
        -- THE LIP (40)
        { "poly", h = 40, pts = { { -160, -248 }, { -110, -296 }, { 0, -310 }, { 90, -300 }, { 170, -276 }, { 160, -220 }, { 60, -206 }, { -40, -212 }, { -150, -226 } } },
        -- THE BLACKWATER FLATS (0)
        { "poly", h = 0, pts = { { -244, -176 }, { -160, -170 }, { -100, -186 }, { 0, -196 }, { 120, -184 }, { 236, -150 }, { 250, -20 }, { 232, 80 },
          { 130, 104 }, { -120, 104 }, { -238, 82 }, { -256, -40 } } },
        -- THE FORK and its two ways
        { "disc", 0, 146, 88, h = 0 },
        { "path", h = 0, w = 58, pts = { { -50, 150 }, { -150, 182 }, { -190, 240 }, { -196, 300 } } },   -- west: the throat -> the tunnel
        { "path", h = 0, w = 52, pts = { { 60, 160 }, { 150, 218 }, { 172, 300 } } },                     -- east: the pressure hatch
        -- teeth of rock in the flats (outside the lane) and at the fork
        { "cut", 60, -150, 22 }, { "cut", -210, -100, 18 }, { "cut", 200, -110, 20 }, { "cut", -210, 40, 22 }, { "cut", 120, 80, 14 },
        { "cut", 70, 220, 22 }, { "cut", -90, 230, 18 },
        { "cut", -100, 40, 14 }, { "cut", 220, -40, 16 }, { "cut", -200, -20, 16 }, { "cut", 150, -130, 14 },
        { "disc", -120, -300, 20, h = 40 }, { "disc", 150, -300, 18, h = 40 },
        { "disc", 132, 132, 36, h = 24 },                                   -- the divers' supply shelf over the fork
      },
      ramps = { { -160, -232, -104, -168, 40, 0, axis = "z" },   -- down the lip's west end
        { 66, 112, 106, 144, 0, 24, axis = "x" } },              -- up onto the supply shelf (cell-aligned)
      face = { h = 130, over = 18, amp = 16, scale = 30, low = 14, lowCrown = 50, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 130, 166, 186 }, drips = 26, topDark = 0.8, seed = 77 },
      ledge = { amp = 6, tex = ROCK, tint = { 186, 220, 228 } },
    },
    -- THE BLACKWATER FLATS' undertows (plus/ocean/OceanLink.maze builds them: every cell off the lane, merged)
    maze = {
      { id = "a", x0 = -270, z0 = -150, x1 = 270, z1 = -20, lane = LANE, w = 44, back = { -124, -178, 180 }, line = "undertow" },
      { id = "b", x0 = -270, z0 = -20, x1 = 270, z1 = 86, lane = LANE, w = 44, back = { -24, -14, 90 }, line = "undertow" },
    },
    sonar = {
      buoys = { { id = "buoy_a", x = -92, z = -184, line = "a" }, { id = "buoy_b", x = -24, z = -30, line = "b" } },
      lines = { a = { pts = { LANE[1], LANE[2], LANE[3], LANE[4] }, show = 10 }, b = { pts = { LANE[4], LANE[5], LANE[6], LANE[7], LANE[8] }, show = 10 } },
    },
    pressure = { { id = "blackwater", x0 = -218, z0 = 196, x1 = -124, z1 = 222, line = "blackwater" } },
    dark = { radius = { none = 20, water = 48, light = 56, radiant = 80, irid = 98 }, strength = 0.95 },
    glows = {
      { -150, 46, -290, 8, c = { 0.3, 0.95, 1.0 } }, { 120, 46, -282, 9, c = { 0.95, 0.5, 0.9 } }, { 40, 44, -228, 6, c = { 0.4, 1.0, 0.8 } },
      { -236, 6, -150, 8, c = { 0.3, 0.9, 1.0 } }, { 236, 6, -130, 9, c = { 0.85, 0.45, 1.0 } }, { 246, 6, 30, 8, c = { 0.3, 1.0, 0.85 } },
      { -246, 6, 20, 9, c = { 0.95, 0.55, 0.85 } }, { -60, 6, 190, 7, c = { 0.3, 0.95, 1.0 } }, { 80, 6, 120, 7, c = { 0.95, 0.5, 0.9 } },
      { -214, 6, 270, 9, c = { 0.35, 1.0, 0.9 } }, { -176, 6, 282, 8, c = { 0.35, 1.0, 0.9 } },
      { 150, 6, 286, 8, c = { 1.0, 0.25, 0.15 }, pulse = 4 }, { 194, 6, 286, 8, c = { 1.0, 0.25, 0.15 }, pulse = 4 },   -- the hatch's red lamps
    },
    jellies = { { -100, 40, 90, 7 }, { 150, -100, 70, 6, c = { 0.5, 0.85, 1.0 } }, { 40, 180, 60, 7, c = { 0.95, 0.6, 0.85 } }, { -180, -40, 80, 6 } },
  },
  look = { cam = { dist = 260, pitch = 0.8 } },
  obstacles = {
    { id = "lq05_hatch_look", kind = "sign", x = 172, y = 0, z = 280, look = "lq05.hatch_look", f = 0, piece = "signage.wall_terminal" },
  },
  npcs = {
    -- kyogre2: LIEUTENANT VASK, up from the dome when the TIDE BELL rang (the key quest's battle: he carries the TIDE KEY)
    { id = "lq05k_vask", char = 29, x = 172, y = 0, z = 246, f = 180, talk = "lq05k.talk_vask", name = "lq05k.vask_name",
      when = { all = { { flag = "lq05k.rung" }, { flag = "lq05k.key", is = false } } } },
    { id = "lq05_corvo", char = 27, x = 24, y = 0, z = 150, f = 270, trainer = "lq05.corvo", sight = 70, name = "lq05.corvo_name" },
  },
  triggers = {
    { id = "lq05_trench_in", x = 40, y = 40, z = -246, w = 80, d = 14, h = 30, script = "lq05.arrive_trench", when = { flag = "lq05.seen_trench", is = false } },
    { id = "lq05_ping_a", x = -92, y = 0, z = -170, w = 24, d = 12, h = 30, script = "lq05.ping_a" },
    { id = "lq05_ping_b", x = -24, y = 0, z = -16, w = 24, d = 12, h = 30, script = "lq05.ping_b" },
    { id = "lq05_flats_done", x = 0, y = 0, z = 116, w = 120, d = 12, h = 30, script = "lq05.crossed_flats", when = { flag = "lq05.flats", is = false } },
    { id = "lq05_hatch", x = 172, y = 0, z = 268, w = 40, d = 12, h = 30, script = "lq05.hatch" },
    { id = "sq64_shell2", x = 112, y = 0, z = 196, w = 16, d = 16, h = 30, script = "sq64.shell2", when = { flag = "sq64.shell2", is = false } },
  },
  zones = { { id = "lq05_trench_wild", x = 0, y = 0, z = 150, w = 140, d = 60, h = 30, table = "dex_post.deep_dive", rate = 0.03 } },
  props = {
    -- under1: dressed along the walls, off every way, item and wheel (nothing here blocks)
    { id = "un_1", piece = "reef1.vent_chimney", x = 116, y = 0, z = 176, f = 139, scale = 0.60, solid = false }, { id = "un_2", piece = "reef1.glow_bulbs", x = 126, y = 40, z = -244, f = 24, scale = 1.22, solid = false },
    { id = "un_3", piece = "reef1.glow_bulbs", x = -114, y = 40, z = -284, f = 321, scale = 1.36, solid = false }, { id = "un_4", piece = "reef1.glow_bulbs", x = 126, y = 24, z = 126, f = 87, scale = 0.92, solid = false },
    { id = "un_5", piece = "reef1.glow_bulbs", x = -104, y = 0, z = 96, f = 139, scale = 1.23, solid = false }, { id = "un_6", piece = "reef1.glow_bulbs", x = -24, y = 0, z = -184, f = 65, scale = 0.90, solid = false },
    { id = "un_7", piece = "reef1.glow_bulbs", x = 166, y = 0, z = 216, f = 348, scale = 1.23, solid = false }, { id = "un_8", piece = "reef1.glow_bulbs", x = 36, y = 0, z = 186, f = 174, scale = 1.17, solid = false },
    { id = "un_9", piece = "reef1.glow_bulbs", x = -234, y = 0, z = -164, f = 28, scale = 1.33, solid = false }, { id = "un_10", piece = "reef1.glow_bulbs", x = 96, y = 0, z = -174, f = 209, scale = 0.97, solid = false },
    { id = "un_11", piece = "reef1.glow_whips", x = -64, y = 40, z = -294, f = 100, scale = 1.25, solid = false }, { id = "un_12", piece = "reef1.glow_whips", x = -214, y = 0, z = 246, f = 191, scale = 1.00, solid = false },
    { id = "un_13", piece = "reef1.glow_whips", x = -54, y = 0, z = 206, f = 20, scale = 1.37, solid = false }, { id = "un_14", piece = "reef1.glow_whips", x = 96, y = 40, z = -284, f = 349, scale = 0.91, solid = false },
    { id = "un_15", piece = "reef1.glow_whips", x = -104, y = 0, z = 166, f = 258, scale = 1.04, solid = false }, { id = "un_16", piece = "reef1.glow_whips", x = 86, y = 0, z = 96, f = 17, scale = 1.19, solid = false },
    { id = "un_17", piece = "reef1.glow_whips", x = 46, y = 0, z = -184, f = 77, scale = 1.23, solid = false }, { id = "un_18", piece = "reef1.basalt_columns", x = -144, y = 40, z = -244, f = 68, scale = 0.99, solid = false },
    { id = "un_19", piece = "reef1.basalt_columns", x = -154, y = 0, z = 166, f = 3, scale = 1.17, solid = false }, { id = "un_20", piece = "reef1.basalt_columns", x = -4, y = 40, z = -294, f = 342, scale = 1.14, solid = false },
    { id = "un_21", piece = "reef1.basalt_columns", x = -74, y = 0, z = 136, f = 277, scale = 0.91, solid = false }, { id = "un_22", piece = "reef1.basalt_columns", x = -94, y = 40, z = -234, f = 297, scale = 1.33, solid = false },
    { id = "un_23", piece = "reef1.basalt_columns", x = -164, y = 0, z = 236, f = 331, scale = 1.05, solid = false }, { id = "un_24", piece = "reef1.tube_sponge", x = 146, y = 40, z = -284, f = 188, scale = 0.94, solid = false },
    { id = "un_25", piece = "reef1.tube_sponge", x = -14, y = 0, z = 216, f = 276, scale = 0.84, solid = false },
    -- /under1
    -- the lip: kelp, coral and barnacles against the back wall; the remnant's lowered crates and a dead lamp
    { id = "l_kelp1", piece = "original3.kelp_tall", x = -80, y = 40, z = -296, f = 0, solid = false, scale = 1.1 },
    { id = "l_kelp2", piece = "original3.kelp_tall", x = 60, y = 40, z = -298, f = 60, solid = false, scale = 1.3 },
    { id = "l_coral", piece = "original.coral_rock", x = 140, y = 40, z = -262, f = 0 },
    { id = "l_barn", piece = "original3.barnacle_rock", x = -120, y = 40, z = -270, f = 40 },
    { id = "l_crates", piece = "cipher_lab.metal_crates", x = 110, y = 40, z = -238, f = 0, scale = 0.55 },
    -- the flats: wreckage the undertows dragged here, barnacled rocks, the buoys' anchor blocks
    { id = "f_bow", piece = "original3.ship_bow", x = 210, y = 0, z = -60, f = 250, scale = 0.8 },
    { id = "f_ruin", piece = "reef1.column_sunk", x = -220, y = 0, z = -20, f = 30 },
    { id = "f_barn1", piece = "original3.barnacle_rock", x = 140, y = 0, z = -130, f = 0 },
    { id = "f_barn2", piece = "original3.barnacle_rock", x = -180, y = 0, z = 60, f = 120, scale = 1.2 },
    { id = "f_coral1", piece = "original.coral_rock", x = 30, y = 0, z = -170, f = 40 },
    { id = "f_coral2", piece = "original.coral_rock", x = 210, y = 0, z = 50, f = 160, scale = 1.1 },
    { id = "f_weed1", piece = "original.seaweed", x = -230, y = 0, z = -120, f = 0, solid = false },
    { id = "f_weed2", piece = "original.seaweed", x = 230, y = 0, z = -90, f = 80, solid = false },
    { id = "f_anchor", piece = "original2.anchor", x = -120, y = 0, z = 60, f = 200, scale = 0.8 },
    -- the fork: Ondra's divers' cache, a lantern on a crate
    { id = "k_crates", piece = "reef1.crate_sunk", x = -30, y = 0, z = 196, f = 10, scale = 0.98 },
    { id = "k_cyl", piece = "cipher_lab.steel_cylinders", x = 70, y = 0, z = 180, f = 0, scale = 0.55 },
    { id = "k_lamp", piece = "lights.barrel_lantern", x = -40, y = 0, z = 120, f = 0, solid = false },
    -- the west throat: the dark itself (no props in the way); the tunnel's mouth framed by kelp
    { id = "w_kelp1", piece = "original3.kelp_tall", x = -224, y = 0, z = 272, f = 0, solid = false },
    { id = "w_kelp2", piece = "original3.kelp_tall", x = -164, y = 0, z = 286, f = 90, solid = false, scale = 0.9 },
    -- the east way: the remnant's PRESSURE HATCH in a riveted collar, its pipes, red lamps
    -- (kyogre2: the item box is no longer a solid prop here - its collider kept Wes beyond the 16 u reach, the user's
    -- "can't open the item boxes": plus/ocean/OceanField stands the disc's box at the find, RoadFinds' small collider)
    { id = "k_shelf_crates", piece = "cipher_lab.metal_crates", x = 140, y = 24, z = 108, f = 0, scale = 0.5 },
    { id = "h_collar", piece = "cipher_lab.floor_clamp", x = 172, y = 0, z = 290, f = 0, solid = false, scale = 1.5 },
    { id = "h_vent", piece = "cipher_lab.floor_vent", x = 172, y = 0.3, z = 290, f = 0, solid = false, scale = 1.2 },
    { id = "h_post", piece = "cipher_lab.pipe_post_b", x = 140, y = 0, z = 270, f = 0 },
    { id = "h_lamp", piece = "lights.barrel_lantern", x = 140, y = 0, z = 262, f = 0, solid = false }, -- audit k1 (MED: the bar floated)
    { id = "h_pipe", piece = "under.pipe_bent", x = 204, y = 0, z = 262, f = 0, solid = false, scale = 0.8 },
  },
  finds = {
    { id = "trench_f1", x = 150, z = -252, item = 107, n = 1, hidden = true },   -- BIG PEARL (the lip's east corner)
    { id = "trench_f2", x = 146, z = 128, f = 270, item = 25, n = 1 },                    -- MAX REVIVE (the divers' supply shelf's box)
  },
  doors = {
    { id = "to_shelf", x = 40, y = 40, z = -296, r = 12, to = { room = "plus:lq05_shelf", entry = 2 } },
    { id = "to_grotto", x = -196, y = 0, z = 298, r = 12, to = { room = "plus:lq05_grotto", entry = 1 } },
    -- kyogre2: the PRESSURE HATCH, down into ONDRA's dome (the TIDE KEY: plus/legends/LegendKeys locks it - quests/lq05.lua)
    { id = "to_dome", x = 172, y = 0, z = 302, r = 12, to = { room = "plus:lq05_airlock", entry = 1 } },
  },
}
