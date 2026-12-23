-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_hold": THE SAND-CRAWLER, lower deck - THE CARGO HOLD (chapter E13 "The
-- Collector", COLOSSEUM_PLUS.md 3.5 E13, 31.14). Up the stern ramp from the flats: the crawler's belly, a long hold of riveted
-- plates and cargo racks that shudders with the tracks. The Under's plates, grime and girders by reference (M4_subway_B1),
-- the Cipher lab's metal crates and machines; ORIGINAL (plus/umbral/UmbralLook): the COLLECTOR's caged cargo - glass pods
-- with POKeMON bought and stolen (their disc battle models by reference), freed when the chapter ends.
--   * THE FREIGHT LIFT (puzzle): the forward hatch to the ENGINE DECK is held shut by the lift's counterweight - a CRATE
--     on the lift's PLATE (west bay) brings the cage down and the hatch up for good (e13.hatch). Two STRENGTH crates in the
--     west bay's lane: crate B stands between crate A and the plate - push B east out of the lane first, then A north x4.
--     Never a soft-lock: crates are back on the next room load; the bay is wide enough to walk round both.
--   * DECKHAND ROOK (sight; + Shadow), the diggers' first-aid crate (a rest).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local HATCH = { flag = "e13.hatch" }
local FREE = { flag = "e13.done" }
return {
  kind = "room",
  id = "plus:e13_hold",
  base = "M1_houseA_1F",
  title = "THE SAND-CRAWLER - THE CARGO HOLD",
  -- 1 = up the stern ramp (south); 2 = back down the stair from the ENGINE DECK (north)
  entries = { { 0, 0, 176, 180 }, { 0, 0, -246, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround)
    kind = "hall", x0 = -170, z0 = -280, x1 = 170, z1 = 200,
    wallH = 96,
    south = { h = 9, gaps = { { -22, 22 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      -- the west bay's partition (its mouth at the south, z 20..60) and the east racks' plinth; the stair casing (north)
      { -72, -170, -64, 20, 40 },
      { 120, -200, 170, -120, 30 },
      { -170, -280, -60, -250, 60 }, { 60, -280, 170, -250, 60 },
      -- rayquaza6 (density standard 22): the CARGO piled mid-floor east of the aisle, the rack block by the ramp, the machinery
      -- block in the north-east corner - the walk always a few steps from a structure
      { 40, -20, 104, 70, 14 }, { -170, 116, -110, 200, 10 }, { 80, -250, 170, -196, 36 },   -- rpol1: the cargo pile and the ramp's rack block 30 / 28 -> 14 / 10 u (from the camera they hid Wes at their north foot - the sweep's c SOUTH HIGH; the crates stacked on them still stand tall)
      { 20, -84, 26, -24, 8 }, { 20, 76, 26, 150, 8 }, { 20, -200, 26, -116, 8 },   -- the conveyor rail east of the aisle (gap at ROOK's line)
      { 150, -87, 170, -19, 10 },   -- rpol1: the pods' FEED CABINETS fill the recess behind the pods (between polish/StructC's two east bays: the south bay hid Wes there)
    },
    -- cpol2 (build-right density: the hold's middle read as an empty hall - near 31 u, zoomed walk 0.82): the COLLECTOR's
    -- CARGO stowed in rows either side of the main aisle (transport crates, crate stacks), the hold's STANCHIONS down the
    -- aisle - collision-only blocks under the pieces (props below), low enough that Wes shows over them
    blocks = {
      { -64, -210, -30, -158 }, { -64, -152, -30, -110 }, { -64, -86, -30, -34 }, { -64, -4, -30, 22 }, { -64, 34, -30, 60 },   -- the west row
      { 30, -181, 56, -147 }, { 30, -66, 56, -32 }, { 30, 82, 56, 116 },                                                       -- by the conveyor
      { -64, 96, -30, 122 }, { -67, -250, -41, -216 }, { 30, -147, 56, -113 }, { 36, 124, 62, 158 }, { -64, -110, -30, -86 }, { -64, -32, -30, -6 }, { 8, 111, 16, 119 }, { 8, -209, 16, -201 }, { 27, -28, 40, -4 }, { 27, 38, 40, 62 },                            -- the second fill (the zoomed frame's open floor)
      { -28, -204, -20, -196 }, { -28, -114, -20, -106 }, { -28, -24, -20, -16 }, { -28, 66, -20, 74 },   -- stanchions
      { 8, -159, 16, -151 }, { 8, -69, 16, -61 }, { 8, 21, 16, 29 },
    },
    plates = { { -132, -132, -108, -108, 0.6 } },   -- the freight lift's plate
    clear = { 0.03, 0.025, 0.02 },
    light = { amb = { 0.62, 0.57, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.72, 0.64, 0.54 } },
      pts = { { 0, 60, 120, 1.0, 0.72, 0.45 }, { -120, 50, -60, 1.0, 0.7, 0.42 }, { 120, 50, 40, 0.7, 0.5, 1.0 }, { 0, 60, -200, 1.0, 0.7, 0.42 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 48, w = 10, d = 7, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 58, h = 4, d = 6, s = "band" } },
        cornice = { h = 10, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "plate" },
        floor = {
          grates = { { -40, -230, 40, -210, s = "band", tint = { 96, 88, 80 } }, { -150, 150, 150, 160, s = "band", tint = { 96, 88, 80 } } },
          inlays = { { -136, -136, -104, -104, s = "plate", tint = { 170, 150, 110 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 104, 90 } },
        apron = { depth = 140, s = "floor", tint = { 120, 110, 100 } },
      },
    },
  },
  look = {
    -- rayquaza6: wear on the hold's floor - oil under the machines, scuffs down the aisle, sand blown in at the ramp
    decals = { { 0, 170, 40, 22, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.5 }, { 40, -200, 20, 14, 0, kind = "oil", a = 0.5 },
      { -120, -140, 18, 12, 0, kind = "oil", a = 0.4 }, { 0, 0, 16, 120, 0, kind = "ruts", c = { 40, 34, 30 }, a = 0.3 }, { 70, 40, 30, 50, 0, kind = "pebbles", c = { 150, 130, 100 }, a = 0.35 } },
    cam = { dist = 300, pitch = 0.88 },
    dust = { rate = 8, x0 = -160, z0 = -270, x1 = 160, z1 = 190, h = 60, c = { 0.9, 0.8, 0.66 }, a = 0.3, wind = 1 },
    pools = { { -120, -120, 28, c = { 1.0, 0.75, 0.4 }, a = 0.24 }, { 0, -236, 40, c = { 1.0, 0.85, 0.55 }, a = 0.2, when = HATCH } },
    glows = { { -120, 40, -120, 12, c = { 1.0, 0.6, 0.25 }, a = 0.45, pulse = 2 } },
    grade = { 1.0, 0.9, 0.78, 0.06, vignette = 0.55 },
  },
  -- the COLLECTOR's cargo: three glass pods along the east wall (freed when the chapter ends)
  umbral = {
    pods = {
      { id = "e13_pod1", x = 140, z = -60, f = 270, species = 133, h = 30, free = FREE },   -- EEVEE
      { id = "e13_pod2", x = 140, z = 0, f = 270, species = 175, h = 30, free = FREE },     -- TOGEPI
      { id = "e13_pod3", x = 140, z = 60, f = 270, species = 147, h = 34, free = FREE },    -- DRATINI
    },
    tubes = { { id = "e13_feed", pts = { { 158, 60, -90 }, { 158, 60, 90 } }, r = 2.4 } },
  },
  obstacles = {
    -- THE FREIGHT LIFT: crate A four pushes south of the plate, crate B between them (push it east first)
    { id = "e13_crate_a", kind = "boulder", x = -120, y = 0, z = -24, piece = "cipher_lab.metal_crate", scale = 0.7 },
    { id = "e13_crate_b", kind = "boulder", x = -120, y = 0, z = -72, piece = "cipher_lab.metal_crate", scale = 0.7 },
    { id = "e13_lift_plate", kind = "switch", x = -120, y = 0, z = -120, opens = "e13_hatch", flag = "e13.hatch" },
    { id = "e13_hatch", kind = "gate", x = 0, y = 0, z = -236, w = 80, d = 10, look = "e13.hatch_look", when = HATCH },
    { id = "e13_hold_sign", kind = "sign", x = -40, y = 0, z = 80, f = 0, look = "e13.lift_sign", piece = "original3.signpost_old", color = { 200, 190, 170 } },
  },
  spire = { deck = {
      wear = {
        { 0, 176, 40, 20, kind = "sand" },
        { 0, 60, 10, 100, kind = "worn" },
        { 40, -200, 18, 12, kind = "oil" },
        { -120, -140, 16, 10, kind = "oil" },
        { 90, 80, 30, 40, kind = "rust", rot = 20 },
        { -140, 100, 20, 14, kind = "sand" },
        { 60, -120, 14, 10, kind = "oil" },
      },
  } },   -- rayquaza6: wear on the floor (plus/spire/CrawlerLook.wear)
  npcs = {
    { id = "e13_rook", char = 108, x = 60, y = 0, z = -100, f = 270, trainer = "e13.rook", sight = 70, name = "e13.rook_name" },
  },
  triggers = {
    { id = "e13_hold_in", x = 0, y = 0, z = 150, w = 70, d = 12, script = "e13.hold_in", when = { flag = "e13.hold_scene", is = false } },
    { id = "e13_hold_aid", x = 140, y = 0, z = 140, w = 12, d = 12, script = "e13.first_aid", uxHint = "heal" },
    { id = "e13_hatch_at", x = 0, y = 0, z = -218, w = 70, d = 8, script = "e13.hatch_shut", when = { flag = "e13.hatch", is = false } },
  },
  props = {
    { id = "e13_bay10", piece = "under.crate_stack", x = 72, y = 0, z = 82, f = 0, scale = 0.7 },
    { id = "e13_bay11", piece = "cipher_lab.metal_crates", x = 30, y = 0, z = 20, f = 90, scale = 0.6 },
    { id = "e13_bay12", piece = "pyrite.crate_stack_barrel", x = 72, y = 14, z = 30, f = 0, scale = 0.6, noSeat = true },   -- rpol1: on the lowered pile (was y 30)
    { id = "e13_bay13", piece = "under.crate_stack", x = -140, y = 10, z = 166, f = 90, scale = 0.6, noSeat = true },   -- rpol1: on the lowered rack block (was y 28, z 160)
    -- rayquaza6: the CARGO BAYS mid-floor (east of the aisle): crate stacks in rows with lanes between, drums, a tarp
    -- cpol2: the stowed cargo (collision: ground.blocks) - transport crates with air holes (the Collector's captives' kind),
    -- crate stacks and drums; the hold's stanchions (pipe posts) down the aisle
    { id = "cp2_cargo_w1", piece = "cpol2.cargo_52", x = -47, y = 0, z = -184, f = 0, solid = false, noSeat = true },
    { id = "cp2_cargo_w2", piece = "cpol2.cargo_42", x = -47, y = 0, z = -131, f = 180, solid = false, noSeat = true },
    { id = "cp2_cargo_w3", piece = "cpol2.cargo_52", x = -47, y = 0, z = -60, f = 180, solid = false, noSeat = true },
    { id = "cp2_cargo_w4", piece = "cpol2.cargo_26", x = -47, y = 0, z = 9, f = 0, solid = false, noSeat = true },
    { id = "cp2_cargo_w5", piece = "cpol2.cargo_26", x = -47, y = 0, z = 47, f = 180, solid = false, noSeat = true },
    { id = "cp2_cargo_e1", piece = "cpol2.cargo_26", x = 43, y = 0, z = -164, f = 90, solid = false, noSeat = true },
    { id = "cp2_cargo_e2", piece = "cpol2.cargo_26", x = 43, y = 0, z = -49, f = 270, solid = false, noSeat = true },
    { id = "cp2_cargo_e3", piece = "cpol2.cargo_26", x = 43, y = 0, z = 99, f = 90, solid = false, noSeat = true },
    { id = "cp2_cargo_w6", piece = "cpol2.cargo_26", x = -47, y = 0, z = 109, f = 0, solid = false, noSeat = true },
    { id = "cp2_cargo_n1", piece = "cpol2.cargo_26", x = -54, y = 0, z = -233, f = 90, solid = false, noSeat = true },
    { id = "cp2_cargo_e4", piece = "cpol2.cargo_26", x = 43, y = 0, z = -130, f = 270, solid = false, noSeat = true },
    { id = "cp2_cargo_e5", piece = "cpol2.cargo_26", x = 49, y = 0, z = 141, f = 90, solid = false, noSeat = true },
    { id = "cp2_cargo_w7", piece = "cpol2.cargo_26", x = -47, y = 0, z = -98, f = 180, solid = false, noSeat = true },
    { id = "cp2_cargo_w8", piece = "cpol2.cargo_26", x = -47, y = 0, z = -19, f = 0, solid = false, noSeat = true },
    { id = "cp2_crates_l1", piece = "pyrite.crates_low", x = 33.5, y = 0, z = -16, f = 0, scale = 0.5, solid = false },
    { id = "cp2_crates_l2", piece = "pyrite.crates_low", x = 33.5, y = 0, z = 50, f = 180, scale = 0.5, solid = false },
    { id = "cp2_post8", piece = "cpol2.stanchion", x = 12, y = 0, z = 115, f = 0, solid = false },
    { id = "cp2_post9", piece = "cpol2.stanchion", x = 12, y = 0, z = -205, f = 0, solid = false },
    { id = "cp2_post1", piece = "cpol2.stanchion", x = -24, y = 0, z = -200, f = 0, solid = false },
    { id = "cp2_post2", piece = "cpol2.stanchion", x = -24, y = 0, z = -110, f = 0, solid = false },
    { id = "cp2_post3", piece = "cpol2.stanchion", x = -24, y = 0, z = -20, f = 0, solid = false },
    { id = "cp2_post4", piece = "cpol2.stanchion", x = -24, y = 0, z = 70, f = 0, solid = false },
    { id = "cp2_post5", piece = "cpol2.stanchion", x = 12, y = 0, z = -155, f = 0, solid = false },
    { id = "cp2_post6", piece = "cpol2.stanchion", x = 12, y = 0, z = -65, f = 0, solid = false },
    { id = "cp2_post7", piece = "cpol2.stanchion", x = 12, y = 0, z = 25, f = 0, solid = false },
    { id = "e13_bay6", piece = "under.barrels_pair", x = 70, y = 0, z = 120, f = 0, scale = 0.7, solid = false },
    { id = "e13_bay7", piece = "original2.rope_coil", x = 30, y = 0, z = 72, f = 0, scale = 1.0, solid = false },
    { id = "e13_bay8", piece = "cipher_lab.steel_cylinders", x = -30, y = 0, z = -150, f = 0, scale = 0.7 },
    { id = "e13_bay9", piece = "crawler.gauge_panel", x = 30, y = 0, z = -160, f = 90 },
    -- rayquaza6: the hold's machinery - pipe runs on the walls, gauge panels, a cable reel, vents, a crated trophy case (crawler kit)
    { id = "e13_pipes_w1", piece = "crawler.pipe_run", x = -166, y = 0, z = -120, f = 90 },
    { id = "e13_pipes_e1", piece = "crawler.pipe_run", x = 166, y = 0, z = 130, f = 270 },
    { id = "e13_pipes_e2", piece = "crawler.pipe_run", x = 166, y = 0, z = -220, f = 270 },
    { id = "e13_pipes_n", piece = "crawler.pipe_run", x = -110, y = 0, z = -276, f = 0 },
    { id = "e13_gauges1", piece = "crawler.gauge_panel", x = 60, y = 0, z = -196, f = 0 },
    { id = "e13_gauges2", piece = "crawler.gauge_panel", x = -40, y = 0, z = -244, f = 0 },
    { id = "e13_hold_cable", piece = "crawler.cable", x = 104, y = 0, z = 96, f = 90 },
    { id = "e13_hold_vent", piece = "crawler.vent", x = 60, y = 0, z = 186, f = 0 },
    { id = "e13_hold_case", piece = "crawler.case", x = 100, y = 0, z = -150, f = 0, scale = 0.9 },
    { id = "e13_hold_aidbox", piece = "interiors.crate_stack_small", x = 150, y = 0, z = 150, f = 0, scale = 0.7, solid = false },
    { id = "e13_rack_w2", piece = "pyrite.crate_stack_barrel", x = -150, y = 0, z = 70, f = 0, scale = 0.6 },
    { id = "e13_rack_e1", piece = "under.crate_stack", x = 150, y = 0, z = -170, f = 270, scale = 0.6 },
    { id = "e13_drums", piece = "under.barrels_pair", x = 76, y = 0, z = 152, f = 0, scale = 0.6, solid = false }, -- cpol2: beside the stowed cargo (was 60, 140)
    { id = "e13_lift_cage", piece = "under.girder_tower", x = -120, y = 0, z = -150, f = 0, scale = 0.5, solid = false },
    { id = "e13_lift_rope", piece = "original2.rope_coil", x = -96, y = 0, z = -150, f = 0, solid = false },
    { id = "e13_machine", piece = "cipher_lab.machine_pipes", x = 40, y = 0, z = -200, f = 180, scale = 0.6 },
    { id = "e13_hold_lamp1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 140, f = 0, solid = false },
    { id = "e13_hold_lamp2", piece = "lights.barrel_lantern", x = 66, y = 0, z = -122, f = 0, solid = false }, -- cpol2: beside the stowed crates (was 40, -150)
    { id = "e13_hold_lamp3", piece = "lights.barrel_lantern", x = -150, y = 0, z = -60, f = 0, solid = false },
  },
  finds = {
    { id = "e13_hold_f1", x = -150, z = 110, item = 51, n = 2, hidden = true }, -- polishC: at the racks' foot (was 6 u inside the rack block)   -- ULTRA BALL x2 in the racks
  },
  doors = {
    -- down the ramp: to the post the crawler parked at (one shows at a time)
    { id = "to_flats_w", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_flats", entry = 2 }, when = { all = { { flag = "e13.park_w" }, { flag = "crawl16.at_r10", is = false }, { flag = "crawl16.at_r14", is = false } } } }, -- postgame16: only while the crawler is on the flats (quests/crawl16.lua)
    { id = "to_flats_n", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_flats", entry = 3 }, when = { all = { { flag = "e13.park_n" }, { flag = "crawl16.at_r10", is = false }, { flag = "crawl16.at_r14", is = false } } } }, -- postgame16: only while the crawler is on the flats (quests/crawl16.lua)
    { id = "to_flats_e", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_flats", entry = 4 }, when = { all = { { flag = "e13.park_e" }, { flag = "crawl16.at_r10", is = false }, { flag = "crawl16.at_r14", is = false } } } }, -- postgame16: only while the crawler is on the flats (quests/crawl16.lua)
    { id = "to_engine", x = 0, y = 0, z = -268, r = 12, to = { room = "plus:e13_engine", entry = 1 }, when = HATCH },
  },
}
