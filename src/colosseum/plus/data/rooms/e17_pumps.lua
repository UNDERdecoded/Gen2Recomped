-- COLOSSEUM+ UMBRAL round 1 room "plus:e17_pumps": THE UMBRAL WORKS, floor B1, room 3 of 8 - THE PUMP HALL (chapter
-- E17, COLOSSEUM_PLUS.md 21.3 / 21.4 P3 + the B1 TAKEOVER). Through the pressure gate from the tank farm. The Cipher
-- lab's panels by reference (D1_labo_B1), the gang's engine blocks and the Cipher machines as the pumps, terminals with
-- live screens (DiscSets). ORIGINAL (plus/umbral/UmbralLook): the BURST TANK, the bank of DARKNESS from it, the
-- DOSING LINE's tubes running down into three glass PODS with captive POKeMON (their disc models by reference), the
-- puffing VENTS. Original: the layout.
--   * the ENGINE BAY (south): two pumps thudding, PUMP HAND DREY (sight), the BURST TANK and its PURGE COLLAR (P3: only a
--     RADIANT POKeMON's light clears it);
--   * the DARKNESS BANK across the middle (blocks until the purge);
--   * the DOSING LINE (north): three pods under the header, a row of VENTS that puff on a beat (hazard: each puff costs
--     the party HP - no heals inside), ADMIN HARROW at the REVERSAL CONSOLE (a double), the console (the B1 TAKEOVER: the
--     whole floor turns to light, the pods open), the STAIR to B2 behind its shutter (a later round).
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover1" }
local PURGED = { flag = "e17.purged" }
return {
  kind = "room",
  id = "plus:e17_pumps",
  base = "M1_houseA_1F",
  title = "PUMP HALL",
  -- 1 = in from the tank farm (south); 2 = back up the stair from B2 (umbral2)
  entries = { { 0, 0, 186, 180 }, { -126, 0, -230, 0 } },
  ground = {
    kind = "hall", x0 = -170, z0 = -300, x1 = 170, z1 = 210,
    wallH = 120,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the stairwell's casing (north-west) and the console's plinth (north-east)
      { -170, -300, -96, -262, 70 },
      { 150, -240, 170, -170, 30 },
    },
    plates = { { -60, 120, 60, 200, 0.6 } },
    clear = { 0.02, 0.01, 0.03 },
    -- umbral2: darker (the tanks' glow and the red lamps are the main light; a cool key for the people)
    light = { amb = { 0.19, 0.17, 0.24 }, inf = { { 0.3, 0.85, 0.4, 0.34, 0.32, 0.42 } },
      pts = { { -140, 70, -10, 0.8, 0.3, 1.1 }, { 0, 60, -100, 0.45, 0.16, 0.7 }, { 0, 56, -246, 0.7, 0.3, 1.05 }, { 120, 60, 80, 0.85, 0.55, 0.35 },
        { -130, 60, 120, 0.85, 0.55, 0.35 }, { 130, 50, -206, 0.45, 0.65, 0.95 }, { 90, 60, -270, 0.7, 0.28, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 12, d = 6, s = "band", base = { h = 7, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 64, h = 4, d = 5, s = "band" } },
        cornice = { h = 9, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          grates = { { -150, -190, 150, -176, s = "band", tint = { 100, 92, 116 } } },
          inlays = { { -40, -276, 40, -226, s = "plate", tint = { 150, 150, 166 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  umbral = {
    section = SECTION,
    -- umbral2 (south-open rule): the BURST TANK stands against the west wall at the bank's south edge and the two DOSE
    -- tanks against the north wall between the pods (round 1 had them in the east bay, in front of the console); every
    -- line runs along the walls, not across the room
    tanks = {
      { id = "burst", x = -140, z = -10, r = 20, h = 70, level = 0.92, lit = PURGED },
      { id = "dose_w", x = 45, z = -278, r = 13, h = 60, level = 0.8 },
      { id = "dose_e", x = 135, z = -278, r = 13, h = 60, level = 0.7 },
    },
    tubes = {
      -- the engines into the burst tank and the dose tanks; the burst tank and the dose tanks up into the DOSING HEADER;
      -- the drops to the pods
      { id = "eng_w", pts = { { -150, 30, 110 }, { -158, 92, 110 }, { -158, 92, -10 }, { -146, 90, -10 } }, r = 2.6 },
      { id = "eng_e", pts = { { 150, 30, 80 }, { 158, 96, 80 }, { 158, 96, -278 }, { 140, 96, -278 } }, r = 2.6 },
      { id = "burst_up", pts = { { -140, 88, -10 }, { -140, 104, -10 }, { -160, 104, -10 }, { -160, 104, -232 }, { -90, 104, -232 } }, r = 3.0 },
      { id = "header", pts = { { -90, 104, -232 }, { 135, 104, -232 } }, r = 3.0, noBoxes = true },
      { id = "dose_up", pts = { { 45, 80, -278 }, { 45, 104, -278 }, { 45, 104, -232 } }, r = 2.4 },
      { id = "dose_up2", pts = { { 135, 80, -278 }, { 135, 104, -278 }, { 135, 104, -232 } }, r = 2.4 },
      { id = "pod_w", pts = { { -90, 104, -232 }, { -90, 104, -250 }, { -90, 44, -250 } }, r = 2.0, speed = 26 },
      { id = "pod_m", pts = { { 0, 104, -232 }, { 0, 104, -250 }, { 0, 44, -250 } }, r = 2.0, speed = 26 },
      { id = "pod_e", pts = { { 90, 104, -232 }, { 90, 104, -250 }, { 90, 44, -250 } }, r = 2.0, speed = 26 },
    },
    pods = {
      { id = "pod_w", x = -90, z = -250, r = 11, h = 28, species = 216, f = 0, free = SECTION },   -- TEDDIURSA
      { id = "pod_m", x = 0, z = -250, r = 11, h = 28, species = 133, f = 0, free = SECTION },     -- EEVEE
      { id = "pod_e", x = 90, z = -250, r = 11, h = 28, species = 77, f = 0, free = SECTION },     -- PONYTA
    },
    clouds = {
      { id = "bank", x0 = -180, z0 = -150, x1 = 180, z1 = -46, h = 60, clear = PURGED },
    },
    vents = {
      -- a continuous line across the dosing walkway, wall to the console's plinth (each puff 22 u round, the beat
      -- staggered so a gap walks along the line - wait for it, or pay for it)
      { id = "v1", x = -158, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 0.0, hurt = 0.08, off = SECTION },
      { id = "v2", x = -116, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 2.6, hurt = 0.08, off = SECTION },
      { id = "v3", x = -74, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 2.2, hurt = 0.08, off = SECTION },
      { id = "v4", x = -32, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 1.8, hurt = 0.08, off = SECTION },
      { id = "v5", x = 10, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 1.4, hurt = 0.08, off = SECTION },
      { id = "v6", x = 52, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 1.0, hurt = 0.08, off = SECTION },
      { id = "v7", x = 94, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 0.6, hurt = 0.08, off = SECTION },
      { id = "v8", x = 136, z = -183, r = 22, period = 3.0, dur = 1.3, phase = 0.2, hurt = 0.08, off = SECTION },
    },
    glows = {
      { -140, 46, 16, 34, a = 0.35, lit = PURGED }, { -90, 20, -238, 16, a = 0.35 }, { 0, 20, -238, 16, a = 0.35 }, { 90, 20, -238, 16, a = 0.35 },
      { 0, 30, -100, 60, a = 0.25 },
    },
    stripes = { { -170, -170, 170, -166 }, { -170, -200, 170, -196 }, { -60, 116, 60, 120 }, { -166, 20, -112, 24 } },
    lamps = { { -150, 50, -261 }, { 150, 50, -296 }, { -40, 50, -296 }, { -166, 50, 60 }, { 166, 50, 20 }, { 166, 50, -120 }, { -166, 50, -120 } },
    grade = { a = 0.07, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_console", room = "D1_garage_1F", set = 3, x = 160, y = 0, z = -220, f = 270, mode = "loop", clip = 1 },
    { id = "e17_term_purge", room = "D1_garage_1F", set = 3, x = -160, y = 0, z = 50, f = 90, mode = "loop", clip = 1 },
  },
  obstacles = {
    -- umbral2: the shutter's control panel beside the stairwell (the stair itself is a door once TAMSIN's code is in)
    { id = "e17_stair_shutter", kind = "sign", x = -84, y = 0, z = -270, f = 0, look = "e17.stair_shut", piece = "cipher_lab.fan_frame" },
  },
  npcs = {
    { id = "e17_drey", char = 30, x = -40, y = 0, z = 80, f = 90, trainer = "e17.drey", sight = 70, name = "e17.drey_name" },
    { id = "e17_harrow", char = 113, x = 104, y = 0, z = -204, f = 180, talk = "e17.talk_harrow", name = "e17.harrow_name", when = { flag = "e17.beat_harrow", is = false } },
    { id = "e17_tamsin_b1", char = 31, x = 40, y = 0, z = -150, f = 180, talk = "e17.talk_tamsin_b1", name = "e17.tamsin_name", when = SECTION },
  },
  triggers = {
    { id = "e17_pumps_in", x = 0, y = 0, z = 160, w = 44, d = 14, script = "e17.pumps" },
    { id = "e17_cloud_edge", x = 0, y = 0, z = -36, w = 300, d = 12, script = "e17.cloud", when = { flag = "e17.purged", is = false } },
    { id = "e17_stair", x = -126, y = 0, z = -244, w = 24, d = 10, script = "e17.stair" },
    -- P3: the purge collar (step up to it); the takeover: the reversal console
    { id = "e17_purge_at", x = -132, y = 0, z = 40, w = 26, d = 10, script = "e17.purge" },
    { id = "e17_console_at", x = 120, y = 0, z = -206, w = 10, d = 22, script = "e17.takeover" },
  },
  props = {
    -- the ENGINE BAY: two pumps (the gang's engine blocks on Cipher machinery), crates, cylinders
    { id = "pump_w", piece = "snagem.hideout_engine", x = -132, y = 0, z = 120, f = 90, scale = 0.14 },
    { id = "pump_e", piece = "snagem.hideout_engine", x = 128, y = 0, z = 80, f = 270, scale = 0.14 },
    { id = "pump_w_m", piece = "cipher_lab.machine_pipes", x = -150, y = 0, z = 160, f = 90 },
    { id = "pump_e_m", piece = "cipher_lab.generator", x = 150, y = 0, z = 130, f = 270 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = 156, y = 0, z = 20, f = 270 },
    { id = "crates", piece = "cipher_lab.metal_crates", x = -90, y = 0, z = 166, f = 90 },
    { id = "vent_a", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = 40, f = 0, solid = false },
    -- the dosing line's vent grilles (the hazard's own spots) and the stair's casing
    { id = "grille_1", piece = "cipher_lab.floor_vent", x = -158, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_2", piece = "cipher_lab.floor_vent", x = -116, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_3", piece = "cipher_lab.floor_vent", x = -74, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_4", piece = "cipher_lab.floor_vent", x = -32, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_5", piece = "cipher_lab.floor_vent", x = 10, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_6", piece = "cipher_lab.floor_vent", x = 52, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_7", piece = "cipher_lab.floor_vent", x = 94, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "grille_8", piece = "cipher_lab.floor_vent", x = 136, y = 0, z = -183, f = 0, solid = false, scale = 0.7 },
    { id = "stair_rail", piece = "under.lamp_platform_small", x = -130, y = 0, z = -280, f = 0, solid = false, scale = 0.6 },
    { id = "purge_collar", piece = "cipher_lab.pipe_post_b", x = -118, y = 0, z = 24, f = 0 },
    { id = "console", piece = "cipher_lab.machine_pipes", x = 140, y = 0, z = -206, f = 270 },
    -- lights
    { id = "tube_n1", piece = "lights.tube_light", x = -50, y = 66, z = -296, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -168, y = 60, z = 100, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 168, y = 60, z = 60, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 70, z = -298, f = 0, solid = false },
  },
  doors = {
    { id = "to_tanks", x = 0, y = 0, z = 232, r = 10, to = { room = "plus:e17_tanks", entry = 2 } },
    -- umbral2: down to B2 (the TUBE WARD) once TAMSIN has the shutter's code (b1_report)
    { id = "to_ward", x = -126, y = 0, z = -256, r = 10, to = { room = "plus:e17_ward", entry = 1 }, when = { flag = "e17.b1_report" },
      look = { room = "M4_out", set = 2, x = -126, y = 0, z = -261, f = 0 } }, -- polishC: the stairwell's door in its casing (hm/HmDoor; was a warp on the bare casing face)
  },
}
