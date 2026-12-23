-- COLOSSEUM+ LEGENDS round 6 room "plus:i2_oldpump": THE PHENAC WATERWORKS, room 4 of 5 - THE OLD PUMP ROOM (chapter I2
-- "The Old Waterworks", COLOSSEUM_PLUS.md 3 / 9 #4). The city's FIRST pump: a steam engine on a stone plinth, older than
-- anything above it. ASSEMBLED BY REFERENCE in Phenac's sandstone (the oldest, darkest courses), the Under's rust and
-- iron, the Cipher lab's machinery as the engine's boiler, pipes and cylinders; original: the layout.
--   * PUMP THREE: its FIREBOX has been cold for years - a FIRE-type POKeMON lights it and the old engine wakes (the TYPE
--     PUZZLE kit's `brazier`; the ORRE RANGERS' loan POKeMON otherwise);
--   * the MAKER'S MARK on the plinth (an hourglass in a ring of leaves; nobody can place it - E10 "Echoes of Orre" closes
--     the loop: side quest SQ59 "Pump Signature"); ILKA comes down once pump two runs and points it out;
--   * a CIPHER PEON on watch; the TRANSFER ROOM's door (north-east) - its gate lifts once pump three runs.
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local PUMP3 = { flag = "i2.pump3" }
return {
  kind = "room",
  id = "plus:i2_oldpump",
  base = "M1_houseA_1F",
  title = "THE OLD PUMP ROOM",
  -- 1 = from the cistern's north gantry (south); 2 = back from the transfer room (north-east)
  entries = { { 0, 0, 136, 180 }, { 90, 0, -112, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -130, z0 = -150, x1 = 130, z1 = 150,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    walls = {
      { -130, 120, -100, 150, 10 }, { 100, 120, 130, 150, 10 }, -- the south corners (sewer1: 26 -> 10, the audit's c SOUTH)
      -- sewer1 (the build-right audit: the floor read as an empty plate - walk 0.92, nothing near the middle): two stone beds
      { 30, 20, 70, 56, 8 },                                      -- the VALVE MANIFOLD's bed (east of the walk to the engine)
      { -76, 0, -40, 36, 8 },                                     -- the SPARES bed (crates, drums) west of it
      { 14, -16, 46, 18, 6 },                                     -- the CONDENSER's plinth beside the walk (the room's middle)
      { -42, -16, -16, 12, 6 },                                   -- the OLD FEED PUMP's plinth across the walk from it
      { -130, -150, -90, -110, 40 },                              -- the coal bunker (north-west)
    },
    levels = { { -60, -112, 60, -40, 10 } },          -- the ENGINE PLINTH
    ramps = { { -20, -40, 20, -16, 10, 0 } },         -- its front steps (high end north)
    clear = { 0.03, 0.03, 0.035 },
    light = { amb = { 0.32, 0.31, 0.32 }, inf = { { 0.3, 0.85, 0.45, 0.56, 0.52, 0.46 } },
      pts = { { 0, 30, 60, 0.6, 0.55, 0.45 }, { 0, 30, -60, 0.9, 0.5, 0.25 }, { 90, 30, -110, 0.5, 0.6, 0.75 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME, wet = FLOOR },
      doorways = { { x = 90, z = -150, y = 0, f = 0, kind = "door", w = 15, h = 22, depth = 3, s = "trim", s2 = "band" } }, -- polishB: the transfer door's frame + recess (polish/DoorwayB)
      patches = {
        { x = -90, z = -100, r = 30, s = "grime", tint = { 70, 66, 62 } }, -- coal dust by the bunker
        { x = 70, z = 60, r = 22, s = "wet", tint = { 116, 126, 138 } }, { x = -60, z = 90, r = 18, s = "grime", tint = { 120, 110, 98 } },
      },
      hall = {
        surfaces = { grime = GRIME, iron = IRON },
        pilasters = { every = 52, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 54, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        -- the engine plinth's iron bed plate and its rails, the beam of the old walking beam overhead, the bunker's front
        boxes = {
          { -56, 10, -108, 56, 11.2, -44, "iron", tint = { 150, 140, 130 } },
          { -60, 0, -40.5, 60, 10, -40, "grime", tint = { 120, 112, 100 } },
          { -130, 0, -110, -90, 18, -108, "iron", tint = { 120, 110, 100 } },
        },
        beams = { { -110, -76, 110, -76, 70, 6, 8, "iron" } },
        posts = { { x = -100, z = -76, w = 8, h = 74, s = "iron", cap = "band" }, { x = 100, z = -76, w = 8, h = 74, s = "iron", cap = "band" } },
        floor = {
          grates = { { -40, 60, -20, 74, s = "trim", tint = { 150, 150, 156 } } },
          nosing = { s = "band", h = 2.4, d = 2.5 },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 110, s = "trim", face = "wall", tint = { 170, 160, 146 } },
        apron = { depth = 160, s = "floor", tint = { 180, 170, 156 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 42, -126, 8, 5, 171, kind = "blot", c = { 46, 58, 60 }, a = 0.28 },
      { -70, -58, 14, 11, 235, kind = "blot", c = { 46, 58, 60 }, a = 0.31 },
      { -2, -39, 13, 12, 195, kind = "blot", c = { 46, 58, 60 }, a = 0.28 },
      { -23, -60, 9, 8, 26, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { 4, 35, 17, 13, 122, kind = "blot", c = { 46, 58, 60 }, a = 0.41 },
      { 79, 98, 9, 8, 161, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { -60, -129, 9, 9, 94, kind = "blot", c = { 46, 58, 60 }, a = 0.31 },
      { 97, -116, 7, 5, 316, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -106, -97, 16, 10, 1, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 52, -114, 18, 15, 65, kind = "blot", c = { 46, 58, 60 }, a = 0.33 },
      { 73, 21, 11, 7, 161, kind = "blot", c = { 46, 58, 60 }, a = 0.40 },
      { -49, -110, 16, 10, 174, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -4, 37, 14, 10, 79, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { 47, 93, 12, 9, 118, kind = "pebbles", c = { 46, 58, 60 }, a = 0.30 },
      { -36, 4, 12, 9, 211, kind = "blot", c = { 46, 58, 60 }, a = 0.39 },
      { -85, -79, 14, 10, 346, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { 7, 58, 14, 9, 250, kind = "pebbles", c = { 46, 58, 60 }, a = 0.32 },
      { 64, 29, 12, 8, 296, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { -41, 91, 9, 9, 251, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { -97, 46, 12, 11, 44, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { 24, -111, 15, 11, 78, kind = "blot", c = { 46, 58, 60 }, a = 0.39 } },
    pools = { { -60, -144, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, -144, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 116, 44, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 60, 34, c = { 0.60, 0.55, 0.45 }, a = 0.22 }, { 0, -60, 34, c = { 0.90, 0.50, 0.25 }, a = 0.22 }, { 90, -110, 34, c = { 0.50, 0.60, 0.75 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -130, z0 = -150, x1 = 130, z1 = 150, h = 26, c = { 0.85, 0.95, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 16, -40, 12, c = { 1.0, 0.5, 0.2 }, a = 0.55, pulse = 2.5, when = PUMP3 },    -- the firebox lit
      { 0, 60, -80, 30, c = { 1.0, 0.6, 0.3 }, a = 0.18, when = PUMP3 },
      { 90, 30, -146, 10, c = { 0.6, 0.85, 1.0 }, a = 0.35 },
    },
    mist = { { 20, -90, 30, y = 50, c = { 0.85, 0.85, 0.88 }, a = 0.18, when = PUMP3 } },  -- steam off the engine
  },
  obstacles = {
    -- PUMP THREE's FIREBOX (TYPE PUZZLE: FIRE)
    { id = "pump3", kind = "type", thing = "brazier", x = 0, y = 10, z = -48, f = 0, flag = "i2.pump3",
      look = "i2.pump3_look", hint = "i2.pump3_hint", solvedLine = "i2.pump3_solved", doneLook = "i2.pump3_done" },
    -- the MAKER'S MARK on the plinth's west face
    { id = "makers_mark", kind = "sign", x = -64, y = 0, z = -76, f = 270, look = "i2.mark_look", piece = "signage.lit_panel", scale = 1.4 },
    -- the transfer room's door gate (north-east)
    { id = "transfer_gate", kind = "gate", x = 90, y = 0, z = -128, w = 40, d = 8, look = "i2.transfer_gate_look", when = PUMP3 },
    { id = "oldpump_sign", kind = "sign", x = -40, y = 0, z = 128, f = 0, look = "i2.oldpump_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i2_ilka_old", char = 118, x = -84, y = 0, z = -40, f = 90, talk = "i2.talk_ilka_old", name = "i2.ilka_name",
      when = { all = { { flag = "i2.pump2" }, { flag = "i2.beat_sluice", is = false } } } },
    { id = "i2_peon2", char = 30, x = 84, y = 0, z = 10, f = 270, trainer = "i2.peon2", sight = 60, name = "i2.peon_name" },
  },
  triggers = { { id = "i2_oldpump_in", x = 0, y = 0, z = 110, w = 60, d = 24, script = "i2.oldpump" } },
  props = {
    { id = "l11_1", piece = "pyrite.barrel_lying", x = -64, y = 0, z = -9, f = 40, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_2", piece = "cipher_lab.floor_clamp", x = -54, y = 0, z = -10, f = 337, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "cipher_lab.steel_cylinder", x = -31, y = 0, z = 25, f = 151, scale = 0.74, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.barrel", x = -27, y = 0, z = 31, f = 78, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "interiors.barrels_crate", x = -115, y = 0, z = -54, f = 226, scale = 1.01 }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.steel_cylinders", x = -108, y = 0, z = -20, f = 313, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_7", piece = "pyrite.crates_barrel", x = -115, y = 0, z = 27, f = 322, scale = 0.77 }, -- l11gen
    { id = "l11_8", piece = "under.barrel", x = -93, y = 0, z = 25, f = 10, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_9", piece = "pyrite.pipe_bend", x = -90, y = 0, z = 33, f = 31, scale = 0.90 }, -- l11gen
    { id = "l11_10", piece = "pyrite.crates_barrel", x = 114, y = 0, z = -39, f = 264, scale = 0.78 }, -- l11gen
    { id = "l11_11", piece = "pyrite.barrel", x = 121, y = 0, z = -57, f = 51, scale = 1.02, solid = false }, -- l11gen
    { id = "l11_12", piece = "pyrite.barrel_group", x = -79, y = 0, z = -127, f = 151, scale = 0.76 }, -- l11gen
    { id = "l11_13", piece = "under.metal_box", x = 81, y = 0, z = 129, f = 188, scale = 0.85, solid = false }, -- l11gen
    -- sewer1: on the two beds - the manifold (a valve, gauges, a pipe post) and the spares (crates, drums, a cable reel)
    { id = "s1_manifold_valve", piece = "legends2.vent_valve", x = 44, y = 8, z = 36, f = 0, scale = 0.9 },
    { id = "s1_manifold_gauges", piece = "crawler.gauge_panel", x = 60, y = 8, z = 30, f = 0 },
    { id = "s1_manifold_pipe", piece = "cipher_lab.pipe_post_a", x = 34, y = 8, z = 50, f = 0, solid = false },
    { id = "s1_condenser", piece = "pyrite.water_tank", x = 30, y = 6, z = 0, f = 90, scale = 0.24 },
    { id = "s1_condenser_pipe", piece = "cipher_lab.pipe_post_b", x = 18, y = 6, z = -12, f = 0, solid = false },
    { id = "s1_feed_pump", piece = "legends.first_pump", x = -29, y = 6, z = -2, f = 90, scale = 1.0 },
    { id = "s1_spares_crates", piece = "pyrite.crate_stack_a", x = -64, y = 8, z = 12, f = 90, scale = 0.8 },
    { id = "s1_spares_drums", piece = "pyrite.barrel_group", x = -50, y = 8, z = 26, f = 0, scale = 0.7, solid = false },
    { id = "s1_spares_cable", piece = "crawler.cable", x = -56, y = 8, z = -10, f = 0, scale = 0.8 },
    -- THE ENGINE: boiler, cylinders, the walking beam's frame, pipework (the Cipher lab's and the Under's pieces)
    { id = "boiler", piece = "pyrite.water_tank", x = -40, y = 10, z = -88, f = 0, scale = 0.3 },
    { id = "engine", piece = "snagem.hideout_engine", x = 20, y = 10, z = -84, f = 0, scale = 0.17 },
    { id = "cyls", piece = "cipher_lab.steel_cylinders", x = 50, y = 10, z = -104, f = 0 },
    { id = "pp1", piece = "cipher_lab.pipe_post_b", x = -50, y = 10, z = -56, f = 0, solid = false },
    { id = "pp2", piece = "cipher_lab.pipe_post_a", x = 50, y = 10, z = -56, f = 0, solid = false },
    { id = "flue", piece = "bk_phenac.pipe", x = -40, y = 10, z = -110, f = 0, solid = false, scale = 2.0 },
    { id = "duct_n", piece = "pyrite.pipe_u", x = 40, y = 64, z = -147, f = 0, solid = false, scale = 2.5 },
    -- the coal bunker, tools, crates
    { id = "coal", piece = "pyrite.barrel_sheet", x = -110, y = 0, z = -92, f = 90, solid = false },
    { id = "crates", piece = "interiors.barrels_crate", x = 110, y = 0, z = 100, f = 0 },
    { id = "bench", piece = "original3.workbench", x = -100, y = 0, z = 60, f = 90 },
    -- the transfer room's door frame, lamps
    -- polishB: the transfer door is a framed doorway (ground.polish.doorways) with the game's own door panel (door `look`)
    { id = "lamp_s1", piece = "lights.wall_sconce", x = -60, y = 44, z = -148, f = 0, solid = false },
    { id = "lamp_s2", piece = "lights.wall_sconce", x = 40, y = 44, z = -148, f = 0, solid = false },
    { id = "lamp_e", piece = "lights.barrel_lantern", x = 116, y = 0, z = 40, f = 270, solid = false },
  },
  doors = {
    { id = "to_cistern", x = 0, y = 0, z = 172, r = 10, to = { room = "plus:i2_cistern", entry = 2 } },
    { id = "to_transfer", x = 90, y = 0, z = -142, r = 10, to = { room = "plus:i2_transfer", entry = 1 }, when = PUMP3,
      look = { room = "M1_out", set = 1, x = 90, y = 0, z = -148.8, f = 0 }, stepIn = true, _bld = "polishB" }, -- polishB: Phenac's door panel opens, Wes walks in (polish/DoorStepB); _bld = shut while locked (hm/HmDoor)
  },
}
