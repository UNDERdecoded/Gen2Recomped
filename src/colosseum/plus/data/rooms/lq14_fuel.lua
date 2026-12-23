-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_fuel": THE STARFALL RANGE - PROPELLANT HALL (LQ14's key quest, COLOSSEUM_PLUS.md
-- 22). Through the lobby's burned film. A NEW layout (hm/HmGround "hall") in the Cipher lab's panels (D1_labo_B1) by
-- reference; the disc's steel cylinders (the range's propellant tanks), the machine with pipes, the generator, pipe posts,
-- terminals (DiscSets). ORIGINAL (plus/umbral/UmbralLook): the crew's INJECTOR TANK (split - its darkness hangs over the
-- injector wheel as a BANK) and their FEED TANK of concentrate, the darkness lines into the main feed, three VALVE WHEELS,
-- and the PODS where the crew keep the range staff's POKeMON (PLUSLE / MINUN / CLEFAIRY) under the dosing drops - freed
-- when the range is taken back.
--   * the way in (south); the FEED BOARD (chalked) and two wheels on the south catwalk - FUEL (west) and OXIDIZER;
--   * FUEL TECH RASK (sight) between the propellant tanks;
--   * the crew's corner (north-east): the burst INJECTOR TANK, the darkness bank over the INJECTOR wheel (P3 THE RADIANT
--     PURGE), the pods along the north wall;
--   * the MISSION CONTROL door (north) on the feed board's interlock (P2 THE FEED LINES: fuel MAIN, oxidizer MAIN,
--     injector SHUT).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local TAKEN = { flag = "lq14k.takeover" }
local PURGED = { flag = "lq14k.purged" }
local A1 = { var = "lq14k.a", eq = 1, default = 0 }
local B1 = { var = "lq14k.b", eq = 1, default = 1 }
local C1 = { var = "lq14k.c", eq = 1, default = 1 }
return {
  kind = "room",
  id = "plus:lq14_fuel",
  base = "M1_houseA_1F",
  title = "PROPELLANT HALL",
  -- 1 = in from the lobby (south); 2 = back from mission control (the north door)
  entries = { { 0, 0, 176, 180 }, { 0, 0, -214, 0 } },
  ground = { portalsE = { { x = 0, z = -260, w = 18, h = 25, face = 0, kind = "steel", depth = 12 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "hall", camCut = { h = 12 }, -- deoxys1: the POLISH audit's c SOUTH rows - walls south of a walk drawn as low shelves (collision unchanged)
    x0 = -170, z0 = -260, x1 = 170, z1 = 206,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -170, -230, -130, -200, 64 }, -- polishE3: corner mass (NW; shape standard 23 - no square corners)
      { -170, -260, -32, -230, 64 }, { 32, -260, 170, -230, 64 },
      -- the catwalk's rail (low) with the way through in the middle
      { -170, 96, -40, 102, 10 }, { 40, 96, 140, 102, 10 },
      { 120, 20, 170, 96, 14 }, -- deoxys1: the pump bay's skid (south-east; low: the audit)
      -- polishwrap1 (POLISH E's leftover: the hall read as one rectangle from the default / zoomed camera): wall bays and
      -- column pairs break the long side walls into steps and alcoves (shape standard 23); every prop / person / trigger kept clear
      { -170, 150, -146, 180, 50, pw1 = true }, { 146, 150, 170, 176, 50, pw1 = true }, { 148, -130, 170, -96, 50, pw1 = true }, { -66, -36, -42, -12, 70, pw1 = true }, { 42, -36, 66, -12, 70, pw1 = true },
    },
    -- deoxys1 (no square boxes): the TANK DECK (west, 18 u up) with its stair, the pump bay's block (south-east)
    levels = { { -170, -190, -100, 66, 18 } },
    ramps = { { -100, -120, -70, -90, 18, 0, axis = "x" } },
    -- collision only: the three PROPELLANT TANKS on the west wall (drawn by SpaceLook)
    blocks = { { -162, -170, -118, -126 }, { -162, -82, -118, -38 }, { -160, 8, -120, 48 } },
    plates = { { -170, 104, 170, 160, 0.6 } },
    clear = { 0.04, 0.03, 0.05 },
    light = { amb = { 0.28, 0.27, 0.32 }, inf = { { 0.3, 0.85, 0.4, 0.42, 0.41, 0.48 } },
      pts = { { 120, 60, -190, 0.75, 0.3, 1.05 }, { -120, 56, -100, 0.85, 0.82, 0.76 }, { -120, 56, 40, 0.85, 0.82, 0.76 }, { 0, 56, 140, 0.9, 0.84, 0.72 },
        { 60, 46, -60, 0.5, 0.2, 0.75 }, { 0, 40, -230, 0.6, 0.2, 0.2 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -160, 106, 160, 158, s = "plate", tint = { 150, 150, 166 } } --[[ polishwrap1: no raised band frame (it boxed the way in: the hall read as a rectangle from the default camera) ]] },
          grates = { { -14, -226, 14, 96, s = "band", tint = { 120, 118, 134 } }, { 60, -210, 168, -100, s = "band", tint = { 96, 90, 110 } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  -- the range's PROPELLANT TANKS (original, plus/space/SpaceLook): fuel (orange band) / oxidizer (blue band)
  space = {
    ptanks = { { x = -140, z = -148, r = 20, h = 96, band = "fuel", y = 18 }, { x = -140, z = -60, r = 20, h = 96, band = "lox", y = 18 }, { x = -140, z = 28, r = 18, h = 86, band = "fuel", y = 18 } },
  },
  umbral = {
    section = TAKEN,
    tanks = {
      -- the crew's split INJECTOR TANK (purged: gold) and their FEED TANK of concentrate
      { id = "injector", x = 136, z = -206, r = 16, h = 62, level = 0.4, lit = PURGED },
      { id = "feedtank", x = 84, z = -216, r = 11, h = 52, level = 0.8 },
    },
    tubes = {
      -- the injector line into the MAIN FEED (pulses while the injector wheel is open)
      { id = "inject", pts = { { 136, 66, -206 }, { 136, 84, -220 }, { -20, 84, -220 }, { -20, 84, 120 }, { -20, 30, 120 } }, r = 2.4, flow = C1 },
      { id = "feed_line", pts = { { 84, 56, -216 }, { 84, 70, -228 }, { 136, 70, -228 } }, r = 1.8 },
      -- the dosing lines to the pods
      { id = "dose", pts = { { 20, 92, -224 }, { -150, 92, -224 }, { -150, 50, -224 } }, r = 1.8 },
    },
    pods = {
      { id = "pod_1", x = -120, z = -212, r = 11, h = 28, species = 353, f = 0, free = TAKEN },  -- PLUSLE
      { id = "pod_2", x = -80, z = -212, r = 11, h = 28, species = 354, f = 0, free = TAKEN },   -- MINUN
      { id = "pod_3", x = -40, z = -212, r = 11, h = 28, species = 35, f = 0, free = TAKEN },    -- CLEFAIRY
    },
    clouds = {
      { id = "bank", x0 = 70, z0 = -196, x1 = 170, z1 = -96, h = 56, clear = PURGED },
    },
    glows = { { 136, 30, -190, 36, a = 0.4 }, { 84, 26, -200, 20, a = 0.3 }, { -80, 20, -196, 40, a = 0.3 } },
    wheels = {
      { id = "wa", x = -70, y = 24, z = 110, var = "lq14k.a", default = 0 },
      { id = "wb", x = 70, y = 24, z = 110, var = "lq14k.b", default = 1 },
      { id = "wc", x = 120, y = 24, z = -150, var = "lq14k.c", default = 1 },
    },
    stripes = { { -170, 100, 170, 104 }, { 60, -94, 170, -90 }, { -40, -228, 40, -224 } },
    lamps = { { -166, 50, -150 }, { 166, 50, -60 }, { -166, 50, 40 }, { 166, 50, 60 }, { 0, 52, -228 } },
    grade = { a = 0.05, vignette = 0.5 },
  },
  discSets = {
    { id = "lq14_term_fuel", room = "D1_garage_1F", set = 3, x = 150, y = 0, z = 186, f = 270, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "lq14_feed_board", kind = "sign", x = -40, y = 0, z = 186, f = 0, look = "lq14k.board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq14k_rask", char = 29, x = -40, y = 0, z = -60, f = 90, trainer = "lq14k.rask", sight = 80, name = "lq14k.rask_name" },
  },
  triggers = {
    { id = "lq14_fuel_in", x = 0, y = 0, z = 160, w = 44, d = 14, script = "lq14k.fuel" },
    -- P2: the wheels (step up to one: it asks)
    { id = "lq14_wheel_a", x = -70, y = 0, z = 124, w = 18, d = 12, script = "lq14k.wheel_a" },
    { id = "lq14_wheel_b", x = 70, y = 0, z = 124, w = 18, d = 12, script = "lq14k.wheel_b" },
    { id = "lq14_wheel_c", x = 120, y = 0, z = -136, w = 18, d = 12, script = "lq14k.wheel_c", when = PURGED },
    -- P3: the bank's edge (the purge asks here)
    { id = "lq14_purge_at", x = 120, y = 0, z = -86, w = 90, d = 10, script = "lq14k.purge", when = { flag = "lq14k.purged", is = false } },
    -- the control door's interlock line
    { id = "lq14_interlock", x = 0, y = 0, z = -222, w = 40, d = 10, script = "lq14k.interlock", when = { flag = "lq14k.fed", is = false } },
  },
  props = {
    { id = "pe2_d1_1", piece = "cipher_lab.steel_cylinders", x = -6, y = 0, z = 8, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "cipher_lab.pipe_post_b", x = 10, y = 0, z = 8, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "under.barrels_pair", x = -22, y = 0, z = 14, f = 20, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "cipher_lab.steel_cylinders", x = 54, y = 0, z = 14, f = 0, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "cipher_lab.pipe_post_b", x = 70, y = 0, z = 14, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "under.barrels_pair", x = 38, y = 0, z = 20, f = 20, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    -- the range's PROPELLANT TANKS along the west wall (the disc's steel cylinders), the pump machine, the generator
    { id = "cyl_1", piece = "cipher_lab.steel_cylinders", x = -114, y = 18, z = 0, f = 90 },
    { id = "deck_post1", piece = "cipher_lab.pipe_post_a", x = -102, y = 18, z = -180, f = 0 },
    { id = "deck_post2", piece = "cipher_lab.pipe_post_a", x = -102, y = 18, z = 56, f = 0 },
    { id = "cyl_4", piece = "cipher_lab.steel_cylinder", x = -120, y = 0, z = 60, f = 0 },
    { id = "pump", piece = "cipher_lab.machine_pipes", x = 110, y = 0, z = 50, f = 270, scale = 0.9 },
    { id = "gen", piece = "cipher_lab.generator", x = 150, y = 0, z = -40, f = 270, scale = 0.7 },
    { id = "fan", piece = "cipher_lab.fan_frame", x = -100, y = 40, z = -234, f = 0, solid = false },
    { id = "duct", piece = "cipher_lab.duct_block", x = 90, y = 0, z = -10, f = 0, scale = 0.8 },
    { id = "clamp_1", piece = "cipher_lab.floor_clamp", x = -112, y = 18, z = -150, f = 0, solid = false },
    { id = "clamp_2", piece = "cipher_lab.floor_clamp", x = -112, y = 18, z = -40, f = 0, solid = false },
    { id = "vent_1", piece = "cipher_lab.floor_vent", x = 30, y = 0, z = -40, f = 0, solid = false },
    { id = "vent_2", piece = "cipher_lab.floor_vent", x = -60, y = 0, z = 40, f = 0, solid = false },
    -- the catwalk: the wheel posts, the hose drums
    { id = "post_a", piece = "cipher_lab.pipe_post_a", x = -70, y = 0, z = 104, f = 0 },
    { id = "post_b", piece = "cipher_lab.pipe_post_a", x = 70, y = 0, z = 104, f = 0 },
    { id = "post_c", piece = "cipher_lab.pipe_post_b", x = 120, y = 0, z = -160, f = 0 },
    { id = "barrels_s", piece = "under.barrels_pair", x = -140, y = 0, z = 140, f = 0 },
    { id = "box_s", piece = "under.metal_box", x = 130, y = 0, z = 140, f = 0, scale = 0.8 },
    -- the crew's corner: drums of concentrate, crates
    { id = "drums_c", piece = "under.barrels_shadow", x = 156, y = 0, z = -110, f = 270, solid = false },
    { id = "crates_c", piece = "cipher_lab.metal_crates", x = 40, y = 0, z = -200, f = 0, scale = 0.6 },
    -- lights
    { id = "tube_1", piece = "lights.tube_light", x = -60, y = 58, z = -232, f = 0, solid = false },
    { id = "tube_2", piece = "lights.tube_light", x = 60, y = 58, z = -232, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -168, y = 56, z = -110, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 168, y = 56, z = 90, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 60, z = -234, f = 0, solid = false },
  },
  doors = {
    { id = "to_lobby", x = 0, y = 0, z = 224, r = 10, to = { room = "plus:lq14_lobby", entry = 2 } },
    { id = "to_control", x = 0, y = 0, z = -248, r = 10, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 0, y = 0, z = -250, f = 0 }, to = { room = "plus:lq14_control", entry = 1 }, when = { flag = "lq14k.fed" } }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
