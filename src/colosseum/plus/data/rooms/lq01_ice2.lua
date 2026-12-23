-- COLOSSEUM+ LEGENDS round 1 room "plus:lq01_ice2": FROSTVEIN HOLLOW, the PIPE GALLERY - the second of three ice caverns
-- (COLOSSEUM_PLUS.md 9 #25, LQ01). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY REFERENCE: Mt. Battle's
-- cavern rock (D2_magma_1's grey rock sheet) for floor, walls and cliff faces, its steel station plate for the WEATHER
-- UNIT's landing, Mt. Battle's grey dust tinted to frost; a cold blue light; the round-11 ICE SHEET (hm/HmGym11 `ice`).
-- The game's interior rule (16.4a): the south side is the low cut wall with the doorway and the dark porch.
-- The PUZZLE: Wes slides the way he sets off until a rock or the wall stops him; the only way off the north side is the
-- gap in the ice wall (x -84..-60) - straight north from the lobby always hits a rock first (tests/colosseum_legends1_test
-- solves it on the room's own collision). On the north LANDING: the second frozen COOLING PIPE (its valve sealed in ice: the FIRE type-puzzle TODO) (its valve shuts the line),
-- the way on (north) and a WEATHER UNIT crate.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local FROST = { 230, 240, 255 }
return {
  kind = "room",
  id = "plus:lq01_ice2",
  base = "M1_houseA_1F",
  title = "FROSTVEIN HOLLOW",
  -- 1 = from the trail (the porch); 2 = back from the PIPE GALLERY (the landing)
  entries = { { 0, 0, 176, 180 }, { -72, 0, -180, 0 } },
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
      { -140, -110, -84, -100, 50 }, { -60, -110, 140, -100, 50 },         -- the ice wall north, one gap (x -84..-60)
      { -10, -40, 10, -20, 14 },                                           -- rock 1 (centre)
      { -64, -100, -54, -86, 14 },                                         -- rock 2 (by the gap)
      { 54, 30, 74, 50, 14 },                                              -- rock 3 (east)
      { -46, 60, -30, 76, 14 },                                            -- rock 4 (west)
      { -80, -8, -58, 8, 14 },                                             -- rock 5 (below the gap)
      { 12, -80, 40, -64, 14 },                                            -- rock 7 (the gallery's pillar)
    },
    plates = { { -140, -200, -40, -150, 0.6 } },
    clear = { 0.03, 0.05, 0.08 },
    light = { amb = { 0.44, 0.52, 0.66 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.6, 0.78 } },
      pts = { { 0, 30, 0, 0.5, 0.7, 1.0, k = { 1, 0.004, 0.00012 } }, { -72, 24, -170, 0.8, 0.8, 0.9, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      cliffs = { surface = "rock" },
      mouths = { { x0 = -86, x1 = -58, y = 0, h = 26, z = -210, depth = 20 } },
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
      { -30, -46, 9, 9, 313, kind = "pebbles", c = { 150, 170, 196 }, a = 0.30 },
      { -18, -89, 15, 11, 355, kind = "pebbles", c = { 150, 170, 196 }, a = 0.35 },
      { -53, 107, 10, 8, 71, kind = "pebbles", c = { 150, 170, 196 }, a = 0.29 },
      { 85, 131, 14, 14, 135, kind = "pebbles", c = { 150, 170, 196 }, a = 0.37 },
      { -37, -9, 12, 10, 131, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { 76, -76, 8, 6, 337, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { 70, 101, 13, 9, 38, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { 105, 5, 9, 6, 0, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { 108, -156, 9, 8, 313, kind = "pebbles", c = { 150, 170, 196 }, a = 0.32 },
      { 61, 9, 16, 10, 38, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { -48, 101, 10, 7, 135, kind = "pebbles", c = { 150, 170, 196 }, a = 0.39 },
      { 49, -175, 8, 7, 356, kind = "pebbles", c = { 150, 170, 196 }, a = 0.28 },
      { 115, 138, 16, 11, 229, kind = "pebbles", c = { 150, 170, 196 }, a = 0.42 },
      { 7, 30, 11, 8, 332, kind = "pebbles", c = { 150, 170, 196 }, a = 0.42 },
      { -103, 158, 14, 11, 239, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { 41, 36, 13, 11, 278, kind = "pebbles", c = { 150, 170, 196 }, a = 0.28 },
      { 118, -28, 12, 11, 236, kind = "pebbles", c = { 150, 170, 196 }, a = 0.29 },
      { 55, -30, 12, 9, 9, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { -89, 113, 7, 6, 27, kind = "blot", c = { 150, 170, 196 }, a = 0.29 },
      { -87, -144, 10, 8, 53, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { 25, -145, 10, 8, 325, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { 56, 51, 10, 9, 185, kind = "pebbles", c = { 150, 170, 196 }, a = 0.29 },
      { 89, 27, 13, 9, 154, kind = "blot", c = { 150, 170, 196 }, a = 0.35 },
      { 71, -128, 8, 5, 289, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { -37, 165, 14, 9, 172, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { 83, -8, 11, 10, 160, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { -103, 60, 8, 8, 283, kind = "pebbles", c = { 150, 170, 196 }, a = 0.39 },
      { 112, -128, 16, 11, 26, kind = "pebbles", c = { 150, 170, 196 }, a = 0.29 },
      { -86, -144, 18, 15, 201, kind = "blot", c = { 150, 170, 196 }, a = 0.37 },
      { 45, -126, 10, 10, 348, kind = "pebbles", c = { 150, 170, 196 }, a = 0.41 },
      { -25, 5, 8, 6, 81, kind = "pebbles", c = { 150, 170, 196 }, a = 0.36 } },
    pools = { { -100, -186, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 0, 34, c = { 0.50, 0.70, 1.00 }, a = 0.22 }, { -72, -170, 34, c = { 0.80, 0.80, 0.90 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    rocks = { { 0, -30, 16.1, 19, snow = true }, { -59, -93, 10.6, 19, snow = true }, { 64, 40, 16.1, 19, snow = true }, { -38, 68, 13.3, 19, snow = true }, { -69, 0, 15.6, 19, snow = true }, { 26, -72, 18.1, 19, snow = true }, { -126, 128, 16, 34, lean = 0.2 }, { 128, 118, 14, 30, lean = -0.2 }, { -128, -194, 18, 40 }, { 130, -198, 17, 38 }, { -132, 40, 9, 16, snow = true }, { 132, 10, 8, 14, snow = true }, { -118, -132, 7, 9 }, { 110, -186, 6, 8 } }, -- the stoppers and the cavern's formations in its own rock
    hideIce = true,
    ice = { { -100, -100, 100, 100, r = 26, soft = 7 } },
    frost = { { 0, 150, 46, 0.55 }, { -40, 120, 30, 0.4 }, { -72, -175, 40, 0.5 }, { -110, -150, 30, 0.45 }, { 110, -160, 30, 0.45 },
              { -118, 120, 26, 0.5 }, { 118, 100, 24, 0.45 }, { 0, -125, 34, 0.4 }, { -120, 0, 22, 0.35 }, { 120, -40, 22, 0.35 } },
    drifts = { { -124, 172, 16, 12, 7 }, { 126, 166, 15, 12, 8 }, { -126, -194, 16, 13, 8 }, { 124, -196, 17, 12, 7 }, { -60, -192, 14, 9, 5 } },
    icicles = { { -140, -100.5, -84, -100.5, 50, 16, 9 }, { -60, -100.5, 140, -100.5, 50, 9, 9 },
                { -140, -211, 140, -211, 64, 28, 14 }, { -99.5, -96, -99.5, 96, 50, 14, 8 }, { 99.5, -96, 99.5, 96, 50, 14, 8 } },
    crystals = { { -122, -130, 14 }, { 124, -128, 12 }, { -126, 66, 11, n = 4 }, { 126, 40, 13 }, { 72, -196, 9, n = 4 } },
    roof = { -140, -210, 140, 190, 80, 36, droop = 18, openSouth = 60 },
    mist = { { 0, -165, 70 }, { -100, 150, 40 }, { 100, 150, 40 } },
    sparkle = 7,
    glows = { { -72, 18, -160, 22, c = { 0.45, 0.72, 1.0 }, a = 0.28, pulse = 1.2 } },
    grade = { 0.5, 0.72, 1.0, 0.07, vignette = 0.7 },
  },
  -- polishD2 shape (doc 23, no box rooms): the lobby and the landing carved as cavern chambers in sculpted rock round
  -- everything that stands there (plus/lava/LavaShape -> polish/PolishShape); the ICE GRID is one cell-aligned open rect
  -- (x -100..100, z -114..102 on the 8 u raster from x0 / z0): the slide walls / stoppers stay the ground's own `walls`
  shape = {
    cell = 8, fill = "rock", tall = 64, low = 12, seed = 732, run = 30, region = { -140, -210, 140, 162 },   -- (the camera band by the south kerb stays clear)
    open = { { -100, -114, 100, 102 }, { -100, 102, 100, 126 } },   -- (the ice + the lobby band it slides out onto)
    discs = { { 0, 150, 60 }, { -78, 146, 40 }, { 78, 146, 40 }, { 0, 182, 30 }, { 0, -162, 52 }, { -72, -174, 48 }, { 0, 206, 22 }, { -72, -198, 22 }, { -72, -150, 24 }, { 59, -171, 20 }, { 110, -134, 20 }, { 88, -136, 20 }, { 9, -185, 20 }, { 13, -192, 20 }, { 77, -184, 20 }, { -103, 167, 20 }, { -60, 171, 20 }, { 35, 171, 20 }, { 93, 170, 20 }, { -120, -160, 20 }, { -40, -190, 20 }, { 110, -170, 20 }, { -100, -190, 20 }, { -20, -150, 22 }, { 120, -196, 18 }, { -96, -172, 24 }, { -40, 140, 24 } },
  },
  doors = {
    { id = "back_ice1", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:lq01_ice1", entry = 2 } },
    { id = "to_ice3", x = -72, y = 0, z = -204, r = 10, to = { room = "plus:lq01_ice3", entry = 1 } },
  },
  zones = { { id = "ice2_wild", x = 0, y = 0, z = 150, w = 240, d = 50, h = 40, table = "dex_areas.frostvein_floor", rate = 0.04 } },
  triggers = {
    { id = "pipe2", x = -72, y = 0, z = -150, w = 60, d = 30, script = "lq01.pipe2" },
  },
  obstacles = {
    { id = "seal2", kind = "type", thing = "ice_wall", x = -96, y = 0, z = -172, f = 0, w = 26, d = 12, h = 22, flag = "lq01.seal2", look = "lq01.tp_seal" }, -- legends r2: FIRE type puzzle (the valve's ice block)
    { id = "ice2", kind = "ice", x = 0, y = 0, z = 0, w = 200, d = 200 },
    { id = "ice2_sign", kind = "sign", x = -40, y = 0, z = 140, f = 0, look = "lq01.ice_sign", color = { 190, 220, 245 }, piece = "original3.signpost_old" }, -- legends r2: the disc signpost
  },
  npcs = {
    { id = "lq01_grunt", char = 30, x = -20, y = 0, z = -150, f = 270, trainer = "lq01.grunt", sight = 50, name = "lq01.grunt_name" },
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = -40, y = 0, z = 171, f = 15, scale = 0.90, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = 53, y = 0, z = 166, f = 30, scale = 0.65, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -82, y = 0, z = 174, f = 135, scale = 0.75, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = -87, y = 0, z = 108, f = 150, scale = 0.59, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = -101, y = 0, z = 133, f = 330, scale = 0.99, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = 87, y = 0, z = 108, f = 60, scale = 0.64, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "l11_1", piece = "cipher_lab.floor_clamp", x = 59, y = 0, z = -171, f = 15, scale = 0.8 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    -- polishD (removed) { id = "l11_2", piece = "mt_battle.bush_c", x = 45, y = 0, z = -178, f = 342, scale = 0.80 }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = 110, y = 0, z = -134, f = 147, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    -- polishD (removed) { id = "l11_4", piece = "mt_battle.bush_c", x = 119, y = 0, z = -152, f = 149, scale = 0.79 }, -- l11gen
    { id = "l11_5", piece = "cipher_lab.floor_clamp", x = 88, y = 0, z = -136, f = 16, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_6", piece = "under.metal_box", x = 9, y = 0, z = -185, f = 172, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_7", piece = "cipher_lab.floor_clamp", x = 13, y = 0, z = -192, f = 188, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    -- polishD (removed) { id = "l11_8", piece = "mt_battle.bush_b", x = 98, y = 0, z = -182, f = 249, scale = 0.79 }, -- l11gen
    { id = "l11_9", piece = "under.metal_box", x = 77, y = 0, z = -184, f = 263, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_10", piece = "cipher_lab.floor_clamp", x = -103, y = 0, z = 167, f = 118, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_11", piece = "under.metal_box", x = -60, y = 0, z = 171, f = 49, scale = 0.6 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_12", piece = "cipher_lab.floor_clamp", x = 35, y = 0, z = 171, f = 330, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_13", piece = "under.metal_box", x = 93, y = 0, z = 170, f = 233, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "i2_pipes", piece = "cipher_lab.machine_pipes", x = -120, y = 0, z = -160, f = 90 },
    { id = "i2_post", piece = "cipher_lab.pipe_post_b", x = -40, y = 0, z = -190, f = 0 },
    { id = "i2_cyl", piece = "cipher_lab.steel_cylinders", x = 110, y = 0, z = -170, f = 0 },
    { id = "i2_lamp", piece = "lights.barrel_lantern", x = -100, y = 0, z = -190, f = 0 },
  },
  finds = {
    { id = "ice2_f1", x = 120, z = -196, item = 22, n = 2 },   -- SUPER POTION x2 (the disc's row 22)
  },
}
