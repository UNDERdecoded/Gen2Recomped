-- COLOSSEUM+ LEGENDS round 1 room "plus:lq01_ice1": FROSTVEIN HOLLOW, the UPPER SLIDE - the first of three ice caverns
-- (COLOSSEUM_PLUS.md 9 #25, LQ01). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY REFERENCE: Mt. Battle's
-- cavern rock (D2_magma_1's grey rock sheet) for floor, walls and cliff faces, its steel station plate for the WEATHER
-- UNIT's landing, Mt. Battle's grey dust tinted to frost; a cold blue light; the round-11 ICE SHEET (hm/HmGym11 `ice`).
-- The game's interior rule (16.4a): the south side is the low cut wall with the doorway and the dark porch.
-- The PUZZLE: Wes slides the way he sets off until a rock or the wall stops him; the only way off the north side is the
-- gap in the ice wall (x 60..84) - straight north from the lobby always hits a rock first (tests/colosseum_legends1_test
-- solves it on the room's own collision). On the north LANDING: the first frozen COOLING PIPE (its valve shuts the line),
-- the way on (north) and a WEATHER UNIT crate.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local FROST = { 230, 240, 255 }
return {
  kind = "room",
  id = "plus:lq01_ice1",
  base = "M1_houseA_1F",
  title = "FROSTVEIN HOLLOW",
  -- 1 = from the trail (the porch); 2 = back from the PIPE GALLERY (the landing)
  entries = { { 0, 0, 176, 180 }, { 72, 0, -180, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "cave", x0 = -140, z0 = -210, x1 = 140, z1 = 190,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polishD: the south doorway marked (posts, mat, daylight - polish/PolishExit)
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    polish = { faces = { inset = 4, peaks = 12, minH = 20, tint = { 168, 178, 196 } }, scree = { n = 3, r = 6, h = 5 } }, -- legends r2: rock skins, not flat boxes
    walls = {
      { -140, -100, -100, 100, 50 }, { 100, -100, 140, 100, 50 },          -- the ice's sides
      { -140, -110, 60, -100, 50 }, { 84, -110, 140, -100, 50 },           -- the ice wall north, one gap (x 60..84)
      { -10, -40, 10, -20, 14 },                                           -- rock 1 (centre)
      { 54, -100, 64, -86, 14 },                                           -- rock 2 (by the gap)
      { -74, 30, -54, 50, 14 },                                            -- rock 3 (west)
      { 30, 60, 46, 76, 14 },                                              -- rock 4 (east)
      { 58, -8, 80, 8, 14 },                                               -- rock 5 (below the gap)
    },
    plates = { { 40, -200, 140, -150, 0.6 } },
    clear = { 0.03, 0.05, 0.08 },
    light = { amb = { 0.44, 0.52, 0.66 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.6, 0.78 } },
      pts = { { 0, 30, 0, 0.5, 0.7, 1.0, k = { 1, 0.004, 0.00012 } }, { 72, 24, -170, 0.8, 0.8, 0.9, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      cliffs = { surface = "rock" },
      mouths = { { x0 = 58, x1 = 86, y = 0, h = 26, z = -210, depth = 20 } },
      lumps = { { x = -128, z = 170, r = 12, h = 8 }, { x = 128, z = 160, r = 12, h = 9 }, { x = -128, z = -196, r = 12, h = 8 } },
    },
  },
  fx = {
    vents = { { -120, 0, -150, dark = true }, { 120, 0, 140, dark = true } },   -- cold vapour hanging in the cavern
    haze = { 0.7, 0.82, 1.0, 0.06 },
  },
  -- legends r2: the COLD LOOK (legends/LegendLook): a glossy ice sheet with soft rims in place of the flat box, frost
  -- decals, drifts in the corners, icicles under the ice wall and the roof, crystal clusters, mist, glints, a cold grade
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 116, 14, 18, 14, 127, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { 3, 125, 14, 9, 183, kind = "blot", c = { 150, 170, 196 }, a = 0.33 },
      { 21, 74, 15, 11, 120, kind = "blot", c = { 150, 170, 196 }, a = 0.33 },
      { -27, -129, 15, 10, 253, kind = "pebbles", c = { 150, 170, 196 }, a = 0.31 },
      { 33, 162, 15, 13, 184, kind = "pebbles", c = { 150, 170, 196 }, a = 0.30 },
      { 77, 30, 13, 9, 5, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -92, -6, 17, 14, 224, kind = "blot", c = { 150, 170, 196 }, a = 0.39 },
      { 52, -75, 15, 11, 173, kind = "pebbles", c = { 150, 170, 196 }, a = 0.41 },
      { 41, 85, 13, 11, 154, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { -103, 140, 17, 13, 178, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { -67, 10, 10, 7, 85, kind = "pebbles", c = { 150, 170, 196 }, a = 0.33 },
      { -47, 1, 13, 11, 127, kind = "blot", c = { 150, 170, 196 }, a = 0.29 },
      { 73, 32, 9, 7, 91, kind = "pebbles", c = { 150, 170, 196 }, a = 0.32 },
      { 92, -38, 15, 13, 202, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { 89, -21, 11, 8, 35, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { -30, -169, 18, 15, 95, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { 104, -153, 17, 17, 68, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { 101, -127, 16, 16, 198, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { 27, 47, 11, 7, 128, kind = "pebbles", c = { 150, 170, 196 }, a = 0.30 },
      { -103, -66, 14, 10, 160, kind = "pebbles", c = { 150, 170, 196 }, a = 0.30 },
      { -114, 54, 17, 15, 220, kind = "blot", c = { 150, 170, 196 }, a = 0.36 },
      { 7, -6, 13, 8, 321, kind = "pebbles", c = { 150, 170, 196 }, a = 0.37 },
      { -63, -36, 9, 5, 119, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { -99, 164, 12, 10, 349, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { -48, -186, 15, 12, 238, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { -65, -47, 7, 5, 344, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { 111, 109, 11, 8, 273, kind = "pebbles", c = { 150, 170, 196 }, a = 0.31 },
      { -53, -87, 17, 14, 12, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { 95, -23, 8, 6, 77, kind = "blot", c = { 150, 170, 196 }, a = 0.39 },
      { 87, -27, 16, 13, 175, kind = "pebbles", c = { 150, 170, 196 }, a = 0.38 },
      { 27, 135, 10, 7, 216, kind = "blot", c = { 150, 170, 196 }, a = 0.35 } },
    pools = { { 100, -186, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 0, 34, c = { 0.50, 0.70, 1.00 }, a = 0.22 }, { 72, -170, 34, c = { 0.80, 0.80, 0.90 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    rocks = { { 0, -30, 16.1, 19, snow = true }, { 59, -93, 10.6, 19, snow = true }, { -64, 40, 16.1, 19, snow = true }, { 38, 68, 13.3, 19, snow = true }, { 69, 0, 15.6, 19, snow = true }, { -126, 128, 16, 34, lean = 0.2 }, { 128, 118, 14, 30, lean = -0.2 }, { -128, -194, 18, 40 }, { 130, -198, 17, 38 }, { -132, 40, 9, 16, snow = true }, { 132, 10, 8, 14, snow = true }, { -118, -132, 7, 9 }, { 110, -186, 6, 8 } }, -- the stoppers and the cavern's formations in its own rock
    hideIce = true,
    ice = { { -100, -100, 100, 100, r = 26, soft = 7 } },
    frost = { { 0, 150, 46, 0.55 }, { -40, 120, 30, 0.4 }, { 72, -175, 40, 0.5 }, { -110, -150, 30, 0.45 }, { 110, -160, 30, 0.45 },
              { -118, 120, 26, 0.5 }, { 118, 100, 24, 0.45 }, { 0, -125, 34, 0.4 }, { -120, 0, 22, 0.35 }, { 120, -40, 22, 0.35 } },
    drifts = { { -124, 172, 16, 12, 7 }, { 126, 166, 15, 12, 8 }, { -126, -194, 16, 13, 8 }, { 124, -196, 17, 12, 7 }, { -60, -192, 14, 9, 5 } },
    icicles = { { -140, -100.5, 60, -100.5, 50, 16, 9 }, { 84, -100.5, 140, -100.5, 50, 9, 9 },
                { -140, -211, 140, -211, 64, 28, 14 }, { -99.5, -96, -99.5, 96, 50, 14, 8 }, { 99.5, -96, 99.5, 96, 50, 14, 8 } },
    crystals = { { -122, -130, 14 }, { 124, -128, 12 }, { -126, 66, 11, n = 4 }, { 126, 40, 13 }, { -72, -196, 9, n = 4 } },
    roof = { -140, -210, 140, 190, 80, 36, droop = 18, openSouth = 60 },
    mist = { { 0, -165, 70 }, { -100, 150, 40 }, { 100, 150, 40 } },
    sparkle = 7,
    glows = { { 72, 18, -160, 22, c = { 0.45, 0.72, 1.0 }, a = 0.28, pulse = 1.2 } },
    grade = { 0.5, 0.72, 1.0, 0.07, vignette = 0.7 },
  },
  -- polishD2 shape (doc 23, no box rooms): the lobby and the landing carved as cavern chambers in sculpted rock round
  -- everything that stands there (plus/lava/LavaShape -> polish/PolishShape); the ICE GRID is one cell-aligned open rect
  -- (x -100..100, z -114..102 on the 8 u raster from x0 / z0): the slide walls / stoppers stay the ground's own `walls`
  shape = {
    cell = 8, fill = "rock", tall = 64, low = 12, seed = 731, run = 30, region = { -140, -210, 140, 162 },   -- (the camera band by the south kerb stays clear)
    open = { { -100, -114, 100, 102 }, { -100, 102, 100, 126 } },   -- (the ice + the lobby band it slides out onto)
    discs = { { 0, 150, 60 }, { -78, 146, 40 }, { 78, 146, 40 }, { 0, 182, 30 }, { 0, -162, 52 }, { 72, -174, 48 }, { 0, 206, 22 }, { 72, -198, 22 }, { 0, 188, 24 }, { 72, -150, 24 }, { -45, -162, 20 }, { -83, -194, 20 }, { -60, -197, 20 }, { -39, -197, 20 }, { 1, -189, 20 }, { -108, 173, 20 }, { 43, 168, 20 }, { 91, 167, 20 }, { 120, -160, 20 }, { 40, -190, 20 }, { -110, -160, 20 }, { 100, -190, 20 }, { -120, -190, 18 }, { -40, 140, 24 } },
  },
  doors = {
    { id = "hollow_out", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:lq01_trail", entry = 2 } },
    { id = "to_ice2", x = 72, y = 0, z = -204, r = 10, to = { room = "plus:lq01_ice2", entry = 1 } },
  },
  zones = { { id = "ice1_wild", x = 0, y = 0, z = 150, w = 240, d = 50, h = 40, table = "dex_areas.frostvein_floor", rate = 0.04 } },
  triggers = {
    { id = "hollow", x = 0, y = 0, z = 188, w = 40, d = 16, script = "lq01.hollow" },
    { id = "pipe1", x = 72, y = 0, z = -150, w = 60, d = 30, script = "lq01.pipe1" },
  },
  obstacles = {
    { id = "ice1", kind = "ice", x = 0, y = 0, z = 0, w = 200, d = 200 },
    { id = "ice1_sign", kind = "sign", x = -40, y = 0, z = 140, f = 0, look = "lq01.ice_sign", color = { 190, 220, 245 }, piece = "original3.signpost_old" }, -- legends r2: the disc signpost
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = -40, y = 0, z = 171, f = 75, scale = 0.86, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = 68, y = 0, z = 174, f = 75, scale = 0.65, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -68, y = 0, z = 174, f = 315, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = -87, y = 0, z = 108, f = 285, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = -101, y = 0, z = 133, f = 255, scale = 0.70, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = 87, y = 0, z = 108, f = 285, scale = 0.53, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "l11_1", piece = "cipher_lab.floor_clamp", x = -45, y = 0, z = -162, f = 135, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    -- polishD (removed) { id = "l11_2", piece = "mt_battle.bush_c", x = -33, y = 0, z = -163, f = 31, scale = 0.80 }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = -83, y = 0, z = -194, f = 52, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_4", piece = "cipher_lab.floor_clamp", x = -60, y = 0, z = -197, f = 52, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_5", piece = "under.metal_box", x = -39, y = 0, z = -197, f = 158, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_6", piece = "cipher_lab.floor_clamp", x = 1, y = 0, z = -189, f = 108, scale = 0.8 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_7", piece = "under.metal_box", x = -108, y = 0, z = 173, f = 79, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_8", piece = "cipher_lab.floor_clamp", x = 43, y = 0, z = 168, f = 45, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_9", piece = "under.metal_box", x = 91, y = 0, z = 167, f = 72, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "i1_pipes", piece = "cipher_lab.machine_pipes", x = 120, y = 0, z = -160, f = 270 },
    { id = "i1_post", piece = "cipher_lab.pipe_post_a", x = 40, y = 0, z = -190, f = 0 },
    { id = "i1_crate", piece = "cipher_lab.metal_crate", x = -110, y = 0, z = -160, f = 20 },
    { id = "i1_lamp", piece = "lights.barrel_lantern", x = 100, y = 0, z = -190, f = 0 },
  },
  finds = {
    { id = "ice1_f1", x = -120, z = -190, item = 16, n = 2, hidden = true },   -- ICE HEAL x2 (the disc's row 16)
  },
}
