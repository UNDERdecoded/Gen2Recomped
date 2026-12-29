-- COLOSSEUM+ POSTGAME round 2 room "plus:e3_dig": E3 SNAGEM REGROUPS - the NEW DIG (COLOSSEUM_PLUS.md 3.5 E3, 9 #12: "disc kit +
-- new scaffolding"). GONZAP wants a wing for a hundred cages, so the crew is cutting a raw tunnel west into the canyon wall
-- from the halls. An ORGANIC dug space (the room shape standard, 23): a winding passage on its own outline
-- (postgame/E3Shape -> polish/PolishShape.cave, the sculpted rock of polish/PolishSculpt), a SCAFFOLD chamber on a raised (stepped)
-- ledge in the west (SQ49 Scaffold Sabotage: three pins, RIGGER MOSS), DIGGER PIKE (sight), the SPOIL HEAP across the way
-- north to the chute (P3: GROUND). Canyon rock and earth by reference (M2_out / M3_cave_1F_1), the gang's timbers, rails,
-- work lamps. Fixed north camera; the way in from the south.
--   entries: 1 the south mouth (from the halls' west end), 2 the north end (back from the chute).
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local FREE = { all = { { flag = "e3.jory_free" }, { flag = "e3.done", is = false } } }
return {
  kind = "room",
  id = "plus:e3_dig",
  base = "M1_houseA_1F",
  title = "SNAGEM HIDEOUT - THE NEW DIG",
  entries = { { 0, 0, 160, 180 }, { 30, 0, -196, 0 } },
  ground = {
    camCut = { h = 8 },
    kind = "cave", x0 = -150, z0 = -236, x1 = 150, z1 = 190, wallH = 64,
    south = { h = 9, gaps = { { -18, 18 } }, porch = 24 },
    exitMark = true,
    dress = { floor = EARTH, wall = ROCK, trim = ROCK, plate = DIRT },
    clear = { 0.03, 0.025, 0.02 },
    light = { amb = { 0.32, 0.29, 0.25 }, inf = { { 0.3, 0.85, 0.4, 0.45, 0.38, 0.26 } },
      pts = { { 0, 44, 150, 1.0, 0.78, 0.45 }, { -84, 40, -40, 1.0, 0.72, 0.4 }, { 30, 40, -150, 1.0, 0.72, 0.4 }, { -30, 40, 40, 0.95, 0.72, 0.42 } } },
    polish = {
      faces = false,
      rock = ROCK, -- (PolishSculpt.extend reads polish.rock first: its ipairs list stops at a nil first entry)
      surfaces = { worn = DIRT, grime = GRIME, rock = ROCK },
      mouths = { { 30, -236, 0, 34, 30, 22 } }, -- polishC: the way on to the chute framed as a dug mouth (polish/PolishExit; it was the bare tunnel end)
      trails = { { pts = { { 0, 190 }, { 0, 130 }, { -28, 72 }, { -38, 12 }, { -10, -48 }, { 28, -108 }, { 30, -170 }, { 30, -226 } }, w = 26, s = "worn" },
        { pts = { { -38, 12 }, { -70, -30 } }, w = 18, s = "worn" } },
      patches = { { x = 40, z = 60, r = 18, s = "grime", tint = { 110, 100, 90 } }, { x = -60, z = 110, r = 16, s = "rock", tint = { 150, 140, 130 } } },
      relief = { seed = 31, noise = { amp = 1.4, scale = 26 }, trails = 1.2,
        -- the scaffold's raised bench in the west chamber (stepped curbs: walkable), a spoil shelf by the cart
        plazas = { { -126, -72, -86, -30, 8, steps = 2, s = "rock", curb = 2 }, { 46, -86, 72, -60, 6, steps = 2, s = "rock", curb = 2 } },
        flat = { { 0, 160, 24 }, { 30, -170, 30 }, { 30, -200, 20 } } },
    },
  },
  -- the organic plan (postgame/E3Shape -> polish/PolishShape.cave): the winding tunnel, the scaffold chamber on its ledge
  pgShape = { cave = {
    seed = 31, cell = 8, rough = 0.3, jag = { amp = 10, scale = 34 }, lip = { 0.3, 0.65 },
    paths = { { pts = { { 0, 196 }, { 0, 130 }, { -28, 72 }, { -38, 12 }, { -10, -48 }, { 28, -108 }, { 30, -170 }, { 30, -232 } },
      w = { 44, 52, 60, 64, 58, 54, 52, 40 } } },
    chambers = { { -84, -36, 52 }, { 28, -150, 40 } },
    nooks = { { 52, 52, 22 }, { -64, 116, 18 }, { -120, -20, 16 } },
    pillars = { { -40, -40, 9 }, { 58, -60, 8 } },
    keep = { { -20, 166, 20, 190 }, { 6, -236, 54, -196 }, { 4, -184, 56, -150 } },
  } },
  obstacles = {
    -- P3: the spoil heap across the way north to the chute (GROUND; the RANGERS' loan)
    { id = "e3_spoil", kind = "type", thing = "sand_mound", x = 30, y = 0, z = -170, f = 0, w = 48, d = 16, flag = "e3.spoil",
      look = "e3.spoil_look", hint = "e3.spoil_hint", solvedLine = "e3.spoil_solved", doneLook = "e3.spoil_done" },
  },
  npcs = {
    { id = "e3_pike", char = 108, x = -50, y = 0, z = 36, f = 90, trainer = "e3.pike", sight = 56, name = "e3.pike_name" },
    { id = "e3_jory_dig", char = 90, x = 6, y = 0, z = 116, f = 0, talk = "e3.talk_jory_dig", name = "e3.jory_name", when = FREE },
    { id = "sq49_moss", char = 108, x = -70, y = 0, z = -10, f = 270, talk = "sq49.talk_moss", name = "sq49.moss_name",
      when = { all = { { flag = "sq49.pins" }, { flag = "sq49.done", is = false } } } },
  },
  triggers = {
    { id = "e3_aid_dig", x = 12, y = 0, z = 150, w = 10, d = 10, script = "e3.first_aid" }, -- the crew's first-aid crate at the dig's mouth
    { id = "e3_dig_in", x = 0, y = 0, z = 142, w = 40, d = 10, script = "e3.dig_in", when = { flag = "e3.seen_dig", is = false } },
    -- SQ49: the scaffold's three pins (the ledge, the chamber's mouth, the tower foot)
    { id = "sq49_pin1", x = -108, y = 0, z = -52, w = 10, d = 8, script = "sq49.pin1", when = { flag = "e3.asked" } },
    { id = "sq49_pin2", x = -82, y = 0, z = -6, w = 10, d = 8, script = "sq49.pin2", when = { flag = "e3.asked" } },
    { id = "sq49_pin3", x = -60, y = 0, z = -66, w = 10, d = 8, script = "sq49.pin3", when = { flag = "e3.asked" } },
  },
  props = {
    -- the scaffold climbing the west chamber's face (the gang's girder towers), its planks and lamps
    { id = "e3_sc_1", piece = "under.girder_tower", x = -118, y = 8, z = -66, f = 90, scale = 0.32, solid = false, when = { flag = "sq49.pins", is = false } },
    { id = "e3_sc_2", piece = "under.girder_tower", x = -118, y = 8, z = -30, f = 90, scale = 0.32, solid = false, when = { flag = "sq49.pins", is = false } },
    { id = "e3_sc_fallen", piece = "snagem.scrap_plate", x = -110, y = 8, z = -50, f = 60, scale = 0.6, solid = false, when = { flag = "sq49.pins" } },
    { id = "e3_sc_lamp", piece = "lights.lamp_stand", x = -96, y = 8, z = -74, f = 0, scale = 0.9, solid = false },
    -- the dig's rails, cart and timbers
    { id = "e3_rails", piece = "legends.track_ties", x = 28, y = 0, z = -120, f = 30, scale = 0.6, solid = false },
    { id = "e3_cart", piece = "pyrite.ore_works", x = 60, y = 0, z = -100, f = 270, scale = 0.32 },
    { id = "e3_drums", piece = "outskirt.drums_green_pair", x = 56, y = 0, z = 48, f = 0, scale = 0.8 },
    { id = "e3_crates", piece = "pyrite.crates_low", x = -64, y = 0, z = 120, f = 90, scale = 0.8 },
    { id = "e3_winch", piece = "outskirt.crate_wheel", x = 64, y = 0, z = -150, f = 270, scale = 0.8 },
    { id = "e3_tools", piece = "original3.workbench", x = -122, y = 0, z = -20, f = 90, scale = 0.6 },
    { id = "e3_lamp_s", piece = "lights.barrel_lantern", x = -24, y = 0, z = 168, f = 0, solid = false },
    { id = "e3_aid_box", piece = "original2.produce_crates", x = 18, y = 0, z = 162, f = 0, scale = 0.35, solid = false },
    { id = "e3_lamp_s2", piece = "lights.barrel_lantern", x = 24, y = 0, z = 168, f = 0, solid = false },
    { id = "e3_lamp_m", piece = "lights.barrel_lantern_b", x = 30, y = 0, z = 0, f = 0, solid = false },
    { id = "e3_lamp_n", piece = "lights.lamp_stand", x = 54, y = 0, z = -190, f = 0, scale = 0.9, solid = false },
    { id = "e3_barrels", piece = "pyrite.barrel_group", x = -20, y = 0, z = -96, f = 0, scale = 0.7 },
    { id = "e3_rock_a", piece = "desert.rock_pair_low", x = 70, y = 0, z = 10, f = 30, scale = 0.6 },
  },
  look = {
    rails = { { -13.6, -96, 69.6, -144, gauge = 7.2, w = 1.0 } }, railTex = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }, -- cprail1: rails on the dig cart's sleepers (they lay bare), out to the winch
    glows = { { -96, 30, -74, 22, c = { 1.0, 0.8, 0.5 }, a = 0.22 }, { 54, 30, -190, 22, c = { 1.0, 0.8, 0.5 }, a = 0.22 } },
    mist = { { 0, -60, 90, y = 2, c = { 0.55, 0.5, 0.45 }, a = 0.10 } },
  },
  doors = {
    { id = "to_hall", x = 0, y = 0, z = 200, r = 10, to = { room = "plus:e3_hall", entry = 4 } },
    { id = "to_chute", x = 30, y = 0, z = -222, r = 10, to = { room = "plus:e3_chute", entry = 1 }, when = { flag = "e3.spoil" } },
  },
}
