-- COLOSSEUM+ LEGENDS round 23 room "plus:sq15_wing": PHENAC STADIUM's EXHIBITION WING (side quest SQ15 "Exhibition Night",
-- chapter I2; COLOSSEUM_PLUS.md 4 / 9 #4 "stadium side wing"). Through a side door off the stadium's entrance hall
-- (overlays/M1_stadium_1F_sq15.lua). ASSEMBLED BY REFERENCE in Phenac's own sandstone and blue-glyph plaster (sub-textures of
-- M1_out's atlas, as the Waterworks), the desert's sand (M1_out) and Realgam's carpet (D4_tower_2F).
-- legends24 (coordinator: "a plain rectangular box room with a flat beige tiled floor"): rebuilt as a STADIUM HALL - in through an
-- ENTRANCE TUNNEL (the trophy plinths in it), the STANDS wrap the ring in a U (west / east and two south wings flanking the
-- tunnel's mouth), tiered 8 / 16 / 24 u up to the walls, the hall's corners stepped round (legends/LegendShape plan), the STAGE in
-- an APSE at the north end; the ring sits in an ARENA SAND apron, carpet RUNNERS from the tunnel to the ring and the ring to the
-- stage, LIGHTING RIGS (lamp towers, light bars over the stands).
--   * the arrival scene (SceneCam: the stands, the court, the stage, the MC);
--   * three CHALLENGERS round the ring (ALDO, PERRIN, SOLLA - talk to battle), then THE STAR (LIORA) steps out on the stage;
--   * the MC at the stair's foot (the reward: POKe COUPONS + TM27 RETURN), the STADIUM MEDIC by the west stand (rest).
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
local STAR = { flag = "sq15.star" }
local GOLD = { 220, 186, 90 }
local SANDT = { 232, 206, 160 }
return {
  kind = "room",
  id = "plus:sq15_wing",
  base = "M1_houseA_1F",
  title = "EXHIBITION WING",
  -- 1 = in from the stadium's entrance hall (the tunnel's south door)
  entries = { { 0, 0, 140, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -150, z0 = -140, x1 = 150, z1 = 150,
    wallH = 96,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 10, cope = "capb", capTex = WALL, capTint = { 150, 140, 120 } },
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    levels = {
      { -64, -140, 64, -106, 10 },                                                        -- 1 the STAGE in its apse (its stair south)
      { -150, -90, -112, 76, 8 }, { -150, -90, -126, 76, 16 }, { -150, -90, -138, 76, 24 }, -- 2-4 the WEST stand's tiers
      { 112, -90, 150, 76, 8 }, { 126, -90, 150, 76, 16 }, { 138, -90, 150, 76, 24 },       -- 5-7 the EAST stand
      { -120, 76, -36, 112, 8 }, { -120, 94, -36, 112, 16 },                                -- 8-9 the south-west wing (by the tunnel's mouth)
      { 36, 76, 120, 112, 8 }, { 36, 94, 120, 112, 16 },                                    -- 10-11 the south-east wing
      { -36, -72, 36, 8, 12 },                                                              -- 12 the EXHIBITION RING (the bouts' POKeMON fight on it)
    },
    ramps = { { -12, -106, 12, -88, 10, 0, axis = "z" } },
    clear = { 0.05, 0.045, 0.04 },
    light = { amb = { 0.46, 0.43, 0.41 }, inf = { { 0.3, 0.85, 0.45, 0.75, 0.68, 0.56 } },
      pts = { { 0, 60, -30, 1.0, 0.92, 0.75 }, { 0, 50, -122, 0.95, 0.7, 0.45 }, { -110, 46, -10, 0.6, 0.58, 0.62 }, { 110, 46, -10, 0.6, 0.58, 0.62 }, { 0, 36, 128, 0.7, 0.6, 0.45 } } },
    polish = {
      faces = false,
      hall = {
        surfaces = { sand = SAND, carpet = CARPET },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        ledges = { { y = 64, h = 4, d = 4, s = "band" } },
        floor = { ao = { w = 16, a = 0.5 },
          inlays = {
            -- the ARENA SAND apron round the ring (the trainer boxes on it)
            { -70, -88, 70, -72, s = "sand", tint = SANDT }, { -70, 8, 70, 40, s = "sand", tint = SANDT },
            { -70, -72, -36, 8, s = "sand", tint = SANDT }, { 36, -72, 70, 8, s = "sand", tint = SANDT },
            -- gold bands at the ring's foot and the stage's edge
            { -40, -76, -37, 12, s = "plate", tint = GOLD }, { 37, -76, 40, 12, s = "plate", tint = GOLD }, { -40, -76, 40, -73, s = "plate", tint = GOLD }, { -40, 9, 40, 12, s = "plate", tint = GOLD },
            { -66, -102, -13, -99, s = "plate", tint = GOLD }, { 13, -102, 66, -99, s = "plate", tint = GOLD },
            -- the trainer boxes (framed glyph mats)
            { -62, -50, -44, -30, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2, h = 0.8, s = "band" } }, { 44, -50, 62, -30, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2, h = 0.8, s = "band" } },
            { -10, 16, 10, 34, s = "plate", tint = { 206, 196, 168 }, frame = { w = 2, h = 0.8, s = "band" } },
            -- the carpet RUNNERS: tunnel -> ring, the ring's flank -> the stage stair
            { -12, 40, 12, 146, s = "carpet", tint = { 200, 90, 90 } }, -- (not over the stage stair: played the audit's b FLAT)
            { -84, -98, -12, -88, s = "carpet", tint = { 200, 90, 90 } }, { 12, -98, 84, -88, s = "carpet", tint = { 200, 90, 90 } },
            -- the stands' gold kerbs
            { -112, -90, -109, 76, s = "plate", tint = GOLD }, { 109, -90, 112, 76, s = "plate", tint = GOLD },
            { -112, 73, -36, 76, s = "plate", tint = GOLD }, { 36, 73, 112, 76, s = "plate", tint = GOLD } },
          grates = { { -100, -100, -88, -96, s = "band", tint = { 150, 160, 176 } }, { 88, -100, 100, -96, s = "band", tint = { 150, 160, 176 } } } },
        rim = { w = 110, s = "band", face = "wall", tint = { 200, 188, 160 } },
        apron = { depth = 140, s = "floor", tint = { 190, 176, 150 } },
      },
    },
  },
  look = {
    dust = { rate = 4, x0 = -150, z0 = -140, x1 = 150, z1 = 150, h = 30, c = { 1.0, 0.95, 0.8 }, a = 0.25, wind = 1 },
    glows = {
      { -16, 15, -32, 34, c = { 1.0, 0.95, 0.8 }, a = 0.22 }, { 16, 15, -32, 34, c = { 1.0, 0.95, 0.8 }, a = 0.22 }, -- the ring's floodlights
      { -50, 24, -110, 8, c = { 1.0, 0.8, 0.45 }, a = 0.5, pulse = 4 }, { 50, 24, -110, 8, c = { 1.0, 0.8, 0.45 }, a = 0.5, pulse = 4 },
      { 0, 54, -136, 18, c = { 0.45, 1.0, 0.6 }, a = 0.3, pulse = 2 },
      { 0, 18, -122, 22, c = { 1.0, 0.85, 0.5 }, a = 0.45, pulse = 3, when = STAR },
      { -78, 16, -30, 8, c = { 1.0, 0.85, 0.55 }, a = 0.3, pulse = 3 }, { 78, 16, -30, 8, c = { 1.0, 0.85, 0.55 }, a = 0.3, pulse = 3 }, -- the judges' desk lamps
      { -70, 40, -88, 10, c = { 1.0, 0.95, 0.75 }, a = 0.45 }, { 70, 40, -88, 10, c = { 1.0, 0.95, 0.75 }, a = 0.45 },   -- the lamp towers' heads
      { -70, 40, 40, 10, c = { 1.0, 0.95, 0.75 }, a = 0.45 }, { 70, 40, 40, 10, c = { 1.0, 0.95, 0.75 }, a = 0.45 },
    },
  },
  npcs = {
    { id = "sq15_aldo", char = 7, x = -53, y = 0, z = -40, f = 90, trainer = "sq15.aldo", name = "sq15.aldo_name" },
    { id = "sq15_perrin", char = 25, x = 53, y = 0, z = -40, f = 270, trainer = "sq15.perrin", name = "sq15.perrin_name" },
    { id = "sq15_solla", char = 49, x = 0, y = 0, z = 25, f = 0, trainer = "sq15.solla", name = "sq15.solla_name" },
    { id = "sq15_liora", char = 47, x = 0, y = 10, z = -118, f = 0, trainer = "sq15.liora", name = "sq15.liora_name", when = STAR },
    { id = "sq15_mc", char = 26, x = 34, y = 0, z = -94, f = 0, talk = "sq15.talk_mc", name = "sq15.mc_name" },
    { id = "sq15_medic", char = 39, x = -96, y = 0, z = 50, f = 90, talk = "sq15.talk_medic", name = "sq15.medic_name" },
    -- the crowd on the stands
    { id = "sq15_fan_w1", char = 16, x = -118, y = 8, z = -50, f = 90, talk = "sq15.talk_fan_a", name = "sq15.fan_name" },
    { id = "sq15_fan_w2", char = 48, x = -118, y = 8, z = 20, f = 90, talk = "sq15.talk_fan_b", name = "sq15.fan_name" },
    { id = "sq15_fan_e1", char = 13, x = 118, y = 8, z = -20, f = 270, talk = "sq15.talk_fan_c", name = "sq15.fan_name" },
    { id = "sq15_fan_e2", char = 15, x = 118, y = 8, z = 40, f = 270, talk = "sq15.talk_fan_d", name = "sq15.fan_name" },
    { id = "sq15_fan_f1", char = 30, x = -70, y = 8, z = 82, f = 180, talk = "sq15.talk_fan_c", name = "sq15.fan_name" },
    { id = "sq15_fan_f2", char = 43, x = 70, y = 8, z = 82, f = 180, talk = "sq15.talk_fan_a", name = "sq15.fan_name" },
  },
  triggers = {
    { id = "sq15_wing_in", x = 0, y = 0, z = 96, w = 60, d = 16, script = "sq15.wing_in", walkIn = true },
    { id = "sq15_plaque_w", x = -10, y = 0, z = 128, w = 8, d = 12, script = "sq15.plaque_w", uxHint = { icon = "hand" } },
    { id = "sq15_plaque_e", x = 10, y = 0, z = 128, w = 8, d = 12, script = "sq15.plaque_e", uxHint = { icon = "hand" } },
  },
  props = {
    -- the stands: benches on the tiers (west / east: 8 and 16 u; the south wings: 8 and 16 u, facing the ring)
    { id = "sq15_bench_w1", piece = "original2.stone_bench", x = -119, y = 8, z = -70, f = 90 },
    { id = "sq15_bench_w2", piece = "original2.stone_bench", x = -119, y = 8, z = -6, f = 90 },
    { id = "sq15_bench_w3", piece = "original2.stone_bench", x = -119, y = 8, z = 52, f = 90 },
    { id = "sq15_bench_w4", piece = "original2.stone_bench", x = -132, y = 16, z = -50, f = 90 },
    { id = "sq15_bench_w5", piece = "original2.stone_bench", x = -132, y = 16, z = 10, f = 90 },
    { id = "sq15_bench_w6", piece = "original2.stone_bench", x = -132, y = 16, z = 60, f = 90 },
    { id = "sq15_bench_e1", piece = "original2.stone_bench", x = 119, y = 8, z = -70, f = 270 },
    { id = "sq15_bench_e2", piece = "original2.stone_bench", x = 119, y = 8, z = 6, f = 270 },
    { id = "sq15_bench_e3", piece = "original2.stone_bench", x = 119, y = 8, z = 60, f = 270 },
    { id = "sq15_bench_e4", piece = "original2.stone_bench", x = 132, y = 16, z = -50, f = 270 },
    { id = "sq15_bench_e5", piece = "original2.stone_bench", x = 132, y = 16, z = 10, f = 270 },
    { id = "sq15_bench_e6", piece = "original2.stone_bench", x = 132, y = 16, z = 60, f = 270 },
    { id = "sq15_bench_sw1", piece = "original2.stone_bench", x = -96, y = 8, z = 84, f = 180 },
    { id = "sq15_bench_sw2", piece = "original2.stone_bench", x = -50, y = 8, z = 84, f = 180 },
    { id = "sq15_bench_sw3", piece = "original2.stone_bench", x = -74, y = 16, z = 102, f = 180 },
    { id = "sq15_bench_se1", piece = "original2.stone_bench", x = 50, y = 8, z = 84, f = 180 },
    { id = "sq15_bench_se2", piece = "original2.stone_bench", x = 96, y = 8, z = 84, f = 180 },
    { id = "sq15_bench_se3", piece = "original2.stone_bench", x = 74, y = 16, z = 102, f = 180 },
    -- the LIGHTING RIGS: lamp towers at the sand apron's corners, light bars on the walls over the stands
    { id = "sq15_tower_1", piece = "lights.street_lamp", x = -70, y = 0, z = -88, f = 0, scale = 1.3 },
    { id = "sq15_tower_2", piece = "lights.street_lamp", x = 70, y = 0, z = -88, f = 0, scale = 1.3 },
    { id = "sq15_tower_3", piece = "lights.street_lamp", x = -70, y = 0, z = 40, f = 0, scale = 1.3 },
    { id = "sq15_tower_4", piece = "lights.street_lamp", x = 70, y = 0, z = 40, f = 0, scale = 1.3 },
    { id = "sq15_bar_w1", piece = "lights.red_light_bar", x = -148, y = 60, z = -40, f = 90, solid = false },
    { id = "sq15_bar_w2", piece = "lights.red_light_bar", x = -148, y = 60, z = 30, f = 90, solid = false },
    { id = "sq15_bar_e1", piece = "lights.red_light_bar", x = 148, y = 60, z = -40, f = 270, solid = false },
    { id = "sq15_bar_e2", piece = "lights.red_light_bar", x = 148, y = 60, z = 30, f = 270, solid = false },
    { id = "sq15_bar_n", piece = "lights.red_light_bar", x = 0, y = 70, z = -138, f = 0, solid = false },
    { id = "sq15_tube_sw", piece = "lights.tube_light_b", x = -78, y = 50, z = 148, f = 180, solid = false },
    { id = "sq15_tube_se", piece = "lights.tube_light_b", x = 78, y = 50, z = 148, f = 180, solid = false },
    -- the stage in its apse: lamps, display cases, the stadium's emblem and the score screen, palms
    { id = "sq15_stage_lamp_w", piece = "lights.lamp_stand", x = -50, y = 10, z = -112, f = 0 },
    { id = "sq15_stage_lamp_e", piece = "lights.lamp_stand", x = 50, y = 10, z = -112, f = 0 },
    { id = "sq15_emblem", piece = "original2.gym_emblem", x = 0, y = 64, z = -138, f = 0, solid = false },
    { id = "sq15_screen", piece = "signage.screen_green", x = 0, y = 44, z = -138, f = 0, solid = false },
    { id = "sq15_stage_panel", piece = "signage.lit_panel", x = 0, y = 26, z = -138, f = 0, solid = false },
    { id = "sq15_stage_palm_w", piece = "phenac.palm_planter", x = -56, y = 10, z = -126, f = 0, scale = 0.8 },
    { id = "sq15_stage_palm_e", piece = "phenac.palm_planter", x = 56, y = 10, z = -126, f = 0, scale = 0.8 },
    { id = "sq15_speaker_w", piece = "crawler.case", x = -36, y = 10, z = -132, f = 0, scale = 1.3 },
    { id = "sq15_speaker_e", piece = "crawler.case", x = 36, y = 10, z = -132, f = 0, scale = 1.3 },
    { id = "sq15_panel_w", piece = "signage.lit_panel", x = -100, y = 30, z = -108, f = 0, solid = false },
    { id = "sq15_panel_e", piece = "signage.lit_panel", x = 100, y = 30, z = -108, f = 0, solid = false },
    -- the ring: lamp posts at its corners, rails round its rim, THE PHENAC CUP on its pedestal; the judges' desks
    { id = "sq15_ring_post_1", piece = "lights.lamp_stand", x = -32, y = 12, z = -68, f = 0 },
    { id = "sq15_ring_post_2", piece = "lights.lamp_stand", x = 32, y = 12, z = -68, f = 0 },
    { id = "sq15_ring_post_3", piece = "lights.lamp_stand", x = -32, y = 12, z = 4, f = 0 },
    { id = "sq15_ring_post_4", piece = "lights.lamp_stand", x = 32, y = 12, z = 4, f = 0 },
    { id = "sq15_ring_rail_w1", piece = "crawler.deck_rail", x = -34, y = 12, z = -50, f = 0 },
    { id = "sq15_ring_rail_w2", piece = "crawler.deck_rail", x = -34, y = 12, z = -14, f = 0 },
    { id = "sq15_ring_rail_e1", piece = "crawler.deck_rail", x = 34, y = 12, z = -50, f = 0 },
    { id = "sq15_ring_rail_e2", piece = "crawler.deck_rail", x = 34, y = 12, z = -14, f = 0 },
    { id = "sq15_ring_rail_n1", piece = "crawler.deck_rail", x = -14, y = 12, z = -70, f = 90 },
    { id = "sq15_ring_rail_n2", piece = "crawler.deck_rail", x = 14, y = 12, z = -70, f = 90 },
    { id = "sq15_ring_rail_s1", piece = "crawler.deck_rail", x = -14, y = 12, z = 6, f = 90 },
    { id = "sq15_ring_rail_s2", piece = "crawler.deck_rail", x = 14, y = 12, z = 6, f = 90 },
    { id = "sq15_cup", piece = "original.badge_plinth", x = 0, y = 12, z = -32, f = 0 },
    { id = "sq15_judges_w", piece = "furnish.mart_counter_white", x = -78, y = 0, z = -30, f = 90, scale = 0.8 },
    { id = "sq15_judges_e", piece = "furnish.mart_counter_white", x = 78, y = 0, z = -30, f = 270, scale = 0.8 },
    -- the entrance tunnel: the trophy plinths either side (A: the plaques), lamps; the souvenir stall by the east stand
    { id = "sq15_trophy_w", piece = "original.badge_plinth", x = -20, y = 0, z = 128, f = 90 },
    { id = "sq15_trophy_e", piece = "original.badge_plinth", x = 20, y = 0, z = 128, f = 270 },
    { id = "sq15_lamp_t1", piece = "lights.glass_lamp", x = -22, y = 0, z = 114, f = 0 },
    { id = "sq15_lamp_t2", piece = "lights.glass_lamp", x = 22, y = 0, z = 114, f = 0 },
    { id = "sq15_lamp_t3", piece = "lights.glass_lamp", x = -22, y = 0, z = 144, f = 0 },
    { id = "sq15_lamp_t4", piece = "lights.glass_lamp", x = 22, y = 0, z = 144, f = 0 },
    { id = "sq15_stall", piece = "furnish.mart_counter_white", x = 96, y = 0, z = 52, f = 270, scale = 0.7 },
  },
  doors = {
    { id = "wing_out", x = 0, y = 0, z = 172, r = 10, to = { room = "M1_stadium_1F", entry = 1, at = { -5, 174, 90 } } },
  },
}
