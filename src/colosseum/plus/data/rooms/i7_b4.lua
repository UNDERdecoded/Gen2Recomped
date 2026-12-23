-- COLOSSEUM+ LEGENDS round 11 room "plus:i7_b4": UNDER B4 - THE DEAD-END SIDING (chapter I7 "Freight Line"; COLOSSEUM_PLUS.md
-- 3.4 "Under B4"). The ore line's old siding under the hill, one level below the Under's lowest street: the handcar comes
-- down the incline from the engine shed (west); the freight VESK boarded ran in here on the points Wes set and stands
-- against the buffer stop (east), its engine still breathing steam. A low bore of the Under's concrete with cable runs,
-- the drainage gutter, the old siding lamps (SQ41: three of them dead).
-- ASSEMBLED BY REFERENCE: the Under subway's concrete sheets and pieces (M4_subway_B1, the catalog `under` / `legends`),
-- the Stand's freight cars and locomotive, Pyrite's barrels; original: the layout, the rails, the room life.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 40 }
local LIT1, LIT2, LIT3 = { flag = "sq41.l1" }, { flag = "sq41.l2" }, { flag = "sq41.l3" }
return {
  kind = "room",
  id = "plus:i7_b4",
  base = "M1_houseA_1F",
  title = "UNDER B4 - THE SIDING",
  -- 1 = off the handcar (west); 2 = out of the freight cars' door
  entries = { { -140, 0, 40, 90 }, { 20, 0, 0, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    camCut = { h = 12 },
    kind = "cave", x0 = -180, z0 = -150, x1 = 180, z1 = 150,
    south = { h = 8, porch = 6 },
    dress = { floor = FLOOR, wall = WALL, trim = WALL, plate = WALL },
    -- the TRAIN on the siding and the buffer-stop end: collision-only blocks (as walls they drew as a rock slab over the cars)
    blocks = { { -180, -150, 180, -36 }, { 168, -36, 180, 150 } },
    polish = { faces = false, surfaces = { ballast = DUST, iron = IRON }, -- polishB: iron for the car door's frame
      doorways = { { x = 20, z = -37, y = 0, f = 0, kind = "door", w = 15, h = 22, depth = 2, s = "iron", s2 = "iron" } }, -- polishB: the freight car's side door (polish/DoorwayB)
      trails = {
      { pts = { { -180, -60 }, { 180, -60 } }, w = 34, s = "ballast", tint = { 74, 70, 66 } },
      { pts = { { -180, 40 }, { -60, 40 }, { 40, 10 } }, w = 18, s = "ballast", tint = { 80, 76, 72 } } } },
    clear = { 0.01, 0.01, 0.015 },
    light = { amb = { 0.3, 0.3, 0.36 }, inf = { { 0.3, 0.85, 0.4, 0.4, 0.4, 0.5 } },
      pts = { { -150, 30, 40, 0.9, 0.7, 0.45 }, { 20, 30, -20, 1.0, 0.75, 0.45 }, { 150, 30, 0, 1.0, 0.5, 0.25 } } },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -20, 114, 16, 15, 113, kind = "blot", c = { 36, 38, 44 }, a = 0.40 },
      { 48, -36, 14, 14, 198, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -104, 108, 13, 10, 299, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { -8, 102, 11, 9, 246, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { 21, -43, 16, 15, 280, kind = "blot", c = { 36, 38, 44 }, a = 0.33 },
      { 151, 61, 12, 11, 261, kind = "blot", c = { 36, 38, 44 }, a = 0.32 },
      { 96, 89, 11, 10, 243, kind = "blot", c = { 36, 38, 44 }, a = 0.30 },
      { -117, -105, 10, 10, 70, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { 2, -90, 17, 14, 351, kind = "blot", c = { 36, 38, 44 }, a = 0.29 },
      { 76, 101, 13, 9, 199, kind = "pebbles", c = { 36, 38, 44 }, a = 0.41 },
      { -15, 52, 9, 6, 163, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { -132, 31, 7, 5, 207, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { 14, 26, 11, 8, 209, kind = "pebbles", c = { 36, 38, 44 }, a = 0.31 },
      { -147, -67, 12, 11, 99, kind = "pebbles", c = { 36, 38, 44 }, a = 0.31 },
      { -149, -113, 15, 10, 12, kind = "blot", c = { 36, 38, 44 }, a = 0.37 },
      { -82, 94, 12, 8, 337, kind = "blot", c = { 36, 38, 44 }, a = 0.34 },
      { 86, -124, 9, 8, 222, kind = "blot", c = { 36, 38, 44 }, a = 0.38 },
      { 114, 74, 17, 15, 243, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { -149, -41, 9, 6, 190, kind = "blot", c = { 36, 38, 44 }, a = 0.31 },
      { -142, 18, 16, 10, 96, kind = "blot", c = { 36, 38, 44 }, a = 0.42 },
      { -37, -8, 8, 5, 98, kind = "blot", c = { 36, 38, 44 }, a = 0.32 },
      { -64, -86, 9, 7, 104, kind = "pebbles", c = { 36, 38, 44 }, a = 0.29 },
      { 88, 51, 7, 5, 308, kind = "blot", c = { 36, 38, 44 }, a = 0.37 },
      { -23, 23, 14, 13, 280, kind = "pebbles", c = { 36, 38, 44 }, a = 0.39 },
      { -45, -33, 16, 10, 9, kind = "pebbles", c = { 36, 38, 44 }, a = 0.33 },
      { 66, -37, 13, 8, 192, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -47, -68, 15, 13, 8, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { 123, -1, 9, 8, 106, kind = "blot", c = { 36, 38, 44 }, a = 0.39 },
      { -19, -114, 13, 12, 255, kind = "blot", c = { 36, 38, 44 }, a = 0.32 },
      { 133, -6, 16, 12, 315, kind = "blot", c = { 36, 38, 44 }, a = 0.41 },
      { 0, -60, 15, 180, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -120, 40, 8, 60, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -10, 25, 8, 52, -107, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { -120, 140, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, 148, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 158, 130, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -150, 74, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 20, -32, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -150, 40, 34, c = { 0.90, 0.70, 0.45 }, a = 0.22 }, { 20, -20, 34, c = { 1.00, 0.75, 0.45 }, a = 0.22 }, { 150, 0, 34, c = { 1.00, 0.50, 0.25 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -180, z0 = -150, x1 = 180, z1 = 150, h = 26, c = { 0.85, 0.9, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    rails = { { -180, -60, 180, -60 } },
    railTex = IRON,
    glows = {
      { -150, 30, 40, 8, c = { 1.0, 0.8, 0.5 }, a = 0.45 },
      { 20, 34, -30, 9, c = { 1.0, 0.8, 0.5 }, a = 0.45 },                                  -- the car door's lamp
      { 150, 24, -50, 16, c = { 1.0, 0.45, 0.15 }, a = 0.4, pulse = 4, when = { flag = "i7.stopped", is = false } }, -- the engine's firebox
      { 172, 26, 0, 7, c = { 1.0, 0.2, 0.15 }, a = 0.6, pulse = 2 },                       -- the buffer stop's red lamp
      { -120, 30, 120, 8, c = { 1.0, 0.85, 0.55 }, a = 0.5, when = LIT1 },
      { 40, 30, 130, 8, c = { 1.0, 0.85, 0.55 }, a = 0.5, when = LIT2 },
      { 150, 30, 110, 8, c = { 1.0, 0.85, 0.55 }, a = 0.5, when = LIT3 },
    },
    pools = {
      { -120, 120, 34, c = { 1.0, 0.8, 0.5 }, a = 0.3, when = LIT1 }, { 40, 130, 34, c = { 1.0, 0.8, 0.5 }, a = 0.3, when = LIT2 },
      { 150, 110, 34, c = { 1.0, 0.8, 0.5 }, a = 0.3, when = LIT3 },
    },
    mist = {
      { 150, -60, 22, y = 34, c = { 0.82, 0.84, 0.88 }, a = 0.28, rise = 7, top = 40, when = { flag = "i7.stopped", is = false } },  -- steam
      { -60, 80, 60, y = 1, c = { 0.55, 0.6, 0.66 }, a = 0.12 },
    },
    grade = { 0.5, 0.48, 0.6, 0.08, vignette = 0.45 },
  },
  doors = {
    { id = "to_cars", x = 20, y = 0, z = -30, r = 10, to = { room = "plus:i7_cars", entry = 1 },
      look = { room = "M4_out", set = 2, x = 20, y = 0, z = -35.8, f = 0 }, stepIn = true }, -- polishB: a steel door panel on the car's side opens, Wes walks in (polish/DoorStepB; r2: the Under's panel - the Stand train's M4_train_1F set 1 drew open when shut, Pyrite's M2_out set 3 did not show on the car)
  },
  zones = { { id = "i7_b4_wild", x = -40, y = 0, z = 110, w = 60, d = 30, h = 30, table = "dex_areas.ironhollow_b4", rate = 0.03 } },
  triggers = {
    { id = "i7_b4_in", x = -110, y = 0, z = 40, w = 30, d = 40, script = "i7.b4" },
    { id = "i7_aid_b4", x = -110, y = 0, z = 74, w = 10, d = 8, script = "i7.first_aid" },   -- the rangers' first-aid box (a rest before the cars)
    { id = "i7_handcar_back", x = -166, y = 0, z = 40, w = 12, d = 30, script = "i7.handcar_back" },
    { id = "sq41_l1", x = -120, y = 0, z = 128, w = 16, d = 12, script = "sq41.l1", when = { flag = "i7.asked" } },
    { id = "sq41_l2", x = 40, y = 0, z = 136, w = 16, d = 12, script = "sq41.l2", when = { flag = "i7.asked" } },
    { id = "sq41_l3", x = 150, y = 0, z = 118, w = 16, d = 12, script = "sq41.l3", when = { flag = "i7.asked" } },
    { id = "sq40_lamp", x = -60, y = 0, z = 128, w = 16, d = 12, script = "sq40.part3", when = { flag = "i7.asked" } },
  },
  obstacles = {
    { id = "b4_siding_sign", kind = "sign", x = -100, y = 0, z = 10, f = 0, look = "i7.siding_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    -- SQ41: the lamp man's note-taker - a DIGGER from the Under who lost his way down here (gives the CHINCHOU when the lamps are lit)
    { id = "sq41_ossie", char = 80, x = 90, y = 0, z = 90, f = 270, talk = "sq41.talk_ossie", name = "sq41.ossie_name", when = { flag = "i7.asked" } },
  },
  props = {
    -- polishB: the scatter's three dry-grass clumps dropped (nothing grows in the siding's dark concrete bore)
    { id = "l11_1", piece = "desert.stone_a", x = -124, y = 0, z = -34, f = 354, scale = 0.94, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.metal_box", x = -33, y = 0, z = -34, f = 140, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = -169, y = 0, z = 22, f = 83, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.metal_box", x = -27, y = 0, z = 47, f = 80, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_8", piece = "under.metal_box", x = -68, y = 0, z = 91, f = 67, scale = 0.68, solid = false }, -- l11gen
    { id = "l11_9", piece = "outskirt.wagon_wheel", x = -58, y = 0, z = 83, f = 269, scale = 0.80 }, -- l11gen
    { id = "l11_10", piece = "outskirt.drum_green", x = 26, y = 0, z = 83, f = 230, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_11", piece = "under.metal_box", x = 23, y = 0, z = 73, f = 149, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_12", piece = "desert.stone_a", x = -29, y = 0, z = 136, f = 257, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_13", piece = "desert.stone_a", x = 8, y = 0, z = 136, f = 105, scale = 1.06, solid = false }, -- l11gen
    -- the siding: the stopped freight against the buffer stop
    { id = "t_ties1", piece = "legends.track_ties", x = -100, y = 0, z = -60, f = 0, solid = false },
    { id = "t_ties2", piece = "legends.track_ties", x = 60, y = 0, z = -60, f = 0, solid = false },
    { id = "t_ties3", piece = "legends.track_ties", x = 210, y = 0, z = -60, f = 0, solid = false },
    { id = "t_car1", piece = "legends.boxcar_a", x = -70, y = 2.6, z = -60, f = 0, solid = false },
    { id = "t_car2", piece = "legends.boxcar_b", x = -24, y = 2.6, z = -60, f = 0, solid = false },
    { id = "t_car3", piece = "legends.boxcar_a", x = 20, y = 2.6, z = -60, f = 0, solid = false },
    { id = "t_car4", piece = "legends.boxcar_b", x = 66, y = 2.6, z = -60, f = 0, solid = false },
    { id = "t_loco", piece = "outskirt.locomotive", x = 130, y = 0, z = -60, f = 0, solid = false },
    { id = "t_buffer", piece = "outskirt.rust_block", x = 176, y = 0, z = -60, f = 90, solid = false },
    -- the handcar at the incline's foot (west)
    -- polishB: the handcar was a metal box scaled 2.2 on two cart wheels: now an original rail handcar (plank deck, flanged
    -- wheels, pump stand and walking beam; data/models/library_polB.lua)
    { id = "h_deck", piece = "pol_b.handcar", x = -164, y = 0, z = 40, f = 90, solid = false },
    -- the bore: lamps (three dead: SQ41), cable runs, ducts, barrels
    { id = "l_lamp1", piece = "lights.barrel_lantern", x = -120, y = 0, z = 136, f = 0 },
    { id = "l_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 144, f = 0 },
    { id = "l_lamp3", piece = "lights.barrel_lantern", x = 158, y = 0, z = 126, f = 0 },
    { id = "l_lamp0", piece = "lights.barrel_lantern_b", x = -150, y = 0, z = 70, f = 0 },
    { id = "l_door", piece = "lights.wall_lamp_round", x = 20, y = 30, z = -36, f = 0, solid = false },
    { id = "d_pipe", piece = "pyrite.pipe_l", x = -176, y = 0, z = 110, f = 90, solid = false },   -- (the r11 first cut had ducts on the camera side: they filled the frame)
    { id = "d_pipe2", piece = "pyrite.pipe_u", x = 176, y = 0, z = 90, f = 270, solid = false },
    { id = "d_barrels", piece = "pyrite.barrel_group", x = -170, y = 0, z = 120, f = 0 },
    { id = "d_crates", piece = "pyrite.crate_stack_a", x = 100, y = 0, z = 136, f = 0, scale = 0.8 },
    { id = "d_box", piece = "under.metal_box", x = -60, y = 0, z = 140, f = 0, scale = 1.3 },
    { id = "d_aid", piece = "legends.trail_box", x = -110, y = 0, z = 86, f = 0 },
  },
  finds = {
    { id = "i7_find_b4", x = 166, z = 140, item = 21, n = 1, hidden = true },   -- HYPER POTION in the corner (hidden)
  },
}
