-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_gale": HIGHMESA SPIRE, floor 3 - THE GALE BRIDGES (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The elders' second trial, outside on the Spire's flank: stone SPANS leap between rock teeth over a
-- sea of cloud. A NEW outdoor layout (hm/HmGround `canyon`): the piers and spans are raised LEVELS (8 u) whose edges hold Wes
-- as he walks; below them the CLOUD (plus/spire/SpireLook: an opaque sheet with drifting puffs over the floor, the cloud sea
-- beyond), THE SPIRE's flank to the north (SpireLook column). Pieces by reference: Pyrite's red rock for the teeth, the
-- desert kit's tall rocks for the BAFFLES, the Under's plates on the spans.
-- PUZZLE 2 (plus/spire/SpireRules gale, plus/spire/SpireField): each SPAN has its own wind (S1 from the west, S2 from the
-- north, S3 from the east) on a 5 s cycle - CALM 2.8 s, the PENNANTS SNAP 0.6 s, the GUST 1.6 s - out of step with each other.
-- A gust pushes Wes across the span (55 u/s; a full gust carries him 88 u - the spans are 32 u wide) unless he stands in a
-- BAFFLE's lee; a LIGHT lead braces him (x0.35: 31 u - the windward rail holds), a RADIANT lead more (x0.15: 13 u). Off the
-- edge = the crew's catch net under the cloud: back on the last pier, a scrape - never a soft-lock.
--   * LIEUTENANT HESTA on the middle pier (sight; + Shadow CROBAT).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local H = 8
return {
  kind = "room",
  id = "plus:lq09_gale",
  base = "M1_houseA_1F",
  title = "HIGHMESA SPIRE - GALE BRIDGES",
  -- 1 = up from the UPDRAFT WELL (the south pier); 2 = back down from the VEILED STAIR (the north pier)
  entries = { { -160, H, 196, 180 }, { 160, H, -282, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -240, z0 = -320, x1 = 240, z1 = 240,
    wallH = 4,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = PLATE },
    plates = { { -176, -16, -144, 136, 0.55 }, { -96, -66, 104, -34, 0.55 }, { 144, -244, 176, -104, 0.55 } },   -- the spans' deck plates
    levels = {
      { -226, 136, -96, 228, H },     -- SP  the south pier (the well's stair comes out here)
      { -176, -16, -144, 136, H },    -- S1  the first span (north)
      { -226, -86, -96, -16, H },     -- P1  the west pier
      { -96, -66, 104, -34, H },      -- S2  the second span (east)
      { 104, -106, 226, -14, H },     -- P2  the middle pier (HESTA)
      { 144, -244, 176, -106, H },    -- S3  the third span (north)
      { 92, -316, 234, -244, H },     -- NP  the north pier (the Spire's lee)
    },
    polish = { doorways = { { x = 160, z = -320, y = 8, f = 0, kind = "rock", w = 26, h = 30, depth = 12 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       faces = false, edge = { h = 2, s = "wall", cap = "trim", face = "wall", drop = 6, clear = { 0 } } },
    clear = { 0.6, 0.74, 0.94 },
    light = { amb = { 0.68, 0.68, 0.7 }, inf = { { 0.3, 0.86, 0.42, 1.0, 0.96, 0.88 } } },
  },
  fx = { haze = { 0.88, 0.92, 1.0, 0.05 } },
  look = {
    cam = { dist = 300, pitch = 0.86 },
    birds = { { 0, -100, 160, 200, n = 4, speed = 0.3, c = { 60, 50, 46 } } },
    dust = { rate = 20, x0 = -230, z0 = -310, x1 = 230, z1 = 230, h = 40, c = { 1, 1, 1 }, a = 0.4, wind = 18 },
    pools = { { -160, 180, 50, c = { 1.0, 0.95, 0.85 }, a = 0.14 }, { 160, -60, 50, c = { 1.0, 0.95, 0.85 }, a = 0.14 } },
    grade = { 1.0, 0.98, 0.96, 0.04, vignette = 0.18 },
  },
  lava = { ns = "lq09" },
  spire = {
    gale = {
      spans = {
        { id = "s1", x0 = -176, z0 = -16, x1 = -144, z1 = 136, wind = "east", period = 5.0, calm = 2.8, warn = 0.6, offset = 0.0, push = 55,
          lees = { { -176, 80, -144, 104 }, { -176, 20, -144, 44 } } },
        { id = "s2", x0 = -96, z0 = -66, x1 = 104, z1 = -34, wind = "south", period = 5.0, calm = 2.8, warn = 0.6, offset = 1.7, push = 55,
          lees = { { -56, -66, -30, -34 }, { 30, -66, 56, -34 } } },
        { id = "s3", x0 = 144, z0 = -244, x1 = 176, z1 = -106, wind = "west", period = 5.0, calm = 2.8, warn = 0.6, offset = 3.1, push = 55,
          lees = { { 144, -186, 176, -160 } } },
      },
      piers = {
        { id = "sp", x0 = -226, z0 = 136, x1 = -96, z1 = 228, back = { -160, 180, 180 } },
        { id = "p1", x0 = -226, z0 = -86, x1 = -96, z1 = -16, back = { -190, -50, 90 } },
        { id = "p2", x0 = 104, z0 = -106, x1 = 226, z1 = -14, back = { 160, -44, 0 } },
        { id = "np", x0 = 92, z0 = -316, x1 = 234, z1 = -244, back = { 160, -280, 0 } },
      },
      start = { -160, 180 },
    },
    pennants = { { x = -190, z = 130, span = "s1" }, { x = -102, z = -76, span = "s2" }, { x = 190, z = -112, span = "s3" } },
    column = { x = -40, z = -560, y0 = -500, h = 1400, r0 = 300, r1 = 130, seed = 21 },
    clouds = {
      { y = 5.6, x0 = -320, z0 = -400, x1 = 320, z1 = 320, n = 150, r = 50, dy = 1.6, seed = 11, a = 0.85, drift = 0.006,
        sheet = { y = 5, x0 = -3200, z0 = -3200, x1 = 3200, z1 = 3200, tint = { 0.7, 0.75, 0.86 }, sky = { 0.66, 0.76, 0.94 } } },
      { y = 5.8, x0 = -2000, z0 = -1500, x1 = 2000, z1 = 1200, n = 160, r = 150, dy = 1.5, seed = 13, a = 0.9, drift = 0.003 },
    },
  },
  obstacles = {
    { id = "lq09_gale_sign", kind = "sign", x = -120, y = H, z = 200, f = 0, look = "lq09.gale_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_hesta", char = 30, x = 166, y = H, z = -60, f = 270, trainer = "lq09.hesta", sight = 64, name = "lq09.hesta_name" },
  },
  triggers = {
    { id = "lq09_gale_in", x = -160, y = H, z = 176, w = 50, d = 12, script = "lq09.gale_in", when = { flag = "lq09.seen_gale", is = false } },
    { id = "lq09_gale_done", x = 160, y = H, z = -262, w = 60, d = 14, script = "lq09.gale_done" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = -109, y = 8, z = 178, f = 330, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -128, y = 8, z = 136, f = 60, scale = 0.78, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = -220, y = 8, z = 140, f = 240, scale = 0.75, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = -104, y = 8, z = 136, f = 255, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = -158, y = 8, z = 114, f = 210, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = -127, y = 0, z = 106, f = 75, scale = 0.70, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -182, y = 8, z = 216, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = -138, y = 8, z = 216, f = 0, solid = false }, -- polishD way-out marker
    -- the BAFFLES on each span's windward side (the desert kit's tall rocks, rising out of the cloud)
    { id = "lq09_baffle1", piece = "desert.rock_pair_tall", x = -190, y = 0, z = 92, f = 90, scale = 0.8, solid = false },
    { id = "lq09_baffle2", piece = "desert.rock_pair_tall", x = -190, y = 0, z = 32, f = 90, scale = 0.8, solid = false },
    { id = "lq09_baffle3", piece = "desert.rock_pair_tall", x = -43, y = 0, z = -78, f = 0, scale = 0.8, solid = false },
    { id = "lq09_baffle4", piece = "desert.rock_pair_tall", x = 43, y = 0, z = -78, f = 0, scale = 0.8, solid = false },
    { id = "lq09_baffle5", piece = "desert.rock_pair_tall", x = 190, y = 0, z = -173, f = 270, scale = 0.8, solid = false },
    -- the piers' rock teeth (Pyrite's peaks round their corners, so no pier reads as a box)
    { id = "sp_tooth1", piece = "desert.stone_peak_b", x = -232, y = 0, z = 220, f = 30, scale = 1.4, solid = false },
    { id = "sp_tooth2", piece = "desert.boulder_d", x = -96, y = 0, z = 226, f = 0, scale = 1.1, solid = false },
    { id = "p1_tooth1", piece = "desert.stone_peak_c", x = -234, y = 0, z = -86, f = 200, scale = 1.5, solid = false },
    { id = "p1_tooth2", piece = "desert.boulder_g", x = -226, y = 0, z = -16, f = 90, scale = 1.0, solid = false },
    { id = "p2_tooth1", piece = "desert.stone_peak_a", x = 232, y = 0, z = -100, f = 160, scale = 1.4, solid = false },
    { id = "p2_tooth2", piece = "desert.boulder_e", x = 226, y = 0, z = -14, f = 40, scale = 1.0, solid = false },
    { id = "np_tooth1", piece = "desert.stone_peak_b", x = 80, y = 0, z = -312, f = 300, scale = 1.6, solid = false },
    { id = "np_tooth2", piece = "desert.stone_peak_c", x = 240, y = 0, z = -300, f = 60, scale = 1.6, solid = false },
    { id = "np_wall", piece = "legends.crag_wall", x = 160, y = 0, z = -324, f = 0, scale = 1.3, solid = false },
    { id = "sp_rock1", piece = "desert.rock_cluster", x = -230, y = -4, z = 170, f = 0, scale = 1.2, solid = false },
    { id = "sp_rock2", piece = "desert.boulder_b", x = -160, y = -6, z = 234, f = 40, scale = 1.4, solid = false },
    { id = "sp_rock3", piece = "desert.rock_cluster", x = -96, y = -4, z = 190, f = 180, scale = 1.0, solid = false },
    { id = "p1_rock1", piece = "desert.rock_cluster", x = -236, y = -4, z = -40, f = 90, scale = 1.2, solid = false },
    { id = "p1_rock2", piece = "desert.boulder_b", x = -160, y = -6, z = -92, f = 10, scale = 1.3, solid = false },
    { id = "p2_rock1", piece = "desert.rock_cluster", x = 232, y = -4, z = -50, f = 270, scale = 1.2, solid = false },
    { id = "p2_rock2", piece = "desert.boulder_b", x = 180, y = -6, z = -8, f = 200, scale = 1.3, solid = false },
    { id = "np_rock1", piece = "desert.rock_cluster", x = 86, y = -4, z = -270, f = 30, scale = 1.2, solid = false },
    { id = "np_rock2", piece = "desert.boulder_b", x = 236, y = -6, z = -262, f = 300, scale = 1.2, solid = false },
    -- crew gear on the piers
    { id = "sp_crates", piece = "under.crate_stack", x = -210, y = H, z = 216, f = 90, scale = 0.55 },
    { id = "sp_rope", piece = "original2.rope_coil", x = -116, y = H, z = 150, f = 0, solid = false },
    { id = "p1_drum", piece = "under.barrels_pair", x = -210, y = H, z = -76, f = 0, scale = 0.6, solid = false },
    { id = "p1_lamp", piece = "lights.barrel_lantern", x = -112, y = H, z = -24, f = 0, solid = false },
    { id = "p2_crate", piece = "cipher_lab.metal_crate", x = 214, y = H, z = -96, f = 20, scale = 0.6, solid = false },
    { id = "p2_lamp", piece = "lights.barrel_lantern", x = 120, y = H, z = -24, f = 0, solid = false },
    { id = "np_post_w", piece = "cipher_lab.pipe_post_b", x = 140, y = H, z = -306, f = 0 },
    { id = "np_post_e", piece = "cipher_lab.pipe_post_b", x = 180, y = H, z = -306, f = 0 },
    { id = "np_lamp", noSeat = true, piece = "lights.red_light_bar", x = 160, y = 50, z = -312, f = 0, solid = false },
  },
  finds = {
    { id = "gale_f1", x = -214, z = -40, item = 68, n = 1 },                 -- RARE CANDY on the west pier
    { id = "gale_f2", x = 214, z = -270, item = 35, n = 1, hidden = true },  -- MAX ETHER on the north pier (hidden)
  },
  doors = {
    { id = "to_well", x = -160, y = H, z = 222, r = 10, to = { room = "plus:lq09_well", entry = 2 } },
    { id = "to_veil", x = 160, y = H, z = -308, r = 10, to = { room = "plus:lq09_veil", entry = 1 } },
  },
}
