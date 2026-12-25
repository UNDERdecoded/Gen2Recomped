-- COLOSSEUM+ round 11 room "plus:gym5_ember": GYM 5 of the ORRE GYM CIRCUIT, the EMBER STATION (FIRE; leader TAMAR
-- ASHBY, volcanologist; COLOSSEUM_PLUS.md 16.2 / 16.16), the geologists' station at the foot of Mt. Battle's volcanic
-- side. A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK from Mt. Battle's own magma-cavern sheet BY REFERENCE
-- (hm/HmDress: D2_magma_1's volcanic rock for the floor, its corrugated station plates for the walls, its yellow
-- hazard bar for the band and trim, its glowing lava for the plates of the lava channel). Original: the layout.
-- The game's interior convention (16.4a): the south side is a low cut wall with the doorway and a dark porch.
-- Round 12 (16.17; user: "gyms look too basic"): the station now stands in CINDERSTEP, and its hall is a real place -
-- a station BUILT INTO A MAGMA CAVERN: tall cavern-rock walls (no black void past them: 110 u, higher than the fixed
-- camera ever looks), the station's own panels as a wainscot band, hazard-striped ledges, a warm cavern light with
-- point lights by the lava, the LAVA CHANNEL animated and glowing (plus/town/TownFx, as the town's lava), lava
-- TRENCHES along both side walls fed by FALLS over the vent row's wall, a LAVAFALL down the north wall into a pool
-- behind the leader's deck, ROCK STEPS rising at the deck's corners, embers and smoke. The puzzle is unchanged
-- (every vent, the boulder, the bridge cap, the lift, the gate and the people stand where round 11 put them).
-- The PUZZLE (16.2: "vents on a timer and STRENGTH boulders to cap them"):
--   1) the VENT ROW: a wall across the hall with three gaps, a steam vent in each; each blasts on its own rhythm
--      (hm/HmGym11 `vent`) - cross a gap while its vent is quiet;
--   2) the LAVA CHANNEL: one bridge across, and a vent beside the bridge that almost never stops - push the STRENGTH
--      boulder (badge 2) two cells north onto it to CAP it;
--   3) the heat shield before the service lift up to the observation deck (16 u) lifts when the three surveyors are
--      beaten.
return {
  kind = "room",
  id = "plus:gym5_ember",
  base = "M1_houseA_1F",
  title = "EMBER STATION",
  entries = { { 0, 0, 236, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -250, x1 = 150, z1 = 250,
    wallH = 110, -- plus12: the cavern walls rise past anything the camera sees (no void above them)
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = {
      floor = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 60 },     -- volcanic rock
      wall = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 },      -- plus12: the cavern's rock
      band = { room = "D2_magma_1", mat = 1, px = { 2, 2, 345, 105 }, tile = 48, h = 22 }, -- plus12: the station's panels, a wainscot
      trim = { room = "D2_magma_1", mat = 1, px = { 240, 962, 300, 58 }, tile = 60 },     -- the hazard bar along every top
      plate = { room = "D2_magma_1", mat = 1, px = { 384, 128, 170, 225 }, tile = 40 },    -- plus12: a steel bulkhead (the bridge, the heat shield)
    },
    walls = {
      -- STEP 1: the vent row (z 110) - three gaps, a vent in each (plus12: 26 u high, the trenches' falls pour over it)
      { -150, 105, -94, 115, 26 }, { -66, 105, -14, 115, 26 }, { 14, 105, 66, 115, 26 }, { 94, 105, 150, 115, 26 },
    },
    -- STEP 2: the LAVA CHANNEL (z -10..10): collision only (plus12: the lava is drawn by TownFx, `fx` below); the bridge is x 90..132
    blocks = { { -150, -10, 90, 10 }, { 132, -10, 150, 10 },
      { -150, 116, -128, 250 }, { 128, 116, 150, 250 },   -- plus12: the side trenches
      { -40, -250, 40, -236 } },                          -- plus12: the pool behind the leader's deck
    plates = { { 90, -12, 132, 12, 0.8 } },               -- plus12: the bridge's steel deck over the channel
    -- STEP 3: the observation deck (16 u), reached by the station's service lift; plus12: rock steps at its corners
    levels = { { -150, -250, 150, -150, 16 },
      { -150, -250, -96, -196, 30 }, { -150, -250, -122, -222, 44 }, { 96, -250, 150, -196, 30 }, { 122, -250, 150, -222, 44 } },
    clear = { 0.10, 0.045, 0.03 },                        -- plus12: the cavern's smoky dark (the porch's way out)
    light = { amb = { 0.50, 0.40, 0.35 }, inf = { { 0.25, 0.85, 0.45, 0.78, 0.55, 0.38 } },
      pts = { { 0, 12, 0, 1.0, 0.45, 0.15 }, { -139, 12, 180, 0.9, 0.4, 0.12 }, { 139, 12, 180, 0.9, 0.4, 0.12 }, { 0, 30, -244, 1.0, 0.5, 0.18 } } },
    -- plus13 (16.18, the POLISH round): the hall FULLER (town/TownTerrain, drawn only - the puzzle's collision is round
    -- 11's): the lava SUNK in its channel and trenches with glowing banks, the north LAVAFALL a curved fall with spray
    -- (town/TownFx), ROCK PILLARS rising out of the trenches and at the deck's corners, the deck's CATWALK RAILS, the
    -- station's pipes / gauges / braziers (props below)
    terrain = {
      surfaces = {
        rock = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 44 },
        bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },
        steel = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 },
        rail = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 10 },
        gauge = { room = "D2_magma_1", mat = 1, px = { 370, 800, 90, 80 }, tile = 10 },
      },
      sink = 6,
      railings = { { -96, -150, -16, -150, 16 }, { 16, -150, 96, -150, 16 } },        -- the deck's front, the lift's gap open
      lumps = {
        { x = -139, z = 150, r = 9, h = 70, n = 8 }, { x = -139, z = 220, r = 10, h = 90, n = 8 },  -- pillars in the trenches
        { x = 139, z = 160, r = 9, h = 80, n = 8 }, { x = 139, z = 232, r = 10, h = 60, n = 8 },
        { x = -124, y = 44, z = -238, r = 12, h = 66, n = 8 }, { x = 124, y = 44, z = -238, r = 12, h = 66, n = 8 },  -- at the deck's corners
        { x = -60, y = 16, z = -246, r = 8, h = 40, n = 7 }, { x = 60, y = 16, z = -246, r = 8, h = 40, n = 7 },        -- flanking the fall
      },
      signs = { { s = "gauge", x = -100, y = 28, z = -249.4, w = 10, h = 9 }, { s = "gauge", x = 100, y = 28, z = -249.4, w = 10, h = 9 } },
    },
    -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - the puzzle's collision is round 11's): the
    -- station's steel deck plates in hazard frames up the lobby and before TAMAR, grates over the trench drains, a hazard
    -- nosing on the deck's and the corner steps' edges, contact shade at the cavern walls' feet; ash / scorch soft patches
    polish = {
      faces = false,
      surfaces = { ash = { room = "D2_magma_1", mat = 1, px = { 566, 340, 240, 250 }, tile = 40 } },
      patches = {
        { x = -80, z = 180, r = 34, s = "ash", tint = { 120, 100, 92 } }, { x = 90, z = 60, r = 30, s = "ash", tint = { 112, 94, 86 } },
        { x = -90, z = -70, r = 28, s = "ash", tint = { 120, 100, 92 } }, { x = 40, z = -100, r = 22, s = "ash", tint = { 112, 94, 86 } },
      },
      hall = {
        surfaces = { steel = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 } },
        floor = {
          inlays = { { -20, 150, 20, 232, s = "plate", tint = { 190, 180, 172 }, tile = 24, frame = { w = 2.5, h = 0.7, s = "trim" } }, { -36, -236, 36, -196, y = 16, s = "plate", tint = { 190, 180, 172 }, tile = 24, frame = { w = 2.5, h = 0.8, s = "trim" } } },
          grates = { { -110, 140, -84, 154, s = "steel", tint = { 150, 140, 132 } }, { 84, 140, 110, 154, s = "steel", tint = { 150, 140, 132 } }, { -60, 24, -30, 36, s = "steel", axis = "x", tint = { 150, 140, 132 } } },
          nosing = { s = "trim", h = 2, d = 2.5 },
          ao = { w = 20, a = 0.5 },
        },
      },
    },
  },
  fx = { -- plus12 (town/TownFx): the lava of the hall
    lava = { { -150, -10, 90, 10, 0 }, { 132, -10, 150, 10, 0 }, { -150, 116, -128, 250, 0 }, { 128, 116, 150, 250, 0 }, { -40, -250, 40, -236, 16 } },
    falls = { { -150, -128, 115, 26, 0, face = 1, srcBack = 8 }, { 128, 150, 115, 26, 0, face = 1, srcBack = 8 }, { -30, 30, -250, 70, 16, face = 1 } }, -- falls3: each gets a magma source basin (ocean/OceanSource; srcBack 8: the vent row's wall is 10 u thick)
    vents = { { -120, 0, 244 }, { 120, 0, 244 }, { -136, 30, -210, dark = true }, { 136, 30, -210, dark = true } },
    haze = { 1, 0.4, 0.14, 0.05 },
  },
  obstacles = {
    { id = "vent_w", kind = "vent", x = -80, y = 0, z = 110, r = 11, period = 3.0, burst = 1.4, phase = 0, look = "gym5.vent_look" },
    { id = "vent_c", kind = "vent", x = 0, y = 0, z = 110, r = 11, period = 2.4, burst = 1.6, phase = 1.1, look = "gym5.vent_look" },
    { id = "vent_e", kind = "vent", x = 80, y = 0, z = 110, r = 11, period = 3.6, burst = 1.2, phase = 2.0, look = "gym5.vent_look" },
    -- the bridge vent: quiet for 0.25 s in 2 s - cap it with the boulder
    { id = "vent_bridge", kind = "vent", x = 104, y = 0, z = 0, r = 12, period = 2.0, burst = 1.75, phase = 0, look = "gym5.vent_bridge_look",
      flag = "gym5.bridge_capped", boulder = "cap_boulder" }, -- (the cap latches: the boulder stays on it)
    { id = "cap_boulder", kind = "boulder", x = 104, y = 0, z = 48 },
    -- loose vents on the far side (walk around them in time)
    { id = "vent_n1", kind = "vent", x = 60, y = 0, z = -60, r = 10, period = 2.8, burst = 1.2, phase = 0.5, look = "gym5.vent_look" },
    { id = "vent_n2", kind = "vent", x = -40, y = 0, z = -80, r = 10, period = 2.6, burst = 1.1, phase = 1.5, look = "gym5.vent_look" },
    { id = "deck_lift", kind = "lift", x = 0, y = 0, z = -135, w = 30, d = 30, y0 = 0, y1 = 16, look = "gym5.lift_look" },
    { id = "gate_leader", kind = "gate", x = 0, y = 0, z = -110, w = 44, d = 10, look = "gym5.leader_gate",
      when = { all = { { flag = "gym5.beat_hand1" }, { flag = "gym5.beat_hand2" }, { flag = "gym5.beat_hand3" } } } },
    { id = "hall_sign", kind = "sign", x = 44, y = 0, z = 222, f = 180, look = "gym5.hall_sign", color = { 226, 96, 40 } },
  },
  npcs = {
    { id = "hand1", char = 29, x = -40, y = 0, z = 70, f = 0, trainer = "gym5.hand1", sight = 60, name = "gym5.hand1_name" },
    { id = "hand2", char = 18, x = 140, y = 0, z = -40, f = 270, trainer = "gym5.hand2", sight = 60, name = "gym5.hand2_name" },
    { id = "hand3", char = 43, x = -100, y = 0, z = -110, f = 90, trainer = "gym5.hand3", sight = 70, name = "gym5.hand3_name" },
    { id = "tamar", char = 25, x = 0, y = 16, z = -210, f = 0, talk = "gym5.talk_tamar", name = "gym5.tamar_name" },
  },
  props = {
    { id = "crates_a", model = "t_box_00", x = -100, y = 0, z = 232, f = 10, solid = true }, -- plus12: moved off the trenches
    { id = "crates_b", model = "t_box_00", x = 60, y = 0, z = 204, f = 70, solid = true },
    { id = "crates_c", model = "t_box_00", x = -80, y = 16, z = -236, f = 5, solid = true },
    -- plus12: the station's fittings and the cavern's rock (disc pieces / round-3 originals by reference)
    { id = "vent_sw", piece = "original3.lava_vent", x = -120, y = 0, z = 244, f = 0 },
    { id = "vent_se", piece = "original3.lava_vent", x = 120, y = 0, z = 244, f = 0 },
    { id = "basalt_w", piece = "original3.basalt_rock", x = -138, y = 16, z = -168, f = 30 },
    { id = "basalt_e", piece = "original3.basalt_rock", x = 138, y = 16, z = -168, f = 300 },
    { id = "rocks_lobby", piece = "desert.rock_shards", x = -60, y = 0, z = 60, f = 0 },
    { id = "lamp_w1", piece = "lights.wall_lamp_round", x = -149, y = 40, z = 60, f = 90 },
    { id = "lamp_e1", piece = "lights.wall_lamp_round", x = 149, y = 40, z = 60, f = 270 },
    { id = "lamp_w2", piece = "lights.wall_lamp_round", x = -149, y = 40, z = -90, f = 90 },
    { id = "lamp_e2", piece = "lights.wall_lamp_round", x = 149, y = 40, z = -90, f = 270 },
    { id = "bar_n1", piece = "lights.red_light_bar", x = -70, y = 56, z = -249, f = 0 },
    { id = "bar_n2", piece = "lights.red_light_bar", x = 70, y = 56, z = -249, f = 0 },
    -- plus13: the station's INDUSTRY (disc pieces by reference, against the walls: drawn, not in anyone's way)
    { id = "pipes_w", piece = "cipher_lab.pipe_post_a", x = -144, y = 0, z = -40, f = 90, solid = false },
    { id = "pipes_e", piece = "cipher_lab.pipe_post_b", x = 144, y = 0, z = -110, f = 270, solid = false },
    { id = "machine_w", piece = "cipher_lab.machine_pipes", x = -75, y = 16, z = -176, f = 0, solid = false },
    { id = "gen_e", piece = "cipher_lab.generator", x = 75, y = 16, z = -178, f = 0, solid = false },
    { id = "cyl_e", piece = "cipher_lab.steel_cylinders", x = 140, y = 0, z = 70, f = 270, solid = false },
    { id = "pipe_wall_w", piece = "pyrite.pipe_l", x = -148, y = 30, z = -10, f = 90, solid = false },
    { id = "pipe_wall_e", piece = "pyrite.pipe_u", x = 148, y = 30, z = 30, f = 270, solid = false },
    { id = "brazier_sw", piece = "lights.barrel_lantern_b", x = -30, y = 0, z = 230, f = 0, solid = false },
    { id = "brazier_se", piece = "lights.barrel_lantern_b", x = 30, y = 0, z = 230, f = 0, solid = false },
    { id = "brazier_dw", piece = "lights.barrel_lantern_b", x = -30, y = 16, z = -160, f = 0, solid = false },
    { id = "brazier_de", piece = "lights.barrel_lantern_b", x = 30, y = 16, z = -160, f = 0, solid = false },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 272, r = 10, to = { room = "plus:cinderstep", entry = 8 } }, -- plus12: out onto the station's terrace in CINDERSTEP
  },
}
