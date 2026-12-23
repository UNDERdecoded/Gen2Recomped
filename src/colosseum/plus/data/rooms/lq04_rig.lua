-- COLOSSEUM+ GROUDON round 2 room "plus:lq04_rig": THE CONTAINMENT HALL (LQ04 "The Dry Season", COLOSSEUM_PLUS.md 26.5 #1).
-- Beyond the MAGMA LAB's bulkhead: a vast chamber hollowed out of the volcano's root. In the middle a MAGMA POOL, and in it,
-- sunk to the chest, a sleeping GROUDON under Dr. KESSIT's CONTAINMENT RIG - clamps on the shoulders, a CROWN of drain
-- conduits over the head, every conduit violet with the Shadow energy the rig makes of the land's heat (gold once the hall
-- is taken over). The drain's three PUMPS stand at the pool's west, east and north. Shapes (the room shape standard, 23):
-- rock carved round a U of walkways (plus/lava/LavaShape rock fill -> PolishShape cave, the rock drawn sculpted by
-- plus/lava/LavaRock), the pool in the middle, KESSIT's NORTH DECK behind it.
--   * the SOUTH GALLERY (in from the bulkhead): the reveal (a scene), the way west to the SPAN (the collapsing bridge -
--     shut once it has fallen), the crew's notice;
--   * the WEST WALK: dead-ends in rock north of the west pump (no way round the pool on this side);
--   * the EAST WALK (back in from the CONVERTER CORE): a MAGMA SPILL across it (lava.channels `hot` = the core not yet
--     burned out) - once the core's coil is burned out the converter stops and the spill crusts: the way to the NORTH DECK;
--   * the NORTH DECK: KESSIT (talked to: the boss), the RIG CONSOLE (the full takeover), the CROWN's foot at the pool's
--     north edge (the sealed heart), the cage lift he escapes by.
local FLOOR = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 44 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local LIT = { flag = "lq04.takeover" }
local CAPTIVE = { any = { { flag = "lq04.beat_kessit", is = false }, { all = { { flag = "lq04.groudon_ko" }, { flag = "lq04.resnag_done", is = false } } } } }
return {
  kind = "room",
  id = "plus:lq04_rig",
  base = "M1_houseA_1F",
  title = "CONTAINMENT HALL",
  -- 1 = in through the bulkhead (the south gallery); 2 = back from the span (west); 3 = back from the converter core (east)
  entries = { { 0, 0, 206, 180 }, { -150, 0, 100, 90 }, { 176, 0, 60, 180 } },
  ground = { portalsE = { { x = -220, z = 100, w = 30, h = 34, face = 90, depth = 16 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "cave", x0 = -220, z0 = -300, x1 = 220, z1 = 240,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, trim = WALL, plate = LPLATE },
    plates = { { -110, -290, 110, -186, 0.6 } },
    blocks = {
      { -100, -170, 100, 10 },        -- THE MAGMA POOL (GROUDON's)
    },
    clear = { 0.1, 0.035, 0.03 },
    light = { amb = { 0.5, 0.36, 0.33 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.38, 0.32 } },
      pts = { { 0, 30, -80, 1.0, 0.45, 0.16, k = { 1, 0.002, 0.00004 } }, { -150, 30, -100, 0.8, 0.4, 0.15, k = { 1, 0.003, 0.00006 } },
        { 150, 30, -100, 0.8, 0.4, 0.15, k = { 1, 0.003, 0.00006 } }, { 0, 90, -110, 0.7, 0.3, 0.95, k = { 1, 0.003, 0.00006 } },
        { 0, 50, -240, 0.7, 0.55, 0.45, k = { 1, 0.004, 0.0001 } }, { 0, 50, 170, 0.6, 0.5, 0.45, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.16, 0.06, 0.04 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ROCK },
      sink = 9,
      lumps = { { x = -60, y = -9, z = -150, r = 12, h = 22 }, { x = 70, y = -9, z = -10, r = 10, h = 18 }, { x = 80, y = -9, z = -150, r = 9, h = 16 } },
    },
    polish = { patches = { { x = 0, z = 150, r = 70, s = "ash", tint = { 120, 104, 98 } }, { x = 170, z = -40, r = 40, s = "ash", tint = { 116, 100, 96 } } } },
  },
  shape = {
    cell = 8, fill = "rock", tall = 78, low = 14, seed = 61, run = 34,
    open = {
      { -200, 110, 200, 226 },         -- the south gallery
      { -110, 10, 110, 110 },          -- the gallery's apron down to the pool's edge (the reveal looks over it)
      { -200, -120, -110, 110 },       -- the west walk (dead-ends at the rock north of it)
      { 110, -280, 200, 110 },         -- the east walk, up to the north deck
      { -110, -280, 110, -180 },       -- the north deck
      { -110, -180, 110, 20 },         -- the pool (its own block)
    },
    paths = { { pts = { { 0, 240 }, { 0, 200 } }, w = 56 }, { pts = { { -220, 100 }, { -170, 100 } }, w = 40 } },
    discs = { { -160, -40, 40 }, { 160, 140, 36 }, { -60, 180, 44 }, { 60, 190, 40 } },
    pillars = { { -150, 150, 18 }, { 150, 160, 16 }, { -156, -20, 15 }, { 156, 0, 14 }, { -60, 160, 11 }, { 70, 150, 12 } },  -- rock left standing
  },
  look = {
    cam = { dist = 260, pitch = 0.78 },
    cave = {
      pts = { { -220, 236 }, { -220, 60 }, { -220, -120 }, { -214, -250 }, { -180, -298 }, { -60, -300 }, { 60, -300 }, { 180, -298 },
        { 214, -250 }, { 220, -120 }, { 220, 60 }, { 220, 236 } },
      h = 230, over = 14, amp = 16, scale = 30, foot = 4, tile = 60, seed = 67, drips = 24,
      tex = WALL, crownTex = WALL, crown = 240, tint = { 200, 150, 130 }, topDark = 0.9,
      lip = { pts = { { -230, -26 }, { 26, 230 } }, z = 236, h = 6, r = 8 },
      apron = { z = 234, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -190, 200, 12, 8, s = 3.4 }, { 190, 200, 12, 8, s = 3.4 }, { -190, -100, 10, 7, s = 3 }, { 196, -200, 10, 7, s = 3 } },
    mist = { { 0, -80, 140, y = 2, c = { 0.62, 0.3, 0.24 }, a = 0.16, rise = 6, top = 120 },
      { 0, -80, 120, y = 2, c = { 0.5, 0.28, 0.6 }, a = 0.1, rise = 5, top = 90, when = { flag = "lq04.takeover", is = false } } },
    grade = { 0.24, 0.1, 0.1, 0.05, vignette = 0.45, vr = 0.04, vg = 0.01, vb = 0.03 },
  },
  lava = {
    -- the spill across the east walk while the converter runs (the core not yet burned out)
    channels = { { id = "spill", x0 = 110, z0 = -60, x1 = 200, z1 = -20, hot = { flag = "lq04.core_done", is = false }, cool = 3.5 } },
    -- THE CAPTIVE: GROUDON half-sunk in the pool under the rig (plus/lava/LavaField: the disc's battle model by reference)
    captives = { { id = "groudon", species = 405, x = 0, z = -86, y = -26, f = 0, mh = 96, when = CAPTIVE } },
    -- the rig: clamps, the crown of drain conduits (violet -> gold), the three pumps
    rigs = { { x = 0, z = -86, r = 58, h = 110, when = CAPTIVE, lit = LIT } },
    pumps = { { x = -150, z = -110, lit = LIT }, { x = 150, z = -130, lit = LIT }, { x = 0, z = -232, lit = LIT } },
    conduits = {
      { pts = { { -40, 120, -86 }, { -140, 120, -110 }, { -150, 40, -110 } }, r = 4, lit = LIT },
      { pts = { { 40, 120, -86 }, { 140, 120, -130 }, { 150, 40, -130 } }, r = 4, lit = LIT },
      { pts = { { 0, 120, -130 }, { 0, 120, -232 }, { 0, 40, -232 } }, r = 4, lit = LIT },
      { pts = { { -150, 40, -110 }, { -200, 40, -110 }, { -210, 110, 40 }, { -60, 110, 226 } }, r = 3.5, lit = LIT },  -- back to the lab
      { pts = { { 150, 40, -130 }, { 206, 40, -130 }, { 210, 110, 40 }, { 60, 110, 226 } }, r = 3.5, lit = LIT },
    },
    glows = {
      { 0, 30, -86, 60, c = { 1.0, 0.36, 0.12 }, a = 0.4, pulse = 1.1 },
      { 0, 110, -86, 40, c = { 0.62, 0.22, 0.95 }, a = 0.45, pulse = 2.2, when = { flag = "lq04.takeover", is = false } },
      { 0, 110, -86, 46, c = { 1.0, 0.78, 0.35 }, a = 0.5, pulse = 1.4, when = LIT },
      { 0, 26, -150, 24, c = { 0.55, 0.85, 1.0 }, a = 0.3, pulse = 2.0, when = { flag = "lq04.snagged" } },
    },
    cracks = { { pts = { { -180, 160 }, { -120, 140 }, { -80, 160 } }, w = 2.2 }, { pts = { { 120, 170 }, { 160, 150 }, { 190, 160 } }, w = 2.0, ph = 1.4 },
      { pts = { { -160, 20 }, { -150, -40 }, { -170, -90 } }, w = 1.8, ph = 2.2 } },
  },
  fx = {
    lava = { { -100, -170, 100, 10, 0, flow = { 0.2, 0.3, 0.2 } }, { 110, -60, 200, -20, 0, flow = { 0, 1, 0.4 } } },
    falls = { { -40, 40, -176, 70, 0, face = 1, reach = 20 } },
    vents = { { -180, 0, 180 }, { 180, 0, 170, dark = true }, { -180, 0, -60 }, { 180, 0, -240, dark = true } },
    embers = 60,
    haze = { 1, 0.36, 0.14, 0.08 },
  },
  discSets = {
    { id = "rig_term", room = "D1_garage_1F", set = 3, x = -70, y = 0, z = -276, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq04_rig_notice", kind = "sign", x = -100, y = 0, z = 118, f = 0, look = "lq04.rig_notice", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq04_kessit", char = 29, x = 0, y = 0, z = -210, f = 0, talk = "lq04.talk_kessit", name = "lq04.kessit_name",
      when = { flag = "lq04.kessit_gone", is = false } },
    { id = "lq04_hale2", char = 29, x = 40, y = 0, z = -214, f = 0, talk = "lq04.talk_hale", name = "lq04k.hale_name",
      when = { all = { { flag = "lq04.takeover" }, { flag = "lq04.hale_left", is = false } } } },
  },
  triggers = {
    { id = "lq04_rig_in", x = 0, y = 0, z = 196, w = 60, d = 14, script = "lq04.rig", when = { flag = "lq04.seen_rig", is = false } },
    { id = "lq04_rig_console", x = -60, y = 0, z = -250, w = 22, d = 12, script = "lq04.console" },
    { id = "lq04_crown", x = 0, y = 0, z = -186, w = 40, d = 10, script = "lq04.crown" },
    { id = "lq04_span_shut", x = -196, y = 0, z = 100, w = 10, d = 30, script = "lq04.span_shut", when = { flag = "lq04.span_crossed" } },
    { id = "sq50_well_a", x = -150, y = 0, z = -86, w = 16, d = 12, script = "sq50.valve_a" },
    { id = "sq50_well_b", x = 150, y = 0, z = -100, w = 16, d = 12, script = "sq50.valve_b" },
    { id = "sq50_well_c", x = 40, y = 0, z = -250, w = 16, d = 12, script = "sq50.valve_c" },
    { id = "sq52_note_rig", x = 90, y = 0, z = -276, w = 14, d = 10, script = "sq52.note_rig" },
  },
  props = {
    { id = "pe2_d1_1", piece = "mt_battle.magma_rock", x = -18, y = 0, z = 92, f = 0, scale = 0.55 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original3.basalt_rock", x = 0, y = 0, z = 96, f = 40, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "cipher_lab.metal_crates", x = -36, y = 0, z = 98, f = 0, scale = 0.6 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "mt_battle.magma_rock", x = 42, y = 0, z = 92, f = 0, scale = 0.55 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "original3.basalt_rock", x = 60, y = 0, z = 96, f = 40, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "cipher_lab.metal_crates", x = 24, y = 0, z = 98, f = 0, scale = 0.6 }, -- polishE2: density (REF11 near / walk)
    -- the north deck: the rig's control machinery, the cage lift KESSIT leaves by
    { id = "n_machine", piece = "cipher_lab.machine_pipes", x = -150, y = 0, z = -276, f = 0 },
    { id = "n_gen", piece = "cipher_lab.generator", x = 150, y = 0, z = -276, f = 0, scale = 0.9 },
    { id = "lift_tower", piece = "under.girder_tower", x = 80, y = 0, z = -292, f = 0, solid = false, scale = 0.5 },
    { id = "lift_lamp", piece = "lights.red_light_bar", x = 80, y = 70, z = -296, f = 0, solid = false },
    { id = "n_tube_w", piece = "lights.tube_light", x = -100, y = 64, z = -296, f = 0, solid = false },
    { id = "n_tube_e", piece = "lights.tube_light", x = 100, y = 64, z = -296, f = 0, solid = false },
    { id = "n_crates", piece = "cipher_lab.metal_crates", x = 180, y = 0, z = -220, f = 270, scale = 0.6 },
    { id = "n_cyls", piece = "cipher_lab.steel_cylinders", x = -186, y = 0, z = -200, f = 90, scale = 0.8 },
    -- the south gallery: the crew's stores and lamps, spires at the walls
    { id = "s_crates", piece = "under.crate_stack", x = -180, y = 0, z = 200, f = 90 },
    { id = "s_drums", piece = "under.barrels_pair", x = 180, y = 0, z = 196, f = 270 },
    { id = "s_lamp_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 220, f = 0, solid = false },
    { id = "s_lamp_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 220, f = 0, solid = false },
    { id = "s_lamp_p", piece = "lights.barrel_lantern", x = -60, y = 0, z = 116, f = 0, solid = false },
    { id = "s_spire_w", piece = "mt_battle.magma_spire", x = -196, y = 0, z = 140, f = 30, scale = 0.45, solid = false },
    { id = "s_spire_e", piece = "mt_battle.magma_spire", x = 196, y = 0, z = 120, f = 200, scale = 0.5, solid = false },
    { id = "w_rock", piece = "mt_battle.magma_rock", x = -190, y = 0, z = -100, f = 60, scale = 0.4, solid = false },
    { id = "e_rock", piece = "mt_battle.magma_rock", x = 196, y = 0, z = 20, f = 220, scale = 0.36, solid = false },
    -- the apron over the pool: the crew's rail posts and gear, the reveal's foreground
    { id = "a_rail_w", piece = "cipher_lab.pipe_post_b", x = -90, y = 0, z = 24, f = 0 },
    { id = "a_rail_c", piece = "cipher_lab.pipe_post_b", x = 0, y = 0, z = 24, f = 0 },
    { id = "a_rail_e", piece = "cipher_lab.pipe_post_b", x = 90, y = 0, z = 24, f = 0 },
    { id = "a_cart", piece = "cipher_lab.metal_crate", x = -96, y = 0, z = 70, f = 20, scale = 0.7 },
    { id = "a_cyls", piece = "cipher_lab.steel_cylinders", x = 100, y = 0, z = 80, f = 270, scale = 0.7 },
    { id = "a_vent", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 60, f = 0, solid = false },
    { id = "a_lamp", piece = "lights.barrel_lantern", x = -40, y = 0, z = 40, f = 0, solid = false },
    { id = "g_mach", piece = "cipher_lab.machine_pipes", x = 150, y = 0, z = 206, f = 270, scale = 0.7 },
    { id = "g_drums2", piece = "under.barrels_shadow", x = -130, y = 0, z = 216, f = 0, solid = false },
    { id = "rig_box1", model = "t_box_00", x = -186, y = 0, z = 20, f = 90, solid = true },
  },
  finds = {
    { id = "rig_f1", x = -186, z = 20, item = 19, n = 1 },                 -- FULL RESTORE (the west walk's end)
    { id = "rig_f2", x = 180, z = 150, item = 21, n = 2, hidden = true },  -- HYPER POTION x2
  },
  doors = {
    { id = "to_lab", x = 0, y = 0, z = 250, r = 10, to = { room = "plus:lq04_lab", entry = 2 } },
    { id = "to_span", x = -214, y = 0, z = 100, r = 10, to = { room = "plus:lq04_span", entry = 1 }, when = { flag = "lq04.span_crossed", is = false } },
  },
}
