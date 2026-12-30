-- COLOSSEUM+ LEGENDS round 1 room "plus:lq01_chamber": THE COLD-PLANT - ADMIN HALVARD's chamber at the bottom of
-- FROSTVEIN HOLLOW (COLOSSEUM_PLUS.md 8 LQ01, 9 #25). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY
-- REFERENCE: Mt. Battle's cavern rock (D2_magma_1) for the cave, the magma station's steel plate for the WEATHER UNIT's
-- deck, the Cipher lab's machinery pieces (generator, pipe banks, steel cylinders, a fan frame) for the COLD-PLANT;
-- a cold blue key light and a white work lamp on the deck. ARTICUNO (its disc battle model, plus/legends/LegendField)
-- is chained above the plant until it is snagged (or flies off, 3.7).
-- The way: the porch (south) -> the frosted floor -> HALVARD steps in front of the deck (a trigger) -> his double battle
-- -> the snag. A knocked-out ARTICUNO stays: after Wes has left the Hollow once, a PLANT TECHNICIAN guards it (3.7).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
local HEX = { room = "D2_magma_1", mat = 1, px = { 705, 955, 175, 65 }, tile = 40 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local FROST = { 232, 242, 255 }
local LEGEND_HERE = { all = { { flag = "shadow.snag_sh12", is = false }, { flag = "lq01.gone", is = false } } }
return {
  kind = "room",
  id = "plus:lq01_chamber",
  base = "M1_houseA_1F",
  title = "THE COLD-PLANT",
  entries = { { 0, 0, 160, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "cave", x0 = -160, z0 = -220, x1 = 160, z1 = 180,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polishD: the south doorway marked (posts, mat, daylight - polish/PolishExit)
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, band = { room = "D2_magma_1", mat = 1, px = { 0, 640, 180, 260 }, tile = 40, h = 10 }, plate = PLATE },
    polish = { faces = { inset = 4, peaks = 14, tint = { 166, 176, 194 }, skip = { { -72, -202, 72, -168 } } }, scree = { n = 3, r = 6, h = 5 } }, -- legends r2: rock faces (the plant's housing stays steel)
    walls = {
      { -160, -220, -110, -120, 60 }, { 110, -220, 160, -120, 60 },        -- the rock closes in round the plant
      { -70, -200, 70, -170, 30 },                                         -- the COLD-PLANT's housing (solid)
    },
    levels = { { -90, -170, 90, -110, 8 } },                               -- the WEATHER UNIT's deck in front of the plant
    ramps = { { -20, -110, 20, -90, 8, 0, axis = "z" } },
    plates = { { -90, -170, 90, -110, 8.2 } },
    clear = { 0.02, 0.04, 0.07 },
    light = { amb = { 0.4, 0.48, 0.62 }, inf = { { 0.1, 0.9, 0.4, 0.5, 0.62, 0.82 } },
      pts = { { 0, 40, -150, 0.7, 0.85, 1.0, k = { 1, 0.003, 0.0001 } }, { 0, 20, -100, 1.0, 0.95, 0.85, k = { 1, 0.006, 0.0002 } },
              { -100, 20, 60, 0.45, 0.6, 0.9, k = { 1, 0.006, 0.0002 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK, hex = HEX },
      cliffs = { surface = "rock" },
      lumps = { { x = -140, z = 150, r = 14, h = 10 }, { x = 140, z = 140, r = 16, h = 12 }, { x = -140, z = -60, r = 16, h = 12 }, { x = 140, z = -80, r = 14, h = 10 } },
    },
  },
  fx = {
    vents = { { -60, 8, -160 }, { 60, 8, -160 }, { 0, 30, -190 } },     -- the plant venting its cold
    haze = { 0.72, 0.84, 1.0, 0.07 },
  },
  -- legends r2: the COLD LOOK (legends/LegendLook): ARTICUNO on two chains from the plant's pylons, a pulsing frost aura,
  -- frost blown out from the vents, icicles off the roof and the housing, crystals, mist on the floor, a framing camera
  -- that pulls back once Wes is past the porch so the plant and the bird are in view
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 79, -73, 8, 5, 76, kind = "pebbles", c = { 150, 170, 196 }, a = 0.33 },
      { -16, -99, 10, 7, 78, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { -24, -27, 12, 8, 45, kind = "pebbles", c = { 150, 170, 196 }, a = 0.40 },
      { -30, -166, 10, 7, 287, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { 46, -191, 8, 8, 250, kind = "blot", c = { 150, 170, 196 }, a = 0.31 },
      { 13, 89, 12, 12, 109, kind = "blot", c = { 150, 170, 196 }, a = 0.30 },
      { 64, -76, 8, 5, 249, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -95, 61, 8, 7, 91, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -115, 157, 13, 10, 146, kind = "blot", c = { 150, 170, 196 }, a = 0.30 },
      { 15, -72, 9, 7, 179, kind = "blot", c = { 150, 170, 196 }, a = 0.36 },
      { 64, -82, 8, 8, 236, kind = "pebbles", c = { 150, 170, 196 }, a = 0.31 },
      { -108, 147, 15, 9, 98, kind = "pebbles", c = { 150, 170, 196 }, a = 0.39 },
      { -93, -38, 14, 10, 164, kind = "pebbles", c = { 150, 170, 196 }, a = 0.33 },
      { -86, 103, 9, 6, 283, kind = "blot", c = { 150, 170, 196 }, a = 0.41 },
      { -117, -143, 12, 9, 305, kind = "pebbles", c = { 150, 170, 196 }, a = 0.42 },
      { -10, -103, 11, 8, 313, kind = "pebbles", c = { 150, 170, 196 }, a = 0.35 },
      { 99, -20, 12, 11, 320, kind = "pebbles", c = { 150, 170, 196 }, a = 0.36 },
      { -122, 7, 13, 8, 118, kind = "pebbles", c = { 150, 170, 196 }, a = 0.30 },
      { -4, -138, 13, 10, 252, kind = "pebbles", c = { 150, 170, 196 }, a = 0.34 },
      { 12, -158, 8, 7, 169, kind = "blot", c = { 150, 170, 196 }, a = 0.37 },
      { 83, 80, 13, 8, 99, kind = "blot", c = { 150, 170, 196 }, a = 0.39 },
      { -126, 108, 13, 12, 210, kind = "pebbles", c = { 150, 170, 196 }, a = 0.37 },
      { 32, -163, 15, 11, 184, kind = "blot", c = { 150, 170, 196 }, a = 0.40 },
      { 14, -111, 9, 8, 293, kind = "blot", c = { 150, 170, 196 }, a = 0.37 },
      { -30, 144, 9, 7, 195, kind = "blot", c = { 150, 170, 196 }, a = 0.34 },
      { -75, 64, 11, 7, 170, kind = "pebbles", c = { 150, 170, 196 }, a = 0.36 },
      { -117, 96, 10, 9, 353, kind = "pebbles", c = { 150, 170, 196 }, a = 0.39 },
      { 79, -141, 9, 8, 134, kind = "pebbles", c = { 150, 170, 196 }, a = 0.38 },
      { -10, -125, 10, 9, 136, kind = "blot", c = { 150, 170, 196 }, a = 0.29 },
      { -109, -140, 15, 14, 43, kind = "pebbles", c = { 150, 170, 196 }, a = 0.42 },
      { 38, -43, 8, 5, 107, kind = "pebbles", c = { 150, 170, 196 }, a = 0.41 },
      { 124, -130, 13, 10, 124, kind = "pebbles", c = { 150, 170, 196 }, a = 0.32 },
      { -105, -22, 13, 8, 118, kind = "pebbles", c = { 150, 170, 196 }, a = 0.41 },
      { -134, 33, 8, 5, 103, kind = "blot", c = { 150, 170, 196 }, a = 0.28 },
      { 55, -102, 10, 7, 174, kind = "pebbles", c = { 150, 170, 196 }, a = 0.42 } },
    pools = { { -80, -112, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 80, -112, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, -166, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { 0, -150, 34, c = { 0.70, 0.85, 1.00 }, a = 0.22 }, { 0, -100, 34, c = { 1.00, 0.95, 0.85 }, a = 0.22 }, { -100, 60, 34, c = { 0.45, 0.60, 0.90 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    rocks = { { -146, 120, 16, 38, lean = 0.2 }, { 146, 100, 15, 34, lean = -0.2 }, { -136, 10, 12, 22, snow = true }, { 138, -30, 11, 20, snow = true },
              { -150, -100, 10, 30 }, { 150, -110, 10, 30 }, { -120, 150, 7, 9, snow = true }, { 120, 160, 6, 8 } },
    frost = { { 0, -60, 80, 0.6 }, { -60, -120, 40, 0.55 }, { 60, -120, 40, 0.55 }, { 0, -150, 60, 0.65 }, { -110, 40, 46, 0.45 },
              { 110, 20, 44, 0.45 }, { 0, 120, 40, 0.4 }, { -130, -150, 30, 0.5 }, { 130, -150, 30, 0.5 } },
    drifts = { { -146, 160, 14, 18, 8 }, { 146, 150, 14, 18, 8 }, { -150, -40, 10, 40, 9 }, { 150, -60, 10, 40, 9 }, { -100, -112, 14, 6, 5 }, { 100, -112, 14, 6, 5 } },
    icicles = { { -160, -221, 160, -221, 72, 34, 16 }, { -70, -168.5, 70, -168.5, 30, 18, 7 }, { -110, -120.5, -160, -120.5, 60, 6, 10 }, { 110, -120.5, 160, -120.5, 60, 6, 10 } },
    crystals = { { -140, -100, 16 }, { 140, -110, 18 }, { -130, 80, 12, n = 4 }, { 136, 60, 13 }, { -86, -196, 12, n = 4 }, { 86, -196, 12, n = 4 } },
    chains = { { a = { -64, 40, -186 }, b = { -6, 37, -154 }, sag = 5 }, { a = { 64, 40, -186 }, b = { 6, 37, -154 }, sag = 5 }, -- cpcanim5: b's z with ARTICUNO
               { a = { 0, 2, -168 }, b = { 0, 32, -154 }, sag = 1 } }, -- cpcanim5
    glows = { { 0, 50, -160, 42, c = { 0.45, 0.75, 1.0 }, a = 0.45, pulse = 1.6 }, { 0, 52, -160, 18, c = { 0.8, 0.95, 1.0 }, a = 0.5, pulse = 2.3 }, -- cpcanim5 (z was -190)
              { -64, 40, -186, 8, c = { 0.5, 0.8, 1.0 }, a = 0.5, pulse = 3 }, { 64, 40, -186, 8, c = { 0.5, 0.8, 1.0 }, a = 0.5, pulse = 3 } },
    snow = { rate = 26, x0 = -70, z0 = -215, x1 = 70, z1 = -100, top = 90, wind = 0 },
    roof = { -160, -220, 160, 180, 90, 40, droop = 20, openSouth = 60 },
    mist = { { 0, -120, 80 }, { -100, 0, 50 }, { 100, -20, 50 } },
    grade = { 0.45, 0.7, 1.0, 0.08, vignette = 0.75 },
    cam = { dist = 165, pitch = 0.6, zone = { -160, -220, 160, 120 } },
  },
  legendShow = { species = 144, x = 0, y = 34, z = -154, f = 0, h = 46, bob = 1.5, when = LEGEND_HERE }, -- cpcanim5: z was -190 = inside the rock face, only its tail tips showed
  doors = {
    { id = "chamber_out", x = 0, y = 0, z = 202, r = 10, to = { room = "plus:lq01_ice3", entry = 2 } },
  },
  triggers = {
    { id = "halvard_stop", x = 0, y = 0, z = -40, w = 200, d = 24, script = "lq01.talk_halvard", when = { flag = "lq01.beat_halvard", is = false } },
    { id = "plant", x = 0, y = 8, z = -150, w = 120, d = 20, script = "lq01.plant", when = { flag = "lq01.beat_halvard" } },
  },
  npcs = {
    { id = "lq01_halvard", char = 30, x = 0, y = 8, z = -130, f = 0, talk = "lq01.talk_halvard", name = "lq01.halvard_name",
      when = { flag = "lq01.beat_halvard", is = false } },
    { id = "lq01_tech", char = 25, x = 30, y = 8, z = -128, f = 0, talk = "lq01.talk_tech", name = "lq01.tech_name",
      when = { all = { { flag = "lq01.articuno_ko" }, { flag = "lq01.revisit" }, { flag = "lq01.resnag_done", is = false } } } },
  },
  props = {
    { id = "pD2_d1", piece = "cipher_lab.floor_clamp", x = 32, y = 0, z = 135, f = 315, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "under.metal_box", x = 5, y = 0, z = 120, f = 45, scale = 0.56, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "cipher_lab.steel_cylinder", x = -18, y = 0, z = 109, f = 195, scale = 0.62, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "cipher_lab.metal_crate", x = 2, y = 0, z = 92, f = 150, scale = 0.70, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "cipher_lab.floor_clamp", x = 60, y = 0, z = 128, f = 105, scale = 0.73, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "under.metal_box", x = -60, y = 0, z = 128, f = 135, scale = 0.65, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "l11_1", piece = "cipher_lab.metal_crate", x = -117, y = 0, z = 33, f = 98, scale = 0.66 }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.floor_clamp", x = -123, y = 0, z = 21, f = 251, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "interiors.crate_stack_small", x = -50, y = 0, z = 34, f = 247, scale = 0.79 }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = -61, y = 0, z = 36, f = 148, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.metal_box", x = 39, y = 0, z = 22, f = 354, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.metal_crate", x = 47, y = 0, z = 33, f = 152, scale = 0.80 }, -- l11gen
    { id = "l11_7", piece = "interiors.crate_stack_small", x = 106, y = 0, z = 15, f = 279, scale = 0.69 }, -- l11gen
    { id = "l11_8", piece = "cipher_lab.steel_cylinder", x = 104, y = 0, z = 6, f = 353, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "cipher_lab.metal_crate", x = -91, y = 0, z = 67, f = 339, scale = 0.65 }, -- l11gen
    { id = "l11_10", piece = "under.barrel", x = -97, y = 0, z = 56, f = 294, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinder", x = -56, y = 0, z = 69, f = 6, scale = 0.90, solid = false }, -- l11gen
    { id = "l11_12", piece = "cipher_lab.floor_clamp", x = -54, y = 0, z = 61, f = 291, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_13", piece = "interiors.crate_stack_small", x = -6, y = 0, z = 64, f = 126, scale = 0.88 }, -- l11gen
    { id = "l11_14", piece = "under.metal_box", x = -1, y = 0, z = 74, f = 92, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_15", piece = "interiors.crate_stack_small", x = 51, y = 0, z = 70, f = 299, scale = 0.80 }, -- l11gen
    { id = "l11_16", piece = "under.barrel", x = 43, y = 0, z = 63, f = 277, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_17", piece = "cipher_lab.metal_crate", x = 105, y = 0, z = 62, f = 239, scale = 0.82 }, -- l11gen
    { id = "l11_18", piece = "cipher_lab.metal_crate", x = 93, y = 0, z = 77, f = 139, scale = 0.80 }, -- l11gen
    { id = "l11_19", piece = "cipher_lab.floor_clamp", x = -86, y = 0, z = 116, f = 358, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_20", piece = "cipher_lab.metal_crate", x = -89, y = 0, z = 131, f = 239, scale = 0.80 }, -- l11gen
    { id = "l11_21", piece = "under.metal_box", x = -35, y = 0, z = 121, f = 176, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_22", piece = "interiors.crate_stack_small", x = -25, y = 0, z = 124, f = 128, scale = 0.80 }, -- l11gen
    { id = "l11_23", piece = "cipher_lab.metal_crate", x = 20, y = 0, z = 108, f = 3, scale = 0.64 }, -- l11gen
    { id = "l11_24", piece = "cipher_lab.metal_crate", x = 37, y = 0, z = 110, f = 291, scale = 0.80 }, -- l11gen
    { id = "l11_25", piece = "cipher_lab.metal_crate", x = 118, y = 0, z = 114, f = 269, scale = 0.73 }, -- l11gen
    { id = "l11_26", piece = "under.metal_box", x = 117, y = 0, z = 100, f = 34, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_27", piece = "cipher_lab.duct_block", x = -136, y = 0, z = -97, f = 110, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_28", piece = "under.metal_box", x = -141, y = 0, z = -87, f = 356, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_29", piece = "interiors.locker", x = -145, y = 0, z = -55, f = 293, scale = 0.83 }, -- l11gen
    { id = "l11_30", piece = "under.metal_box", x = -149, y = 0, z = -71, f = 265, scale = 1.02 }, -- l11gen
    { id = "l11_31", piece = "cipher_lab.duct_block", x = -135, y = 0, z = -10, f = 288, scale = 0.88 }, -- l11gen
    { id = "l11_32", piece = "under.metal_box", x = -140, y = 0, z = -16, f = 95, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_33", piece = "cipher_lab.steel_cylinder", x = -126, y = 0, z = -1, f = 47, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_34", piece = "cipher_lab.duct_block", x = -144, y = 0, z = 65, f = 47, scale = 1.07 }, -- l11gen
    { id = "l11_35", piece = "cipher_lab.steel_cylinder", x = -138, y = 0, z = 56, f = 56, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_36", piece = "cipher_lab.generator", x = 147, y = 0, z = -62, f = 97, scale = 0.60 }, -- l11gen
    { id = "l11_37", piece = "interiors.crate_stack_small", x = 126, y = 0, z = -52, f = 94, scale = 0.70 }, -- l11gen
    { id = "l11_38", piece = "cipher_lab.duct_block", x = 139, y = 0, z = -29, f = 35, scale = 1.00 }, -- l11gen
    { id = "l11_39", piece = "under.metal_box", x = 144, y = 0, z = -35, f = 217, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_40", piece = "under.crate_stack", x = 143, y = 0, z = 4, f = 183, scale = 0.79 }, -- l11gen
    { id = "l11_41", piece = "under.metal_box", x = 137, y = 0, z = -13, f = 112, scale = 0.98 }, -- l11gen
    { id = "l11_42", piece = "cipher_lab.generator", x = 147, y = 0, z = 38, f = 190, scale = 0.60 }, -- l11gen
    { id = "l11_43", piece = "under.barrel", x = 124, y = 0, z = 42, f = 23, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_44", piece = "cipher_lab.steel_cylinder", x = 127, y = 0, z = 41, f = 328, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_45", piece = "under.crate_stack", x = 132, y = 0, z = 74, f = 243, scale = 0.97 }, -- l11gen
    { id = "l11_46", piece = "cipher_lab.floor_clamp", x = -111, y = 0, z = 163, f = 148, scale = 1.05 }, -- l11gen
    { id = "l11_47", piece = "under.metal_box", x = -60, y = 0, z = 159, f = 58, scale = 0.94, solid = false }, -- l11gen
    { id = "l11_48", piece = "cipher_lab.floor_clamp", x = 50, y = 0, z = 154, f = 136, scale = 1.09 }, -- l11gen
    { id = "l11_49", piece = "under.metal_box", x = 87, y = 0, z = 161, f = 331, scale = 0.80, solid = false }, -- l11gen
    { id = "ch_gen2", piece = "cipher_lab.generator", x = -40, y = 0, z = -190, f = 0, scale = 1.3 }, -- legends r2: the plant's machinery
    { id = "ch_gen3", piece = "cipher_lab.generator", x = 40, y = 0, z = -190, f = 0, scale = 1.3 }, -- legends r2
    { id = "ch_duct", piece = "cipher_lab.duct_block", x = 0, y = 0, z = -206, f = 0, scale = 1.4, solid = false }, -- legends r2
    { id = "ch_pylw", piece = "cipher_lab.steel_cylinder", x = -64, y = 0, z = -186, f = 0, scale = 1.6 }, -- legends r2: the chain pylons
    { id = "ch_pyle", piece = "cipher_lab.steel_cylinder", x = 64, y = 0, z = -186, f = 0, scale = 1.6 }, -- legends r2
    { id = "ch_clampw", piece = "cipher_lab.floor_clamp", x = -30, y = 8, z = -150, f = 0, solid = false }, -- legends r2
    { id = "ch_clampe", piece = "cipher_lab.floor_clamp", x = 30, y = 8, z = -150, f = 0, solid = false }, -- legends r2
    { id = "ch_gen", piece = "cipher_lab.generator", x = 0, y = 0, z = -186, f = 0 },
    { id = "ch_pipesw", piece = "cipher_lab.machine_pipes", x = -86, y = 0, z = -186, f = 0 },
    { id = "ch_pipese", piece = "cipher_lab.machine_pipes", x = 86, y = 0, z = -186, f = 0 },
    { id = "ch_cylw", piece = "cipher_lab.steel_cylinders", x = -120, y = 0, z = -100, f = 90 },
    { id = "ch_cyle", piece = "cipher_lab.steel_cylinders", x = 120, y = 0, z = -100, f = 270 },
    { id = "ch_fan", piece = "cipher_lab.fan_frame", x = 60, y = 8, z = -150, f = 0 },
    { id = "ch_vent", piece = "cipher_lab.floor_vent", x = -50, y = 8, z = -140, f = 0 },
    { id = "ch_crates", piece = "cipher_lab.metal_crates", x = -130, y = 0, z = 90, f = 30 },
    { id = "ch_lampw", piece = "lights.lamp_stand", x = -80, y = 8, z = -116, f = 0 },
    { id = "ch_lampe", piece = "lights.lamp_stand", x = 80, y = 8, z = -116, f = 0 },
    { id = "ch_bar", piece = "lights.red_light_bar", x = 0, y = 30, z = -170, f = 0 },
  },
}
