-- COLOSSEUM+ LEGENDS round 11 room "plus:i7_shed": THE IRONHOLLOW ENGINE SHED (chapter I7 "Freight Line", room 3 of the
-- depot). The ore line's two-road engine shed at the platform's west end: an inspection pit under the north road, Hennick's
-- old SHUNTER laid up on the south road (SQ40 brings it back), the workbench, the sand bin, and the line's HANDCAR at the
-- mouth of the tunnel that runs down under the hill to the Under's B4 siding.
-- ASSEMBLED BY REFERENCE: Pyrite's worn concrete / riveted iron (M2_out), the Under subway's sleepers, the Stand's
-- locomotive and wheels, Pyrite's barrels, pipes and crates; original: the layout, the rails, the room life.
--   * the HANDCAR sits in the pit road behind a SNAGEM CRATE dumped on its rails (TYPE PUZZLE `heavy_crate`: a FIGHTING type
--     shoves it off; the loan POKeMON otherwise); once the points are set (the signal box) it runs down to B4 (i7.handcar);
--   * the yard hand COLT (Snagem, hired by Vesk); SQ40's VALVE on the workbench.
local CONCRETE = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local WALL = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local PATCH = { room = "M2_out", mat = 7, px = { 912, 562, 110, 76 }, tile = 30 } -- im1: the outside's own plates
local BEAM = { room = "M2_out", mat = 7, px = { 498, 626, 244, 60 }, tile = 40 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 40 }
return {
  kind = "room",
  id = "plus:i7_shed",
  base = "M1_houseA_1F",
  title = "ENGINE SHED",
  entries = { { 0, 0, 120, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -150, x1 = 150, z1 = 150,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    openWalls = true, -- im1 (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles"): im1.shed_hall is the four walls: the outside's patched plates, beams and shuttered windows
    wallH = 84,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = CONCRETE, wall = PATCH, band = { room = "M2_out", mat = 7, px = { 498, 626, 244, 60 }, tile = 40, h = 4 }, trim = BEAM, plate = IRON },
    walls = {
      -- the PIT ROAD's kerbs (north-east): the handcar is reached only along the rails, past the crate
      { 30, -150, 40, -66, 10 }, { 84, -150, 94, -66, 10 },
    },
    blocks = { { -150, -40, -40, -10 } },   -- the laid-up shunter on the south-west road (collision only: as a wall it drew as a slab under the engine)
    clear = { 0.04, 0.035, 0.035 },
    light = { amb = { 0.42, 0.38, 0.36 }, inf = { { -0.5, 0.6, 0.5, 0.8, 0.58, 0.4 } },
      pts = { { 62, 40, -110, 1.0, 0.78, 0.48 }, { -90, 44, 70, 0.95, 0.78, 0.52 }, { 90, 44, 70, 0.95, 0.78, 0.52 } } },
    polish = {
      faces = false,
      surfaces = { ballast = DUST },
      trails = {
        { pts = { { 62, -150 }, { 62, -66 } }, w = 26, lift = 0.5, s = "ballast", tint = { 110, 100, 94 } },
        { pts = { { -150, -25 }, { -30, -25 } }, w = 30, lift = 0.5, s = "ballast", tint = { 110, 100, 94 } },
      },
      hall = {
        floor = { ao = { w = 18, a = 0.55 } },
        apron = { depth = 140, s = "floor", tint = { 110, 104, 100 } },
      },
    },
  },
  look = {
    cam = { dist = 215, pitch = 0.70 }, -- im1: the walls are in the picture
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 91, 59, 11, 9, 251, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { 93, 67, 16, 12, 343, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 84, -103, 9, 8, 296, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 14, 124, 8, 5, 190, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { 58, 74, 10, 8, 148, kind = "pebbles", c = { 60, 40, 26 }, a = 0.41 },
      { 126, 113, 18, 11, 262, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { 50, -57, 14, 11, 162, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 17, 39, 9, 7, 41, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { -25, -71, 11, 9, 248, kind = "pebbles", c = { 60, 40, 26 }, a = 0.29 },
      { 86, -53, 14, 12, 27, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { -95, -20, 8, 7, 132, kind = "oil", c = { 24, 22, 22 }, a = 0.30 },
      { -24, 127, 10, 8, 158, kind = "blot", c = { 60, 40, 26 }, a = 0.31 },
      { -62, 121, 18, 12, 352, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { 85, -89, 12, 11, 206, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { 126, 85, 11, 9, 172, kind = "pebbles", c = { 60, 40, 26 }, a = 0.32 },
      { 34, -52, 14, 9, 135, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -59, -78, 15, 14, 76, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { 102, -24, 11, 10, 67, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -84, 13, 9, 5, 229, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { -99, -120, 14, 12, 35, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { 66, -122, 9, 8, 285, kind = "pebbles", c = { 60, 40, 26 }, a = 0.31 },
      { -106, 32, 9, 7, 326, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { -74, 28, 17, 15, 48, kind = "oil", c = { 24, 22, 22 }, a = 0.23 },
      { -114, -105, 10, 9, 334, kind = "blot", c = { 60, 40, 26 }, a = 0.32 },
      { -56, -111, 12, 12, 307, kind = "pebbles", c = { 60, 40, 26 }, a = 0.35 },
      { 62, -108, 12, 42, -0, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -90, -25, 14, 60, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 104, -116, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -60, -144, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 62, -110, 34, c = { 1.00, 0.78, 0.48 }, a = 0.22 }, { -90, 70, 34, c = { 0.95, 0.78, 0.52 }, a = 0.22 }, { 90, 70, 34, c = { 0.95, 0.78, 0.52 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -150, x1 = 150, z1 = 150, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    rails = { { 62, -150, 62, -30 }, { -150, -25, -10, -25 } }, -- cprail1: to the last sleeper (were -60 / -30)
    railTex = IRON,
    glows = {
      { 62, 40, -110, 9, c = { 1.0, 0.8, 0.5 }, a = 0.45 },
      { 62, 30, -150, 30, c = { 0.2, 0.2, 0.3 }, a = 0.3 },                                -- the tunnel mouth's cold breath
      { -120, 18, 100, 10, c = { 1.0, 0.5, 0.2 }, a = 0.4, pulse = 5 },                     -- the stove
    },
    mist = { { -120, 100, 14, y = 22, c = { 0.5, 0.48, 0.48 }, a = 0.18, rise = 5, top = 50 } },   -- the stove's smoke
    grade = { 0.96, 0.86, 0.74, 0.05, vignette = 0.32 },
  },
  obstacles = {
    -- the SNAGEM CRATE on the handcar's rails: a FIGHTING type shoves it off
    { id = "i7_crate", kind = "type", thing = "heavy_crate", x = 62, y = 0, z = -76, f = 0, w = 40, d = 20, h = 26, flag = "i7.crate",
      look = "i7.crate_look", hint = "i7.crate_hint", solvedLine = "i7.crate_solved", doneLook = "i7.crate_done" },
    { id = "i7_shed_sign", kind = "sign", x = 110, y = 0, z = -40, f = 0, look = "i7.shed_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "i7_colt", char = 108, x = -40, y = 0, z = 40, f = 0, trainer = "i7.colt", sight = 60, name = "i7.colt_name" },
  },
  triggers = {
    { id = "i7_handcar", x = 62, y = 0, z = -110, w = 40, d = 14, script = "i7.handcar", when = { flag = "i7.asked" } },
    { id = "sq40_valve", x = -110, y = 0, z = 50, w = 18, d = 12, script = "sq40.part2", when = { flag = "i7.asked" } },
  },
  props = {
    { id = "im1_walls", piece = "im1.shed_hall", x = 0, y = 0, z = 0, f = 0, scale = 1, solid = false },
    { id = "l11_1", piece = "cipher_lab.floor_clamp", x = -138, y = 0, z = -1, f = 144, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.metal_box", x = -138, y = 0, z = -43, f = 146, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = -116, y = 0, z = -2, f = 305, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_4", piece = "pyrite.grate_plate", x = -116, y = 0, z = -46, f = 161, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.metal_box", x = -98, y = 0, z = -46, f = 45, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.floor_clamp", x = -78, y = 0, z = -48, f = 292, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.floor_clamp", x = -53, y = 0, z = -5, f = 88, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_8", piece = "pyrite.grate_plate", x = -53, y = 0, z = -49, f = 304, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_9", piece = "pyrite.grate_plate", x = -35, y = 0, z = -5, f = 13, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_10", piece = "pyrite.grate_plate", x = -35, y = 0, z = -47, f = 144, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_11", piece = "cipher_lab.steel_cylinder", x = 82, y = 0, z = 2, f = 349, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_12", piece = "under.barrel", x = 51, y = 0, z = 34, f = 293, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_13", piece = "under.metal_box", x = 59, y = 0, z = 37, f = 43, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_14", piece = "under.metal_box", x = -3, y = 0, z = 70, f = 36, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_15", piece = "pyrite.barrel_lying", x = -10, y = 0, z = 78, f = 357, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_16", piece = "cipher_lab.floor_clamp", x = 58, y = 0, z = 86, f = 249, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_17", piece = "pyrite.barrel_lying", x = 67, y = 0, z = 81, f = 6, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_18", piece = "under.metal_box", x = -67, y = 0, z = 121, f = 7, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = 68, y = 0, z = 135, f = 238, scale = 0.94, solid = false }, -- l11gen
    -- the HANDCAR (a steel deck on wheels) at the tunnel mouth, the sleepers of both roads
    { id = "s_ties1", piece = "legends.track_ties", x = 62, y = 0, z = -110, f = 90, solid = false },
    { id = "s_ties2", piece = "legends.track_ties", x = -90, y = 0, z = -25, f = 0, solid = false },
    { id = "s_handcar", piece = "pol_b.handcar", x = 62, y = 0, z = -118, f = 0, solid = false }, -- polishB: an original rail handcar (was a metal box scaled 2.2 on two cart wheels)
    { id = "s_lever", piece = "cipher_lab.pipe_post_b", x = 62, y = 2, z = -122, f = 0, scale = 0.5, solid = false },
    -- Hennick's old SHUNTER on the south-west road
    { id = "s_shunter", piece = "outskirt.locomotive", x = -96, y = 0, z = -25, f = 0, scale = 0.8, solid = false },
    -- the tunnel mouth (north wall): timbers and a lamp
    { id = "s_mouth1", piece = "pyrite.pipe_u", x = 62, y = 0, z = -146, f = 0, scale = 1.2, solid = false },
    { id = "s_lamp", piece = "lights.barrel_lantern", x = 104, y = 0, z = -120, f = 0 },
    -- the shed floor: the workbench, the sand bin, barrels, the stove, spares
    { id = "s_bench", piece = "original3.workbench", x = -120, y = 0, z = 50, f = 90 },
    { id = "s_stove", piece = "pyrite.furnace_shed", x = -126, y = 0, z = 108, f = 90, scale = 0.35 },
    { id = "s_barrels", piece = "pyrite.barrel_group", x = 120, y = 0, z = 110, f = 0 },
    { id = "s_crates", piece = "pyrite.crate_stack_b", x = 126, y = 0, z = 40, f = 0, scale = 0.8 },
    { id = "s_spare", piece = "outskirt.crate_wheel", x = -60, y = 0, z = -120, f = 20 },
    { id = "s_gen", piece = "outskirt.generator_slab", x = -126, y = 0, z = -100, f = 90, scale = 0.7 },
    { id = "s_pipes", piece = "pyrite.pipe_l", x = 140, y = 0, z = -100, f = 270, solid = false },
    { id = "s_tube1", piece = "lights.tube_light_b", x = -60, y = 66, z = -148, f = 0, solid = false },
  },
  doors = {
    { id = "shed_out", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:i7_platform", entry = 2 } },
  },
  finds = {
    { id = "i7_find_shed", x = 130, z = 80, item = 22, n = 1 },     -- SUPER POTION by the barrels
  },
}
