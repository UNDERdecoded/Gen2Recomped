-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_well": HIGHMESA SPIRE, floor 2 - THE UPDRAFT WELL (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The elders' first trial: a round shaft in the Spire's heart where the mountain's own draught howls
-- straight up. Red rock sculpted round it (plus/lava/LavaShape -> LavaRock); LEDGES ring the walls at three heights and no
-- stair joins them. The SKY CREW ducted the draught: grated VENTS in the floor and the ledges blow up through the old ducts
-- when their DAMPERS are open (ORIGINAL vents / damper boards / the rising air: plus/spire/SpireLook).
-- PUZZLE 1 (plus/spire/SpireRules.WELL, plus/spire/SpireField):
--   VENT A  the floor        -> the WEST LEDGE (36)    damper A, duct 1
--   VENT D  the floor        -> the EAST LEDGE (72)    damper D, duct 2
--   VENT B  the west ledge   -> the EAST LEDGE         damper B, duct 2
--   VENT C  the east ledge   -> the CROWN LANDING (108) damper C, duct 1
--   two open vents on one duct split the draught: neither lifts. WHEELS: the floor's turns A + D, the west ledge's A + B, the
--   east ledge's B + C. CHUTES drop Wes from any ledge to the floor; the floor's red PURGE shuts every damper. Every state
--   reaches the top (SpireRules.wellCheck); from the purge the shortest climb is 12 moves (wheel, ride, wheel, drop, ...).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
return {
  kind = "room",
  id = "plus:lq09_well",
  base = "M2_houseA_1F",
  title = "HIGHMESA SPIRE - UPDRAFT WELL",
  -- 1 = up the stair from the ROOT HALL (the floor, south); 2 = back down from the GALE BRIDGES (the crown landing)
  entries = { { 0, 0, 180, 180 }, { 0, 108, -196, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -210, z0 = -230, x1 = 210, z1 = 210,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = PLATE },
    plates = { { -70, -10, 70, 60, 0.5 } },
    levels = {
      { -200, -120, -84, 112, 36 },     -- the WEST LEDGE
      { 84, -120, 200, 112, 72 },       -- the EAST LEDGE
      { -70, -228, 70, -140, 108 },     -- the CROWN LANDING (north)
    },
    clear = { 0.05, 0.045, 0.05 },
    light = { amb = { 0.5, 0.46, 0.46 }, inf = { { 0.2, 0.95, 0.25, 0.7, 0.72, 0.78 } },
      pts = { { 0, 200, 0, 0.85, 0.9, 1.0, k = { 1, 0.001, 0.00001 } }, { -140, 70, 40, 0.95, 0.72, 0.48, k = { 1, 0.004, 0.0001 } },
        { 140, 100, 40, 0.95, 0.72, 0.48, k = { 1, 0.004, 0.0001 } }, { 0, 140, -180, 0.95, 0.78, 0.55, k = { 1, 0.004, 0.0001 } },
        { 0, 40, 160, 0.95, 0.8, 0.6, k = { 1, 0.004, 0.0001 } } },
      fog = { 320, 1200, 0.07, 0.07, 0.08 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -60, z = 190, r = 10, h = 10 }, { x = 60, z = 190, r = 10, h = 10 } },
    },
    polish = { doorways = { { x = 0, z = -234, y = 108, f = 0, kind = "rock", w = 26, h = 30, depth = 12 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 5, peaks = 24, tint = { 198, 152, 126 } }, scree = { n = 1.4, r = 6, h = 5 },
      patches = { { x = 0, z = 120, r = 50, s = "ash", tint = { 150, 120, 98 } } },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 120, low = 14, seed = 211, run = 30,
    open = {
      { -200, -120, -84, 112 }, { 84, -120, 200, 112 }, { -70, -228, 70, -140 },   -- the ledges and the landing (built)
    },
    paths = {
      { pts = { { 0, 212 }, { -6, 160 }, { 4, 100 }, { 0, 20 }, { 0, -130 } }, w = { 80, 150, 168, 168, 140 } },   -- the floor of the well
    },
    discs = { { 0, 40, 84 }, { -60, 150, 30 }, { 60, 150, 30 } },
  },
  look = {
    cam = { dist = 300, pitch = 0.78 },
    cave = {
      pts = { { -210, 206 }, { -210, 60 }, { -210, -120 }, { -196, -200 }, { -150, -228 }, { -50, -230 }, { 50, -230 }, { 150, -228 },
        { 196, -200 }, { 210, -120 }, { 210, 60 }, { 210, 206 } },
      h = 300, over = 12, amp = 18, scale = 34, foot = 4, tile = 46, seed = 213, drips = 4,
      tex = ROCK, crownTex = ROCK, crown = 420, tint = { 200, 146, 122 }, topDark = 0.6,
      lip = { pts = { { -220, -26 }, { 26, 220 } }, z = 200, h = 6, r = 8 },
      apron = { z = 198, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -196, 160, 12, 8, s = 3.2 }, { 196, 150, 12, 8, s = 3.2 } },
    pools = { { 0, 30, 90, c = { 0.8, 0.9, 1.0 }, a = 0.2 }, { -140, 40, 40, c = { 1.0, 0.78, 0.5 }, a = 0.2 }, { 140, 40, 40, c = { 1.0, 0.78, 0.5 }, a = 0.2 },
      { 0, -180, 46, c = { 1.0, 0.82, 0.55 }, a = 0.22 }, { 0, 170, 40, c = { 1.0, 0.85, 0.6 }, a = 0.2 } },
    dust = { rate = 26, x0 = -80, z0 = -120, x1 = 80, z1 = 120, h = 220, c = { 0.95, 0.95, 1.0 }, a = 0.4, wind = 2 },   -- motes riding the draught
    mist = { { 0, 20, 110, y = 2, c = { 0.8, 0.85, 0.95 }, a = 0.1, rise = 30, top = 300 } },
    grade = { 0.14, 0.1, 0.1, 0.04, vignette = 0.38, vr = 0.02, vg = 0.02, vb = 0.03 },
  },
  lava = { ns = "lq09" },
  spire = {
    well = {
      heights = { 0, 36, 72, 108 }, bands = { 18, 54, 90 },
      vents = {
        { id = "vA", x = -44, z = 30, y = 0, r = 12, land = { -132, 66 }, label = "A" },
        { id = "vD", x = 44, z = 30, y = 0, r = 12, land = { 132, 66 }, label = "D" },
        { id = "vB", x = -150, z = -64, y = 36, r = 12, land = { 120, 14 }, label = "B" },
        { id = "vC", x = 150, z = -74, y = 72, r = 12, land = { 0, -172 }, label = "C" },
      },
      chutes = {
        { id = "chute1", at = 1, x = -100, z = 98, r = 9, land = { -60, 120 } },
        { id = "chute2", at = 2, x = 100, z = 98, r = 9, land = { 60, 120 } },
        { id = "chute3", at = 3, x = 58, z = -150, r = 9, land = { 40, -112 } },
      },
      gauges = { { x = 30, y = 0, z = 100 }, { x = -184, y = 36, z = 14 }, { x = 184, y = 72, z = 14 } },
    },
  },
  obstacles = {
    { id = "lq09_duct_board", kind = "sign", x = -36, y = 0, z = 176, f = 0, look = "lq09.duct_board", piece = "original3.signpost_old" },
  },
  triggers = {
    { id = "lq09_well_in", x = 0, y = 0, z = 160, w = 70, d = 12, script = "lq09.well_in", when = { flag = "lq09.seen_well", is = false } },
    { id = "lq09_w0", x = 0, y = 0, z = 112, w = 10, d = 8, script = "lq09.wheel_w0" },
    { id = "lq09_w1", x = -176, y = 36, z = 30, w = 10, d = 8, script = "lq09.wheel_w1" },
    { id = "lq09_w2", x = 176, y = 72, z = 30, w = 10, d = 8, script = "lq09.wheel_w2" },
    { id = "lq09_purge", x = -56, y = 0, z = 150, w = 9, d = 8, script = "lq09.purge" },
    { id = "lq09_crownstep", x = 0, y = 108, z = -184, w = 50, d = 26, script = "lq09.well_top" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = 53, y = 0, z = 170, f = 180, scale = 0.61, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -68, y = 0, z = 178, f = 300, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = -60, y = 0, z = 124, f = 345, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = 79, y = 0, z = 125, f = 270, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 90, y = 0, z = 147, f = 225, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = -68, y = 0, z = 93, f = 150, scale = 0.58, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the wheels (the Under's valve gear by reference), the purge in red, the duct trunks up the walls
    { id = "w0_gear", piece = "cipher_lab.floor_clamp", x = 0, y = 0, z = 124, f = 0, scale = 0.9, solid = false },
    { id = "w1_gear", noSeat = true, piece = "cipher_lab.floor_clamp", x = -190, y = 36, z = 30, f = 90, scale = 0.9, solid = false },
    { id = "w2_gear", noSeat = true, piece = "cipher_lab.floor_clamp", x = 190, y = 72, z = 30, f = 270, scale = 0.9, solid = false },
    { id = "purge_valve", piece = "cipher_lab.pipe_post_b", x = -66, y = 0, z = 160, f = 0 },
    { id = "purge_lamp", noSeat = true, piece = "lights.red_light_bar", x = -66, y = 30, z = 162, f = 0, solid = false },
    { id = "duct_w", noSeat = true, piece = "cipher_lab.duct_block", x = -196, y = 36, z = -100, f = 90, scale = 0.9, solid = false },
    { id = "duct_e", noSeat = true, piece = "cipher_lab.duct_block", x = 196, y = 72, z = -100, f = 270, scale = 0.9, solid = false },
    { id = "duct_n", noSeat = true, piece = "cipher_lab.duct_block", x = -60, y = 108, z = -222, f = 0, scale = 0.8, solid = false },
    -- crew gear on the ledges and the floor (clustered at the walls)
    { id = "fl_crates", piece = "under.crate_stack", x = 74, y = 0, z = 170, f = 270, scale = 0.6 },
    { id = "fl_drums", piece = "under.barrels_pair", x = -78, y = 0, z = 110, f = 0, scale = 0.6, solid = false },
    { id = "fl_lamp_w", piece = "lights.barrel_lantern", x = -76, y = 0, z = -60, f = 0, solid = false },
    { id = "fl_lamp_e", piece = "lights.barrel_lantern", x = 76, y = 0, z = -60, f = 0, solid = false },
    { id = "wl_crate", noSeat = true, piece = "cipher_lab.metal_crate", x = -186, y = 36, z = -110, f = 10, scale = 0.6, solid = false },
    { id = "wl_rope", noSeat = true, piece = "original2.rope_coil", x = -180, y = 36, z = 96, f = 0, solid = false },
    { id = "wl_lamp", noSeat = true, piece = "lights.barrel_lantern", x = -96, y = 36, z = -110, f = 0, solid = false },
    { id = "el_crate", noSeat = true, piece = "cipher_lab.metal_crate", x = 186, y = 72, z = -110, f = 350, scale = 0.6, solid = false },
    { id = "el_drum", noSeat = true, piece = "under.barrel", x = 186, y = 72, z = 96, f = 0, scale = 0.7, solid = false },
    { id = "el_lamp", noSeat = true, piece = "lights.barrel_lantern", x = 96, y = 72, z = -110, f = 0, solid = false },
    { id = "cl_col_w", noSeat = true, piece = "original3.ruin_column", x = -60, y = 108, z = -212, f = 0, scale = 0.8 },
    { id = "cl_col_e", noSeat = true, piece = "original3.ruin_column", x = 60, y = 108, z = -212, f = 0, scale = 0.8 },
    { id = "cl_lamp", noSeat = true, piece = "lights.barrel_lantern", x = -40, y = 108, z = -150, f = 0, solid = false },
  },
  finds = {
    { id = "well_f1", x = -186, z = 60, item = 22, n = 2 },                  -- SUPER POTION x2 on the west ledge
    { id = "well_f2", x = 186, z = -40, item = 69, n = 1, hidden = true },   -- PP UP on the east ledge (hidden)
  },
  doors = {
    { id = "to_root", x = 0, y = 0, z = 206, r = 10, to = { room = "plus:lq09_root", entry = 2 } },
    { id = "to_gale", x = 0, y = 108, z = -222, r = 10, to = { room = "plus:lq09_gale", entry = 1 } },
  },
}
