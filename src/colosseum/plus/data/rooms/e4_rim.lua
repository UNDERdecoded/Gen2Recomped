-- COLOSSEUM+ POSTGAME round 3 room "plus:e4_rim": E4 THE DRY SEASON - THE RIM TRAIL (COLOSSEUM_PLUS.md 3.5 E4, 9 #13 the
-- SUNSCAR CALDERA's surface). From CINDERSTEP's top tier (the EMBER STATION's survey trail, plus/umbral/E4Link) up the
-- caldera's OUTER FLANK in three tiers, the high ground always north of Wes (fixed north camera; south-open):
--   * T0 (y 0) the trailhead landing - the EMBER STATION's survey camp (tent, fire, SURVEYOR ODELL: the zone's rest);
--   * a stair-ramp up the west side to T1 (y 30): THE VENT ROW (P1) - a ledge path squeezed past three steam vents, each
--     on its own beat (hm/HmGym11 vents: blasting, they throw Wes back), DRILL HAND TASK at its east end;
--   * at the foot of the east stair, a vent that never rests: THE STRENGTH CAP (P2) - the station's boulder pushed two
--     cells north onto it (STRENGTH, badge 2) caps it for good;
--   * T2 (y 60) the RIM - LIEUTENANT PYRA (+ Shadow MAROWAK), the lookout over the caldera (a scene), the notch north
--     into the caldera (plus:e4_flats).
-- ASSEMBLED IN THE ORRE LOOK: Mt. Battle's magma-cavern sheet (D2_magma_1) by reference for the rock, ash and steel; the
-- disc's magma rocks / spires (mt_battle.*), desert rocks, the outskirt / Pyrite camp pieces by reference; the sculpted
-- rock, the shapes and the heat are plus/lava's (LavaShape fill = "rock", LavaRock, LavaGlow), the steam / embers / haze
-- TownFx's. The shape (organic, section 23): winding shelves on each tier, rock masses tall behind them and low on the
-- camera side.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local ASH = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 30 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e4_rim",
  base = "M1_houseA_1F",
  title = "SUNSCAR CALDERA - RIM TRAIL",
  -- 1 = up from CINDERSTEP (the landing, facing north); 2 = back from the caldera (the notch, facing the camera)
  entries = { { 0, 0, 226, 180 }, { -116, 60, -282, 0 } },
  ground = {
    kind = "canyon", x0 = -220, z0 = -320, x1 = 220, z1 = 420, wallH = 0.6,
    dress = { floor = ASH, wall = WALL, trim = WALL, plate = PLATE },
    levels = {
      { -220, -150, 220, 40, 30 },     -- T1: the vent row
      { -220, -320, 220, -226, 60 },   -- T2: the rim (the band to T1 is the east stair and rock)
    },
    ramps = {
      { -206, 40, -152, 112, 30, 0 },   -- T0 -> T1 up the west side (30 at T1's edge -> 0 on the landing)
      { 156, -226, 206, -150, 60, 30 }, -- T1 -> T2 up the east side
    },
    clear = { 0.42, 0.2, 0.13 },
    light = { amb = { 0.5, 0.4, 0.36 }, inf = { { 0.25, 0.85, 0.4, 0.95, 0.66, 0.46 } },
      pts = { { 76, 20, 184, 1.0, 0.55, 0.22, k = { 1, 0.004, 0.0001 } }, { 180, 40, -130, 0.9, 0.4, 0.18, k = { 1, 0.004, 0.0001 } },
        { -70, 40, -40, 0.7, 0.36, 0.2, k = { 1, 0.005, 0.0001 } } },
      fog = { 800, 2200, 0.42, 0.22, 0.14 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ASH, dirt = DIRT },
      sink = 6,
      cliffs = { surface = "rock" },
      lumps = {
        { x = -200, z = 240, r = 16, h = 12 }, { x = 200, z = 230, r = 18, h = 14 }, { x = 206, y = 30, z = 10, r = 12, h = 10 },
        { x = -206, y = 30, z = -120, r = 12, h = 10 }, { x = 200, y = 60, z = -300, r = 16, h = 14 }, { x = -200, y = 60, z = -200, r = 14, h = 12 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = 0, z = 200, r = 60, s = "ash", tint = { 150, 132, 120 } }, { x = 80, z = 186, r = 40, s = "dirt", tint = { 140, 118, 96 } },
        { x = 0, y = 30, z = -40, r = 70, s = "ash", tint = { 132, 116, 108 } }, { x = 40, y = 60, z = -260, r = 70, s = "ash", tint = { 140, 120, 110 } } },
    },
  },
  -- the land round the flank (prologue/P1Backdrop, kind "ash" registered by umbral/E4Link): no void, no tiled sheet past the edge
  backdrop = { kind = "ash", x0 = -220, z0 = -320, x1 = 220, z1 = 420 },
  shape = {
    cell = 6, fill = "rock", every = 3, tall = 46, low = 14, crags = 0.05,   -- postgame5: 46 (was 70) - less blank cliff over the dust floor
    rockTint = { 240, 196, 172 },   -- postgame5: the sculpted rock a shade lighter (its grain reads; was LavaRock's 196 / 152 / 136)
    rockY = { { -220, -150, 220, 40, 30 }, { -220, -320, 220, -150, 60 } },
    open = { { -206, 40, -152, 112 }, { 156, -226, 206, -150 } },   -- the two stair-ramps
    paths = {
      -- T0: the landing from the trailhead to the west stair, the camp nook
      { pts = { { 0, 266 }, { 0, 206 }, { -60, 172 }, { -120, 148 }, { -178, 118 } }, w = { 110, 110, 80, 66, 58 } },
      { pts = { { 0, 206 }, { 60, 196 }, { 100, 186 } }, w = { 50, 56, 60 } },
      -- T1: the vent row (narrow at each vent: -70 / 0 / 70) to the boulder's push spot and the throat of the east stair
      { pts = { { -178, 36 }, { -124, -4 }, { -70, -36 }, { -35, -46 }, { 0, -50 }, { 35, -56 }, { 70, -62 }, { 124, -74 }, { 186, -84 }, { 190, -152 } },
        w = { 58, 46, 28, 44, 28, 44, 28, 46, 56, 64 } },
      -- T2: the rim, from the east stair's top west to the notch
      { pts = { { 181, -232 }, { 120, -258 }, { 40, -250 }, { -40, -268 }, { -100, -288 }, { -116, -322 } }, w = { 58, 60, 64, 58, 52, 40 } },
    },
    discs = { { 181, -60, 26 }, { 60, -284, 30 }, { 96, 188, 44 }, { -180, 30, 30 }, { 181, -236, 30 } },
  },
  lava = {
    ns = "e4",
    cracks = {
      { pts = { { -150, 120 }, { -110, 140 }, { -60, 136 } }, w = 1.6, ph = 0.4 },
      { pts = { { -40, -30 }, { -10, -36 }, { 20, -30 } }, y = 30, w = 1.8, ph = 1.6 },
      { pts = { { 100, -250 }, { 60, -240 }, { 20, -246 } }, y = 60, w = 1.6, ph = 2.4 },
    },
    glows = { { 76, 8, 190, 14, c = { 1, 0.55, 0.2 }, a = 0.5, pulse = 2.4 } },
  },
  fx = {
    vents = { { -140, 0, 236 }, { 150, 0, 120, dark = true }, { -200, 30, -60 }, { 120, 30, -110, dark = true }, { -60, 60, -300 }, { 160, 60, -300, dark = true } },
    embers = 30,
    haze = { 0.9, 0.46, 0.24, 0.07 },
  },
  obstacles = {
    { id = "e4_rim_sign", kind = "sign", x = -50, y = 0, z = 230, f = 0, look = "e4.rim_sign", piece = "original3.signpost_old" },
    -- P1 THE VENT ROW (each on its own beat)
    { id = "e4_vent_a", kind = "vent", x = -70, y = 30, z = -36, r = 11, period = 3.2, burst = 1.5, phase = 0, look = "e4.vent_sign" },
    { id = "e4_vent_b", kind = "vent", x = 0, y = 30, z = -50, r = 11, period = 2.6, burst = 1.4, phase = 1.0, look = "e4.vent_sign" },
    { id = "e4_vent_c", kind = "vent", x = 70, y = 30, z = -62, r = 11, period = 3.6, burst = 1.6, phase = 2.1, look = "e4.vent_sign" },
    -- P2 THE STRENGTH CAP: quiet 0.25 s in 2 s - push the boulder two cells north onto it (the cap latches)
    { id = "e4_vent_top", kind = "vent", x = 176, y = 30, z = -130, r = 38, period = 2.0, burst = 1.75, phase = 0, look = "e4.vent_sign",
      flag = "e4.capped", boulder = "e4_cap_boulder" },
    { id = "e4_cap_boulder", kind = "boulder", x = 176, y = 30, z = -82 },
    { id = "e4_vent_marker", kind = "sign", x = 150, y = 30, z = -52, f = 0, look = "e4.vent_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e4_odell", char = 29, x = 112, y = 0, z = 176, f = 270, talk = "e4.talk_odell", name = "e4.odell_name" },
    { id = "e4_task", char = 30, x = 136, y = 30, z = -70, f = 270, trainer = "e4.task", sight = 60, name = "e4.task_name" },
    { id = "e4_pyra", char = 108, x = 30, y = 60, z = -250, f = 90, trainer = "e4.pyra", sight = 64, name = "e4.pyra_name" },
  },
  triggers = {
    { id = "e4_rim_in", x = 0, y = 0, z = 214, w = 50, d = 14, script = "e4.rim_in", when = { flag = "e4.seen_rim", is = false }, uxHint = false },
    { id = "e4_capped_at", x = 181, y = 30, z = -112, w = 24, d = 10, script = "e4.capped", when = { flag = "e4.capped" }, uxHint = false },
    { id = "e4_vista_at", x = -60, y = 60, z = -276, w = 60, d = 14, h = 30, script = "e4.rim_vista", when = { flag = "e4.rim_vista", is = false }, uxHint = false },
  },
  props = {
    -- postgame5: the density pass - boulders and outcrops over the open floor, never within 17-28 u of a passage's
    -- centre line (the designed ways stay clear) nor near a door, entry, person or trigger (lua5/scatter.lua)
    { id = "pg5_rock01", piece = "original3.basalt_rock", x = 24, y = 0, z = 308, f = 108, scale = 1.30 },
    { id = "pg5_rock02", piece = "desert.rock_cluster", x = -24, y = 0, z = 300, f = 59, scale = 0.80 },
    { id = "pg5_rock03", piece = "mt_battle.magma_rock", x = -48, y = 0, z = 268, f = 12, scale = 0.60 },
    { id = "pg5_rock04", piece = "desert.rock_pair_tall", x = 48, y = 0, z = 268, f = 243, scale = 0.60 },
    { id = "pg5_rock05", piece = "desert.rock_trio", x = 48, y = 0, z = 228, f = 119, scale = 0.80 },
    { id = "pg5_rock06", piece = "original3.basalt_rock", x = 104, y = 0, z = 220, f = 115, scale = 1.00 },
    { id = "pg5_rock07", piece = "original3.basalt_rock", x = -88, y = 0, z = 196, f = 12, scale = 1.30 },
    { id = "pg5_rock08", piece = "desert.rock_cluster", x = -120, y = 0, z = 180, f = 5, scale = 0.80 },
    { id = "pg5_rock09", piece = "mt_battle.magma_rock", x = 16, y = 0, z = 172, f = 353, scale = 0.60 },
    { id = "pg5_rock10", piece = "desert.rock_pair_tall", x = 72, y = 0, z = 164, f = 75, scale = 0.60 },
    { id = "pg5_rock11", piece = "desert.rock_trio", x = -168, y = 0, z = 156, f = 37, scale = 0.80 },
    { id = "pg5_rock12", piece = "original3.basalt_rock", x = -16, y = 0, z = 148, f = 42, scale = 1.00 },
    { id = "pg5_rock13", piece = "original3.basalt_rock", x = -64, y = 0, z = 132, f = 349, scale = 1.30 },
    { id = "pg5_rock14", piece = "desert.rock_cluster", x = -104, y = 0, z = 124, f = 118, scale = 0.80 },
    { id = "pg5_rock15", piece = "mt_battle.magma_rock", x = -176, y = 30, z = -4, f = 290, scale = 0.60 },
    { id = "pg5_rock16", piece = "desert.rock_pair_tall", x = 184, y = 30, z = -44, f = 204, scale = 0.60 },
    { id = "pg5_rock17", piece = "desert.rock_trio", x = 192, y = 60, z = -260, f = 285, scale = 0.80 },
    { id = "pg5_rock18", piece = "original3.basalt_rock", x = 96, y = 60, z = -284, f = 260, scale = 1.00 },
    { id = "pg5_rock19", piece = "original3.basalt_rock", x = -16, y = 60, z = -292, f = 347, scale = 1.30 },
    -- the EMBER STATION's survey camp on the landing
    { id = "camp_tent", piece = "original.camp_tent", x = 130, y = 0, z = 140, f = 0, scale = 0.9 },
    { id = "camp_fire", piece = "original.campfire", x = 76, y = 0, z = 190, f = 0, solid = false },
    { id = "camp_crates", piece = "outskirt.crate_weathered_a", x = 178, y = 0, z = 190, f = 20, scale = 0.7 }, -- legends31: (was x 160, z 186) clear of SQ68's to_steppe door at (138, 186)
    { id = "camp_barrels", piece = "pyrite.barrel_group", x = 40, y = 0, z = 150, f = 0, scale = 0.6 },
    { id = "camp_lantern", piece = "lights.barrel_lantern", x = 34, y = 0, z = 196, f = 0, solid = false },
    { id = "camp_bench", piece = "original2.stone_bench", x = 70, y = 0, z = 216, f = 0, scale = 0.8 },
    { id = "trail_post_w", piece = "original3.lantern_post", x = -30, y = 0, z = 248, f = 0 },
    { id = "trail_post_e", piece = "original3.lantern_post", x = 30, y = 0, z = 248, f = 0 },
    -- the landing's rocks and the flank's spires
    { id = "t0_rock_w", piece = "original3.basalt_rock", x = -170, y = 0, z = 212, f = 30 },
    { id = "t0_spire", piece = "mt_battle.magma_spire", x = -190, y = 0, z = 170, f = 10, scale = 0.42, solid = false },
    { id = "t0_rocks", piece = "desert.rock_cluster", x = 180, y = 0, z = 220, f = 200, scale = 0.6 },
    { id = "t0_vent", piece = "original3.lava_vent", x = -140, y = 0, z = 236, f = 0 },
    -- T1: the survey stakes along the vent row, the boulder's old cradle, the drill crew's drums
    { id = "t1_drums", piece = "under.barrels_shadow", x = -150, y = 30, z = 14, f = 0, solid = false },
    { id = "t1_vent_a", piece = "original3.lava_vent", x = -70, y = 30, z = -36, f = 0, solid = false },
    { id = "t1_vent_b", piece = "original3.lava_vent", x = 0, y = 30, z = -50, f = 0, solid = false },
    { id = "t1_vent_c", piece = "original3.lava_vent", x = 70, y = 30, z = -62, f = 0, solid = false },
    { id = "t1_vent_top", piece = "original3.lava_vent", x = 176, y = 30, z = -130, f = 0, solid = false, scale = 1.3 },
    { id = "t1_rock", piece = "mt_battle.magma_rock", x = 120, y = 30, z = -10, f = 120, scale = 0.4, solid = false },
    { id = "t1_lantern", piece = "lights.barrel_lantern", x = -110, y = 30, z = -24, f = 0, solid = false },
    -- T2: the rim lookout, KESSIT DRILLING's line marker, the notch
    { id = "t2_rocks", piece = "desert.rock_pair_tall", x = -180, y = 60, z = -300, f = 0, scale = 0.6 },
    { id = "t2_spire", piece = "mt_battle.magma_spire", x = 130, y = 60, z = -300, f = 40, scale = 0.5, solid = false },
    { id = "t2_stake", piece = "cipher_lab.pipe_post_a", x = 70, y = 60, z = -292, f = 0, scale = 0.7 },
    { id = "t2_lamp", piece = "lights.red_light_bar", x = -140, y = 82, z = -314, f = 0, solid = false },
    { id = "t2_pipe", piece = "pyrite.pipe_l", x = -40, y = 60, z = -306, f = 90, scale = 0.7, solid = false },
    { id = "t2_crate", piece = "cipher_lab.metal_crate", x = -150, y = 60, z = -270, f = 10, scale = 0.6 },
  },
  finds = {
    { id = "rim_f1", x = 130, z = 190, item = 20, n = 1 }, -- polishC: in front of the camp (was 160,190 - inside the camp's rock, unreachable)                     -- MAX POTION (the camp)
    { id = "rim_f2", x = -180, z = 30, item = 23, n = 1, hidden = true },      -- FULL HEAL (the stair's top)
    { id = "rim_f3", x = 60, z = -290, item = 69, n = 1, hidden = true },      -- PP UP (the lookout)
  },
  doors = {
    { id = "to_cinder", x = 0, y = 0, z = 254, r = 12, to = { room = "plus:cinderstep", entry = 1 } }, -- (E4Link: the trailhead's own entry)
    { id = "to_flats", x = -116, y = 60, z = -314, r = 10, to = { room = "plus:e4_flats", entry = 1 } },
  },
}
