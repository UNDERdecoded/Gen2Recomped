-- COLOSSEUM+ round 13 room "plus:cinder_cave1": EMBER CAVE, the MOUTH - the first room of the volcano cave at the top of
-- CINDERSTEP (COLOSSEUM_PLUS.md 16.18; user 2026-12-16: "a VOLCANO CAVE at the TOP of the terraces, similar to AGATE's
-- Relic Cave but with MORE ROOMS, ending in an INNER VOLCANO"). Agate's cave (M3_cave_1F_1 / _2, studied from the disc)
-- is two rooms off the village's top tier, its mouth a dark arch in the hillside; this cave has four, going down into
-- the mountain: MOUTH -> SMELT HOLLOW (STRENGTH) -> BASALT STEPS (ROCK CLIMB) -> the INNER VOLCANO.
-- A NEW layout ASSEMBLED in the ORRE LOOK from Mt. Battle's magma-cavern sheet BY REFERENCE (hm/HmDress + the terrain of
-- town/TownTerrain: rock faces on the ledges, the sunk lava pool, the tunnel mouth north). The game's interior rule
-- (16.4a): the south side is the low cut wall with the doorway and the dark porch (the way back out to the town).
-- The way on: a ROCK SMASH rock in the narrows (HM01).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
return {
  kind = "room",
  id = "plus:cinder_cave1",
  base = "M1_houseA_1F",
  title = "EMBER CAVE",
  -- 1 = from CINDERSTEP (the porch); 2 = back up from the SMELT HOLLOW (before the north tunnel)
  entries = { { 0, 0, 205, 180 }, { 0, 0, -196, 0 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -170, z0 = -220, x1 = 170, z1 = 220,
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
      { -170, 30, -70, 52, 40 },                        -- a rock spur from the west
      { 70, -50, 170, -28, 40 },                        -- and one from the east
      { -170, -182, -16, -160, 50 }, { 16, -182, 170, -160, 50 },   -- the NARROWS (the rock in the gap)
    },
    floorTint = { 150, 152, 162 }, -- cpmap2: cooled basalt underfoot, the red stays in the walls and the lava
    blocks = { { -164, -140, -84, -64 }, { -158, 92, -92, 168 } }, -- the lava pool -- cpmap2: wider, and a second one in view of the way in
    levels = { { 100, 90, 170, 200, 16 } },             -- the east ledge
    ramps = { { 64, 120, 100, 150, 0, 16, axis = "x" } },
    clear = { 0.06, 0.03, 0.025 },
    light = { amb = { 0.42, 0.36, 0.33 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.38, 0.32 } },
      pts = { { -120, 10, -100, 1.0, 0.45, 0.15, k = { 1, 0.006, 0.0002 } }, { -122, 14, 130, 1.0, 0.45, 0.15, k = { 1, 0.006, 0.0002 } }, --[[ cpmap2 ]] { 0, 30, 190, 0.6, 0.5, 0.4, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },
        ash = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 } },
      sink = 6,
      cliffs = { surface = "rock" },
      mouths = { { x0 = -14, x1 = 14, y = 0, h = 26, z = -220, depth = 20 } },
      -- (polish4: the ground-cover patches moved to ground.polish - soft outlines)
      lumps = { { x = -150, z = 190, r = 14, h = 9 }, { x = 150, z = -120, r = 12, h = 8 }, { x = -40, z = -140, r = 9, h = 6 }, { x = 40, z = 60, r = 8, h = 5 } },
    },
    -- polish4: the cave's walls were plain boxes with a dark band past the open south side: rock skins with a ragged
    -- top and scree at their feet (polish/PolishTerrain), the ground cover as soft patches kept to their tiers / off
    -- the lava, the rock carried out past the wall tops and the floor past the porch fading into the dark (PolishHall)
    polish = {
      faces = { inset = 8, peaks = 32, tint = { 204, 176, 164 }, skip = { { -24, -230, 24, -200 } } }, scree = { n = 2.4, r = 7, h = 6 },
      fit = true,
      patches = { { x = 0, z = 120, r = 60, s = "ash", tint = { 150, 124, 112 } }, { x = -60, z = -40, r = 44, s = "ash", tint = { 140, 116, 106 } } },
      hall = { rim = { w = 120, s = "rock", face = "wall", tint = { 140, 104, 92 } }, apron = { depth = 480, hold = 0.55, s = "rock", tint = { 146, 108, 94 } } },
    },
  },
  fx = {
    lava = { { -164, -140, -84, -64, 0, flow = { 1, 0.3, 0.4 } }, { -158, 92, -92, 168, 0, flow = { 0.3, 1, 0.3 } } }, -- cpmap2
    vents = { { -100, 0, -60 }, { 120, 16, 180, dark = true } },
    embers = 6,
    haze = { 1, 0.4, 0.15, 0.035 },
  },
  look = { cam = { dist = 205, pitch = 0.64 } }, -- cpmap2
  doors = {
    { id = "cave_out", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:cinderstep", entry = 9 } },
    { id = "to_cave2", x = 0, y = 0, z = -214, r = 10, to = { room = "plus:cinder_cave2", entry = 1 } },
  },
  zones = { { id = "cave1_wild", x = 0, y = 0, z = 20, w = 165, d = 175, h = 40, table = "cinder_cave.cave1", rate = 0.1 } },
  obstacles = {
    { id = "cave1_rock", kind = "crack", x = 0, y = 0, z = -171, f = 0 },
  },
  npcs = {
    { id = "cave1_hiker", char = 12, x = -40, y = 0, z = -100, f = 90, trainer = "cinder_cave.hiker_ore", sight = 60, name = "cinder_cave.hiker_ore_name" },
  },
  props = {
    { id = "cave1_box1", model = "t_box_00", x = 150, y = 16, z = 180, f = 200, solid = true },
    { id = "cave1_vent", piece = "original3.lava_vent", x = -100, y = 0, z = -60, f = 0 },
    { id = "cave1_basalt", piece = "original3.basalt_rock", x = -150, y = 0, z = 100, f = 40 },
    { id = "cave1_shards", piece = "desert.rock_shards", x = 120, y = 0, z = 40, f = 0 },
    { id = "cave1_lamp", piece = "lights.barrel_lantern", x = 30, y = 0, z = 196, f = 0 },
  },
  finds = {
    { id = "cave1_f1", x = 150, z = 180, item = 21, n = 2 },                -- HYPER POTION x2 (the box on the ledge)
    { id = "cinder1_f2", x = -44, z = -198, item = 15, n = 3, hidden = true }, -- BURN HEAL x3 (polishC2: in the tunnel mouth's west nook - the reshaped rock closed the old far corner) -- hidfx1: own id (was shared with another room: one + flag took both)
  },
}
