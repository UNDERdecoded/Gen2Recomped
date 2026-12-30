-- COLOSSEUM+ POSTGAME round 3 room "plus:e4_flats": E4 THE DRY SEASON - THE ASH FLATS, the SUNSCAR CALDERA's floor
-- (COLOSSEUM_PLUS.md 3.5 E4, 9 #13). Down through the rim's notch onto the crater floor: grey ash, magma lakes left by the
-- last flow, and THE FLOW itself - a lava river crawling across the caldera from the east wall to the west.
--   * the SOUTH BANK: the way in from the notch, a west nook (HALE's dropped satchel: a lore note), an east shelf (DRILL
--     HAND BRIX, sight; + Shadow DUGTRIO);
--   * THE FLOW (P3 THE CRUST LOBES): five lobes of cooling crust hardening in a WAVE from the south bank to the north
--     (an 8 s beat, 5 s crust, the last 1.3 s glowing; each lobe 0.9-1.1 s behind the one before), by an ISLAND of old
--     rock in the middle: walk the wave. A lobe melting under Wes sets him back on the south bank (6 % HP, never a faint;
--     plus/lava/LavaField crusts - the rift's rafts are a river straight across, this is a diagonal chain);
--   * the NORTH BANK: two loose steam vents on the way (walk round them in time), LIEUTENANT SOREN (+ Shadow SOLROCK),
--     the way north to KESSIT DRILLING's DRAIN HEAD (plus:e4_head) between the caldera's inner walls.
-- The ORRE LOOK as the rim (D2_magma_1 rock / ash / banks by reference, mt_battle spires / magma rocks, desert rocks),
-- the lava / falls / glow / embers / haze TownFx's + plus/lava's (LavaShape fill = "lava": magma lakes sunk below their
-- banks round winding causeways; LavaRock / LavaGlow).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local ASH = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 30 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
-- THE CRUST LOBES (a diagonal wave, south bank -> island -> north bank)
local LOBES = {
  { id = "lobe1", x0 = -110, z0 = 96, x1 = -62, z1 = 120, period = 8, solid = 5.0, warn = 1.3, phase = 0 },
  { id = "lobe2", x0 = -86, z0 = 72, x1 = -38, z1 = 96, period = 8, solid = 5.0, warn = 1.3, phase = -1.0 },
  { id = "lobe3", x0 = -60, z0 = 48, x1 = -12, z1 = 72, period = 8, solid = 5.0, warn = 1.3, phase = -2.0 },
  { id = "lobe4", x0 = 10, z0 = -4, x1 = 58, z1 = 20, period = 8, solid = 5.0, warn = 1.3, phase = -4.4 },
  { id = "lobe5", x0 = 34, z0 = -28, x1 = 82, z1 = -4, period = 8, solid = 5.0, warn = 1.3, phase = -5.4 },
}
return {
  kind = "room",
  outdoors = true,
  id = "plus:e4_flats",
  base = "M1_houseA_1F",
  title = "SUNSCAR CALDERA - ASH FLATS",
  -- 1 = in through the rim's notch (the south bank, facing north); 2 = back from the drain head (the north end, facing the camera)
  entries = { { 0, 0, 236, 180 }, { 0, 0, -268, 0 } },
  ground = {
    kind = "canyon", x0 = -260, z0 = -320, x1 = 260, z1 = 440, wallH = 0.6,
    dress = { floor = ASH, wall = WALL, trim = WALL, plate = PLATE },
    clear = { 0.4, 0.18, 0.12 },
    light = { amb = { 0.48, 0.38, 0.34 }, inf = { { 0.2, 0.85, 0.45, 0.9, 0.6, 0.42 } },
      pts = { { -40, 16, 60, 1.0, 0.45, 0.16, k = { 1, 0.003, 0.00006 } }, { 120, 16, 40, 1.0, 0.45, 0.16, k = { 1, 0.003, 0.00006 } },
        { -160, 16, 40, 0.9, 0.42, 0.16, k = { 1, 0.003, 0.00006 } }, { 0, 50, -280, 0.8, 0.5, 0.3, k = { 1, 0.004, 0.0001 } } },
      fog = { 800, 2200, 0.4, 0.2, 0.13 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ASH },
      sink = 0, -- polishC2: the FLOW at the floor's level (at 9 the cut channel left LavaShape's 6 u row rects under the ash floor - only TownFx's shimmer sheets showed, a pale banded veil; the lava now glows, cracks and drifts)
      cliffs = { surface = "rock" },
      lumps = {
        { x = -200, y = -9, z = 60, r = 12, h = 24 }, { x = 160, y = -9, z = 90, r = 13, h = 28 }, { x = 220, y = -9, z = 10, r = 10, h = 18 },
        { x = -150, y = -9, z = -10, r = 9, h = 16 }, { x = 120, y = -9, z = -20, r = 11, h = 20 },
        { x = -236, z = 250, r = 16, h = 12 }, { x = 236, z = 240, r = 16, h = 13 }, { x = -236, z = -200, r = 14, h = 12 }, { x = 236, z = -220, r = 15, h = 13 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = 0, z = 210, r = 70, s = "ash", tint = { 140, 124, 116 } }, { x = 0, z = 34, r = 30, s = "bank", tint = { 120, 100, 92 } },
        { x = 0, z = -170, r = 80, s = "ash", tint = { 136, 120, 112 } }, { x = -170, z = 190, r = 34, s = "ash", tint = { 124, 108, 100 } } },
    },
  },
  backdrop = { kind = "ash", x0 = -260, z0 = -320, x1 = 260, z1 = 440 }, -- (prologue/P1Backdrop "ash", umbral/E4Link: no void past the caldera)
  shape = {
    cell = 6, fill = "lava", every = 3, tall = 64, low = 10, crags = 0.015, oldRim = true, -- cpmap5 (lava/LavaRock LIP0)
    flow = { -1, 0.15, 0.45 }, -- polishC2: THE FLOW crawls east -> west (its own direction; LavaShape's default ran it north)
    rockTint = { 236, 190, 166 },   -- postgame5: the sculpted rock a shade lighter (its grain reads)
    -- the caldera's inner walls round the floor (rock), MAGMA POOLS left by the last flow (lava) in the floor's corners
    fillRects = { { -260, -320, 260, -236, fill = "rock" }, { -260, -320, -214, 440, fill = "rock" }, { 214, -320, 260, 440, fill = "rock" },
      { -260, 206, 260, 440, fill = "rock" }, { -260, -236, 260, -150, fill = "rock" } }, -- the caldera's inner walls; the floor's lava is the flow + its pools
    -- THE FLOW is lava fill (LavaShape: blocked, drawn as lava); open = the five lobes (plus/lava crusts) and the island
    open = { { -110, 96, -62, 120 }, { -86, 72, -38, 96 }, { -60, 48, -12, 72 }, { -30, 20, 30, 48 }, { 10, -4, 58, 20 }, { 34, -28, 82, -4 } },
    region = { -260, -320, 260, 440 },   -- postgame5: to the floor box's south edge (z 280-440 was open floor past the notch)
    paths = {
      -- the SOUTH BANK: a broad ash shelf from the notch to the flow (the lobes start at its west end)
      { pts = { { 0, 284 }, { 0, 220 }, { -40, 176 }, { -86, 144 } }, w = { 60, 100, 90, 44 } },
      { pts = { { -40, 180 }, { -110, 200 }, { -170, 190 } }, w = { 90, 70, 50 } },
      { pts = { { 0, 220 }, { 90, 190 }, { 150, 168 } }, w = { 70, 60, 60 } },
      -- the NORTH BANK: a broad floor from the last lobe to the drain head's gap
      { pts = { { 58, -30 }, { 40, -90 }, { 0, -130 }, { -20, -180 }, { 0, -240 }, { 0, -324 } }, w = { 48, 120, 190, 170, 110, 50 } },
      { pts = { { 0, -130 }, { 90, -160 }, { 130, -186 } }, w = { 90, 80, 60 } },
    },
    discs = { { 150, 168, 40 }, { -170, 186, 34 }, { 130, -186, 34 } },
  },
  lava = {
    ns = "e4",
    crusts = LOBES,
    cracks = {
      { pts = { { -60, 190 }, { -20, 176 }, { 20, 186 } }, w = 2.0, ph = 0.3 },
      { pts = { { 40, -60 }, { 10, -100 }, { -20, -110 } }, w = 2.2, ph = 1.2 },
      { pts = { { -20, -200 }, { 20, -214 }, { 30, -250 } }, w = 1.8, ph = 2.2 },
      { pts = { { 100, 180 }, { 130, 160 } }, w = 1.6, ph = 2.9 },
    },
    glows = { { 0, 10, 50, 30, c = { 1, 0.45, 0.15 }, a = 0.3, pulse = 3 }, { 0, 30, -290, 24, c = { 1, 0.5, 0.25 }, a = 0.25 } },
  },
  fx = {
    -- the lava under the five lobes (the rest of THE FLOW is LavaShape's fill)
    lava = { { -110, 96, -62, 120, 0, flow = { 1, 0, 0.45 } }, { -86, 72, -38, 96, 0, flow = { 1, 0, 0.45 } }, { -60, 48, -12, 72, 0, flow = { 1, 0, 0.45 } },
      { 10, -4, 58, 20, 0, flow = { 1, 0, 0.45 } }, { 34, -28, 82, -4, 0, flow = { 1, 0, 0.45 } } },
    vents = { { -120, 0, 230 }, { 200, 0, 150, dark = true }, { -190, 0, -150 }, { 160, 0, -260, dark = true }, { 40, 0, -230 } },
    embers = 50,
    haze = { 1, 0.4, 0.16, 0.08 },
  },
  obstacles = {
    { id = "e4_flow_sign", kind = "sign", x = -40, y = 0, z = 146, f = 0, look = "e4.flow_sign", piece = "original3.signpost_old" },
    -- the north bank's loose vents (walk round them in time)
    { id = "e4_vent_n1", kind = "vent", x = 30, y = 0, z = -100, r = 10, period = 2.8, burst = 1.2, phase = 0.5, look = "e4.vent_sign" },
    { id = "e4_vent_n2", kind = "vent", x = -26, y = 0, z = -160, r = 10, period = 2.6, burst = 1.1, phase = 1.5, look = "e4.vent_sign" },
  },
  npcs = {
    { id = "e4_brix", char = 30, x = 140, y = 0, z = 172, f = 270, trainer = "e4.brix", sight = 60, name = "e4.brix_name" },
    { id = "e4_soren", char = 108, x = 10, y = 0, z = -212, f = 0, trainer = "e4.soren", sight = 60, name = "e4.soren_name" },
  },
  triggers = {
    { id = "e4_flats_in", x = 0, y = 0, z = 220, w = 50, d = 14, script = "e4.flats_in", when = { flag = "e4.seen_flats", is = false }, uxHint = false },
    { id = "e4_satchel", x = -170, y = 0, z = 186, w = 16, d = 12, script = "e4.satchel", uxHint = "clue" },
    { id = "e4_crossed", x = 50, y = 0, z = -60, w = 60, d = 12, script = "e4.crossed", when = { flag = "e4.crossed", is = false }, uxHint = false },
  },
  zones = { { id = "e4_flats_wild", x = 0, y = 0, z = -150, w = 120, d = 60, h = 30, table = "dex_post.caldera_vents", rate = 0.03 } },
  props = {
    -- postgame5: the density pass - boulders and outcrops over the open floor, never within 17-28 u of a passage's
    -- centre line (the designed ways stay clear) nor near a door, entry, person or trigger (lua5/scatter.lua)
    { id = "pg5_rock01", piece = "original3.basalt_rock", x = -24, y = 0, z = 308, f = 150, scale = 1.30 },
    { id = "pg5_rock02", piece = "desert.rock_cluster", x = -120, y = 0, z = 236, f = 201, scale = 0.80 },
    { id = "pg5_rock03", piece = "mt_battle.magma_rock", x = 72, y = 0, z = 228, f = 133, scale = 0.60 },
    { id = "pg5_rock04", piece = "desert.rock_pair_tall", x = 96, y = 0, z = 156, f = 320, scale = 0.60 },
    { id = "pg5_rock05", piece = "desert.rock_trio", x = 0, y = 0, z = 156, f = 28, scale = 0.80 },
    { id = "pg5_rock06", piece = "original3.basalt_rock", x = 144, y = 0, z = 132, f = 54, scale = 1.00 },
    { id = "pg5_rock07", piece = "original3.basalt_rock", x = -64, y = 0, z = 108, f = 198, scale = 1.30 },
    { id = "pg5_rock08", piece = "desert.rock_cluster", x = -104, y = 0, z = 100, f = 305, scale = 0.80 },
    { id = "pg5_rock09", piece = "mt_battle.magma_rock", x = -40, y = 0, z = 76, f = 245, scale = 0.60 },
    { id = "pg5_rock10", piece = "desert.rock_pair_tall", x = 40, y = 0, z = 4, f = 222, scale = 0.60 },
    { id = "pg5_rock11", piece = "desert.rock_trio", x = 80, y = 0, z = -12, f = 38, scale = 0.80 },
    { id = "pg5_rock12", piece = "original3.basalt_rock", x = -16, y = 0, z = -36, f = 27, scale = 1.00 },
    { id = "pg5_rock13", piece = "original3.basalt_rock", x = -88, y = 0, z = -68, f = 236, scale = 1.30 },
    { id = "pg5_rock14", piece = "desert.rock_cluster", x = 8, y = 0, z = -68, f = 328, scale = 0.80 },
    { id = "pg5_rock15", piece = "mt_battle.magma_rock", x = 96, y = 0, z = -84, f = 331, scale = 0.60 },
    { id = "pg5_rock16", piece = "desert.rock_pair_tall", x = -16, y = 0, z = -100, f = 86, scale = 0.60 },
    { id = "pg5_rock17", piece = "desert.rock_trio", x = -80, y = 0, z = -116, f = 317, scale = 0.80 },
    { id = "pg5_rock18", piece = "original3.basalt_rock", x = 64, y = 0, z = -116, f = 91, scale = 1.00 },
    { id = "pg5_rock19", piece = "original3.basalt_rock", x = 120, y = 0, z = -132, f = 102, scale = 1.30 },
    { id = "pg5_rock20", piece = "desert.rock_cluster", x = -88, y = 0, z = -156, f = 116, scale = 0.80 },
    { id = "pg5_rock21", piece = "mt_battle.magma_rock", x = 24, y = 0, z = -172, f = 326, scale = 0.60 },
    { id = "pg5_rock22", piece = "desert.rock_pair_tall", x = -48, y = 0, z = -188, f = 78, scale = 0.60 },
    { id = "pg5_rock23", piece = "desert.rock_trio", x = 56, y = 0, z = -188, f = 1, scale = 0.80 },
    { id = "pg5_rock24", piece = "original3.basalt_rock", x = 56, y = 0, z = -228, f = 159, scale = 1.00 },
    { id = "pg5_rock25", piece = "original3.basalt_rock", x = -64, y = 0, z = -228, f = 252, scale = 1.30 },
    { id = "pg5_rock26", piece = "desert.rock_cluster", x = -48, y = 0, z = -260, f = 172, scale = 0.80 },
    -- the south bank: the notch's foot, spires, the station's stakes, HALE's satchel
    { id = "s_spire_w", piece = "mt_battle.magma_spire", x = -200, y = 0, z = 250, f = 20, scale = 0.5, solid = false },
    { id = "s_spire_e", piece = "mt_battle.magma_spire", x = 200, y = 0, z = 254, f = 200, scale = 0.55, solid = false },
    { id = "s_rock", piece = "original3.basalt_rock", x = 60, y = 0, z = 250, f = 0 },
    { id = "s_stake_a", piece = "cipher_lab.pipe_post_a", x = -60, y = 0, z = 130, f = 0, scale = 0.6 },
    { id = "s_lantern", piece = "lights.barrel_lantern", x = -110, y = 0, z = 140, f = 0, solid = false },
    { id = "satchel", piece = "outskirt.crate_weathered_b", x = -182, y = 0, z = 174, f = 30, scale = 0.35, solid = false },
    { id = "e_drums", piece = "under.barrels_pair", x = 176, y = 0, z = 150, f = 0 },
    { id = "e_crates", piece = "cipher_lab.metal_crates", x = 170, y = 0, z = 196, f = 0, scale = 0.6 },
    -- the island (old rock) and the flow's crags
    { id = "isl_rock", piece = "mt_battle.magma_rock", x = 0, y = 0, z = 30, f = 40, scale = 0.3, solid = false },
    -- the north bank: the lines' marker posts toward the derrick, spires against the inner walls
    { id = "n_stake", piece = "cipher_lab.pipe_post_b", x = 70, y = 0, z = -46, f = 0, scale = 0.7 },
    { id = "n_lantern", piece = "lights.barrel_lantern", x = -50, y = 0, z = -120, f = 0, solid = false },
    { id = "n_spire_w", piece = "mt_battle.magma_spire", x = -120, y = 0, z = -240, f = 60, scale = 0.6, solid = false },
    { id = "n_spire_e", piece = "mt_battle.magma_spire", x = 150, y = 0, z = -220, f = 300, scale = 0.6, solid = false },
    { id = "n_pipe", piece = "pyrite.pipe_l", x = 60, y = 0, z = -280, f = 0, scale = 0.8, solid = false },
    { id = "n_lamp", piece = "lights.red_light_bar", x = 0, y = 40, z = -318, f = 0, solid = false },
    { id = "n_vent_a", piece = "original3.lava_vent", x = 30, y = 0, z = -100, f = 0, solid = false },
    { id = "n_vent_b", piece = "original3.lava_vent", x = -26, y = 0, z = -160, f = 0, solid = false },
  },
  finds = {
    { id = "flats_f1", x = 160, z = 196, item = 19, n = 1 },                      -- FULL RESTORE (the drill crew's crates)
    { id = "flats_f2", x = 0, z = 34, item = 68, n = 1, hidden = true },         -- RARE CANDY (the island)
    { id = "flats_f3", x = 130, z = -186, item = 95, n = 1, hidden = true },     -- FIRE STONE (the north shelf)
  },
  doors = {
    { id = "to_rim", x = 0, y = 0, z = 270, r = 10, to = { room = "plus:e4_rim", entry = 2 } },
    { id = "to_head", x = 0, y = 0, z = -306, r = 10, to = { room = "plus:e4_head", entry = 1 } },
  },
}
