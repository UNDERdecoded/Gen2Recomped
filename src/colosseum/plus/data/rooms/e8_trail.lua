-- COLOSSEUM+ LEGENDS round 14 room "plus:e8_trail": THE STAR TRAIL - the old survey path down WATCHTOWER MESA's back to
-- STARFALL BASIN (COLOSSEUM_PLUS.md 9 #18 / 15.3 R13's "the meteor scar", chapter E8 "Star Watch"). In from the observatory
-- grounds (plus:e8_grounds, the trail's head), out to the basin's rim (plus:e8_basin). A NEW outdoor layout (hm/HmGround
-- `canyon`, shaped by legends/LegendShape: the trail winds between sandstone flanks and scree, a raised SCREE SHELF on the
-- west with its steps, a gully where the ROCKSLIDE came down) ASSEMBLED BY REFERENCE: Phenac's desert sand, Pyrite's rock
-- tinted to sandstone, the disc's desert rocks / hoodoos / ledges; ORIGINAL: the cliff segments (library_l10), a survey
-- SIGHTING STONE and a fallen METEORITE (library_l14).
-- The way: the trail's head -> the switchbacks -> the ROCKSLIDE (TYPE PUZZLE ROCK `rubble`: a ROCK type shoulders it
-- aside; the RANGERS' loan otherwise) -> SIGNALS HAND DOV (Shadow MR. MIME) -> on down to the basin. SQ66's second lens
-- on the scree shelf.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local ASKED = { flag = "e8.asked" }
return {
  kind = "room",
  id = "plus:e8_trail",
  base = "M1_houseA_1F",
  title = "THE STAR TRAIL",
  -- 1 = down from the observatory grounds (south); 2 = back up from the basin (north)
  entries = { { 0, 0, 236, 180 }, { 20, 0, -276, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -320, x1 = 200, z1 = 280,
    camCut = { h = 12 },
    blocks = { { -200, 258, 200, 280 } },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { doorways = { { x = 20, z = -322, y = 0, f = 0, kind = "rock", w = 28, h = 32, depth = 20 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 206, 180, 146 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 170, 132, 104 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 250 }, { -60, 170 }, { -110, 90 }, { -50, 0 }, { 60, -50 }, { 110, -130 }, { 50, -210 }, { 20, -290 } }, w = 18, lift = 1.0, tint = { 196, 168, 132 } },
      },
      relief = { seed = 142, noise = { amp = 1.8, scale = 40 }, trails = 1.0,
        mounds = { { 130, 160, 40, 34, 12, 10 }, { -160, -160, 36, 40, 12, 0 }, { 160, 40, 30, 30, 9, 0 } },
        flat = { { 0, 236, 24 }, { 20, -276, 24 }, { 10, -30, 26 }, { 110, -130, 22 } },
        shade = { k = 0.35 } } },
    clear = { 0.72, 0.62, 0.52 },
    light = { amb = { 0.6, 0.54, 0.48 }, inf = { { 0.35, 0.85, 0.35, 0.96, 0.86, 0.72 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, dirt = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.9, 0.78, 0.64, 0.06 } },
  look = {
    pools = { { 10, -30, 30, c = { 1.0, 0.8, 0.55 }, a = 0.12 } },
    birds = { { 0, 0, 200, 220, n = 3, speed = 0.24, c = { 52, 40, 36 } } },
    dust = { rate = 12, x0 = -200, z0 = -320, x1 = 200, z1 = 280, h = 30, c = { 1.0, 0.88, 0.7 }, a = 0.45, wind = 8 },
    mist = { { 0, -260, 110, c = { 0.9, 0.78, 0.62 }, a = 0.1 } },
    grade = { 1.0, 0.88, 0.72, 0.05, vignette = 0.24 },
  },
  obstacles = {
    -- the ROCKSLIDE across the trail (TYPE PUZZLE ROCK; the RANGERS' loan otherwise - no soft-lock)
    { id = "e8_rubble", kind = "type", thing = "rubble", x = 10, y = 0, z = -30, f = 64, w = 50, d = 16, flag = "e8.rubble",
      look = "e8.rubble_look", hint = "e8.rubble_hint", solvedLine = "e8.rubble_solved", doneLook = "e8.rubble_done" },
    { id = "trail_sign", kind = "sign", x = 40, y = 0, z = 210, f = 0, look = "e8.trail_sign2", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e8_dov", char = 41, x = 104, y = 0, z = -150, f = 0, trainer = "e8.dov", sight = 60, name = "e8.dov_name", when = ASKED },
  },
  triggers = {
    { id = "e8_trail_in", x = 0, y = 0, z = 220, w = 40, d = 14, script = "e8.trail_in", when = ASKED },
    { id = "sq66_lens2", x = -160, y = 0, z = 40, w = 14, d = 12, script = "sq66.l2", when = { flag = "sq66.asked" }, uxHint = { icon = "item", spent = { flag = "sq66.l2" } } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = -40, y = -1.4, z = 231, f = 240, scale = 1.10, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = 2, y = 0, z = 168, f = 180, scale = 0.97, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = 47, y = -1.4, z = 187, f = 105, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = -60, y = -0.8, z = 204, f = 165, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = -87, y = 0, z = 168, f = 60, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = 120, y = 8.9, z = 168, f = 270, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 256, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 256, f = 0, solid = false }, -- polishD way-out marker
    { id = "tw_w0", piece = "legends.mesa_wall", x = -196, y = 0, z = 200, f = 90, scale = 1.0, solid = false },
    { id = "tw_w1", piece = "legends.mesa_wall", x = -196, y = 0, z = -60, f = 90, scale = 1.0, solid = false },
    { id = "te_w0", piece = "legends.mesa_wall", x = 196, y = 0, z = 0, f = 270, scale = 1.0, solid = false },
    { id = "te_w1", piece = "legends.mesa_wall", x = 196, y = 0, z = -200, f = 270, scale = 1.0, solid = false },
    { id = "tn_w0", piece = "legends.mesa_wall", x = -120, y = 0, z = -314, f = 0, scale = 1.0, solid = false },
    { id = "tn_w1", piece = "legends.mesa_wall", x = 140, y = 0, z = -314, f = 0, scale = 1.0, solid = false },
    { id = "t_spur1", piece = "legends.mesa_spur", x = 70, y = 0, z = 120, f = 200, scale = 0.9 },
    { id = "t_spur2", piece = "legends.mesa_spur", x = -90, y = 0, z = -120, f = 30, scale = 0.8 },
    { id = "t_hoodoo", piece = "desert.hoodoo_b", x = 150, y = 0, z = 210, f = 0 },
    { id = "t_ledge", piece = "desert.rock_ledge", x = -170, y = 0, z = -230, f = 90, scale = 0.6 },
    { id = "t_stone", piece = "legends.sighting_stone", x = -30, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "t_meteor", piece = "legends.meteorite", x = 150, y = 0, z = -40, f = 30, scale = 0.8 },
    { id = "t_rock1", piece = "desert.rock_cluster", x = -150, y = 0, z = 150, f = 0 },
    { id = "t_rock2", piece = "desert.rock_flat_a", x = 60, y = 0, z = 40, f = 0 },
    { id = "t_rock3", piece = "desert.rock_pair_tall", x = 150, y = 0, z = -230, f = 0 },
    { id = "t_rock4", piece = "desert.rock_trio", x = -100, y = 0, z = -40, f = 0 },
    { id = "t_shard1", piece = "desert.rock_shards", x = -20, y = 0, z = -60, f = 0, solid = false },
    { id = "t_shard2", piece = "desert.rock_shards", x = 40, y = 0, z = -6, f = 60, solid = false },
    { id = "t_shrub1", piece = "original.desert_shrub", x = -40, y = 0, z = 100, f = 0, solid = false },
    { id = "t_shrub2", piece = "original.desert_shrub", x = 90, y = 0, z = -190, f = 0, solid = false },
    { id = "t_grass1", piece = "original3.dry_grass", x = 30, y = 0, z = 150, f = 0, solid = false },
    { id = "t_grass2", piece = "original3.dry_grass", x = -130, y = 0, z = 20, f = 0, solid = false },
    { id = "t_cact", piece = "original3.cactus_barrel", x = 140, y = 0, z = -90, f = 0, solid = false },
    { id = "t_bones", piece = "original3.bones", x = -70, y = 0, z = -150, f = 40, scale = 0.6, solid = false },
    { id = "t_post", piece = "original.road_gate_post", x = -26, y = 0, z = -290, f = 0 },
  },
  doors = {
    { id = "trail_out", x = 0, y = 0, z = 262, r = 12, to = { room = "plus:e8_grounds", entry = 2 } },
    { id = "to_basin", x = 20, y = 0, z = -304, r = 12, to = { room = "plus:e8_basin", entry = 1 } },
  },
  finds = {
    { id = "e8_find_shelf", x = -176, y = 0, z = 70, item = 109, n = 1 },                 -- STAR PIECE on the scree shelf
    { id = "e8_find_gully", x = 136, y = 0, z = -126, item = 21, n = 1, hidden = true },  -- HYPER POTION in the gully (hidden)
  },
  zones = { { id = "e8_trail_wild", x = -100, y = 0, z = 100, w = 60, d = 80, h = 30, table = "dex_roads.r13_sand", night = "dex_roads.r13_night", rate = 0.035 } },
}
