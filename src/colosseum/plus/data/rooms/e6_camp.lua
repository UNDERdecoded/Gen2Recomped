-- COLOSSEUM+ RAYQUAZA round 2 room "plus:e6_camp": HIGHMESA - THE WINDWARD CAMP (chapter E6 "The Elders' Trials",
-- COLOSSEUM_PLUS.md 3.5 E6, 9 #16, 31.6). The nomads' summer camp on HIGHMESA's lower terrace, under the Spire: a red
-- tableland with a low rocky lip (hm/HmGround `canyon`, as HIGHMESA above it), ASSEMBLED BY REFERENCE - Pyrite's red rock and
-- dirt, the desert's dust for the trails, the desert kit's hoodoos / arches / boulders, the library's camp tents, campfire,
-- ruin columns, rope coils, dry grass and lanterns; ORIGINAL (plus/spire/SpireLook): the SPIRE far north past the cloud bank,
-- SKELL's AIRSHIP at its crown, the sea of cloud round the plateau.
-- The plan is no box: the NOMADS' WAY tops out on the south lip; the CAMP's ring of tents round the HEARTH in the middle; west,
-- the GALE RING on a raised terrace (standing stones round a beaten floor - ELDER HALDIS); east, the SUN DAIS (old paving level with the camp; its great
-- lamp - ELDER IVRA); the herd's TROPIUS GROVE in the south-east; north, a rise and the SINGING CAVE's mouth in the cliff.
-- The three WIND-LANTERNS (the TRIAL OF THE LIGHT) stand on the grove's knoll, in the GALE RING and on the north rise: the
-- route between them is ~ 900 u (13 s at a run; the LIGHT hold is 20 s - plus/spire/HighmesaRules).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local CAPTIVE = { flag = "lq09.takeover", is = false }
local L1, L2, L3 = { flag = "e6.l1" }, { flag = "e6.l2" }, { flag = "e6.l3" }
local LIT = { flag = "e6.trial_light" }
return {
  kind = "room",
  id = "plus:e6_camp",
  base = "M1_houseA_1F",
  title = "HIGHMESA - WINDWARD CAMP",
  outdoors = true, -- mapmarks2: an open-air camp - FLY works from here (hm/HmFly.outdoors)
  townMap = { near = "D1_out", at = { 222, 128 }, entry = 1, title = "WINDWARD CAMP", blurb = "mapmarks.windward_camp", visitedIf = { flag = "e6.arrived" } }, -- mapmarks1: the nomads' camp on the HIGHMESA, north-west of the lab whose trail climbs to it; lands at the NOMADS' WAY's top
  densityClass = "outdoor town", -- legends31: WINDWARD CAMP is a settlement on the town map (tents, the fire, its people), not wild country - its "canyon" ground is the look (as cinderstep / sq22_alleys)
  -- 1 = up the NOMADS' WAY (the south lip); 2 = out of the SINGING CAVE (the north rise)
  entries = { { 0, 0, 214, 180 }, { 0, 16, -232, 0 }, { -84, 16, -270, 180 } },   -- rayquaza3: 3 = back up the COLD CAVES' cleft (E7 / LQ11)
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "canyon", x0 = -430, z0 = -580, x1 = 430, z1 = 430,   -- rayquaza3: bounds past the camera's frame (the rock runs on)
    wallH = 8,
    blocks = {},   -- rayquaza3: the old straight lip blocks went (the shape's rock is the rim)
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SLAB },
    plates = { { -232, -64, -116, 70, 0.5 }, { 124, -54, 226, 36, 0.6 } },   -- the ring's beaten floor, the dais' old paving
    levels = {
      { -236, -66, -112, 74, 12 },      -- the GALE RING's terrace (west)
      { -100, -300, 100, -244, 16 },    -- the north rise under the cave's mouth
    },
    ramps = {
      { -112, -14, -82, 34, 12, 0, axis = "x" },       -- down off the ring's terrace (east steps)
      { -34, -244, 34, -212, 16, 0, axis = "z" },      -- the north rise's stair
    },
    polish = { doorways = { { x = 0, z = -306, y = 16, f = 0, kind = "rock", w = 26, h = 30, depth = 22 }, { x = -84, z = -306, y = 16, f = 0, kind = "rock", w = 20, h = 26, depth = 12, tint = { 196, 212, 236 } } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 4, peaks = 4, tint = { 200, 150, 120 } }, scree = { n = 2.8, r = 7, h = 5 },
      surfaces = { trail = DUST },
      trails = {
        { pts = { { 0, 246 }, { 10, 190 }, { -8, 130 }, { 0, 60 }, { -10, -40 }, { 0, -150 }, { 0, -212 } }, w = 26, lift = 1.0, tint = { 214, 190, 160 } },
        { pts = { { -6, 40 }, { -50, 14 }, { -82, 10 } }, w = 16, lift = 1.0, tint = { 206, 182, 152 } },    -- to the ring
        { pts = { { 6, 30 }, { 50, 0 }, { 92, -4 } }, w = 16, lift = 1.0, tint = { 206, 182, 152 } },         -- to the dais
        { pts = { { 10, 150 }, { 90, 150 }, { 176, 150 } }, w = 14, lift = 1.0, tint = { 206, 182, 152 } },   -- to the grove
      },
      relief = { seed = 61, noise = { amp = 1.6, scale = 44 }, trails = 1.3,
        mounds = { { -200, 190, 40, 26, 9, 20 }, { 210, 210, 36, 22, 8, -15 }, { -200, 120, 30, 26, 7, 10 }, { 220, 90, 28, 24, 7, 0 },
          { -170, -190, 40, 30, 9, 15 }, { 190, -190, 44, 30, 9, 5 }, { 80, -120, 26, 18, 5, -10 }, { -80, -130, 26, 18, 5, 20 } },
        flat = { { 0, 214, 26 }, { 0, 70, 60 }, { 196, 150, 24 }, { -176, 6, 50 }, { 176, -10, 44 }, { 0, -270, 40 }, { 0, -170, 24 } },
        shade = { k = 0.32 } } },
    clear = { 0.56, 0.7, 0.92 },
    light = { amb = { 0.66, 0.64, 0.62 }, inf = { { 0.3, 0.86, 0.42, 1.0, 0.95, 0.84 } },
      pts = { { 0, 30, 70, 1.0, 0.7, 0.4, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST, bank = DIRT },
      cliffs = { surface = "rock" },
      lumps = { { x = -246, z = 200, r = 14, h = 6 }, { x = 246, z = 190, r = 14, h = 6 }, { x = -246, z = -80, r = 14, h = 7 }, { x = 246, z = -60, r = 14, h = 7 } },
    },
  },
  -- rayquaza3 (doc 23, the no-box rule): where Wes walks on the terrace; everything else in the bounds is the plateau's own
  -- broken rock (plus/lava/LavaShape -> polish/PolishShape -> LavaRock sculpted): irregular rims, outcrops, tall behind,
  -- low on the camera side - the camera never reaches the bounds, no lip over a void
  shape = {
    cell = 8, fill = "rock", tall = 64, low = 14, seed = 611, run = 30, edgeRocks = 0.16,
    open = { { -236, -66, -112, 74 }, { -100, -300, 100, -244 }, { -112, -14, -82, 34 }, { -34, -244, 34, -212 } },
    discs = { { 0, 70, 150 }, { -60, 150, 70 }, { 80, 130, 60 }, { 190, 160, 66 }, { 176, -10, 70 }, { -174, 4, 80 }, { 0, -120, 80 },
      { 110, -220, 40 }, { -150, -110, 40 } },
    paths = {
      { pts = { { 0, 244 }, { 10, 200 }, { -8, 130 } }, w = { 64, 110, 120 } },
      { pts = { { 0, 60 }, { -10, -40 }, { 0, -150 }, { 0, -236 } }, w = { 140, 120, 110, 96 } },
      { pts = { { 40, -100 }, { 90, -180 }, { 120, -232 } }, w = 60 },
      { pts = { { 60, 40 }, { 120, 0 }, { 176, -10 } }, w = 90 },
      { pts = { { 60, 140 }, { 140, 170 }, { 200, 160 } }, w = 80 },
    },
    pillars = { { -150, 200, 14 }, { 120, 64, 10 }, { -60, -190, 12 }, { 230, 40, 12 } },
  },
  fx = { haze = { 0.86, 0.9, 1.0, 0.04 } },
  look = {
    cam = { dist = 300, pitch = 0.8 },
    pools = { { 0, 70, 50, c = { 1.0, 0.7, 0.4 }, a = 0.28 }, { -176, 6, 60, c = { 1.0, 0.92, 0.72 }, a = 0.12 }, { 176, -10, 50, c = { 1.0, 0.9, 0.6 }, a = 0.14 },
      { 176, -10, 70, c = { 1.0, 0.82, 0.4 }, a = 0.22, when = LIT }, { 0, -270, 40, c = { 0.8, 0.85, 1.0 }, a = 0.12 } },
    birds = { { 0, -200, 220, 160, n = 5, speed = 0.25, c = { 60, 48, 40 } }, { 140, 140, 120, 120, n = 3, speed = -0.2, c = { 60, 48, 40 } } },
    dust = { rate = 18, x0 = -250, z0 = -290, x1 = 250, z1 = 240, h = 30, c = { 1, 0.92, 0.82 }, a = 0.45, wind = 10 },
    mist = { { 0, 420, 400, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.16 }, { -420, -100, 300, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.14 }, { 420, -100, 300, y = -40, c = { 0.95, 0.95, 0.98 }, a = 0.14 } },
    glows = {
      { 0, 18, 70, 16, c = { 1.0, 0.6, 0.25 }, a = 0.6, pulse = 3 },                                    -- the camp's hearth
      { 196, 18, 150, 10, c = { 1.0, 0.75, 0.35 }, a = 0.85, pulse = 4, when = L1 },                   -- the WIND-LANTERNS while they burn
      { -152, 30, 0, 10, c = { 1.0, 0.75, 0.35 }, a = 0.85, pulse = 4, when = L2 },
      { 120, 34, -230, 10, c = { 1.0, 0.75, 0.35 }, a = 0.85, pulse = 4, when = L3 },
      { -84, 26, -296, 18, c = { 0.6, 0.85, 1.0 }, a = 0.45, pulse = 1.6, when = { flag = "e7.asked" } },   -- rayquaza3: the cleft's cold breath
      { 186, 34, -16, 26, c = { 1.0, 0.85, 0.45 }, a = 0.6, pulse = 1.4, when = LIT },                 -- the SUN DAIS's great lamp, flared
    },
    grade = { 1.0, 0.96, 0.92, 0.04, vignette = 0.2 },
  },
  -- the far serpent in its chains at the Spire's crown (the disc's battle model by reference - plus/lava/LavaField captives)
  lava = {
    ns = "e6",
    captives = { { id = "rayquaza_far", species = 406, x = 60, y = 640, z = -1240, f = 200, mh = 170, when = CAPTIVE } },
  },
  -- the Spire far north, the airship, the cloud sea (plus/spire/SpireLook, as HIGHMESA); `lanterns` = the trial's (SpireField)
  spire = {
    column = { x = 0, z = -1240, y0 = -420, h = 1180, r0 = 340, r1 = 100, seed = 9 },
    spire = { x = 0, y = 380, z = -1160 },
    airship = { x = 140, y = 720, z = -1220, f = 200, s = 1.4, leave = { flag = "lq09.skell_gone" } },
    clouds = {
      { y = -40, x0 = -2000, z0 = -1800, x1 = 2000, z1 = 1100, n = 140, r = 170, dy = 10, seed = 13, a = 0.9, drift = 0.003,
        sheet = { y = -42, tint = { 0.72, 0.76, 0.86 }, x0 = -3200, z0 = -3200, x1 = 3200, z1 = 3200, sky = { 0.6, 0.72, 0.92 } } },
      { y = 380, x0 = -1400, z0 = -1900, x1 = 1400, z1 = -700, n = 30, r = 160, seed = 15, a = 0.55, drift = 0.002 },
    },
    lanterns = { { x = 196, z = 150 }, { x = -146, z = 10 }, { x = 120, z = -230 } },
  },
  obstacles = {
    { id = "e6_camp_sign", kind = "sign", x = -56, y = 0, z = 190, f = 0, look = "e6.camp_sign", piece = "original3.village_sign" },
    { id = "e6_board", kind = "sign", x = 46, y = 0, z = 102, f = 0, look = "e6.camp_board", piece = "original3.signpost_old" }, -- legends31: (was 60, 110) out of e6_tent2's collider
    { id = "e6_cave_sign", kind = "sign", x = 56, y = 16, z = -262, f = 0, look = "e6.cave_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e6_haldis", char = 12, x = -160, y = 12, z = -30, f = 90, talk = "e6.talk_haldis", name = "e6.haldis_name" },
    { id = "e6_ivra", char = 53, x = 160, y = 0, z = -30, f = 270, talk = "e6.talk_ivra", name = "e6.ivra_name" },
    { id = "e6_corra", char = 13, x = 150, y = 0, z = 190, f = 270, talk = "e6.talk_corra", name = "e6.corra_name" },
    { id = "e6_tavi", char = 48, x = -40, y = 0, z = 96, f = 90, talk = "e6.talk_tavi", name = "e6.tavi_name" },
    { id = "e6_maro", char = 26, x = 36, y = 0, z = 50, f = 270, talk = "e6.talk_maro", name = "e6.maro_name" },
    { id = "e6_sola", char = 25, x = -60, y = 0, z = -60, f = 90, talk = "e6.talk_sola", name = "e6.sola_name" },
    { id = "e6_pip", char = 29, x = -96, y = 0, z = 60, f = 180, trainer = "e6.pip", sight = 60, name = "e6.pip_name" },
    { id = "e7_orwin", char = 14, x = -40, y = 16, z = -262, f = 180, talk = "e7.talk_orwin", name = "e7.orwin_name", when = { flag = "e6.done" } }, -- rayquaza3: E7's giver
    { id = "e6_renk", char = 30, x = 200, y = 0, z = 110, f = 270, trainer = "e6.renk", sight = 60, name = "e6.renk_name" },
  },
  triggers = {
    { id = "e6_camp_in", x = 0, y = 0, z = 196, w = 90, d = 14, script = "e6.camp_in", when = { flag = "e6.camp_scene", is = false } },
    { id = "e6_rest", x = -30, y = 0, z = 40, w = 12, d = 10, script = "e6.rest", uxHint = "heal" },
    { id = "e6_lantern1_at", x = 196, y = 0, z = 150, w = 12, d = 12, script = "e6.lantern1", uxHint = "light" },
    { id = "e6_lantern2_at", x = -146, y = 12, z = 10, w = 12, d = 12, script = "e6.lantern2", uxHint = "light" },
    { id = "e7_cleft_at", x = -84, y = 16, z = -278, w = 14, d = 8, script = "e7.cleft", when = { flag = "e7.asked", is = false } }, -- rayquaza3
    { id = "e6_lantern3_at", x = 120, y = 0, z = -230, w = 12, d = 12, script = "e6.lantern3", uxHint = "light" },
  },
  props = {
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    -- THE CAMP: a ring of tents round the HEARTH, racks, the herders' gear
    { id = "e6_hearth", piece = "original.campfire", x = 0, y = 0, z = 70, f = 0, solid = false },
    { id = "e6_tent1", piece = "original.camp_tent", x = -70, y = 0, z = 120, f = 150, scale = 1.15 },
    { id = "e6_tent2", piece = "original.camp_tent", x = 76, y = 0, z = 124, f = 210, scale = 1.1 },
    { id = "e6_tent3", piece = "original.camp_tent", x = -84, y = 0, z = 20, f = 80, scale = 1.0 },
    { id = "e6_tent4", piece = "original.camp_tent", x = 84, y = 0, z = 26, f = 280, scale = 1.0 },
    { id = "e6_tent5", piece = "original.camp_tent", x = -40, y = 0, z = -16, f = 20, scale = 0.9 },
    { id = "e6_tent6", piece = "original.camp_tent", x = 50, y = 0, z = -20, f = 340, scale = 0.9 },
    { id = "e6_bench1", piece = "original2.stone_bench", x = -24, y = 0, z = 84, f = 90, scale = 0.8 },
    { id = "e6_bench2", piece = "original2.stone_bench", x = 24, y = 0, z = 56, f = 270, scale = 0.8 },
    { id = "e6_furs", piece = "interiors.crate_stack_small", x = -36, y = 0, z = 34, f = 0, scale = 0.7, solid = false },
    { id = "e6_rope1", piece = "original2.rope_coil", x = -60, y = 0, z = 140, f = 30, solid = false },
    { id = "e6_rope2", piece = "original2.rope_coil", x = 96, y = 0, z = 40, f = 120, solid = false },
    { id = "e6_drums", piece = "under.barrels_pair", x = 104, y = 0, z = 120, f = 90, scale = 0.6, solid = false },
    { id = "e6_crates", piece = "under.crate_stack", x = -104, y = 0, z = 110, f = 0, scale = 0.55 },
    { id = "e6_camp_lamp1", piece = "lights.barrel_lantern", x = -50, y = 0, z = 70, f = 0, solid = false },
    { id = "e6_camp_lamp2", piece = "lights.barrel_lantern", x = 56, y = 0, z = 80, f = 0, solid = false },
    { id = "e6_windpole1", piece = "cipher_lab.pipe_post_b", x = -20, y = 0, z = 160, f = 0, scale = 1.3 },
    { id = "e6_windpole2", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = -40, f = 0, scale = 1.3 },
    -- THE GALE RING (west terrace): standing stones round the beaten floor; a wind-lantern
    { id = "e6_ring_stone", piece = "original3.ruin_column", x = -220, y = 12, z = -50, f = 0, scale = 1.1 },
    { id = "e6_ring_s2", piece = "original3.ruin_column", x = -128, y = 12, z = -56, f = 40, scale = 0.9 },
    { id = "e6_ring_s3", piece = "original3.ruin_column", x = -228, y = 12, z = 60, f = 80, scale = 1.0 },
    { id = "e6_ring_s4", piece = "original3.ruin_column", x = -124, y = 12, z = 64, f = 120, scale = 0.8 },
    { id = "e6_ring_rock", piece = "desert.rock_flat_b", x = -200, y = 12, z = 30, f = 0, scale = 0.7, solid = false },
    { id = "e6_lantern2", piece = "lights.barrel_lantern", x = -152, y = 12, z = 0, f = 0, solid = false },
    -- THE SUN DAIS (east): the great lamp on its plinth, the elder's seat
    { id = "e6_dais_plinth", piece = "desert.rock_flat_b", x = 200, y = 0, z = -20, f = 0, scale = 0.9, solid = false },
    { id = "e6_dais_lamp", piece = "lights.barrel_lantern", x = 200, y = 8, z = -20, f = 0, scale = 1.6, solid = false },
    { id = "e6_dais_col1", piece = "original3.ruin_column", x = 214, y = 0, z = -48, f = 0, scale = 0.8 },
    { id = "e6_dais_col2", piece = "original3.ruin_column", x = 214, y = 0, z = 26, f = 60, scale = 0.8 },
    { id = "e6_dais_bench", piece = "original2.stone_bench", x = 140, y = 0, z = -46, f = 0, scale = 0.8 },
    -- THE TROPIUS GROVE (south-east): palms round a knoll, the first wind-lantern
    { id = "e6_palm1", piece = "phenac.palm", x = 222, y = 0, z = 196, f = 0, scale = 1.1, solid = false },
    { id = "e6_palm2", piece = "original.palm_short", x = 170, y = 0, z = 224, f = 90, scale = 0.95, solid = false },
    { id = "e6_palm3", piece = "phenac.palm", x = 236, y = 0, z = 120, f = 200, scale = 1.0, solid = false },
    { id = "e6_lantern1", piece = "lights.barrel_lantern", x = 206, y = 0, z = 140, f = 0, solid = false },
    { id = "e6_grove_rocks", piece = "desert.rock_pair_low", x = 220, y = 0, z = 60, f = 0, scale = 1.0 },
    -- THE NORTH RISE and the SINGING CAVE's mouth (the cliff, the arch, the wind-worn rock)
    -- polishD (removed) { id = "e6_cave_arch", piece = "desert.rock_arch", x = 0, y = 16, z = -290, f = 0, scale = 1.5, solid = false },
    { id = "e6_cliff_w", piece = "desert.stone_peak_a", x = -150, y = 0, z = -280, f = 20, scale = 2.6 },
    { id = "e6_cliff_e", piece = "desert.stone_peak_c", x = 170, y = 0, z = -276, f = 340, scale = 2.4 },
    { id = "e6_cliff_m", piece = "desert.stone_peak_b", x = -70, y = 16, z = -298, f = 10, scale = 1.6, solid = false },
    { id = "e6_lantern3", piece = "lights.barrel_lantern", x = 130, y = 0, z = -238, f = 0, solid = false },
    -- rayquaza3: E7 - the COLD CAVES' cleft (a split rock rimed white, frost breathing out of it)
    { id = "e7_cleft", piece = "desert.rock_split", x = -96, y = 16, z = -300, f = 0, scale = 1.1, solid = false },
    { id = "e7_cleft_ice", piece = "desert.rock_stack", x = -64, y = 16, z = -298, f = 40, scale = 0.45, solid = false },
    { id = "e6_rise_lamp", piece = "lights.barrel_lantern", x = -40, y = 16, z = -270, f = 0, solid = false },
    -- the worn plateau: hoodoos, boulders, dry grass
    { id = "e6_hoodoo_w", piece = "desert.hoodoo_a", x = -190, y = 0, z = 160, f = 30, scale = 1.4 },
    { id = "e6_hoodoo_e", piece = "desert.hoodoo_pair", x = 214, y = 0, z = -130, f = 300, scale = 1.2 },
    { id = "e6_mushroom", piece = "desert.mushroom_rock", x = -150, y = 0, z = -150, f = 80, scale = 1.2 },
    { id = "e6_trio", piece = "desert.rock_trio", x = 120, y = 0, z = 210, f = 10, scale = 1.0 },
    { id = "e6_boulder1", piece = "desert.boulder_c", x = -120, y = 0, z = 190, f = 0, scale = 0.8 },
    { id = "e6_boulder2", piece = "desert.boulder_f", x = 70, y = 0, z = -170, f = 60, scale = 0.8 },
    { id = "e6_boulder3", piece = "desert.boulder_h", x = -60, y = 0, z = -110, f = 100, scale = 0.7 },
    { id = "e6_pair_s", piece = "desert.rock_pair_low", x = 80, y = 0, z = 220, f = 0, scale = 1.0 },
    { id = "e6_pair_s2", piece = "desert.rock_pair_low", x = -96, y = 0, z = 222, f = 180, scale = 1.0 },
    { id = "e6_grass1", piece = "original3.dry_grass", x = -30, y = 0, z = 170, f = 0, solid = false },
    { id = "e6_grass2", piece = "original3.dry_grass", x = 40, y = 0, z = 160, f = 40, solid = false },
    { id = "e6_grass3", piece = "original3.dry_grass", x = -120, y = 0, z = -100, f = 80, solid = false },
    { id = "e6_grass4", piece = "original3.dry_grass", x = 100, y = 0, z = -80, f = 120, solid = false },
    { id = "e6_grass5", piece = "original3.dry_grass", x = -10, y = 0, z = -100, f = 200, solid = false },
    { id = "e6_shrub1", piece = "original.desert_shrub", x = 160, y = 0, z = 70, f = 0, solid = false },
    { id = "e6_shrub2", piece = "original.desert_shrub", x = -170, y = 0, z = 110, f = 90, solid = false },
    { id = "e6_bones", piece = "original3.bones", x = -200, y = 0, z = -120, f = 40, solid = false },
  },
  finds = {
    { id = "e6_f1", x = -226, z = -40, item = 109, n = 1, hidden = true },   -- STAR PIECE behind the ring's stones (hidden)
    { id = "e6_f2", x = 230, z = 160, item = 21, n = 2 },                     -- HYPER POTION x2 in the grove
  },
  doors = {
    { id = "to_way", x = 0, y = 0, z = 240, r = 12, to = { room = "D1_out", entry = 1, at = { -174, 100, 0 } } },
    { id = "to_cave", x = 0, y = 16, z = -282, r = 10, to = { room = "plus:e6_cave", entry = 1 } },
    -- rayquaza3: E7 - the COLD CAVES' cleft behind the north rise, west of the SINGING CAVE (opens with ORWIN's ask)
    { id = "to_cold", x = -84, y = 16, z = -294, r = 9, to = { room = "plus:lq11_caves", entry = 1 }, when = { flag = "e7.asked" } },
  },
}
