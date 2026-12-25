-- COLOSSEUM+ LEGENDS round 6 room "plus:i2_tunnels": THE PHENAC WATERWORKS, room 2 of 5 - THE SERVICE TUNNELS (chapter
-- I2 "The Old Waterworks", COLOSSEUM_PLUS.md 9 #4: "Under corridors + Phenac water material"). The service level under
-- the intake: a ring of concrete bores round the MAINS PLINTH (the city's two great water mains on a low plinth, low so
-- the camera sees over it), ASSEMBLED BY REFERENCE from the Under subway's concrete, rust and tiles (M4_subway_B1, as
-- gym 3 and the Under's B4), its pipes, ducts, crates and lamps; the disc's water on the flooded stretch. Original: the
-- layout.
--   * the stair down from the intake (south-west) -> the WEST BORE: a fallen crate pins a drain where a LOTAD is stuck
--     (side quest SQ16 "Pipe Dreams": a FIGHTING-type POKeMON shifts the crate) -> the NORTH BORE: the VALVE CLOSET in the
--     north wall (side quest SQ12's code lock) and the FLOODED STRETCH (the old overflow backed up: a VALVE at each end
--     drains it - LOW / MIDDLE / HIGH, the room keeps no water level of its own) -> the EAST BORE: PEON SLUICE, the
--     Cipher cell's foreman, with a Shadow GRIMER (he runs for the cistern when beaten) -> the stair down to the cistern.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CONCRETE = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local SANDSTONE = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 40 }
-- sewer1 (user 2026-12-22: "floating water ... you have to drain instead of it sitting over a pit"): the flooded stretch
-- was a water sheet over the bore's flat floor. The NORTH BORE is a raised WALKWAY now (12 u, stairs up from the west and
-- east bores) and the flooded stretch an OVERFLOW TRENCH cut through it (x 10..100: the north wall and the mains plinth
-- are its sides, steps down at both ends) - the water stands in the trench (HIGH 10, MIDDLE 5, LOW dry floor), the old
-- overflow culvert in the north wall pours into it while it is flooded (sewer/SewerFx), its walls carry the water's marks
-- and a gauge, and the drained floor shows the silt, a drowned crate and the drain grate.
local TRENCH = {
  { 10, 0, -200, 100, 9.6, -199.6, "grime", tint = { 70, 78, 80 } }, { 10, 9.6, -200, 100, 10.8, -199.6, "grime", tint = { 36, 40, 42 } },
  { 10, 0, -120.4, 100, 9.6, -120, "grime", tint = { 70, 78, 80 } }, { 10, 9.6, -120.4, 100, 10.8, -120, "grime", tint = { 36, 40, 42 } },
  { 10, 4.6, -199.6, 100, 5.4, -199.4, "grime", tint = { 58, 64, 66 } },
  -- the gauge (west end of the north face): staff, LOW / MIDDLE / HIGH
  { 30, 0, -199.4, 38, 12, -198.9, "concrete", tint = { 226, 222, 210 } },
  { 30, 0.3, -198.9, 38, 1.5, -198.6, "concrete", tint = { 70, 170, 84 } },
  { 30, 4.4, -198.9, 38, 5.6, -198.6, "concrete", tint = { 232, 186, 60 } },
  { 30, 9.4, -198.9, 38, 10.6, -198.6, "concrete", tint = { 206, 66, 52 } },
  -- the overflow culvert (x 49..61, y 20..30): frame, sill, the dark bore
  { 49, 20, -201.4, 61, 30, -200, "grime", tint = { 18, 20, 22 } },
  { 47, 30, -200.8, 63, 32.6, -199.6, "band" }, { 47, 18, -200.8, 49, 30, -199.6, "band" }, { 61, 18, -200.8, 63, 30, -199.6, "band" },
  { 47, 18.6, -200, 63, 20.2, -198.6, "band" },
}
return {
  kind = "room",
  id = "plus:i2_tunnels",
  base = "M1_houseA_1F",
  title = "WATERWORKS TUNNELS",
  -- 1 = down the service stair from the intake (south-west); 2 = back up the stair from the cistern (south-east)
  entries = { { -130, 0, 184, 180 }, { 130, 0, 184, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -160, z0 = -220, x1 = 160, z1 = 200,
    wallH = 64,
    south = { h = 9, gaps = { { -146, -114 }, { 114, 146 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      { -100, -120, 100, 140, 14 },                         -- the MAINS PLINTH (the two great mains lie on it)
      { -100, 140, 100, 200, 30 },                          -- the plinth's south end: the pump-house footings
      { -160, -220, -60, -200, 46 }, { -20, -220, 160, -200, 46 }, -- the north wall, the VALVE CLOSET's niche between
    },
    -- sewer1: the north bore's WALKWAY either side of the overflow trench (x 10..100), the closet niche on it, the stairs
    levels = {
      { -160, -200, 10, -140, 12 }, { -100, -140, 10, -120, 12 },   -- west of the trench
      { 100, -200, 160, -120, 12 },                                 -- east of the trench (to the plinth's line: the trench's east lip)
      { -60, -220, -20, -200, 12 },                                 -- the VALVE CLOSET's niche
    },
    ramps = {
      { -160, -140, -100, -110, 12, 0 },                -- up from the west bore (high end north)
      { 100, -120, 160, -90, 12, 0 },                   -- up from the east bore
      { 10, -200, 26, -120, 12, 0, axis = "x" },        -- the trench's west steps (high end west)
      { 84, -200, 100, -120, 0, 12, axis = "x" },       -- its east steps (high end east)
    },
    clear = { 0.02, 0.022, 0.026 },
    light = { amb = { 0.3, 0.32, 0.36 }, inf = { { 0.3, 0.85, 0.45, 0.5, 0.52, 0.56 } },
      pts = { { -130, 30, 120, 0.7, 0.62, 0.45 }, { 0, 34, -170, 0.45, 0.6, 0.8 }, { 130, 30, 0, 0.7, 0.62, 0.45 }, { -130, 30, -100, 0.55, 0.6, 0.7 } } },
    polish = {
      doorways = { { x = -130, z = 200, f = 180, kind = "door", w = 15, h = 22, depth = 3, s = "trim", s2 = "plate" }, { x = 130, z = 200, f = 180, kind = "door", w = 15, h = 22, depth = 3, s = "trim", s2 = "plate" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = false,
      surfaces = { grime = GRIME, wet = FLOOR },
      patches = {
        { x = -130, z = 40, r = 22, s = "grime", tint = { 110, 100, 90 } }, { x = 130, z = -40, r = 20, s = "grime", tint = { 110, 100, 90 } },
        { x = -120, z = -160, r = 20, s = "wet", tint = { 100, 112, 126 } }, { x = 130, z = 120, r = 18, s = "wet", tint = { 100, 112, 126 } },
      },
      hall = {
        surfaces = { concrete = CONCRETE, grime = GRIME, stone = SANDSTONE },
        pilasters = { every = 64, w = 10, d = 4, s = "concrete", base = { h = 6, d = 2, s = "band" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 40, h = 3, d = 3, s = "band" } },
        cornice = { h = 5, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "concrete" },
        -- the two great MAINS along the plinth (stone-clad cast iron), their flanges; the stair heads' frames
        boxes = { -- (the mains run the plinth's length, north-south; flanges every 52 u; a grimy walk between them)
          { -70, 14, -116, -46, 30, 136, "stone", tint = { 150, 146, 140 } }, { 46, 14, -116, 70, 30, 136, "stone", tint = { 150, 146, 140 } },
          { -73, 14, -96, -43, 32, -90, "band" }, { -73, 14, -40, -43, 32, -34, "band" }, { -73, 14, 16, -43, 32, 22, "band" }, { -73, 14, 72, -43, 32, 78, "band" },
          { 43, 14, -96, 73, 32, -90, "band" }, { 43, 14, -40, 73, 32, -34, "band" }, { 43, 14, 16, 73, 32, 22, "band" }, { 43, 14, 72, 73, 32, 78, "band" },
          { -40, 14, -116, 40, 14.6, 136, "grime", tint = { 96, 92, 86 } },
          unpack(TRENCH), -- sewer1
        },
        floor = {
          grates = { { -150, 90, -110, 104, s = "band", tint = { 140, 140, 146 } }, { 110, -10, 150, 4, s = "band", tint = { 140, 140, 146 } },
            { 46, -168, 64, -152, s = "band", tint = { 130, 130, 136 } } }, -- sewer1: the trench's drain
          ao = { w = 14, a = 0.55 },
        },
        rim = { w = 100, s = "concrete", face = "wall", tint = { 150, 150, 156 } },
        apron = { depth = 140, s = "floor", tint = { 120, 120, 126 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -33, -86, 9, 7, 51, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { 111, -6, 14, 9, 103, kind = "pebbles", c = { 46, 58, 60 }, a = 0.29 },
      { -52, -115, 15, 13, 223, kind = "blot", c = { 46, 58, 60 }, a = 0.35 },
      { 36, 133, 10, 8, 304, kind = "blot", c = { 46, 58, 60 }, a = 0.40 },
      { -106, -10, 12, 11, 176, kind = "blot", c = { 46, 58, 60 }, a = 0.30 },
      { 20, -185, 14, 13, 303, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 81, -76, 10, 8, 236, kind = "pebbles", c = { 46, 58, 60 }, a = 0.33 },
      { 136, -105, 12, 10, 205, kind = "pebbles", c = { 46, 58, 60 }, a = 0.30 },
      { -96, -59, 17, 15, 269, kind = "blot", c = { 46, 58, 60 }, a = 0.31 },
      { -109, 168, 12, 11, 355, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { -7, 166, 14, 14, 202, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { 66, -107, 10, 7, 285, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -30, 35, 8, 7, 209, kind = "pebbles", c = { 46, 58, 60 }, a = 0.37 },
      { -47, 2, 10, 9, 288, kind = "blot", c = { 46, 58, 60 }, a = 0.33 },
      { -56, 83, 8, 6, 129, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { -50, -130, 9, 7, 160, kind = "pebbles", c = { 46, 58, 60 }, a = 0.31 },
      { 15, -162, 12, 8, 20, kind = "pebbles", c = { 46, 58, 60 }, a = 0.30 },
      { 140, 78, 10, 10, 312, kind = "blot", c = { 46, 58, 60 }, a = 0.40 },
      { 62, -148, 12, 10, 35, kind = "blot", c = { 46, 58, 60 }, a = 0.35 },
      { 89, 117, 14, 14, 195, kind = "pebbles", c = { 46, 58, 60 }, a = 0.41 },
      { 65, -4, 16, 12, 141, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { 118, 137, 15, 11, 247, kind = "pebbles", c = { 46, 58, 60 }, a = 0.31 },
      { 36, -54, 10, 9, 0, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { -47, -93, 10, 9, 89, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -64, -163, 11, 8, 85, kind = "blot", c = { 46, 58, 60 }, a = 0.35 },
      { 48, 92, 16, 15, 211, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -7, -70, 14, 11, 189, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { 35, -177, 8, 6, 125, kind = "blot", c = { 46, 58, 60 }, a = 0.30 },
      { 60, 98, 11, 7, 173, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { -106, -21, 12, 11, 268, kind = "pebbles", c = { 46, 58, 60 }, a = 0.34 },
      { 96, -107, 14, 13, 142, kind = "blot", c = { 46, 58, 60 }, a = 0.33 },
      { -20, 146, 12, 8, 95, kind = "pebbles", c = { 46, 58, 60 }, a = 0.32 },
      { -19, -99, 13, 13, 187, kind = "pebbles", c = { 46, 58, 60 }, a = 0.42 },
      { 81, 137, 7, 4, 68, kind = "blot", c = { 46, 58, 60 }, a = 0.42 },
      { 61, -56, 10, 10, 207, kind = "blot", c = { 46, 58, 60 }, a = 0.31 },
      { -59, 39, 9, 8, 326, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { 52, -70, 18, 15, 215, kind = "oil", c = { 24, 22, 22 }, a = 0.27 } },
    pools = { { -110, -214, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 60, -214, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { -158, 4, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 158, 64, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { -40, -215, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 158, -146, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { -130, 120, 34, c = { 0.70, 0.62, 0.45 }, a = 0.22 }, { 0, -170, 34, c = { 0.45, 0.60, 0.80 }, a = 0.22 }, { 130, 0, 34, c = { 0.70, 0.62, 0.45 }, a = 0.22 }, { -130, -100, 34, c = { 0.55, 0.60, 0.70 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -160, z0 = -220, x1 = 160, z1 = 200, h = 26, c = { 0.85, 0.95, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    mist = { { 55, -160, 46, y = 2, c = { 0.6, 0.68, 0.72 }, a = 0.14 }, { -130, 40, 30, y = 2, c = { 0.6, 0.65, 0.7 }, a = 0.1 } },
    glows = { { -40, 30, -214, 10, c = { 0.95, 0.75, 0.3 }, a = 0.4 }, { 150, 26, -100, 8, c = { 0.4, 0.9, 1.0 }, a = 0.35 }, { -150, 26, -160, 8, c = { 0.4, 0.9, 1.0 }, a = 0.35 } },
  },
  obstacles = {
    -- the FLOODED STRETCH of the north bore (the disc's water); drained from a valve at either end
    { id = "flood", kind = "tide", x = 55, y = 0, z = -160, x0 = 10, z0 = -200, x1 = 100, z1 = -120, levels = { 0, 5, 10 }, level = 3,
      wade = { { 10, -200, 100, -120 } } },
    { id = "valve_w", kind = "pump", tide = "flood", x = -152, y = 12, z = -160, f = 90, look = "i2.valve_look" }, -- sewer1: on the walkway
    { id = "valve_e", kind = "pump", tide = "flood", x = 152, y = 12, z = -168, f = 270, look = "i2.valve_look" }, -- sewer1: on the east walkway (was in the bore below)
    -- SQ16 "Pipe Dreams": the fallen crate over the drain (TYPE PUZZLE: FIGHTING; the loan POKeMON otherwise)
    { id = "sq16_crate", kind = "type", thing = "heavy_crate", x = -148, y = 0, z = 40, f = 90, flag = "sq16.crate",
      look = "sq16.crate_look", hint = "sq16.crate_hint", doneLook = "sq16.crate_done" },
    -- SQ12 "Pump Codes": the VALVE CLOSET's door (opens with the three codes)
    { id = "sq12_closet", kind = "gate", x = -40, y = 12, z = -203, w = 40, d = 6, look = "sq12.closet_look", when = { flag = "sq12.open" } },
    { id = "tunnels_sign", kind = "sign", x = -114, y = 0, z = 166, -- sewer1: was in the plinth's footing (the audit's scan)
       f = 0, look = "i2.tunnels_sign", piece = "original3.signpost_old" },
  },
  legendSkins = { { id = "sq16_crate", piece = "outskirt.crate_weathered_a", scale = 0.45, unsolved = true } },
  -- SQ16: the LOTAD in the drain (its disc battle model by reference, scenery) until it is freed
  legendShow = { species = 295, x = -150, y = 0, z = 66, f = 90, h = 5, when = { flag = "sq16.freed", is = false } },
  npcs = {
    { id = "i2_sluice1", char = 30, x = 130, y = 0, z = -50, f = 180, trainer = "i2.sluice1", sight = 70, name = "i2.sluice_name",
      when = { flag = "i2.beat_sluice1", is = false } },
  },
  triggers = {
    { id = "i2_tunnels_in", x = -130, y = 0, z = 140, w = 50, d = 24, script = "i2.tunnels" },
    { id = "sq16_find", x = -126, y = 0, z = 50, w = 30, d = 60, script = "sq16.find", when = { flag = "i2.asked" } },
    { id = "sq16_free", x = -150, y = 0, z = 40, w = 16, d = 30, script = "sq16.free", when = { flag = "sq16.crate" } },
    { id = "sq12_plate2", x = 140, y = 0, z = 120, w = 30, d = 24, script = "sq12.plate2", when = { flag = "sq12.asked" } },
    { id = "sq12_keypad", x = -40, y = 12, z = -184, w = 34, d = 14, script = "sq12.keypad", when = { flag = "sq12.asked" } },
    { id = "sq12_closet_in", x = -40, y = 12, z = -206, w = 18, d = 9, script = "sq12.closet", when = { flag = "sq12.open" } },
  },
  zones = { { id = "i2_tunnels_wild", x = 0, y = 0, z = -160, w = 300, d = 70, h = 30, table = "dex_areas.waterworks_floor", rate = 0.035 } },
  -- sewer1: the overflow culvert pours into the trench while it is flooded (sewer/SewerFx)
  sewer = { falls = { { x = 55, z = -198.6, top = 18.8, w = 10, f = 0, tide = "flood", on = { 2, 3 }, reach = 3, mouth = { sill = 20.2, depth = 1.4 } } } }, -- falls3: pours out of the culvert's mouth (sewer/SewerFx)
  props = {
    -- sewer1: the trench floor (seen when drained): a drowned crate, a silt-caked barrel
    { id = "s1_piperun_n", piece = "crawler.pipe_run", x = -110, y = 12, z = -198, f = 0 },     -- the walkway's overflow main
    { id = "s1_gauges_e", piece = "crawler.gauge_panel", x = 150, y = 12, z = -196, f = 0 },     -- the east walkway's gauges by its valve
    { id = "s1_trench_crate", piece = "outskirt.crate_weathered_a", x = 74, y = 0, z = -186, f = 25, scale = 0.38 },
    { id = "s1_trench_barrel", piece = "pyrite.barrel_lying", x = 36, y = 0, z = -134, f = 100, scale = 0.7, solid = false },
    { id = "l11_1", piece = "cipher_lab.steel_cylinder", x = -103, y = 12, z = -158, f = 94, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.barrel", x = -108, y = 12, z = -164, f = 295, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "pyrite.barrel_group", x = 143, y = 0, z = -14, f = 173, scale = 0.95 }, -- l11gen
    { id = "l11_4", piece = "cipher_lab.steel_cylinder", x = 123, y = 0, z = -18, f = 248, scale = 0.87, solid = false }, -- l11gen
    -- the mains' valves and the stairs' heads
    { id = "main_v1", piece = "cipher_lab.pipe_post_b", x = -30, y = 14, z = -68, f = 0, solid = false },
    { id = "main_v2", piece = "cipher_lab.pipe_post_a", x = 30, y = 14, z = 40, f = 0, solid = false },
    { id = "main_gen", piece = "outskirt.generator_slab", x = 0, y = 14, z = 100, f = 0, solid = false, scale = 0.8 },
    -- polishB: the stair doors are framed doorways (ground.polish.doorways) with the game's own door panels (door `look`)
    -- pipe runs and ducts on the walls (the Under's own, by reference)
    { id = "duct_n", piece = "pyrite.pipe_u", x = 100, y = 34, z = -216, f = 0, solid = false, scale = 2.5 },
    { id = "duct_w", piece = "pyrite.pipe_l", x = -156, y = 40, z = -40, f = 90, solid = false, scale = 2.5 },
    { id = "pipe_e1", piece = "pyrite.pipe_bend", x = 156, y = 30, z = 60, f = 270, solid = false, scale = 2.5 },
    { id = "pipe_e2", piece = "under.pipe_elbow", x = 154, y = 0, z = 160, f = 270, solid = false },
    { id = "pipe_w1", piece = "pyrite.pipe_u", x = -156, y = 30, z = 120, f = 90, solid = false, scale = 2.5 },
    { id = "vent_n", piece = "under.vent_pipe", x = 140, y = 12, z = -190, f = 0, solid = false },
    -- crates, drums and a lying barrel in the bores (clear of the way)
    { id = "crates_w", piece = "pyrite.crates_barrel", x = -146, y = 0, z = -100, f = 90, scale = 0.7 },
    { id = "barrel_e", piece = "pyrite.barrel_lying", x = 150, y = 0, z = 30, f = 0, solid = false },
    { id = "barrels_n", piece = "pyrite.barrel_group", x = -90, y = 12, z = -192, f = 0, solid = false },
    { id = "cyl_e", piece = "cipher_lab.steel_cylinder", x = 150, y = 0, z = 150, f = 0 },
    -- lamps: tubes on the bores' walls, the closet's lamp, the valves' wall lamps
    { id = "tube_n1", piece = "lights.tube_light", x = -110, y = 38, z = -218, f = 0, solid = false },
    { id = "tube_n2", piece = "lights.tube_light", x = 60, y = 38, z = -218, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -158, y = 38, z = 0, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 158, y = 38, z = 60, f = 270, solid = false },
    { id = "lamp_closet", piece = "lights.wall_lamp_round", x = -40, y = 32, z = -219, f = 0, solid = false },
    { id = "red_e", piece = "lights.red_light_bar", x = 158, y = 24, z = -150, f = 270, solid = false },
  },
  doors = {
    { id = "up_intake", x = -130, y = 0, z = 222, r = 10, to = { room = "plus:i2_intake", entry = 2 }, look = { room = "M4_out", set = 2, x = -130, y = 0, z = 198.8, f = 180 }, stepIn = true }, -- polishB: the door opens, Wes walks out (polish/DoorStepB)
    { id = "down_cistern", x = 130, y = 0, z = 222, r = 10, to = { room = "plus:i2_cistern", entry = 1 }, look = { room = "M4_out", set = 2, x = 130, y = 0, z = 198.8, f = 180 }, stepIn = true }, -- polishB: the door opens, Wes walks out (polish/DoorStepB)
  },
}
