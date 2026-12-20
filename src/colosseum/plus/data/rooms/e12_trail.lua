-- COLOSSEUM+ POSTGAME round 4 room "plus:e12_trail": E12 SUMMIT AND CUPS - MT. BATTLE's SUMMIT TRAIL (COLOSSEUM_PLUS.md
-- 3.5 E12, 9 #23; LQ16's ground too). From MT. BATTLE's plaza (overlays/D2_out_e12) up the old peak in three tiers, the
-- high ground always north (fixed north camera; south-open): T0 the trail's foot (the climbers' cairn, the rangers' box),
-- a stair-ramp up the west to T1 (y 30: scree shelves, a COLLECTOR'S DIGGER when LQ16 runs), a ROCK CLIMB face (HM05 -
-- post-credits) up to T2 (y 60) and the saddle north to the ridge. REAL MOUNTAIN TERRAIN, not a box: the walk is a winding
-- shelf per tier (plus/lava/LavaShape fill = "rock"), the rock sculpted (LavaRock) - grey valley rock, Mt. Battle's dust,
-- the meadow's thin turf low down; the disc's Mt. Battle bushes / ferns, desert rock stacks as cairns, the Relic Forest's
-- pines - all by reference.
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local CREW = { all = { { flag = "lq16.moment" }, { flag = "lq16.done", is = false } } }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e12_trail",
  base = "M1_houseA_1F",
  title = "MT. BATTLE - SUMMIT TRAIL",
  -- 1 = up from the plaza (south, facing north); 2 = back from the ridge (the saddle, facing the camera)
  entries = { { 0, 0, 226, 180 }, { 60, 60, -282, 0 } },
  ground = {
    kind = "canyon", x0 = -220, z0 = -320, x1 = 220, z1 = 320, wallH = 0.6,   -- postgame5: z1 320 (was 420): no rock field behind the foot
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DUST },
    levels = { { -220, -150, 220, 40, 30 }, { -220, -320, 220, -150, 60 } },
    ramps = { { -206, 40, -152, 112, 30, 0 } },
    clear = { 0.62, 0.74, 0.86 },
    light = { amb = { 0.56, 0.58, 0.62 }, inf = { { 0.3, 0.85, 0.35, 0.9, 0.86, 0.8 } }, fog = { 900, 2600, 0.62, 0.72, 0.82 } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, grass = GRASS },
      cliffs = { surface = "rock" },
      lumps = {
        { x = -200, z = 240, r = 16, h = 12 }, { x = 200, z = 230, r = 18, h = 14 }, { x = 110, z = 150, r = 12, h = 8 }, { x = -90, z = 200, r = 10, h = 6 },
        { x = 200, y = 30, z = 10, r = 14, h = 10 }, { x = -40, y = 30, z = -100, r = 10, h = 7 }, { x = 120, y = 30, z = -120, r = 12, h = 9 },
        { x = -150, y = 60, z = -230, r = 14, h = 10 }, { x = 150, y = 60, z = -280, r = 16, h = 12 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = 0, z = 200, r = 70, s = "grass", tint = { 150, 160, 120 } }, { x = 120, z = 180, r = 40, s = "grass", tint = { 140, 150, 110 } },
        { x = -60, z = 160, r = 40, s = "dust", tint = { 170, 164, 154 } }, { x = 20, y = 30, z = -60, r = 60, s = "dust", tint = { 160, 154, 146 } },
        { x = 0, y = 60, z = -250, r = 70, s = "dust", tint = { 168, 162, 152 } } },
    },
  },
  -- postgame5: the MOUNTAIN TOP (umbral/E12Summit): the flank's terraces falling away past every edge, the valley far
  -- below, the range all round; pennant lines, cairns, wind-bent krummholz (drawn only)
  backdrop = { kind = "summit", x0 = -220, z0 = -320, x1 = 220, z1 = 320, drop = -260,
    levels = { { -220, -150, 220, 40, 30 }, { -220, -320, 220, -150, 60 } },
    poles = { { { -38, 238, 0, 28 }, { 38, 238, 0, 28 } }, { { 96, 172, 0, 24 }, { 160, 136, 0, 26 } },
      { { -150, 8, 30, 24 }, { -96, -28, 30, 22 } }, { { 12, -214, 60, 26 }, { 84, -190, 60, 24 } } },
    cairns = { { -150, 150, 0, 1.1 }, { 172, 40, 30, 0.9 }, { -104, -232, 60, 1.2 }, { 100, -278, 60, 1.0 } },
    krumm = 0.35 },
  shape = {
    cell = 6, fill = "rock", every = 3, tall = 30, low = 8, crags = 0,   -- postgame5: low rock (was 76) - the sky open past it
    rockY = { { -220, -150, 220, 40, 30 }, { -220, -320, 220, -150, 60 } },
    open = { { -206, 40, -152, 112 }, { 44, -170, 76, -130 } },   -- the west stair; the ROCK CLIMB face's foot and head
    paths = {
      -- T0: the trail's foot, the cairn, the west stair's foot
      { pts = { { 0, 266 }, { 0, 200 }, { -60, 168 }, { -120, 140 }, { -178, 118 } }, w = { 80, 96, 80, 66, 58 } },
      { pts = { { 0, 200 }, { 80, 176 }, { 130, 150 } }, w = { 70, 60, 64 } },
      -- T1: the scree shelf east to the climbing face
      { pts = { { -178, 34 }, { -120, -10 }, { -40, -40 }, { 20, -80 }, { 60, -120 }, { 60, -140 } }, w = { 60, 54, 58, 52, 50, 40 } },
      { pts = { { -40, -40 }, { 40, -10 }, { 120, -30 } }, w = { 40, 44, 50 } },
      -- T2: above the face, the saddle north to the ridge
      { pts = { { 60, -160 }, { 40, -200 }, { 60, -250 }, { 60, -324 } }, w = { 50, 60, 56, 44 } },
      { pts = { { 40, -200 }, { -60, -230 }, { -130, -250 } }, w = { 44, 46, 50 } },
    },
    discs = { { 130, 150, 40 }, { 120, -30, 30 }, { -130, -250, 32 }, { -100, 0, 34 }, { 120, -250, 32 } },
  },
  lava = { ns = "e12" },
  fx = { embers = 0, haze = { 0.8, 0.86, 0.94, 0.04 } },
  obstacles = {
    { id = "e12_trail_sign", kind = "sign", x = -40, y = 0, z = 230, f = 0, look = "e12.trail_sign", piece = "original3.signpost_old" },
    { id = "e12_climb", kind = "climb", x = 60, y = 30, z = -150, f = 0, w = 30, h = 30, d = 22 },   -- ROCK CLIMB (HM05)
  },
  npcs = {
    { id = "lq16_digger_a", char = 30, x = 100, y = 30, z = -30, f = 270, trainer = "lq16.digger_a", sight = 70, name = "lq16.digger_name", when = CREW },
  },
  triggers = {
    { id = "e12_trail_in", x = 0, y = 0, z = 212, w = 60, d = 14, script = "e12.trail_in", when = { flag = "e12.seen_trail", is = false }, uxHint = false },
    { id = "e12_cairn_look", x = 130, y = 0, z = 140, w = 16, d = 10, script = "e12.cairn", uxHint = "clue" },
  },
  props = {
    -- postgame5: the density pass - boulders and outcrops over the open floor, never within 17-28 u of a passage's
    -- centre line (the designed ways stay clear) nor near a door, entry, person or trigger (lua5/scatter.lua)
    { id = "pg5_rock01", piece = "desert.rock_cluster", x = 32, y = 0, z = 292, f = 157, scale = 0.80 },
    { id = "pg5_rock02", piece = "desert.rock_pair_tall", x = -40, y = 0, z = 276, f = 328, scale = 0.60 },
    { id = "pg5_rock03", piece = "desert.rock_trio", x = 48, y = 0, z = 212, f = 168, scale = 0.80 },
    { id = "pg5_rock04", piece = "desert.rock_pair_low", x = -64, y = 0, z = 204, f = 278, scale = 0.80 },
    { id = "pg5_rock05", piece = "desert.stone_peak_a", x = 96, y = 0, z = 196, f = 136, scale = 0.35 },
    { id = "pg5_rock06", piece = "desert.rock_flat_b", x = -128, y = 0, z = 164, f = 146, scale = 0.70 },
    { id = "pg5_rock07", piece = "desert.rock_cluster", x = 24, y = 0, z = 164, f = 157, scale = 0.80 },
    { id = "pg5_rock08", piece = "desert.rock_pair_tall", x = -16, y = 0, z = 148, f = 42, scale = 0.60 },
    { id = "pg5_rock09", piece = "desert.rock_trio", x = 56, y = 0, z = 148, f = 281, scale = 0.80 },
    { id = "pg5_rock10", piece = "desert.rock_pair_low", x = -168, y = 0, z = 148, f = 30, scale = 0.80 },
    { id = "pg5_rock11", piece = "desert.stone_peak_a", x = 96, y = 0, z = 140, f = 193, scale = 0.35 },
    { id = "pg5_rock12", piece = "desert.rock_flat_b", x = -200, y = 0, z = 132, f = 82, scale = 0.70 },
    { id = "pg5_rock13", piece = "desert.rock_cluster", x = -48, y = 0, z = 124, f = 203, scale = 0.80 },
    { id = "pg5_rock14", piece = "desert.rock_pair_tall", x = -88, y = 0, z = 116, f = 336, scale = 0.60 },
    { id = "pg5_rock15", piece = "desert.rock_trio", x = -128, y = 0, z = 108, f = 233, scale = 0.80 },
    { id = "pg5_rock16", piece = "desert.rock_pair_low", x = 56, y = 30, z = 12, f = 228, scale = 0.80 },
    { id = "pg5_rock17", piece = "desert.stone_peak_a", x = -88, y = 30, z = 4, f = 270, scale = 0.35 },
    { id = "pg5_rock18", piece = "desert.rock_flat_b", x = -176, y = 30, z = -4, f = 290, scale = 0.70 },
    { id = "pg5_rock19", piece = "desert.rock_cluster", x = -136, y = 30, z = -28, f = 258, scale = 0.80 },
    { id = "pg5_rock20", piece = "desert.rock_pair_tall", x = 40, y = 30, z = -36, f = 112, scale = 0.60 },
    { id = "pg5_rock21", piece = "desert.rock_trio", x = -80, y = 30, z = -52, f = 144, scale = 0.80 },
    { id = "pg5_rock22", piece = "desert.rock_pair_low", x = -48, y = 30, z = -68, f = 212, scale = 0.80 },
    { id = "pg5_rock23", piece = "desert.stone_peak_a", x = -8, y = 30, z = -92, f = 202, scale = 0.35 },
    { id = "pg5_rock24", piece = "desert.rock_flat_b", x = 24, y = 30, z = -124, f = 213, scale = 0.70 },
    { id = "pg5_rock25", piece = "desert.rock_cluster", x = 24, y = 60, z = -172, f = 326, scale = 0.80 },
    { id = "pg5_rock26", piece = "desert.rock_pair_tall", x = 72, y = 60, z = -212, f = 115, scale = 0.60 },
    { id = "pg5_rock27", piece = "desert.rock_trio", x = -88, y = 60, z = -212, f = 162, scale = 0.80 },
    { id = "pg5_rock28", piece = "desert.rock_pair_low", x = 104, y = 60, z = -228, f = 16, scale = 0.80 },
    { id = "pg5_rock29", piece = "desert.stone_peak_a", x = 120, y = 60, z = -284, f = 257, scale = 0.35 },
    { id = "e12_cairn", piece = "desert.rock_stack", x = 130, y = 0, z = 128, f = 0, scale = 0.6 },
    { id = "t0_box", piece = "legends.trail_box", x = 40, y = 0, z = 236, f = 0, scale = 0.8 },
    { id = "t0_post_w", piece = "original3.lantern_post", x = -30, y = 0, z = 250, f = 0 },
    { id = "t0_post_e", piece = "original3.lantern_post", x = 30, y = 0, z = 250, f = 0 },
    { id = "t0_pine_w", piece = "relic_forest.tree_pine_b", x = -180, y = 0, z = 220, f = 0, scale = 0.45 },
    { id = "t0_pine_e", piece = "relic_forest.tree_pine_d", x = 190, y = 0, z = 200, f = 0, scale = 0.4 },
    { id = "t0_bush", piece = "mt_battle.bush_a", x = -100, y = 0, z = 190, f = 0 },
    { id = "t0_fern", piece = "mt_battle.fern_cluster_a", x = 70, y = 0, z = 200, f = 0 },
    { id = "t0_rocks", piece = "desert.rock_pair_low", x = -150, y = 0, z = 170, f = 30, scale = 0.5 },
    { id = "t1_rocks", piece = "desert.rock_cluster", x = -160, y = 30, z = -20, f = 0, scale = 0.5 },
    { id = "t1_cairn", piece = "desert.rock_stack", x = 140, y = 30, z = -40, f = 40, scale = 0.45 },
    { id = "t1_bush", piece = "mt_battle.bush_e", x = -80, y = 30, z = -20, f = 0, solid = false },   -- (postgame5: brushed through - it stood on the shelf's walk line)
    { id = "t1_rope", piece = "original2.rope_coil", x = 80, y = 30, z = -128, f = 0, scale = 0.7, solid = false },
    { id = "t2_pine", piece = "relic_forest.tree_pine_a", x = -160, y = 60, z = -270, f = 0, scale = 0.45 },
    { id = "t2_rocks", piece = "desert.rock_pair_tall", x = 150, y = 60, z = -250, f = 0, scale = 0.5 },
    { id = "t0_bush_b", piece = "mt_battle.bush_c", x = 80, y = 0, z = 226, f = 40 },   -- postgame5: shrubs on the walk's edge
    { id = "t1_bush_b", piece = "mt_battle.bush_d", x = -150, y = 30, z = 10, f = 0 },
    { id = "t2_bush", piece = "mt_battle.bush_b", x = -60, y = 60, z = -250, f = 0 },
    { id = "t2_lantern", piece = "lights.barrel_lantern", x = 30, y = 60, z = -230, f = 0, solid = false },
  },
  finds = {
    { id = "trail_f1", x = 130, z = 160, item = 20, n = 1 },                        -- MAX POTION (by the cairn)
    { id = "trail_f2", x = 120, z = -30, item = 68, n = 1, hidden = true },         -- RARE CANDY (the scree's east end)
    { id = "trail_f3", x = -130, z = -250, item = 25, n = 1, hidden = true },       -- MAX REVIVE (the saddle's west nook)
  },
  doors = {
    { id = "to_plaza", x = 0, y = 0, z = 254, r = 12, to = { room = "D2_out", entry = 1, at = { -50, -92, 0 } } }, -- back out under the arch
    { id = "to_ridge", x = 60, y = 60, z = -314, r = 10, to = { room = "plus:e12_ridge", entry = 1 } },
  },
}
