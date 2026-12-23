-- COLOSSEUM+ KYOGRE round 10 room "plus:tidewrack_cave": THE DROWNED CAVE under TIDEWRACK ATOLL's north rock (quests/tw). Open
-- only at low water (the atoll's sluices): a weed-hung tunnel climbing north from the mouth, past tide-pool hollows (the sea's
-- own water left behind, glowing), up two shelves to a dry back chamber where the old keeper's SEA CHEST stands - and the
-- salvage crew: SALVAGER GANT in the tunnel, SALVAGER HOLL on the shelf, SALVAGER DREDGE (Shadow KINGDRA) by the chest.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local POOL1 = { { 60, 120 }, { 104, 104 }, { 124, 140 }, { 100, 176 }, { 62, 168 } }
local POOL2 = { { -110, -10 }, { -62, -26 }, { -44, 12 }, { -72, 46 }, { -116, 34 } }
return {
  kind = "room",
  id = "plus:tidewrack_cave",
  base = "M1_houseA_1F",
  title = "THE DROWNED CAVE",
  -- 1 = in from the atoll's ledge (the mouth)
  entries = { { 0, 0, 236, 180 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -220, z0 = -280, x1 = 220, z1 = 290,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = ROCK }, -- polishE3: plate ROCK (the ramp onto the shelf drew Phenac's grey paving in a sea cave)
    clear = { 0.02, 0.03, 0.04 },
    light = { amb = { 0.34, 0.38, 0.44 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.46, 0.5 } },
      pts = { { 0, 40, 220, 0.6, 0.75, 1.0, k = { 1, 0.004, 0.0001 } }, { -20, 50, 40, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } },
        { 0, 60, -200, 1.0, 0.78, 0.48, k = { 1, 0.003, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, simplify = 5, smoothTops = true,
      areas = {
        -- THE MOUTH and the tunnel (0), winding north
        { "poly", h = 0, pts = { { -50, 280 }, { 50, 280 }, { 70, 220 }, { 40, 180 } , { -40, 180 }, { -70, 220 } } },
        { "path", h = 0, w = 60, pts = { { 0, 200 }, { 30, 130 }, { 0, 60 }, { -60, 10 } } },
        { "poly", h = 0, pts = POOL1 }, { "poly", h = 0, pts = POOL2 },
        -- THE FIRST SHELF (8) and THE BACK CHAMBER (16)
        { "poly", h = 8, pts = { { -150, -40 }, { -60, -70 }, { 40, -60 }, { 80, -110 }, { 30, -140 }, { -90, -130 }, { -160, -90 } } },
        { "poly", h = 16, pts = { { -120, -150 }, { -20, -150 }, { 80, -160 }, { 120, -210 }, { 70, -262 }, { -40, -266 }, { -130, -230 } } },
        { "cut", 60, 60, 16 }, { "cut", -100, -60, 14 },
      },
      ramps = {
        { -110, -66, -60, -4, 8, 0, axis = "z" },     -- the tunnel up onto the first shelf
        { -60, -156, -10, -126, 16, 8, axis = "z" },  -- the shelf up into the back chamber
      },
      face = { h = 110, over = 6, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 156, 166, 178 }, drips = 30, topDark = 0.7, seed = 137 }, -- polishE2: over 20 -> 6 (the overhang hid the tunnel's tide pools from the camera)
      ledge = { amp = 5, tex = ROCK, tint = { 166, 174, 186 } },
    },
    -- the tide's leavings: two still pools (draw-only water) in the tunnel's hollows
    lake = { water = {}, sheets = { POOL1, POOL2 }, y = 1.2, minY = 0.4 },
    glows = { { 92, 2, 140, 14, c = { 0.3, 0.75, 0.9 }, pulse = 0.8 }, { -80, 2, 10, 12, c = { 0.4, 0.9, 0.8 }, pulse = 0.6 },
      { 0, 24, -214, 10, c = { 1.0, 0.82, 0.45 } } },
  },
  look = { cam = { dist = 240, pitch = 0.8 }, mist = { { x = 0, z = 220, r = 80, y = 4, c = { 0.6, 0.7, 0.8 }, a = 0.16 } } },
  npcs = {
    { id = "tw_gant", char = 27, x = 30, y = 0, z = 100, f = 0, trainer = "tw.gant", sight = 80, name = "tw.gant_name" },
    { id = "tw_holl", char = 43, x = -40, y = 8, z = -110, f = 345, trainer = "tw.holl", sight = 80, name = "tw.holl_name" },
    { id = "tw_dredge", char = 92, x = 40, y = 16, z = -190, f = 200, talk = "tw.talk_dredge", name = "tw.dredge_name" },
  },
  triggers = {
    { id = "tw_cave_in", x = 0, y = 0, z = 210, w = 90, d = 30, h = 30, script = "tw.cave_in", when = { flag = "tw.seen_cave", is = false } },
    { id = "tw_hoard", x = 0, y = 16, z = -222, w = 30, d = 20, h = 30, script = "tw.hoard", when = { all = { { flag = "tw.beat_dredge" }, { flag = "tw.hoard", is = false } } }, uxHint = "item" },
  },
  zones = { { id = "tw_cave_wild", x = 0, y = 0, z = 100, w = 120, d = 160, h = 30, table = "dex_evo.tidewrack_night", rate = 0.03 } },
  props = {
    { id = "m_weed1", piece = "original.seaweed", x = -40, y = 0, z = 240, f = 0, solid = false },
    { id = "m_weed2", piece = "original.seaweed", x = 50, y = 0, z = 200, f = 60, solid = false },
    { id = "m_barn", piece = "original3.barnacle_rock", x = 60, y = 0, z = 250, f = 0, scale = 0.8 },
    { id = "t_coral", piece = "original.coral_rock", x = -90, y = 0, z = 60, f = 30, scale = 0.8 },
    { id = "t_crates", piece = "pyrite.crate_pair", x = -52, y = 0, z = 236, f = 10 },
    { id = "t_lamp", piece = "lights.barrel_lantern", x = 44, y = 0, z = 230, f = 0, solid = false },
    { id = "s_crates", piece = "outskirt.crate_weathered_b", x = -120, y = 8, z = -90, f = 20 },
    { id = "s_lamp", piece = "lights.barrel_lantern", x = 20, y = 8, z = -80, f = 0, solid = false },
    { id = "k_chest", piece = "under.crate_box", x = 0, y = 16, z = -236, f = 0, scale = 0.9 },
    { id = "k_lamp1", piece = "lights.barrel_lantern", x = -60, y = 16, z = -220, f = 0, solid = false },
    { id = "k_lamp2", piece = "lights.barrel_lantern", x = 70, y = 16, z = -230, f = 0, solid = false },
    { id = "k_tools", piece = "original2.rope_coil", x = -80, y = 16, z = -180, f = 0, solid = false },
    { id = "k_drill", piece = "cipher_lab.metal_crates", x = 90, y = 16, z = -190, f = 30, scale = 0.7 },
  },
  finds = {
    { id = "twc_f1", x = 92, z = 140, item = 109, n = 1, hidden = true },   -- STAR PIECE (in the glowing pool's hollow)
    { id = "twc_f2", x = -130, z = -220, item = 110, n = 1 },               -- NUGGET (the back chamber's corner)
  },
  doors = {
    { id = "to_atoll", x = 0, y = 0, z = 276, r = 14, to = { room = "plus:tidewrack_atoll", entry = 2 } },
  },
}
