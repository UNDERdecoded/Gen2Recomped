-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_cockpit": the SKYLARK II's CABIN (LQ14 The Fallen Star, COLOSSEUM_PLUS.md 22).
-- Boarded from the range's gantry lift; the whole flight runs from quests/lq14.lua's `board` script: the COUNTDOWN (the
-- T-minus HUD, the cabin's rumble), the liftoff seen from the yard, then back in here for the ASCENT (the window's sky
-- darkens, the first stars), ORBIT (Earth's curved limb, the blue rim) and the DOCKING approach (the HALO PLATFORM's lit
-- modules growing in the glass) - plus/space/SpaceLook's window stages driven by the + var lq14.stage. A small NEW room
-- (hm/HmGround "hall") in the Cipher lab's panels by reference; the disc's desks / chairs / screens / terminals as the
-- crew stations; ORIGINAL: the window and its frame, the sky in it.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 30 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 30 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
return {
  kind = "room",
  id = "plus:lq14_cockpit",
  base = "M1_houseA_1F",
  title = "SKYLARK II",
  -- 1 = boarded (the countdown); 2 = back in after the liftoff shot (the ascent); 3 = from the platform's docking ring
  -- 4 = deoxys2: the lander's descent / the way home (scripted: the window's stages 4-5 and back)
  entries = { { 0, 0, -16, 180 }, { 0, 0, -16, 180 }, { 0, 0, 40, 180 }, { 0, 0, -16, 180 } },
  ground = {
    kind = "hall", camCut = { h = 12 }, x0 = -110, z0 = -120, x1 = 110, z1 = 110,
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 20 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = FLOOR },
    walls = {
      { -110, -120, 110, -84, 84 },
      -- the two crew stations either side of the seats
      { -110, -84, -62, -50, 14 }, { 62, -84, 110, -50, 14 },
      -- deoxys2 (coordinator: "reads bare"): the cabin's AFT corners chamfered (equipment bays), the side bulkheads' racks
      { -110, 70, -84, 110, 14 }, { 84, 70, 110, 110, 14 }, { -110, -50, -100, 70, 30 }, { 100, -50, 110, 70, 30 }, -- (the aft bays low: the audit's c SOUTH)
    },
    -- deoxys2: the PILOTS' DAIS under the window (6 u up) and its step down to the cabin floor
    levels = { { -48, -84, 48, -30, 6 } },
    blocks = { { -44, -84, 44, -72 }, { -98, -50, -62, -38 }, { 62, -50, 98, -38 } }, -- the consoles (SpaceLook draws them)
    ramps = { { -16, -30, 16, -20, 6, 0, axis = "z" } },
    plates = { { -30, -20, 30, 90, 0.6 } },
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.34, 0.34, 0.4 }, inf = { { 0.2, 0.8, -0.5, 0.6, 0.62, 0.7 } },
      pts = { { 0, 50, -70, 0.7, 0.75, 0.9 }, { -80, 40, -60, 0.9, 0.6, 0.3 }, { 80, 40, -60, 0.4, 0.9, 0.6 }, { 0, 46, 60, 0.7, 0.7, 0.75 } } },
    polish = {
      faces = false,
      hall = {
        skirting = { h = 6, d = 1.5, s = "plate" },
        cornice = { h = 6, d = 4, s = "band" },
        floor = { ao = { w = 14, a = 0.5 } },
        rim = { w = 90, s = "band", face = "wall", tint = { 120, 120, 136 } },
        apron = { depth = 100, s = "floor", tint = { 120, 120, 136 } },
      },
    },
  },
  space = {
    windows = { { x0 = -84, x1 = 84, z = -84, y0 = 18, y1 = 70, earth = 0.55 } },
    stageVar = "lq14.stage", stage = 0,
    count = "lq14.count", shake = "lq14.shake",
    -- deoxys2: the flight deck's CONSOLES (screens alive), cable runs along the bulkheads, a hissing coolant vent
    screenLit = { flag = "lq14k.takeover" }, -- (the range is Wes's again by now: the screens run clean green)
    consoles = { { -44, -84, 44, -72, h = 10, y = 6, screens = 4 }, { -98, -50, -62, -38, h = 10, screens = 2 }, { 62, -50, 98, -38, h = 10, screens = 2 } },
    cables = {
      { pts = { { -106, 70, -80 }, { -106, 70, 60 }, { -60, 76, 100 } }, sag = 2 },
      { pts = { { 106, 70, -80 }, { 106, 70, 60 }, { 60, 76, 100 } }, sag = 2 },
      { pts = { { -80, 80, -84 }, { 80, 80, -84 } }, pipe = true, r = 1.8 },
      { pts = { { -96, 4, -50 }, { -96, 4, 60 } }, pipe = true, r = 1.4 },
    },
    steam = { { 96, 4, 64, rate = 2, vy = 10, life = 1.8 } },
  },
  umbral = {
    stripes = { { -48, -32, 48, -29 }, { -30, 86, 30, 90 } },
    lamps = { { -108, 56, -20 }, { 108, 56, -20 }, { 0, 82, 0 } },
  },
  look = {
    pools = { { 0, -60, 46, c = { 0.6, 0.8, 1.0 }, a = 0.18 }, { -80, -40, 26, c = { 1.0, 0.8, 0.4 }, a = 0.14 }, { 80, -40, 26, c = { 0.5, 1.0, 0.7 }, a = 0.14 }, { 0, 70, 30, c = { 1.0, 0.85, 0.6 }, a = 0.12 } },
    glows = { { -60, 66, -84, 3, c = { 1.0, 0.3, 0.2 }, a = 0.8, pulse = 1.5 }, { 60, 66, -84, 3, c = { 0.3, 1.0, 0.4 }, a = 0.8 } },
  },
  obstacles = {
    { id = "lq14_cabin_panel", kind = "sign", x = 62, y = 0, z = -48, f = 0, look = "lq14.cabin_look", piece = "signage.wall_terminal" },
  },
  triggers = {
    { id = "lq14_cabin_radio", x = -60, y = 0, z = -26, w = 14, d = 10, script = "lq14.cabin" },
  },
  props = {
    { id = "pe2_d1_1", piece = "interiors.locker", x = 36, y = 0, z = 20, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "interiors.locker", x = 46, y = 0, z = 20, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "under.metal_box", x = 24, y = 0, z = 26, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "interiors.locker", x = -36, y = 0, z = 20, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "interiors.locker", x = -26, y = 0, z = 20, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "under.metal_box", x = -48, y = 0, z = 26, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "seat_l", piece = "interiors.office_chair", x = -20, y = 6, z = -50, f = 180, solid = false },
    { id = "seat_r", piece = "interiors.office_chair", x = 20, y = 6, z = -50, f = 180, solid = false },
    -- deoxys2: the cabin's kit - suit lockers, strapped crates, cylinders, a first-aid box, the hatch lamp, overhead tubes
    { id = "ck_lock3", piece = "interiors.locker", x = -100, y = 0, z = 50, f = 90 },
    { id = "ck_cyl", piece = "cipher_lab.steel_cylinder", x = 90, y = 14, z = 90, f = 0, scale = 0.8 },
    { id = "ck_crates", piece = "interiors.crate_stack_small", x = -70, y = 0, z = 96, f = 0, scale = 0.7 },
    { id = "ck_kit", piece = "legends.trail_box", x = 70, y = 0, z = 100, f = 0, scale = 0.6 },
    { id = "ck_tube2", piece = "lights.tube_light_b", x = -108, y = 50, z = 20, f = 90, solid = false },
    { id = "ck_tube3", piece = "lights.tube_light_b", x = 108, y = 50, z = 20, f = 270, solid = false },
    { id = "ck_vent", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = 40, f = 0, solid = false },
    { id = "ck_clamp", piece = "cipher_lab.floor_clamp", x = -40, y = 0, z = 60, f = 0, solid = false },

    { id = "scr_l", piece = "signage.screen_green", x = -86, y = 14, z = -72, f = 0, scale = 0.6, solid = false },
    { id = "scr_r", piece = "signage.screen_green", x = 86, y = 14, z = -72, f = 0, scale = 0.6, solid = false },
    { id = "panel", piece = "signage.lit_panel", x = 0, y = 0, z = -90, f = 0, scale = 0.9, solid = false },
    { id = "lock_l", piece = "interiors.locker", x = -100, y = 0, z = 20, f = 90 },
    { id = "lock_r", piece = "interiors.locker", x = 100, y = 0, z = 20, f = 270 },
    { id = "box_l", piece = "under.metal_box", x = -96, y = 0, z = 70, f = 0, scale = 0.6 },
    { id = "tube", piece = "lights.tube_light", x = 0, y = 76, z = -86, f = 0, solid = false },
    { id = "red", piece = "lights.red_light_bar", x = 0, y = 76, z = -86, f = 0, scale = 0.7, solid = false },
  },
  doors = {
    -- the docking hatch (aft): only once docked
    { id = "to_dock", x = 0, y = 0, z = 128, r = 10, to = { room = "plus:lq14_dock", entry = 1 }, when = { flag = "lq14.docked" } },
  },
}
