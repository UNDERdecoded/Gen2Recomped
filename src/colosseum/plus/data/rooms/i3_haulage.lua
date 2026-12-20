-- COLOSSEUM+ LEGENDS round 7 room "plus:i3_haulage": THE RUSTGATE MINE, room 2 of 7 (5 built) - THE HAULAGE SHAFT
-- (chapter I3 "Rustgate", COLOSSEUM_PLUS.md 9 #5 "mine-cart ride"). The mine's great inclined shaft: the TOP STATION
-- (north, a rock shelf 64 u up, in from the adit) and the BOTTOM STATION (south, on the shaft floor, out to the ore
-- gallery), joined only by the DOWN LINE - an ore cart on rails that drops along the west face and swings across the
-- shaft floor on timber trestles. ASSEMBLED BY REFERENCE as the adit (Pyrite's rock / dirt / iron, the Under's timber,
-- the police station's rail strip); the track is the GymMech14 rider's own rails. Original: the layout.
--   * TOP STATION: a CIPHER PEON; the POINTS lever (set for the SIDING: throw it to the DOWN LINE); the first span of the
--     down line torn away (TYPE PUZZLE: STEEL - the loan MAGNEMITE otherwise); the ORE CART: with the points and the span
--     both right, A rides it down - THE MINE-CART RIDE (~10 s, the ride camera of legends/LegendRide swinging in behind);
--     the UP LINE's cart beside it always waits at the bottom (a room keeps no cart positions) - the way back up;
--   * BOTTOM STATION: a SNAGEM HAND; MARA's old LAMP on its hook (SQ23); a bright seam on the shaft floor (SQ19);
--     the south doorway to the ORE GALLERY.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local CONC = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local DOWN = { all = { { flag = "i3.points" }, { flag = "i3.span" } } }
return {
  kind = "room",
  id = "plus:i3_haulage",
  base = "M2_houseA_1F",
  title = "HAULAGE SHAFT",
  -- 1 = in from the adit (top station, north); 2 = back from the ore gallery (bottom station, south)
  entries = { { 0, 64, -298, 0 }, { 0, 0, 300, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -170, z0 = -330, x1 = 170, z1 = 330,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 150,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    walls = {
      -- spoil heaps and rock ribs on the shaft floor (low: the camera sees the ride over them)
      { 40, -150, 170, -40, 20 }, { 120, -40, 170, 40, 14 },
      -- the bottom station's rock corners
      { -170, 290, -130, 330, 40 }, { 130, 290, 170, 330, 40 },
    },
    levels = {
      { -170, -330, 170, -170, 64 },     -- the TOP STATION's rock shelf
    },
    plates = {
      { -150, 200, 150, 290, 0.6 },      -- the bottom station's concrete apron
      { -150, -320, 150, -260, 64.6 },   -- the top station's landing (planked)
    },
    clear = { 0.04, 0.03, 0.022 },
    light = { amb = { 0.38, 0.33, 0.29 }, inf = { { 0.25, 0.85, 0.45, 0.72, 0.6, 0.46 } },
      pts = { { 0, 100, -230, 1.0, 0.65, 0.32 }, { -120, 70, -120, 0.8, 0.52, 0.26 }, { -90, 40, 60, 0.8, 0.52, 0.26 },
        { 60, 30, 120, 0.85, 0.55, 0.28 }, { 0, 40, 260, 0.95, 0.62, 0.3 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = {
        { x = -150, z = 240, r = 14, h = 30, n = 8 }, { x = 156, z = 150, r = 12, h = 28, n = 8 },
        { x = 150, z = 100, r = 14, h = 34, n = 8 }, { x = -40, z = 180, r = 10, h = 10, n = 6 },
        { x = 80, y = 20, z = -100, r = 18, h = 18, n = 8 }, { x = 140, y = 14, z = 0, r = 12, h = 14, n = 7 },
        { x = 140, y = 64, z = -300, r = 14, h = 40, n = 8 }, { x = -150, y = 64, z = -300, r = 14, h = 40, n = 8 },
      },
      railings = { { -170, -170, -140, -170, 64 }, { -100, -170, 170, -170, 64 } },
    },
    polish = {
      faces = { inset = 5, peaks = 30, tint = { 210, 184, 164 } },
      scree = { n = 1.5, r = 7, h = 5 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = {
        { x = -60, z = 120, r = 34, s = "gravel", tint = { 160, 138, 116 } }, { x = 60, z = 240, r = 30, s = "conc", tint = { 200, 190, 176 } },
        { x = -100, z = -40, r = 30, s = "gravel", tint = { 150, 128, 108 } }, { x = 40, y = 64, z = -230, r = 26, s = "conc", tint = { 196, 186, 172 } },
      },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        pilasters = { every = 64, w = 8, d = 12, s = "wood", to = 120, cap = { h = 6, d = 3, s = "wood" } },
        ledges = { { y = 120, h = 6, d = 14, s = "wood" } },
        -- the head gear over the shaft: two timber legs at the top station's edge and the beam between them
        posts = {
          { x = -150, z = -176, y = 64, w = 8, h = 50, s = "wood" }, { x = -96, z = -176, y = 64, w = 8, h = 50, s = "wood" },
          { x = 100, z = 282, w = 7, h = 40, s = "wood" }, { x = 140, z = 282, w = 7, h = 40, s = "wood" },
        },
        beams = { { -154, -176, -92, -176, 114, 7, 6, s = "wood" }, { 96, 282, 144, 282, 40, 6, 5, s = "wood" } },
        backdrop = { x = 0, z = -330, y = 64, w = 120, h = 50, s = "iron", frame = "wood", tint = { 200, 186, 176 } },
        floor = {
          grates = { { -30, 230, 30, 244, s = "iron", tint = { 170, 160, 150 } }, { 20, -240, 60, -228, y = 64, s = "iron", tint = { 170, 160, 150 } } },
          nosing = { s = "iron", h = 2, d = 2.5, tint = { 190, 176, 164 } },
          ao = { w = 20, a = 0.5 },
        },
        rim = { w = 130, s = "rock", face = "rock", tint = { 180, 150, 130 } },
        apron = { depth = 170, s = "floor", tint = { 170, 150, 130 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 122, -97, 16, 13, 130, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 34, 70, 13, 9, 88, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -136, 94, 10, 9, 223, kind = "pebbles", c = { 60, 40, 26 }, a = 0.38 },
      { 87, -149, 14, 11, 124, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -40, -281, 10, 8, 62, kind = "oil", c = { 24, 22, 22 }, a = 0.30 },
      { -99, 266, 10, 9, 247, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { -13, 89, 8, 5, 26, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { 10, -178, 9, 8, 322, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { -48, -140, 14, 11, 133, kind = "pebbles", c = { 60, 40, 26 }, a = 0.39 },
      { -67, -238, 11, 8, 355, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { -52, -11, 13, 9, 77, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 82, -108, 11, 7, 304, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 77, 167, 11, 9, 283, kind = "pebbles", c = { 60, 40, 26 }, a = 0.31 },
      { -42, -306, 7, 5, 213, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 108, 248, 11, 10, 249, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { 142, -70, 16, 15, 254, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 53, -130, 16, 12, 4, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 31, -283, 11, 10, 46, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { 5, 168, 15, 9, 348, kind = "pebbles", c = { 60, 40, 26 }, a = 0.28 },
      { -84, 108, 17, 13, 295, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { -104, -213, 10, 6, 195, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 69, 266, 12, 10, 61, kind = "pebbles", c = { 60, 40, 26 }, a = 0.37 },
      { -79, 139, 13, 10, 312, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 5, 144, 16, 11, 184, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 24, 32, 18, 17, 14, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { 92, -13, 13, 12, 305, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 48, -89, 15, 10, 104, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -116, 184, 13, 13, 250, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { 3, 280, 12, 11, 203, kind = "oil", c = { 24, 22, 22 }, a = 0.32 },
      { 1, 218, 9, 9, 205, kind = "pebbles", c = { 60, 40, 26 }, a = 0.29 },
      { 77, 213, 13, 10, 205, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -66, 223, 18, 14, 356, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { -67, -95, 12, 10, 111, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 4, -99, 14, 14, 78, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -96, 66, 11, 9, 41, kind = "blot", c = { 60, 40, 26 }, a = 0.37 },
      { -90, -186, 18, 13, 55, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 149, -102, 16, 14, 207, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 132, -251, 17, 11, 112, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -129, 55, 8, 5, 334, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { -18, -29, 17, 13, 117, kind = "blot", c = { 60, 40, 26 }, a = 0.28 },
      { -14, 240, 9, 7, 319, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { -46, 135, 14, 10, 172, kind = "pebbles", c = { 60, 40, 26 }, a = 0.29 },
      { -144, -202, 15, 11, 26, kind = "blot", c = { 60, 40, 26 }, a = 0.29 },
      { -35, 224, 14, 9, 292, kind = "pebbles", c = { 60, 40, 26 }, a = 0.33 },
      { 54, -150, 18, 11, 351, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { 25, 31, 9, 7, 359, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -55, -268, 18, 14, 201, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { 106, -33, 8, 8, 1, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { -110, -164, 15, 9, 107, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 7, -131, 18, 11, 355, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 111, 193, 14, 14, 189, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 142, 196, 9, 7, 217, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { -69, -307, 9, 7, 227, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -34, -138, 8, 6, 106, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 8, 308, 17, 15, 62, kind = "blot", c = { 60, 40, 26 }, a = 0.34 },
      { -83, -277, 10, 9, 80, kind = "blot", c = { 60, 40, 26 }, a = 0.42 },
      { 116, 145, 13, 8, 62, kind = "pebbles", c = { 60, 40, 26 }, a = 0.29 },
      { 61, -228, 14, 10, 245, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -77, -131, 14, 13, 233, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { 137, 202, 13, 11, 114, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { -113, 264, 14, 11, 38, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { 14, 285, 17, 11, 91, kind = "blot", c = { 60, 40, 26 }, a = 0.40 } },
    pools = { { -64, -196, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 74, -192, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -72, 108, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -36, 304, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 36, 304, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, -230, 34, c = { 1.00, 0.65, 0.32 }, a = 0.22 }, { -120, -120, 34, c = { 0.80, 0.52, 0.26 }, a = 0.22 }, { -90, 60, 34, c = { 0.80, 0.52, 0.26 }, a = 0.22 }, { 60, 120, 34, c = { 0.85, 0.55, 0.28 }, a = 0.22 }, { 0, 260, 34, c = { 0.95, 0.62, 0.30 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -170, z0 = -330, x1 = 170, z1 = 330, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 100, -230, 14, c = { 1.0, 0.65, 0.3 }, a = 0.4, pulse = 8 }, { -120, 70, -120, 10, c = { 1.0, 0.68, 0.32 }, a = 0.35, pulse = 7 },
      { 0, 40, 262, 12, c = { 1.0, 0.68, 0.32 }, a = 0.4, pulse = 9 }, { 140, 14, 20, 7, c = { 1.0, 0.9, 0.55 }, a = 0.45, pulse = 3 }, -- the bright seam
      { -64, 20, 96, 6, c = { 1.0, 0.85, 0.5 }, a = 0.5, pulse = 2, when = { flag = "sq23.lamp", is = false } },                      -- MARA's lamp
    },
    mist = { { 0, 40, 120, y = 6, c = { 0.5, 0.42, 0.36 }, a = 0.16 }, { -60, 0, -40, y = 30, c = { 0.5, 0.42, 0.36 }, a = 0.1 } },
  },
  obstacles = {
    -- the POINTS lever (latches the DOWN LINE)
    { id = "points", kind = "lever", x = 40, y = 64, z = -226, f = 0, flag = "i3.points", look = "i3.points_look", ask = "i3.points_ask" },
    -- the torn first span of the down line (TYPE PUZZLE: STEEL; the loan MAGNEMITE otherwise)
    { id = "span", kind = "type", thing = "metal_plate", x = -120, y = 64, z = -176, f = 0, w = 30, d = 30, flag = "i3.span",
      look = "i3.span_look", hint = "i3.span_hint", solvedLine = "i3.span_solved", doneLook = "i3.span_done" },
    -- THE ORE CART: the down line, top station -> bottom station (A rides it; A at the bottom rides back up)
    { id = "cart", kind = "rider", ride = "cart", x = -120, y = 64, z = -232,
      path = { { -120, 64, -232 }, { -120, 64, -196 }, { -124, 58, -160 }, { -130, 44, -100 }, { -132, 30, -30 }, { -116, 22, 30 },
        { -70, 14, 80 }, { 0, 8, 112 }, { 70, 4, 140 }, { 110, 1, 186 }, { 112, 0, 238 } },
      exits = { { -96, -232, 64 }, { 90, 238, 0 } }, power = DOWN, look = "i3.cart_look", dead = "i3.cart_dead", ask = "i3.cart_ask",
      cam = { dist = 72, pitch = 0.5, clamp = 70, ease = 2.5 } },
    -- THE UP LINE beside it: a second cart that always waits at the BOTTOM STATION when Wes comes in (a room keeps no cart
    -- positions: coming back from the gallery the down cart stands at the top again) - the way back up, never a soft-lock
    { id = "cart_up", kind = "rider", ride = "cart", x = 136, y = 0, z = 228,
      path = { { 136, 0, 228 }, { 128, 1, 186 }, { 86, 4, 128 }, { 10, 8, 98 }, { -58, 14, 66 }, { -102, 22, 22 }, { -116, 30, -30 },
        { -114, 44, -100 }, { -108, 58, -160 }, { -104, 64, -196 }, { -104, 64, -232 } },
      exits = { { 136, 250, 0 }, { -80, -232, 64 } }, power = DOWN, look = "i3.cart_up_look", dead = "i3.cart_dead", ask = "i3.cart_up_ask",
      cam = { dist = 72, pitch = 0.5, clamp = 70, ease = 2.5 } },
    { id = "haul_sign", kind = "sign", x = -40, y = 64, z = -290, f = 0, look = "i3.haulage_sign", piece = "original3.village_sign" },
  },
  legendSkins = { { id = "points", piece = "cipher_lab.pipe_post_b", scale = 0.7 } },
  npcs = {
    { id = "i3_peon", char = 30, x = 110, y = 64, z = -250, f = 270, trainer = "i3.peon", sight = 60, name = "i3.peon_name" },
    { id = "i3_hand", char = 143, x = -60, y = 0, z = 250, f = 90, trainer = "i3.hand", sight = 60, name = "i3.hand_name" },
  },
  triggers = {
    { id = "i3_haul_in", x = 0, y = 64, z = -280, w = 40, d = 16, script = "i3.haulage" },
    { id = "i3_down", x = 90, y = 0, z = 236, w = 20, d = 16, script = "i3.down" },
    { id = "i3_aid_bottom", x = -116, y = 0, z = 290, w = 10, d = 8, script = "i3.first_aid" },     -- the bottom station's first-aid box
    { id = "sq23_lamp", x = -64, y = 0, z = 100, w = 14, d = 14, script = "sq23.lamp", when = { flag = "sq23.asked" } },
    { id = "sq19_s2", x = 140, y = 0, z = 60, w = 16, d = 16, script = "sq19.s2", when = { flag = "sq19.asked" } },
  },
  zones = { { id = "i3_haul_wild", x = 0, y = 0, z = 60, w = 140, d = 120, h = 30, table = "dex_areas.rustgate_deep", rate = 0.025 } },
  props = {
    { id = "l11_1", piece = "under.metal_box", x = -112, y = 64, z = -269, f = 71, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_2", piece = "pyrite.barrel_lying", x = -106, y = 64, z = -276, f = 106, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "pyrite.barrel", x = 67, y = 64, z = -282, f = 268, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_4", piece = "pyrite.barrel_lying", x = 68, y = 64, z = -290, f = 147, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "desert.stone_c", x = -10, y = 64, z = -247, f = 236, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_6", piece = "pyrite.barrel_lying", x = -11, y = 64, z = -239, f = 227, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "outskirt.wagon_wheel", x = -101, y = 0, z = -128, f = 136, scale = 0.70 }, -- l11gen
    { id = "l11_8", piece = "under.metal_box", x = -110, y = 0, z = -119, f = 7, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "pyrite.barrel_lying", x = -12, y = 0, z = -142, f = 101, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_10", piece = "outskirt.wagon_wheel", x = 0, y = 0, z = -138, f = 113, scale = 0.80 }, -- l11gen
    { id = "l11_11", piece = "pyrite.barrel", x = -81, y = 0, z = -98, f = 161, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_12", piece = "desert.stone_a", x = -79, y = 0, z = -105, f = 49, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_13", piece = "under.metal_box", x = -48, y = 0, z = -77, f = 8, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_14", piece = "outskirt.wagon_wheel", x = -51, y = 0, z = -64, f = 128, scale = 0.80 }, -- l11gen
    { id = "l11_15", piece = "under.metal_box", x = -107, y = 0, z = -54, f = 4, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_16", piece = "desert.stone_a", x = -101, y = 0, z = -48, f = 354, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_17", piece = "under.metal_box", x = 11, y = 0, z = -46, f = 330, scale = 0.64, solid = false }, -- l11gen
    { id = "l11_18", piece = "desert.stone_c", x = 13, y = 0, z = -53, f = 40, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = -122, y = 0, z = 4, f = 239, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_20", piece = "pyrite.barrel", x = -115, y = 0, z = 1, f = 309, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_21", piece = "desert.stone_c", x = -69, y = 0, z = -0, f = 42, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_22", piece = "outskirt.wagon_wheel", x = -58, y = 0, z = 2, f = 107, scale = 0.80 }, -- l11gen
    { id = "l11_23", piece = "under.metal_box", x = -19, y = 0, z = 11, f = 129, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_24", piece = "outskirt.wagon_wheel", x = -30, y = 0, z = 4, f = 120, scale = 0.80 }, -- l11gen
    { id = "l11_25", piece = "pyrite.barrel_lying", x = 25, y = 0, z = -8, f = 88, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_26", piece = "outskirt.wagon_wheel", x = 79, y = 0, z = 5, f = 225, scale = 0.83 }, -- l11gen
    { id = "l11_27", piece = "pyrite.barrel_lying", x = 74, y = 0, z = -8, f = 234, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_28", piece = "desert.stone_a", x = -49, y = 0, z = 54, f = 326, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_29", piece = "under.metal_box", x = -113, y = 0, z = 84, f = 256, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_30", piece = "pyrite.barrel_lying", x = -113, y = 0, z = 74, f = 77, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_31", piece = "outskirt.wagon_wheel", x = 21, y = 0, z = 79, f = 304, scale = 0.78 }, -- l11gen
    { id = "l11_32", piece = "outskirt.wagon_wheel", x = 31, y = 0, z = 94, f = 292, scale = 0.80 }, -- l11gen
    { id = "l11_33", piece = "pyrite.barrel_lying", x = 107, y = 0, z = 107, f = 121, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_34", piece = "pyrite.barrel", x = 111, y = 0, z = 99, f = 359, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_35", piece = "desert.stone_c", x = -117, y = 0, z = 135, f = 285, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_36", piece = "desert.stone_c", x = 21, y = 0, z = 147, f = 16, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_37", piece = "under.metal_box", x = 14, y = 0, z = 149, f = 165, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_38", piece = "pyrite.crate_pair", x = 68, y = 0, z = 149, f = 320, scale = 0.89 }, -- l11gen
    { id = "l11_39", piece = "pyrite.barrel_lying", x = 60, y = 0, z = 189, f = 288, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_40", piece = "desert.stone_a", x = -112, y = 0, z = 190, f = 312, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_41", piece = "under.metal_box", x = -71, y = 0, z = 203, f = 9, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_42", piece = "outskirt.wagon_wheel", x = -60, y = 0, z = 195, f = 107, scale = 0.80 }, -- l11gen
    { id = "l11_43", piece = "desert.stone_c", x = -25, y = 0, z = 196, f = 174, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_44", piece = "desert.stone_a", x = -31, y = 0, z = 200, f = 27, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_45", piece = "desert.stone_c", x = 28, y = 0, z = 195, f = 157, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_46", piece = "pyrite.barrel", x = 141, y = 0, z = 179, f = 135, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_47", piece = "desert.stone_a", x = 138, y = 0, z = 186, f = 310, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_48", piece = "pyrite.barrel_lying", x = 14, y = 0, z = 244, f = 276, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_49", piece = "outskirt.crate_wheel", x = -155, y = 0, z = -98, f = 325, scale = 0.60 }, -- l11gen
    { id = "l11_50", piece = "pyrite.barrel_lying", x = -131, y = 0, z = -107, f = 146, scale = 0.89 }, -- l11gen
    { id = "l11_51", piece = "desert.boulder_b", x = -152, y = 0, z = -51, f = 89, scale = 1.08 }, -- l11gen
    { id = "l11_52", piece = "pyrite.barrel_lying", x = -136, y = 0, z = -39, f = 176, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_53", piece = "under.metal_box", x = -136, y = 0, z = -42, f = 152, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_54", piece = "desert.boulder_b", x = -149, y = 0, z = 27, f = 256, scale = 0.85 }, -- l11gen
    { id = "l11_55", piece = "desert.stone_a", x = -138, y = 0, z = 41, f = 351, scale = 1.07, solid = false }, -- l11gen
    { id = "l11_56", piece = "outskirt.wagon_wheel", x = -155, y = 0, z = 43, f = 190, scale = 0.83 }, -- l11gen
    { id = "l11_57", piece = "pyrite.barrel_lying", x = -138, y = 0, z = 12, f = 258, scale = 1.06 }, -- l11gen
    { id = "l11_58", piece = "desert.boulder_b", x = -156, y = 0, z = 67, f = 56, scale = 0.90 }, -- l11gen
    { id = "l11_59", piece = "desert.stone_c", x = -149, y = 0, z = 56, f = 296, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_60", piece = "desert.rock_trio", x = -149, y = 0, z = 196, f = 355, scale = 0.77 }, -- l11gen
    { id = "l11_61", piece = "pyrite.barrel_lying", x = -125, y = 0, z = 167, f = 44, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_62", piece = "desert.rock_shards", x = -154, y = 0, z = 242, f = 312, scale = 0.78 }, -- l11gen
    { id = "l11_63", piece = "pyrite.barrel_group", x = 145, y = 0, z = 112, f = 331, scale = 1.02 }, -- l11gen
    { id = "l11_64", piece = "pyrite.barrel", x = 126, y = 0, z = 111, f = 106, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_65", piece = "desert.rock_shards", x = -122, y = 64, z = -306, f = 31, scale = 1.00 }, -- l11gen
    { id = "l11_66", piece = "pyrite.crate_stack_a", x = -74, y = 64, z = -303, f = 42, scale = 0.60 }, -- l11gen
    { id = "l11_67", piece = "desert.stone_a", x = -67, y = 64, z = -310, f = 55, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_68", piece = "desert.stone_c", x = -68, y = 64, z = -308, f = 273, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_69", piece = "pyrite.crate_stack_a", x = 46, y = 64, z = -302, f = 195, scale = 1.00 }, -- l11gen
    { id = "l11_70", piece = "desert.stone_a", x = 43, y = 64, z = -317, f = 187, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_71", piece = "desert.stone_a", x = 62, y = 64, z = -306, f = 121, scale = 1.02, solid = false }, -- l11gen
    { id = "l11_72", piece = "desert.rock_shards", x = 79, y = 64, z = -303, f = 291, scale = 0.60 }, -- l11gen
    { id = "l11_73", piece = "desert.stone_c", x = 86, y = 64, z = -307, f = 198, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_74", piece = "under.metal_box", x = 85, y = 64, z = -313, f = 216, scale = 0.95 }, -- l11gen
    { id = "l11_75", piece = "desert.stone_c", x = -84, y = 0, z = 300, f = 31, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_76", piece = "desert.stone_a", x = 60, y = 0, z = 312, f = 310, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_77", piece = "under.metal_box", x = 114, y = 0, z = 305, f = 320, scale = 0.94, solid = false }, -- l11gen
    -- top station: the winding gear's drum, crates of spares, lanterns, the old tally board
    { id = "winder", piece = "snagem.hideout_engine", x = 120, y = 64, z = -300, f = 270, scale = 0.16 },
    { id = "spares", piece = "pyrite.crate_stack_b", x = -150, y = 64, z = -300, f = 90 },
    { id = "lamp_t1", piece = "lights.barrel_lantern", x = -64, y = 64, z = -200, f = 0, solid = false },
    { id = "lamp_t2", piece = "original3.lantern_post", x = 74, y = 64, z = -196, f = 0, solid = false },
    { id = "barrels_t", piece = "pyrite.barrel_group", x = 150, y = 64, z = -200, f = 270, solid = false },
    -- the shaft: girder props, a wheel, old pipe and spoil
    { id = "girder", piece = "under.girder_tower", x = 130, y = 0, z = -110, f = 270, scale = 0.42 },
    { id = "pipe_w", piece = "pyrite.pipe_u", x = -166, y = 40, z = -20, f = 90, solid = false, scale = 2.4 },
    { id = "spoil1", piece = "desert.rock_shards", x = 40, y = 0, z = 40, f = 0, solid = false, scale = 0.6 },
    { id = "spoil2", piece = "desert.rock_trio", x = -150, y = 0, z = 140, f = 90, scale = 0.35 },
    { id = "seam2", piece = "desert.boulder_b", x = 150, y = 0, z = 62, f = 0, scale = 0.5 },
    -- bottom station: MARA's lamp hook post, the station's crates, the tipple wheel, lanterns
    { id = "hook", piece = "original3.lantern_post", x = -72, y = 0, z = 104, f = 0, solid = false },
    { id = "crates_b", piece = "pyrite.crates_barrel", x = 146, y = 0, z = 300, f = 270, scale = 0.7 },
    { id = "wheel_b", piece = "outskirt.wagon_wheel", x = -130, y = 0, z = 260, f = 90, solid = false },
    { id = "aid_box", piece = "pyrite.crate_pair", x = -126, y = 0, z = 306, f = 90, scale = 0.5 },
    { id = "lamp_b1", piece = "lights.barrel_lantern", x = -36, y = 0, z = 300, f = 0, solid = false },
    { id = "lamp_b2", piece = "lights.barrel_lantern", x = 36, y = 0, z = 300, f = 0, solid = false },
  },
  doors = {
    { id = "to_adit", x = 0, y = 64, z = -324, r = 10, to = { room = "plus:i3_adit", entry = 2 } },
    { id = "to_gallery", x = 0, y = 0, z = 352, r = 10, to = { room = "plus:i3_gallery", entry = 1 } },
  },
}
