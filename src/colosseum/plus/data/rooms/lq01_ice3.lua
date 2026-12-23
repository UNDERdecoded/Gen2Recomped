-- COLOSSEUM+ LEGENDS round 1 room "plus:lq01_ice3": FROSTVEIN HOLLOW, the DEEP SLIDE - the last of three ice caverns
-- (COLOSSEUM_PLUS.md 9 #25, LQ01). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY REFERENCE: Mt. Battle's
-- cavern rock (D2_magma_1's grey rock sheet) for floor, walls and cliff faces, its steel station plate for the WEATHER
-- UNIT's landing, Mt. Battle's grey dust tinted to frost; a cold blue light; the round-11 ICE SHEET (hm/HmGym11 `ice`).
-- The game's interior rule (16.4a): the south side is the low cut wall with the doorway and the dark porch.
-- The PUZZLE: Wes slides the way he sets off until a rock or the wall stops him; the only way off the north side is the
-- gap in the ice wall (x -12..12) - straight north from the lobby always hits a rock first (tests/colosseum_legends1_test
-- solves it on the room's own collision). On the north LANDING: the third frozen COOLING PIPE (its valve shuts the line),
-- the way on (north) and a WEATHER UNIT crate.
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local FROST = { 230, 240, 255 }
return {
  kind = "room",
  id = "plus:lq01_ice3",
  base = "M1_houseA_1F",
  title = "FROSTVEIN HOLLOW",
  -- 1 = from the trail (the porch); 2 = back from the PIPE GALLERY (the landing)
  entries = { { 0, 0, 176, 180 }, { 0, 0, -180, 0 } },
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
      { -140, -110, -12, -100, 50 }, { 12, -110, 140, -100, 50 },          -- the ice wall north, one gap (x -12..12)
      { -14, -8, 14, 8, 14 },                                              -- rock 1 (dead centre, below the gap)
      { -24, -100, -12, -86, 14 },                                         -- rock 2 (west of the gap)
      { -100, -50, -88, -36, 14 },                                         -- rock 3 (against the west side)
      { 40, -70, 56, -54, 14 },                                            -- rock 4
      { 70, 30, 86, 46, 14 },                                              -- rock 5
      { -60, 50, -44, 66, 14 },                                            -- rock 6
      { 88, -100, 100, -88, 14 },                                          -- rock 7 (the north-east corner)
      { -100, 20, -80, 36, 14 },                                           -- rock 9
    },
    plates = { { -50, -200, 50, -150, 0.6 } },
    clear = { 0.03, 0.05, 0.08 },
    light = { amb = { 0.44, 0.52, 0.66 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.6, 0.78 } },
      pts = { { 0, 30, 0, 0.5, 0.7, 1.0, k = { 1, 0.004, 0.00012 } }, { 0, 24, -170, 0.8, 0.8, 0.9, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      cliffs = { surface = "rock" },
      mouths = { { x0 = -14, x1 = 14, y = 0, h = 26, z = -210, depth = 20 } },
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
      { -103, 14, 9, 8, 31, kind = "pebbles", c = { 150, 170, 196 }, a = 0.37 },
      { 104, 2, 8, 8, 115, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { 38, 118, 13, 12, 123, kind = "pebbles", c = { 150, 170, 196 }, a = 0.36 },
      { 96, -39, 15, 12, 67, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { 47, 84, 16, 14, 136, kind = "blot", c = { 150, 170, 196 }, a = 0.30 },
      { 65, 128, 9, 7, 212, kind = "blot", c = { 150, 170, 196 }, a = 0.42 },
      { 54, -22, 14, 13, 178, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { 49, 79, 13, 9, 129, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -73, 142, 9, 5, 188, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { -44, -57, 14, 11, 354, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { -67, -38, 14, 10, 293, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { 87, -174, 17, 12, 355, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { 113, 62, 18, 17, 332, kind = "blot", c = { 150, 170, 196 }, a = 0.42 },
      { -47, 146, 8, 7, 6, kind = "blot", c = { 150, 170, 196 }, a = 0.29 },
      { 80, -144, 15, 13, 179, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { 68, 28, 14, 13, 9, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { 55, -135, 13, 10, 237, kind = "blot", c = { 150, 170, 196 }, a = 0.35 },
      { 104, -46, 17, 13, 263, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { -69, -183, 12, 9, 329, kind = "pebbles", c = { 150, 170, 196 }, a = 0.38 },
      { -87, -173, 10, 7, 310, kind = "pebbles", c = { 150, 170, 196 }, a = 0.33 },
      { -22, 155, 11, 9, 13, kind = "blot", c = { 150, 170, 196 }, a = 0.32 },
      { -43, -102, 9, 7, 259, kind = "pebbles", c = { 150, 170, 196 }, a = 0.39 },
      { 54, 84, 9, 9, 111, kind = "pebbles", c = { 150, 170, 196 }, a = 0.38 },
      { 9, -106, 15, 9, 257, kind = "blot", c = { 150, 170, 196 }, a = 0.39 },
      { 15, -174, 16, 14, 172, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { 100, 164, 17, 16, 351, kind = "blot", c = { 150, 170, 196 }, a = 0.38 },
      { 101, -95, 13, 10, 194, kind = "blot", c = { 150, 170, 196 }, a = 0.32 },
      { -61, 145, 17, 13, 141, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -109, 56, 10, 7, 257, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -67, 116, 13, 10, 153, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { 116, 136, 9, 6, 209, kind = "pebbles", c = { 150, 170, 196 }, a = 0.31 } },
    pools = { { 30, -146, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 0, 34, c = { 0.50, 0.70, 1.00 }, a = 0.22 }, { 0, -170, 34, c = { 0.80, 0.80, 0.90 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    rocks = { { 0, 0, 18.1, 19, snow = true }, { -18, -93, 11.2, 19, snow = true }, { -94, -43, 11.2, 19, snow = true }, { 48, -62, 13.3, 19, snow = true }, { 78, 38, 13.3, 19, snow = true }, { -52, 58, 13.3, 19, snow = true }, { 94, -94, 10.5, 19, snow = true }, { -90, 28, 14.8, 19, snow = true }, { -126, 128, 16, 34, lean = 0.2 }, { 128, 118, 14, 30, lean = -0.2 }, { -128, -194, 18, 40 }, { 130, -198, 17, 38 }, { -132, 40, 9, 16, snow = true }, { 132, 10, 8, 14, snow = true }, { -118, -132, 7, 9 }, { 110, -186, 6, 8 } }, -- the stoppers and the cavern's formations in its own rock
    hideIce = true,
    ice = { { -100, -100, 100, 100, r = 26, soft = 7 } },
    frost = { { 0, 150, 46, 0.55 }, { -40, 120, 30, 0.4 }, { 0, -175, 40, 0.5 }, { -110, -150, 30, 0.45 }, { 110, -160, 30, 0.45 },
              { -118, 120, 26, 0.5 }, { 118, 100, 24, 0.45 }, { 0, -125, 34, 0.4 }, { -120, 0, 22, 0.35 }, { 120, -40, 22, 0.35 } },
    drifts = { { -124, 172, 16, 12, 7 }, { 126, 166, 15, 12, 8 }, { -126, -194, 16, 13, 8 }, { 124, -196, 17, 12, 7 }, { -60, -192, 14, 9, 5 } },
    icicles = { { -140, -100.5, -12, -100.5, 50, 16, 9 }, { 12, -100.5, 140, -100.5, 50, 9, 9 },
                { -140, -211, 140, -211, 64, 28, 14 }, { -99.5, -96, -99.5, 96, 50, 14, 8 }, { 99.5, -96, 99.5, 96, 50, 14, 8 } },
    crystals = { { -122, -130, 14 }, { 124, -128, 12 }, { -126, 66, 11, n = 4 }, { 126, 40, 13 }, { 60, -196, 9, n = 4 } },
    roof = { -140, -210, 140, 190, 80, 36, droop = 18, openSouth = 60 },
    mist = { { 0, -165, 70 }, { -100, 150, 40 }, { 100, 150, 40 } },
    sparkle = 7,
    glows = { { 0, 18, -160, 22, c = { 0.45, 0.72, 1.0 }, a = 0.28, pulse = 1.2 } },
    grade = { 0.5, 0.72, 1.0, 0.07, vignette = 0.7 },
  },
  -- polishD2 shape (doc 23, no box rooms): the lobby and the landing carved as cavern chambers in sculpted rock round
  -- everything that stands there (plus/lava/LavaShape -> polish/PolishShape); the ICE GRID is one cell-aligned open rect
  -- (x -100..100, z -114..102 on the 8 u raster from x0 / z0): the slide walls / stoppers stay the ground's own `walls`
  shape = {
    cell = 8, fill = "rock", tall = 64, low = 12, seed = 733, run = 30, region = { -140, -210, 140, 162 },   -- (the camera band by the south kerb stays clear)
    open = { { -100, -114, 100, 102 }, { -100, 102, 100, 126 } },   -- (the ice + the lobby band it slides out onto)
    discs = { { 0, 150, 60 }, { -78, 146, 40 }, { 78, 146, 40 }, { 0, 182, 30 }, { 0, -162, 52 }, { 0, -174, 48 }, { 0, 206, 22 }, { 0, -198, 22 }, { 0, -150, 24 }, { -54, -166, 20 }, { 8, 127, 20 }, { 18, 131, 20 }, { 51, 131, 20 }, { -125, -121, 20 }, { -117, -131, 20 }, { -100, 173, 20 }, { 56, 168, 20 }, { 100, -170, 20 }, { -100, -170, 20 }, { 40, -196, 20 }, { -40, -196, 20 }, { 30, -150, 20 }, { -126, -196, 18 }, { -40, 140, 24 } },
  },
  doors = {
    { id = "back_ice2", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:lq01_ice2", entry = 2 } },
    { id = "to_chamber", x = 0, y = 0, z = -204, r = 10, to = { room = "plus:lq01_chamber", entry = 1 } },
  },
  zones = { { id = "ice3_wild", x = 0, y = 0, z = 150, w = 240, d = 50, h = 40, table = "dex_areas.frostvein_floor", rate = 0.04 } },
  triggers = {
    { id = "pipe3", x = 0, y = 0, z = -150, w = 60, d = 30, script = "lq01.pipe3" },
  },
  obstacles = {
    { id = "ice3", kind = "ice", x = 0, y = 0, z = 0, w = 200, d = 200 },
    { id = "ice3_sign", kind = "sign", x = -40, y = 0, z = 140, f = 0, look = "lq01.ice_sign", color = { 190, 220, 245 }, piece = "original3.signpost_old" }, -- legends r2: the disc signpost
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = -40, y = 0, z = 171, f = 210, scale = 0.93, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = -68, y = 0, z = 174, f = 270, scale = 0.49, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = 82, y = 0, z = 174, f = 195, scale = 0.77, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = -87, y = 0, z = 108, f = 165, scale = 0.83, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = -101, y = 0, z = 133, f = 210, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = 87, y = 0, z = 108, f = 0, scale = 0.54, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "l11_1", piece = "cipher_lab.floor_clamp", x = -54, y = 0, z = -166, f = 185, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_2", piece = "under.metal_box", x = 8, y = 0, z = 127, f = 36, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_3", piece = "cipher_lab.floor_clamp", x = 18, y = 0, z = 131, f = 307, scale = 0.8 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_4", piece = "under.metal_box", x = 51, y = 0, z = 131, f = 294, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_5", piece = "cipher_lab.floor_clamp", x = -125, y = 0, z = -121, f = 60, scale = 0.8 }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_6", piece = "under.metal_box", x = -117, y = 0, z = -131, f = 230, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    -- polishD (removed) { id = "l11_7", piece = "mt_battle.bush_b", x = -57, y = 0, z = -190, f = 98, scale = 1.05 }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.floor_clamp", x = -100, y = 0, z = 173, f = 286, scale = 0.8, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "l11_9", piece = "under.metal_box", x = 56, y = 0, z = 168, f = 264, scale = 0.6, solid = false }, -- l11gen -- polishD: the Weather Unit's gear (was the desert kit's tan stone)
    { id = "i3_pipes", piece = "cipher_lab.machine_pipes", x = 100, y = 0, z = -170, f = 270 },
    { id = "i3_pipes2", piece = "cipher_lab.machine_pipes", x = -100, y = 0, z = -170, f = 90 },
    { id = "i3_post", piece = "cipher_lab.pipe_post_a", x = 40, y = 0, z = -196, f = 0 },
    { id = "i3_post2", piece = "cipher_lab.pipe_post_b", x = -40, y = 0, z = -196, f = 0 },
    { id = "i3_lamp", piece = "lights.barrel_lantern", x = 30, y = 0, z = -150, f = 0 },
  },
  finds = {
    { id = "ice3_f1", x = -126, z = -196, item = 24, n = 1, hidden = true },   -- REVIVE (the disc's row 24)
  },
}
