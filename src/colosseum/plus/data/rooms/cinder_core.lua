-- COLOSSEUM+ round 13 room "plus:cinder_core": the INNER VOLCANO - the last room of EMBER CAVE (16.18; user 2026-12-16:
-- "a large chamber with lava lakes and falls, crust, glow, heat haze and rising embers"). A cavern under the crater: a
-- LAVA LAKE across the north fed by three LAVAFALLS off the high rim, lakes along both sides, a stone causeway north
-- from the porch with a raised plateau in the middle, and a narrow spit running out into the lake past a lava runnel
-- (a metal span over it) to the DEEP POINT. ASSEMBLED in the ORRE LOOK (Mt. Battle's magma-cavern sheet by reference);
-- the lava, the falls, the glow, the haze and the embers are town/TownFx's, the sunk lakes and the rock faces
-- town/TownTerrain's. Reached by ROCK CLIMB (HM05) in the BASALT STEPS, so after the credits: wild levels 50-55.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
return {
  kind = "room",
  id = "plus:cinder_core",
  base = "M1_houseA_1F",
  title = "INNER VOLCANO",
  entries = { { 0, 0, 285, 180 } },
  ground = {
    kind = "cave", x0 = -260, z0 = -320, x1 = 260, z1 = 300,
    wallH = 170,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = ROCK,
      wall = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 },
      trim = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 },
      plate = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 },
    },
    -- cpmap2: the causeway is a CAUSEWAY: the side lakes come in to 100 u (they lay 150 u off, out of the picture: a bare red
    -- floor from wall to wall), the porch's shoulders with them; dark cooled basalt underfoot so the lava carries the light
    floorTint = { 142, 146, 158 },
    walls = { { -260, 200, -116, 300, 60 }, { 116, 200, 260, 300, 60 } }, -- cpmap2 (was 170)
    levels = {
      { -260, -320, 260, -296, 110 },                 -- the high RIM the falls pour from
      { -60, -110, 60, -30, 12 },                     -- the PLATEAU
    },
    ramps = { { -20, -30, 20, 10, 12, 0 } },          -- up onto the plateau from the causeway
    blocks = {
      { -260, -296, -40, -160 }, { 40, -296, 260, -160 },   -- the north LAKE (the spit x -40..40 between)
      { -40, -296, 40, -262 },                              -- the spit's end: the middle fall's pool
      { -40, -214, -12, -196 }, { 12, -214, 40, -196 },     -- the runnel across the spit (the span x -12..12)
      { -260, -160, -100, 200 }, { 100, -160, 260, 200 },   -- the side lakes -- cpmap2 (was 150)
    },
    plates = { { -14, -218, 14, -192, 1.4 } },        -- the metal span over the runnel
    clear = { 0.11, 0.035, 0.02 },
    light = { amb = { 0.46, 0.34, 0.30 }, inf = { { 0.2, 0.9, 0.3, 0.6, 0.4, 0.3 } },
      pts = { { 0, 20, -230, 1.0, 0.45, 0.15, k = { 1, 0.003, 0.00006 } }, { -200, 20, 0, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } },
        { 200, 20, 0, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { 0, 40, -60, 0.8, 0.45, 0.2, k = { 1, 0.004, 0.0001 } } },
      fog = { 220, 900, 0.16, 0.05, 0.025 } },
    terrain = {
      surfaces = { rock = ROCK, bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },
        steel = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 },
        rail = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 10 },
        ash = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 } },
      sink = 9,
      cliffs = { surface = "rock" },
      bridges = { { -14, -218, 14, -192, 1.4, axis = "z" } },
      -- (polish4: the ground-cover patches moved to ground.polish - soft outlines)
      lumps = {
        { x = -92, z = 172, r = 14, h = 12 }, { x = 93, z = 148, r = 12, h = 10 }, { x = -92, z = -130, r = 11, h = 9 }, -- cpmap2: at the lakes' new edges
        { x = 92, z = -122, r = 12, h = 10 }, { x = -34, z = -252, r = 7, h = 6 }, { x = 34, z = -256, r = 6, h = 5 },
        { x = -94, z = 66, r = 9, h = 7 }, { x = 94, z = 44, r = 9, h = 6 },
        -- polish4: crags standing out of the lakes along their edges (the lakes' straight lines broken; drawn only, in the lava)
        { x = -110, y = -9, z = 118, r = 9, h = 19 }, { x = -122, y = -9, z = 30, r = 12, h = 25 }, { x = -109, y = -9, z = -44, r = 8, h = 17 }, { x = -128, y = -9, z = -110, r = 13, h = 29 }, -- cpmap2
        { x = 112, y = -9, z = 186, r = 10, h = 21 }, { x = 122, y = -9, z = 94, r = 12, h = 27 }, { x = 110, y = -9, z = -6, r = 8, h = 18 }, { x = 126, y = -9, z = -86, r = 12, h = 25 }, -- cpmap2
        { x = -176, y = -9, z = 74, r = 13, h = 33 }, { x = 184, y = -9, z = -52, r = 15, h = 36 }, -- cpmap2: out in the lakes
        { x = -120, y = -9, z = -172, r = 10, h = 21 }, { x = -220, y = -9, z = -175, r = 14, h = 31 }, { x = 110, y = -9, z = -170, r = 9, h = 19 }, { x = 210, y = -9, z = -178, r = 14, h = 33 },
        { x = -236, y = -9, z = 120, r = 16, h = 39 }, { x = 240, y = -9, z = 20, r = 16, h = 43 },
      },
    },
    -- polish4: the cave's walls were plain boxes with a dark band past the open south side: rock skins with a ragged
    -- top and scree at their feet (polish/PolishTerrain), the ground cover as soft patches kept to their tiers / off
    -- the lava, the rock carried out past the wall tops and the floor past the porch fading into the dark (PolishHall)
    polish = {
      faces = { inset = 10, peaks = 44, tint = { 204, 172, 160 } }, scree = { n = 3.2, r = 11, h = 10 },
      fit = true,
      patches = { { x = 0, z = 150, r = 70, s = "ash", tint = { 120, 104, 98 } }, { x = 0, z = -236, r = 22, s = "ash", tint = { 110, 96, 90 } }, { x = -62, z = 90, r = 36, s = "ash", tint = { 112, 96, 92 } }, { x = 66, z = 110, r = 32, s = "ash", tint = { 108, 92, 90 } }, --[[ cpmap2 ]] { x = 0, y = 12, z = -70, r = 40, s = "ash", tint = { 128, 108, 100 } } },
      hall = { rim = { w = 150, s = "rock", face = "wall", tint = { 150, 108, 92 } }, apron = { depth = 520, hold = 0.55, s = "rock", tint = { 150, 108, 94 } } },
    },
  },
  fx = {
    lava = {
      { -260, -296, -40, -160, 0, flow = { 0.3, 1, 0.35 } }, { 40, -296, 260, -160, 0, flow = { -0.3, 1, 0.35 } },
      { -40, -214, 40, -196, 0, flow = { 1, 0, 0.9 } }, { -40, -296, 40, -262, 0, flow = { 0, 1, 0.4 } },
      { -260, -160, -100, 200, 0, flow = { 0, 1, 0.25 } }, { 100, -160, 260, 200, 0, flow = { 0, 1, 0.25 } }, -- cpmap2
      { -200, -320, -140, -296, 110, flow = { 0, 1, 1 } }, { -20, -320, 20, -296, 110, flow = { 0, 1, 1 } }, { 140, -320, 200, -296, 110, flow = { 0, 1, 1 } },
    },
    falls = { { -200, -140, -296, 110, 0, face = 1, reach = 40 }, { -20, 20, -296, 110, 0, face = 1, reach = 26 }, { 140, 200, -296, 110, 0, face = 1, reach = 40 } }, -- polish4: a wider arc (reach 18 / 14 read as flat sheets from the default camera; the feet stay in the lake / the middle pool)
    vents = { { -70, 0, 120 }, { 80, 0, -40, dark = true }, --[[ cpmap2 ]] { -70, 12, -90, dark = true }, { 60, 0, 230 } },
    embers = 40,
    haze = { 1, 0.36, 0.12, 0.07 },
  },
  look = { cam = { dist = 235, pitch = 0.6 } }, -- cpmap2: the causeway between its lakes, the falls ahead (it showed 60 u of floor)
  doors = {
    { id = "cave_out", x = 0, y = 0, z = 322, r = 10, to = { room = "plus:cinder_cave3", entry = 2 } },
  },
  zones = { { id = "core_wild", x = 0, y = 0, z = 40, w = 145, d = 150, h = 40, table = "cinder_cave.core", rate = 0.08 } },
  npcs = {
    { id = "core_keeper", char = 18, x = 30, y = 12, z = -60, f = 270, trainer = "cinder_cave.ace_corra", sight = 70, name = "cinder_cave.ace_corra_name" },
  },
  props = {
    { id = "core_box1", model = "t_box_00", x = -40, y = 12, z = -90, f = 0, solid = true },
    { id = "core_box2", model = "t_box_00", x = 0, y = 0, z = -248, f = 180, solid = true },
    { id = "core_basalt_a", piece = "original3.basalt_rock", x = -94, y = 0, z = 226, f = 20 }, -- cpmap2
    { id = "core_basalt_b", piece = "original3.basalt_rock", x = 94, y = 0, z = 222, f = 200 }, -- cpmap2
    { id = "core_vent_a", piece = "original3.lava_vent", x = -70,y = 0, z = 120, f = 0 },
    { id = "core_vent_b", piece = "original3.lava_vent", x = 60, y = 0, z = 230, f = 0 },
  },
  finds = {
    { id = "core_f1", x = -40, z = -90, item = 25, n = 1 },                   -- MAX REVIVE (on the plateau)
    { id = "core_f2", x = 0, z = -248, item = 37, n = 1 },                    -- MAX ELIXIR (the deep point, before the middle fall)
    { id = "core_f3", x = 28, z = -230, item = 68, n = 1, hidden = true },    -- RARE CANDY
  },
}
