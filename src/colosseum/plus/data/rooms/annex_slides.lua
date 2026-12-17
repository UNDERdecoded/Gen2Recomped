-- COLOSSEUM+ DISC HUNT round 1 room "plus:annex_slides": THE GLASS ANNEX - the SLIDER HALL (COLOSSEUM_PLUS.md 9 #33,
-- quests/dh1.lua). A NEW interior (hm/HmGround hall; south wall open with the way out, as the disc's interiors),
-- ASSEMBLED in Realgam Tower's own look BY REFERENCE (D4_tower_2F's checker floor, marble, arched frieze and moulding),
-- Realgam's glass pillars, capsule pedestals and lab pods (catalog realgam2), and three of the disc's ANIMATED sets
-- placed through plus/dischunt/DiscSets: the TUBE LIFT (Realgam Tower's glass capsule in its tube, D4_tower_1F_1 set 3,
-- its own rise / sink clips - Wes rides it, Ride9's rider rule), the dome's turning SHUTTERS (D4_dome_9 sets 2-3) and a
-- Cipher TERMINAL with a live screen (D1_garage_1F set 3).
-- The puzzle: the middle band of the hall is crossed only by SLIDERS (moving walkways, puzzle/GymMech14 belts): the wide
-- RETURN SLIDER in the middle always runs south; the WEST SLIDER runs south too until its GENERATOR is charged by an
-- ELECTRIC-type POKeMON (TYPE PUZZLE, the ORRE RANGERS lend one when nobody can) - then it turns and carries Wes north to
-- the tube landing (a researcher, the TUBE LIFT up to the lab).
local FLOOR = { room = "D4_tower_2F", mat = 9, px = { 0, 0, 256, 256 }, tile = 48 }
local WALL = { room = "D4_tower_2F", mat = 15, px = { 0, 0, 256, 256 }, tile = 60 }
local MARBLE = { room = "D4_tower_2F", mat = 2, px = { 0, 0, 256, 256 }, tile = 40 }
local BAND = { room = "D4_tower_2F", mat = 4, px = { 0, 0, 256, 64 }, tile = 48, h = 8 }
local CARPET = { room = "D4_tower_2F", mat = 119, px = { 0, 0, 256, 256 }, tile = 60 }
return {
  kind = "room",
  id = "plus:annex_slides",
  base = "M1_houseA_1F",
  title = "SLIDER HALL",
  -- 1 = in from the landing (south doorway); 2 = out of the tube lift (the north landing)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -150, 180 } },
  ground = {
    kind = "hall", x0 = -160, z0 = -220, x1 = 160, z1 = 220,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = MARBLE, plate = CARPET },
    walls = {
      -- the slider band (z -100..100): the dividers either side of the two sliders
      { -160, -100, -124, 100, 24 }, { -76, -100, -32, 100, 24 }, { 32, -100, 160, 100, 24 },
    },
    plates = {
      { -40, -220, 40, -120, 0.6 },     -- the tube landing's carpet
      { -40, 120, 40, 220, 0.6 },       -- the lobby's carpet
    },
    clear = { 0.08, 0.08, 0.1 },
    light = { amb = { 0.6, 0.6, 0.62 }, inf = { { 0.3, 0.85, 0.4, 0.6, 0.6, 0.58 } },
      pts = { { 0, 70, -170, 0.85, 0.9, 1.0 }, { -100, 60, 150, 0.9, 0.85, 0.7 }, { 100, 60, 150, 0.9, 0.85, 0.7 } } },
  },
  discSets = {
    -- the TUBE LIFT: up to the lab (dh1.tube = 1), back down from it (= 2)
    { id = "dh1_tube_slides", room = "D4_tower_1F_1", set = 3, x = 0, y = 0, z = -184, f = 0, mode = "ride",
      ride = { var = "dh1.tube", joint = 2, deck = 0, rest = { 4, 68 },
        depart = { value = 1, clip = 3, fly = { 0, 160, 0, 1.4 } },
        arrive = { value = 2, clip = 4, from = { 0, 160, 0, 1.4 } },
        step = { 0, -150 } } },
    -- the dome's turning shutters on the north wall and a Cipher terminal by the generator (loops)
    { id = "shutter_w", room = "D4_dome_9", set = 3, x = -100, y = 30, z = -214, f = 0, mode = "loop", clip = 2 },
    { id = "shutter_e", room = "D4_dome_9", set = 4, x = 100, y = 30, z = -214, f = 0, mode = "loop", clip = 2 },
    { id = "terminal", room = "D1_garage_1F", set = 3, x = -140, y = 0, z = 186, f = 90, mode = "loop", clip = 1 },
  },
  doors = {
    { id = "slides_out", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:annex_dock", entry = 2 } },
  },
  triggers = {
    { id = "tube", x = 0, y = 0, z = -170, w = 10, d = 6, script = "dh1.tube_up" },
  },
  obstacles = {
    -- the SLIDERS: the return slider always runs south; the west slider runs south until its generator is charged
    { id = "belt_w", kind = "belt", x = -100, y = 0, z = -100, f = 0, len = 200, w = 44, speed = 74 },
    { id = "belt_c", kind = "belt", x = 0, y = 0, z = -100, f = 0, len = 200, w = 60, speed = 80 },
    { id = "slider_gen", kind = "type", thing = "generator", x = -100, y = 0, z = 140, f = 0, flag = "dh1.belt_power",
      act = { belts = { "belt_w" } }, look = "dh1.gen_look", hint = "dh1.gen_hint", doneLook = "dh1.gen_done" },
    { id = "slides_sign", kind = "sign", x = 40, y = 0, z = 186, f = 0, look = "dh1.sign_slides", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "dh1_researcher", char = 29, x = -70, y = 0, z = -150, f = 90, trainer = "dh1.researcher", sight = 50, name = "dh1.researcher_name" },
  },
  props = {
    -- glass pillars on the dividers' ends, capsule pedestals and lab pods in the lobby, the landing's urns
    { id = "pil_1", piece = "realgam2.glass_pillar", x = -142, y = 24, z = 100, f = 0, solid = false },
    { id = "pil_2", piece = "realgam2.glass_pillar", x = -54, y = 24, z = 100, f = 0, solid = false },
    { id = "pil_3", piece = "realgam2.glass_pillar", x = 54, y = 24, z = 100, f = 0, solid = false },
    { id = "pil_4", piece = "realgam2.glass_pillar", x = 142, y = 24, z = 100, f = 0, solid = false },
    { id = "pil_5", piece = "realgam2.glass_pillar", x = -54, y = 24, z = -100, f = 0, solid = false },
    { id = "pil_6", piece = "realgam2.glass_pillar", x = 54, y = 24, z = -100, f = 0, solid = false },
    { id = "ped_e", piece = "realgam2.capsule_pedestal", x = 110, y = 0, z = 150, f = 0 },
    { id = "cap_e", piece = "realgam2.tower_capsule", x = 110, y = 17, z = 160, f = 0, solid = false },
    { id = "pod_1", piece = "realgam2.lab_pod", x = 120, y = 0, z = -170, f = 0 },
    { id = "pod_2", piece = "realgam2.lab_pod", x = -130, y = 0, z = -190, f = 0 },
    { id = "urn_1", piece = "realgam2.urn_lamp", x = -30, y = 0, z = -120, f = 0 },
    { id = "urn_2", piece = "realgam2.urn_lamp", x = 30, y = 0, z = -120, f = 0 },
    { id = "urn_3", piece = "realgam2.urn_lamp", x = -30, y = 0, z = 210, f = 0 },
    { id = "urn_4", piece = "realgam2.urn_lamp", x = 30, y = 0, z = 210, f = 0 },
    { id = "rail_n", piece = "realgam.curved_rail", x = 100, y = 0, z = -110, f = 0, scale = 0.5, solid = false },
  },
}
