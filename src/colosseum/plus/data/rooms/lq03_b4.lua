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
    kind = "cave", x0 = -160, z0 = -200, x1 = 160, z1 = 200,
    south = { h = 8, porch = 6 },                         -- the camera side: a low cut wall (the game's interiors)
    dress = { floor = FLOOR, wall = WALL, trim = WALL, plate = WALL },
    walls = {
      { -160, -40, 96, 40, 46 },                          -- the block of rock between the two bores
      { -160, 140, -120, 200, 46 },                       -- the south bore's dead end (west)
    },
    polish = { faces = false, surfaces = { ballast = DUST }, trails = {
      { pts = { { -120, 110 }, { 160, 110 } }, w = 28, s = "ballast", tint = { 70, 66, 62 } },
      { pts = { { -160, -110 }, { 160, -110 } }, w = 28, s = "ballast", tint = { 70, 66, 62 } } } },
    clear = { 0.01, 0.01, 0.01 },
  },
  look = {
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
    { id = "b4_pipe2", piece = "under.pipe_elbow", x = 104, y = 0, z = -40, f = 0, solid = false },
    { id = "b4_vent", piece = "under.vent_pipe", x = 150, y = 0, z = 60, f = 90, solid = false }, -- (against the east wall: the passage stays clear)
    { id = "b4_crates1", piece = "under.crates_barrels", x = 146, y = 0, z = -180, f = 0 },
    { id = "b4_crates2", piece = "under.crate_stack", x = -100, y = 0, z = -60, f = 0 },
    { id = "b4_barrels", piece = "under.barrels_shadow", x = 30, y = 0, z = -60, f = 0, solid = false },
    { id = "b4_box", piece = "under.metal_box", x = -20, y = 0, z = -180, f = 0, scale = 2.0 },
    { id = "b4_lamp1", piece = "lights.tube_light", x = 0, y = 30, z = -199, f = 0, solid = false },
    { id = "b4_lamp2", piece = "lights.tube_light", x = -60, y = 30, z = 41, f = 0, solid = false },
    { id = "b4_red1", piece = "lights.red_light_bar", x = 158, y = 24, z = 150, f = 270, solid = false },
    { id = "b4_red2", piece = "lights.red_light_bar", x = -158, y = 24, z = -150, f = 90, solid = false },
  },
}
