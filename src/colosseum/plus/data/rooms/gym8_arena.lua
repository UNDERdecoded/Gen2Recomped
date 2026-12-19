-- COLOSSEUM+ round 11 room "plus:gym8_arena": GYM 8 of the ORRE GYM CIRCUIT, the HIGHMESA WIND ARENA (DRAGON; leader
-- ELDER SAYRE; COLOSSEUM_PLUS.md 16.2 / 16.16). A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK from Realgam's dome
-- sheet BY REFERENCE (hm/HmDress), the mesa's rock faces from Mt. Battle's cavern rock; original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the STRENGTH plate is gone - the arena is
-- a DRAGON-GATE TRIAL on three mesa tiers in the fog:
--   1) FOG (DEFOG) over the whole arena; a ROCK CLIMB face up to the first tier (30);
--   2) the TRIAL OF THE FOUR DRAGONS: four stone dragon statues and the Elders' tablet - touch them in the order the
--      tablet's verse gives (a wrong one puts every statue out); the last one opens the way to the second climb;
--   3) on the upper tier (60) the DRAGON SEAL closes the stair to the Elder's dais - only a DRAGON-type POKeMON's call
--      raises it (the TYPE PUZZLE kit; the ORRE RANGERS lend a DRATINI otherwise);
--   4) the dais (72) behind the barrier that drops when the four nomads are beaten.
local FLOOR = { room = "D4_dome_1", mat = 12, px = { 0, 0, 512, 512 }, tile = 64 }
local WALL = { room = "D4_dome_1", mat = 2, px = { 0, 0, 512, 256 }, tile = 48 }
local BAND = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60 }
local PLATE = { room = "D4_dome_1", mat = 33, px = { 0, 0, 128, 128 }, tile = 60 }
local CLIFF = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 50 }
local BEAT4 = { all = { { flag = "gym8.beat_hand1" }, { flag = "gym8.beat_hand2" }, { flag = "gym8.beat_hand3" }, { flag = "gym8.beat_hand4" } } }
return {
  kind = "room",
  id = "plus:gym8_arena",
  base = "M1_houseA_1F",
  title = "HIGHMESA WIND ARENA",
  entries = { { 0, 0, 236, 180 } },
  fog = { radius = 34, density = 0.96 },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -260, x1 = 150, z1 = 250,
    wallH = 140, -- plus14
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = FLOOR, wall = WALL, band = { room = "D4_dome_1", mat = 9, px = { 0, 0, 256, 128 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the lobby's corners: the Elders' wind shrines
      { -150, 204, -116, 250, 50 }, { 116, 204, 150, 250, 50 },
      -- the second climb's gate posts (the trial's gate between them is the way up)
      { -150, -52, -30, -46, 12 }, { 30, -52, 150, -46, 12 },
    },
    levels = {
      { -150, -60, 150, 120, 30 },     -- TIER 1 (the trial's floor)
      { -150, -260, 150, -60, 60 },    -- TIER 2
      { -60, -260, 60, -196, 72 },     -- the ELDER's dais
    },
    ramps = { { -14, -196, 14, -170, 72, 60 } }, -- the dais stair (high end north)
    plates = { { -50, -258, 50, -240, 72.6 }, { -70, -10, 70, 90, 30.6 } },
    clear = { 0.08, 0.07, 0.1 },
    light = { amb = { 0.48, 0.45, 0.54 }, inf = { { 0.3, 0.85, 0.4, 0.76, 0.7, 0.74 } }, -- polish4: stronger contrast
      pts = { { 0, 90, -230, 0.7, 0.55, 1.0 }, { 0, 50, 40, 0.5, 0.8, 0.8 } } },
    terrain = {
      surfaces = { rock = CLIFF, rail = BAND, steel = PLATE },
      cliffs = { surface = "rock", skip = { { -16, 110, 16, 130 }, { -16, -70, 16, -50 }, { -16, -200, 16, -164 } } },
      railings = { { -60, -196, -14, -196, 72 }, { 14, -196, 60, -196, 72 } },
      lumps = {
        { x = -140, y = 30, z = 100, r = 12, h = 30, n = 8 }, { x = 140, y = 30, z = -20, r = 14, h = 36, n = 8 },
        { x = -140, y = 60, z = -120, r = 12, h = 30, n = 8 }, { x = 140, y = 60, z = -230, r = 14, h = 44, n = 8 },
        { x = -76, y = 72, z = -252, r = 12, h = 46, n = 8 }, { x = 76, y = 72, z = -252, r = 12, h = 46, n = 8 },
      },
    },
    -- polish3: the dragon temple to the disc's look (polish/PolishHall; collision unchanged): banded piers and mouldings
    -- along the temple walls, the Elder's dais under a framed backdrop with columns, the temple roof past the wall tops,
    -- the floor running on past the doorway
    polish = {
      faces = false,
      -- polish4: SAND blown in against the walls and over the lobby's corners (polish/PolishTerrain soft patches)
      surfaces = { sand = { room = "D4_dome_1", mat = 12, px = { 0, 0, 512, 512 }, tile = 40 } },
      patches = {
        { x = -120, z = 200, r = 34, s = "sand", tint = { 236, 214, 176 } }, { x = 124, z = 180, r = 30, s = "sand", tint = { 230, 208, 170 } },
        { x = -130, y = 30, z = 40, r = 22, s = "sand", tint = { 236, 214, 176 } }, { x = 130, y = 30, z = 100, r = 20, s = "sand", tint = { 230, 208, 170 } },
        { x = -126, y = 60, z = -230, r = 24, s = "sand", tint = { 236, 214, 176 } }, { x = 126, y = 60, z = -110, r = 22, s = "sand", tint = { 230, 208, 170 } },
      },
      hall = {
        pilasters = { every = 64, w = 14, d = 6, s = "band", base = { h = 9, d = 2, s = "plate" }, cap = { h = 7, d = 3, s = "plate" } },
        ledges = { { y = 100, h = 5, d = 4, s = "plate" } },
        cornice = { h = 7, d = 6, s = "band" },
        skirting = { h = 6, d = 2, s = "plate" },
        backdrop = { x = 0, z = -260, y = 72, w = 100, h = 56, s = "wall", frame = "band", tint = { 232, 220, 210 } },
        posts = { { x = -58, z = -246, y = 72, w = 9, h = 50, s = "band", base = "plate", cap = "plate" }, { x = 58, z = -246, y = 72, w = 9, h = 50, s = "band", base = "plate", cap = "plate" } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- temple flagstones in banded frames up the lobby, the ELDER's medallion on the dais in a ring, banded nosings on the
        -- tiers' and the dais' edges, contact shade (sand drifts: polish.patches)
        floor = {
          inlays = { { -24, 150, 24, 236, s = "plate", tint = { 224, 214, 200 }, tile = 48, frame = { w = 3, h = 0.8, s = "band" } }, { -40, -168, 40, -110, y = 60, s = "plate", tint = { 210, 200, 190 }, tile = 40, frame = { w = 2.5, h = 0.8, s = "band" } } },
          medallions = { { 0, -220, 13, y = 72, s = "plate", tint = { 236, 210, 190 }, ring = { w = 3, h = 0.9, s = "band" } } },
          nosing = { s = "band", h = 2.4, d = 3 },
          ao = { w = 18, a = 0.5 },
        },
        rim = { w = 120, s = "band", face = "wall", tint = { 190, 180, 176 } },
        apron = { depth = 160, s = "floor", tint = { 190, 186, 180 } },
      },
    },
  },
  -- polish3: fire bowls on the Elder's dais and the tiers glow and flicker
  look = {
    glows = {
      { -40, 88, -240, 16, c = { 1.0, 0.6, 0.25 }, pulse = 8, a = 0.5 }, { 40, 88, -240, 16, c = { 1.0, 0.6, 0.25 }, pulse = 9, a = 0.5 },
      { -140, 76, -100, 12, c = { 1.0, 0.65, 0.3 }, pulse = 7, a = 0.4 }, { 140, 76, -100, 12, c = { 1.0, 0.65, 0.3 }, pulse = 8, a = 0.4 },
    },
  },
  obstacles = {
    -- 1) up to tier 1 (ROCK CLIMB)
    { id = "climb1", kind = "climb", x = 0, y = 0, z = 120, f = 0, w = 30, h = 30, d = 22 },
    -- 2) the TRIAL OF THE FOUR DRAGONS (order: the tablet's verse) and the gate it opens before the second climb
    { id = "tablet", kind = "sign", x = -32, y = 30, z = 100, f = 180, look = "gym8.tablet", color = { 150, 110, 220 } }, -- plus14 (played): beside the climb top, not on it (ROCK CLIMB landed Wes inside it; walking back it stopped him short of the face)
    { id = "drake_storm", kind = "statue", trial = "dragons", order = 2, of = 4, x = -100, y = 30, z = 70, f = 0, look = "gym8.statue_storm" },
    { id = "drake_tide", kind = "statue", trial = "dragons", order = 4, of = 4, x = 100, y = 30, z = 70, f = 0, look = "gym8.statue_tide",
      flag = "gym8.trial", opens = "gate_climb2", doneLine = "gym8.trial_done" },
    { id = "drake_ember", kind = "statue", trial = "dragons", order = 1, of = 4, x = -100, y = 30, z = -10, f = 0, look = "gym8.statue_ember" },
    { id = "drake_stone", kind = "statue", trial = "dragons", order = 3, of = 4, x = 100, y = 30, z = -10, f = 0, look = "gym8.statue_stone" },
    { id = "gate_climb2", kind = "gate", x = 0, y = 30, z = -49, w = 60, d = 6, look = "gym8.climb_gate", flag = "gym8.trial" },
    { id = "climb2", kind = "climb", x = 0, y = 30, z = -60, f = 0, w = 30, h = 30, d = 22 },
    -- 3) the DRAGON SEAL at the foot of the dais stair (TYPE PUZZLE: DRAGON)
    { id = "seal", kind = "type", thing = "dragon_seal", x = 0, y = 60, z = -160, f = 0, w = 44, d = 12, flag = "gym8.seal" },
    -- 4) the dais' barrier
    { id = "gate_leader", kind = "gate", x = 0, y = 72, z = -200, w = 30, d = 8, look = "gym8.leader_gate", when = BEAT4 },
    { id = "hall_sign", kind = "sign", x = 44, y = 0, z = 222, f = 0, look = "gym8.hall_sign", color = { 150, 110, 220 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 77, x = -60, y = 0, z = 160, f = 90, trainer = "gym8.hand1", sight = 60, name = "gym8.hand1_name" },
    { id = "hand2", char = 93, x = 40, y = 30, z = 30, f = 270, trainer = "gym8.hand2", sight = 50, name = "gym8.hand2_name" },
    { id = "hand3", char = 21, x = 80, y = 60, z = -90, f = 270, trainer = "gym8.hand3", sight = 60, name = "gym8.hand3_name" },
    { id = "hand4", char = 20, x = -80, y = 60, z = -130, f = 90, trainer = "gym8.hand4", sight = 60, name = "gym8.hand4_name" },
    { id = "sayre", char = 14, x = 0, y = 72.6, z = -232, f = 0, talk = "gym8.talk_sayre", name = "gym8.sayre_name" },
  },
  props = {
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 72, z = -257, f = 0, solid = false },
    -- polish3: col_w (realgam.tower_column) removed - a tower-high column that filled the stage frame; the dais' framed backdrop has its own columns (ground.polish.hall)
    -- polish3: col_e (realgam.tower_column) removed - a tower-high column that filled the stage frame; the dais' framed backdrop has its own columns (ground.polish.hall)
    { id = "ruin_w", piece = "original3.ruin_column", x = -130, y = 30, z = 30, f = 0, solid = false },
    { id = "ruin_e", piece = "original3.ruin_column", x = 130, y = 30, z = 30, f = 0, solid = false },
    { id = "ruin_n", piece = "original3.ruin_column", x = -130, y = 60, z = -200, f = 0, solid = false },
    { id = "rocks_l", piece = "desert.rock_cluster", x = -100, y = 0, z = 140, f = 0, solid = false },
    { id = "hoodoo", piece = "desert.hoodoo_a", x = 120, y = 0, z = 150, f = 0, solid = false },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 272, r = 10, to = { room = "D1_out", entry = 1, building = "gym8" } },
  },
}
