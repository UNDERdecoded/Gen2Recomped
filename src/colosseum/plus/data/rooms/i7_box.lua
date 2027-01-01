-- COLOSSEUM+ LEGENDS round 11 room "plus:i7_box": THE IRONHOLLOW SIGNAL BOX (chapter I7 "Freight Line", room 2 of the
-- depot). The old ore line's signal box at the platform's east end: a lever frame along the north windows, the route board,
-- the block instruments, the signalwoman's desk. ASSEMBLED BY REFERENCE: the Stand diner's plank floor (S1_shop_1F), the
-- Cipher lab's wall bands, the disc's generators / racks / pipes; the levers wear the Cipher lab's pipe posts
-- (legends/LegendField legendSkins). Original: the layout, the room life (legends/LegendLife).
--   * the INTERLOCK is dead: an ELECTRIC-type POKeMON charges its battery (TYPE PUZZLE `generator`, the loan POKeMON
--     otherwise) and the lever frame's gate opens (i7.interlock);
--   * THE LEVER FRAME (puzzle/GymMech14 `statue` trial): the ROUTE BOARD gives the order for "SIDING B4" - 3, 1, 4, 2
--     (levers numbered west to east); a wrong lever throws them all back; the last one latches i7.points (the freight runs
--     into the dead-end siding under the hill);
--   * the signalwoman TESS (Shadow SABLEYE) at her desk; SQ39's second manifest page in the desk's tray.
local FLOOR = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }        -- Pyrite's worn concrete (the box floor)
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local PATCH = { room = "M2_out", mat = 7, px = { 912, 562, 110, 76 }, tile = 30 } -- im1: the outside's own plates
local BEAM = { room = "M2_out", mat = 7, px = { 498, 626, 244, 60 }, tile = 40 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local TRIAL = "i7_levers"
return {
  kind = "room",
  id = "plus:i7_box",
  base = "M1_houseA_1F",
  title = "SIGNAL BOX",
  entries = { { 0, 0, 100, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -130, z0 = -130, x1 = 130, z1 = 130,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    openWalls = true, -- im1 (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles"): im1.sigbox_hall is the four walls: the outside's patched plates, beams and shuttered windows
    wallH = 92,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = PATCH, band = { room = "M2_out", mat = 7, px = { 498, 626, 244, 60 }, tile = 40, h = 4 }, trim = BEAM, plate = IRON },
    walls = {
      -- the LEVER GALLERY (north): its rail either side of the gate
      { -130, -82, -26, -76, 14 }, { 26, -82, 130, -76, 14 },
    },
    clear = { 0.05, 0.04, 0.04 },
    light = { amb = { 0.46, 0.42, 0.4 }, inf = { { -0.5, 0.6, 0.5, 0.9, 0.62, 0.42 } },
      pts = { { 0, 44, -100, 1.0, 0.8, 0.5 }, { -90, 40, 50, 0.9, 0.78, 0.55 }, { 90, 40, 50, 0.9, 0.78, 0.55 } } },
    polish = {
      faces = false,
      hall = {
        floor = { ao = { w = 16, a = 0.5 } },
        apron = { depth = 140, s = "floor", tint = { 120, 100, 86 } },
      },
    },
  },
  look = {
    cam = { dist = 215, pitch = 0.70 }, -- im1: the walls are in the picture
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -58, -15, 14, 8, 179, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { 97, -96, 7, 5, 136, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 91, 89, 15, 12, 163, kind = "pebbles", c = { 60, 40, 26 }, a = 0.40 },
      { 57, 105, 15, 10, 96, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { -74, 65, 12, 8, 155, kind = "oil", c = { 24, 22, 22 }, a = 0.30 },
      { 47, -32, 15, 14, 63, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { -39, 40, 12, 11, 305, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 55, 102, 11, 11, 328, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -77, 52, 17, 10, 24, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { -10, -90, 17, 15, 150, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -92, -96, 15, 10, 159, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 94, -109, 12, 9, 290, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 61, -89, 15, 12, 211, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { 88, -100, 8, 8, 101, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 48, 48, 9, 6, 338, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { 51, -0, 12, 12, 237, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { 109, -100, 7, 5, 110, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 28, -13, 14, 14, 350, kind = "oil", c = { 24, 22, 22 }, a = 0.31 } },
    pools = { { 0, -124, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, -100, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { -90, 50, 34, c = { 0.90, 0.78, 0.55 }, a = 0.22 }, { 90, 50, 34, c = { 0.90, 0.78, 0.55 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -130, z0 = -130, x1 = 130, z1 = 130, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { -100, 30, 40, 8, c = { 1.0, 0.5, 0.2 }, a = 0.5, pulse = 3, when = { flag = "i7.interlock", is = false } },  -- the dead battery's tell-tale
      { -100, 30, 40, 10, c = { 0.5, 0.9, 1.0 }, a = 0.45, when = { flag = "i7.interlock" } },
      { 0, 52, -120, 26, c = { 1.0, 0.55, 0.3 }, a = 0.22 },                                                       -- dusk through the north windows
      { -60, 24, -60, 6, c = { 1.0, 0.25, 0.2 }, a = 0.6, pulse = 2, when = { flag = "i7.points", is = false } },     -- the route board: danger
      { -60, 24, -60, 6, c = { 0.3, 1.0, 0.4 }, a = 0.6, pulse = 2, when = { flag = "i7.points" } },                  -- clear for B4
    },
    grade = { 1.0, 0.86, 0.72, 0.05, vignette = 0.3 },
  },
  obstacles = {
    -- the interlock's battery: an ELECTRIC type charges it; it opens the lever gallery's gate
    { id = "i7_interlock", kind = "type", thing = "generator", x = -100, y = 0, z = 30, f = 90, flag = "i7.interlock", opens = "i7_lever_gate",
      look = "i7.interlock_look", hint = "i7.interlock_hint", solvedLine = "i7.interlock_solved", doneLook = "i7.interlock_done" },
    { id = "i7_lever_gate", kind = "gate", x = 0, y = 0, z = -79, w = 52, d = 8, when = { flag = "i7.interlock" }, look = "i7.gate_look" },
    -- THE LEVER FRAME: thrown in the ROUTE BOARD's order for SIDING B4 (3, 1, 4, 2; levers numbered west to east)
    { id = "lever_1", kind = "statue", trial = TRIAL, order = 2, of = 4, x = -66, y = 0, z = -110, f = 0, flag = "i7.points", look = "i7.lever_look", doneLine = "i7.points_done" },
    { id = "lever_2", kind = "statue", trial = TRIAL, order = 4, of = 4, x = -22, y = 0, z = -110, f = 0, flag = "i7.points", look = "i7.lever_look", doneLine = "i7.points_done" },
    { id = "lever_3", kind = "statue", trial = TRIAL, order = 1, of = 4, x = 22, y = 0, z = -110, f = 0, flag = "i7.points", look = "i7.lever_look", doneLine = "i7.points_done" },
    { id = "lever_4", kind = "statue", trial = TRIAL, order = 3, of = 4, x = 66, y = 0, z = -110, f = 0, flag = "i7.points", look = "i7.lever_look", doneLine = "i7.points_done" },
    { id = "i7_route", kind = "sign", x = -60, y = 0, z = -62, f = 0, look = "i7.route_board", piece = "signage.lit_panel" },
  },
  legendSkins = {
    { id = "lever_1", piece = "cipher_lab.pipe_post_a", scale = 0.8 }, { id = "lever_2", piece = "cipher_lab.pipe_post_a", scale = 0.8 },
    { id = "lever_3", piece = "cipher_lab.pipe_post_a", scale = 0.8 }, { id = "lever_4", piece = "cipher_lab.pipe_post_a", scale = 0.8 },
    { id = "i7_interlock", piece = "outskirt.generator_slab", scale = 0.7 },
  },
  npcs = {
    { id = "i7_tess", char = 19, x = 70, y = 0, z = 10, f = 270, trainer = "i7.tess", sight = 70, name = "i7.tess_name" },
  },
  triggers = {
    { id = "i7_box_in", x = 0, y = 0, z = 90, w = 40, d = 12, script = "i7.box" },
    { id = "sq39_p2", x = 104, y = 0, z = 70, w = 18, d = 12, script = "sq39.p2", when = { flag = "i7.asked" } },
  },
  props = {
    { id = "im1_walls", piece = "im1.sigbox_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "l11_1", piece = "interiors.crate_stack_small", x = -95, y = 0, z = -32, f = 130, scale = 0.86 }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.steel_cylinder", x = -85, y = 0, z = -35, f = 348, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "cipher_lab.floor_clamp", x = -1, y = 0, z = -20, f = 135, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = 4, y = 0, z = -11, f = 232, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "interiors.crate_stack_small", x = -44, y = 0, z = 14, f = 326, scale = 0.88 }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.steel_cylinder", x = -47, y = 0, z = 24, f = 145, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.metal_crate", x = 10, y = 0, z = 50, f = 0, scale = 0.70 }, -- l11gen
    { id = "l11_8", piece = "under.crate_stack", x = 111, y = 0, z = -14, f = 122, scale = 0.60 }, -- l11gen
    { id = "l11_9", piece = "cipher_lab.duct_block", x = 119, y = 0, z = 27, f = 191, scale = 1.03 }, -- l11gen
    { id = "l11_10", piece = "under.metal_box", x = -50, y = 0, z = 102, f = 133, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_11", piece = "under.metal_box", x = 75, y = 0, z = 113, f = 56, scale = 1.02 }, -- l11gen
    -- the north windows' sill (the levers stand below it), the block instruments, the desk, the stove, maps
    { id = "b_rack1", piece = "legends.relay_rack", x = -110, y = 0, z = -120, f = 0, scale = 0.8 },
    { id = "b_rack2", piece = "legends.relay_rack", x = 110, y = 0, z = -120, f = 0, scale = 0.8 },
    { id = "b_desk", piece = "interiors.desk", x = 104, y = 0, z = 56, f = 270 },
    { id = "b_chair", piece = "interiors.office_chair", x = 86, y = 0, z = 56, f = 90, solid = false },
    { id = "b_shelf", piece = "interiors.bookshelf_desk", x = 120, y = 0, z = 100, f = 270 },
    { id = "b_stove", piece = "pyrite.water_tank", x = -116, y = 0, z = 104, f = 0, scale = 0.28 },
    { id = "b_tube1", piece = "lights.tube_light", x = 0, y = 60, z = -128, f = 0, solid = false },
    { id = "b_clock", piece = "signage.screen_green", x = 60, y = 30, z = -128, f = 0, solid = false },
    { id = "b_cyl", piece = "cipher_lab.steel_cylinders", x = -120, y = 0, z = -10, f = 0, scale = 0.7 },
    { id = "b_crates", piece = "interiors.crate_stack_small", x = -112, y = 0, z = 70, f = 0 },
    { id = "b_pipes", piece = "pyrite.pipe_l", x = 126, y = 0, z = -40, f = 270, solid = false },
  },
  doors = {
    { id = "box_out", x = 0, y = 0, z = 152, r = 10, to = { room = "plus:i7_platform", entry = 3 } },
  },
  finds = {
    { id = "i7_find_box", x = -120, z = -100, item = 69, n = 1, hidden = true },   -- PP UP behind the rack (hidden)
  },
}
