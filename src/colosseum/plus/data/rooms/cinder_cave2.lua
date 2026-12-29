-- COLOSSEUM+ round 13 room "plus:cinder_cave2": EMBER CAVE, the SMELT HOLLOW (16.18) - a lava channel crossed by a metal
-- walkway (the old smelters' bridge), and a STRENGTH boulder to push onto the plate that opens the gate north.
-- ASSEMBLED in the ORRE LOOK (Mt. Battle's magma-cavern sheet by reference); south porch = the way back up.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
return {
  kind = "room",
  id = "plus:cinder_cave2",
  base = "M1_houseA_1F",
  title = "EMBER CAVE - SMELT HOLLOW",
  -- 1 = from the MOUTH (the porch); 2 = back up from the BASALT STEPS (before the north tunnel)
  entries = { { 0, 0, 245, 180 }, { 0, 0, -236, 0 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -180, z0 = -260, x1 = 180, z1 = 260,
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = ROCK,
      wall = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 },
      trim = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 },
      plate = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 },
    },
    walls = {
      { -180, -216, -16, -196, 50 }, { 16, -216, 180, -196, 50 },   -- the gate's wall (the gate in the gap)
      { -180, 150, -110, 260, 40 }, { 110, 170, 180, 260, 40 },     -- the porch's shoulders
    },
    blocks = { { -180, 60, 100, 90 }, { 140, 60, 180, 90 } },       -- the LAVA CHANNEL (the walkway x 100..140)
    plates = { { 98, 56, 142, 94, 1.4 } },                          -- the smelters' METAL WALKWAY
    floorTint = { 150, 152, 162 }, -- cpmap2: cooled basalt underfoot
    clear = { 0.06, 0.03, 0.025 },
    light = { amb = { 0.42, 0.36, 0.33 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.38, 0.32 } },
      pts = { { -60, 10, 75, 1.0, 0.45, 0.15, k = { 1, 0.005, 0.00015 } }, { 160, 10, 75, 1.0, 0.45, 0.15, k = { 1, 0.005, 0.00015 } } } },
    terrain = {
      surfaces = { rock = ROCK, bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },
        steel = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 },
        rail = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 10 },
        ash = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 } },
      sink = 7,
      mouths = { { x0 = -14, x1 = 14, y = 0, h = 26, z = -260, depth = 20 } },
      bridges = { { 98, 56, 142, 94, 1.4, axis = "z" } },
      -- (polish4: the ground-cover patches moved to ground.polish - soft outlines)
      lumps = { { x = -160, z = -150, r = 14, h = 10 }, { x = 160, z = -40, r = 12, h = 8 }, { x = -150, z = 130, r = 10, h = 6 } },
    },
    -- polish4: the cave's walls were plain boxes with a dark band past the open south side: rock skins with a ragged
    -- top and scree at their feet (polish/PolishTerrain), the ground cover as soft patches kept to their tiers / off
    -- the lava, the rock carried out past the wall tops and the floor past the porch fading into the dark (PolishHall)
    polish = {
      faces = { inset = 8, peaks = 32, tint = { 204, 176, 164 }, skip = { { -24, -270, 24, -240 } } }, scree = { n = 2.4, r = 7, h = 6 },
      fit = true,
      patches = { { x = -80, z = 170, r = 50, s = "ash", tint = { 150, 124, 112 } }, { x = 60, z = -80, r = 56, s = "ash", tint = { 140, 116, 106 } } },
      hall = { rim = { w = 120, s = "rock", face = "wall", tint = { 140, 104, 92 } }, apron = { depth = 480, hold = 0.55, s = "rock", tint = { 146, 108, 94 } } },
    },
  },
  fx = {
    lava = { { -180, 60, 180, 90, 0, flow = { 1, 0, 0.8 } } },
    vents = { { -140, 0, 40 }, { 150, 0, 110, dark = true } },
    embers = 10,
    haze = { 1, 0.4, 0.15, 0.04 },
  },
  look = { cam = { dist = 215, pitch = 0.62 } }, -- cpmap2: the channel and its walkway in view from the way in
  doors = {
    { id = "cave_out", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:cinder_cave1", entry = 2 } },
    { id = "to_cave3", x = 0, y = 0, z = -254, r = 10, to = { room = "plus:cinder_cave3", entry = 1 } },
  },
  zones = { { id = "cave2_wild", x = 0, y = 0, z = 0, w = 175, d = 190, h = 40, table = "cinder_cave.cave2", rate = 0.1 } },
  obstacles = {
    -- STRENGTH (HM02): the boulder north onto the plate; the plate opens the gate (as ROAD's bank cave)
    { id = "hollow_boulder", kind = "boulder", x = -60, y = 0, z = 0 },
    { id = "hollow_switch", kind = "switch", x = -60, y = 0, z = -100, opens = "hollow_gate", flag = "cinder_cave.hollow_open" },
    { id = "hollow_gate", kind = "gate", x = 0, y = 0, z = -206, w = 32, d = 10 },
  },
  npcs = {
    { id = "cave2_kindler", char = 43, x = 120, y = 0, z = 140, f = 270, trainer = "cinder_cave.kindler_ash", sight = 60, name = "cinder_cave.kindler_ash_name" },
  },
  props = {
    { id = "cave2_box1", model = "t_box_00", x = -104, y = 0, z = -170, f = 30, solid = true }, -- polishC2: at the reshaped rock's foot (was -150: sealed in a pocket)
    { id = "cave2_furnace", piece = "pyrite.furnace_shed", x = 150, y = 0, z = -120, f = 0 },
    { id = "cave2_barrels", piece = "pyrite.barrel_group", x = -114, y = 0, z = 198, f = 0 }, -- polishC: against the rock face (was 32 u inside the rock)
    { id = "cave2_pipe", piece = "pyrite.pipe_l", x = 60, y = 0, z = 40, f = 90 },
    { id = "cave2_lamp", piece = "lights.barrel_lantern", x = 90, y = 0, z = 110, f = 0 },
  },
  finds = {
    { id = "cave2_f1", x = -104, z = -170, item = 2, n = 3 },                 -- ULTRA BALL x3
    { id = "cinder2_f2", x = 150, z = -40, item = 64, n = 1, hidden = true },    -- PROTEIN (by the furnace) -- hidfx1: own id (was shared with another room: one + flag took both)
  },
}
