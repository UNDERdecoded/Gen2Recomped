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
    kind = "cave", x0 = -160, z0 = -220, x1 = 160, z1 = 180,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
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
    rocks = { { -146, 120, 16, 38, lean = 0.2 }, { 146, 100, 15, 34, lean = -0.2 }, { -136, 10, 12, 22, snow = true }, { 138, -30, 11, 20, snow = true },
              { -150, -100, 10, 30 }, { 150, -110, 10, 30 }, { -120, 150, 7, 9, snow = true }, { 120, 160, 6, 8 } },
    frost = { { 0, -60, 80, 0.6 }, { -60, -120, 40, 0.55 }, { 60, -120, 40, 0.55 }, { 0, -150, 60, 0.65 }, { -110, 40, 46, 0.45 },
              { 110, 20, 44, 0.45 }, { 0, 120, 40, 0.4 }, { -130, -150, 30, 0.5 }, { 130, -150, 30, 0.5 } },
    drifts = { { -146, 160, 14, 18, 8 }, { 146, 150, 14, 18, 8 }, { -150, -40, 10, 40, 9 }, { 150, -60, 10, 40, 9 }, { -100, -112, 14, 6, 5 }, { 100, -112, 14, 6, 5 } },
    icicles = { { -160, -221, 160, -221, 72, 34, 16 }, { -70, -168.5, 70, -168.5, 30, 18, 7 }, { -110, -120.5, -160, -120.5, 60, 6, 10 }, { 110, -120.5, 160, -120.5, 60, 6, 10 } },
    crystals = { { -140, -100, 16 }, { 140, -110, 18 }, { -130, 80, 12, n = 4 }, { 136, 60, 13 }, { -86, -196, 12, n = 4 }, { 86, -196, 12, n = 4 } },
    chains = { { a = { -64, 40, -186 }, b = { -6, 36, -189 }, sag = 5 }, { a = { 64, 40, -186 }, b = { 6, 36, -189 }, sag = 5 },
               { a = { 0, 2, -168 }, b = { 0, 28, -186 }, sag = 1 } },
    glows = { { 0, 50, -190, 42, c = { 0.45, 0.75, 1.0 }, a = 0.45, pulse = 1.6 }, { 0, 52, -190, 18, c = { 0.8, 0.95, 1.0 }, a = 0.5, pulse = 2.3 },
              { -64, 40, -186, 8, c = { 0.5, 0.8, 1.0 }, a = 0.5, pulse = 3 }, { 64, 40, -186, 8, c = { 0.5, 0.8, 1.0 }, a = 0.5, pulse = 3 } },
    snow = { rate = 26, x0 = -70, z0 = -215, x1 = 70, z1 = -100, top = 90, wind = 0 },
    roof = { -160, -220, 160, 180, 90, 40, droop = 20, openSouth = 60 },
    mist = { { 0, -120, 80 }, { -100, 0, 50 }, { 100, -20, 50 } },
    grade = { 0.45, 0.7, 1.0, 0.08, vignette = 0.75 },
    cam = { dist = 165, pitch = 0.6, zone = { -160, -220, 160, 120 } },
  },
  legendShow = { species = 144, x = 0, y = 34, z = -190, f = 0, h = 46, bob = 1.5, when = LEGEND_HERE },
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
