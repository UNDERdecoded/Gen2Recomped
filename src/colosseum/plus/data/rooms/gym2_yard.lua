-- COLOSSEUM+ round 9 room "plus:gym2_yard": GYM 2 of the ORRE GYM CIRCUIT, the STAND RAIL YARD (STEEL; leader HOLLIS
-- VARGA, retired engine driver; COLOSSEUM_PLUS.md 16.2). A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK from
-- Outskirt Stand's own textures BY REFERENCE (hm/HmDress), disc characters / pieces by reference; original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the yard's old turntables and levers are
-- gone - it is now the STAND's FREIGHT DEPOT, built around CONVEYOR BELTS and a MAGNET CRANE (puzzle/GymMech14):
--   1) the LOADING BELT (west lane) is the only way north - the wide RETURN BELT in the middle carries anyone back south
--      (the quick way out from anywhere in the depot);
--   2) the depot's three bays are split by INSPECTION PITS; the MAGNET CRANE on the roof rail carries ONE steel girder -
--      a CONTROL DESK in each bay sets it down in a pit (WEST PIT / DOCK / EAST PIT), so the girder must leapfrog: into
--      the west pit to reach the dock, then (from the dock's desk) into the east pit;
--   3) the last pit, in front of the stage stair, takes a STEEL-type POKeMON: it pulls the loose deck plate across
--      magnetically (the TYPE PUZZLE kit; the ORRE RANGERS lend a MAGNEMITE);
--   4) the stage (30) behind the barrier that drops when the three yard workers are beaten.
-- After the badge: a STRENGTH boulder closes the west bay's tool corner (the METAL COAT chest).
local DECK = { room = "S1_shop_1F", mat = 1, px = { 564, 623, 91, 135 }, tile = 26 } -- cpfloor2: one clean riveted plate of the shop's own wall (was two plates, { 2, 210, 188, 126 }: their rust streak and brown patches came back in every tile)
local SIDING = { room = "S1_out", mat = 3, px = { 120, 858, 128, 137 }, tile = 34 }
local STRIP = { room = "S1_shop_1F", mat = 1, px = { 0, 563, 150, 50 }, tile = 48 }
local TURNPIT = { room = "S1_out", mat = 3, px = { 667, 627, 181, 175 }, tile = 72 }
local RIVET = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 30 }
local HAZARD3 = { room = "D2_valley_1", mat = 1, px = { 240, 962, 300, 58 }, tile = 30 } -- polish3: hazard stripes (the skirting)
local IRON3 = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 12 }      -- polish3: riveted iron (columns, girders)
local STAIN3 = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }      -- polish3: worn concrete (oil stains)
return {
  kind = "room",
  id = "plus:gym2_yard",
  base = "M1_houseA_1F",
  title = "STAND RAIL YARD",
  entries = { { 0, 0, 226, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -240, x1 = 150, z1 = 240,
    wallH = 110, -- plus14: the depot's walls past anything the camera sees
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = DECK, wall = SIDING, band = { room = "S1_shop_1F", mat = 1, px = { 0, 563, 150, 50 }, tile = 48, h = 8 }, trim = STRIP, plate = TURNPIT },
    walls = {
      -- the lobby's corners: the freight office (west) and the parts store (east) - the depot is no box
      { -150, 200, -110, 240, 50 }, { 112, 196, 150, 240, 44 },
      -- the belt lanes: the divider rail between the loading belt and the return belt; the motor housing east
      { -116, -16, -110, 146, 14 }, { 110, -16, 150, 150, 40 },
      -- the bay walls with their pit openings (z -120..-80)
      { -64, -240, -60, -120, 60 }, { -64, -80, -60, -20, 60 }, { 60, -240, 64, -120, 60 }, { 60, -80, 64, -20, 60 },
      -- the west bay's tool corner (the STRENGTH boulder closes its mouth)
      { -150, -192, -138, -186, 30 }, { -114, -192, -100, -186, 30 }, { -104, -240, -100, -192, 30 },
    },
    -- the crate stacks beside the last pit (collision only; the crates are props): the pit is the only way to the stair
    blocks = { { 64, -164, 96, -126 }, { 124, -164, 150, -126 } },
    levels = {
      { 64, -240, 150, -190, 30 },     -- the STAGE (the old turntable deck)
    },
    ramps = {
      { 96, -190, 124, -164, 30, 0 },   -- the stage stair (high end north)
    },
    plates = {
      { -30, -118, 30, -82, 0.8 },     -- the crane's DOCK cradle
      { 76, -238, 148, -196, 30.6 },   -- the stage's turntable plate
    },
    clear = { 0.06, 0.05, 0.05 },
    light = { amb = { 0.52, 0.5, 0.48 }, inf = { { 0.3, 0.85, 0.4, 0.66, 0.64, 0.6 } },
      pts = { { 0, 60, -100, 0.8, 0.7, 0.5 }, { 110, 60, -215, 0.9, 0.7, 0.45 }, { -130, 30, 60, 0.6, 0.6, 0.55 } } },
    terrain = {
      surfaces = { steel = RIVET, rail = STRIP },
      railings = { { 64, -190, 96, -190, 30 }, { 124, -190, 150, -190, 30 } },
    },
    -- polish3: the freight depot to the disc's look (polish/PolishHall + polish/PolishTerrain; collision unchanged): riveted
    -- steel columns with caps along the sheds' walls, a crane girder and a hazard-striped skirting, a corrugated roof past
    -- the wall tops, oil-stained floor patches, the stage's riveted backdrop, the yard floor running on past the doorway
    polish = {
      faces = false,
      surfaces = { stain = STAIN3 },
      patches = {
        { x = -60, z = 180, r = 26, s = "stain", tint = { 120, 112, 104 } }, { x = 60, z = 120, r = 22, s = "stain", tint = { 110, 104, 98 } },
        { x = -30, z = 40, r = 20, s = "stain", tint = { 120, 112, 104 } }, { x = 110, z = -10, r = 18, s = "stain", tint = { 110, 104, 98 } },
        { x = -110, z = -150, r = 22, s = "stain", tint = { 120, 112, 104 } }, { x = 20, z = -200, r = 24, s = "stain", tint = { 110, 104, 98 } },
      },
      hall = {
        surfaces = { iron = IRON3, hazard = HAZARD3 },
        pilasters = { every = 60, w = 10, d = 6, s = "iron", to = 104, base = { h = 8, d = 2, s = "trim" }, cap = { h = 6, d = 3, s = "trim" } },
        ledges = { { y = 86, h = 6, d = 9, s = "iron" }, { y = 46, h = 3, d = 3, s = "trim" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 4, d = 1.5, s = "hazard" },
        backdrop = { x = 110, z = -240, y = 30, w = 62, h = 40, s = "plate", frame = "iron", tint = { 220, 214, 206 } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- riveted plates with hazard frames under the three crane consoles, drain grates in the lobby, a hazard nosing on
        -- the stage's edges, contact shade at the wall feet
        floor = {
          inlays = { { -114, -152, -78, -116, s = "iron", tint = { 196, 192, 186 }, tile = 18, frame = { w = 2.5, h = 0.6, s = "hazard" } }, { -4, -186, 32, -150, s = "iron", tint = { 196, 192, 186 }, tile = 18, frame = { w = 2.5, h = 0.6, s = "hazard" } },
            { 118, -108, 147, -72, s = "iron", tint = { 196, 192, 186 }, tile = 18, frame = { w = 2.5, h = 0.6, s = "hazard" } } },
          grates = { { -100, 156, -64, 172, s = "iron", tint = { 150, 146, 140 } }, { 64, 156, 100, 172, s = "iron", tint = { 150, 146, 140 } }, { -40, 214, 40, 226, s = "iron", axis = "x", tint = { 150, 146, 140 } } },
          nosing = { s = "hazard", h = 2, d = 2.5 },
          ao = { w = 18, a = 0.5 },
        },
        rim = { w = 110, s = "wall", face = "wall", tint = { 170, 166, 160 } },
        apron = { depth = 160, s = "floor", tint = { 170, 166, 160 } },
      },
    },
  },
  -- polish3: the lamps glow, steam leaks from the motor housing and the stage generator
  look = {
    glows = {
      { 76, 70, -232, 14, c = { 1.0, 0.85, 0.55 }, a = 0.45 }, { 144, 70, -232, 14, c = { 1.0, 0.85, 0.55 }, a = 0.45 },
      { -146, 50, -100, 12, c = { 0.85, 0.95, 1.0 }, a = 0.35 }, { 146, 50, -60, 12, c = { 0.85, 0.95, 1.0 }, a = 0.35 },
    },
  },
  fx = { vents = { { 128, 40, 60 }, { 40, 8, -226 } } },
  obstacles = {
    -- 1) the belts (always running; a strip carries anyone on it faster than he walks)
    { id = "belt_load", kind = "belt", x = -130, y = 0, z = 150, f = 180, len = 170, w = 28, speed = 74 },
    { id = "belt_return", kind = "belt", x = 0, y = 0, z = -20, f = 0, len = 170, w = 218, speed = 80 },
    -- 2) the MAGNET CRANE and its girder (starts on the dock's cradle), a control desk per bay
    { id = "crane", kind = "crane", x = 0, y = 0, z = -100, at = 2, girder = { 36, 40 }, rail = { -150, -103, 150, -97, 74 },
      stops = {
        { x = -46, z = -100, name = "gym2.stop_west", gap = { -64, -120, -28, -80 } },
        { x = 0, z = -100, name = "gym2.stop_dock" },
        { x = 46, z = -100, name = "gym2.stop_east", gap = { 28, -120, 64, -80 } },
      } },
    { id = "desk_w", kind = "console", crane = "crane", x = -96, y = 0, z = -134, f = 0, look = "gym2.desk_look" },
    { id = "desk_c", kind = "console", crane = "crane", x = 14, y = 0, z = -168, f = 0, look = "gym2.desk_look" },
    { id = "desk_e", kind = "console", crane = "crane", x = 136, y = 0, z = -90, f = 270, look = "gym2.desk_look" },
    -- 3) the last pit before the stage stair: a STEEL type pulls the deck plate over it
    { id = "plate_pit", kind = "type", thing = "metal_plate", x = 110, y = 0, z = -145, f = 0, w = 28, d = 38, flag = "gym2.plate" },
    -- 4) the stage's barrier
    { id = "gate4", kind = "gate", x = 110, y = 30, z = -194, w = 30, d = 8, look = "gym2.leader_gate",
      when = { all = { { flag = "gym2.beat_hand1" }, { flag = "gym2.beat_hand2" }, { flag = "gym2.beat_hand3" } } } },
    -- after the badge: STRENGTH shifts the boulder out of the tool corner (a chest)
    { id = "spur_boulder", kind = "boulder", x = -126, y = 0, z = -189 },
    { id = "yard_sign", kind = "sign", x = 44, y = 0, z = 218, f = 0, look = "gym2.yard_sign", color = { 120, 132, 150 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 89, x = -110, y = 0, z = -56, f = 90, trainer = "gym2.hand1", sight = 50, name = "gym2.hand1_name" },
    { id = "hand2", char = 101, x = -20, y = 0, z = -206, f = 0, trainer = "gym2.hand2", sight = 60, name = "gym2.hand2_name" },
    { id = "hand3", char = 102, x = 90, y = 0, z = -60, f = 270, trainer = "gym2.hand3", sight = 50, name = "gym2.hand3_name" },
    { id = "hollis", char = 114, x = 110, y = 30, z = -220, f = 0, talk = "gym2.talk_hollis", name = "gym2.hollis_name" },
  },
  props = {
    { id = "chest", model = "t_box_00", x = -126, y = 0, z = -226, f = 5, solid = true },
    -- the leader's backdrop: the circuit emblem on the deck's back wall, lamps
    { id = "emblem", piece = "original2.gym_emblem", x = 110, y = 30, z = -237, f = 0, solid = false },
    { id = "lamp_stage_w", piece = "lights.street_lamp", x = 76, y = 30, z = -232, f = 0, solid = false },
    { id = "lamp_stage_e", piece = "lights.street_lamp", x = 144, y = 30, z = -232, f = 0, solid = false },
    -- the Stand's own yard clutter, from the asset library (disc pieces cut at run time, COLOSSEUM_PLUS.md 17)
    { id = "drums_lobby", piece = "outskirt.drums_green_trio", x = 128, y = 44, z = 214, f = 15, solid = false },
    { id = "wheel_crate", piece = "outskirt.crate_wheel", x = -128, y = 50, z = 216, f = 70, solid = false },
    { id = "crate_w", piece = "outskirt.crate_weathered_a", x = -134, y = 0, z = -220, f = 5 },
    { id = "rust_c", piece = "outskirt.rust_block", x = -44, y = 0, z = -226, f = 0 },
    { id = "gen_c", piece = "outskirt.generator_slab", x = 40, y = 0, z = -226, f = 0, solid = false },
    { id = "cyl_e", piece = "cipher_lab.steel_cylinders", x = 136, y = 0, z = -40, f = 270, solid = false },
    { id = "crates_e", piece = "cipher_lab.metal_crates", x = 80, y = 0, z = -146, f = 0, solid = false },
    { id = "drums_e", piece = "outskirt.drums_green_pair", x = 144, y = 0, z = -132, f = 0, solid = false },
    { id = "wheel_lobby", piece = "outskirt.wagon_wheel", x = -60, y = 0, z = 228, f = 0 },
    { id = "lamp_bay_w", piece = "lights.tube_light", x = -149, y = 50, z = -100, f = 90, solid = false },
    { id = "lamp_bay_e", piece = "lights.tube_light", x = 149, y = 50, z = -60, f = 270, solid = false },
  },
  triggers = {
    { id = "chest_open", x = -126, y = 0, z = -210, w = 14, d = 14, script = "gym2.cache" },
  },
  doors = {
    -- the way out: the open doorway in the low south wall, into the dark porch (the game's interiors), back out of the
    -- engine shed's door to Outskirt Stand
    { id = "yard_out", x = 0, y = 0, z = 262, r = 10, to = { room = "S1_out", entry = 1, building = "gym2", at = { -72, 57.9, 15 } } }, -- (in front of the engine shed, facing the plaza; assets r2 spot)
  },
}
