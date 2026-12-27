-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2) room "plus:i9_drifts": B1 THE OLD WORKINGS (chapter I9, quests/i9.lua). The 40-year-old
-- timbered drifts under the claim: a maze of rail drifts (mine/MineShapes: the adit drift, the WEST FORK to a caved stope, the
-- CART DOCK chamber, the EAST LOOP round a rock island, the HAULAGE LINE with two dead-end SIDINGS, the raised UPPER DRIFT).
-- PUZZLES: (1) THE RUNAWAY CART - the three POINTS levers (A-only, + vars) set by the miners' ROUTE BOARD (1st SPLIT, 2nd
-- STRAIGHT, 3rd SPLIT); the BRAKE sends the loaded cart down - a wrong route parks it at a buffer and the winch brings it back
-- (try again, nothing lost), the right one smashes the timber BARRICADE (the way on). (2) THE WEIGHT PLATE - STRENGTH pushes
-- the old HANDCAR two cells onto the plate: the STAIR GATE to the UPPER DRIFT opens (GRAFF + a find; optional). HM: a cracked
-- wall closes the caved stope (ROCK SMASH: an optional find). Trainers: HAULER BRISCO (Shadow ARON) at the dock, HARVESTER LISK
-- (Shadow NINCADA) round the loop's corner, ROGUE MINER GRAFF on the upper drift. ASSEMBLED BY REFERENCE (Pyrite's red rock and
-- dirt, the rail strip, the Under's timber; league3 shoring sets, legends track / wagon, pol_b handcar, lights); original layout.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local CART = { flag = "i9.barricade" }
local PLATE = { flag = "i9.plate" }
return {
  kind = "room",
  id = "plus:i9_drifts",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B1 OLD WORKINGS",
  densityClass = "cave",
  -- 1 = in from the claim's adit (south); 2 = back from the HAULAGE DRIFT (north, through the broken barricade)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -320, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -300, z0 = -360, x1 = 300, z1 = 300,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.02, 0.018, 0.016 },
    light = { amb = { 0.3, 0.27, 0.25 }, inf = { { 0.2, 0.9, 0.4, 0.55, 0.45, 0.36 } },
      pts = { { 0, 40, 250, 1.0, 0.68, 0.34 }, { 70, 34, -20, 1.0, 0.7, 0.36 }, { -230, 26, 50, 0.9, 0.6, 0.3 }, { 200, 30, -40, 0.95, 0.64, 0.32 },
        { 0, 30, -280, 0.95, 0.64, 0.32 }, { 210, 40, -240, 1.0, 0.72, 0.38 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT, rail = RAIL }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 196, 168, 150 } },
      scree = { n = 1.2, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
      hall = {
        surfaces = { wood = TIMBER, rail = RAIL },
        floor = {
          -- the HAULAGE LINE: two rails on a plank bed from the dock to the barricade
          inlays = { { -10, -350, 10, -40, s = "wood", tint = { 138, 110, 88 } } },
          grates = { { -6, -350, -4, -40, s = "rail", tint = { 170, 150, 140 } }, { 4, -350, 6, -40, s = "rail", tint = { 170, 150, 140 } } },
          ao = { w = 18, a = 0.55 },
        },
      },
    },
  },
  fx = { haze = { 0.07, 0.06, 0.05, 0.12 } },
  look = {
    -- warm lamp pools on each branch (the guide lights: one per junction / landmark)
    pools = { { 0, 250, 34, c = { 1.0, 0.78, 0.48 }, a = 0.3 }, { 70, -20, 44, c = { 1.0, 0.78, 0.48 }, a = 0.28 }, { -230, 50, 28, c = { 1.0, 0.74, 0.44 }, a = 0.24 },
      { 200, -40, 30, c = { 1.0, 0.76, 0.46 }, a = 0.24 }, { 0, -280, 34, c = { 1.0, 0.76, 0.46 }, a = 0.26 }, { 210, -240, 40, c = { 1.0, 0.8, 0.5 }, a = 0.26 },
      { -160, -140, 20, c = { 0.9, 0.82, 0.5 }, a = 0.18 }, { -150, -270, 20, c = { 0.9, 0.82, 0.5 }, a = 0.18 } },
    dust = { rate = 10, x0 = -300, z0 = -360, x1 = 300, z1 = 300, h = 40, c = { 1.0, 0.85, 0.6 }, a = 0.34, wind = 1.5 },
    mist = { { -150, 0, -270, y = 2, c = { 0.3, 0.28, 0.26 }, a = 0.16 }, { -250, 0, 10, y = 2, c = { 0.3, 0.28, 0.26 }, a = 0.14 } },
    glows = { { -258, 10, 10, 12, c = { 1.0, 0.82, 0.4 }, a = 0.3, pulse = 3 },          -- the first gold crystal flecks in the caved stope
      { 210, 30, -268, 10, c = { 1.0, 0.82, 0.4 }, a = 0.26, pulse = 4 } },
    grade = { 1.0, 0.95, 0.9, 0.05, vignette = 0.45 },
  },
  zones = { { id = "i9_b1_wild", x = -120, y = 0, z = 120, w = 160, d = 120, h = 40, table = "dex_i9.b1_drift", rate = 0.06 },
    { id = "i9_b1_wild2", x = 180, y = 0, z = -20, w = 110, d = 160, h = 40, table = "dex_i9.b1_drift", rate = 0.06 } },
  obstacles = {
    -- the haulage BARRICADE (the runaway cart's target) and the STAIR GATE (the weight plate)
    { id = "dr_barricade", kind = "gate", x = 0, y = 0, z = -300, w = 70, d = 8, when = CART, look = "i9.barricade_look", piece = "league3.shoring_boards", scale = 1.0 },
    { id = "dr_stair_gate", kind = "gate", x = 160, y = 0, z = -150, w = 56, d = 8, f = 30, when = PLATE, look = "i9.stair_gate", piece = "camp1.gate", scale = 0.9 },
    { id = "dr_handcar", kind = "boulder", x = 96, y = 0, z = -100, piece = "pol_b.handcar", scale = 0.6, look = "i9.plate_look" },
    { id = "dr_plate", kind = "switch", x = 96, y = 0, z = -148, flag = "i9.plate", toast = "The plate sinks under the handcar's weight. A gate rattles open." },
    -- the caved stope's cracked wall (ROCK SMASH; an optional find behind it)
    { id = "dr_stope_crack", kind = "crack", x = -236, y = 0, z = 40, f = 60 },
    { id = "dr_sign", kind = "sign", x = 30, y = 0, z = 200, f = 0, look = "i9.sign_drifts", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "dr_brisco", char = 43, x = 110, y = 0, z = 10, f = 270, trainer = "i9.brisco", sight = 70, name = "i9.brisco_name" },
    { id = "dr_lisk", char = 30, x = 222, y = 0, z = -60, f = 0, trainer = "i9.lisk", sight = 60, name = "i9.lisk_name" },
    { id = "dr_graff", char = 108, x = 222, y = 18, z = -250, f = 200, trainer = "i9.graff", sight = 60, name = "i9.graff_name" },
  },
  triggers = {
    { id = "i9_drifts_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.drifts_in", walkIn = true },
    { id = "i9_board", x = 30, y = 0, z = -60, w = 12, d = 10, script = "i9.board", walkIn = false },
    { id = "i9_brake", x = 40, y = 0, z = 20, w = 14, d = 14, script = "i9.brake", walkIn = false },
    { id = "i9_pts_a", x = 26, y = 0, z = -110, w = 10, d = 10, script = "i9.pts_a", walkIn = false },
    { id = "i9_pts_b", x = 16, y = 0, z = -196, w = 10, d = 10, script = "i9.pts_b", walkIn = false },
    { id = "i9_pts_c", x = 18, y = 0, z = -258, w = 10, d = 10, script = "i9.pts_c", walkIn = false },
    { id = "i9_note_olin", x = -16, y = 0, z = 68, w = 10, d = 10, script = "i9.note_olin", walkIn = false },
  },
  props = {
    -- the dock: the loaded ore cart at the top of the incline, the route board, a shoring set over the line's mouth
    { id = "dr_cart", piece = "brightvein.ore_cart", x = 30, y = 0, z = 10, f = 0, scale = 1.0 },  -- cpmine3: the original ore cart (was legends.wagon)
    { id = "dr_dock", piece = "brightvein.timber_set", x = 40, y = 0, z = -40, f = 0, scale = 1.05, solid = false }, -- cpmine3 (was league3.shoring_frame)
    { id = "dr_board", piece = "original3.village_sign", x = 40, y = 0, z = -66, f = 0, scale = 0.8 },
    { id = "dr_lever_a", piece = "brightvein.points", x = 30, y = 0, z = -112, f = 270, scale = 0.9, solid = false }, -- cpmine3: real points levers (were lamp stands)
    { id = "dr_lever_b", piece = "brightvein.points", x = 20, y = 0, z = -198, f = 270, scale = 0.9, solid = false }, -- cpmine3
    { id = "dr_lever_c", piece = "brightvein.points", x = 22, y = 0, z = -260, f = 270, scale = 0.9, solid = false }, -- cpmine3
    { id = "dr_set1", piece = "brightvein.timber_set", x = -20, y = 0, z = 120, f = 30, scale = 1.0, solid = false },  -- cpmine3: more timbering along the drifts
    { id = "dr_set2", piece = "brightvein.timber_set", x = -200, y = 0, z = 110, f = 60, scale = 0.9, solid = false }, -- cpmine3
    { id = "dr_set3", piece = "brightvein.timber_set", x = 140, y = 0, z = 40, f = 120, scale = 0.9, solid = false },  -- cpmine3
    { id = "dr_set4", piece = "brightvein.timber_set", x = -4, y = 0, z = -150, f = 0, scale = 1.0, solid = false },   -- cpmine3
    { id = "dr_cart_e", piece = "brightvein.ore_cart_empty", x = -110, y = 0, z = -112, f = 6, scale = 0.85 },        -- cpmine3: a cart parked in siding 1
    { id = "dr_glim1", piece = "brightvein.crystal_s", x = -270, y = 0, z = 24, f = 60, scale = 0.8, solid = false },  -- cpmine3: the first gold flecks (crystal light)
    { id = "dr_glim2", piece = "brightvein.crystal_s", x = 250, y = 18, z = -236, f = 250, scale = 0.9, solid = false }, -- cpmine3
    { id = "dr_buffer", piece = "pyrite.crate_pair", x = -170, y = 0, z = -146, f = 60, scale = 0.7 },   -- siding 1's buffer stop
    { id = "dr_buffer2", piece = "pyrite.crate_pair", x = -160, y = 0, z = -282, f = 30, scale = 0.7 },  -- siding 2's
    -- shoring sets along the drifts (the timbering every few strides, never across the way)
    { id = "dr_shore1", piece = "league3.shoring_frame", x = 0, y = 0, z = 200, f = 0, scale = 0.9, solid = false },
    { id = "dr_shore2", piece = "league3.shoring_frame", x = -130, y = 0, z = 150, f = 80, scale = 0.8, solid = false },
    { id = "dr_shore3", piece = "league3.shoring_frame", x = 200, y = 0, z = 20, f = 60, scale = 0.8, solid = false },
    { id = "dr_shore4", piece = "league3.shoring_frame", x = 0, y = 0, z = -220, f = 0, scale = 0.9, solid = false },
    { id = "dr_cave_in", piece = "league3.shoring_boards", x = -250, y = 0, z = 20, f = 60, scale = 0.7, solid = false },
    -- lanterns (the guide lights) and the upper drift's crystal flecks
    { id = "dr_lan1", piece = "lights.barrel_lantern", x = -24, y = 0, z = 250, f = 0, solid = false },
    { id = "dr_lan2", piece = "lights.barrel_lantern", x = 100, y = 0, z = -50, f = 0, solid = false },
    { id = "dr_lan3", piece = "lights.barrel_lantern", x = 230, y = 0, z = -10, f = 0, solid = false },
    { id = "dr_lan4", piece = "lights.barrel_lantern", x = -26, y = 0, z = -286, f = 0, solid = false },
    { id = "dr_lan5", piece = "lights.barrel_lantern", x = 190, y = 18, z = -220, f = 0, solid = false },
    { id = "dr_crystal1", piece = "brightvein.crystal_m", x = 240, y = 18, z = -270, f = 200, scale = 0.9 }, -- cpmine3 (was legends.crystal_cluster)
    { id = "dr_crystal2", piece = "legends.crystal_spine", x = -262, y = 0, z = -6, f = 30, scale = 0.4, solid = false },
    { id = "dr_rocks1", piece = "desert.rock_shards", x = -200, y = 0, z = 90, f = 20, scale = 0.6, solid = false },
    { id = "dr_rocks2", piece = "desert.boulder_b", x = 150, y = 0, z = 110, f = 50, scale = 0.5 },
  },
  finds = {
    { id = "dr_f1", x = -262, z = 6, item = 110, n = 1 },                         -- NUGGET (the caved stope, behind the crack)
    { id = "dr_f2", x = 236, z = -244, item = 69, n = 1 },                        -- PP UP (the upper drift)
    { id = "dr_f3", x = -50, z = 228, item = 85, n = 2 },                        -- ESCAPE ROPE x2 (a dead-end nook)
    { id = "dr_f4", x = -166, z = -150, item = 204, n = 1, hidden = true },       -- HARD STONE (siding 1, by the buffer)
  },
  doors = {
    { id = "to_claim", x = 0, y = 0, z = 290, r = 12, to = { room = "plus:i9_claim", entry = 1 } },
    { id = "to_haulage", x = 0, y = 0, z = -344, r = 12, to = { room = "plus:i9_haulage", entry = 1 }, when = CART },
  },
}
