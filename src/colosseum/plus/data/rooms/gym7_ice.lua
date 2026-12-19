-- COLOSSEUM+ round 11 room "plus:gym7_ice": GYM 7 of the ORRE GYM CIRCUIT, the SALTWIND ICE HOUSE (ICE; leader MAREN
-- TULL, ice-house keeper; COLOSSEUM_PLUS.md 16.2 / 16.16). A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK from the
-- Cipher lab's cold rooms BY REFERENCE (hm/HmDress); original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the ice house is now built around SLIDING
-- with SNOW PILES and THIN ICE (puzzle/GymMech14 + hm/HmGym11's ice), and an ICE-type crossing:
--   1) the SLIDING HALL: step onto the ice and slide until something stops you - rock pillars, the banks, and a SNOW
--      PILE that a FIRE-type POKeMON can melt (the TYPE PUZZLE kit) to open the last run north through the gap;
--   2) the THIN ICE: each slab cracks under Wes and breaks once he steps off it - cross it without stepping back (a hole
--      drops him into the cold and back to the lobby);
--   3) the FROZEN CHANNEL is open water - an ICE-type POKeMON freezes a walkway across it (a loan SWINUB otherwise);
--   4) MAREN's dais (24) behind the barrier that drops when the three fishers are beaten.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local BEAT3 = { all = { { flag = "gym7.beat_hand1" }, { flag = "gym7.beat_hand2" }, { flag = "gym7.beat_hand3" } } }
return {
  kind = "room",
  id = "plus:gym7_ice",
  base = "M1_houseA_1F",
  title = "SALTWIND ICE HOUSE",
  entries = { { 0, 0, 236, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -250, x1 = 150, z1 = 250,
    wallH = 110, -- plus14
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the SLIDING HALL (x -120..120, z 30..170): its snow banks, its north wall with the one gap (x 70..94)
      { -150, 30, -120, 170, 5 }, { 120, 30, 150, 170, 5 }, -- polish3: drawn as low curbs, the white drifts are the banks (collision unchanged)
      { -150, 24, 70, 30, 40 }, { 94, 24, 150, 30, 40 },
      -- its rock pillars
      { -116, 88, -104, 100, 22 }, { 86.5, 100, 98.5, 112, 22 }, { -40, 60, -28, 72, 22 }, { 30, 130, 42, 142, 22 },
      -- the lobby's corners: the ice-house office and the net store
      { -150, 206, -118, 250, 40 }, { 118, 212, 150, 250, 40 },
      -- the thin ice's banks (it is the only way west)
      { -98, -112, 46, -106, 4 }, -- polish3: a low curb under its drift
      -- the east landing's bank
      { 118, -146, 150, 24, 5 }, -- polish3: a low curb under its drifts
    },
    -- the snow bank between the sliding hall's wall and the thin ice (collision only; the lumps draw it)
    blocks = { { -150, -10, 46, 24 } },
    levels = { { -60, -250, 60, -200, 24 } }, -- MAREN's dais
    ramps = { { -14, -200, 14, -176, 24, 0 } },
    plates = { { -50, -248, 50, -232, 24.6 } },
    clear = { 0.05, 0.07, 0.1 },
    light = { amb = { 0.6, 0.66, 0.75 }, inf = { { 0.25, 0.9, 0.35, 0.72, 0.8, 0.92 } } },
    terrain = {
      surfaces = { snow = PLATE, rock = WALL },
      lumps = {}, -- polish3: the grey lab-plate snow lumps -> white drifts (look.drifts, legends/LegendLook)
    },
    -- polish3: the ice house to the disc's look (polish/PolishHall; collision unchanged): white-trimmed piers and mouldings
    -- along the cold-store walls, the dais' framed backdrop, the roof past the wall tops, the floor running on past the
    -- doorway; the snow itself is legends/LegendLook's (white drifts over the banks, glossy ice, frost, icicles, below)
    polish = {
      faces = false,
      -- polish4: FROST - soft white patches drifting over the floor by the walls and round the lobby (polish/PolishTerrain)
      patches = {
        { x = -120, z = 210, r = 30, s = "snow", tint = { 250, 252, 255 } }, { x = 120, z = 200, r = 26, s = "snow", tint = { 246, 250, 255 } },
        { x = -130, z = -20, r = 22, s = "snow", tint = { 246, 250, 255 } }, { x = 130, z = -60, r = 24, s = "snow", tint = { 250, 252, 255 } },
        { x = 110, z = -200, r = 26, s = "snow", tint = { 246, 250, 255 } }, { x = -110, z = -210, r = 24, s = "snow", tint = { 250, 252, 255 } },
      },
      hall = {
        pilasters = { every = 56, w = 10, d = 4, s = "band", base = { h = 7, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "plate" } },
        ledges = { { y = 60, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        backdrop = { x = 0, z = -250, y = 24, w = 90, h = 50, s = "wall", frame = "band", tint = { 210, 232, 250 } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- ice-glazed panels in the lobby in white frames, the dais' crystal medallion, a white nosing on the dais,
        -- grates by the door, blue contact shade at the wall feet (frost patches: polish.patches)
        floor = {
          inlays = { { -40, 200, -8, 236, s = "plate", tint = { 200, 226, 246 }, frame = { w = 2.2, h = 0.7, s = "band" } }, { 8, 200, 40, 236, s = "plate", tint = { 200, 226, 246 }, frame = { w = 2.2, h = 0.7, s = "band" } } },
          medallions = { { 0, -218, 11, y = 24, s = "plate", tint = { 190, 220, 250 }, ring = { w = 2.5, h = 0.8, s = "band" } } },
          grates = { { -110, 214, -80, 228, s = "band", tint = { 170, 190, 210 } }, { 80, 214, 110, 228, s = "band", tint = { 170, 190, 210 } } },
          nosing = { s = "band", h = 2.2, d = 2.5, tint = { 236, 244, 252 } },
          ao = { w = 16, a = 0.4 },
        },
        rim = { w = 100, s = "plate", face = "wall", tint = { 200, 214, 228 } },
        apron = { depth = 160, s = "floor", tint = { 200, 212, 224 } },
      },
    },
  },
  -- polish3: GYM 7 SNOW WHITE (legends/LegendLook): white drifts over the snow banks (the banks' walls / the snow-bank block
  -- were grey lab plate), a glossy ice sheet on the sliding hall (the flat box hidden), frost, icicles under the wall tops
  -- and the banks, ice crystals, light snowfall, glints, low mist over the channel, cold lamps
  look = {
    ice = { { -118, 32, 118, 168, y = 0.05, r = 10 } },
    hideIce = true,
    drifts = {
      { -136, 54, 22, 34, 18 }, { -134, 100, 24, 36, 20 }, { -136, 146, 22, 34, 18 },
      { 136, 54, 22, 34, 18 }, { 134, 100, 24, 36, 20 }, { 136, 146, 22, 34, 18 },
      { -122, 7, 34, 22, 24 }, { -76, 8, 30, 21, 22 }, { -30, 6, 30, 22, 24 }, { 20, 8, 32, 21, 22 },
      { -64, -109, 40, 11, 14 }, { 12, -109, 40, 11, 14 },
      { 134, -110, 22, 40, 18 }, { 134, -40, 22, 40, 20 }, { 136, 4, 20, 26, 22 },
      { -138, 196, 14, 14, 16 }, { 140, 224, 12, 12, 14 }, { -140, 236, 18, 16, 12 }, { -136, -150, 14, 30, 14 }, { 140, -230, 12, 18, 12 },
      -- snow caps on the sliding hall's rock pillars
      { -110, 94, 9, 9, 4, y = 22 }, { 92.5, 106, 9, 9, 4, y = 22 }, { -34, 66, 9, 9, 4, y = 22 }, { 36, 136, 9, 9, 4, y = 22 },
    },
    frost = { { -60, 200, 30 }, { 60, 190, 26 }, { 90, -40, 30 }, { -100, -180, 34 }, { 40, -190, 30 }, { 0, 10, 40 } },
    icicles = {
      { -150, -249, 150, -249, 104, 40, 9 }, { -150, 30.5, 70, 30.5, 40, 22, 6 }, { 94, 30.5, 150, 30.5, 40, 6, 6 },
      { -60, -199, 60, -199, 24, 14, 5 },
    },
    crystals = { { -60, -246, 18, y = 24, n = 5 }, { 60, -246, 18, y = 24, n = 5 }, { -136, 236, 14, n = 4 }, { 136, -100, 16, n = 4 } },
    snow = { rate = 26, x0 = -150, z0 = -250, x1 = 150, z1 = 250, top = 100, wind = 4 },
    sparkle = 5,
    mist = { { -40, -126, 40, y = 2 }, { 60, -126, 40, y = 2 } },
    glows = { { -44, 60, -236, 14, c = { 0.6, 0.85, 1.0 }, a = 0.45 }, { 44, 60, -236, 14, c = { 0.6, 0.85, 1.0 }, a = 0.45 } },
  },
  obstacles = {
    -- 1) the SLIDING HALL's ice sheet and its snow pile (TYPE PUZZLE: FIRE)
    { id = "sheet1", kind = "ice", x = 0, y = 0, z = 100, w = 240, d = 140 },
    { id = "snow1", kind = "type", thing = "snow_pile", x = 82, y = 0, z = 60, f = 0, w = 26, d = 26, flag = "gym7.snow1" },
    -- 2) the THIN ICE (6 x 4 slabs, a few holes already)
    { id = "thin", kind = "crumble", tile = "ice", x = -26, y = 0, z = -58, x0 = -98, z0 = -106, x1 = 46, z1 = -10, cell = 24,
      broken = { { 2, 1 }, { 5, 1 }, { 3, 2 }, { 1, 3 }, { 4, 3 }, { 6, 3 }, { 2, 4 } }, fallTo = { 0, 0, 200, 180 }, fallLine = "SPLASH! The thin ice broke - back to the door, dripping..." },
    -- 3) the FROZEN CHANNEL (open water across the hall) and its ICE crossing
    { id = "channel", kind = "tide", x = 0, y = 0, z = -126, x0 = -150, z0 = -146, x1 = 118, z1 = -106, levels = { 0.6 }, level = 1,
      wade = { { -150, -146, -140, -106, above = 0 }, { -108, -146, 118, -106, above = 0 } } },
    { id = "ice_walk", kind = "type", thing = "ice_walk", x = -124, y = 0, z = -126, f = 0, w = 32, d = 40, flag = "gym7.ice_walk" },
    -- 4) the dais' barrier
    { id = "gate_leader", kind = "gate", x = 0, y = 0, z = -172, w = 32, d = 8, look = "gym7.leader_gate", when = BEAT3 },
    { id = "hall_sign", kind = "sign", x = 44, y = 0, z = 222, f = 0, look = "gym7.hall_sign", color = { 150, 210, 240 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 37, x = -70, y = 0, z = 196, f = 90, trainer = "gym7.hand1", sight = 60, name = "gym7.hand1_name" },
    { id = "hand2", char = 38, x = 100, y = 0, z = -40, f = 270, trainer = "gym7.hand2", sight = 50, name = "gym7.hand2_name" },
    { id = "hand3", char = 11, x = -80, y = 0, z = -170, f = 90, trainer = "gym7.hand3", sight = 60, name = "gym7.hand3_name" },
    { id = "maren", char = 9, x = 0, y = 24.6, z = -228, f = 0, talk = "gym7.talk_maren", name = "gym7.maren_name" },
  },
  props = {
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 24, z = -247, f = 0, solid = false },
    { id = "lamp_d_w", piece = "lights.glass_lamp", x = -44, y = 24, z = -236, f = 0, solid = false },
    { id = "lamp_d_e", piece = "lights.glass_lamp", x = 44, y = 24, z = -236, f = 0, solid = false },
    -- the cove's fishing gear (round-2 originals) and the lab's cold-store pieces by reference
    { id = "nets", piece = "original2.net_rack", x = -136, y = 0, z = 150 + 70, f = 90, solid = false },
    { id = "fish_crates", piece = "original2.fish_crates", x = 130, y = 0, z = 196, f = 270 },
    { id = "rope", piece = "original2.rope_coil", x = -130, y = 0, z = -60, f = 0, solid = false },
    { id = "buoy", piece = "original2.buoy", x = 136, y = 0, z = -180, f = 0, solid = false },
    { id = "crates_n", piece = "cipher_lab.metal_crates", x = 120, y = 0, z = -230, f = 0 },
    { id = "cyl_n", piece = "cipher_lab.steel_cylinders", x = -130, y = 0, z = -230, f = 0 },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 272, r = 10, to = { room = "plus:saltwind_cove", entry = 1, building = "gym7" } }, -- (exit follows the ice house building, as round 11)
  },
}
