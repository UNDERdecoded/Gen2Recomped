-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_dock": THE HALO PLATFORM - DOCKING RING (LQ14 The Fallen Star, COLOSSEUM_PLUS.md
-- 22). The SKYLARK II docks at its south port. A derelict orbital waystation MARRICK's crew lives in: emergency lamps,
-- frost on the bulkheads, the gravity ring still turning here. A NEW room (hm/HmGround "hall") in the Cipher lab's panels
-- by reference, dark (the black of space past the walls); ORIGINAL (plus/space/SpaceLook): the starfield and EARTH
-- behind it, the WINDOWS on the north wall, the HULL BREACH (stars through torn plating, air streaming into it), the O2
-- meter, the grab rails.
--   * the AIRLOCK (south): the inner hatch is shut until it is cycled (AIRLOCK CONTROL: YES -> pumps, lamps, open);
--   * the RING: bulkheads force the way through one gap where the HULL BREACH has opened - O2 drains over the ring until
--     a STEEL-type POKeMON pulls a hull plate over it (TYPE PUZZLE `metal_plate`, gap; the loan POKeMON otherwise); out of
--     air = back at the airlock with a full tank (no damage);
--   * VOID HAND PIKE (sight) past the breach -> the DRIFT BAY (north).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local SEALED = { flag = "lq14.breach" }
return {
  kind = "room",
  id = "plus:lq14_dock",
  base = "M1_houseA_1F",
  title = "DOCKING RING",
  -- 1 = in from the SKYLARK's hatch (south); 2 = back from the drift bay (north)
  entries = { { 0, 0, 180, 180 }, { 0, 0, -224, 0 } },
  ground = { portalsE = { { x = 0, z = -250, w = 18, h = 25, frame = 15, face = 0, kind = "steel", depth = 14 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "hall", camCut = { h = 12 }, -- deoxys1: the POLISH audit's c SOUTH rows - walls south of a walk drawn as low shelves (collision unchanged)
    x0 = -160, z0 = -250, x1 = 160, z1 = 210,
    wallH = 76,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 24 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -160, -214, -130, -190, 70 }, -- polishE3: corner mass (NW; shape standard 23 - no square corners)
      { 130, -214, 160, -190, 70 }, -- polishE3: corner mass (NE; shape standard 23 - no square corners)
      { 130, 150, 160, 210, 40 }, -- polishE3: corner mass (SE; shape standard 23 - no square corners)
      { -160, 150, -130, 210, 40 }, -- polishE3: corner mass (SW; shape standard 23 - no square corners)
      -- the north wall's masses (the windows) either side of the drift bay's hatch
      { -160, -250, -24, -214, 70 }, { 24, -250, 160, -214, 70 },
      -- the AIRLOCK's inner bulkhead (its hatch is the gate between)
      { -160, 112, -30, 128, 40 }, { 30, 112, 160, 128, 40 },
      -- the RING's bulkheads: the one way through is the gap where the breach is
      { -160, -44, -34, 4, 30 }, { 34, -44, 160, 4, 30 },
      -- polishwrap1 (POLISH E's leftover: the hall read as one rectangle from the default / zoomed camera): wall bays and
      -- column pairs break the long side walls into steps and alcoves (shape standard 23); every prop / person / trigger kept clear
      { 136, 60, 160, 84, 50, pw1 = true }, { -160, -84, -138, -56, 50, pw1 = true }, { 138, -84, 160, -56, 50, pw1 = true },
      -- deoxys1 (no square boxes): THE HUB - the ring runs round it, west and east lanes to the drift bay's hatch;
      -- its angled corners (stepped boxes)
      { -76, -186, 76, -96, 64 }, { -90, -176, -76, -106, 50 }, { 76, -176, 90, -106, 50 },
      -- the airlock lobby's raised lockers bench (south-east) and the ring's raised MAINTENANCE WALK (west, a step up)
    },
    levels = { { -160, 30, -110, 112, 8 } },
    ramps = { { -110, 60, -86, 90, 8, 0, axis = "x" } },
    plates = { { -30, 128, 30, 206, 0.6 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.22, 0.23, 0.28 }, inf = { { -0.3, 0.8, -0.5, 0.5, 0.55, 0.68 } },
      pts = { { 0, 46, 170, 0.9, 0.55, 0.35 }, { 0, 40, -20, 0.95, 0.3, 0.25 }, { -100, 46, -150, 0.45, 0.55, 0.8 }, { 100, 46, -150, 0.45, 0.55, 0.8 },
        { -110, 40, 70, 0.55, 0.5, 0.45 }, { 110, 40, 70, 0.55, 0.5, 0.45 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 56, w = 8, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 50, h = 3, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -26, 132, 26, 204, s = "plate", tint = { 160, 160, 174 } } --[[ polishwrap1: no raised band frame (it boxed the way in: the hall read as a rectangle from the default camera) ]] },
          grates = { { -14, -210, 14, 108, s = "band", tint = { 96, 96, 110 } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    sky = { stars = 1400, seed = 41, earth = { dir = { 0.45, 0.32, -1 }, size = 18, sun = { -0.7, 0.4, 0.6 } }, sun = { dir = { -0.9, 0.6, -0.5 }, size = 2.5 } },
    windows = { { x0 = -148, x1 = -40, z = -214, y0 = 14, y1 = 58, earth = 0.75 }, { x0 = 40, x1 = 148, z = -214, y0 = 14, y1 = 58, earth = 0.2 },
      { x0 = -66, x1 = 66, z = -96, y0 = 12, y1 = 50, earth = 0.5 } }, -- (the hub's lounge window faces the airlock)
    stage = 2,
    breaches = { { x0 = -30, z0 = -40, x1 = 30, z1 = 0, sealed = SEALED } },
    air = { secs = 40, zones = { { x0 = -160, z0 = -110, x1 = 160, z1 = 110, sealed = SEALED } }, home = { x = 0, z = 150, f = 180 } },
    rails = { { x = -100, z = 136, w = 36 }, { x = 100, z = 136, w = 36 }, { x = -60, z = -56, w = 30 }, { x = 60, z = -56, w = 30 } },
    grade = { 0.55, 0.7, 1.0, 0.05 },
    cables = { { pts = { { -156, 60, 100 }, { -156, 60, -200 } }, pipe = true, r = 1.8 }, { pts = { { 156, 64, 100 }, { 156, 64, -200 } }, sag = 3 } }, -- deoxys2
    steam = { { 0, 2, -20, rate = 2, vy = 4, life = 1.4, c = { 0.8, 0.9, 1.0 }, when = { flag = "lq14.breach" } } }, -- frost off the sealed plate
  },
  look = { pools = { { 0, 160, 40, c = { 1.0, 0.7, 0.45 }, a = 0.16 }, { 0, -20, 50, c = { 1.0, 0.35, 0.3 }, a = 0.14 }, { -100, -150, 36, c = { 0.5, 0.6, 1.0 }, a = 0.12 } } }, -- deoxys2
  obstacles = {
    -- the AIRLOCK's inner hatch: open once cycled
    { id = "lq14_airlock_gate", kind = "gate", piece = "station_pole.blast_shutter", scale = 1.0, x = 0, y = 0, z = 120, w = 60, d = 10, when = { flag = "lq14.airlock" }, look = "lq14.airlock_look" }, -- polishE: a steel blast shutter (was the quarry gate's sandstone courses)
    -- THE HULL BREACH (TYPE PUZZLE: STEEL - a plate pulled over the gap; the loan POKeMON otherwise)
    { id = "lq14_breach_plate", kind = "type", thing = "metal_plate", x = 0, y = 0, z = -20, f = 0, w = 64, d = 44, gap = "pit", flag = "lq14.breach",
      look = "lq14.breach_look", hint = "lq14.breach_hint", solvedLine = "lq14.breach_solved", doneLook = "lq14.breach_done" },
    { id = "lq14_breach_sign", kind = "sign", x = -48, y = 0, z = 12, f = 0, look = "lq14.breach_warn", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "lq14_pike", char = 30, x = -118, y = 0, z = -110, f = 0, trainer = "lq14.pike", sight = 76, name = "lq14.pike_name" },
  },
  triggers = {
    { id = "lq14_dock_in", x = 0, y = 0, z = 168, w = 44, d = 14, script = "lq14.dock" },
    { id = "lq14_airlock_at", x = 0, y = 0, z = 138, w = 44, d = 10, script = "lq14.airlock", when = { flag = "lq14.airlock", is = false } },
  },
  props = {
    { id = "pe2_d1_1", piece = "cipher_lab.generator", x = -42, y = 0, z = 174, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "cipher_lab.steel_cylinders", x = -26, y = 0, z = 180, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "signage.screen_green", x = -56, y = 0, z = 178, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "cipher_lab.generator", x = 42, y = 0, z = 168, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "cipher_lab.steel_cylinders", x = 58, y = 0, z = 174, f = 90, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "signage.screen_green", x = 28, y = 0, z = 172, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    -- the airlock: suit lockers, the emergency kit, the hatch's lamps
    { id = "lock_w1", piece = "interiors.locker", x = -150, y = 0, z = 142, f = 90 }, -- polishE3: moved off the new corner mass
    { id = "lock_w2", piece = "interiors.locker", x = -122, y = 0, z = 170, f = 90 }, -- polishE3: moved off the new corner mass
    { id = "lock_e1", piece = "interiors.locker", x = 150, y = 0, z = 142, f = 270 }, -- polishE3: moved off the new corner mass
    { id = "kit", piece = "legends.trail_box", x = 122, y = 0, z = 190, f = 270, scale = 0.8 }, -- polishE3: moved off the new corner mass
    { id = "lamp_al", piece = "lights.red_light_bar", x = 0, y = 44, z = 112, f = 0, scale = 0.8, solid = false },
    -- the ring: the crew's crates and cylinders against the walls, a dead terminal, frost-rimed ducts
    { id = "crates_w", piece = "cipher_lab.metal_crates", x = -140, y = 8, z = 90, f = 90, scale = 0.7 },
    { id = "walk_post", piece = "cipher_lab.pipe_post_a", x = -112, y = 8, z = 40, f = 0 },
    { id = "cyl_e", piece = "cipher_lab.steel_cylinders", x = 140, y = 0, z = 50, f = 270 },
    { id = "box_e", piece = "under.metal_box", x = 120, y = 0, z = 90, f = 0, scale = 0.7 },
    { id = "duct_w", piece = "cipher_lab.duct_block", x = -146, y = 0, z = -170, f = 90, scale = 0.7 },
    { id = "gen_e", piece = "cipher_lab.generator", x = 144, y = 0, z = -150, f = 270, scale = 0.6 },
    { id = "crates_n", piece = "interiors.crate_stack_small", x = -122, y = 0, z = -190, f = 0 }, -- polishE3: moved off the new corner mass
    { id = "barrels_n", piece = "under.barrels_pair", x = 122, y = 0, z = -190, f = 0 }, -- polishE3: moved off the new corner mass
    { id = "vent_1", piece = "cipher_lab.floor_vent", x = -60, y = 0, z = 70, f = 0, solid = false },
    { id = "vent_2", piece = "cipher_lab.floor_vent", x = 116, y = 0, z = -80, f = 0, solid = false },
    { id = "clamp", piece = "cipher_lab.floor_clamp", x = 120, y = 0, z = -60, f = 0, solid = false },
    -- lights (emergency)
    { id = "tube_w", piece = "lights.tube_light_b", x = -158, y = 46, z = 40, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 158, y = 46, z = -60, f = 270, solid = false },
    { id = "red_n", piece = "lights.red_light_bar", x = 0, y = 62, z = -216, f = 0, solid = false },
    { id = "red_bk", piece = "lights.red_light_bar", x = -60, y = 32, z = 6, f = 0, scale = 0.7, solid = false },
  },
  discSets = {
    { id = "lq14_term_dock", room = "D1_garage_1F", set = 3, x = 148, y = 0, z = -160, f = 270, mode = "loop", clip = 1 },
  },
  doors = {
    { id = "to_cabin", x = 0, y = 0, z = 228, r = 10, to = { room = "plus:lq14_cockpit", entry = 3 } },
    { id = "to_drift", x = 0, y = 0, z = -240, r = 10, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 0, y = 0, z = -238, f = 0 }, to = { room = "plus:lq14_drift", entry = 1 }, when = SEALED }, -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
