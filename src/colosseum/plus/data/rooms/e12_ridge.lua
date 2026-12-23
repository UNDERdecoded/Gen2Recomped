-- COLOSSEUM+ POSTGAME round 4 room "plus:e12_ridge": E12 SUMMIT AND CUPS - THE RIDGE (COLOSSEUM_PLUS.md 9 #23). The saddle
-- between the summit trail and the crown: a narrow, winding ridge path north with the peak's rock rising behind it and the
-- slopes falling away either side. THE GALES (P2): two gusts sweep down the path (hm/HmGym11 `fan` strips facing south:
-- they blow Wes back down the ridge); each has its WINDBREAK, a slatted screen on a winch in a nook BEFORE its gust (an
-- HmObstacles lever: lowered, it cuts the gust for good - `off` = its flag). A COLLECTOR'S DIGGER between the gusts when
-- LQ16 runs. The same organic terrain as the trail (LavaShape fill = "rock", LavaRock), valley rock / dust / thin turf.
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local CREW = { all = { { flag = "lq16.moment" }, { flag = "lq16.done", is = false } } }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e12_ridge",
  base = "M1_houseA_1F",
  title = "MT. BATTLE - THE RIDGE",
  -- 1 = up from the trail (south); 2 = back from the crown (north, facing the camera)
  entries = { { 0, 0, 260, 180 }, { 0, 0, -280, 0 } },
  ground = {
    kind = "canyon", x0 = -100, z0 = -320, x1 = 100, z1 = 330, wallH = 0.6,   -- postgame5: narrower (was +-180, z1 460): the slopes fall away close
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DUST },
    clear = { 0.62, 0.74, 0.86 },
    light = { amb = { 0.56, 0.58, 0.62 }, inf = { { 0.3, 0.85, 0.35, 0.9, 0.86, 0.8 } }, fog = { 900, 2600, 0.62, 0.72, 0.82 } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, grass = GRASS },
      cliffs = { surface = "rock" },
      lumps = { { x = -60, z = 120, r = 10, h = 6 }, { x = 70, z = -60, r = 12, h = 7 }, { x = -40, z = -200, r = 10, h = 6 }, { x = 50, z = 230, r = 9, h = 5 } },
    },
    polish = { faces = false,
      patches = { { x = 0, z = 240, r = 50, s = "grass", tint = { 150, 160, 120 } }, { x = 0, z = 0, r = 60, s = "dust", tint = { 168, 162, 154 } },
        { x = 0, z = -240, r = 50, s = "dust", tint = { 172, 166, 156 } } } },
  },
  -- postgame5: the MOUNTAIN TOP (umbral/E12Summit): a true ridge - the flank drops away close on both sides
  backdrop = { kind = "summit", x0 = -100, z0 = -320, x1 = 100, z1 = 330, drop = -280, lip = 4, krumm = 0.4,
    poles = { { { -34, 292, 0, 26 }, { 34, 292, 0, 26 } }, { { 30, 130, 0, 22 }, { 70, 90, 0, 20 } }, { { -40, -100, 0, 22 }, { -80, -60, 0, 20 } },
      { { -36, -292, 0, 28 }, { 36, -292, 0, 28 } } },
    cairns = { { -60, 180, 0, 1.0 }, { 60, -110, 0, 0.9 }, { -50, -230, 0, 1.1 } },
  },
  shape = {
    cell = 6, fill = "rock", every = 3, tall = 9, low = 4, crags = 0,   -- postgame5: a low rubble lip (was 84): the ridge's back, the drop past it
    paths = {
      -- the ridge path, winding north (narrow through the gusts)
      { pts = { { 0, 304 }, { 10, 240 }, { 0, 170 }, { 0, 100 }, { -6, 40 }, { 6, -20 }, { 0, -80 }, { 0, -140 }, { 10, -200 }, { 0, -260 }, { 0, -324 } },
        w = { 60, 50, 42, 42, 46, 46, 42, 42, 46, 50, 48 } },   -- (postgame5: a touch narrower - the ridge)
      { pts = { { 10, 220 }, { 50, 204 }, { 70, 196 } }, w = { 40, 36, 40 } },     -- WINDBREAK A's nook (east; postgame5: in from x 90)
      { pts = { { -6, 40 }, { -40, 30 }, { -66, 24 } }, w = { 40, 36, 40 } },      -- WINDBREAK B's nook (west; postgame5: in from x -86)
    },
    discs = { { 70, 190, 24 }, { -66, 24, 24 }, { 0, -250, 40 } },
  },
  lava = { ns = "e12" },
  fx = { embers = 0, haze = { 0.8, 0.86, 0.94, 0.05 } },
  obstacles = {
    -- THE GALES: fans at the north end of each stretch, blowing south down the path
    { id = "e12_gale_a", kind = "fan", x = 0, y = 0, z = 40, f = 0, len = 130, w = 60, speed = 78, off = { flag = "e12.break1" }, look = "e12.gale_look" },
    { id = "e12_gale_b", kind = "fan", x = 0, y = 0, z = -150, f = 0, len = 140, w = 60, speed = 78, off = { flag = "e12.break2" }, look = "e12.gale_look" },
    { id = "e12_break1", kind = "lever", x = 76, y = 0, z = 178, f = 0, flag = "e12.break1", look = "e12.break_look", ask = "e12.break_ask" },
    { id = "e12_break2", kind = "lever", x = -72, y = 0, z = 12, f = 0, flag = "e12.break2", look = "e12.break_look", ask = "e12.break_ask" },
  },
  npcs = {
    { id = "lq16_digger_b", char = 108, x = -60, y = 0, z = 34, f = 90, trainer = "lq16.digger_b", sight = 60, name = "lq16.digger_name", when = CREW },
  },
  triggers = {
    { id = "e12_ridge_in", x = 0, y = 0, z = 246, w = 60, d = 14, script = "e12.ridge_in", when = { flag = "e12.seen_ridge", is = false }, uxHint = false },
  },
  props = {
    -- postgame5: the density pass - boulders and outcrops over the open floor, never within 17-28 u of a passage's
    -- centre line (the designed ways stay clear) nor near a door, entry, person or trigger (lua5/scatter.lua)
    { id = "pg5_rock01", piece = "desert.rock_cluster", x = 40, y = 0, z = 228, f = 354, scale = 0.80 },
    { id = "pg5_rock02", piece = "desert.rock_pair_tall", x = 24, y = 0, z = 196, f = 189, scale = 0.60 },
    { id = "pg5_rock03", piece = "desert.rock_trio", x = -16, y = 0, z = 188, f = 74, scale = 0.80 },
    { id = "pg5_rock04", piece = "desert.rock_pair_low", x = -24, y = 0, z = 100, f = 285, scale = 0.80 },
    { id = "pg5_rock05", piece = "desert.stone_peak_a", x = 16, y = 0, z = 76, f = 35, scale = 0.35 },
    { id = "pg5_rock06", piece = "desert.rock_flat_b", x = -24, y = 0, z = 68, f = 215, scale = 0.70 },
    { id = "pg5_rock07", piece = "desert.rock_cluster", x = -24, y = 0, z = -12, f = 225, scale = 0.80 },
    { id = "pg5_rock08", piece = "desert.rock_pair_tall", x = 32, y = 0, z = -20, f = 86, scale = 0.60 },
    { id = "pg5_rock09", piece = "desert.rock_trio", x = -16, y = 0, z = -60, f = 103, scale = 0.80 },
    { id = "pg5_rock10", piece = "desert.rock_pair_low", x = 24, y = 0, z = -100, f = 59, scale = 0.80 },
    { id = "pg5_rock11", piece = "desert.stone_peak_a", x = 24, y = 0, z = -180, f = 257, scale = 0.35 },
    { id = "pg5_rock12", piece = "desert.rock_flat_b", x = -8, y = 0, z = -196, f = 351, scale = 0.70 },
    { id = "pg5_rock13", piece = "desert.rock_cluster", x = 32, y = 0, z = -220, f = 55, scale = 0.80 },
    { id = "pg5_rock14", piece = "desert.rock_pair_tall", x = -16, y = 0, z = -236, f = 91, scale = 0.60 },
    -- the windbreak screens (slatted fences) by their winches, wind-bent pines, cairns, scree
    { id = "screen_a", piece = "bk_pyrite.fence", x = 30, y = 0, z = 52, f = 0, scale = 1.0, solid = false, when = { flag = "e12.break1" } },
    { id = "screen_b", piece = "bk_pyrite.fence", x = -30, y = 0, z = -138, f = 0, scale = 1.0, solid = false, when = { flag = "e12.break2" } },
    { id = "winch_a", piece = "outskirt.crate_wheel", x = 86, y = 0, z = 200, f = 270, scale = 0.6 },
    { id = "winch_b", piece = "outskirt.crate_wheel", x = -84, y = 0, z = 34, f = 90, scale = 0.6 },
    { id = "pine_a", piece = "relic_forest.tree_pine_b", x = -70, y = 0, z = 250, f = 0, scale = 0.4 },
    { id = "pine_b", piece = "relic_forest.tree_pine_d", x = 70, y = 0, z = -40, f = 0, scale = 0.38 },
    { id = "cairn_r", piece = "desert.rock_stack", x = 60, y = 0, z = -250, f = 0, scale = 0.45 },
    { id = "rocks_a", piece = "desert.rock_pair_low", x = -50, y = 0, z = 270, f = 0, scale = 0.5 },
    { id = "rocks_b", piece = "desert.rock_cluster", x = 50, y = 0, z = -200, f = 30, scale = 0.45 },
    { id = "bush_a", piece = "mt_battle.bush_e", x = 40, y = 0, z = 120, f = 0 },
    { id = "flag_pole", piece = "original3.lantern_post", x = -30, y = 0, z = -270, f = 0 },
  },
  finds = { { id = "ridge_f1", x = 72, z = 196, item = 69, n = 1, hidden = true }, { id = "ridge_f2", x = -66, z = 30, item = 23, n = 1 } },
  doors = {
    { id = "to_trail", x = 0, y = 0, z = 292, r = 10, to = { room = "plus:e12_trail", entry = 2 } },
    { id = "to_crown", x = 0, y = 0, z = -312, r = 10, to = { room = "plus:e12_crown", entry = 1 },
      when = { any = { { flag = "lq16.moment", is = false }, { flag = "lq16k.key" }, { flag = "lq16.seen" }, { flag = "lq16.beat_cinder" }, { flag = "lq16.done" } } } }, -- kyogre14: while the crew holds the summit, LQ16's KEY (the CROWN STAIR KEY, quests/lq16k = lq16's legendKey HAVE)
  },
}
