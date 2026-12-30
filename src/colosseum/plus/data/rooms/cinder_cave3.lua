-- COLOSSEUM+ round 13 room "plus:cinder_cave3": EMBER CAVE, the BASALT STEPS (16.18) - a high basalt shelf across the
-- north of the cave, a lavafall pouring off it into a pool below; ROCK CLIMB (HM05, PELL's quest in CINDERSTEP) is the
-- way up the stepped face to the tunnel into the INNER VOLCANO. ASSEMBLED in the ORRE LOOK (Mt. Battle's sheet).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
return {
  kind = "room",
  id = "plus:cinder_cave3",
  base = "M1_houseA_1F",
  title = "EMBER CAVE - BASALT STEPS",
  -- 1 = from the SMELT HOLLOW (the porch); 2 = back out of the INNER VOLCANO (on the shelf, before the tunnel)
  entries = { { 0, 0, 245, 180 }, { 0, 30, -236, 0 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -180, z0 = -260, x1 = 180, z1 = 260,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = ROCK,
      wall = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 },
      trim = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 },
    },
    walls = { { -180, 160, -100, 260, 40 }, { 100, 170, 180, 260, 40 } },
    levels = { { -180, -260, 180, -120, 30 } },          -- the BASALT SHELF
    blocks = { { 110, -200, 160, -120 }, { 96, -120, 168, 16 } },  -- the shelf's lava run and the pool below its fall -- cpmap2: the pool runs on south, in view
    floorTint = { 150, 152, 162 }, -- cpmap2: cooled basalt underfoot
    clear = { 0.06, 0.03, 0.025 },
    light = { amb = { 0.42, 0.36, 0.33 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.38, 0.32 } },
      pts = { { 135, 20, -100, 1.0, 0.45, 0.15, k = { 1, 0.005, 0.00015 } }, { -100, 40, -180, 0.7, 0.4, 0.2, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },
        ash = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 } },
      sink = 6,
      cliffs = { surface = "rock", skip = { { -22, -126, 22, -114 } } },   -- (not over the ROCK CLIMB face)
      mouths = { { x0 = -14, x1 = 14, y = 30, h = 26, z = -260, depth = 20 } },
      -- (polish4: the ground-cover patches moved to ground.polish - soft outlines)
      lumps = { { x = -150, z = -40, r = 14, h = 10 }, { x = 60, z = 60, r = 9, h = 6 }, { x = -150, z = 120, r = 10, h = 7 }, { x = 160, z = -230, y = 30, r = 12, h = 9 } },
    },
    -- polish4: the cave's walls were plain boxes with a dark band past the open south side: rock skins with a ragged
    -- top and scree at their feet (polish/PolishTerrain), the ground cover as soft patches kept to their tiers / off
    -- the lava, the rock carried out past the wall tops and the floor past the porch fading into the dark (PolishHall)
    polish = {
      faces = { inset = 8, peaks = 34, tint = { 204, 176, 164 }, skip = { { -24, -270, 24, -240 } } }, scree = { n = 2.4, r = 7, h = 6 },
      fit = true,
      patches = { { x = -40, z = 120, r = 60, s = "ash", tint = { 150, 124, 112 } }, { x = -60, z = -190, y = 30, r = 50, s = "ash", tint = { 140, 116, 106 } } },
      hall = { rim = { w = 120, s = "rock", face = "wall", tint = { 140, 104, 92 } }, apron = { depth = 480, hold = 0.55, s = "rock", tint = { 146, 108, 94 } } },
    },
  },
  fx = {
    lava = { { 110, -200, 160, -120, 30, flow = { 0, 1, 0.8 } }, { 96, -120, 168, 16, 0, flow = { 0, 1, 0.3 } } }, -- cpmap2
    falls = { { 112, 158, -120, 30, 0, face = 1, reach = 13 } }, -- polish4: the arc visible (default reach 7)
    vents = { { -120, 30, -150, dark = true }, { 40, 0, 30 } },
    embers = 10,
    haze = { 1, 0.4, 0.15, 0.04 },
  },
  look = { cam = { dist = 215, pitch = 0.62 } }, -- cpmap2: the lavafall and the basalt steps in view
  doors = {
    { id = "cave_out", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:cinder_cave2", entry = 2 } },
    { id = "to_core", x = 0, y = 30, z = -254, r = 10, to = { room = "plus:cinder_core", entry = 1 } },
  },
  zones = { { id = "cave3_wild", x = 0, y = 0, z = 60, w = 175, d = 170, h = 40, table = "cinder_cave.cave3", rate = 0.1 } },
  obstacles = {
    { id = "steps_climb", kind = "climb", x = 0, y = 0, z = -120, f = 0, w = 30, h = 30, d = 22 },   -- ROCK CLIMB (HM05)
  },
  npcs = {
    { id = "cave3_ruin", char = 49, x = -100, y = 0, z = 40, f = 90, trainer = "cinder_cave.maniac_vell", sight = 70, name = "cinder_cave.maniac_vell_name" },
  },
  props = {
    { id = "cave3_box1", model = "t_box_00", x = -106, y = 0, z = -90, f = 10, solid = true }, -- polishC2: at the reshaped rock's foot (was -150: sealed in a pocket)
    { id = "cave3_basalt", piece = "original3.basalt_rock", x = 150, y = 0, z = 40, f = 200 },
    { id = "cave3_vent", piece = "original3.lava_vent", x = 40, y = 0, z = 30, f = 0 },
    { id = "cave3_ledge_rock", piece = "desert.rock_cluster", x = -140, y = 30, z = -230, f = 0 },
  },
  finds = {
    { id = "cave3_f1", x = -106, z = -90, item = 24, n = 2 },                          -- REVIVE x2
    { id = "cave3_f2", x = 60, z = -220, item = 71, n = 1, hidden = true },            -- PP MAX (up on the shelf)
  },
}
