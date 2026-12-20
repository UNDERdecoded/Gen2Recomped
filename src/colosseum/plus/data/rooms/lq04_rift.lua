-- COLOSSEUM+ GROUDON round 1 room "plus:lq04_rift": THE DEEP LAVA CAVERN, zone 1 - THE CINDER RIFT (LQ04 "The Dry Season",
-- COLOSSEUM_PLUS.md 22). Down the crew's cage lift from the INNER VOLCANO's deep point (plus/lava/LavaLink). A NEW layout
-- assembled in the ORRE LOOK: Mt. Battle's magma-cavern sheet (D2_magma_1) by reference for the rock, banks and steel;
-- the disc's magma rocks / spires (mt_battle.*) and the Under / Cipher lab pieces by reference; the lava, falls, glow,
-- embers and haze are town/TownFx's; the sculpted rock is plus/light/LightCave's; the CRUST RAFTS are plus/lava's.
-- The descent runs TOWARD THE CAMERA (fixed north camera: the high ledge stands behind Wes, never between him and it):
--   * the LIFT LEDGE (80 u, north) - the cage lift back up, the crew's water tank (the zone's one rest);
--   * the MAGMA FALLS pour off the ledge into the BASIN; a ramp down its east side to the MIDDLE TIER (40 u) - SLAG HAND
--     OREN (+ Shadow RHYDON) - and a ramp down its west end to the riverbank;
--   * THE CRUST RIVER (PUZZLE 1): a lava river across the cavern; four rafts of cooling crust (two to an ISLAND in the
--     middle, two on to the far bank) harden and melt in turn (lava.crusts: DARK = walkable, GLOWING = get off; a raft
--     melting under Wes drops him back on the rock - never a soft-lock);
--   * the far bank and the way on (south) into the SLUICE GALLERY.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local STEEL = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
local ASH = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 }
-- the river's rafts: { x0, z0, x1, z1 } on a 7 s beat (4.2 s crust, the last 1.2 s glowing), phases staggered so the
-- pair to the island and the pair to the far bank each open a window together
local CRUST = {
  { id = "raft1", x0 = -30, z0 = 70, x1 = 30, z1 = 90, period = 7, solid = 4.2, warn = 1.2, phase = 0 },
  { id = "raft2", x0 = -30, z0 = 90, x1 = 30, z1 = 110, period = 7, solid = 4.2, warn = 1.2, phase = -1.4 },
  { id = "raft3", x0 = 0, z0 = 130, x1 = 60, z1 = 150, period = 7, solid = 4.2, warn = 1.2, phase = -3.6 },
  { id = "raft4", x0 = 0, z0 = 150, x1 = 60, z1 = 170, period = 7, solid = 4.2, warn = 1.2, phase = -5.0 },
}
return {
  kind = "room",
  id = "plus:lq04_rift",
  base = "M1_houseA_1F",
  title = "CINDER RIFT",
  -- 1 = off the cage lift (the ledge, facing the camera); 2 = back from the sluice gallery (the far bank)
  entries = { { -110, 80, -250, 0 }, { 0, 0, 226, 180 } },
  ground = {
    kind = "cave", x0 = -200, z0 = -300, x1 = 200, z1 = 250,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = WALL, trim = WALL, plate = PLATE },
    levels = {
      { -200, -300, 200, -210, 80 },   -- the LIFT LEDGE
      { -200, -130, 200, -40, 40 },    -- the MIDDLE TIER
    },
    ramps = {
      { 130, -210, 190, -130, 80, 40 },  -- down the basin's east side (80 at the ledge -> 40 at the tier)
      { -190, -40, -130, 40, 40, 0 },    -- down the tier's west end to the riverbank
    },
    blocks = {
      { -200, -210, 130, -130 },  -- the BASIN under the falls
      { 190, -210, 200, -130 }, { -200, -40, -190, 40 },  -- beside the ramps
      -- THE CRUST RIVER (z 70..170) less the island and the four rafts (theirs are plus/lava's moving blocks)
      { -200, 70, -30, 110 }, { 30, 70, 200, 110 },
      { -200, 110, -60, 130 }, { 60, 110, 200, 130 },
      { -200, 130, 0, 170 }, { 60, 130, 200, 170 },
    },
    clear = { 0.1, 0.03, 0.02 },
    light = { amb = { 0.4, 0.29, 0.26 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.36, 0.28 } },
      pts = { { -60, 30, -170, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { 120, 30, -170, 0.9, 0.4, 0.14, k = { 1, 0.003, 0.00006 } },
        { -120, 16, 120, 1.0, 0.44, 0.15, k = { 1, 0.003, 0.00006 } }, { 120, 16, 120, 1.0, 0.44, 0.15, k = { 1, 0.003, 0.00006 } },
        { 0, 20, 120, 0.9, 0.42, 0.16, k = { 1, 0.004, 0.0001 } }, { -110, 110, -250, 0.7, 0.5, 0.36, k = { 1, 0.004, 0.0001 } },
        { 0, 60, 220, 0.6, 0.4, 0.3, k = { 1, 0.004, 0.0001 } } },
      fog = { 260, 1000, 0.16, 0.05, 0.025 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, steel = STEEL, rail = STEEL, ash = ASH },
      sink = 9,
      cliffs = { surface = "rock" },
      lumps = {
        -- crags standing out of the river and the basin (drawn only, in the lava)
        { x = -150, y = -9, z = 100, r = 10, h = 22 }, { x = 120, y = -9, z = 90, r = 12, h = 26 }, { x = -110, y = -9, z = 150, r = 9, h = 18 },
        { x = 160, y = -9, z = 150, r = 13, h = 30 }, { x = 100, y = -9, z = 160, r = 8, h = 16 },
        { x = -160, y = -9, z = -170, r = 14, h = 30 }, { x = 40, y = -9, z = -150, r = 10, h = 20 }, { x = -60, y = -9, z = -140, r = 9, h = 18 },
        -- boulders at the walls' feet
        { x = -186, z = 200, r = 14, h = 12 }, { x = 186, z = 190, r = 15, h = 14 }, { x = -184, z = -4, r = 10, h = 8 },
        { x = 184, y = 40, z = -110, r = 12, h = 10 }, { x = -184, y = 40, z = -110, r = 10, h = 9 }, { x = 180, y = 80, z = -280, r = 14, h = 12 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = 0, z = 210, r = 70, s = "ash", tint = { 120, 104, 98 } }, { x = 80, y = 40, z = -84, r = 50, s = "ash", tint = { 124, 104, 96 } },
        { x = -30, y = 80, z = -260, r = 60, s = "ash", tint = { 116, 100, 96 } }, { x = 0, z = 120, r = 40, s = "ash", tint = { 110, 92, 88 } } },
    },
  },
  -- the user's rule (2026-12-18, "rooms like the Pyrite caves, not square boxes"): the walkable ground is a WINDING
  -- shelf / path on each level (plus/lava/LavaShape) - rock masses on the ledge and the tier (tall behind the path, low on
  -- the camera side), MAGMA LAKES round the causeways on the cavern floor
  shape = {
    cell = 6, fill = "lava", every = 3, tall = 64, low = 16, crags = 0.04,
    fillRects = { { -200, -300, 200, -40, fill = "rock" } },
    rockY = { { -200, -300, 200, -210, 80 }, { -200, -130, 200, -40, 40 } },
    open = {
      { -200, -210, 130, -130 }, { 130, -210, 190, -130 }, { -190, -40, -130, 40 },   -- the basin (its own block), the two ramps
      { -200, 70, 200, 170 },                                                        -- the crust river (its own blocks / rafts)
    },
    paths = {
      { pts = { { -170, -268 }, { -110, -252 }, { -40, -242 }, { 40, -252 }, { 110, -236 }, { 162, -212 } }, w = { 56, 60, 48, 52, 50, 64 } }, -- the ledge
      { pts = { { 160, -126 }, { 96, -98 }, { 20, -106 }, { -60, -80 }, { -120, -72 }, { -162, -46 } }, w = { 64, 52, 58, 46, 54, 64 } },   -- the tier
      { pts = { { -162, 42 }, { -120, 60 }, { -60, 52 }, { 0, 62 } }, w = { 64, 50, 56, 60 } },                                           -- to the river
      { pts = { { 30, 172 }, { 84, 196 }, { 40, 224 }, { -20, 236 }, { 0, 262 } }, w = { 64, 54, 60, 52, 50 } },                         -- the far bank
      { pts = { { -20, 236 }, { -70, 226 }, { -120, 206 } }, w = { 40, 34, 40 } },                                                     -- the far bank's nook
    },
    discs = { { 180, -108, 26 }, { -40, 50, 34 }, { -120, 206, 34 } },
  },
  look = {
    cam = { dist = 240, pitch = 0.74 },
    cave = {
      pts = { { -200, 260 }, { -200, 120 }, { -200, -40 }, { -198, -200 }, { -192, -280 }, { -150, -300 }, { -40, -302 }, { 60, -300 },
        { 150, -300 }, { 192, -280 }, { 198, -200 }, { 200, -40 }, { 200, 120 }, { 200, 260 } },
      h = 240, over = 12, amp = 16, scale = 30, foot = 4, tile = 60, seed = 41, drips = 26,
      tex = WALL, crownTex = WALL, crown = 260, tint = { 200, 150, 130 }, topDark = 0.9,
      lip = { pts = { { -210, -26 }, { 26, 210 } }, z = 254, h = 6, r = 8 },
      apron = { z = 252, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -170, 230, 14, 9, s = 4 }, { 170, 230, 14, 9, s = 4 }, { -176, 40, 10, 7, s = 3 }, { 176, 50, 10, 7, s = 3 },
      { 176, -70, 10, 7, s = 3, y = 40 }, { -60, -60, 8, 6, s = 2.6, y = 40 }, { -176, -250, 12, 8, s = 3.4, y = 80 }, { 60, -270, 10, 7, s = 3, y = 80 },
      { -50, 120, 8, 5, s = 2.2 }, { 50, 118, 8, 5, s = 2.2 } },
    mist = { { -40, -160, 90, y = 10, c = { 0.55, 0.32, 0.22 }, a = 0.18, rise = 6, top = 120 }, { 90, -160, 60, y = 10, c = { 0.5, 0.3, 0.2 }, a = 0.14, rise = 6, top = 110 },
      { 0, 120, 120, y = 4, c = { 0.5, 0.3, 0.22 }, a = 0.12 } },
    grade = { 0.32, 0.12, 0.04, 0.06, vignette = 0.5, vr = 0.05, vg = 0.01, vb = 0.0 },
  },
  lava = {
    crusts = CRUST,
    cracks = {
      { pts = { { -170, -110 }, { -120, -96 }, { -96, -70 }, { -40, -62 } }, y = 40, w = 2.4 },
      { pts = { { 60, -120 }, { 96, -90 }, { 150, -84 } }, y = 40, w = 2.0, ph = 1.3 },
      { pts = { { -120, 200 }, { -80, 186 }, { -30, 196 } }, w = 2.2, ph = 2.1 },
      { pts = { { 60, 230 }, { 110, 206 }, { 150, 212 } }, w = 2.0, ph = 0.6 },
      { pts = { { -150, 20 }, { -110, 50 } }, w = 1.8, ph = 3.0 },
      { pts = { { -40, 120 }, { 0, 116 }, { 40, 124 } }, w = 1.6, ph = 1.1 },
    },
    glows = { { -110, 104, -252, 16, c = { 1, 0.3, 0.12 }, a = 0.45, pulse = 3 }, { 0, 12, 236, 22, c = { 1, 0.55, 0.25 }, a = 0.25 } },
  },
  fx = {
    lava = {
      { -200, -210, 130, -130, 0, flow = { 1, 0.2, 0.3 } },                                     -- the basin
      { -200, 70, 200, 110, 0, flow = { 1, 0, 0.45 } }, { -200, 110, -60, 130, 0, flow = { 1, 0, 0.45 } },
      { 60, 110, 200, 130, 0, flow = { 1, 0, 0.45 } }, { -200, 130, 200, 170, 0, flow = { 1, 0, 0.45 } }, -- the CRUST RIVER
    },
    falls = {
      { -170, -120, -210, 80, 0, face = 1, reach = 34 }, { -40, 10, -210, 80, 0, face = 1, reach = 26 }, { 60, 104, -210, 80, 0, face = 1, reach = 30 },
    },
    vents = { { -80, 40, -90 }, { 120, 40, -70, dark = true }, { -160, 0, 210 }, { 150, 0, 216, dark = true }, { 60, 80, -260 } },
    embers = 50,
    haze = { 1, 0.36, 0.12, 0.08 },
  },
  obstacles = {
    { id = "lq04_river_sign", kind = "sign", x = -70, y = 0, z = 36, f = 0, look = "lq04.river_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq04_oren", char = 30, x = 40, y = 40, z = -96, f = 90, trainer = "lq04.oren", sight = 64, name = "lq04.oren_name" },
  },
  triggers = {
    { id = "sq51_spot1", x = 60, y = 0, z = 214, w = 16, d = 12, script = "sq51.spot1" }, -- groudon2: SQ51
    { id = "lq04_arrive", x = -110, y = 80, z = -236, w = 60, d = 14, h = 30, script = "lq04.arrive", when = { flag = "lq04.asked", is = false } },
    { id = "lq04_aid", x = -164, y = 80, z = -262, w = 16, d = 14, h = 30, script = "lq04.first_aid" },
    { id = "lq04_crossed", x = 0, y = 0, z = 190, w = 200, d = 12, script = "lq04.crossed", when = { flag = "lq04.crossed", is = false } },
  },
  zones = { { id = "lq04_rift_wild", x = 0, y = 0, z = 214, w = 170, d = 26, h = 30, table = "dex_post.caldera_vents", rate = 0.035 } },
  props = {
    -- the cage lift on the ledge (the Under's girder tower, a lamp platform, the crew's red work lamp)
    { id = "lift_tower", piece = "under.girder_tower", x = -110, y = 80, z = -292, f = 0, solid = false, scale = 0.55 },
    { id = "lift_lamp", piece = "lights.red_light_bar", x = -110, y = 118, z = -296, f = 0, solid = false },
    { id = "lift_tank", piece = "under.barrels_pair", x = -170, y = 80, z = -270, f = 0 },
    { id = "lift_crates", piece = "cipher_lab.metal_crates", x = -40, y = 80, z = -282, f = 0, scale = 0.7 },
    { id = "lift_lantern", piece = "lights.barrel_lantern", x = -150, y = 80, z = -232, f = 0, solid = false },
    { id = "ledge_lantern", piece = "lights.barrel_lantern", x = 150, y = 80, z = -232, f = 0, solid = false },
    -- the middle tier: the crew's slag carts, spires against the back
    { id = "tier_spire_w", piece = "mt_battle.magma_spire", x = -150, y = 40, z = -120, f = 30, scale = 0.45, solid = false },
    { id = "tier_rock", piece = "mt_battle.magma_rock", x = 170, y = 40, z = -60, f = 200, scale = 0.45, solid = false },
    { id = "tier_drums", piece = "under.barrels_shadow", x = 100, y = 40, z = -116, f = 0, solid = false },
    { id = "tier_lantern", piece = "lights.barrel_lantern", x = -40, y = 40, z = -120, f = 0, solid = false },
    -- the riverbank: spires and magma rocks at the walls, the crossing's lanterns
    { id = "bank_spire_w", piece = "mt_battle.magma_spire", x = -176, y = 0, z = 20, f = 10, scale = 0.5, solid = false },
    { id = "bank_spire_e", piece = "mt_battle.magma_spire", x = 176, y = 0, z = 30, f = 200, scale = 0.55, solid = false },
    { id = "bank_pool", piece = "mt_battle.magma_rock_pool", x = 130, y = 0, z = 30, f = 0, scale = 0.4, solid = false },
    { id = "cross_lamp_n", piece = "lights.barrel_lantern", x = -40, y = 0, z = 60, f = 0, solid = false },
    { id = "cross_lamp_i", piece = "lights.barrel_lantern", x = -50, y = 0, z = 120, f = 0, solid = false },
    { id = "far_spire", piece = "mt_battle.magma_spire", x = -170, y = 0, z = 196, f = 60, scale = 0.5, solid = false },
    { id = "far_rock", piece = "mt_battle.magma_rock", x = 170, y = 0, z = 220, f = 120, scale = 0.4, solid = false },
    { id = "far_basalt", piece = "original3.basalt_rock", x = 120, y = 0, z = 240, f = 0 },
    { id = "far_vent", piece = "original3.lava_vent", x = -150, y = 0, z = 214, f = 0 },
    { id = "rift_box1", model = "t_box_00", x = 180, y = 40, z = -110, f = 270, solid = true },
  },
  finds = {
    { id = "rift_f1", x = 180, z = -110, item = 20, n = 1 },                     -- MAX POTION (the tier's east end)
    { id = "rift_f2", x = -40, z = 124, item = 15, n = 2, hidden = true },      -- BURN HEAL x2 (the island)
    { id = "rift_f3", x = -120, z = 206, item = 95, n = 1, hidden = true },     -- FIRE STONE (the far bank's nook)
  },
  doors = {
    { id = "to_core", x = -110, y = 80, z = -290, r = 10, to = { room = "plus:cinder_core", entry = 2 } },
    { id = "to_sluices", x = 0, y = 0, z = 270, r = 10, to = { room = "plus:lq04_sluices", entry = 1 } },
  },
}
