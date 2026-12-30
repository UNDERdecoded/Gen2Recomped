-- COLOSSEUM+ POSTGAME round 4 room "plus:e12_crown": E12 SUMMIT AND CUPS - THE CROWN of MT. BATTLE (COLOSSEUM_PLUS.md 9 #23;
-- LQ16 "Ashes on the Summit"). The ridge's top lands on a shelf below the peak; the CROWN STAIR climbs north to the crown
-- (y 40), a rough round of rock with the climbers' old cairn and all ORRE below. The stair is buried by a ROCKFALL (P3:
-- TypePuzzle `rubble`, ROCK; the RANGERS' loan). SUMMIT MASTER ORLA waits on the crown (E12's SUMMIT MATCH). In a +
-- save at the Ho-Oh gift's moment (LQ16): HO-OH chained on the crown (the disc's battle model by reference), CINDER by it,
-- two TOURNAMENT MASTERS holding the stair's foot behind Wes.
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local CREW = { all = { { flag = "lq16.moment" }, { flag = "lq16.done", is = false } } }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e12_crown",
  base = "M1_houseA_1F",
  title = "MT. BATTLE - THE CROWN",
  -- 1 = up from the ridge (south, facing north)
  entries = { { 0, 0, 220, 180 } },
  ground = {
    kind = "canyon", x0 = -170, z0 = -300, x1 = 170, z1 = 300, wallH = 0.6,   -- postgame5: tighter (was +-200, z1 420): no rock desert round the walk
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DUST },
    levels = { { -170, -300, 170, -60, 40 } },                    -- the crown
    blocks = { { -18, -284, 18, -256 } },                            -- postgame5: the SUMMIT SHRINE (umbral/E12Summit)
    ramps = { { -24, -60, 24, 20, 40, 0 } },                       -- the CROWN STAIR (through the rockfall)
    clear = { 0.6, 0.74, 0.9 },
    light = { amb = { 0.58, 0.6, 0.64 }, inf = { { 0.3, 0.85, 0.35, 0.95, 0.9, 0.82 } }, fog = { 900, 2600, 0.62, 0.74, 0.86 } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST },
      cliffs = { surface = "rock" },
      lumps = { { x = -110, z = 120, r = 14, h = 8 }, { x = 120, z = 90, r = 12, h = 7 }, { x = -90, y = 40, z = -220, r = 14, h = 9 }, { x = 110, y = 40, z = -200, r = 12, h = 8 } },
    },
    polish = { faces = false,
      patches = { { x = 0, z = 140, r = 60, s = "dust", tint = { 170, 164, 156 } }, { x = 0, y = 40, z = -170, r = 80, s = "dust", tint = { 176, 170, 160 } } } },
  },
  -- postgame5: the MOUNTAIN TOP (umbral/E12Summit): the crown open to the sky, the range all round, the SUMMIT SHRINE at
  -- the crown's north edge (its block in ground.blocks), pennant lines, cairns, krummholz
  backdrop = { kind = "summit", x0 = -170, z0 = -300, x1 = 170, z1 = 300, drop = -300, krumm = 0.35,
    levels = { { -170, -300, 170, -60, 40 } },
    shrine = { 0, -270, 40, f = 0 },
    poles = { { { -30, -70, 40, 24 }, { 30, -70, 40, 24 } }, { { -96, -150, 40, 26 }, { -40, -116, 40, 24 } }, { { 44, -116, 40, 24 }, { 100, -150, 40, 26 } },
      { { -40, -262, 40, 30 }, { -110, -236, 40, 26 } }, { { 40, -262, 40, 30 }, { 110, -236, 40, 26 } }, { { -40, 236, 0, 26 }, { 40, 236, 0, 26 } } },
    cairns = { { -130, -190, 40, 1.2 }, { 132, -176, 40, 1.0 }, { -120, 150, 0, 1.0 }, { 110, 40, 0, 0.9 } },
  },
  shape = {
    cell = 6, fill = "rock", every = 3, tall = 12, low = 5, crags = 0,   -- postgame5: a low rim (was 90): the crown open to the sky
    rockY = { { -170, -300, 170, -60, 40 } },
    open = { { -24, -60, 24, 20 } },                               -- the crown stair
    paths = {
      { pts = { { 0, 264 }, { 0, 200 }, { -30, 140 }, { 0, 80 }, { 0, 30 } }, w = { 64, 80, 88, 88, 64 } },   -- the shelf below the crown (a ledge path: the drop and the range past its low rim)
      { pts = { { 0, -66 }, { 0, -130 }, { 0, -200 }, { 0, -246 } }, w = { 60, 150, 170, 120 } },             -- the crown (postgame5: up to the shrine)
    },
    discs = { { 0, -170, 76 }, { -110, -190, 44 }, { 110, -190, 44 } },   -- (postgame5: the shelf's two side nooks closed)
    pillars = { { -86, 128, 17 }, { -66, -92, 13 }, { 66, -98, 13 }, { -78, -206, 13 }, { 80, -212, 12 }, { -122, -160, 14 }, { 126, -160, 12 }, { 40, -128, 10 }, { -100, -238, 12 }, { -46, -244, 10 }, { 50, -248, 10 }, { -92, -118, 11 }, { 94, -124, 11 } },   -- postgame5: OUTCROPS standing in the walk (sculpted rock)
  },
  lava = { ns = "e12" },
  fx = { embers = 0, haze = { 0.8, 0.86, 0.94, 0.05 } },
  look = {
    -- LQ16: the RAINBOW over the crown (soft coloured glows in an arc) while the crew holds HO-OH
    glows = {
      { -120, 150, -230, 46, c = { 1, 0.3, 0.3 }, a = 0.22, when = CREW }, { -70, 190, -240, 46, c = { 1, 0.75, 0.3 }, a = 0.22, when = CREW },
      { 0, 205, -245, 46, c = { 0.5, 1, 0.45 }, a = 0.22, when = CREW }, { 70, 190, -240, 46, c = { 0.4, 0.6, 1 }, a = 0.22, when = CREW },
      { 120, 150, -230, 46, c = { 0.7, 0.4, 1 }, a = 0.22, when = CREW },
      { 0, 60, -200, 30, c = { 0.6, 0.2, 0.8 }, a = 0.35, pulse = 2.2, when = CREW },   -- the brand's dark pulse on HO-OH
    },
  },
  -- HO-OH chained on the crown (the disc's model by reference) until LQ16 is done
  legendShow = { species = 250, x = 0, y = 3, z = -220, f = 0, h = 26, when = CREW }, -- cpcanim5: y counts from the crown's floor (40 u) since LegendGround: it hung 40 u over its clamps, smaller than a man
  obstacles = {
    { id = "e12_rockfall", kind = "type", thing = "rubble", x = 0, y = 0, z = 10, f = 0, w = 54, d = 16, h = 30, flag = "e12.rockfall",
      look = "e12.rockfall_look", hint = "e12.rockfall_hint", solvedLine = "e12.rockfall_solved", doneLook = "e12.rockfall_done" },
  },
  npcs = {
    { id = "e12_orla", char = 19, x = -60, y = 40, z = -150, f = 0, talk = "e12.talk_orla", name = "e12.orla_name", when = { flag = "e12.gold" } },
    { id = "lq16_cinder", char = 108, x = 40, y = 40, z = -170, f = 0, talk = "lq16.talk_cinder", name = "lq16.cinder_name", when = CREW },
    { id = "e12_master_w", char = 29, x = -50, y = 0, z = 60, f = 180, talk = "lq16.crown", name = "e12.master_name", when = CREW },
    { id = "e12_master_e", char = 30, x = 50, y = 0, z = 60, f = 180, talk = "lq16.crown", name = "e12.master_name", when = CREW },
  },
  triggers = {
    { id = "e12_crown_in", x = 0, y = 40, z = -90, w = 60, d = 14, h = 30, script = "e12.crown_in", when = { all = { { flag = "e12.seen_crown", is = false }, { flag = "e12.gold" } } }, uxHint = false },
    { id = "lq16_crown_at", x = 0, y = 40, z = -100, w = 70, d = 20, h = 30, script = "lq16.crown", when = { all = { CREW, { flag = "lq16.seen", is = false } } }, uxHint = false },
  },
  props = {
    -- postgame5: the density pass - boulders and outcrops over the open floor, never within 16-28 u of a passage's
    -- centre line (the designed ways stay clear) nor near a door, entry, person or trigger (lua5/scatter.lua)
    { id = "pg5_rock90", piece = "desert.rock_cluster", x = -64, y = 40, z = -234, f = 40, scale = 0.8 },   -- (by hand: the crown's west side)
    { id = "pg5_rock91", piece = "desert.rock_pair_low", x = -130, y = 40, z = -220, f = 120, scale = 0.9 },
    { id = "pg5_rock92", piece = "desert.rock_trio", x = 70, y = 40, z = -136, f = 200, scale = 0.8 },
    { id = "pg5_rock01", piece = "desert.rock_cluster", x = 10, y = 0, z = 176, f = 317, scale = 0.95 },
    { id = "pg5_rock02", piece = "desert.rock_pair_tall", x = -38, y = 0, z = 176, f = 280, scale = 0.70 },
    { id = "pg5_rock03", piece = "desert.rock_trio", x = -62, y = 0, z = 160, f = 46, scale = 0.95 },
    { id = "pg5_rock04", piece = "desert.rock_pair_low", x = -6, y = 0, z = 152, f = 305, scale = 0.90 },
    { id = "pg5_rock05", piece = "desert.stone_peak_a", x = -46, y = 0, z = 128, f = 74, scale = 0.35 },
    { id = "pg5_rock06", piece = "desert.rock_flat_b", x = 10, y = 0, z = 128, f = 247, scale = 0.80 },
    { id = "pg5_rock07", piece = "desert.rock_cluster", x = -30, y = 0, z = 96, f = 36, scale = 0.95 },
    { id = "pg5_rock08", piece = "desert.rock_pair_tall", x = 18, y = 0, z = 88, f = 150, scale = 0.70 },
    { id = "pg5_rock09", piece = "desert.rock_trio", x = -46, y = 40, z = -88, f = 200, scale = 0.95 },
    { id = "pg5_rock10", piece = "desert.rock_pair_low", x = 34, y = 40, z = -88, f = 314, scale = 0.90 },
    { id = "pg5_rock12", piece = "desert.rock_flat_b", x = 26, y = 40, z = -128, f = 213, scale = 0.80 },
    { id = "pg5_rock13", piece = "desert.rock_cluster", x = -22, y = 40, z = -128, f = 145, scale = 0.95 },
    { id = "pg5_rock14", piece = "desert.rock_pair_tall", x = -22, y = 40, z = -168, f = 102, scale = 0.70 },
    { id = "pg5_rock15", piece = "desert.rock_trio", x = -150, y = 40, z = -168, f = 287, scale = 0.95 },
    { id = "pg5_rock16", piece = "desert.rock_pair_low", x = -118, y = 40, z = -176, f = 87, scale = 0.90 },
    { id = "pg5_rock17", piece = "desert.stone_peak_a", x = 90, y = 40, z = -176, f = 199, scale = 0.35 },
    { id = "pg5_rock18", piece = "desert.rock_flat_b", x = -70, y = 40, z = -192, f = 199, scale = 0.80 },
    { id = "pg5_rock19", piece = "desert.rock_cluster", x = -94, y = 40, z = -208, f = 302, scale = 0.95 },
    { id = "pg5_rock20", piece = "desert.rock_pair_tall", x = 58, y = 40, z = -208, f = 239, scale = 0.70 },
    { id = "pg5_rock21", piece = "desert.rock_trio", x = -150, y = 40, z = -208, f = 266, scale = 0.95 },
    { id = "pg5_rock22", piece = "desert.rock_pair_low", x = -54, y = 40, z = -216, f = 260, scale = 0.90 },
    { id = "pg5_rock23", piece = "desert.stone_peak_a", x = 90, y = 40, z = -224, f = 178, scale = 0.35 },
    { id = "pg5_rock24", piece = "desert.rock_flat_b", x = -126, y = 40, z = -224, f = 308, scale = 0.80 },
    { id = "pg5_rock26", piece = "desert.rock_pair_tall", x = 42, y = 40, z = -280, f = 59, scale = 0.70 },
    { id = "crown_cairn", piece = "desert.rock_stack", x = -100, y = 40, z = -230, f = 0, scale = 0.7 },
    { id = "crown_rocks_e", piece = "desert.rock_pair_tall", x = 130, y = 40, z = -240, f = 0, scale = 0.55 },
    { id = "crown_post", piece = "original3.lantern_post", x = 60, y = 40, z = -110, f = 0 },
    { id = "chains_w", piece = "cipher_lab.floor_clamp", x = -24, y = 40, z = -214, f = 0, scale = 1.2, solid = false, when = CREW },
    { id = "chains_e", piece = "cipher_lab.floor_clamp", x = 24, y = 40, z = -214, f = 0, scale = 1.2, solid = false, when = CREW },
    { id = "crew_crates", piece = "cipher_lab.metal_crates", x = 120, y = 40, z = -150, f = 20, scale = 0.55, when = CREW },
    { id = "shelf_rocks_w", piece = "desert.rock_cluster", x = -110, y = 0, z = 170, f = 0, scale = 0.5 },
    { id = "shelf_rocks_e", piece = "desert.rock_pair_low", x = 110, y = 0, z = 130, f = 60, scale = 0.5 },
    { id = "shelf_pine", piece = "relic_forest.tree_pine_a", x = -96, y = 0, z = 230, f = 0, scale = 0.4 },
    { id = "shelf_bush", piece = "mt_battle.bush_a", x = 100, y = 0, z = 200, f = 0 },
    { id = "crown_bush_w", piece = "mt_battle.bush_c", x = -120, y = 40, z = -130, f = 0 },   -- postgame5: shrubs on the crown's rim
    { id = "crown_bush_e", piece = "mt_battle.bush_e", x = 124, y = 40, z = -226, f = 0 },
  },
  finds = { { id = "crown_f1", x = 120, z = -200, item = 71, n = 1, hidden = true } },
  doors = {
    { id = "to_ridge", x = 0, y = 0, z = 252, r = 10, to = { room = "plus:e12_ridge", entry = 2 } },
  },
}
