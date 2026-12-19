-- COLOSSEUM+ UMBRAL round 1 room "plus:e17_intake": THE UMBRAL WORKS, floor B1, room 1 of 8 - THE INTAKE BAY (chapter
-- E17, COLOSSEUM_PLUS.md 21.3). Down the freight lift from the WATER BOARD pump house on the Cipher Lab's mesa
-- (overlays/D1_out_e17.lua). A NEW layout (hm/HmGround "hall") ASSEMBLED BY REFERENCE in the Cipher lab's own white
-- panels and circuit walls (D1_labo_B1, as the Glass Annex's lab and Rustgate's deep lab), the disc's lab and Under
-- machinery: the Cipher truck, metal crates, steel cylinders, the generator, terminals with live screens (D1_garage_1F
-- set 3, plus/dischunt/DiscSets), floor vents, tube lights. ORIGINAL (plus/umbral/UmbralLook, built in code): the
-- SHIPMENT TANKS of darkness concentrate and their feed line, the UMBRAL SEAL's film and frame. Original: the layout.
--   * the LIFT PLATFORM (south) and the bay: the truck, drums, crates; WORKS HAND IVO (west) and PETRA (east) - sight;
--   * the STAFF NOOK (south-east): the FIRST-AID KIT, the last free rest (21.5);
--   * the UMBRAL SEAL across the north doorway (P1: a LIGHT POKeMON at the control post's lens) -> the TANK FARM.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local SECTION = { flag = "e17.takeover1" }
return {
  kind = "room",
  id = "plus:e17_intake",
  base = "M1_houseA_1F",
  title = "INTAKE BAY",
  -- 1 = down the freight lift (south); 2 = back from the tank farm (the north doorway)
  entries = { { 0, 0, 182, 180 }, { 0, 0, -200, 0 } },
  ground = {
    kind = "hall", x0 = -160, z0 = -250, x1 = 160, z1 = 210,
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      -- the north wall's two masses either side of the sealed doorway
      { -160, -250, -32, -214, 64 }, { 32, -250, 160, -214, 64 },
      -- the loading dock's edge (west) and the staff nook's partition (east)
      { -160, -40, -132, 120, 12 },
      { 96, 84, 160, 92, 12 }, -- umbral2 (POLISH r8 audit, HIGH): was 40 u - from the default camera it hid Wes in the nook's north lane; now a low partition
    },
    plates = { { -40, 140, 40, 200, 0.6 }, { 100, 100, 156, 196, 0.6 } },
    clear = { 0.02, 0.01, 0.03 },
    -- umbral2: darker - the tanks' violet and the red work lamps are the main light; a cool key keeps people readable
    light = { amb = { 0.21, 0.19, 0.26 }, inf = { { 0.3, 0.85, 0.4, 0.36, 0.34, 0.44 } },
      pts = { { 0, 46, -200, 0.75, 0.3, 1.05 }, { 112, 46, -200, 0.7, 0.28, 1.0 }, { -80, 54, 110, 0.7, 0.66, 0.66 }, { 128, 50, 150, 0.8, 0.74, 0.62 },
        { -110, 40, -120, 0.5, 0.22, 0.75 }, { 0, 40, 30, 0.45, 0.12, 0.12 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 56, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          -- the lift platform's plates and the truck lane's guide lines
          inlays = { { -36, 150, 36, 204, s = "plate", tint = { 170, 172, 186 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          grates = { { -100, -200, -60, -188, s = "band", tint = { 120, 112, 140 } }, { 60, -200, 100, -188, s = "band", tint = { 120, 112, 140 } },
            { -6, -210, 6, 140, s = "band", tint = { 150, 140, 170 } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 116, 136 } },
        apron = { depth = 140, s = "floor", tint = { 130, 128, 146 } },
      },
    },
  },
  -- the Works' machinery (plus/umbral/UmbralLook): the shipment tanks on the east line, their feed header to the north,
  -- the UMBRAL SEAL; all of it turns to light once B1 is taken over
  umbral = {
    section = SECTION,
    -- umbral2: the shipment tanks moved against the NORTH wall masses (round 1 had them on the east side, where they stood
    -- between the default camera and the seal - the south-open rule)
    tanks = {
      { id = "ship1", x = 80, z = -196, r = 11, h = 46 },
      { id = "ship2", x = 112, z = -196, r = 11, h = 46 },
      { id = "ship3", x = 142, z = -194, r = 11, h = 46, level = 0.55 },
    },
    tubes = {
      { id = "riser1", pts = { { 80, 60, -196 }, { 80, 78, -196 } }, r = 1.8, noBoxes = true },
      { id = "riser2", pts = { { 112, 60, -196 }, { 112, 78, -196 } }, r = 1.8, noBoxes = true },
      { id = "riser3", pts = { { 142, 60, -194 }, { 142, 78, -194 } }, r = 1.8, noBoxes = true },
      { id = "header", pts = { { 146, 78, -206 }, { 40, 78, -206 }, { 40, 62, -210 } }, r = 2.6 },
    },
    films = { { id = "seal", x0 = -28, x1 = 28, z = -214, h = 46, open = { flag = "e17.seal" } } },
    glows = {
      { 0, 26, -208, 30, a = 0.42 }, { 112, 30, -180, 26, a = 0.3 }, { 40, 64, -212, 10, a = 0.35 },
    },
    -- umbral2: hazard striping (the lift's edge, the seal's line, the nook) and red status lamps on the walls
    stripes = { { -42, 134, 42, 139 }, { -46, -205, 46, -200 }, { 96, 92, 158, 96 }, { 62, -172, 158, -168 } },
    lamps = { { -150, 50, -212 }, { -60, 50, -212 }, { 156, 48, -100 }, { -156, 48, 0 }, { 156, 48, 60 }, { -156, 48, 120 } },
    grade = { a = 0.06, vignette = 0.6 },
  },
  discSets = {
    { id = "e17_term_nook", room = "D1_garage_1F", set = 3, x = 136, y = 0, z = 172, f = 270, mode = "loop", clip = 1 },
    { id = "e17_term_bay", room = "D1_garage_1F", set = 3, x = -60, y = 0, z = -208, f = 0, mode = "loop", clip = 1 },
  },
  obstacles = {
    { id = "e17_seal_plaque", kind = "sign", x = -48, y = 0, z = -206, f = 0, look = "e17.seal_plaque", piece = "signage.wall_terminal" },
  },
  npcs = {
    { id = "e17_ivo", char = 30, x = -60, y = 0, z = 60, f = 90, trainer = "e17.ivo", sight = 70, name = "e17.ivo_name" },
    { id = "e17_petra", char = 30, x = 70, y = 0, z = -120, f = 270, trainer = "e17.petra", sight = 80, name = "e17.petra_name" },
  },
  triggers = {
    { id = "e17_intake_in", x = 0, y = 0, z = 158, w = 44, d = 14, script = "e17.intake" },
    { id = "e17_aid", x = 130, y = 0, z = 128, w = 14, d = 10, script = "e17.first_aid" },
    -- P1: stepping up to the film (the control post's lens beside it)
    { id = "e17_seal_at", x = 0, y = 0, z = -198, w = 52, d = 10, script = "e17.seal" },
  },
  props = {
    -- the bay: the Cipher truck at the dock, drums and crates
    { id = "truck", piece = "cipher_lab.cipher_truck", x = -100, y = 0, z = 60, f = 0 },
    { id = "crates_w", piece = "cipher_lab.metal_crates", x = -126, y = 0, z = -100, f = 90 },
    { id = "cyls_w", piece = "cipher_lab.steel_cylinders", x = -140, y = 0, z = -150, f = 90 },
    { id = "drums_w", piece = "under.barrels_shadow", x = -120, y = 0, z = 160, f = 90, solid = false },
    { id = "drums_e", piece = "under.barrels_pair", x = 100, y = 0, z = -96, f = 270 },
    { id = "gen", piece = "cipher_lab.generator", x = 146, y = 0, z = -150, f = 270 },
    { id = "crates_n", piece = "under.crate_stack", x = -136, y = 0, z = -194, f = 0 }, -- umbral2 (POLISH r8 audit): off the west lane
    { id = "vent_1", piece = "cipher_lab.floor_vent", x = -40, y = 0, z = -40, f = 0, solid = false },
    { id = "vent_2", piece = "cipher_lab.floor_vent", x = 40, y = 0, z = -100, f = 0, solid = false },
    -- the staff nook: a bench, a locker row, the kit
    { id = "nook_bench", piece = "original3.workbench", x = 140, y = 0, z = 110, f = 270 },
    { id = "nook_kit", piece = "pyrite.crate_pair", x = 146, y = 0, z = 132, f = 270, scale = 0.45 },
    -- the seal's control post with its lens
    { id = "seal_post", piece = "cipher_lab.pipe_post_b", x = 42, y = 0, z = -208, f = 0 },
    -- lights
    { id = "tube_n1", piece = "lights.tube_light", x = -90, y = 56, z = -212, f = 0, solid = false },
    { id = "tube_n2", piece = "lights.tube_light", x = -136, y = 58, z = -213, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -158, y = 56, z = 40, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 158, y = 56, z = 140, f = 270, solid = false },
    { id = "red_bar", piece = "lights.red_light_bar", x = 0, y = 60, z = -216, f = 0, solid = false },
  },
  doors = {
    { id = "to_surface", x = 0, y = 0, z = 232, r = 10, to = { room = "D1_out", entry = 1, building = "e17_headhouse" } },
    { id = "to_tanks", x = 0, y = 0, z = -238, r = 10, to = { room = "plus:e17_tanks", entry = 1 }, when = { flag = "e17.seal" } },
  },
}
