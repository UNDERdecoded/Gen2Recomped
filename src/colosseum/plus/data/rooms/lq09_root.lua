-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_root": HIGHMESA SPIRE, floor 1 - THE ROOT HALL (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The Spire is hollow at its foot: a cave of red rock (Pyrite's rock and dirt by reference, sculpted -
-- plus/lava/LavaShape -> polish/PolishShape cave, plus/lava/LavaRock) round a great stone CORE, and the SKY CREW has bolted
-- its machines into it (the Cipher lab's generator / pipes, the Under's girders, crates and lamps - by reference). ORIGINAL
-- (plus/lava/LavaLook conduits): the TETHER LINES - cables wound round the core and up into the dark, violet with RAYQUAZA's
-- drained strength, gold once the relay is taken.
-- The plan is no box: the south bay under the hatch, a ring hall round the core, the crew's BUNKS (west chamber), the TETHER
-- RELAY's chamber (east), the north passage to the SPIRAL GATE and the stair up.
--   * CREWWOMAN BRISA (bunks) and CREWMAN OSKO (relay) - sight;
--   * the TETHER RELAY: the TAKEOVER's first step (a LIGHT POKeMON; the SPIRAL GATE answers to it - plus/deeplab shutter);
--   * the crew's supply crate (a rest); the duty board.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local RELAY = { flag = "lq09.relay" }
local COLD = { flag = "lq09.relay", is = false }
return {
  kind = "room",
  id = "plus:lq09_root",
  base = "M2_houseA_1F",
  title = "HIGHMESA SPIRE - ROOT HALL",
  -- 1 = in from HIGHMESA (the hatch, south); 2 = back down from the UPDRAFT WELL (the north passage)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -236, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -210, z0 = -270, x1 = 210, z1 = 230,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = PLATE },
    plates = { { 100, -90, 196, 10, 0.6 }, { -196, -10, -96, 70, 0.6 }, { -30, -214, 30, -190, 0.6 } },
    levels = {
      { -196, 50, -120, 96, 10 },        -- the bunks' raised sleeping shelf
    },
    ramps = { { -120, 50, -96, 96, 10, 0, axis = "x" } },
    clear = { 0.04, 0.03, 0.035 },
    light = { amb = { 0.48, 0.4, 0.4 }, inf = { { 0.25, 0.85, 0.45, 0.62, 0.55, 0.52 } },
      pts = { { 0, 50, 196, 1.0, 0.85, 0.6, k = { 1, 0.003, 0.00006 } }, { -150, 36, 40, 0.95, 0.7, 0.45, k = { 1, 0.004, 0.0001 } },
        { 150, 40, -40, 0.7, 0.4, 1.0, k = { 1, 0.004, 0.0001 } }, { 0, 80, -20, 0.7, 0.35, 1.0, k = { 1, 0.003, 0.00005 } },
        { 0, 46, -200, 0.95, 0.7, 0.48, k = { 1, 0.004, 0.0001 } }, { 0, 40, 100, 0.9, 0.75, 0.55, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.06, 0.045, 0.05 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 6,
      lumps = { { x = -190, z = 150, r = 12, h = 14 }, { x = 190, z = 140, r = 12, h = 14 }, { x = -60, z = -150, r = 9, h = 10 }, { x = 60, z = -150, r = 9, h = 10 } },
    },
    polish = { doorways = { { x = 0, z = -270, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 18 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 5, peaks = 22, tint = { 200, 150, 124 } }, scree = { n = 1.6, r = 6, h = 5 },
      patches = { { x = -150, z = 30, r = 40, s = "ash", tint = { 150, 118, 96 } }, { x = 0, z = 140, r = 50, s = "ash", tint = { 158, 124, 100 } } },
    },
  },
  -- the room shape standard (23): the walkable plan; the rock round it (and the CORE in the middle) is sculpted rock
  shape = {
    cell = 8, fill = "rock", tall = 80, low = 14, seed = 191, run = 30,
    open = {
      { -196, 50, -96, 96 },             -- the bunks' shelf (built)
      { -40, -220, 40, -196 },           -- the spiral gate's throat (exact)
    },
    paths = {
      { pts = { { 0, 236 }, { -8, 190 }, { 6, 140 }, { 0, 100 } }, w = { 90, 140, 120, 90 } },                                   -- the south bay under the hatch
      { pts = { { 0, 100 }, { -86, 80 }, { -106, 0 }, { -84, -96 }, { 0, -126 }, { 86, -96 }, { 108, -4 }, { 86, 84 }, { 0, 100 } }, w = 62 }, -- the ring hall round the core
      { pts = { { -100, 30 }, { -150, 36 }, { -196, 50 } }, w = { 60, 80, 60 } },                                                 -- the bunks
      { pts = { { 100, -40 }, { 150, -44 }, { 196, -40 } }, w = { 60, 84, 64 } },                                                 -- the relay's chamber
      { pts = { { 0, -126 }, { -6, -180 }, { 0, -268 } }, w = { 80, 72, 66 } },                                                   -- the north passage
    },
    discs = { { -150, 40, 58 }, { 152, -44, 60 }, { -60, 190, 34 }, { 70, 186, 32 }, { 0, -246, 40 } },
    pillars = { { -150, -100, 12 }, { 160, 80, 11 } },
  },
  look = {
    cam = { dist = 260, pitch = 0.8 },
    cave = {
      pts = { { -210, 226 }, { -210, 60 }, { -210, -120 }, { -200, -230 }, { -160, -268 }, { -50, -270 }, { 50, -270 }, { 160, -268 },
        { 200, -230 }, { 210, -120 }, { 210, 60 }, { 210, 226 } },
      h = 220, over = 12, amp = 16, scale = 30, foot = 4, tile = 46, seed = 193, drips = 8,
      tex = ROCK, crownTex = ROCK, crown = 230, tint = { 196, 140, 118 }, topDark = 0.85,
      lip = { pts = { { -220, -26 }, { 26, 220 } }, z = 220, h = 6, r = 8 },
      apron = { z = 218, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -196, 160, 12, 8, s = 3.2 }, { 196, 150, 12, 8, s = 3.2 }, { -196, -120, 10, 7, s = 3 }, { 196, -140, 10, 7, s = 3 } },
    pools = { { 0, 190, 50, c = { 1.0, 0.85, 0.6 }, a = 0.25 }, { -150, 40, 40, c = { 1.0, 0.75, 0.45 }, a = 0.22 }, { 150, -40, 44, c = { 0.7, 0.4, 1.0 }, a = 0.24, when = COLD },
      { 150, -40, 44, c = { 1.0, 0.82, 0.4 }, a = 0.26, when = RELAY }, { 0, -210, 40, c = { 1.0, 0.7, 0.45 }, a = 0.22 } },
    dust = { rate = 8, x0 = -190, z0 = -250, x1 = 190, z1 = 220, h = 40, c = { 0.95, 0.85, 0.75 }, a = 0.3, wind = 2 },
    mist = { { 0, -20, 90, y = 2, c = { 0.5, 0.36, 0.6 }, a = 0.12, rise = 4, top = 80, when = COLD } },
    grade = { 0.16, 0.08, 0.08, 0.05, vignette = 0.42, vr = 0.03, vg = 0.015, vb = 0.02 },
  },
  -- the tether lines (plus/lava/LavaLook): wound round the core and up into the dark; the relay's feed; ns = this quest's vars
  lava = {
    ns = "lq09",
    conduits = {
      { pts = { { 186, 30, -50 }, { 120, 50, -40 }, { 50, 60, -30 } }, r = 3.4, lit = RELAY },                    -- the relay's feed to the core
      { pts = { { 40, 60, -30 }, { 0, 90, 26 }, { -40, 120, -30 }, { 0, 150, -80 }, { 40, 180, -30 }, { 0, 230, 0 } }, r = 3, lit = RELAY },  -- round the core and up
      { pts = { { -30, 40, -60 }, { -40, 80, -160 }, { 0, 140, -262 } }, r = 2.8, lit = RELAY },                    -- up the north passage to the stair
    },
    glows = {
      { 160, 24, -50, 26, c = { 0.62, 0.22, 0.95 }, a = 0.45, pulse = 2.4, when = COLD },
      { 160, 24, -50, 30, c = { 1.0, 0.8, 0.38 }, a = 0.5, pulse = 1.6, when = RELAY },
      { 0, 120, -20, 50, c = { 0.62, 0.22, 0.95 }, a = 0.22, pulse = 1.4, when = COLD },
      { 0, 120, -20, 50, c = { 1.0, 0.82, 0.4 }, a = 0.24, pulse = 1.0, when = RELAY },
    },
  },
  -- the SPIRAL GATE (plus/deeplab shutter: a steel slab that rolls up into the rock when the relay is taken)
  deep = {
    shutters = { { id = "q9_gate", x0 = -40, z0 = -216, x1 = 40, z1 = -202, open = RELAY, h = 46 } },
  },
  obstacles = {
    { id = "lq09_root_board", kind = "sign", x = 70, y = 0, z = 150, f = 0, look = "lq09.root_board", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_brisa", char = 49, x = -130, y = 0, z = 10, f = 90, trainer = "lq09.brisa", sight = 60, name = "lq09.brisa_name" },
    { id = "lq09_osko", char = 41, x = 110, y = 0, z = -96, f = 270, trainer = "lq09.osko", sight = 60, name = "lq09.osko_name" },
  },
  triggers = {
    { id = "lq09_root_in", x = 0, y = 0, z = 180, w = 80, d = 12, script = "lq09.root_in", when = { flag = "lq09.seen_root", is = false } },
    { id = "lq09_relay_at", x = 150, y = 0, z = -44, w = 14, d = 12, script = "lq09.relay" },
    { id = "lq09_gate", x = 0, y = 0, z = -194, w = 30, d = 6, script = "lq09.gate_shut", when = COLD },
    { id = "lq09_root_aid", x = -176, y = 10, z = 80, w = 10, d = 10, script = "lq09.first_aid" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = -66, y = 0, z = 184, f = 180, scale = 0.49, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -72, y = 0, z = 161, f = 0, scale = 0.81, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = -43, y = 0, z = 130, f = 45, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = 90, y = 0, z = 167, f = 165, scale = 0.90, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 55, y = 0, z = 121, f = 60, scale = 1.15, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = 82, y = 0, z = 107, f = 135, scale = 0.64, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    -- the CORE's crown of crew gear and the relay
    { id = "root_core", piece = "desert.stone_peak_c", x = 0, y = 0, z = -20, f = 0, scale = 1.6, solid = false },
    { id = "relay_gen", piece = "cipher_lab.generator", x = 178, y = 0, z = -54, f = 270, scale = 0.9 },
    { id = "relay_pipes", piece = "cipher_lab.machine_pipes", x = 176, y = 0, z = -6, f = 270, scale = 0.7 },
    { id = "relay_frame", piece = "under.girder_tower", x = 186, y = 0, z = -96, f = 270, scale = 0.45, solid = false },
    { id = "relay_lamp", noSeat = true, piece = "lights.red_light_bar", x = 190, y = 40, z = -44, f = 270, solid = false },
    -- the bunks
    { id = "bunk_crates", piece = "under.crate_stack", x = -186, y = 10, z = 90, f = 90, scale = 0.6 },
    { id = "bunk_drum", piece = "under.barrel", x = -130, y = 0, z = -20, f = 0, scale = 0.8, solid = false },
    { id = "bunk_box", piece = "cipher_lab.metal_crate", x = -180, y = 0, z = -10, f = 30, scale = 0.7 },
    { id = "bunk_lamp", piece = "lights.barrel_lantern", x = -110, y = 0, z = 60, f = 0, solid = false },
    { id = "aid_crate", piece = "interiors.crate_stack_small", x = -190, y = 10, z = 70, f = 0, scale = 0.7, solid = false },
    -- the south bay, the passage
    { id = "bay_lamp_w", piece = "lights.barrel_lantern", x = -50, y = 0, z = 210, f = 0, solid = false },
    { id = "bay_lamp_e", piece = "lights.barrel_lantern", x = 50, y = 0, z = 210, f = 0, solid = false },
    { id = "bay_drums", piece = "under.barrels_pair", x = 80, y = 0, z = 190, f = 270, scale = 0.7, solid = false },
    { id = "bay_crates", piece = "under.crate_stack", x = -84, y = 0, z = 180, f = 90, scale = 0.6 },
    { id = "bay_rope", piece = "original2.rope_coil", x = -40, y = 0, z = 150, f = 0, solid = false },
    { id = "ring_box1", piece = "cipher_lab.steel_cylinder", x = 96, y = 0, z = 60, f = 0, scale = 0.8, solid = false },
    { id = "ring_box2", piece = "under.metal_box", x = -96, y = 0, z = -80, f = 0, scale = 0.7, solid = false },
    { id = "pass_lamp", noSeat = true, piece = "lights.red_light_bar", x = 0, y = 52, z = -222, f = 0, solid = false },
    { id = "pass_post_w", piece = "cipher_lab.pipe_post_b", x = -44, y = 0, z = -210, f = 0 },
    { id = "pass_post_e", piece = "cipher_lab.pipe_post_b", x = 44, y = 0, z = -210, f = 0 },
  },
  finds = {
    { id = "root_f1", x = -186, z = -30, item = 25, n = 1 },                 -- MAX REVIVE in the bunks
    { id = "root_f2", x = 180, z = 40, item = 21, n = 2, hidden = true },    -- HYPER POTION x2 by the relay (hidden)
  },
  doors = {
    { id = "to_mesa", x = 0, y = 0, z = 232, r = 10, to = { room = "plus:lq09_mesa", entry = 2 } },
    { id = "to_well", x = 0, y = 0, z = -252, r = 10, to = { room = "plus:lq09_well", entry = 1 }, when = RELAY },
  },
}
