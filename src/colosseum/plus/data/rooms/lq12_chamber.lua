-- COLOSSEUM+ REGISTEEL round 1 room "plus:lq12_chamber": RUSTGATE's DEEP LAB - VOSSLER's TEST CHAMBER (LQ12 "The Deep Lab",
-- COLOSSEUM_PLUS.md 28). The lab's deepest working: a shaft-wide chamber hewn round a PIT, and in the pit the TEST RIG - a
-- steel cradle of four clamp towers wound with magnet coils, a crown of field lines over it (plus/lava/LavaLook rigs /
-- conduits: violet, gold once the rig is taken), and in its clamps REGISTEEL (the disc's battle model by reference -
-- plus/lava/LavaField captives - breathing slowly, its lights steady). A U of walkways round the pit (the room shape
-- standard: rock carved round them, sculpted - plus/lava/LavaRock), VOSSLER's NORTH GALLERY behind it, raised.
--   * the captive reveal (VOSSLER's line), VOSSLER (Shadow REGISTEEL Lv 68; the rig's FIELD surges at half HP), his escape
--     by the SERVICE LIFT (north-east);
--   * THE FULL TAKEOVER: the rig's console (a LIGHT POKeMON) - every line gold, the clamps open; the service lift then runs
--     up to the UPPER FLOOR (the way home);
--   * THE RIG's foot (the pit's north edge): a knocked-out REGISTEEL re-clamped (3.7) or THE SEALED HEART (7.7) ->
--     light.sealed_registeel; INSPECTOR ODELL comes down the lift once the rig is taken (LQ12 DONE).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local LPLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local LIT = { flag = "lq12.takeover" }
local CAPTIVE = { any = { { flag = "lq12.beat_vossler", is = false }, { all = { { flag = "lq12.registeel_ko" }, { flag = "lq12.resnag_done", is = false } } } } }
return {
  kind = "room",
  id = "plus:lq12_chamber",
  base = "M2_houseA_1F",
  title = "DEEP LAB - TEST CHAMBER",
  -- 1 = in from the weight vault (the south walk); 2 = off the SERVICE LIFT (back down from the upper floor)
  entries = { { 0, 0, 216, 180 }, { 140, 0, -246, 270 } },
  ground = {
    kind = "cave", x0 = -240, z0 = -310, x1 = 240, z1 = 250,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = LPLATE }, -- the mine's own dirt underfoot; the lab's deck plates where it built
    plates = { { -110, -296, 110, -196, 0.6 }, { -110, 12, 110, 40, 0.6 } },
    blocks = {
      { -96, -176, 96, 4 },             -- THE PIT under the rig
    },
    levels = {
      { -120, -300, 120, -200, 16 },    -- VOSSLER's NORTH GALLERY (raised)
    },
    ramps = {
      { 120, -260, 160, -200, 16, 0, axis = "x" },   -- the gallery's east steps (down to the east walk)
      { -160, -260, -120, -200, 0, 16, axis = "x" }, -- and its west steps
    },
    clear = { 0.03, 0.025, 0.035 },
    light = { amb = { 0.44, 0.38, 0.42 }, inf = { { 0.2, 0.9, 0.3, 0.55, 0.48, 0.58 } },
      pts = { { 0, 60, -86, 0.7, 0.35, 1.0, k = { 1, 0.002, 0.00003 } }, { -170, 40, -60, 0.9, 0.6, 0.45, k = { 1, 0.004, 0.0001 } },
        { 170, 40, -60, 0.9, 0.6, 0.45, k = { 1, 0.004, 0.0001 } }, { 0, 50, -250, 0.95, 0.7, 0.48, k = { 1, 0.003, 0.00006 } },
        { 0, 50, 190, 0.95, 0.7, 0.45, k = { 1, 0.003, 0.00006 } }, { 0, 110, -86, 0.6, 0.3, 0.9, k = { 1, 0.003, 0.00006 } } },
      fog = { 320, 1200, 0.05, 0.04, 0.06 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 10,
      lumps = { { x = -220, z = 180, r = 14, h = 16 }, { x = 220, z = 170, r = 14, h = 16 }, { x = -220, z = -200, r = 14, h = 18 } },
    },
    polish = {
      faces = { inset = 5, peaks = 22, tint = { 196, 150, 126 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = -170, z = 60, r = 36, s = "ash", tint = { 150, 118, 96 } }, { x = 170, z = 40, r = 36, s = "ash", tint = { 150, 118, 96 } } },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 90, low = 14, seed = 161, run = 34,
    open = {
      { -110, 4, 110, 110 },            -- the apron over the pit (railed; the reveal looks over it)
      { -110, -180, 110, 8 },           -- the pit (its own block)
      { -120, -300, 120, -196 },        -- VOSSLER's north gallery (raised, built)
      { 120, -260, 160, -200 }, { -160, -260, -120, -200 },   -- the gallery's steps
    },
    paths = {
      { pts = { { 0, 252 }, { -60, 196 }, { -190, 176 } }, w = { 70, 120, 90 } },      -- the south walk (west half)
      { pts = { { 0, 200 }, { 80, 186 }, { 190, 170 } }, w = { 120, 110, 90 } },        -- (east half)
      { pts = { { -170, 170 }, { -176, 40 }, { -164, -80 }, { -160, -230 } }, w = { 80, 70, 80, 70 } },    -- the west walk
      { pts = { { 170, 170 }, { 176, 30 }, { 166, -120 }, { 176, -270 } }, w = { 80, 74, 80, 70 } },       -- the east walk to the lift
    },
    discs = { { -170, 180, 46 }, { 170, 186, 42 }, { -170, -60, 44 }, { 170, -80, 44 }, { 0, 150, 60 } },
    pillars = { { -176, 120, 13 }, { 184, 120, 12 }, { -186, -150, 13 }, { 188, -10, 12 } },
  },
  look = {
    cam = { dist = 270, pitch = 0.8 },
    cave = {
      pts = { { -240, 246 }, { -240, 60 }, { -240, -120 }, { -232, -250 }, { -190, -308 }, { -60, -310 }, { 60, -310 }, { 190, -308 },
        { 232, -250 }, { 240, -120 }, { 240, 60 }, { 240, 246 } },
      h = 240, over = 14, amp = 18, scale = 32, foot = 4, tile = 46, seed = 163, drips = 14,
      tex = ROCK, crownTex = ROCK, crown = 250, tint = { 170, 124, 112 }, topDark = 0.9,
      lip = { pts = { { -250, -26 }, { 26, 250 } }, z = 242, h = 6, r = 8 },
      apron = { z = 240, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -220, 200, 12, 8, s = 3.4 }, { 220, 200, 12, 8, s = 3.4 }, { -220, -100, 10, 7, s = 3 }, { 226, -200, 10, 7, s = 3 } },
    pools = { { 0, -86, 110, c = { 0.65, 0.35, 1.0 }, a = 0.18 }, { 0, 190, 50, c = { 1.0, 0.72, 0.45 }, a = 0.22 }, { -170, -60, 34, c = { 1.0, 0.72, 0.45 }, a = 0.18 },
      { 170, -80, 34, c = { 1.0, 0.72, 0.45 }, a = 0.18 }, { 0, -250, 50, c = { 1.0, 0.72, 0.45 }, a = 0.2 } },
    dust = { rate = 10, x0 = -220, z0 = -300, x1 = 220, z1 = 240, h = 50, c = { 0.8, 0.75, 1.0 }, a = 0.26, wind = 0.8 },
    mist = { { 0, -86, 130, y = -2, c = { 0.4, 0.3, 0.6 }, a = 0.14, rise = 5, top = 90, when = { flag = "lq12.takeover", is = false } },
      { 0, -86, 120, y = -2, c = { 0.55, 0.48, 0.4 }, a = 0.12, rise = 4, top = 70, when = LIT } },
    grade = { 0.14, 0.07, 0.1, 0.05, vignette = 0.45, vr = 0.02, vg = 0.01, vb = 0.04 },
  },
  lava = {
    ns = "lq12",
    -- THE CAPTIVE: REGISTEEL in the cradle (plus/lava/LavaField: the disc's battle model by reference)
    captives = { { id = "registeel", species = 403, x = 0, z = -86, y = -8, f = 0, mh = 70, when = CAPTIVE } },
    -- the rig: clamp towers, the crown of field lines (violet -> gold)
    rigs = { { x = 0, z = -86, r = 62, h = 84, when = CAPTIVE, lit = LIT } },   -- (low: the north gallery stays in view of the room camera)
    pumps = { { x = -170, z = -140, lit = LIT }, { x = 170, z = -150, lit = LIT } },
    conduits = {
      { pts = { { -44, 96, -86 }, { -170, 96, -140 }, { -170, 46, -140 } }, r = 4, lit = LIT },
      { pts = { { 44, 96, -86 }, { 170, 96, -150 }, { 170, 46, -150 } }, r = 4, lit = LIT },
      { pts = { { -170, 46, -140 }, { -230, 60, -140 }, { -236, 120, 60 }, { -80, 120, 240 } }, r = 3.6, lit = LIT },
      { pts = { { 170, 46, -150 }, { 230, 60, -150 }, { 236, 120, 60 }, { 80, 120, 240 } }, r = 3.6, lit = LIT },
    },
    glows = {
      { 0, 40, -86, 70, c = { 0.6, 0.3, 1.0 }, a = 0.3, pulse = 1.2, when = { flag = "lq12.takeover", is = false } },
      { 0, 96, -86, 44, c = { 0.62, 0.22, 0.95 }, a = 0.45, pulse = 2.2, when = { flag = "lq12.takeover", is = false } },
      { 0, 96, -86, 50, c = { 1.0, 0.8, 0.36 }, a = 0.5, pulse = 1.3, when = LIT },
      { 0, 30, -86, 30, c = { 0.6, 0.85, 1.0 }, a = 0.3, pulse = 2.0, when = { flag = "lq12.snagged" } },
      { 150, 30, -268, 22, c = { 1.0, 0.3, 0.2 }, a = 0.3, pulse = 1.6, when = { flag = "lq12.takeover", is = false } },
      { 150, 30, -268, 24, c = { 0.4, 1.0, 0.5 }, a = 0.3, pulse = 1.0, when = LIT },
    },
  },
  -- the CRUCIBLE in the pit under the cradle: molten steel (TownFx's lava sunk below its rim - the terrain's sink), the
  -- chamber lit from below (plus/lava/LavaGlow)
  fx = {
    lava = { { -96, -176, 96, 4, 0, flow = { 0.1, 0.25, 0.12 } } },
    vents = { { -196, 0, 200 }, { 196, 0, 190, dark = true }, { -196, 0, -230, dark = true } },
    embers = 24,
    haze = { 1, 0.5, 0.3, 0.06 },
  },
  discSets = {
    { id = "ch_term_w", room = "D1_garage_1F", set = 3, x = -70, y = 16, z = -290, f = 0, mode = "loop", clip = 1 },
    { id = "ch_term_e", room = "D1_garage_1F", set = 3, x = 40, y = 16, z = -290, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq12_lift_sign", kind = "sign", x = 176, y = 0, z = -232, f = 270, look = "lq12.lift_look", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq12_vossler", char = 29, x = 0, y = 16, z = -224, f = 0, talk = "lq12.talk_vossler", name = "lq12.vossler_name",
      when = { flag = "lq12.vossler_gone", is = false } },
    { id = "lq12_odell2", char = 16, x = 50, y = 16, z = -232, f = 0, talk = "lq12.talk_odell", name = "lq12.odell_name",
      when = { all = { LIT, { flag = "lq12.odell_left", is = false } } } },
  },
  triggers = {
    { id = "lq12_chamber_in", x = 0, y = 0, z = 200, w = 80, d = 14, script = "lq12.chamber_in", when = { flag = "lq12.seen_chamber", is = false } },
    { id = "lq12_console", x = -80, y = 16, z = -268, w = 22, d = 12, script = "lq12.console" },
    { id = "lq12_rig", x = 0, y = 16, z = -194, w = 44, d = 10, script = "lq12.rig" },
  },
  props = {
    { id = "pD2_d1", piece = "under.crate_pair", x = 41, y = 0, z = 129, f = 75, scale = 0.91, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "cipher_lab.metal_crates", x = -41, y = 0, z = 129, f = 165, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "under.barrel", x = -87, y = 0, z = 148, f = 105, scale = 0.70, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.duct_block", x = 87, y = 0, z = 148, f = 45, scale = 0.84, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "under.barrels_pair", x = 55, y = 0, z = 105, f = 105, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.crate_pair", x = -55, y = 0, z = 105, f = 60, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "r1d_1", piece = "cipher_lab.steel_cylinder", x = -201, y = 0, z = 199, f = 167, scale = 0.83, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_2", piece = "cipher_lab.steel_cylinder", x = -194, y = 0, z = 196, f = 222, scale = 0.72, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_3", piece = "cipher_lab.floor_clamp", x = 197, y = 0, z = 188, f = 250, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_4", piece = "cipher_lab.floor_clamp", x = 196, y = 0, z = 197, f = 275, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_5", piece = "cipher_lab.steel_cylinder", x = -193, y = 0, z = 61, f = 71, scale = 0.87, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_6", piece = "cipher_lab.metal_crate", x = -186, y = 0, z = 55, f = 279, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_7", piece = "under.barrel", x = 186, y = 0, z = 79, f = 312, scale = 0.72, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_8", piece = "under.barrels_shadow", x = 208, y = 0, z = 80, f = 174, scale = 0.88, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_9", piece = "under.barrels_shadow", x = -197, y = 0, z = -93, f = 172, scale = 0.69, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_10", piece = "cipher_lab.floor_clamp", x = -186, y = 0, z = -90, f = 104, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_11", piece = "under.barrel", x = 194, y = 0, z = -110, f = 83, scale = 0.78, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_12", piece = "cipher_lab.duct_block", x = 191, y = 0, z = -112, f = 172, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_13", piece = "interiors.crate_stack_small", x = -99, y = 16, z = -286, f = 79, scale = 0.66, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_14", piece = "under.barrels_shadow", x = -107, y = 16, z = -295, f = 36, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_15", piece = "under.barrel", x = 108, y = 16, z = -292, f = 102, scale = 0.71, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_16", piece = "interiors.crate_stack_small", x = 114, y = 16, z = -297, f = 277, scale = 0.77, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_17", piece = "cipher_lab.floor_clamp", x = 113, y = 16, z = -287, f = 22, scale = 0.64, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_18", piece = "interiors.crate_stack_small", x = -68, y = 0, z = 142, f = 235, scale = 0.75, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_19", piece = "under.metal_box", x = -68, y = 0, z = 160, f = 253, scale = 0.79, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_20", piece = "interiors.crate_stack_small", x = -51, y = 0, z = 150, f = 304, scale = 0.68, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_21", piece = "cipher_lab.steel_cylinder", x = 50, y = 0, z = 143, f = 139, scale = 0.86, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_22", piece = "cipher_lab.metal_crate", x = 58, y = 0, z = 141, f = 266, scale = 0.62, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    { id = "r1d_23", piece = "under.metal_box", x = 63, y = 0, z = 155, f = 285, scale = 0.67, solid = false }, -- registeel1: dressing clusters at the walls (density, 22)
    -- the north gallery: the rig's console bank, the service lift, tube lights
    { id = "n_console", piece = "cipher_lab.machine_pipes", x = -80, y = 16, z = -296, f = 0, scale = 0.9 },
    { id = "n_gen", piece = "cipher_lab.generator", x = 90, y = 16, z = -296, f = 0, scale = 0.8 },
    { id = "n_tube_w", piece = "lights.tube_light", x = -60, y = 80, z = -306, f = 0, solid = false },
    { id = "n_tube_e", piece = "lights.tube_light", x = 60, y = 80, z = -306, f = 0, solid = false },
    { id = "lift_tower", piece = "under.girder_tower", x = 196, y = 0, z = -270, f = 0, solid = false, scale = 0.5 },
    { id = "lift_cage", piece = "under.lamp_platform_small", x = 176, y = 0, z = -262, f = 270, solid = false, scale = 0.6 },
    { id = "lift_lamp", piece = "lights.red_light_bar", x = 196, y = 70, z = -280, f = 0, solid = false },
    -- the rail round the pit (the apron's foreground) and the walks' gear
    { id = "a_rail_w", piece = "cipher_lab.pipe_post_b", x = -90, y = 0, z = 14, f = 0 },
    { id = "a_rail_c", piece = "cipher_lab.pipe_post_b", x = 0, y = 0, z = 14, f = 0 },
    { id = "a_rail_e", piece = "cipher_lab.pipe_post_b", x = 90, y = 0, z = 14, f = 0 },
    { id = "a_cyls", piece = "cipher_lab.steel_cylinders", x = 100, y = 0, z = 80, f = 270, scale = 0.7 },
    { id = "a_crate", piece = "cipher_lab.metal_crate", x = -96, y = 0, z = 76, f = 20, scale = 0.7 },
    { id = "s_crates", piece = "under.crate_stack", x = -196, y = 0, z = 220, f = 90, scale = 0.8 },
    { id = "s_drums", piece = "under.barrels_pair", x = 196, y = 0, z = 214, f = 270, scale = 0.8, solid = false },
    { id = "s_lamp_w", piece = "lights.barrel_lantern", x = -40, y = 0, z = 230, f = 0, solid = false },
    { id = "s_lamp_e", piece = "lights.barrel_lantern", x = 40, y = 0, z = 230, f = 0, solid = false },
    { id = "w_lamp", piece = "lights.barrel_lantern", x = -196, y = 0, z = 0, f = 0, solid = false },
    { id = "e_lamp", piece = "lights.barrel_lantern", x = 196, y = 0, z = 20, f = 0, solid = false },
    { id = "w_duct", piece = "cipher_lab.duct_block", x = -196, y = 0, z = -110, f = 90, scale = 0.7, solid = false },
    { id = "ch_box1", model = "t_box_00", x = -196, y = 0, z = -180, f = 90, solid = true },
  },
  finds = {
    { id = "ch_f1", x = -196, z = -180, item = 19, n = 1 },                 -- FULL RESTORE (the west walk's end)
    { id = "ch_f2", x = 196, z = 120, item = 21, n = 2, hidden = true },    -- HYPER POTION x2
  },
  doors = {
    { id = "to_vault", x = 0, y = 0, z = 250, r = 10, to = { room = "plus:lq12_vault", entry = 2 } },
    -- VOSSLER's SERVICE LIFT: up to the UPPER FLOOR once the rig is taken (the way home)
    { id = "to_upper", x = 196, y = 0, z = -258, r = 9, to = { room = "plus:lq12_upper", entry = 4 }, when = LIT },
  },
}
