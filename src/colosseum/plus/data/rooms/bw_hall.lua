-- COLOSSEUM+ LEGENDS round 21 room "plus:bw_hall": THE BROOD WORKS, room 2 of 5 - THE INCUBATOR HALL (MQH, chapter I5;
-- COLOSSEUM_PLUS.md 9 #28). A T of lab floor (legends/LegendShape plan): the long north bank under the NURSERY SHUTTER, the
-- stem down to the gully's blast door, a west bay (bank A; the records door north of it) and an east bay (bank C). The Cipher lab's own
-- white panels and circuit walls BY REFERENCE (D1_labo_B1, as I3's deep lab), the disc's live terminals (D1_garage_1F set 3),
-- ducts, cylinders; ROUND 21's ORIGINALS: the INCUBATOR RACKS (glass cradles under heat coils) and the HEAT-VENT VALVES.
--   * P2 THE HEAT INTERLOCK: three banks (A west, B north, C east) run hot; vented in the maintenance order (B, A, C - the
--     records office's PC log) the nursery shutter lifts; out of order, the safety trips and all three shut again.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local VENTED = { flag = "mqh.vented" }
local HOT = { flag = "mqh.vented", is = false }
local function hot(id) return { flag = "mqh.vent_" .. id, is = false } end
return {
  kind = "room",
  id = "plus:bw_hall",
  base = "M2_houseA_1F",
  title = "INCUBATOR HALL",
  -- 1 = in from the gully (south door); 2 = back from the records office (west door); 3 = back from the nursery (north)
  entries = { { 0, 0, 150, 180 }, { -122, 0, -128, 90 }, { 0, 0, -146, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -150, z0 = -180, x1 = 150, z1 = 180,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    -- legends22: the valves' machine plinths (8 u) and the console's control step (6 u) - structures, not steps
    levels = { { -150, -40, -100, 14, 8 }, { 100, -40, 150, 14, 8 }, { -150, -180, -66, -164, 8 }, { -34, -124, 34, -100, 6 } },
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } },
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    plates = { { -40, -176, 40, -140, 0.6 } },
    clear = { 0.04, 0.05, 0.07 },
    light = { amb = { 0.5, 0.5, 0.56 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.64, 0.7 } },
      pts = { { 0, 50, -130, 1.0, 0.6, 0.35 }, { -115, 50, 0, 1.0, 0.6, 0.35 }, { 115, 50, 0, 1.0, 0.6, 0.35 }, { 0, 50, 80, 0.8, 0.88, 1.0 } } },
    polish = {
      doorways = {
        { x = 0, z = -180, f = 0, kind = "door", w = 21, h = 25, depth = 3, s = "trim", s2 = "plate" },
        { x = -150, z = -128, f = 90, kind = "door", w = 21, h = 25, depth = 3, s = "trim", s2 = "plate" },
      },
      faces = false,
      hall = {
        -- (no pilasters: their caps lay coplanar on the cornice - tests/colosseum_zfight1)
        ledges = { { y = 54, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { { -40, 90, 40, 102, s = "band", tint = { 160, 170, 180 } }, { -3, -96, 3, 86, s = "band", tint = { 150, 158, 168 } }, { -130, -40, -96, -28, s = "band", tint = { 160, 170, 180 } }, { 96, -40, 130, -28, s = "band", tint = { 160, 170, 180 } } },
          inlays = { { -36, -172, 36, -144, s = "plate", tint = { 200, 190, 170 }, frame = { w = 2.5, h = 0.8, s = "band" } },
            { -142, 16, -108, 40, s = "plate", tint = { 220, 186, 70 }, frame = { w = 2, h = 0.8, s = "band" } }, { 108, 16, 142, 40, s = "plate", tint = { 220, 186, 70 }, frame = { w = 2, h = 0.8, s = "band" } },
            { -118, -162, -82, -140, s = "plate", tint = { 220, 186, 70 }, frame = { w = 2, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.5 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 170, 176, 186 } },
        apron = { depth = 140, s = "floor", tint = { 150, 156, 166 } },
      },
    },
  },
  look = {
    dust = { rate = 6, x0 = -150, z0 = -180, x1 = 150, z1 = 180, h = 30, c = { 1.0, 0.85, 0.7 }, a = 0.3, wind = 1 },
    glows = {
      -- the heat coils glow until each bank is vented
      { -125, 26, -10, 18, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 6, when = hot("a") },
      { -60, 26, -168, 26, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 6, when = hot("b") },
      { 60, 26, -168, 26, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 6, when = hot("b") },
      { 125, 26, -10, 18, c = { 1.0, 0.5, 0.2 }, a = 0.45, pulse = 6, when = hot("c") },
      { 0, 40, -176, 10, c = { 1.0, 0.25, 0.2 }, a = 0.5, pulse = 8, when = HOT },          -- the interlock lamp: red ...
      { 0, 40, -176, 10, c = { 0.3, 1.0, 0.45 }, a = 0.5, when = VENTED },                  -- ... green once vented
    },
    mist = {
      { -125, 10, 26, y = 10, c = { 0.95, 0.95, 0.95 }, a = 0.18, rise = 10, top = 70, when = { flag = "mqh.vent_a" } },
      { -100, -160, 26, y = 10, c = { 0.95, 0.95, 0.95 }, a = 0.18, rise = 10, top = 70, when = { flag = "mqh.vent_b" } },
      { 125, 10, 26, y = 10, c = { 0.95, 0.95, 0.95 }, a = 0.18, rise = 10, top = 70, when = { flag = "mqh.vent_c" } },
    },
  },
  discSets = {
    { id = "bw_term_w", room = "D1_garage_1F", set = 3, x = -40, y = 0, z = 40, f = 90, mode = "loop", clip = 1 },
    { id = "bw_term_e", room = "D1_garage_1F", set = 3, x = 40, y = 0, z = 40, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "bw_sign_hall", kind = "sign", x = 30, y = 0, z = 136, f = 0, look = "mqh.sign_hall", piece = "signage.wall_terminal" },
  },
  triggers = {
    { id = "mqh_hall_in", x = 0, y = 0, z = 120, w = 60, d = 16, script = "mqh.hall" },
    { id = "mqh_valve_a", x = -125, y = 0, z = 32, w = 16, d = 12, script = "mqh.valve_a", uxHint = { icon = "hand", spent = { flag = "mqh.vented" } } },
    { id = "mqh_valve_b", x = -100, y = 0, z = -148, w = 16, d = 12, script = "mqh.valve_b", uxHint = { icon = "hand", spent = { flag = "mqh.vented" } } },
    { id = "mqh_valve_c", x = 125, y = 0, z = 32, w = 16, d = 12, script = "mqh.valve_c", uxHint = { icon = "hand", spent = { flag = "mqh.vented" } } },
    { id = "mqh_shutter_look", x = 34, y = 0, z = -160, w = 14, d = 10, script = "mqh.shutter", when = HOT },
  },
  props = {
    -- the north bank: racks along the north wall either side of the shutter, bank B's valve at the west end
    { id = "bw_rack_n3", piece = "legends2.incubator_rack", x = 64, y = 0, z = -170, f = 0 },
    { id = "bw_rack_n4", piece = "legends2.incubator_rack", x = 128, y = 0, z = -170, f = 0 },
    { id = "bw_valve_b", piece = "legends2.vent_valve", x = -100, y = 0, z = -158, f = 0 },
    -- the west bay (bank A) and the east bay (bank C)
    { id = "bw_rack_w2", piece = "legends2.incubator_rack", x = -96, y = 0, z = 50, f = 180 },
    { id = "bw_valve_a", piece = "legends2.vent_valve", x = -125, y = 0, z = 22, f = 0 },
    { id = "bw_rack_e2", piece = "legends2.incubator_rack", x = 96, y = 0, z = 50, f = 180 },
    { id = "bw_valve_c", piece = "legends2.vent_valve", x = 125, y = 0, z = 22, f = 0 },
    -- the stem: racks along both walls, the terminals, crates by the door
    -- density (22): an island of racks down the stem (two aisles), the control desk in the north bank, machines by the walls
    { id = "bw_rack_i1", piece = "legends2.incubator_rack", x = 0, y = 0, z = 0, f = 90 },
    { id = "bw_rack_i2", piece = "legends2.incubator_rack", x = 0, y = 0, z = 56, f = 90 },
    { id = "bw_island_cyl", piece = "cipher_lab.steel_cylinder", x = 0, y = 0, z = 92, f = 0, solid = false },
    { id = "bw_rack_m1", piece = "legends2.incubator_rack", x = -38, y = 0, z = -64, f = 0 }, -- (build-right density: walk 0.79)
    { id = "bw_rack_m2", piece = "legends2.incubator_rack", x = 38, y = 0, z = -64, f = 0 },
    { id = "bw_console", piece = "glasslab.console", x = 0, y = 6, z = -112, f = 180 }, -- legends22: a Cipher console on the control step (the curved desk read as two mounds)
    { id = "bw_gen_w", piece = "cipher_lab.generator", x = -60, y = 0, z = -100, f = 0, scale = 0.8 },
    { id = "bw_gen_e", piece = "cipher_lab.generator", x = 60, y = 0, z = -100, f = 0, scale = 0.8 },
    { id = "bw_cyls_w", piece = "cipher_lab.steel_cylinders", x = -48, y = 0, z = -30, f = 90, scale = 0.8 },
    { id = "bw_cyls_e", piece = "cipher_lab.steel_cylinders", x = 48, y = 0, z = -30, f = 270, scale = 0.8 },
    { id = "bw_crates_w", piece = "interiors.crate_stack_small", x = -48, y = 0, z = 140, f = 10, scale = 0.8 },
    { id = "bw_crates_e", piece = "under.crate_pair", x = 48, y = 0, z = 140, f = 200, scale = 0.8 },
    { id = "bw_bay_w_cyl", piece = "cipher_lab.steel_cylinder", x = -140, y = 0, z = 50, f = 0 },
    { id = "bw_bay_e_cyl", piece = "cipher_lab.steel_cylinder", x = 140, y = 0, z = 50, f = 0 },
    { id = "bw_rack_s1", piece = "legends2.incubator_rack", x = -48, y = 0, z = 100, f = 90 },
    { id = "bw_rack_s2", piece = "legends2.incubator_rack", x = 48, y = 0, z = 100, f = 270 },
    { id = "bw_crates_door", piece = "cipher_lab.metal_crates", x = -40, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "bw_cyl_door", piece = "cipher_lab.steel_cylinders", x = 42, y = 0, z = 160, f = 0, scale = 0.8 },
    { id = "bw_duct_w", piece = "cipher_lab.duct_block", x = -140, y = 60, z = -100, f = 90, solid = false },
    { id = "bw_duct_e", piece = "cipher_lab.duct_block", x = 140, y = 60, z = -100, f = 270, solid = false },
    { id = "bw_pipes_n", piece = "cipher_lab.machine_pipes", x = 0, y = 50, z = -178, f = 0, solid = false },
    { id = "bw_vent_1", piece = "cipher_lab.floor_vent", x = -24, y = 0, z = -142, f = 0, solid = false },
    { id = "bw_vent_2", piece = "cipher_lab.floor_vent", x = 24, y = 0, z = -142, f = 0, solid = false },
    { id = "bw_tube_1", piece = "lights.tube_light", x = -64, y = 60, z = -178, f = 0, solid = false },
    { id = "bw_tube_2", piece = "lights.tube_light", x = 64, y = 60, z = -178, f = 0, solid = false },
    { id = "bw_tube_3", piece = "lights.tube_light_b", x = -148, y = 50, z = 20, f = 90, solid = false },
    { id = "bw_tube_4", piece = "lights.tube_light_b", x = 148, y = 50, z = 20, f = 270, solid = false },
    -- legends22 (coordinator: "valve stations as real machine bays"): each valve stands in front of a raised MACHINE PLINTH
    -- (8 u) - generator, cylinder bank, gauge panels, deck rails - with a hazard pad at its foot; the console on a control step
    { id = "bw_bay_a_gen", piece = "cipher_lab.generator", x = -125, y = 8, z = -6, f = 0, scale = 0.85 },
    { id = "bw_bay_a_cyl", piece = "cipher_lab.steel_cylinders", x = -143, y = 8, z = -30, f = 0, scale = 0.7 },
    { id = "bw_bay_a_gauge", piece = "crawler.gauge_panel", x = -104, y = 8, z = 8, f = 0 },
    { id = "bw_bay_a_rail1", piece = "crawler.deck_rail", x = -101, y = 8, z = -30, f = 0 },
    { id = "bw_bay_a_rail2", piece = "crawler.deck_rail", x = -101, y = 8, z = -4, f = 0 },
    { id = "bw_bay_a_pipes", piece = "cipher_lab.machine_pipes", x = -125, y = 40, z = -40, f = 0, solid = false },
    { id = "bw_bay_a_drum", piece = "crawler.cable", x = -82, y = 0, z = -40, f = 0, scale = 0.7 },
    { id = "bw_bay_c_gen", piece = "cipher_lab.generator", x = 125, y = 8, z = -6, f = 0, scale = 0.85 },
    { id = "bw_bay_c_cyl", piece = "cipher_lab.steel_cylinders", x = 143, y = 8, z = -30, f = 0, scale = 0.7 },
    { id = "bw_bay_c_gauge", piece = "crawler.gauge_panel", x = 104, y = 8, z = 8, f = 0 },
    { id = "bw_bay_c_rail1", piece = "crawler.deck_rail", x = 101, y = 8, z = -30, f = 0 },
    { id = "bw_bay_c_rail2", piece = "crawler.deck_rail", x = 101, y = 8, z = -4, f = 0 },
    { id = "bw_bay_c_pipes", piece = "cipher_lab.machine_pipes", x = 125, y = 40, z = -40, f = 0, solid = false },
    { id = "bw_bay_c_drum", piece = "crawler.cable", x = 82, y = 0, z = -40, f = 0, scale = 0.7 },
    { id = "bw_bay_b_gen", piece = "cipher_lab.generator", x = -100, y = 8, z = -174, f = 0, scale = 0.85 },
    { id = "bw_bay_b_cyl", piece = "cipher_lab.steel_cylinders", x = -126, y = 8, z = -173, f = 90, scale = 0.7 },
    { id = "bw_bay_b_gauge", piece = "crawler.gauge_panel", x = -76, y = 8, z = -168, f = 0 },
    { id = "bw_bay_b_case", piece = "crawler.case", x = -138, y = 0, z = -150, f = 0 },
    { id = "bw_console_step_rail", piece = "crawler.deck_rail", x = -38, y = 6, z = -112, f = 0 },
    { id = "bw_console_step_rail2", piece = "crawler.deck_rail", x = 38, y = 6, z = -112, f = 0 },
    { id = "bw_stem_drum_w", piece = "crawler.cable", x = -40, y = 0, z = 24, f = 0, scale = 0.6 },
    { id = "bw_stem_drum_e", piece = "crawler.cable", x = 40, y = 0, z = 24, f = 0, scale = 0.6 },
    -- the shutter's interlock panel (scene subject) and the records door's frame
    { id = "bw_shutter", piece = "signage.lit_panel", x = 30, y = 26, z = -178, f = 0, solid = false },
    { id = "bw_rec_frame", piece = "bk_under.door_frame", x = -148, y = 0, z = -128, f = 90, kit = { dw = 26, dh = 30, open = true }, solid = false }, -- (build-right scan: its collider held the door's centre)
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 202, r = 10, to = { room = "plus:bw_yard", entry = 2 } },
    { id = "to_records", x = -146, y = 0, z = -128, r = 10, to = { room = "plus:bw_records", entry = 1 },
      look = { room = "M4_out", set = 2, x = -150.8, y = 0, z = -128, f = 90 }, stepIn = true }, -- (played: by the west bay the walk round bank A stepped into it - the north bank's west end now)
    { id = "to_nursery", x = 0, y = 0, z = -174, r = 10, to = { room = "plus:bw_nursery", entry = 1 }, when = VENTED,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -180.8, f = 0 }, stepIn = true, _bld = "polishB" },
  },
}
