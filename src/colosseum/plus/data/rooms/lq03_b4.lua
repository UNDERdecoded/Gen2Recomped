-- COLOSSEUM+ LEGENDS room "plus:lq03_b4": THE UNDER B4 (COLOSSEUM_PLUS.md 9 #10, LQ03 "The Kiln Car"). Round 1: a dark
-- bend of floor; ROUND 4: the freight line's old SERVICE TUNNEL under the depot, dark (hm/HmObstacles `dark`: FLASH lights
-- it; two red emergency lamps glow on their own):
--   * the south bore from the switch tower's stair (entry 1): a laid-up SUBWAY TRAIN on its road (the Under's own train
--     and sleepers by reference, `legends.subway_train` / `legends.track_ties`, LegendLook's steel rails);
--   * the bore turns north round a block of rock at the east end (the cable runs, ducts and the WATER MAIN along it);
--   * the north bore runs west under the kiln yard (the yard's rails tick overhead: the step) to the kiln yard's stair
--     (entry 2) - crates, pipes, dead lamps.
-- ASSEMBLED BY REFERENCE from the Under subway's sheets (M4_subway_B1) and pieces (the Under / catalog `legends`).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 40 }
return {
  kind = "room",
  id = "plus:lq03_b4",
  base = "M1_houseA_1F",
  title = "THE UNDER B4",
  dark = { radius = 22, flash = 300, pools = { { 150, 150, 26 }, { -144, -150, 26 } } },
  -- 1 = down from the switch tower's stair (south-east); 2 = down from the kiln yard's stair (north-west)
  entries = { { 136, 0, 170, 270 }, { -128, 0, -170, 90 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -160, z0 = -200, x1 = 160, z1 = 200,
    south = { h = 8, porch = 6 },                         -- the camera side: a low cut wall (the game's interiors)
    exitMark = true, -- polishD: the south doorway marked (posts, mat, daylight - polish/PolishExit)
    dress = { floor = FLOOR, wall = WALL, trim = WALL, plate = WALL },
    walls = {
      { -160, -40, 96, 40, 46 },                          -- the block of rock between the two bores
      { -160, 140, -120, 200, 46 },                       -- the south bore's dead end (west)
    },
    blocks = { { -160, -58, -138, -40 } },                -- legends r11: a rubble heap in the north bore's west corner (the zoomed-out camera
                                                          -- saw the rock block fill a quarter of the frame from that last cell; audit HIGH)
    polish = { doorways = { { x = -148, z = -200, y = 0, f = 0, kind = "stair", w = 24, h = 28, depth = 12 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       faces = false, surfaces = { ballast = DUST }, trails = {
      { pts = { { -120, 110 }, { 160, 110 } }, w = 28, s = "ballast", tint = { 70, 66, 62 } },
      { pts = { { -160, -110 }, { 160, -110 } }, w = 28, s = "ballast", tint = { 70, 66, 62 } } } },
    clear = { 0.01, 0.01, 0.01 },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 48, 163, 8, 6, 328, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { -78, -7, 10, 9, 154, kind = "oil", c = { 24, 22, 22 }, a = 0.32 },
      { -108, 55, 17, 13, 299, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { 31, 65, 13, 8, 266, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { -6, 40, 12, 10, 81, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { 119, 112, 8, 7, 134, kind = "pebbles", c = { 60, 40, 26 }, a = 0.32 },
      { 60, 105, 15, 12, 334, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 58, -137, 15, 15, 187, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -98, -29, 12, 11, 57, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 121, 32, 15, 10, 173, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { -106, 45, 15, 11, 320, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 113, 71, 15, 13, 77, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { -48, -150, 12, 9, 99, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { 130, 37, 13, 11, 226, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -135, -120, 15, 10, 310, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -75, -132, 13, 11, 154, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { -121, 124, 9, 7, 48, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 61, -120, 11, 7, 148, kind = "pebbles", c = { 60, 40, 26 }, a = 0.28 },
      { 64, -62, 9, 8, 224, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { -124, -32, 8, 6, 48, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { -132, 142, 8, 7, 98, kind = "blot", c = { 60, 40, 26 }, a = 0.28 },
      { -137, 146, 17, 15, 74, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { 98, -145, 8, 6, 124, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { 23, -7, 14, 10, 194, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 53, -16, 14, 9, 232, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { 46, -128, 10, 8, 316, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 100, 12, 8, 7, 154, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { -5, -136, 11, 8, 20, kind = "pebbles", c = { 60, 40, 26 }, a = 0.32 },
      { 78, -100, 12, 9, 171, kind = "pebbles", c = { 60, 40, 26 }, a = 0.41 },
      { 17, 128, 10, 8, 298, kind = "pebbles", c = { 60, 40, 26 }, a = 0.38 },
      { -42, -159, 12, 9, 123, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 120, -15, 12, 10, 208, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { 125, 49, 10, 7, 57, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { -101, 70, 13, 11, 292, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { -60, -153, 9, 6, 262, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 20, 110, 13, 140, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -110, 13, 160, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 0, -195, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { -60, 45, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 158, 154, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { -158, -146, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -160, z0 = -200, x1 = 160, z1 = 200, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    rails = { { -120, 110, 160, 110 }, { -160, -110, 160, -110 } },
    railTex = IRON,
    glows = { { 150, 30, 150, 10, c = { 1.0, 0.2, 0.12 }, a = 0.55, pulse = 2 }, { -144, 30, -150, 10, c = { 1.0, 0.2, 0.12 }, a = 0.55, pulse = 2 } },
    mist = { { 120, -120, 40, y = 1, c = { 0.6, 0.65, 0.7 }, a = 0.12 }, { -60, 120, 50, y = 1, c = { 0.6, 0.65, 0.7 }, a = 0.1 } },
    grade = { 0.12, 0.12, 0.2, 0.1, vignette = 0.5 },
  },
  doors = {
    { id = "b4_up_yard", x = 150, y = 0, z = 188, r = 10, to = { room = "plus:lq03_depot", entry = 3 } },
    { id = "b4_up_kiln", x = -148, y = 0, z = -188, r = 10, to = { room = "plus:lq03_depot", entry = 2 } },
  },
  zones = { { id = "b4_wild", x = 128, y = 0, z = 0, w = 28, d = 120, h = 30, table = "dex_areas.ironhollow_b4", rate = 0.04 } },
  triggers = { { id = "b4", x = -40, y = 0, z = -150, w = 50, d = 40, script = "lq03.b4" } },
  obstacles = {
    { id = "b4_stair_sign", kind = "sign", x = 120, y = 0, z = 184, f = 0, look = "lq03.b4_sign", piece = "original3.signpost_old" },
  },
  props = {
    { id = "pD2_d1", piece = "pyrite.crate_pair", x = 104, y = 0, z = 146, f = 45, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "pyrite.barrel_group", x = 70, y = 0, z = 154, f = 180, scale = 0.87, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "outskirt.drums_green_pair", x = 42, y = 0, z = 153, f = 210, scale = 0.91, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "pyrite.crates_low", x = 128, y = 0, z = 74, f = 105, scale = 0.69, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "pyrite.crate_pair", x = 95, y = 0, z = 68, f = 60, scale = 0.86, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "pyrite.barrel_group", x = 67, y = 0, z = 67, f = 45, scale = 0.94, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = 128, y = 0, z = 182, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 172, y = 0, z = 182, f = 0, solid = false }, -- polishD way-out marker
    { id = "l11_1", piece = "desert.stone_a", x = -86, y = 0, z = 129, f = 78, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_2", piece = "original3.dry_grass", x = -60, y = 0, z = 134, f = 70, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = -60, y = 0, z = 91, f = 156, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = -37, y = 0, z = 134, f = 105, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.metal_box", x = -15, y = 0, z = 90, f = 333, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_6", piece = "under.metal_box", x = 6, y = 0, z = 130, f = 93, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_7", piece = "desert.stone_a", x = 6, y = 0, z = 86, f = 359, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_8", piece = "desert.stone_a", x = 29, y = 0, z = 130, f = 342, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_9", piece = "desert.stone_a", x = 48, y = 0, z = 132, f = 14, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_10", piece = "under.metal_box", x = 48, y = 0, z = 87, f = 320, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_11", piece = "original3.dry_grass", x = 68, y = 0, z = 89, f = 139, scale = 0.94, solid = false }, -- l11gen
    { id = "l11_12", piece = "desert.stone_a", x = 89, y = 0, z = 134, f = 318, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_13", piece = "desert.stone_a", x = 89, y = 0, z = 91, f = 274, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_14", piece = "under.metal_box", x = 140, y = 0, z = 133, f = 267, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_15", piece = "desert.stone_a", x = 140, y = 0, z = 89, f = 177, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_16", piece = "under.metal_box", x = -152, y = 0, z = -87, f = 120, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_17", piece = "original3.dry_grass", x = -152, y = 0, z = -131, f = 284, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_18", piece = "original3.dry_grass", x = -134, y = 0, z = -93, f = 252, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = -134, y = 0, z = -131, f = 241, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_20", piece = "original3.dry_grass", x = -108, y = 0, z = -132, f = 87, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_21", piece = "under.metal_box", x = -85, y = 0, z = -88, f = 95, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_22", piece = "under.metal_box", x = -85, y = 0, z = -129, f = 238, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_23", piece = "original3.dry_grass", x = -9, y = 0, z = -90, f = 61, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_24", piece = "under.metal_box", x = -9, y = 0, z = -128, f = 92, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_25", piece = "desert.stone_a", x = 14, y = 0, z = -87, f = 133, scale = 0.97, solid = false }, -- l11gen
    { id = "l11_26", piece = "under.metal_box", x = 43, y = 0, z = -86, f = 139, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_27", piece = "under.metal_box", x = 66, y = 0, z = -129, f = 179, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_28", piece = "original3.dry_grass", x = 121, y = 0, z = -87, f = 245, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_29", piece = "desert.stone_a", x = 121, y = 0, z = -128, f = 135, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_30", piece = "under.metal_box", x = 146, y = 0, z = -132, f = 0, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_31", piece = "pyrite.crate_stack_a", x = -140, y = 0, z = 60, f = 316, scale = 0.84 }, -- l11gen
    { id = "l11_32", piece = "under.metal_box", x = -118, y = 0, z = 60, f = 240, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_33", piece = "outskirt.drum_green", x = -146, y = 0, z = 48, f = 201, scale = 0.78 }, -- l11gen
    { id = "l11_34", piece = "under.barrel", x = -134, y = 0, z = 75, f = 66, scale = 1.04 }, -- l11gen
    { id = "l11_35", piece = "original3.dry_grass", x = 40, y = 0, z = 185, f = 321, scale = 0.96, solid = false }, -- l11gen
    { id = "b4_rubble", piece = "desert.rock_shards", x = -150, y = 0, z = -50, f = 30, scale = 0.9 }, -- legends r11 (the corner heap)
    -- the south bore: the laid-up train on its road
    { id = "b4_ties_s1", piece = "legends.track_ties", x = -40, y = 0, z = 110, f = 0, solid = false },
    { id = "b4_ties_s2", piece = "legends.track_ties", x = 120, y = 0, z = 110, f = 0, solid = false },
    { id = "b4_train", piece = "legends.subway_train", x = -30, y = 3.6, z = 110, f = 0 },
    -- the north bore's road
    { id = "b4_ties_n1", piece = "legends.track_ties", x = -80, y = 0, z = -110, f = 0, solid = false },
    { id = "b4_ties_n2", piece = "legends.track_ties", x = 80, y = 0, z = -110, f = 0, solid = false },
    -- the east turn: cable runs, ducts, the water main
    { id = "b4_duct1", piece = "under.duct_elbow_c", x = 150, y = 20, z = 40, f = 90, solid = false },
    { id = "b4_pipe1", piece = "under.pipe_hook", x = 156, y = 10, z = -40, f = 270, solid = false },
    { id = "b4_pipe2", piece = "pyrite.pipe_u", x = 104, y = 0, z = -40, f = 0, solid = false }, -- polish5: was under.pipe_elbow (dark)
    { id = "b4_vent", piece = "cipher_lab.machine_pipes", x = 152, y = 0, z = 60, f = 270, solid = false }, -- (against the east wall: the passage stays clear) polish5: was under.vent_pipe (baked black: a black column at the east turn)
    { id = "b4_crates1", piece = "pyrite.crate_stack_a", x = 146, y = 0, z = -180, f = 0 }, -- polish5: was under.crates_barrels (baked black)
    { id = "b4_crates2", piece = "pyrite.crate_stack_a", x = -100, y = 0, z = -60, f = 90 }, -- polish5: was under.crate_stack (dark; a lit stack of the same size)
    { id = "b4_barrels", piece = "pyrite.barrel_group", x = 30, y = 0, z = -60, f = 0, solid = false }, -- polish5: was under.barrels_shadow (dark)
    { id = "b4_box", piece = "under.metal_box", x = -20, y = 0, z = -180, f = 0, scale = 2.0 },
    { id = "b4_lamp1", piece = "lights.tube_light", x = 0, y = 30, z = -199, f = 0, solid = false },
    { id = "b4_lamp2", piece = "lights.tube_light", x = -60, y = 30, z = 41, f = 0, solid = false },
    { id = "b4_red1", piece = "lights.red_light_bar", x = 158, y = 24, z = 150, f = 270, solid = false },
    { id = "b4_red2", piece = "lights.red_light_bar", x = -158, y = 24, z = -150, f = 90, solid = false },
  },
}
