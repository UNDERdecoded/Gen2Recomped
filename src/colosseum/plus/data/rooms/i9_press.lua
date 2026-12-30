-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26) room "plus:i9_press": B4 THE WORKS - THE PRESS HALL (chapter I9,
-- quests/i9.lua). Where light becomes darkness: gold crystal rides the conveyor into the INVERSION PRESS and drops out black-
-- violet; the shadow crystal goes on to the grinders and the vats, and the concentrate to the cradles next door.
-- mine/MineShapes: the lift landing (south), the great PRESS HALL (press west, conveyor from the east), the EAST DRIFT to the
-- CONVEYOR HEAD, the PIPE GALLERY (a winding service maze NW with a loop, a dead end and the two COOLANT JUNCTIONS), the north
-- passage to the cradle hall, the press operators' bay SW (ISOLDE).
-- PUZZLE (1) THE SHUTDOWN, three steps in any order, each a visible change: STOP THE CONVEYOR (the lever at the conveyor head,
-- behind the PRESS CREW); ROUTE THE COOLANT (two junction valves in the pipe gallery, each PRESS or VATS - both to the PRESS;
-- the gauge board by the press reads the flow; any setting can be thrown again); the PRESS OVERRIDE (the press's field needs a
-- burst of true light: a LIGHT / RADIANT lead does it, or the SUNSHARD Rui charges at B2's sunshaft lens). All three ->
-- i9.shutdown: the press dies, the cradles open (plus:i9_cradles), the works' blast door to the Heartvein unlocks.
-- (2) the PIPE GALLERY itself is the maze: the two junctions sit on opposite arms of its loop.
-- HM: none new (the works are lit; the gallery's dead end hides a PP UP). Trainers: the PRESS CREW (double), SCIENTIST NAX, SCIENTIST VELL
-- (Shadow DROWZEE) in the pipe gallery. Original models: brightvein.press / conveyor / vat / shadow_* (make_library_models_i9b.py).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local OFF = { flag = "i9.shutdown" }
local CONV_ON = { flag = "i9.conveyor", is = false }
local OVR_ON = { flag = "i9.override", is = false }
local VIO = { 0.62, 0.32, 0.95 }
local RED = { 1.0, 0.3, 0.32 }
local props = {
  -- the press, its output (shadow crystal heaps by the chute), the conveyor from the east, the grinder bins
  { id = "pr_press", piece = "brightvein.press", x = -60, y = 0, z = 10, f = 0, scale = 1.2 },
  { id = "pr_conv1", piece = "brightvein.conveyor", x = 0, y = 0, z = 14, f = 0, scale = 1.0 },
  { id = "pr_conv2", piece = "brightvein.conveyor", x = 60, y = 0, z = 14, f = 0, scale = 1.0 },
  { id = "pr_conv3", piece = "brightvein.conveyor", x = 160, y = 0, z = 56, f = 10, scale = 0.9 },
  { id = "pr_shadow1", piece = "brightvein.shadow_m", x = -104, y = 0, z = 24, f = 40, scale = 0.9, solid = false },
  { id = "pr_shadow2", piece = "brightvein.shadow_s", x = -96, y = 0, z = -4, f = 160, solid = false },
  { id = "pr_bins", piece = "cipher_lab.metal_crates", x = -110, y = 0, z = 70, f = 0, scale = 0.6 },
  { id = "pr_vat1", piece = "brightvein.vat", x = 90, y = 0, z = -70, f = 0, scale = 0.9 },
  { id = "pr_pipes1", piece = "cipher_lab.machine_pipes", x = -40, y = 0, z = -86, f = 0, scale = 0.7 },
  { id = "pr_gauge", piece = "crawler.gauge_panel", x = -100, y = 0, z = -40, f = 0, scale = 0.7 },
  { id = "pr_lan1", piece = "brightvein.lantern", x = 40, y = 0, z = 230, f = 0 },
  { id = "pr_shore1", piece = "brightvein.timber_set", x = 0, y = 0, z = 186, f = 0, scale = 1.0, solid = false },
  -- the conveyor head: the gold crystal chute off the galleries, the stop lever
  { id = "pr_lever", piece = "brightvein.points", x = 236, y = 0, z = 40, f = 270, scale = 1.0 },
  { id = "pr_crys1", piece = "brightvein.crystal_m", x = 250, y = 0, z = 80, f = 200, scale = 0.8, solid = false },
  { id = "pr_cart1", piece = "brightvein.ore_cart", x = 214, y = 0, z = 6, f = 90, scale = 0.85 },
  -- the pipe gallery: valve wheels on the junctions, pipe runs along the walls
  { id = "pr_valve1", piece = "legends2.vent_valve", x = -254, y = 0, z = -124, f = 90, scale = 0.8 },
  { id = "pr_valve2", piece = "legends2.vent_valve", x = -120, y = 0, z = -236, f = 0, scale = 0.8 },
  { id = "pr_run1", piece = "crawler.pipe_run", x = -196, y = 0, z = -66, f = 70, scale = 0.6, solid = false },
  { id = "pr_run2", piece = "crawler.pipe_run", x = -170, y = 0, z = -214, f = 160, scale = 0.6, solid = false },
  { id = "pr_post1", piece = "cipher_lab.pipe_post_b", x = -60, y = 0, z = -214, f = 0, scale = 0.8 },
  -- the operators' bay: a desk, a crate
  { id = "pr_desk", piece = "original3.workbench", x = -222, y = 0, z = 170, f = 90, scale = 0.8 },
  { id = "pr_lan2", piece = "brightvein.lantern", x = -176, y = 0, z = 128, f = 0 },
}
return {
  kind = "room",
  id = "plus:i9_press",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B4 THE WORKS (PRESS HALL)",
  densityClass = "cave",
  -- 1 = off the lift from the drowned seam (south); 2 = back from the cradle hall (north)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -276, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.02, 0.008, 0.012 },
    light = { amb = { 0.34, 0.24, 0.26 }, inf = { { 0.2, 0.9, 0.4, 0.6, 0.4, 0.42 } },
      pts = { { -60, 50, 10, 1.0, 0.36, 0.4 }, { 220, 40, 40, 1.0, 0.8, 0.4 }, { -200, 40, -150, 0.6, 0.4, 0.9 }, { 0, 40, 250, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 4, peaks = 14, tint = { 150, 120, 126 } },
      scree = { n = 0.6, r = 5, h = 3 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.08, 0.03, 0.06, 0.14 } },
  look = {
    dust = { rate = 7, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 60, c = { 0.9, 0.5, 0.7 }, a = 0.26, wind = 0.5 },
    mist = { { -60, 0, 10, y = 4, c = { 0.4, 0.2, 0.45 }, a = 0.2 }, { -200, 0, -150, y = 2, c = { 0.26, 0.2, 0.32 }, a = 0.16 } },
    glows = {
      { -60, 14, 10, 22, c = VIO, a = 0.5, pulse = 1.2, when = OVR_ON },        -- the press's inversion field
      { -60, 8, -4, 10, c = RED, a = 0.5, pulse = 0.8, when = OVR_ON },         -- its red core
      { -60, 30, 10, 14, c = { 0.9, 0.8, 0.5 }, a = 0.18, when = OFF },          -- (dead: a cold work lamp)
      { 30, 10, 14, 30, c = { 1.0, 0.8, 0.36 }, a = 0.22, when = CONV_ON },     -- the gold crystal on the moving belt
      { 236, 16, 40, 12, c = { 1.0, 0.8, 0.36 }, a = 0.34 },
      { -104, 8, 24, 14, c = VIO, a = 0.3, pulse = 2 },
      { 90, 16, -70, 10, c = VIO, a = 0.3, pulse = 3 },
    },
    grade = { 1.04, 0.9, 0.96, 0.06, vignette = 0.5 },
  },
  zones = { { id = "i9_b4_wild", x = -180, y = 0, z = -150, w = 120, d = 100, h = 40, table = "dex_i9.b4_works", rate = 0.04 } },
  obstacles = {
    { id = "pr_dark_end", kind = "sign", x = -250, y = 0, z = 60, f = 180, look = "i9.dead_end_look" },
    { id = "pr_sign", kind = "sign", x = 36, y = 0, z = 210, f = 0, look = "i9.sign_press", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "pr_crew", char = 43, x = 150, y = 0, z = 74, f = 270, trainer = "i9.press_crew", sight = 60, name = "i9.press_crew_name" },
    { id = "pr_nax", char = 23, x = 60, y = 0, z = -60, f = 180, trainer = "i9.nax", sight = 60, name = "i9.nax_name" },
    { id = "pr_vell", char = 23, x = -196, y = 0, z = -196, f = 90, trainer = "i9.vell", sight = 50, name = "i9.vell_name" },
    { id = "i9_isolde", char = 52, x = -200, y = 0, z = 140, f = 90, talk = "i9.talk_isolde", name = "i9.isolde_name" },
  },
  triggers = {
    { id = "i9_press_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.press_in", walkIn = true },
    { id = "i9_conveyor", x = 226, y = 0, z = 40, w = 14, d = 14, script = "i9.conveyor", walkIn = false },
    { id = "i9_coolant_a", x = -244, y = 0, z = -122, w = 14, d = 14, script = "i9.coolant_a", walkIn = false },
    { id = "i9_coolant_b", x = -120, y = 0, z = -226, w = 14, d = 14, script = "i9.coolant_b", walkIn = false },
    { id = "i9_gauge", x = -100, y = 0, z = -30, w = 14, d = 10, script = "i9.gauge", walkIn = false },
    { id = "i9_override", x = -60, y = 0, z = 44, w = 24, d = 10, script = "i9.override", walkIn = false },
    { id = "i9_sample_b4", x = -104, y = 0, z = 36, w = 12, d = 10, script = "sq72.b4", walkIn = false, when = { flag = "sq72.asked" } },
  },
  props = props,
  finds = {
    { id = "pr_f1", x = -254, z = 52, item = 69, n = 1, hidden = true },       -- PP UP (the gallery's dead end: FLASH)
    { id = "pr_f2", x = 250, z = 92, item = 19, n = 1 },                       -- FULL RESTORE (the conveyor head)
    { id = "pr_f3", x = 98, z = -42, item = 37, n = 1 },                       -- MAX ELIXIR (before the vat; cpmap5: was 120,-62, in the rock behind it)
  },
  doors = {
    { id = "to_seam", x = 0, y = 0, z = 300, r = 12, to = { room = "plus:i9_seam", entry = 2 } },
    { id = "to_cradles", x = 0, y = 0, z = -306, r = 12, to = { room = "plus:i9_cradles", entry = 1 } },
  },
}
