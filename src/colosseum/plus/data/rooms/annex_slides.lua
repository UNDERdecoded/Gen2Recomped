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
local room = {
  kind = "room",
  id = "plus:annex_slides",
  base = "M1_houseA_1F",
  title = "SLIDER HALL",
  -- 1 = in from the landing (south doorway); 2 = out of the tube lift (the north landing)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -150, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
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
    { id = "slides_sign", kind = "sign", x = 40, y = 0, z = 186, f = 0, look = "dh1.sign_slides", piece = "labkit.sign_slides" }, -- cpmodel3: a steel SLIDES board, same spot
  },
  npcs = {
    { id = "dh1_researcher", char = 29, x = -70, y = 0, z = -150, f = 90, trainer = "dh1.researcher", sight = 50, name = "dh1.researcher_name" },
  },
  props = {
    -- glass pillars on the dividers' ends, capsule pedestals and lab pods in the lobby, the landing's urns
    -- cpmap1 (user: "the pillars darker parts are supposed to be under the floor"): the dark half is the tower's baked
    -- reflection. They stand on the hall's floor before the dividers' ends (z 100 -> 110), sunk 27.5 x 1.3: 36 u of white
    -- pillar show (they hung half over the dividers' edges at y 24, the dark halves in the open)
    { id = "pil_1", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = -142, y = -36, z = 110, f = 0, scale = 1.3 },
    { id = "pil_2", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = -54, y = -36, z = 110, f = 0, scale = 1.3 },
    { id = "pil_3", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = 54, y = -36, z = 110, f = 0, scale = 1.3 },
    { id = "pil_4", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = 142, y = -36, z = 110, f = 0, scale = 1.3 },
    { id = "pil_5", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = -54, y = -36, z = -110, f = 0, scale = 1.3 },
    { id = "pil_6", piece = "realgam2.glass_pillar", coll = { "box", w = 6, d = 6 }, x = 54, y = -36, z = -110, f = 0, scale = 1.3 },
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

-- polish5 (COLOSSEUM_PLUS.md 17.22): the SLIDER HALL dressed as Realgam Tower's halls BY REFERENCE (D4_tower_2F's marble and
-- frieze, D4_out_2's carved pier band, glass panels and landing target): marble piers with bases and capitals round the walls,
-- a string course and a deep cornice, a tall glass wall behind the tube lift framed as the hall's end, glass-panelled piers
-- at the slider band's ends, a target medallion in the lobby, the walls' tops carried out (no void), contact shade.
-- Visual only: the sliders, the generator puzzle and the collision are unchanged.
do
  local D4 = function(mat, px, tile) return { room = "D4_out_2", mat = mat, px = px, tile = tile } end
  local g = room.ground
  g.polish = {
    hall = {
      surfaces = { pier = D4(16, { 0, 0, 512, 256 }, 44), glass = D4(51, { 0, 128, 256, 128 }, 56), target = D4(44, { 0, 0, 128, 128 }, 40),
        frieze = D4(10, { 0, 0, 256, 128 }, 36) },
      pilasters = { every = 64, w = 12, d = 5, s = "trim", base = { h = 10, d = 2, s = "band" }, cap = { h = 8, d = 3, s = "frieze" } },
      skirting = { h = 6, d = 2, s = "band" },
      ledges = { { y = 62, h = 5, d = 3, s = "frieze" } },
      cornice = { h = 9, d = 7, s = "frieze" },
      backdrop = { x = 0, z = -219, y = 0, w = 70, h = 96, s = "pier", frame = "trim", tint = { 236, 236, 240 } },
      posts = {
        { x = -142, z = 102, y = 24, w = 8, h = 40, s = "glass", base = "trim", cap = "frieze" }, { x = 142, z = 102, y = 24, w = 8, h = 40, s = "glass", base = "trim", cap = "frieze" },
        { x = -150, z = -200, w = 10, h = 70, s = "pier", base = "trim", cap = "frieze" }, { x = 150, z = -200, w = 10, h = 70, s = "pier", base = "trim", cap = "frieze" },
      },
      floor = {
        medallions = { { 0, 168, 16, y = 0.6, s = "target", ring = { w = 2.5, h = 0.9, s = "trim" } } },
        nosing = { s = "trim", h = 1.6, d = 2 },
        ao = { w = 16, a = 0.45 },
      },
      rim = { w = 120, s = "trim", tint = { 200, 196, 192 } },
      apron = { depth = 140, s = "floor", tint = { 170, 166, 162 } },
    },
  }
  g.light = { amb = { 0.56, 0.56, 0.6 }, inf = { { 0.3, 0.85, 0.4, 0.66, 0.66, 0.64 } },
    pts = { { 0, 80, -200, 0.8, 0.9, 1.0 }, { -100, 60, 150, 1.0, 0.86, 0.66 }, { 100, 60, 150, 1.0, 0.86, 0.66 }, { -100, 50, -40, 0.7, 0.8, 1.0 } } }
  room.look = { glows = {
    { 0, 60, -214, 40, c = { 0.75, 0.88, 1.0 }, a = 0.22 },
    { -142, 66, 102, 5, c = { 0.6, 0.85, 1.0 }, a = 0.5, pulse = 4 }, { 142, 66, 102, 5, c = { 0.6, 0.85, 1.0 }, a = 0.5, pulse = 4 },
  } }
end
return room
