-- COLOSSEUM+ RAYQUAZA round 2 room "plus:e6_cave": HIGHMESA - THE SINGING CAVE (chapter E6 "The Elders' Trials", the TRIAL
-- OF THE WIND; COLOSSEUM_PLUS.md 3.5 E6, 31.6). The nomads' oldest instrument: a cave in the north cliff of the WINDWARD CAMP
-- whose draught comes up from the Spire's root. Red rock by reference (Pyrite's rock and dirt, sculpted - plus/lava/LavaShape ->
-- polish/PolishShape cave, plus/lava/LavaRock), the nomads' lanterns and ropes, ruin columns at the heart (by reference).
-- The plan is no box: a south bay under the mouth, a winding passage north with three side ALCOVES (the LISTENING STONES:
-- west, east, north-west), the CREW DIGGER's survey camp on the way, and the HEART - a round chamber with the WIND ORGAN's five
-- stoppered mouths in a ring (EAGLE north, SERPENT, STAG, OWL, HARE clockwise) round the STILL STONE; ELDER ORWIN waits there.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local SONG = { flag = "e6.trial_wind" }
local QUIET = { flag = "e6.trial_wind", is = false }
local S = { { flag = "e6.sing1" }, { flag = "e6.sing2" }, { flag = "e6.sing3" }, { flag = "e6.sing4" }, { flag = "e6.sing5" } }
-- the five mouths round the heart (0, -150), r 58: EAGLE north, then clockwise
local H = { { 0, -208 }, { 55, -168 }, { 34, -103 }, { -34, -103 }, { -55, -168 } }
return {
  kind = "room",
  id = "plus:e6_cave",
  base = "M2_houseA_1F",
  title = "HIGHMESA - THE SINGING CAVE",
  -- 1 = in from the WINDWARD CAMP (the mouth, south)
  entries = { { 0, 0, 300, 180 } },   -- rayquaza3: the mouth moved 100 u south (a tunnel in from the camp: no straight apron in frame)
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -210, z0 = -270, x1 = 210, z1 = 340,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SLAB },
    plates = { { -60, -210, 60, -90, 0.55 } },                       -- the heart's old paving
    clear = { 0.04, 0.03, 0.035 },
    light = { amb = { 0.5, 0.44, 0.42 }, inf = { { 0.25, 0.85, 0.45, 0.62, 0.55, 0.52 } },
      pts = { { 0, 50, 196, 1.0, 0.85, 0.6, k = { 1, 0.003, 0.00006 } }, { -150, 36, 60, 0.95, 0.75, 0.5, k = { 1, 0.004, 0.0001 } },
        { 150, 36, 20, 0.95, 0.75, 0.5, k = { 1, 0.004, 0.0001 } }, { 0, 70, -150, 0.85, 0.8, 1.0, k = { 1, 0.003, 0.00005 } },
        { -150, 36, -130, 0.95, 0.75, 0.5, k = { 1, 0.004, 0.0001 } }, { 60, 40, 80, 0.9, 0.7, 0.5, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.06, 0.045, 0.05 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -190, z = 170, r = 12, h = 14 }, { x = 190, z = 160, r = 12, h = 14 }, { x = 100, z = -60, r = 9, h = 10 }, { x = -100, z = -40, r = 9, h = 10 } },
    },
    polish = {
      faces = { inset = 5, peaks = 22, tint = { 200, 150, 124 } }, scree = { n = 1.8, r = 6, h = 5 },
      patches = { { x = 0, z = 140, r = 50, s = "ash", tint = { 158, 124, 100 } }, { x = 60, z = 70, r = 40, s = "ash", tint = { 150, 118, 96 } } },
    },
  },
  -- the room shape standard (23): the walkable plan; the rock round it is sculpted
  shape = {
    cell = 8, fill = "rock", tall = 80, low = 14, seed = 261, run = 30,
    paths = {
      { pts = { { 0, 340 }, { 8, 290 }, { -10, 240 }, { -6, 190 }, { 8, 140 }, { 0, 110 } }, w = { 56, 64, 84, 130, 110, 80 } },                                -- the south bay under the mouth
      { pts = { { 0, 110 }, { 50, 70 }, { 30, 10 }, { -30, -40 }, { 0, -80 } }, w = { 70, 64, 60, 60, 70 } },              -- the winding passage north
      { pts = { { 10, 100 }, { -80, 70 }, { -150, 60 } }, w = { 50, 56, 64 } },                                             -- the west alcove (the EAGLE stone)
      { pts = { { 40, 30 }, { 100, 24 }, { 156, 20 } }, w = { 50, 54, 62 } },                                               -- the east alcove (the STAG stone)
      { pts = { { -46, -150 }, { -110, -150 }, { -156, -130 } }, w = { 48, 52, 60 } },                                      -- the north-west alcove (the OWL stone), off the heart
      { pts = { { 50, 80 }, { 110, 110 } }, w = { 46, 56 } },                                                               -- the digger's survey camp
    },
    discs = { { 0, -150, 88 }, { -150, 60, 34 }, { 156, 20, 34 }, { -156, -130, 34 }, { 116, 112, 30 }, { -60, 190, 30 }, { 70, 186, 30 } },
    pillars = { { -110, 10, 11 }, { 110, -100, 10 } },
  },
  look = {
    cam = { dist = 260, pitch = 0.8 },
    cave = {
      pts = { { -210, 336 }, { -210, 60 }, { -210, -120 }, { -200, -230 }, { -160, -268 }, { -50, -270 }, { 50, -270 }, { 160, -268 },
        { 200, -230 }, { 210, -120 }, { 210, 60 }, { 210, 336 } },
      h = 220, over = 12, amp = 16, scale = 30, foot = 4, tile = 46, seed = 263, drips = 6,
      tex = ROCK, crownTex = ROCK, crown = 230, tint = { 196, 140, 118 }, topDark = 0.85,
      lip = { pts = { { -220, -26 }, { 26, 220 } }, z = 330, h = 6, r = 8 },
      apron = { z = 328, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -196, 160, 12, 8, s = 3.2 }, { 196, 150, 12, 8, s = 3.2 }, { -120, -230, 10, 7, s = 3 }, { 130, -220, 10, 7, s = 3 } },
    pools = { { 0, 190, 50, c = { 1.0, 0.85, 0.6 }, a = 0.25 }, { -150, 60, 34, c = { 1.0, 0.8, 0.5 }, a = 0.22 }, { 156, 20, 34, c = { 1.0, 0.8, 0.5 }, a = 0.22 },
      { -156, -130, 34, c = { 1.0, 0.8, 0.5 }, a = 0.22 }, { 0, -150, 70, c = { 0.75, 0.82, 1.0 }, a = 0.18, when = QUIET },
      { 0, -150, 80, c = { 1.0, 0.9, 0.55 }, a = 0.26, when = SONG }, { 116, 112, 30, c = { 1.0, 0.75, 0.45 }, a = 0.2 } },
    dust = { rate = 10, x0 = -190, z0 = -250, x1 = 190, z1 = 220, h = 40, c = { 0.95, 0.88, 0.8 }, a = 0.3, wind = 6 },
    mist = { { 0, -150, 70, y = 2, c = { 0.8, 0.85, 1.0 }, a = 0.1, rise = 6, top = 90 } },
    glows = {
      -- a singing mouth breathes a pale gust of light (the organ's state, SpireField flags e6.sing<i>)
      { H[1][1], 14, H[1][2], 12, c = { 0.8, 0.9, 1.0 }, a = 0.55, pulse = 3, when = S[1] },
      { H[2][1], 14, H[2][2], 12, c = { 0.8, 0.9, 1.0 }, a = 0.55, pulse = 3, when = S[2] },
      { H[3][1], 14, H[3][2], 12, c = { 0.8, 0.9, 1.0 }, a = 0.55, pulse = 3, when = S[3] },
      { H[4][1], 14, H[4][2], 12, c = { 0.8, 0.9, 1.0 }, a = 0.55, pulse = 3, when = S[4] },
      { H[5][1], 14, H[5][2], 12, c = { 0.8, 0.9, 1.0 }, a = 0.55, pulse = 3, when = S[5] },
      { 0, 40, -150, 40, c = { 1.0, 0.85, 0.45 }, a = 0.4, pulse = 1.2, when = SONG },
    },
    grade = { 0.16, 0.08, 0.08, 0.05, vignette = 0.42, vr = 0.03, vg = 0.015, vb = 0.02 },
  },
  -- a spire record (SpireField / LavaCam: the camera never enters the rock); nothing of the Spire is drawn here
  spire = { organ = true },
  obstacles = {
    { id = "e6_cave_board", kind = "sign", x = -50, y = 0, z = 160, f = 0, look = "e6.cave_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e6_nell", char = 41, x = 70, y = 0, z = 80, f = 270, trainer = "e6.nell", sight = 60, name = "e6.nell_name" },
    { id = "e6_orwin2", char = 14, x = -66, y = 0, z = -140, f = 90, talk = "e6.talk_orwin_cave", name = "e6.orwin_name" },
    { id = "e6_haldis2", char = 12, x = 66, y = 0, z = -144, f = 270, name = "e6.haldis_name", when = { flag = "e6.council" } },
    { id = "e6_ivra2", char = 53, x = 58, y = 0, z = -108, f = 240, name = "e6.ivra_name", when = { flag = "e6.council" } },
  },
  triggers = {
    { id = "e6_cave_in", x = 0, y = 0, z = 250, w = 80, d = 12, script = "e6.cave_in", when = { flag = "e6.cave_scene", is = false } },
    { id = "e6_stone1_at", x = -150, y = 0, z = 60, w = 14, d = 14, script = "e6.stone1" },
    { id = "e6_stone2_at", x = 156, y = 0, z = 20, w = 14, d = 14, script = "e6.stone2" },
    { id = "e6_stone3_at", x = -156, y = 0, z = -130, w = 14, d = 14, script = "e6.stone3" },
    { id = "e6_hole1_at", x = 0, y = 0, z = -188, w = 12, d = 12, script = "e6.hole1", uxHint = "hand" },   -- Wes stands before the mouth (r 38; the mouth at r 58)
    { id = "e6_hole2_at", x = 36, y = 0, z = -162, w = 12, d = 12, script = "e6.hole2", uxHint = "hand" },   -- Wes stands before the mouth (r 38; the mouth at r 58)
    { id = "e6_hole3_at", x = 22, y = 0, z = -119, w = 12, d = 12, script = "e6.hole3", uxHint = "hand" },   -- Wes stands before the mouth (r 38; the mouth at r 58)
    { id = "e6_hole4_at", x = -22, y = 0, z = -119, w = 12, d = 12, script = "e6.hole4", uxHint = "hand" },   -- Wes stands before the mouth (r 38; the mouth at r 58)
    { id = "e6_hole5_at", x = -36, y = 0, z = -162, w = 12, d = 12, script = "e6.hole5", uxHint = "hand" },   -- Wes stands before the mouth (r 38; the mouth at r 58)
    { id = "e6_still_at", x = 0, y = 0, z = -150, w = 8, d = 8, script = "e6.still", uxHint = "hand" },
    { id = "e6_cave_rest", x = 110, y = 0, z = 116, w = 10, d = 10, script = "e6.rest" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = 40, y = 0, z = 294, f = 105, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -66, y = 0, z = 212, f = 75, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = 66, y = 0, z = 212, f = 165, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = 122, y = 0, z = 276, f = 135, scale = 0.76, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 119, y = 0, z = 230, f = 90, scale = 1.15, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = -70, y = 0, z = 181, f = 15, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- THE HEART: the five stoppered mouths (wind-worn stone stubs), the STILL STONE, ruin columns
    { id = "e6_hole1", piece = "desert.rock_stack", x = H[1][1], y = 0, z = H[1][2] - 6, f = 0, scale = 0.55, solid = false },
    { id = "e6_hole2", piece = "desert.rock_stack", x = H[2][1] + 6, y = 0, z = H[2][2] - 2, f = 72, scale = 0.55, solid = false },
    { id = "e6_hole3", piece = "desert.rock_stack", x = H[3][1] + 4, y = 0, z = H[3][2] + 6, f = 144, scale = 0.55, solid = false },
    { id = "e6_hole4", piece = "desert.rock_stack", x = H[4][1] - 4, y = 0, z = H[4][2] + 6, f = 216, scale = 0.55, solid = false },
    { id = "e6_hole5", piece = "desert.rock_stack", x = H[5][1] - 6, y = 0, z = H[5][2] - 2, f = 288, scale = 0.55, solid = false },
    { id = "e6_still", piece = "desert.rock_flat_b", x = 0, y = 0, z = -156, f = 0, scale = 0.5, solid = false },
    { id = "e6_heart_col1", piece = "original3.ruin_column", x = -80, y = 0, z = -200, f = 0, scale = 0.9 },
    { id = "e6_heart_col2", piece = "original3.ruin_column", x = 80, y = 0, z = -206, f = 40, scale = 0.8 },
    { id = "e6_heart_lamp1", piece = "lights.barrel_lantern", x = -70, y = 0, z = -110, f = 0, solid = false },
    { id = "e6_heart_lamp2", piece = "lights.barrel_lantern", x = 72, y = 0, z = -116, f = 0, solid = false },
    -- the LISTENING STONES in their alcoves (carved slabs), a lamp each
    { id = "e6_stone1", piece = "desert.rock_flat_b", x = -170, y = 0, z = 60, f = 90, scale = 0.6, solid = false },
    { id = "e6_stone2", piece = "desert.rock_flat_b", x = 176, y = 0, z = 20, f = 270, scale = 0.6, solid = false },
    { id = "e6_stone3", piece = "desert.rock_flat_b", x = -176, y = 0, z = -130, f = 90, scale = 0.6, solid = false },
    { id = "e6_alc_lamp1", piece = "lights.barrel_lantern", x = -150, y = 0, z = 84, f = 0, solid = false },
    { id = "e6_alc_lamp2", piece = "lights.barrel_lantern", x = 156, y = 0, z = 44, f = 0, solid = false },
    { id = "e6_alc_lamp3", piece = "lights.barrel_lantern", x = -150, y = 0, z = -106, f = 0, solid = false },
    -- the mouth's bay: the nomads' rope rail, lanterns
    { id = "e6_cave_mouth_lamp", piece = "lights.barrel_lantern", x = -36, y = 0, z = 216, f = 0, solid = false },
    { id = "e6_mouth_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 216, f = 0, solid = false },
    { id = "e6_mouth_rope", piece = "original2.rope_coil", x = 40, y = 0, z = 160, f = 0, solid = false },
    -- the CREW DIGGER's survey camp: crates, a drum, a lamp, a tripod of girders
    { id = "e6_dig_crates", piece = "under.crate_stack", x = 130, y = 0, z = 126, f = 90, scale = 0.55 },
    { id = "e6_dig_drum", piece = "under.barrel", x = 96, y = 0, z = 130, f = 0, scale = 0.7, solid = false },
    { id = "e6_dig_lamp", noSeat = true, piece = "lights.red_light_bar", x = 120, y = 30, z = 96, f = 270, solid = false },
    { id = "e6_dig_box", piece = "cipher_lab.metal_crate", x = 134, y = 0, z = 92, f = 30, scale = 0.6 },
  },
  finds = {
    { id = "e6_cave_f1", x = 170, z = 40, item = 25, n = 1 },                  -- MAX REVIVE in the east alcove
    { id = "e6_cave_f2", x = -170, z = -150, item = 110, n = 1, hidden = true }, -- NUGGET in the north-west alcove (hidden)
  },
  doors = {
    { id = "to_camp", x = 0, y = 0, z = 332, r = 10, to = { room = "plus:e6_camp", entry = 2 } },
  },
}
