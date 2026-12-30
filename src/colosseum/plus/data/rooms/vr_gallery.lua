-- COLOSSEUM+ CPLUS-LEAGUE-1 room "plus:vr_gallery": VICTORY ROAD 2 - THE BOULDER GALLERY (COLOSSEUM_PLUS.md 50.3). A long
-- gallery bending west under WATCHTOWER MESA. P1: where the rock pinches, a CREVICE of two cells splits the way - two
-- boulders south of it (STRENGTH / the HAUL call) fill it; P2: the NORTH LEDGE (24 u) holds the way on, its stair broken
-- away - a third boulder past the crevice wedges into the broken-stair slot and becomes the step. An east bay with the
-- gallery's find; three trainers. A NEW layout (hm/HmGround `cave` + league/LeagueShapes) ASSEMBLED BY REFERENCE (the
-- Agate cave's rock, Mt. Battle's ferns, the desert's rock pieces, round 1's lantern posts). Original data only.
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40, mirror = true } -- league4: mirrored repeat (user: square tiles, no blending)
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
return {
  kind = "room",
  id = "plus:vr_gallery",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - BOULDER GALLERY",
  densityClass = "cave",
  -- 1 = in from the WARDEN'S HALL (south); 2 = back from the BLIND DEEP (on the north ledge)
  entries = { { 0, 0, 236, 180 }, { 0, 24, -250, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -240, z0 = -300, x1 = 240, z1 = 260,
    wallH = 60,
    camCut = { h = 6 },
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    -- the pinch either side of the crevice (so the two cells are the whole width of the way)
    walls = { { -120, 28, -54, 52, 60 }, { -6, 28, 60, 52, 60 } },
    dress = { floor = EARTH, wall = ROCK, trim = ROCK },
    clear = { 0.012, 0.012, 0.02 },
    light = { amb = { 0.34, 0.33, 0.36 }, inf = { { 0.1, 0.95, 0.3, 0.5, 0.48, 0.5 } },
      pts = { { 0, 50, 150, 1.0, 0.78, 0.5, k = { 1, 0.005, 0.00015 } }, { -40, 60, -100, 0.9, 0.75, 0.55, k = { 1, 0.004, 0.0001 } } } },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 } },
      faces = { inset = 1, peaks = 6, tint = { 170, 162, 158 } }, scree = { n = 4, r = 7, h = 5 },
      hall = { rim = { w = 120, s = "wall", face = "wall", tint = { 150, 140, 134 } }, apron = { depth = 480, hold = 0.55, s = "floor", tint = { 140, 128, 116 } } }, -- (the way out: the floor carried past the porch into the dark, no void in the wide frame)
      surfaces = { moss = MOSS },
      patches = { { x = 110, z = 120, r = 34, s = "moss", tint = { 150, 166, 140 } }, { x = -120, z = -80, r = 36, s = "moss", tint = { 150, 166, 140 } } },
      relief = { seed = 502, noise = { amp = 1.4, scale = 30 }, flat = { { -30, 90, 70 }, { -40, -120, 80 }, { -30, 40, 40 } }, shade = { k = 0.45 } } },
  },
  fx = { haze = { 0.14, 0.12, 0.1, 0.08 } },
  look = {
    dust = { rate = 14, x0 = -240, z0 = -300, x1 = 240, z1 = 260, h = 110, c = { 1.0, 0.92, 0.78 }, a = 0.4, wind = 0.3 },
    pools = { { 0, 160, 46, c = { 1.0, 0.85, 0.55 }, a = 0.2 }, { -40, -120, 60, c = { 1.0, 0.85, 0.6 }, a = 0.12 } },
    grade = { 0.98, 0.95, 0.92, 0.05, vignette = 0.4 },
  },
  zones = { { id = "vr_gallery_wild", x = -40, y = 0, z = -60, w = 160, d = 120, h = 40, table = "league.vr2", rate = 0.08 } },
  obstacles = {
    { id = "vy_gap", kind = "crevice", x = -30, y = 0, z = 40, w = 48, d = 24, look = "str34.siding_crevice_look" },
    { id = "vy_b1", kind = "boulder", x = -42, y = 0, z = 112, look = "str34.boulder_look" },
    -- league2 (played): b2 staggered a cell south of b1 (no longer touching); b3 / the slot on one 24 u line from b3's
    -- start, the slot 12 u clear of the ledge face (z -168): at -158 the boulder's 10.5 u body met the ledge and the
    -- game refused the last push ("boulder vy_b3 blocked") - the push lands exactly on the slot (Strength34.landed: 3 u)
    { id = "vy_b2", kind = "boulder", x = -18, y = 0, z = 136, look = "str34.boulder_look" },
    { id = "vy_b3", kind = "boulder", x = -40, y = 0, z = -108, look = "str34.boulder_look" },
    { id = "vy_slot", kind = "stepslot", x = -40, y = 0, z = -156, h = 24, f = 180, look = "str34.step_look" },
  },
  npcs = {
    { id = "vy_ace_m", char = 7, x = 60, y = 0, z = 186, f = 180, trainer = "league.vr_ace_teodor", sight = 60, name = "league.vr_ace_teodor_name" },
    { id = "vy_belt", char = 27, x = 90, y = 0, z = 122, f = 270, trainer = "league.vr_belt_kasimir", sight = 70, name = "league.vr_belt_kasimir_name" },
    { id = "vy_ace_f", char = 20, x = -75, y = 0, z = 140, f = 90, trainer = "league.vr_ace_lucienne", sight = 70, name = "league.vr_ace_lucienne_name" },
  },
  props = {
    { id = "vy_lan1", piece = "original3.lantern_post", x = -26, y = 0, z = 246, f = 0, solid = false },
    { id = "vy_lan2", piece = "original3.lantern_post", x = 26, y = 0, z = 246, f = 0, solid = false },
    { id = "vy_lan3", piece = "original3.lantern_post", x = -26, y = 24, z = -270, f = 0, solid = false },
    { id = "vy_lan4", piece = "original3.lantern_post", x = 26, y = 24, z = -270, f = 0, solid = false },
    { id = "vy_col1", piece = "original3.ruin_column", x = 120, y = 0, z = -150, f = 0, scale = 1.1 },
    { id = "vy_col2", piece = "original3.ruin_column", x = -150, y = 0, z = 160, f = 20, scale = 1.2 },
    { id = "vy_rock1", piece = "desert.rock_cluster", x = 150, y = 0, z = 60, f = 30, scale = 0.8 },
    { id = "vy_rock2", piece = "desert.rock_cluster", x = -170, y = 0, z = -150, f = 200, scale = 0.8 },
    { id = "vy_rock3", piece = "desert.rock_cluster", x = 150, y = 24, z = -240, f = 100, scale = 0.7 },
    { id = "vy_pair1", piece = "desert.rock_pair_low", x = 30, y = 0, z = -60, f = 40, scale = 0.7 },
    { id = "vy_crates", piece = "interiors.crate_stack_small", x = 170, y = 0, z = 100, f = 15, scale = 0.7 },
    { id = "vy_moss1", piece = "relic_forest.rock_moss_a", x = -120, y = 0, z = 90, f = 0, scale = 0.8 },
    { id = "vy_moss2", piece = "relic_forest.rock_moss_b", x = 80, y = 0, z = -120, f = 90, scale = 0.8 },
    { id = "vy_shard1", piece = "desert.rock_shards", x = 40, y = 0, z = 80, f = 0, scale = 0.6, solid = false },
    { id = "vy_shard2", piece = "desert.rock_shards", x = -100, y = 0, z = 10, f = 60, scale = 0.6, solid = false },
    { id = "vy_fern1", piece = "mt_battle.fern_a", x = -70, y = 0, z = 200, f = 0, solid = false },
    { id = "vy_fern2", piece = "mt_battle.fern_b", x = 70, y = 0, z = 210, f = 120, solid = false },
    { id = "vy_fern3", piece = "mt_battle.fern_cluster_a", x = -140, y = 0, z = -100, f = 0, solid = false },
    { id = "vy_fern4", piece = "mt_battle.fern_cluster_b", x = 60, y = 0, z = -20, f = 40, solid = false },
    { id = "vy_sprout1", piece = "mt_battle.sprout", x = 10, y = 0, z = 140, f = 0, solid = false },
    { id = "vy_sprout2", piece = "mt_battle.sprout", x = -80, y = 24, z = -230, f = 60, solid = false },
    { id = "vy_hang1", piece = "agate.root_hanging", x = -40, y = 58, z = 80, f = 0, scale = 1.4, solid = false },
    { id = "vy_hang2", piece = "agate.root_hanging", x = 40, y = 58, z = -160, f = 90, scale = 1.3, solid = false },
  },
  finds = {
    { id = "vy_f1", x = 180, z = 76, item = 25, n = 1 },                       -- MAX REVIVE (the east bay)
    { id = "vy_f2", x = 60, y = 24, z = -250, item = 69, n = 1, hidden = true }, -- PP UP (up on the ledge)
  },
  doors = {
    { id = "vy_out", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:vr_gate", entry = 2 } },
    { id = "vy_to_deep", x = 0, y = 24, z = -282, r = 10, to = { room = "plus:vr_deep", entry = 1 } },
  },
}
