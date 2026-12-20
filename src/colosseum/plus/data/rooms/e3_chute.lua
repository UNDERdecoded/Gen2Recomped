-- COLOSSEUM+ POSTGAME round 2 room "plus:e3_chute": E3 SNAGEM REGROUPS - the SPOIL CHUTE and its HOIST (COLOSSEUM_PLUS.md 3.5 E3).
-- The dig's spoil goes up to the canyon ledge by a cable HOIST at the chute's head: JORY's way out. An ORGANIC dug passage
-- (postgame/E3Shape -> polish/PolishShape.cave) winding north to the hoist chamber; P4 THE HOIST: BRAKE A, BRAKE B, the
-- COUNTERWEIGHT, the lever (a reset wheel puts it all back; JORY repeats the rule - never a soft-lock). Once it is free the
-- cage is the way out: up to the ledge over the hideout's yard (S2_out_2), where the chapter ends.
--   entries: 1 the south end (from the dig).
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local FREE = { all = { { flag = "e3.jory_free" }, { flag = "e3.done", is = false } } }
return {
  kind = "room",
  id = "plus:e3_chute",
  base = "M1_houseA_1F",
  title = "SNAGEM HIDEOUT - THE SPOIL CHUTE",
  entries = { { 0, 0, 150, 180 } },
  ground = {
    camCut = { h = 8 },
    kind = "cave", x0 = -130, z0 = -236, x1 = 130, z1 = 180, wallH = 64,
    south = { h = 9, gaps = { { -18, 18 } }, porch = 24 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.03, 0.025, 0.02 },
    light = { amb = { 0.3, 0.28, 0.25 }, inf = { { 0.3, 0.85, 0.4, 0.45, 0.38, 0.26 } },
      pts = { { 0, 44, 140, 1.0, 0.78, 0.45 }, { 10, 50, -170, 1.0, 0.75, 0.42 }, { 40, 40, 20, 0.95, 0.72, 0.42 } } },
    polish = {
      faces = false,
      rock = ROCK, -- (PolishSculpt.extend reads polish.rock first: its ipairs list stops at a nil first entry)
      surfaces = { worn = EARTH, rock = ROCK },
      trails = { { pts = { { 0, 180 }, { 0, 110 }, { 36, 50 }, { 44, -20 }, { 4, -80 }, { -20, -136 }, { 10, -190 } }, w = 24, s = "worn" } },
      relief = { seed = 47, noise = { amp = 1.2, scale = 24 }, trails = 1.0, flat = { { 0, 150, 24 }, { 10, -190, 36 } } },
    },
  },
  pgShape = { cave = {
    seed = 47, cell = 8, rough = 0.3, jag = { amp = 9, scale = 30 }, lip = { 0.3, 0.65 },
    paths = { { pts = { { 0, 186 }, { 0, 110 }, { 36, 50 }, { 44, -20 }, { 4, -80 }, { -20, -136 }, { 10, -190 } }, w = { 40, 46, 50, 46, 50, 52, 60 } } },
    chambers = { { 10, -176, 54 } },
    nooks = { { 70, 30, 18 }, { -40, 40, 16 } },
    pillars = { { 10, -150, 8 } },
    keep = { { -20, 160, 20, 186 }, { -14, -232, 34, -200 } },
  } },
  npcs = {
    { id = "e3_jory_chute", char = 90, x = -30, y = 0, z = -120, f = 0, talk = "e3.talk_jory_chute", name = "e3.jory_name", when = FREE },
  },
  triggers = {
    { id = "e3_chute_in", x = 0, y = 0, z = 130, w = 40, d = 10, script = "e3.chute_in", when = { flag = "e3.seen_chute", is = false } },
    { id = "e3_brakeA", x = -30, y = 0, z = -184, w = 10, d = 8, script = "e3.brakeA" },
    { id = "e3_brakeB", x = 50, y = 0, z = -184, w = 10, d = 8, script = "e3.brakeB" },
    { id = "e3_weight", x = 46, y = 0, z = -140, w = 10, d = 8, script = "e3.weight" },
    { id = "e3_lever", x = -28, y = 0, z = -146, w = 10, d = 8, script = "e3.lever" },
    { id = "e3_reset", x = 0, y = 0, z = -100, w = 10, d = 8, script = "e3.reset" },
  },
  props = {
    -- the hoist's head frame and cage, the counterweight, brakes, cable drum, lamps
    { id = "e3_hoist_frame", piece = "under.girder_tower", x = 10, y = 0, z = -226, f = 0, scale = 0.4, solid = false },
    { id = "e3_cage", piece = "bk_pyrite.fence", x = 10, y = 0, z = -214, f = 0, scale = 0.8, solid = false },
    { id = "e3_weight_p", piece = "cipher_lab.steel_cylinder", x = 60, y = 0, z = -140, f = 0, scale = 0.6 },
    { id = "e3_brakeA_p", piece = "cipher_lab.pipe_post_a", x = -40, y = 0, z = -192, f = 0, scale = 0.9 },
    { id = "e3_brakeB_p", piece = "cipher_lab.pipe_post_a", x = 60, y = 0, z = -192, f = 0, scale = 0.9 },
    { id = "e3_lever_p", piece = "cipher_lab.pipe_post_b", x = -40, y = 0, z = -150, f = 0, scale = 0.8 },
    { id = "e3_drum", piece = "outskirt.crate_wheel", x = -52, y = 0, z = -176, f = 90, scale = 0.8 },
    { id = "e3_reset_p", piece = "outskirt.wagon_wheel", x = 0, y = 0, z = -110, f = 0, scale = 0.6, solid = false },
    { id = "e3_c_lamp1", piece = "lights.lamp_stand", x = 50, y = 0, z = -210, f = 0, scale = 0.9, solid = false },
    { id = "e3_c_lamp2", piece = "lights.barrel_lantern", x = -22, y = 0, z = 160, f = 0, solid = false },
    { id = "e3_c_lamp3", piece = "lights.barrel_lantern_b", x = 60, y = 0, z = 30, f = 0, solid = false },
    { id = "e3_c_spoil", piece = "desert.rock_pair_low", x = -40, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "e3_c_crates", piece = "pyrite.crates_low", x = 70, y = 0, z = 34, f = 270, scale = 0.7 },
  },
  look = {
    glows = { { 50, 30, -210, 22, c = { 1.0, 0.8, 0.5 }, a = 0.22 }, { 10, 12, -214, 12, c = { 1.0, 0.3, 0.2 }, a = 0.4, pulse = 2, when = { flag = "e3.hoist", is = false } },
      { 10, 12, -214, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = { flag = "e3.hoist" } } },
    shafts = { { 10, -214, 10, 140, a = 0.08, c = { 255, 240, 200 } } },
  },
  doors = {
    { id = "to_dig", x = 0, y = 0, z = 194, r = 10, to = { room = "plus:e3_dig", entry = 2 } },
    { id = "hoist_up", x = 10, y = 0, z = -214, r = 9, to = { room = "S2_out_2", entry = 1, at = { -90, 220, 90 } }, when = { flag = "e3.hoist" } },
  },
}
