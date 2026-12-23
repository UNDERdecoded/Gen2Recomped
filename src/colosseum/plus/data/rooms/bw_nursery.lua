-- COLOSSEUM+ LEGENDS round 21 room "plus:bw_nursery": THE BROOD WORKS, room 4 of 5 - THE NURSERY (MQH, chapter I5;
-- COLOSSEUM_PLUS.md 9 #28). A U (legends/LegendShape plan) round a sealed linen store: the south bay in from the shutter, the
-- west arm (KEEPER ISKA's cribs), the east arm (KEEPER DORNE's cribs) up to the lamp room's door. The Cipher lab's panels BY
-- REFERENCE; ROUND 21's ORIGINALS: the NURSERY CRIBS (an egg under a violet bulb each), incubator racks.
--   * BROOD KEEPER ISKA (+ Shadow TREECKO sh42) and BROOD KEEPER DORNE (+ Shadow TORCHIC sh43) - sight trainers; DORNE stands
--     in the east arm before the lamp room's door;
--   * the arrival scene (SceneCam: the cribs, the keepers).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local LIT = { flag = "mqh.lamp_off", is = false }
return {
  kind = "room",
  id = "plus:bw_nursery",
  base = "M2_houseA_1F",
  title = "NURSERY",
  -- 1 = in from the incubator hall (the shutter, south); 2 = back from the lamp room (north-east door)
  entries = { { 0, 0, 122, 180 }, { 102, 0, -120, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -150, z0 = -150, x1 = 150, z1 = 150,
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    -- legends22: the crib plinths (6 u: a structure, not a step)
    levels = { { -150, -140, -126, 40, 6 }, { -78, -140, -54, 40, 6 }, { 54, -140, 78, 40, 6 }, { 126, -140, 150, 40, 6 },
      { -94, 98, -38, 120, 6 }, { 38, 98, 94, 120, 6 }, { -52, 58, 52, 90, 6 } }, -- legends23: the bay's two crib beds + the raised nurse station (the wide view was empty floor)
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } },
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    clear = { 0.04, 0.04, 0.06 },
    light = { amb = { 0.44, 0.42, 0.52 }, inf = { { 0.3, 0.85, 0.4, 0.55, 0.5, 0.7 } },
      pts = { { -102, 40, -40, 0.7, 0.45, 1.0 }, { 102, 40, -40, 0.7, 0.45, 1.0 }, { 0, 50, 100, 0.85, 0.9, 1.0 } } },
    polish = {
      doorways = { { x = 102, z = -150, f = 0, kind = "door", w = 21, h = 25, depth = 3, s = "trim", s2 = "plate" } },
      faces = false,
      hall = {
        -- (no pilasters: their caps lay coplanar on the cornice - tests/colosseum_zfight1)
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = { ao = { w = 16, a = 0.5 },
          inlays = { -- hazard bands along the plinths, the bay's console pad
            { -126, -140, -123, 40, s = "plate", tint = { 220, 186, 70 } }, { -81, -140, -78, 40, s = "plate", tint = { 220, 186, 70 } },
            { 78, -140, 81, 40, s = "plate", tint = { 220, 186, 70 } }, { 123, -140, 126, 40, s = "plate", tint = { 220, 186, 70 } },
            { -56, 90, 56, 93, s = "plate", tint = { 220, 186, 70 } }, -- legends23: the nurse station's foot (its pad is now a raised deck)
            { -94, 95, -38, 98, s = "plate", tint = { 220, 186, 70 } }, { 38, 95, 94, 98, s = "plate", tint = { 220, 186, 70 } }, -- legends23: the bay's crib beds
            { -30, 124, 30, 146, s = "plate", tint = { 160, 154, 178 }, frame = { w = 2.5, h = 0.8, s = "band" } } }, -- legends23: the shutter's landing pad
          grates = { -- conduit trenches down the aisles and across the bay
            { -104, -100, -100, -12, s = "band", tint = { 150, 150, 165 } }, { 100, -76, 104, -4, s = "band", tint = { 150, 150, 165 } },
            { -30, 106, 30, 110, s = "band", tint = { 150, 150, 165 } }, { -124, 106, -100, 110, s = "band", tint = { 150, 150, 165 } }, { 100, 106, 124, 110, s = "band", tint = { 150, 150, 165 } } } }, -- legends23: across the bay between the crib beds
        rim = { w = 100, s = "band", face = "wall", tint = { 170, 176, 186 } },
        apron = { depth = 130, s = "floor", tint = { 150, 156, 166 } },
      },
    },
  },
  look = {
    dust = { rate = 5, x0 = -150, z0 = -150, x1 = 150, z1 = 150, h = 26, c = { 0.85, 0.75, 1.0 }, a = 0.3, wind = 1 },
    glows = {
      -- the cribs' violet bulbs (every other crib), out once the lamp is
      { -138, 26, -128, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -66, 26, -128, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 66, 26, -128, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 138, 26, -128, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -138, 26, -76, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -66, 26, -76, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 66, 26, -76, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 138, 26, -76, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -138, 26, -24, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -66, 26, -24, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 66, 26, -24, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 138, 26, -24, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -138, 26, 28, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { -66, 26, 28, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 66, 26, 28, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 138, 26, 28, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
      { 0, 26, 72, 12, c = { 0.4, 0.9, 1.0 }, a = 0.35, pulse = 3 },   -- the nurse console (legends23: on its raised station)
      { -84, 26, 109, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, { -48, 26, 109, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, -- legends23: the bay's crib beds
      { 84, 26, 109, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT }, { 48, 26, 109, 9, c = { 0.6, 0.3, 1.0 }, a = 0.42, pulse = 5, when = LIT },
    },
  },
  npcs = {
    { id = "mqh_iska", char = 30, x = -102, y = 0, z = -70, f = 0, trainer = "mqh.iska", sight = 50, name = "mqh.iska_name" },
    { id = "mqh_dorne", char = 43, x = 102, y = 0, z = -40, f = 0, trainer = "mqh.dorne", sight = 50, name = "mqh.dorne_name" },
  },
  triggers = {
    { id = "mqh_nursery_in", x = 0, y = 0, z = 96, w = 60, d = 16, script = "mqh.nursery" },
  },
  props = {
    -- legends22 (coordinator: "big empty lavender floors"): each arm = two CRIB PLINTHS (6 u, hazard-banded) along its walls with
    -- a crib every 26 u, an incubator-rack island down the middle (two 16 u aisles), conduit grates; the bay = racks on the
    -- south wall, the nurse console island, cylinder banks; cable drums, gauge panels, lab pods between
    { id = "bw_crib_w1", piece = "legends2.egg_crib", x = -138, y = 6, z = -128, f = 90 },
    { id = "bw_crib_wi1", piece = "legends2.egg_crib", x = -66, y = 6, z = -128, f = 270 },
    { id = "bw_crib_e1", piece = "legends2.egg_crib", x = 138, y = 6, z = -128, f = 270 },
    { id = "bw_crib_ei1", piece = "legends2.egg_crib", x = 66, y = 6, z = -128, f = 90 },
    { id = "bw_crib_w2", piece = "legends2.egg_crib", x = -138, y = 6, z = -102, f = 90 },
    { id = "bw_crib_wi2", piece = "legends2.egg_crib", x = -66, y = 6, z = -102, f = 270 },
    { id = "bw_crib_e2", piece = "legends2.egg_crib", x = 138, y = 6, z = -102, f = 270 },
    { id = "bw_crib_ei2", piece = "legends2.egg_crib", x = 66, y = 6, z = -102, f = 90 },
    { id = "bw_crib_w3", piece = "legends2.egg_crib", x = -138, y = 6, z = -76, f = 90 },
    { id = "bw_crib_wi3", piece = "legends2.egg_crib", x = -66, y = 6, z = -76, f = 270 },
    { id = "bw_crib_e3", piece = "legends2.egg_crib", x = 138, y = 6, z = -76, f = 270 },
    { id = "bw_crib_ei3", piece = "legends2.egg_crib", x = 66, y = 6, z = -76, f = 90 },
    { id = "bw_crib_w4", piece = "legends2.egg_crib", x = -138, y = 6, z = -50, f = 90 },
    { id = "bw_crib_wi4", piece = "legends2.egg_crib", x = -66, y = 6, z = -50, f = 270 },
    { id = "bw_crib_e4", piece = "legends2.egg_crib", x = 138, y = 6, z = -50, f = 270 },
    { id = "bw_crib_ei4", piece = "legends2.egg_crib", x = 66, y = 6, z = -50, f = 90 },
    { id = "bw_crib_w5", piece = "legends2.egg_crib", x = -138, y = 6, z = -24, f = 90 },
    { id = "bw_crib_wi5", piece = "legends2.egg_crib", x = -66, y = 6, z = -24, f = 270 },
    { id = "bw_crib_e5", piece = "legends2.egg_crib", x = 138, y = 6, z = -24, f = 270 },
    { id = "bw_crib_ei5", piece = "legends2.egg_crib", x = 66, y = 6, z = -24, f = 90 },
    { id = "bw_crib_w6", piece = "legends2.egg_crib", x = -138, y = 6, z = 2, f = 90 },
    { id = "bw_crib_wi6", piece = "legends2.egg_crib", x = -66, y = 6, z = 2, f = 270 },
    { id = "bw_crib_e6", piece = "legends2.egg_crib", x = 138, y = 6, z = 2, f = 270 },
    { id = "bw_crib_ei6", piece = "legends2.egg_crib", x = 66, y = 6, z = 2, f = 90 },
    { id = "bw_crib_w7", piece = "legends2.egg_crib", x = -138, y = 6, z = 28, f = 90 },
    { id = "bw_crib_wi7", piece = "legends2.egg_crib", x = -66, y = 6, z = 28, f = 270 },
    { id = "bw_crib_e7", piece = "legends2.egg_crib", x = 138, y = 6, z = 28, f = 270 },
    { id = "bw_crib_ei7", piece = "legends2.egg_crib", x = 66, y = 6, z = 28, f = 90 },
    { id = "bw_n_isl_w1", piece = "legends2.incubator_rack", x = -102, y = 0, z = -124, f = 90 },
    { id = "bw_n_isl_w2", piece = "legends2.incubator_rack", x = -102, y = 0, z = 14, f = 90 },
    { id = "bw_n_isl_e1", piece = "legends2.incubator_rack", x = 102, y = 0, z = 18, f = 90 },
    { id = "bw_n_pod_e", piece = "realgam2.lab_pod", x = 102, y = 0, z = -92, f = 0 },
    { id = "bw_n_rack_bw", piece = "legends2.incubator_rack", x = -86, y = 0, z = 64, f = 0 }, -- (the bay's racks off the south wall: they stood between the camera and Wes)
    { id = "bw_n_rack_be", piece = "legends2.incubator_rack", x = 86, y = 0, z = 64, f = 0 },
    { id = "bw_n_console", piece = "glasslab.console", x = 0, y = 6, z = 72, f = 180 }, -- legends23: y 0 -> 6, the island is a raised nurse station
    { id = "bw_n_pod_w", piece = "realgam2.lab_pod", x = -34, y = 6, z = 72, f = 0 },
    { id = "bw_n_pod_e2", piece = "realgam2.lab_pod", x = 34, y = 6, z = 72, f = 0 },
    -- legends23 (coordinator: the WIDE view still mostly empty floor): two crib beds across the bay (3 cribs each under violet
    -- bulbs), the station's screen on the store wall, low kit along the shutter's landing
    { id = "bw_crib_bw1", piece = "legends2.egg_crib", x = -84, y = 6, z = 109, f = 90 },
    { id = "bw_crib_bw2", piece = "legends2.egg_crib", x = -66, y = 6, z = 109, f = 90 },
    { id = "bw_crib_bw3", piece = "legends2.egg_crib", x = -48, y = 6, z = 109, f = 90 },
    { id = "bw_crib_be1", piece = "legends2.egg_crib", x = 84, y = 6, z = 109, f = 270 },
    { id = "bw_crib_be2", piece = "legends2.egg_crib", x = 66, y = 6, z = 109, f = 270 },
    { id = "bw_crib_be3", piece = "legends2.egg_crib", x = 48, y = 6, z = 109, f = 270 },
    { id = "bw_n_screen", piece = "signage.screen_green", x = 0, y = 26, z = 55, f = 0, solid = false },
    { id = "bw_n_gauge_st", piece = "crawler.gauge_panel", x = -30, y = 22, z = 55, f = 0, solid = false },
    { id = "bw_n_gauge_st2", piece = "crawler.gauge_panel", x = 30, y = 22, z = 55, f = 0, solid = false },
    { id = "bw_n_case_s1", piece = "cipher_lab.floor_clamp", x = -96, y = 0, z = 140, f = 0, solid = false }, -- (played r23: a case here closed the west lane to ISKA's arm for the pathfinder; at -58 it closed a dead pocket)
    { id = "bw_n_crate_s", piece = "cipher_lab.metal_crate", x = 96, y = 0, z = 140, f = 0, scale = 0.7 },
    { id = "bw_n_vent_s1", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = 132, f = 0, solid = false },
    { id = "bw_n_vent_s2", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 132, f = 0, solid = false },
    { id = "bw_n_cyl_w", piece = "cipher_lab.steel_cylinders", x = -132, y = 0, z = 100, f = 90, scale = 0.8 },
    { id = "bw_n_cyl_e", piece = "cipher_lab.steel_cylinders", x = 132, y = 0, z = 100, f = 270, scale = 0.8 },
    { id = "bw_n_drum_w", piece = "crawler.cable", x = -128, y = 0, z = 62, f = 0, scale = 0.7 },
    { id = "bw_n_drum_e", piece = "crawler.cable", x = 128, y = 0, z = 62, f = 0, scale = 0.7 },
    { id = "bw_n_gauge_w", piece = "crawler.gauge_panel", x = -148, y = 24, z = -90, f = 90, solid = false },
    { id = "bw_n_gauge_e", piece = "crawler.gauge_panel", x = 148, y = 24, z = -60, f = 270, solid = false },
    { id = "bw_n_gauge_s", piece = "crawler.gauge_panel", x = -56, y = 24, z = -20, f = 270, solid = false },
    { id = "bw_n_gauge_s2", piece = "crawler.gauge_panel", x = 56, y = 24, z = -20, f = 90, solid = false },
    { id = "bw_n_tube_1", piece = "lights.tube_light_b", x = -148, y = 50, z = -40, f = 90, solid = false },
    { id = "bw_n_tube_2", piece = "lights.tube_light_b", x = 148, y = 50, z = -40, f = 270, solid = false },
    { id = "bw_n_tube_3", piece = "lights.tube_light_b", x = -60, y = 50, z = 148, f = 180, solid = false },
    { id = "bw_n_tube_4", piece = "lights.tube_light_b", x = 60, y = 50, z = 148, f = 180, solid = false },
    { id = "bw_n_pipes", piece = "cipher_lab.machine_pipes", x = -102, y = 50, z = -148, f = 0, solid = false },
    { id = "bw_n_duct_w", piece = "cipher_lab.duct_block", x = -148, y = 58, z = 40, f = 90, solid = false },
    { id = "bw_n_duct_e", piece = "cipher_lab.duct_block", x = 148, y = 58, z = 40, f = 270, solid = false },
    { id = "bw_n_lamp_sign", piece = "signage.neon_arrow", x = 124, y = 40, z = -146, f = 0, solid = false },
  },
  doors = {
    { id = "nursery_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:bw_hall", entry = 3 } },
    { id = "to_lamp", x = 102, y = 0, z = -146, r = 10, to = { room = "plus:bw_lamp", entry = 1 },
      look = { room = "M4_out", set = 2, x = 102, y = 0, z = -150.8, f = 0 }, stepIn = true },
  },
}
