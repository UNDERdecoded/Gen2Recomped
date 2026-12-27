-- COLOSSEUM+ CPLUS-LEAGUE-1 room "plus:vr_deep": VICTORY ROAD 3 - THE BLIND DEEP (COLOSSEUM_PLUS.md 50.3). A black cavern
-- (hm/HmObstacles `dark`: FLASH, or the rangers' LIGHT call, opens it) with three pools of old lamp light. The rangers'
-- SHORING WINCH stands dead (a ranger `relay`: SPARK, or a party POKeMON with an electric move, powers it) - powered, it
-- lifts the CAGE GATE across the north passage. Beyond it the rangers' crew is still shoring the way down to the
-- UNDERLAKE (VR 4 - the next round; the timber shoring is a closed gate until then). Two trainers in the dark.
-- A NEW layout (hm/HmGround `cave` + league/LeagueShapes) ASSEMBLED BY REFERENCE (the Agate cave's rock; the Cipher lab's
-- generator as the winch's motor; round 1's lantern posts; the freight line's crag wall as the shoring). Original data only.
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40, mirror = true } -- league4: mirrored repeat (user: square tiles, no blending)
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local WINCH = { flag = "league.vd_winch" }
return {
  kind = "room",
  id = "plus:vr_deep",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - BLIND DEEP",
  densityClass = "cave",
  -- 1 = in from the BOULDER GALLERY (south)
  entries = { { 0, 0, 236, 180 }, { 0, 0, -246, 0 } }, -- league3: 2 = back up from the UNDERLAKE (south of the open shoring)
  dark = { radius = 22, flash = 300, pools = { { 0, 230, 30 }, { 62, -20, 26 }, { -20, -215, 26 } } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -230, z0 = -300, x1 = 230, z1 = 260,
    wallH = 60,
    camCut = { h = 6 },
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    -- the north passage pinches to the cage gate's width
    walls = { { -100, -198, -60, -182, 60 }, { 48, -198, 100, -182, 60 } },
    dress = { floor = EARTH, wall = ROCK, trim = ROCK },
    clear = { 0.006, 0.006, 0.01 },
    light = { amb = { 0.3, 0.3, 0.34 }, inf = { { 0.1, 0.95, 0.3, 0.45, 0.45, 0.5 } } },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 30, clear = { 0 } },
      faces = { inset = 1, peaks = 6, tint = { 160, 156, 160 } }, scree = { n = 4, r = 7, h = 5 },
      hall = { rim = { w = 120, s = "wall", face = "wall", tint = { 150, 140, 134 } }, apron = { depth = 480, hold = 0.55, s = "floor", tint = { 140, 128, 116 } } }, -- (the way out: the floor carried past the porch into the dark, no void in the wide frame)
      surfaces = { moss = MOSS },
      patches = { { x = -120, z = 100, r = 34, s = "moss", tint = { 140, 156, 136 } }, { x = 120, z = -120, r = 30, s = "moss", tint = { 140, 156, 136 } } },
      relief = { seed = 503, noise = { amp = 1.8, scale = 32 }, flat = { { 40, 60, 80 }, { -50, -100, 80 }, { 80, -40, 30 } }, shade = { k = 0.45 } } },
  },
  fx = { haze = { 0.08, 0.08, 0.1, 0.1 } },
  look = {
    dust = { rate = 10, x0 = -230, z0 = -300, x1 = 230, z1 = 260, h = 110, c = { 0.9, 0.9, 1.0 }, a = 0.3, wind = 0.2 },
    glows = {
      { 62, 22, -20, 10, c = { 1.0, 0.3, 0.2 }, a = 0.4, pulse = 5, when = { flag = "league.vd_winch", is = false } }, -- the winch's dead lamp ...
      { 62, 22, -20, 10, c = { 0.4, 1.0, 0.5 }, a = 0.45, when = WINCH },                                               -- ... green once powered
    },
    grade = { 0.94, 0.95, 1.0, 0.05, vignette = 0.45 },
  },
  zones = { { id = "vr_deep_wild", x = 20, y = 0, z = 20, w = 170, d = 150, h = 40, table = "league.vr3", rate = 0.08 } },
  obstacles = {
    { id = "vd_winch", kind = "relay", x = 70, y = 0, z = -20, f = 270, r = 12, piece = "jump1.winch", scale = 0.7, flag = "league.vd_winch", look = "league.vd_winch_look" }, -- league3: a real timber winch (was the lab generator + a cable reel standing off it)
    { id = "vd_cage", kind = "gate", x = -6, y = 0, z = -190, w = 108, d = 8, look = "league.vd_cage_look", when = WINCH, piece = "camp1.gate", scale = 1.0 },
    { id = "vd_shoring", kind = "gate", x = 0, y = 0, z = -268, w = 70, d = 8, look = "league.vd_shoring_look", when = { flag = "league.vr_part2" }, piece = "league3.shoring_boards", scale = 1.0 }, -- league3: the lagging + braces (an original model; was a flat crag wall) - sinks away when the crew opens it
  },
  npcs = {
    { id = "vd_psy", char = 47, x = -70, y = 0, z = -150, f = 90, trainer = "league.vr_psy_ilse", sight = 60, name = "league.vr_psy_ilse_name" },
    { id = "vd_ace", char = 7, x = 100, y = 0, z = 60, f = 270, trainer = "league.vr_ace_rowan", sight = 60, name = "league.vr_ace_rowan_name" },
    { id = "vd_crew", char = 12, x = -50, y = 0, z = -236, f = 90, talk = "league.vd_crew", name = "league.vd_crew_name" },
  },
  props = {
    { id = "vd_lan1", piece = "original3.lantern_post", x = -26, y = 0, z = 246, f = 0, solid = false },
    { id = "vd_lan2", piece = "original3.lantern_post", x = 26, y = 0, z = 246, f = 0, solid = false },
    { id = "vd_lan3", piece = "original3.lantern_post", x = 40, y = 0, z = -226, f = 0, solid = false },
    { id = "vd_shoring_frame", piece = "league3.shoring_frame", x = 0, y = 0, z = -268, f = 0, solid = false }, -- league3: the shoring set (posts, cap beam) stays when the way opens
    { id = "vd_crates", piece = "interiors.crate_stack_small", x = 50, y = 0, z = -250, f = 15, scale = 0.7 },
    { id = "vd_col1", piece = "original3.ruin_column", x = -130, y = 0, z = 60, f = 0, scale = 1.2 },
    { id = "vd_col2", piece = "original3.ruin_column", x = 150, y = 0, z = 10, f = 30, scale = 1.1 },
    { id = "vd_rock1", piece = "desert.rock_cluster", x = -150, y = 0, z = -150, f = 20, scale = 0.8 },
    { id = "vd_rock2", piece = "desert.rock_cluster", x = 140, y = 0, z = 170, f = 200, scale = 0.8 },
    { id = "vd_pair1", piece = "desert.rock_pair_low", x = 0, y = 0, z = -10, f = 40, scale = 0.7 },
    { id = "vd_moss1", piece = "relic_forest.rock_moss_a", x = -110, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "vd_moss2", piece = "relic_forest.rock_moss_b", x = 120, y = 0, z = -130, f = 90, scale = 0.8 },
    { id = "vd_shard1", piece = "desert.rock_shards", x = 20, y = 0, z = 140, f = 0, scale = 0.6, solid = false },
    { id = "vd_shard2", piece = "desert.rock_shards", x = -60, y = 0, z = -150, f = 60, scale = 0.6, solid = false },
    { id = "vd_fern1", piece = "mt_battle.fern_cluster_a", x = -90, y = 0, z = 40, f = 0, solid = false },
    { id = "vd_fern2", piece = "mt_battle.fern_cluster_b", x = 110, y = 0, z = 40, f = 40, solid = false },
    { id = "vd_hang1", piece = "agate.root_hanging", x = 30, y = 58, z = 60, f = 0, scale = 1.4, solid = false },
    { id = "vd_hang2", piece = "agate.root_hanging", x = -30, y = 58, z = -80, f = 90, scale = 1.3, solid = false },
  },
  finds = {
    { id = "vd_f1", x = -86, z = 40, item = 21, n = 2 },                        -- HYPER POTION x2 (the west nook)
    { id = "vd_f2", x = -126, z = -62, item = 71, n = 1, hidden = true },          -- PP MAX (the east nook)
  },
  doors = {
    { id = "vd_out", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:vr_gallery", entry = 2 } },
    { id = "vd_down", x = 0, y = 0, z = -290, r = 10, to = { room = "plus:vr_lake", entry = 1 }, when = { flag = "league.vr_part2" } }, -- league3: past the open shoring, down to the UNDERLAKE
  },
}
