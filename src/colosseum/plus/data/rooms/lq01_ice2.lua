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
    kind = "cave", x0 = -140, z0 = -210, x1 = 140, z1 = 190,
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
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
    { id = "i2_pipes", piece = "cipher_lab.machine_pipes", x = -120, y = 0, z = -160, f = 90 },
    { id = "i2_post", piece = "cipher_lab.pipe_post_b", x = -40, y = 0, z = -190, f = 0 },
    { id = "i2_cyl", piece = "cipher_lab.steel_cylinders", x = 110, y = 0, z = -170, f = 0 },
    { id = "i2_lamp", piece = "lights.barrel_lantern", x = -100, y = 0, z = -190, f = 0 },
  },
  finds = {
    { id = "ice2_f1", x = 120, z = -196, item = 22, n = 2 },   -- SUPER POTION x2 (the disc's row 22)
  },
}
