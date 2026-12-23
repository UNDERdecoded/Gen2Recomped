-- COLOSSEUM+ LEGENDS round 21 room "plus:bw_lamp": THE BROOD WORKS, room 5 of 5 - THE SHADOW LAMP (MQH, chapter I5;
-- COLOSSEUM_PLUS.md 9 #28). An octagonal hall (legends/LegendShape plan, the corners cut away) round the raised LAMP DAIS
-- (12 u, a stair south): ROUND 21's ORIGINAL SHADOW LAMP (a gantry over a violet glass cage) above the empty cradles, its
-- master switch in a cage behind, cable runs, the Cipher lab's panels and machines BY REFERENCE.
--   * the boss reveal (SceneCam: the lamp, THESSALY); ADMIN THESSALY (+ Shadow MUDKIP sh44; at half HP the lamp flares -
--     legends/LegendPhase boost, two turns);
--   * the master switch (A, after THESSALY): the lamp dies (the scene; the violet light goes out here and in the nursery);
--   * the shells (A): taken home for DELLA - MQH done.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local LIT = { flag = "mqh.lamp_off", is = false }
local OFF = { flag = "mqh.lamp_off" }
return {
  kind = "room",
  id = "plus:bw_lamp",
  base = "M2_houseA_1F",
  title = "THE SHADOW LAMP",
  -- 1 = in from the nursery (south door)
  entries = { { 0, 0, 140, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -170, z0 = -170, x1 = 170, z1 = 170,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } },
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    -- the LAMP DAIS (12 u) and its stair south
    -- legends22 (coordinator: "centred on a dramatic dais"): THE LAMP DAIS in the middle of the octagon (12 u), its stair south
    levels = { { -64, -104, 64, 20, 12 },
      { -104, 58, -48, 108, 8 }, { 48, 58, 104, 108, 8 },        -- legends23: the two CONTROL GALLERIES (8 u decks) either side of the walk in
      { -96, 120, -40, 142, 6 }, { 40, 120, 96, 142, 6 } },      -- legends23: the waiting CRADLE BEDS by the door (the wide view was empty floor)
    ramps = { { -14, 20, 14, 46, 12, 0, axis = "z" } },
    clear = { 0.03, 0.02, 0.05 },
    light = { amb = { 0.4, 0.36, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.55, 0.45, 0.75 } },
      pts = { { 0, 60, -48, 0.75, 0.35, 1.0 }, { -110, 50, 60, 0.6, 0.62, 0.75 }, { 110, 50, 60, 0.6, 0.62, 0.75 } } },
    polish = {
      faces = false,
      hall = {
        -- (no pilasters: their caps lay coplanar on the cornice - tests/colosseum_zfight1)
        ledges = { { y = 70, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { -- conduit trenches: console ring -> dais
            { -92, -43, -64, -37, s = "band", tint = { 150, 140, 170 } }, { 64, -43, 92, -37, s = "band", tint = { 150, 140, 170 } },
            { -3, -128, 3, -104, s = "band", tint = { 150, 140, 170 } }, { -80, -120, -60, -104, s = "band", tint = { 150, 140, 170 } },
            { 60, -120, 80, -104, s = "band", tint = { 150, 140, 170 } }, { -3, 46, 3, 120, s = "band", tint = { 150, 140, 170 } } },
          inlays = { -- the hazard band round the dais foot
            { -70, -110, 70, -106, s = "plate", tint = { 220, 186, 70 } }, { -70, 22, -18, 26, s = "plate", tint = { 220, 186, 70 } }, { 18, 22, 70, 26, s = "plate", tint = { 220, 186, 70 } },
            { -70, -106, -66, 22, s = "plate", tint = { 220, 186, 70 } }, { 66, -106, 70, 22, s = "plate", tint = { 220, 186, 70 } },
            { -48, 58, -45, 108, s = "plate", tint = { 220, 186, 70 } }, { 45, 58, 48, 108, s = "plate", tint = { 220, 186, 70 } }, -- legends23: the galleries' feet
            { -96, 117, -40, 120, s = "plate", tint = { 220, 186, 70 } }, { 40, 117, 96, 120, s = "plate", tint = { 220, 186, 70 } }, -- legends23: the cradle beds
            { -26, 128, 26, 162, s = "plate", tint = { 150, 144, 170 }, frame = { w = 2.5, h = 0.8, s = "band" } } }, -- legends23: the door's landing pad
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 120, s = "band", face = "wall", tint = { 160, 156, 180 } },
        apron = { depth = 150, s = "floor", tint = { 140, 136, 156 } },
      },
    },
  },
  look = {
    dust = { rate = 6, x0 = -170, z0 = -170, x1 = 170, z1 = 170, h = 30, c = { 0.8, 0.65, 1.0 }, a = 0.32, wind = 1 },
    glows = {
      { 0, 52, -48, 34, c = { 0.55, 0.2, 1.0 }, a = 0.6, pulse = 6, when = LIT },     -- THE LAMP
      { 0, 14, -48, 50, c = { 0.45, 0.15, 0.9 }, a = 0.35, when = LIT },              -- its pool on the dais
      { 52, 30, -48, 8, c = { 1.0, 0.25, 0.2 }, a = 0.5, pulse = 9, when = LIT },     -- the switch cage's lamp
      { 52, 30, -48, 8, c = { 0.3, 1.0, 0.45 }, a = 0.45, when = OFF },
      { -86, 26, 131, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, { -50, 26, 131, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, -- legends23: the cradle beds
      { 86, 26, 131, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, { 50, 26, 131, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -88, 30, 70, 10, c = { 0.4, 0.9, 1.0 }, a = 0.3, pulse = 3 }, { 88, 30, 70, 10, c = { 0.4, 0.9, 1.0 }, a = 0.3, pulse = 3 }, -- legends23: the gallery consoles
    },
    mist = { { 0, -48, 56, y = 12, c = { 0.5, 0.3, 0.8 }, a = 0.14, rise = 4, top = 60, when = LIT } },
  },
  discSets = {
    { id = "bw_lamp_term_w", room = "D1_garage_1F", set = 3, x = -120, y = 0, z = -60, f = 90, mode = "loop", clip = 1 },
    { id = "bw_lamp_term_e", room = "D1_garage_1F", set = 3, x = 120, y = 0, z = -60, f = 270, mode = "loop", clip = 1 },
  },
  npcs = {
    { id = "mqh_thessaly", char = 31, x = 0, y = 12, z = 6, f = 0, talk = "mqh.thessaly", name = "mqh.thessaly_name" },
  },
  triggers = {
    { id = "mqh_lamp_in", x = 0, y = 0, z = 70, w = 90, d = 16, script = "mqh.lamp", walkIn = true }, -- (played: TouchText read the "lamp" script as an A-only look, the reveal never ran)
    { id = "mqh_switch", x = 36, y = 12, z = -48, w = 10, d = 14, script = "mqh.lamp_switch", uxHint = { icon = "hand", spent = OFF } },
    { id = "mqh_shells", x = -38, y = 12, z = -8, w = 12, d = 10, script = "mqh.shells", uxHint = { icon = "hand", spent = { flag = "mqh.done" } } },
  },
  props = {
    -- legends22: THE LAMP at the dais's heart; the shells' cradle by its south-west leg; the master switch cage on the dais's east
    -- side (played r21: no lamp between the camera and Wes there); deck rails on the dais rim; a RING of consoles and cable
    -- drums round the dais on the floor, conduit trenches from them to the dais; tanks and racks on the octagon's walls
    { id = "bw_lamp_rig", piece = "legends2.shadow_lamp", x = 0, y = 12, z = -48, f = 0 },
    { id = "bw_shells", piece = "legends2.egg_shells", x = -38, y = 12, z = -20, f = 0 },
    { id = "bw_lamp_switch", piece = "cipher_lab.generator", x = 52, y = 12, z = -48, f = 270, scale = 0.7 },
    { id = "bw_switch_cage", piece = "cipher_lab.pipe_post_b", x = 52, y = 12, z = -68, f = 0 },
    { id = "bw_switch_cage2", piece = "cipher_lab.pipe_post_b", x = 52, y = 12, z = -28, f = 0 },
    { id = "bw_rail_w88", piece = "crawler.deck_rail", x = -61, y = 12, z = -88, f = 0 },
    { id = "bw_rail_e88", piece = "crawler.deck_rail", x = 61, y = 12, z = -88, f = 0 },
    { id = "bw_rail_w60", piece = "crawler.deck_rail", x = -61, y = 12, z = -60, f = 0 },
    { id = "bw_rail_e60", piece = "crawler.deck_rail", x = 61, y = 12, z = -60, f = 0 },
    { id = "bw_rail_w0", piece = "crawler.deck_rail", x = -61, y = 12, z = 0, f = 0 },
    { id = "bw_rail_e0", piece = "crawler.deck_rail", x = 61, y = 12, z = 0, f = 0 },
    { id = "bw_rail_sm46", piece = "crawler.deck_rail", x = -46, y = 12, z = 17, f = 90 },
    { id = "bw_rail_sm24", piece = "crawler.deck_rail", x = -21, y = 12, z = 17, f = 90 },
    { id = "bw_rail_s24", piece = "crawler.deck_rail", x = 21, y = 12, z = 17, f = 90 },
    { id = "bw_rail_s46", piece = "crawler.deck_rail", x = 46, y = 12, z = 17, f = 90 },
    { id = "bw_rail_nm46", piece = "crawler.deck_rail", x = -46, y = 12, z = -101, f = 90 },
    { id = "bw_rail_nm16", piece = "crawler.deck_rail", x = -16, y = 12, z = -101, f = 90 },
    { id = "bw_rail_n16", piece = "crawler.deck_rail", x = 16, y = 12, z = -101, f = 90 },
    { id = "bw_rail_n46", piece = "crawler.deck_rail", x = 46, y = 12, z = -101, f = 90 },
    { id = "bw_l_console_1", piece = "glasslab.console", x = -104, y = 0, z = -40, f = 90 },
    { id = "bw_l_console_2", piece = "glasslab.console", x = 104, y = 0, z = -40, f = 270 },
    { id = "bw_l_console_3", piece = "glasslab.console", x = -80, y = 0, z = -132, f = 0 },
    { id = "bw_l_console_4", piece = "glasslab.console", x = 80, y = 0, z = -132, f = 0 },
    { id = "bw_l_console_5", piece = "glasslab.console", x = 0, y = 0, z = -140, f = 0 },
    { id = "bw_l_console_6", piece = "glasslab.console", x = -96, y = 0, z = 48, f = 180 },
    { id = "bw_l_console_7", piece = "glasslab.console", x = 96, y = 0, z = 48, f = 180 },
    { id = "bw_l_drum_1", piece = "crawler.cable", x = -84, y = 0, z = -84, f = 0, scale = 0.8 },
    { id = "bw_l_drum_2", piece = "crawler.cable", x = 84, y = 0, z = -84, f = 0, scale = 0.8 },
    { id = "bw_l_drum_3", piece = "crawler.cable", x = -84, y = 0, z = 14, f = 0, scale = 0.8 },
    { id = "bw_l_drum_4", piece = "crawler.cable", x = 84, y = 0, z = 14, f = 0, scale = 0.8 },
    { id = "bw_l_node_w", piece = "glasslab.node", x = -36, y = 0, z = 70, f = 0 }, -- legends23: x 40 -> 36 (the gallery deck's foot)
    { id = "bw_l_node_e", piece = "glasslab.node", x = 36, y = 0, z = 70, f = 0 },
    -- legends23 (coordinator: the WIDE view still mostly empty floor): the CONTROL GALLERIES (8 u decks, rails on the walk side,
    -- a rack, a console and a cable drum on each) and the CRADLE BEDS by the door (three cribs each, waiting for the lamp)
    { id = "bw_l_g_rack_w", piece = "legends2.incubator_rack", x = -76, y = 8, z = 100, f = 0 },
    { id = "bw_l_g_rack_e", piece = "legends2.incubator_rack", x = 76, y = 8, z = 100, f = 0 },
    { id = "bw_l_g_console_w", piece = "glasslab.console", x = -86, y = 8, z = 70, f = 180 },
    { id = "bw_l_g_console_e", piece = "glasslab.console", x = 86, y = 8, z = 70, f = 180 },
    { id = "bw_l_g_drum_w", piece = "crawler.cable", x = -60, y = 8, z = 78, f = 0, scale = 0.6 },
    { id = "bw_l_g_drum_e", piece = "crawler.cable", x = 60, y = 8, z = 78, f = 0, scale = 0.6 },
    { id = "bw_l_g_rail_w1", piece = "crawler.deck_rail", x = -50, y = 8, z = 68, f = 0 },
    { id = "bw_l_g_rail_w2", piece = "crawler.deck_rail", x = -50, y = 8, z = 96, f = 0 },
    { id = "bw_l_g_rail_e1", piece = "crawler.deck_rail", x = 50, y = 8, z = 68, f = 0 },
    { id = "bw_l_g_rail_e2", piece = "crawler.deck_rail", x = 50, y = 8, z = 96, f = 0 },
    { id = "bw_l_crib_w1", piece = "legends2.egg_crib", x = -86, y = 6, z = 131, f = 90 },
    { id = "bw_l_crib_w2", piece = "legends2.egg_crib", x = -68, y = 6, z = 131, f = 90 },
    { id = "bw_l_crib_w3", piece = "legends2.egg_crib", x = -50, y = 6, z = 131, f = 90 },
    { id = "bw_l_crib_e1", piece = "legends2.egg_crib", x = 86, y = 6, z = 131, f = 270 },
    { id = "bw_l_crib_e2", piece = "legends2.egg_crib", x = 68, y = 6, z = 131, f = 270 },
    { id = "bw_l_crib_e3", piece = "legends2.egg_crib", x = 50, y = 6, z = 131, f = 270 },
    { id = "bw_l_vent_s1", piece = "cipher_lab.floor_vent", x = -30, y = 0, z = 112, f = 0, solid = false },
    { id = "bw_l_vent_s2", piece = "cipher_lab.floor_vent", x = 30, y = 0, z = 112, f = 0, solid = false },
    { id = "bw_l_rack_1", piece = "legends2.incubator_rack", x = -158, y = 0, z = -60, f = 90 },
    { id = "bw_l_rack_2", piece = "legends2.incubator_rack", x = -158, y = 0, z = -10, f = 90 },
    { id = "bw_l_rack_3", piece = "legends2.incubator_rack", x = 158, y = 0, z = -60, f = 270 },
    { id = "bw_l_rack_4", piece = "legends2.incubator_rack", x = 158, y = 0, z = -10, f = 270 },
    { id = "bw_l_cyl_nw", piece = "cipher_lab.steel_cylinders", x = -110, y = 0, z = -112, f = 45, scale = 0.9 },
    { id = "bw_l_cyl_ne", piece = "cipher_lab.steel_cylinders", x = 110, y = 0, z = -112, f = 315, scale = 0.9 },
    { id = "bw_l_gen_sw", piece = "cipher_lab.generator", x = -120, y = 0, z = 92, f = 45, scale = 0.9 },
    { id = "bw_l_gen_se", piece = "cipher_lab.generator", x = 120, y = 0, z = 92, f = 315, scale = 0.9 },
    { id = "bw_l_piston_w", piece = "crawler.piston", x = -150, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "bw_l_piston_e", piece = "crawler.piston", x = 150, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "bw_l_crates", piece = "cipher_lab.metal_crates", x = -76, y = 0, z = 158, f = 20, scale = 0.7 }, -- legends23: (-60, 140) -> behind the cradle beds
    { id = "bw_l_drums", piece = "under.barrels_pair", x = 76, y = 0, z = 158, f = 300 },
    { id = "bw_l_gauge_n", piece = "crawler.gauge_panel", x = -40, y = 30, z = -168, f = 0, solid = false },
    { id = "bw_l_gauge_n2", piece = "crawler.gauge_panel", x = 40, y = 30, z = -168, f = 0, solid = false },
    { id = "bw_l_pipes_w", piece = "cipher_lab.machine_pipes", x = -100, y = 60, z = -168, f = 0, solid = false },
    { id = "bw_l_pipes_e", piece = "cipher_lab.machine_pipes", x = 100, y = 60, z = -168, f = 0, solid = false },
    { id = "bw_l_tube_w", piece = "lights.tube_light_b", x = -168, y = 60, z = 40, f = 90, solid = false },
    { id = "bw_l_tube_e", piece = "lights.tube_light_b", x = 168, y = 60, z = 40, f = 270, solid = false },
    { id = "bw_l_light_bar", piece = "lights.red_light_bar", x = 0, y = 80, z = -168, f = 0, solid = false },
  },
  doors = {
    { id = "lamp_out", x = 0, y = 0, z = 192, r = 10, to = { room = "plus:bw_nursery", entry = 2 } },
  },
}
