-- COLOSSEUM+ round 7 room "plus:gym1_hall": GYM 1 of the ORRE GYM CIRCUIT, the Pyrite Ore Hall (ROCK; leader
-- BRANT HOLLOWAY; COLOSSEUM_PLUS.md 16.2). A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK from the game's assets
-- BY REFERENCE (hm/HmDress), disc characters and battle models for the people; original: the layout.
-- Round 14 (16.19; user: "a lot of the GYMS use the SAME MECHANIC of a SWITCH ... they all look like SQUARE ROOMS"):
-- the hall is now a QUARRY PIT and its core is MINE CARTS ON RAILS and COLLAPSING FLOORS (puzzle/GymMech14) - no
-- floor switch is left. Pyrite's own rock and dirt (the town's outdoor sheet M2_out, BY REFERENCE) dress three tiers
-- cut by rocky cliff faces (town/TownTerrain), outcrops break the old box outline, rails on timber trestles climb the
-- faces, and the leader stands on a raised stage under the STRATA emblem.
--   1) LOADING FLOOR (0): MARA by the door; ORE CART 1 rides the rails up the first face to the CUTTING TIER (24);
--   2) the CUTTING TIER is split by a field of CRACKED SLABS: each slab gives way once Wes steps off it - find a way
--      across without stepping back (a hole drops him to the loading floor and the slabs settle again);
--   3) ORE CART 2's rails are buried under a CAVE-IN - a ROCK-type POKeMON props the fallen beam up (the TYPE PUZZLE
--      kit; the ORRE RANGERS lend a GEODUDE to anyone without one) - and the cart climbs to the SORTING TIER (48);
--   4) the leader's STAGE (64) is up a stair behind a barrier that drops when the three quarry hands are beaten;
--   MARA's machine case lies past a second cracked-slab field in the west alcove; the ROCK SMASH rock (HM01, Mara's
--   quest) closes the quarry passage in the east alcove.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }   -- Pyrite's red cliff rock
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }   -- Pyrite's packed dirt
local CONC = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }     -- worn concrete
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }   -- the rusty rail strip
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }       -- polish3: the Under's plank timber (mine props)
local PLATE_IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }    -- polish3: riveted iron (the stage backdrop)
local HEXGOLD = { room = "M2_out", mat = 7, px = { 242, 578, 58, 58 }, tile = 20 }        -- polish3: Pyrite's brass medallion plate
return {
  kind = "room",
  id = "plus:gym1_hall",
  base = "M1_houseA_1F",
  title = "PYRITE ORE HALL",
  entries = { { 0, 0, 256, 180 }, { 130, 48, -236, 0 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -270, x1 = 150, z1 = 270,
    wallH = 120, -- plus14: quarry walls past anything the camera sees (no void above)
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = DIRT,
      wall = ROCK,
      band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 },
      trim = ROCK,
      plate = CONC,
    },
    walls = {
      -- plus14: rock OUTCROPS breaking the old box outline (the lobby's corners, the tiers' ends)
      { -150, 232, -118, 270, 46 }, { 122, 238, 150, 270, 40 }, { -150, 96, -136, 150, 60 }, { 136, 150, 150, 206, 60 },
      -- the east alcove (quarry passage): the ROCK SMASH rock is its only way in
      { 104, -270, 110, -204, 90 }, { 110, -210, 119, -204, 90 }, { 141, -210, 150, -204, 90 },
      -- the west alcove (Mara's case) beside the stage
      { -60, -210, -54, -198, 90 },
    },
    levels = {
      { -150, -84, 150, 60, 24 },     -- the CUTTING TIER
      { -150, -270, 150, -84, 48 },   -- the SORTING TIER
      { -56, -270, 56, -206, 64 },    -- the leader's STAGE
    },
    ramps = {
      { -18, -206, 18, -176, 64, 48 }, -- the stage stair (high end north)
    },
    plates = {
      { -150, 150, -70, 200, 0.6 },   -- the loading dock's concrete apron under cart 1
      { -48, -268, 48, -246, 64.6 },  -- the stage's backdrop step
    },
    clear = { 0.09, 0.06, 0.04 },
    light = { amb = { 0.48, 0.41, 0.36 }, inf = { { 0.25, 0.85, 0.45, 0.78, 0.66, 0.52 } }, -- polish4: stronger contrast (amb 0.56 -> 0.48, a warmer key, two more lamps)
      pts = { { -110, 20, 170, 0.9, 0.55, 0.25 }, { 0, 80, -236, 1.0, 0.62, 0.3 }, { 120, 40, -40, 0.8, 0.5, 0.25 }, { -100, 40, -20, 0.8, 0.5, 0.24 }, { 40, 30, 220, 0.7, 0.48, 0.24 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock", skip = { { -124, 52, -96, 70 }, { 108, -94, 136, -76 }, { -20, -212, 20, -170 } } },
      lumps = {
        { x = -142, z = 210, r = 14, h = 26, n = 8 }, { x = 142, z = 110, r = 12, h = 22, n = 7 }, { x = -140, z = 66, r = 12, h = 20, n = 7 },
        { x = 142, y = 24, z = -10, r = 12, h = 30, n = 8 }, { x = -142, y = 24, z = -70, r = 12, h = 26, n = 7 },
        { x = -70, y = 64, z = -262, r = 14, h = 50, n = 8 }, { x = 70, y = 64, z = -262, r = 14, h = 50, n = 8 },
        { x = 140, y = 48, z = -100, r = 10, h = 24, n = 7 }, { x = 10, y = 48, z = -100, r = 9, h = 14, n = 6 },
      },
      railings = { { -56, -206, -18, -206, 64 }, { 18, -206, 56, -206, 64 } },
    },
    -- polish3: the quarry pit to the disc's look (polish/PolishTerrain + polish/PolishHall; collision unchanged): broken rock
    -- skins over the straight walls with scree at their feet, mine timbering (props along the faces, a cap beam), worn
    -- gravel / concrete on the loading floor, the stage's riveted backdrop in a timber frame, the pit's lip carried out
    -- past the wall tops and the loading floor running on past the doorway into the dark
    polish = {
      doorways = { { x = 130, z = -270, y = 48, f = 0, kind = "mine", w = 22, h = 28, depth = 9, s = "rock", s2 = "wood" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = { inset = 5, peaks = 28, tint = { 220, 200, 184 }, skip = { { 112, -270, 150, -246 }, { -60, -270, 60, -250 } } },
      scree = { n = 1.4, r = 7, h = 5 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = {
        { x = -40, z = 200, r = 34, s = "conc", tint = { 214, 204, 190 } }, { x = 70, z = 100, r = 30, s = "gravel", tint = { 230, 214, 196 } },
        { x = 30, z = 230, r = 22, s = "conc", tint = { 200, 190, 176 } }, { x = -60, z = 120, r = 26, s = "gravel", tint = { 170, 150, 130 } },
        { x = -110, y = 24, z = 30, r = 22, s = "gravel", tint = { 160, 140, 120 } }, { x = 100, y = 24, z = -20, r = 24, s = "conc", tint = { 206, 196, 182 } },
        { x = 60, y = 48, z = -140, r = 28, s = "gravel", tint = { 170, 150, 130 } }, { x = -20, y = 48, z = -150, r = 22, s = "conc", tint = { 206, 196, 182 } },
      },
      hall = {
        surfaces = { wood = TIMBER, iron = PLATE_IRON, gold = HEXGOLD },
        pilasters = { every = 64, w = 7, d = 11, s = "wood", to = 96, cap = { h = 5, d = 3, s = "wood" }, skip = { { 112, -270, 150, -246 }, { -60, -270, 60, -250 } } },
        ledges = { { y = 91, h = 5, d = 13, s = "wood" } },
        backdrop = { x = 0, z = -270, y = 64, w = 92, h = 44, s = "iron", frame = "wood", tint = { 214, 200, 190 } },
        posts = { { x = -52, z = -258, y = 64, w = 6, h = 38, s = "wood" }, { x = 52, z = -258, y = 64, w = 6, h = 38, s = "wood" } },
        beams = { { -58, -258, 58, -258, 104, 6, 5, s = "wood" } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- drain grates and timber-framed concrete slabs on the loading floor, the stage's iron deck plate with the STRATA
        -- medallion under BRANT in an iron ring, an iron nosing on the stage's edges, contact shade at the faces' feet
        floor = {
          grates = { { -44, 140, -14, 154, s = "iron", axis = "x", tint = { 170, 160, 150 } }, { 40, 244, 72, 256, s = "iron", tint = { 170, 160, 150 } }, { 60, 64, 92, 78, y = 0, s = "iron", tint = { 160, 150, 140 } } },
          inlays = { { -14, 196, 14, 244, s = "conc", tint = { 200, 190, 176 }, frame = { w = 2.2, h = 0.7, s = "wood" } }, { -60, 96, -20, 136, s = "conc", tint = { 186, 176, 162 }, frame = { w = 2.2, h = 0.7, s = "wood" } },
            { -40, -246, 40, -212, y = 64, s = "iron", tint = { 190, 176, 164 }, frame = { w = 2.5, h = 0.8, s = "wood" } } },
          medallions = { { 0, -229, 11, y = 64, s = "gold", ring = { w = 2.5, h = 0.9, s = "iron", tint = { 200, 190, 180 } } } },
          nosing = { s = "iron", h = 2, d = 2.5, tint = { 190, 176, 164 }, skip = { { -150, 50, 150, 70 }, { -150, -94, 150, -74 } } },
          ao = { w = 20, a = 0.5 },
        },
        rim = { w = 130, s = "rock", face = "rock", tint = { 190, 160, 140 } },
        apron = { depth = 170, s = "floor", tint = { 180, 160, 140 } },
      },
    },
  },
  -- polish3: animated light - the braziers and the wall lamps glow and flicker; dust puffs over the loading dock
  look = {
    glows = {
      { -40, 80, -214, 16, c = { 1.0, 0.55, 0.2 }, pulse = 9, a = 0.55 }, { 40, 80, -214, 16, c = { 1.0, 0.55, 0.2 }, pulse = 9, a = 0.55 },
      { -145, 52, 30, 12, c = { 1.0, 0.75, 0.4 }, a = 0.35 }, { 145, 52, 0, 12, c = { 1.0, 0.75, 0.4 }, a = 0.35 },
      { -145, 78, -150, 12, c = { 1.0, 0.75, 0.4 }, a = 0.35 }, { 145, 78, -150, 12, c = { 1.0, 0.75, 0.4 }, a = 0.35 },
    },
  },
  fx = { vents = { { -120, 2, 214 }, { 126, 26, 36 } } },
  obstacles = {
    -- 1) ORE CART 1: the loading floor -> up the first face -> the cutting tier (A rides it; A at the top rides back)
    { id = "cart1", kind = "rider", ride = "cart", x = -110, y = 0, z = 168,
      path = { { -110, 0, 168 }, { -110, 0, 100 }, { -110, 24, 44 }, { -110, 24, 30 } },
      exits = { { -88, 168, 0 }, { -88, 30, 24 } }, look = "gym1.cart1_look" },
    -- 2) the CRACKED SLABS across the cutting tier (5 x 6 slabs; a few already gone)
    { id = "slabs1", kind = "crumble", tile = "rock", x = -6, y = 24, z = -12, x0 = -66, z0 = -84, x1 = 54, z1 = 60, cell = 24,
      broken = { { 3, 1 }, { 1, 2 }, { 5, 2 }, { 2, 3 }, { 4, 3 }, { 3, 4 }, { 1, 5 }, { 5, 5 }, { 2, 6 }, { 4, 6 } },
      fallTo = { -88, 0, 150, 180 }, fallLine = "CRASH! The slab gave way - down to the loading floor!" },
    -- 3) the CAVE-IN over cart 2's rails (TYPE PUZZLE: ROCK) and ORE CART 2 up to the sorting tier
    { id = "cavein", kind = "type", thing = "rubble", x = 122, y = 24, z = -66, f = 0, w = 44, d = 14, h = 30, flag = "gym1.cavein" },
    { id = "cart2", kind = "rider", ride = "cart", x = 122, y = 24, z = 30,
      path = { { 122, 24, 30 }, { 122, 24, -50 }, { 122, 48, -104 }, { 122, 48, -118 } },
      exits = { { 100, 30, 24 }, { 100, -118, 48 } }, power = { flag = "gym1.cavein" }, look = "gym1.cart2_look", dead = "gym1.cart2_dead" },
    -- 4) the stage: the barrier drops when the three quarry hands are beaten
    { id = "gate3", kind = "gate", x = 0, y = 48, z = -172, w = 44, d = 8, look = "gym1.gate_look",
      when = { all = { { flag = "gym1.beat_hand1" }, { flag = "gym1.beat_hand2" }, { flag = "gym1.beat_hand3" } } } },
    -- Mara's case: past a second slab field in the west alcove
    { id = "slabs2", kind = "crumble", tile = "rock", x = -102, y = 48, z = -156, x0 = -150, z0 = -204, x1 = -54, z1 = -108, cell = 24,
      broken = { { 2, 1 }, { 4, 1 }, { 1, 3 }, { 3, 3 } }, fallTo = { -88, 0, 150, 180 }, fallLine = "CRASH! The slab gave way - down to the loading floor!" },
    { id = "quarry_rock", kind = "crack", x = 130, y = 48, z = -207, f = 15 },
    { id = "hall_sign", kind = "sign", x = 40, y = 0, z = 250, f = 0, look = "gym1.hall_sign", piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "mara", char = 16, x = 106, y = 0, z = 216, f = 270, talk = "hm_rock_smash.talk_mara", name = "hm_rock_smash.mara_name" },
    { id = "hand1", char = 40, x = -104, y = 24, z = -40, f = 90, trainer = "gym1.hand1", sight = 60, name = "gym1.hand1_name" },
    { id = "hand2", char = 103, x = 84, y = 24, z = -30, f = 270, trainer = "gym1.hand2", sight = 60, name = "gym1.hand2_name" },
    { id = "hand3", char = 106, x = -30, y = 48, z = -136, f = 90, trainer = "gym1.hand3", sight = 70, name = "gym1.hand3_name" },
    { id = "brant", char = 43, x = 0, y = 64, z = -232, f = 0, talk = "gym1.talk_brant", name = "gym1.brant_name" },
  },
  props = {
    -- the leader's backdrop: the circuit's emblem over the stage, braziers, the quarry's timber derricks
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 64, z = -266, f = 0, solid = false },
    { id = "brazier_w", piece = "lights.barrel_lantern_b", x = -40, y = 64, z = -214, f = 0, solid = false },
    { id = "brazier_e", piece = "lights.barrel_lantern_b", x = 40, y = 64, z = -214, f = 0, solid = false },
    -- Pyrite's own clutter (disc pieces by reference) against the walls
    { id = "crates_lobby", piece = "pyrite.crate_stack_a", x = -130, y = 0, z = 196, f = 90 },
    { id = "barrels_lobby", piece = "pyrite.barrel_group", x = 130, y = 0, z = 168, f = 270 },
    { id = "boulder_a", piece = "desert.boulder_c", x = 40, y = 0, z = 140, f = 30 },
    { id = "boulder_b", piece = "desert.rock_cluster", x = -50, y = 24, z = 48, f = 0, solid = false },
    { id = "rock_c", piece = "desert.rock_shards", x = 64, y = 24, z = -76, f = 0, solid = false },
    { id = "crates_c", piece = "pyrite.crates_low", x = 70, y = 48, z = -250, f = 0 },
    { id = "barrels_b", piece = "pyrite.barrel_lying", x = 70, y = 24, z = 40, f = 30, solid = false },
    { id = "crates_b", piece = "pyrite.crate_pair", x = -140, y = 24, z = 10, f = 0 },
    { id = "boulder_c", piece = "desert.boulder_e", x = 136, y = 48, z = -150, f = 0 },
    { id = "boulder_d", piece = "desert.boulder_g", x = -136, y = 0, z = 130, f = 0 },
    { id = "lamp_w1", piece = "lights.wall_lamp_round", x = -149, y = 50, z = 30, f = 90, solid = false },
    { id = "lamp_e1", piece = "lights.wall_lamp_round", x = 149, y = 50, z = 0, f = 270, solid = false },
    { id = "lamp_w2", piece = "lights.wall_lamp_round", x = -149, y = 76, z = -150, f = 90, solid = false },
    { id = "lamp_e2", piece = "lights.wall_lamp_round", x = 149, y = 76, z = -150, f = 270, solid = false },
    -- Mara's machine case in the west alcove, shown while her quest asks for it
    { id = "mara_case", model = "t_box_00", x = -110, y = 48, z = -240, f = 20, solid = true, when = { flag = "hm_rock_smash.asked" } },
  },
  triggers = {
    { id = "case_pickup", x = -110, y = 48, z = -224, w = 16, d = 10, script = "hm_rock_smash.case", when = { flag = "hm_rock_smash.asked" } },
  },
  doors = {
    -- the way out: the open doorway in the low south wall (the game's interiors), back out of the ore tower's door
    { id = "hall_out", x = 0, y = 0, z = 292, r = 10, to = { room = "M2_out", entry = 1, building = "gym1", at = { 10, -292, 0 } } }, -- townfit4: follows the hall -- out of the Ore Hall building (assets r2; spot assets r3)
    { id = "quarry_trail", x = 130, y = 48, z = -258, r = 9, to = { room = "plus:hm_lab", entry = 2 } },
  },
}
