-- COLOSSEUM+ UMBRAL round 1 room "plus:e17_tanks": THE UMBRAL WORKS, floor B1, room 2 of 8 - THE TANK FARM (chapter
-- E17, COLOSSEUM_PLUS.md 21.3 / 21.4 P2). Through the UMBRAL SEAL from the intake bay. The Cipher lab's panels by
-- reference (D1_labo_B1), the disc's lab machinery (machine with pipes, generator, terminals with live screens, floor
-- vents, tube lights). ORIGINAL (plus/umbral/UmbralLook): the TANKS of churning concentrate, the overhead LINES whose
-- pulses show where the feed runs, the three SPILL TRENCHES that flood. Original: the layout and the routing puzzle.
--   * the VALVE CATWALK (south): the feed pump, the PIPE BOARD, three wheels - the PUMP VALVE (left of the way in), the WEST VALVE and
--     the EAST VALVE (A: turn; each two ways; quests/e17.lua sinkOf) - every wheel before the trenches (no soft-lock);
--   * three SPILL TRENCHES across the floor: the feed floods whichever one it ends in (blocked + a pool of concentrate);
--   * the HOLDING TANK (west, FULL: what goes in overflows into TRENCH 3) and the SETTLING TANK (east, the only safe end);
--   * the PRESSURE GATE (north) sinks once the feed reaches the settling tank -> the PUMP HALL;
--   * DISTILLER ORSK (between trenches 1 and 2) and DISTILLER WENNA (between 2 and 3), sight.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover1" }
local V1W = { var = "e17.v1", eq = 0, default = 0 }
local V1E = { var = "e17.v1", eq = 1, default = 0 }
local function sink(s) return { var = "e17.sink", eq = s, default = "t3" } end
local T1, T2, T3 = { -178, 80, 178, 104 }, { -178, -24, 178, 0 }, { -178, -128, 178, -104 } -- into the side walls: no squeezing past
return {
  kind = "room",
  id = "plus:e17_tanks",
  base = "M1_houseA_1F",
  title = "TANK FARM",
  -- 1 = in from the intake bay (south); 2 = back from the pump hall (the north doorway)
  entries = { { 0, 0, 186, 180 }, { 0, 0, -232, 0 } },
  ground = {
    kind = "hall", x0 = -170, z0 = -280, x1 = 170, z1 = 210,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -170, -280, -32, -246, 64 }, { 32, -280, 170, -246, 64 },
    },
    plates = { { -170, 130, 170, 170, 0.6 } },
    clear = { 0.02, 0.01, 0.03 },
    -- umbral2: darker (the tanks are the main light)
    light = { amb = { 0.19, 0.17, 0.24 }, inf = { { 0.3, 0.85, 0.4, 0.34, 0.32, 0.42 } },
      pts = { { -120, 60, 30, 0.75, 0.3, 1.05 }, { 110, 60, -170, 0.7, 0.3, 1.0 }, { 0, 56, 150, 0.8, 0.74, 0.66 }, { -120, 56, -190, 0.6, 0.25, 0.95 },
        { 0, 50, -240, 0.55, 0.2, 0.2 }, { 0, 40, -30, 0.4, 0.12, 0.55 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          -- the trenches' grates (what shows once a trench has drained) and the catwalk's plate
          grates = { { T1[1], T1[2], T1[3], T1[4], s = "band", tint = { 90, 86, 104 } }, { T2[1], T2[2], T2[3], T2[4], s = "band", tint = { 90, 86, 104 } },
            { T3[1], T3[2], T3[3], T3[4], s = "band", tint = { 90, 86, 104 } } },
          inlays = { { -160, 132, 160, 168, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  umbral = {
    section = SECTION,
    tanks = {
      { id = "holding", x = -120, z = 30, r = 20, h = 78, level = 0.96 },
      -- umbral2: the SETTLING TANK moved to the north row (round 1's spot east of the middle stood in front of the camera
      -- on the way to the pressure gate)
      { id = "settling", x = 112, z = -200, r = 20, h = 78, level = 0.3, lit = { flag = "e17.routed" } },
      { id = "farm_nw", x = -124, z = -196, r = 17, h = 72 },
      { id = "farm_n", x = -72, z = -206, r = 12, h = 60, level = 0.5 },
      { id = "farm_ne", x = 62, z = -212, r = 10, h = 54, level = 0.7 },
    },
    tubes = {
      { id = "feed", pts = { { -140, 18, 172 }, { -140, 62, 172 }, { -30, 62, 172 }, { -30, 28, 156 } }, r = 2.6 },
      { id = "west_main", pts = { { -30, 62, 150 }, { -100, 62, 150 }, { -100, 28, 150 } }, r = 2.4, flow = V1W },
      { id = "east_main", pts = { { -30, 66, 146 }, { 100, 66, 146 }, { 100, 28, 146 } }, r = 2.4, flow = V1E },
      { id = "to_t1", pts = { { -100, 62, 156 }, { -100, 62, 92 }, { -100, 6, 92 } }, r = 2.2, flow = sink("t1") },
      { id = "to_holding", pts = { { -106, 70, 150 }, { -120, 70, 150 }, { -120, 70, 52 } }, r = 2.2, flow = { all = { V1W, { var = "e17.v2", eq = 1, default = 1 } } } },
      { id = "overflow", pts = { { -120, 90, 30 }, { -120, 92, 30 }, { -150, 92, 30 }, { -150, 92, -116 }, { -150, 6, -116 } }, r = 2.2, flow = sink("t3") },
      { id = "to_t2", pts = { { 100, 66, 140 }, { 100, 66, -12 }, { 100, 6, -12 } }, r = 2.2, flow = sink("t2") },
      { id = "cross", pts = { { 104, 74, 142 }, { -96, 74, 142 } }, r = 2.2, flow = { all = { V1E, { var = "e17.v3", eq = 1, default = 0 } } } },
      { id = "to_settling", pts = { { -96, 78, 142 }, { -162, 78, 142 }, { -162, 78, -232 }, { 112, 78, -232 }, { 112, 92, -212 } }, r = 2.4, flow = sink("settle") },
      { id = "farm_line", pts = { { -124, 86, -196 }, { -124, 100, -196 }, { 112, 100, -196 }, { 112, 92, -196 } }, r = 2.0 },
    },
    trenches = {
      { id = "t1", x0 = T1[1], z0 = T1[2], x1 = T1[3], z1 = T1[4], flood = sink("t1") },
      { id = "t2", x0 = T2[1], z0 = T2[2], x1 = T2[3], z1 = T2[4], flood = sink("t2") },
      { id = "t3", x0 = T3[1], z0 = T3[2], x1 = T3[3], z1 = T3[4], flood = sink("t3") },
    },
    glows = {
      { -120, 40, 54, 30, a = 0.3 }, { 0, 20, 92, 40, a = 0.2 }, { 0, 20, -12, 40, a = 0.2 }, { 0, 20, -116, 40, a = 0.2 },
    },
    -- the three VALVE WHEELS on their posts (a quarter turn per position; the white arrow points the way)
    wheels = {
      { id = "w1", x = -30, y = 24, z = 153, var = "e17.v1", default = 0 },
      { id = "w2", x = -100, y = 24, z = 153, var = "e17.v2", default = 1 },
      { id = "w3", x = 100, y = 24, z = 149, var = "e17.v3", default = 0 },
    },
    stripes = { { -170, 124, 170, 128 }, { -178, 106, 178, 109 }, { -178, 2, 178, 5 }, { -178, -102, 178, -99 } },
    lamps = { { -166, 50, 60 }, { 166, 50, 60 }, { -166, 50, -60 }, { 166, 50, -60 }, { -100, 52, -245 }, { 100, 52, -245 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_cat", room = "D1_garage_1F", set = 3, x = 148, y = 0, z = 182, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "e17_pressure_gate", kind = "gate", x = 0, y = 0, z = -252, w = 64, d = 8, when = { flag = "e17.routed" }, look = "e17.gate_look" },
    { id = "e17_board", kind = "sign", x = -60, y = 0, z = 186, f = 0, look = "e17.board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "e17_orsk", char = 29, x = -50, y = 0, z = 40, f = 90, trainer = "e17.orsk", sight = 60, name = "e17.orsk_name" },
    { id = "e17_wenna", char = 29, x = 52, y = 0, z = -62, f = 270, trainer = "e17.wenna", sight = 76, name = "e17.wenna_name" }, -- umbral2: her sight reaches the middle lane
  },
  triggers = {
    { id = "e17_tanks_in", x = 0, y = 0, z = 176, w = 40, d = 8, script = "e17.tanks" },
    -- P2: the three wheels (step up to a wheel on the catwalk: it asks)
    { id = "e17_v1_at", x = -30, y = 0, z = 162, w = 16, d = 8, script = "e17.valve1" },
    { id = "e17_v2_at", x = -100, y = 0, z = 162, w = 16, d = 8, script = "e17.valve2" },
    { id = "e17_v3_at", x = 100, y = 0, z = 160, w = 16, d = 8, script = "e17.valve3" },
  },
  props = {
    { id = "post1", piece = "cipher_lab.pipe_post_a", x = -30, y = 0, z = 150, f = 0 },
    { id = "post2", piece = "cipher_lab.pipe_post_a", x = -100, y = 0, z = 150, f = 0 },
    { id = "post3", piece = "cipher_lab.pipe_post_a", x = 100, y = 0, z = 146, f = 0 },
    -- the wheels on their posts (faced to the camera), the feed pump, the catwalk's rail posts
    { id = "feed_pump", piece = "cipher_lab.machine_pipes", x = -146, y = 0, z = 176, f = 90 },
    { id = "gen_e", piece = "cipher_lab.generator", x = 150, y = 0, z = 120, f = 270 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = -156, y = 0, z = -40, f = 90 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = 140, y = 0, z = 30, f = 270 },
    { id = "vent_a", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = 40, f = 0, solid = false },
    { id = "vent_b", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = -60, f = 0, solid = false },
    { id = "tube_s", piece = "lights.tube_light", x = 0, y = 60, z = 206, f = 180, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -168, y = 56, z = 130, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 168, y = 56, z = -120, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 62, z = -248, f = 0, solid = false },
  },
  doors = {
    { id = "to_intake", x = 0, y = 0, z = 232, r = 10, to = { room = "plus:e17_intake", entry = 2 } },
    { id = "to_pumps", x = 0, y = 0, z = -268, r = 10, to = { room = "plus:e17_pumps", entry = 1 }, when = { flag = "e17.routed" } },
  },
}
