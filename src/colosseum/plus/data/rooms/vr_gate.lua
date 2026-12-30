-- COLOSSEUM+ CPLUS-LEAGUE-1 room "plus:vr_gate": VICTORY ROAD 1 - THE WARDEN'S HALL (COLOSSEUM_PLUS.md 50.3). The first
-- cavern behind the VICTORY GATE in WATCHTOWER MESA's flank (R13): the rangers' carved BADGE WAY (eight plinths, one per
-- circuit badge, lit for the trainer who holds them all) climbs from the mouth to the great chamber; the east TERRACE by
-- its stair; the north tunnel sealed by a CRACKED ROCK (ROCK SMASH / the SMASH call) - the way on; a west nook with a
-- second crack (an item). Two trainers in the chamber, one on the terrace. A NEW layout (hm/HmGround `cave` +
-- league/LeagueShapes) ASSEMBLED BY REFERENCE: the Agate cave's rock and earth, the sanctuary's slabs for the carved way;
-- round 1's badge plinths and lantern posts, the desert's rock pieces, Mt. Battle's ferns. Original data only.
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40, mirror = true } -- league4: mirrored repeat (user: square tiles, no blending)
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
return {
  kind = "room",
  id = "plus:vr_gate",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD",
  densityClass = "cave",
  -- 1 = in from R13's VICTORY GATE (the south mouth); 2 = back from the BOULDER GALLERY (the north tunnel)
  entries = { { 0, 0, 236, 180 }, { 0, 0, -232, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -220, z0 = -280, x1 = 220, z1 = 260,
    wallH = 60,
    camCut = { h = 6 },
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    -- the north tunnel pinches to the cracked rock's width (ROCK SMASH is the only way on)
    walls = { { -70, -228, -13, -200, 70 }, { 13, -228, 70, -200, 70 } },
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = SLAB },
    clear = { 0.012, 0.012, 0.02 },
    light = { amb = { 0.36, 0.34, 0.36 }, inf = { { 0.1, 0.95, 0.3, 0.52, 0.5, 0.5 } },
      pts = { { 0, 50, 140, 1.0, 0.78, 0.5, k = { 1, 0.005, 0.00015 } }, { 0, 60, -40, 0.9, 0.75, 0.55, k = { 1, 0.004, 0.0001 } }, { 130, 50, 60, 0.8, 0.7, 0.5, k = { 1, 0.006, 0.0002 } } } },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 } },
      faces = { inset = 1, peaks = 6, tint = { 176, 166, 160 } }, scree = { n = 4, r = 7, h = 5 },
      hall = { rim = { w = 120, s = "wall", face = "wall", tint = { 150, 140, 134 } }, apron = { depth = 480, hold = 0.55, s = "floor", tint = { 140, 128, 116 } } }, -- (the way out: the floor carried past the porch into the dark, no void in the wide frame)
      surfaces = { moss = MOSS, slab = SLAB },
      patches = { { x = 0, z = 130, r = 46, s = "slab", tint = { 210, 204, 196 } }, { x = -10, z = 60, r = 40, s = "slab", tint = { 210, 204, 196 } },
        { x = -150, z = -30, r = 34, s = "moss", tint = { 150, 166, 140 } }, { x = 150, z = -120, r = 30, s = "moss", tint = { 150, 166, 140 } } },
      relief = { seed = 501, noise = { amp = 1.6, scale = 34 }, flat = { { 0, 140, 60 }, { 0, -30, 70 }, { 130, 60, 60 } }, shade = { k = 0.45 } } },
  },
  fx = { haze = { 0.14, 0.12, 0.1, 0.08 } },
  look = {
    dust = { rate = 14, x0 = -220, z0 = -280, x1 = 220, z1 = 260, h = 110, c = { 1.0, 0.92, 0.78 }, a = 0.4, wind = 0.3 },
    pools = { { 0, 150, 50, c = { 1.0, 0.85, 0.55 }, a = 0.22 }, { 0, -30, 70, c = { 1.0, 0.85, 0.6 }, a = 0.12 } },
    grade = { 0.98, 0.95, 0.92, 0.05, vignette = 0.4 },
  },
  zones = { { id = "vr_gate_wild", x = 0, y = 0, z = -60, w = 170, d = 140, h = 40, table = "league.vr1", rate = 0.08 } },
  obstacles = {
    { id = "vg_crack_n", kind = "crack", x = 0, y = 0, z = -214, f = 0 },          -- the way on (ROCK SMASH / SMASH)
    { id = "vg_crack_w", kind = "crack", x = -160, y = 0, z = -40, f = 90 },        -- the west nook (an item behind it)
    { id = "vg_sign", kind = "sign", x = 40, y = 0, z = 222, f = 0, look = "league.vg_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "vg_ace_m", char = 7, x = -40, y = 0, z = 50, f = 90, trainer = "league.vr_ace_dorian", sight = 70, name = "league.vr_ace_dorian_name" },
    { id = "vg_ace_f", char = 20, x = 40, y = 0, z = -110, f = 270, trainer = "league.vr_ace_imara", sight = 70, name = "league.vr_ace_imara_name" },
    { id = "vg_hiker", char = 12, x = 112, y = 18, z = 64, f = 270, trainer = "league.vr_hiker_brann", sight = 60, name = "league.vr_hiker_brann_name" },
  },
  triggers = {
    { id = "vg_way_look", x = 0, y = 0, z = 176, w = 40, d = 12, script = "league.badge_way", uxHint = { icon = "look", spent = { flag = "league.way_seen" } } },
  },
  props = {
    -- the BADGE WAY: eight plinths, four a side, the carved slab way between them
    { id = "vg_plinth1", piece = "original.badge_plinth", x = -44, y = 0, z = 200, f = 90 },
    { id = "vg_plinth2", piece = "original.badge_plinth", x = 44, y = 0, z = 200, f = 270 },
    { id = "vg_plinth3", piece = "original.badge_plinth", x = -44, y = 0, z = 160, f = 90 },
    { id = "vg_plinth4", piece = "original.badge_plinth", x = 44, y = 0, z = 160, f = 270 },
    { id = "vg_plinth5", piece = "original.badge_plinth", x = -44, y = 0, z = 120, f = 90 },
    { id = "vg_plinth6", piece = "original.badge_plinth", x = 44, y = 0, z = 120, f = 270 },
    { id = "vg_plinth7", piece = "original.badge_plinth", x = -44, y = 0, z = 80, f = 90 },
    { id = "vg_plinth8", piece = "original.badge_plinth", x = 44, y = 0, z = 80, f = 270 },
    { id = "vg_lan1", piece = "original3.lantern_post", x = -26, y = 0, z = 246, f = 0, solid = false },
    { id = "vg_lan2", piece = "original3.lantern_post", x = 26, y = 0, z = 246, f = 0, solid = false },
    { id = "vg_lan3", piece = "original3.lantern_post", x = -40, y = 0, z = 40, f = 0, solid = false },
    { id = "vg_lan4", piece = "original3.lantern_post", x = 40, y = 0, z = 40, f = 0, solid = false },
    -- the great chamber: standing rock, old ranger crates, ferns, the north tunnel's frame of rock
    { id = "vg_col1", piece = "original3.ruin_column", x = -40, y = 0, z = -150, f = 0, scale = 1.2 },
    { id = "vg_col2", piece = "original3.ruin_column", x = 70, y = 0, z = -20, f = 30, scale = 1.1 },
    { id = "vg_rock1", piece = "desert.rock_cluster", x = -90, y = 0, z = -170, f = 20, scale = 0.8 },
    { id = "vg_rock2", piece = "desert.rock_cluster", x = 100, y = 0, z = -180, f = 200, scale = 0.8 },
    { id = "vg_pair1", piece = "desert.rock_pair_low", x = 0, y = 0, z = -60, f = 40, scale = 0.7 },
    { id = "vg_crates", piece = "interiors.crate_stack_small", x = 150, y = 18, z = 30, f = 15, scale = 0.7 },
    { id = "vg_moss1", piece = "relic_forest.rock_moss_a", x = -140, y = 0, z = 60, f = 0, scale = 0.8 },
    { id = "vg_moss2", piece = "relic_forest.rock_moss_b", x = 160, y = 0, z = -140, f = 90, scale = 0.8 },
    { id = "vg_shard1", piece = "desert.rock_shards", x = 40, y = 0, z = -200, f = 0, scale = 0.6, solid = false },
    { id = "vg_shard2", piece = "desert.rock_shards", x = -150, y = 0, z = -60, f = 60, scale = 0.6, solid = false },
    { id = "vg_fern1", piece = "mt_battle.fern_a", x = -80, y = 0, z = 210, f = 0, solid = false },
    { id = "vg_fern2", piece = "mt_battle.fern_b", x = 82, y = 0, z = 214, f = 120, solid = false },
    { id = "vg_fern3", piece = "mt_battle.fern_cluster_a", x = -110, y = 0, z = 20, f = 0, solid = false },
    { id = "vg_fern4", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = -60, f = 40, solid = false },
    { id = "vg_sprout1", piece = "mt_battle.sprout", x = 30, y = 0, z = 100, f = 0, solid = false },
    { id = "vg_sprout2", piece = "mt_battle.sprout", x = -36, y = 0, z = -150, f = 60, solid = false },
    { id = "vg_hang1", piece = "agate.root_hanging", x = -40, y = 58, z = 20, f = 0, scale = 1.4, solid = false },
    { id = "vg_hang2", piece = "agate.root_hanging", x = 60, y = 58, z = -140, f = 90, scale = 1.3, solid = false },
  },
  finds = {
    { id = "vg_f1", x = -184, z = -40, item = 2, n = 1 },                      -- ULTRA BALL (behind the west crack)
    { id = "vg_f2", x = 150, y = 18, z = 90, item = 19, n = 1 },               -- FULL RESTORE (the terrace)
    { id = "vg_f3", x = -84, z = 162, item = 110, n = 1, hidden = true },     -- NUGGET (the south-west nook)
  },
  doors = {
    { id = "vg_out", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:road_r13", entry = 1 } },
    { id = "vg_to_gallery", x = 0, y = 0, z = -262, r = 10, to = { room = "plus:vr_gallery", entry = 1 } },
  },
}
