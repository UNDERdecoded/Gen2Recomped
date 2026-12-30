-- COLOSSEUM+ round 9 room "plus:gym4_pumps": GYM 4 of the ORRE GYM CIRCUIT, the PHENAC PUMP HALL (ELECTRIC; leader
-- ILKA; COLOSSEUM_PLUS.md 16.2), the Waterworks' upper pump hall. A NEW room (hm/HmGround), ASSEMBLED in the ORRE LOOK
-- from Phenac's own sandstone and glyph walls BY REFERENCE (hm/HmDress); original: the layout.
-- Round 14 (16.19; user: "the same mechanic of a SWITCH ... square rooms"): the junction-box levers are gone - the
-- hall is now a RESERVOIR whose core is the CHANGING WATER LEVEL, FLOATING CRATES and a CURRENT (puzzle/GymMech14):
--   1) the reservoir starts DRAINED: walk its floor to the old GENERATOR - an ELECTRIC-type POKeMON charges it and the
--      pumps wake (the TYPE PUZZLE kit; a loan PIKACHU otherwise); the first technician waits down there;
--   2) up the west stair, the gantry's PUMP sets the water LOW / MIDDLE / HIGH; at HIGH the floating crates line up
--      with the gantry and the island tower - walk across them;
--   3) on the island, the second technician and a second pump: MIDDLE brings the water down to the island's landing,
--      where a RAFT waits - at MIDDLE the CURRENT carries it to the east landing (a third pump there for the way back);
--   4) up to the north gantry: the third technician, the barrier, ILKA's stage under the circuit's emblem.
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local POWER = { flag = "gym4.power" }
local BEAT3 = { all = { { flag = "gym4.beat_hand1" }, { flag = "gym4.beat_hand2" }, { flag = "gym4.beat_hand3" } } }
return {
  kind = "room",
  id = "plus:gym4_pumps",
  base = "M1_houseA_1F",
  title = "PHENAC PUMP HALL",
  entries = { { 0, 0, 226, 180 } },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "hall", x0 = -150, z0 = -240, x1 = 150, z1 = 240,
    wallH = 110, -- plus14
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    walls = {
      -- the pump house's machinery block along the east side, the lobby's planter corners
      { 110, -100, 150, 140, 40 }, { -150, 204, -120, 240, 30 }, { 124, 200, 150, 240, 30 },
      -- the fence between the west gantry and the north gantry (the way on is over the water)
      { -150, -146, -110, -140, 34 },
    },
    levels = {
      { -150, -140, -110, 124, 24 },   -- the WEST GANTRY
      { -26, -60, 24, 0, 24 },         -- the ISLAND tower
      { 52, -60, 70, 0, 12 },          -- the island's raft landing
      { 110, -140, 150, -100, 12 },    -- the EAST landing (the current's end)
      { -150, -240, 150, -170, 24 },   -- the NORTH GANTRY
      { -150, -170, 110, -140, 24 },   -- (its south strip; the east landing's stair comes up beside it)
      { -50, -240, 50, -190, 36 },     -- ILKA's stage
    },
    ramps = {
      { -150, 124, -110, 164, 24, 0 },               -- lobby -> west gantry (high end north)
      { 24, -60, 52, 0, 24, 12, axis = "x" },        -- island -> its landing (high end west)
      { 110, -170, 150, -140, 24, 12 },              -- east landing -> north gantry (high end north)
      { -16, -190, 16, -166, 36, 24 },               -- north gantry -> the stage (high end north)
    },
    plates = { { -40, -238, 40, -200, 36.6 } },
    clear = { 0.05, 0.06, 0.07 },
    light = { amb = { 0.48, 0.5, 0.55 }, inf = { { 0.3, 0.85, 0.45, 0.76, 0.72, 0.64 } }, -- polish4: stronger contrast (cooler shade, brighter key)
      pts = { { 0, 30, 60, 0.5, 0.7, 0.9 }, { 0, 60, -215, 0.9, 0.8, 0.5 } } },
    terrain = {
      surfaces = { steel = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 20 }, rail = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 30 } },
      railings = { { -110, -140, -110, 124, 24 }, { -150, -140, -110, -140, 24 }, { -50, -190, -16, -190, 36 }, { 16, -190, 50, -190, 36 } },
    },
    -- polish3: the waterworks to Phenac's look (polish/PolishHall; collision unchanged): sandstone piers with blue-tile
    -- caps along the walls, a tiled string course and cornice, the stage's framed blue backdrop, the roof terrace past
    -- the wall tops and the paving running on past the doorway
    polish = {
      faces = false,
      -- polish4: PUDDLES - wet, darker flagstones by the drains and the gantry stair (polish/PolishTerrain soft patches)
      surfaces = { wet = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 } },
      patches = {
        { x = -92, z = 214, r = 20, s = "wet", tint = { 120, 134, 150 } }, { x = 92, z = 220, r = 18, s = "wet", tint = { 120, 134, 150 } },
        { x = -126, z = 140, r = 16, s = "wet", tint = { 130, 142, 156 } }, { x = 40, z = 170, r = 14, s = "wet", tint = { 130, 142, 156 } },
      },
      hall = {
        pilasters = { every = 60, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 64, h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        backdrop = { x = 0, z = -240, y = 36, w = 84, h = 48, s = "plate", frame = "trim", tint = { 226, 226, 230 } },
        -- polish4: FLOOR VARIETY AND RELIEF (polish/PolishHall `floor`, visual only - collision and puzzles unchanged)
        -- a blue-tile carpet and a round mosaic in the lobby, drain grates, blue-tile copings along every gantry / landing
        -- edge over the reservoir, the stage's tiled deck, contact shade
        floor = {
          inlays = { { -26, 150, 26, 234, s = "band", tint = { 214, 224, 236 }, tile = 26, frame = { w = 2.5, h = 0.8, s = "trim" } }, { -34, -232, 34, -206, y = 36.6, s = "band", tint = { 214, 224, 236 }, tile = 26 } },
          medallions = { { -70, 186, 14, s = "plate", ring = { w = 2.5, h = 0.8, s = "band" } }, { 70, 186, 14, s = "plate", ring = { w = 2.5, h = 0.8, s = "band" } } },
          grates = { { -104, 214, -80, 228, s = "trim", tint = { 170, 170, 176 } }, { 80, 214, 104, 228, s = "trim", tint = { 170, 170, 176 } } },
          nosing = { s = "band", h = 2.4, d = 2.5 },
          ao = { w = 16, a = 0.45 },
        },
        rim = { w = 110, s = "trim", face = "wall", tint = { 214, 204, 184 } },
        apron = { depth = 160, s = "floor", tint = { 210, 200, 184 } },
      },
    },
  },
  -- polish3: spray over the reservoir and the pump outlets, cool lamps on the gantries
  look = {
    mist = { { -40, 60, 46, y = 4 }, { 60, -80, 40, y = 4 }, { -70, -100, 36, y = 4 } },
    glows = { { -40, 70, -232, 14, c = { 0.6, 0.85, 1.0 }, a = 0.4 }, { 40, 70, -232, 14, c = { 0.6, 0.85, 1.0 }, a = 0.4 } },
  },
  obstacles = {
    -- the RESERVOIR (starts drained); a wade box keeps anyone off its floor while there is water; the landing floods at HIGH
    { id = "res", kind = "tide", x = 0, y = 0, z = -8, x0 = -110, z0 = -140, x1 = 110, z1 = 124, levels = { 0, 11, 22 }, level = 1,
      wade = { { -110, 118, 110, 130 }, { 24, -60, 70, 0, above = 13 } } },
    -- 1) the GENERATOR at the reservoir's bottom (TYPE PUZZLE: ELECTRIC) powers the pumps
    { id = "generator", kind = "type", thing = "generator", x = 0, y = 0, z = 78, f = 0, flag = "gym4.power" },
    -- 2) the pumps (A: LOW / MIDDLE / HIGH) and the floating crates
    { id = "pump_w", kind = "pump", tide = "res", x = -130, y = 24, z = -40, f = 90, power = POWER, look = "gym4.pump_look", dead = "gym4.pump_dead" },
    { id = "pump_i", kind = "pump", tide = "res", x = -8, y = 24, z = -50, f = 0, power = POWER, look = "gym4.pump_look", dead = "gym4.pump_dead" },
    { id = "pump_e", kind = "pump", tide = "res", x = 140, y = 12, z = -108, f = 270, power = POWER, look = "gym4.pump_look", dead = "gym4.pump_dead" },
    { id = "float1", kind = "float", tide = "res", x = -96, y = 0, z = -30, w = 28, d = 28 },
    { id = "float2", kind = "float", tide = "res", x = -68, y = 0, z = -30, w = 28, d = 28 },
    { id = "float3", kind = "float", tide = "res", x = -40, y = 0, z = -30, w = 28, d = 28 },
    -- 3) the RAFT on the current (only at MIDDLE): the island's landing -> the east landing
    { id = "raft", kind = "rider", ride = "raft", x = 84, y = 12, z = -30, path = { { 84, 12, -30 }, { 84, 12, -96 }, { 96, 12, -120 } },
      tide = { id = "res", level = 2 }, exits = { { 62, -30, 12 }, { 118, -120, 12 } }, look = "gym4.raft_look", speed = 40 },
    -- 4) the stage's barrier
    { id = "gate_leader", kind = "gate", x = 0, y = 24, z = -164, w = 36, d = 8, look = "gym4.leader_gate", when = BEAT3 },
    { id = "hall_sign", kind = "sign", x = -40, y = 0, z = 214, f = 0, look = "gym4.hall_sign", color = { 230, 196, 60 }, piece = "original3.village_sign" }, -- polish3: the village sign board, square to the camera (was the plain box board, f 180)
  },
  npcs = {
    { id = "hand1", char = 29, x = -70, y = 0, z = 50, f = 90, trainer = "gym4.hand1", sight = 60, name = "gym4.hand1_name" },
    { id = "hand2", char = 5, x = 12, y = 24, z = -8, f = 270, trainer = "gym4.hand2", sight = 40, name = "gym4.hand2_name" },
    { id = "hand3", char = 7, x = 80, y = 24, z = -160, f = 90, trainer = "gym4.hand3", sight = 60, name = "gym4.hand3_name" },
    { id = "ilka", char = 118, x = 0, y = 36, z = -215, f = 0, talk = "gym4.talk_ilka", name = "gym4.ilka_name" },
  },
  props = {
    { id = "emblem", piece = "original2.gym_emblem", x = 0, y = 36, z = -237, f = 0, solid = false },
    { id = "lamp_stage_w", piece = "lights.glass_lamp", x = -40, y = 36, z = -228, f = 0, solid = false },
    { id = "lamp_stage_e", piece = "lights.glass_lamp", x = 40, y = 36, z = -228, f = 0, solid = false },
    -- Phenac's own planters and palms, from the asset library (COLOSSEUM_PLUS.md 17)
    { id = "palm_lobby_w", piece = "phenac.palm_planter", x = -60, y = 0, z = 214, f = 0 },
    { id = "palm_lobby_e", piece = "phenac.palm_planter", x = 100, y = 0, z = 196, f = 0, scale = 0.9 },
    { id = "planter_n", piece = "phenac.planter_round", x = -120, y = 24, z = -210, f = 0 },
    { id = "planter_n2", piece = "phenac.planter_round", x = 120, y = 24, z = -210, f = 0 },
    { id = "pipes_e", piece = "cipher_lab.machine_pipes", x = 130, y = 40, z = 20, f = 270, solid = false },
    { id = "gen_e", piece = "cipher_lab.generator", x = 130, y = 40, z = 90, f = 270, solid = false },
    { id = "pipe_w", piece = "cipher_lab.pipe_post_a", x = -146, y = 24, z = 40, f = 90, solid = false },
  },
  doors = {
    { id = "hall_out", x = 0, y = 0, z = 262, r = 10, to = { room = "M1_out", entry = 1, building = "gym4", at = { -89.6, -135.5, 15 } } }, -- townfit4: turned with the hall -- out of the pump house (assets r2) -- polish7: the hall moved off the ring walk (overlays/M1_out_assets2.lua; was -66, 307)
  },
}
