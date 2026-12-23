-- COLOSSEUM+ LEGENDS round 22 room "plus:i3_sump": THE RUSTGATE MINE, room 6 of 7 - THE FLOODED SUMP (side quest SQ17
-- "Miner's Lament", chapter I3; COLOSSEUM_PLUS.md 9 #5). The old No. 1 drift off the No. 3 ORE GALLERY's head (west):
-- a cave chamber (legends/LegendShape: the drift in from the gallery, the sump chamber, the pump stage, the flooded drift on
-- to the shaft bottom) ASSEMBLED BY REFERENCE as the gallery (Pyrite's rock / dirt / iron, the Under's timber, the police
-- station's rail strip); THE FIRST PUMP's original model as the old steam pump, the crawler's piston as its engine.
--   * the old pump's DYNAMO (TYPE PUZZLE: ELECTRIC - the RANGERS' loan otherwise) -> the PUMP LEVER (A; the scene): the
--     drift's black water (an animated sheet) drains and the sunk grate under it opens the way north;
--   * a first-aid locker, a find, the drift's sign.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local CONC = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local WET = { flag = "sq17.drained", is = false }
local DRY = { flag = "sq17.drained" }
return {
  kind = "room",
  id = "plus:i3_sump",
  base = "M2_houseA_1F",
  title = "THE FLOODED SUMP",
  -- 1 = in from the No. 3 gallery (the drift, south); 2 = back from the old shaft bottom (north)
  entries = { { 0, 0, 140, 180 }, { 0, 0, -152, 0 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -150, z0 = -180, x1 = 150, z1 = 170,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    camCut = { h = 10 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    -- the PUMP STAGE (timber, 8 u) against the west wall, its steps east
    levels = { { -140, -34, -84, 44, 8 } },
    ramps = { { -84, -10, -64, 28, 8, 0, axis = "x" } },
    clear = { 0.04, 0.032, 0.026 },
    light = { amb = { 0.34, 0.3, 0.27 }, inf = { { 0.25, 0.85, 0.45, 0.7, 0.58, 0.44 } },
      pts = { { 0, 40, 130, 0.95, 0.62, 0.3 }, { -110, 40, 4, 0.9, 0.62, 0.3 }, { 40, 30, -10, 0.6, 0.62, 0.7 }, { 0, 30, -120, 0.5, 0.6, 0.72 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = { { x = 120, z = 120, r = 12, h = 24, n = 7 }, { x = -130, z = 120, r = 12, h = 22, n = 7 }, { x = 110, y = 20, z = -60, r = 14, h = 20, n = 7 } },
    },
    polish = {
      doorways = { { x = 0, z = -180, f = 0, kind = "mine", w = 15, h = 22, depth = 3, s = "wood", s2 = "wood" } }, -- the drift on to the shaft bottom
      faces = { inset = 5, peaks = 22, tint = { 200, 176, 156 } },
      scree = { n = 1.4, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = { { x = -100, z = 4, r = 40, s = "conc", tint = { 150, 140, 130 } }, { x = 50, z = 40, r = 34, s = "gravel", tint = { 130, 112, 96 } },
        { x = 0, z = -80, r = 40, s = "gravel", tint = { 90, 84, 80 } } },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        ledges = { { y = 70, h = 5, d = 12, s = "wood" } },
        posts = {
          { x = -30, z = 110, w = 6, h = 44, s = "wood" }, { x = 30, z = 110, w = 6, h = 44, s = "wood" },
          { x = -26, z = -50, w = 6, h = 44, s = "wood" }, { x = 26, z = -50, w = 6, h = 44, s = "wood" },
          { x = -26, z = -140, w = 6, h = 44, s = "wood" }, { x = 26, z = -140, w = 6, h = 44, s = "wood" },
        },
        beams = { { -34, 110, 34, 110, 44, 6, 5, s = "wood" }, { -30, -50, 30, -50, 44, 6, 5, s = "wood" }, { -30, -140, 30, -140, 44, 6, 5, s = "wood" } },
        floor = {
          -- the old ore line down the drift (rails) and a hazard plate at the stage's foot
          grates = { { -8, -176, -6, 150, s = "rail", tint = { 170, 150, 140 } }, { 6, -176, 8, 150, s = "rail", tint = { 170, 150, 140 } } },
          inlays = { { -64, -10, -56, 28, s = "conc", tint = { 210, 180, 80 } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 120, s = "rock", face = "rock", tint = { 176, 148, 128 } },
        apron = { depth = 160, s = "floor", tint = { 160, 140, 122 } },
      },
    },
  },
  look = {
    pools = { { 0, 120, 26, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { -104, 4, 32, c = { 1.0, 0.75, 0.45 }, a = 0.32 } },
    dust = { rate = 8, x0 = -150, z0 = -180, x1 = 150, z1 = 170, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.34, wind = 2 },
    glows = {
      { -96, 26, 24, 8, c = { 0.5, 0.8, 1.0 }, a = 0.4, pulse = 5, when = { flag = "sq17.power" } },   -- the dynamo, live
      { -40, 30, 100, 8, c = { 1.0, 0.8, 0.45 }, a = 0.42, pulse = 3 }, { 40, 30, 60, 8, c = { 1.0, 0.8, 0.45 }, a = 0.42, pulse = 4 },
    },
    mist = { { 0, -96, 60, y = 2, c = { 0.08, 0.09, 0.1 }, a = 0.45, when = WET } },
  },
  -- the drift's BLACK WATER (ocean/OceanLook's lake sheet, draw-only) until the pump drains it; the sunk grate under it is
  -- the water's own barrier (as POSTGAME's pump room)
  ocean = { lake = { water = {}, when = WET, y = 1.6, minY = 0.4, dim = 0.32,
    sheets = { { { -34, -136 }, { -10, -140 }, { 14, -137 }, { 34, -132 }, { 36, -96 }, { 34, -58 }, { 10, -54 }, { -14, -57 }, { -36, -60 }, { -38, -98 } } } } },
  obstacles = {
    { id = "sq17_sump_grate", kind = "gate", piece = "pyrite.grate_plate", x = 0, y = 0, z = -96, w = 60, d = 76, look = "sq17.sign_sump", when = DRY },
    { id = "sq17_dynamo", kind = "type", thing = "generator", x = -100, y = 8, z = 26, f = 90, flag = "sq17.power",
      look = "sq17.dynamo_look", hint = "sq17.dynamo_hint", solvedLine = "sq17.dynamo_solved", doneLook = "sq17.dynamo_done" },
    { id = "sq17_sign_sump", kind = "sign", x = 40, y = 0, z = 130, f = 0, look = "sq17.sign_sump", piece = "original3.village_sign" },
  },
  triggers = {
    { id = "sq17_sump_in", x = 0, y = 0, z = 100, w = 40, d = 14, script = "sq17.sump_in", walkIn = true },
    { id = "sq17_pump", x = -96, y = 8, z = -8, w = 10, d = 10, script = "sq17.pump", uxHint = { icon = "hand", spent = DRY } },
    { id = "sq17_aid_sump", x = 24, y = 0, z = 136, w = 12, d = 10, script = "sq17.first_aid", uxHint = "heal", walkIn = true },
  },
  finds = {
    { id = "sq17_find_sump", x = 96, y = 0, z = -30, item = 21, n = 1 },   -- HYPER POTION on the spoil bench
  },
  zones = { { id = "sq17_sump_wild", x = 50, y = 0, z = 20, w = 70, d = 60, h = 30, table = "dex_areas.rustgate_deep", rate = 0.03 } },
  props = {
    -- the PUMP STAGE: the old steam pump (THE FIRST PUMP's original model), its engine, the dynamo's case, the lever post
    { id = "sq17_pump_beam", piece = "legends.first_pump", x = -128, y = 8, z = -20, f = 90, scale = 0.34 }, -- (played: at 0.6 it walled off the camera at the lever)
    { id = "sq17_pump_engine", piece = "crawler.piston", x = -122, y = 8, z = 22, f = 0, scale = 0.55 },
    { id = "sq17_lever", piece = "cipher_lab.pipe_post_b", x = -96, y = 8, z = -18, f = 0 },
    { id = "sq17_stage_rail_n", piece = "crawler.deck_rail", x = -110, y = 8, z = -32, f = 90 },
    { id = "sq17_stage_rail_s", piece = "crawler.deck_rail", x = -110, y = 8, z = 42, f = 90 },
    { id = "sq17_pump_pipes", piece = "cipher_lab.machine_pipes", x = -146, y = 30, z = 4, f = 90, solid = false },
    { id = "sq17_pump_pipe2", piece = "under.pipe_straight", x = -60, y = 2, z = -60, f = 45, solid = false },
    { id = "sq17_drum", piece = "crawler.cable", x = -60, y = 0, z = 40, f = 0, scale = 0.6 },
    -- the drift: an ore cart on the old line, spoil, timber stacks, lanterns; a spoil heap and crates in the chamber (density 22)
    { id = "sq17_heap_s", piece = "desert.rock_blocks", x = 32, y = 0, z = 8, f = 200, scale = 0.45 },
    { id = "sq17_crates_s", piece = "cipher_lab.metal_crates", x = -26, y = 0, z = 50, f = 10, scale = 0.7 },
    { id = "sq17_heap_s2", piece = "desert.rock_pair_low", x = -30, y = 0, z = -20, f = 60, scale = 1.2 },
    { id = "sq17_drum_s", piece = "crawler.cable", x = 20, y = 0, z = -30, f = 0, scale = 0.6 },
    { id = "sq17_cart", piece = "pol_b.handcar", x = 0, y = 0, z = 40, f = 0, scale = 0.8 },
    { id = "sq17_spoil_1", piece = "desert.rock_pair_low", x = 70, y = 0, z = 70, f = 30 },
    { id = "sq17_spoil_2", piece = "desert.rock_shards", x = 84, y = 0, z = -40, f = 120 },
    { id = "sq17_spoil_3", piece = "desert.boulder_b", x = -50, y = 0, z = 110, f = 200, scale = 1.2 },
    { id = "sq17_timber", piece = "relic_forest.plank_mossy", x = 60, y = 0, z = 110, f = 80, solid = false },
    { id = "sq17_crates", piece = "under.crate_pair", x = 100, y = 0, z = 60, f = 20, scale = 0.8 },
    { id = "sq17_barrels", piece = "under.barrels_pair", x = 74, y = 0, z = -70, f = 300 },
    { id = "sq17_aid_box", piece = "cipher_lab.metal_crate", x = 36, y = 0, z = 146, f = 90, scale = 0.6 },
    { id = "sq17_lamp_1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 100, f = 0 },
    { id = "sq17_lamp_2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 60, f = 0 },
  },
  doors = {
    { id = "sump_out", x = 0, y = 0, z = 166, r = 10, to = { room = "plus:i3_gallery", entry = 3 } },
    { id = "to_shaft", x = 0, y = 0, z = -174, r = 10, to = { room = "plus:i3_shaft", entry = 1 } },
  },
}
