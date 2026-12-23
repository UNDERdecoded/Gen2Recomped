-- COLOSSEUM+ GROUDON round 1 room "plus:lq04_sluices": THE DEEP LAVA CAVERN, zone 2 - THE SLUICE GALLERY (LQ04 "The Dry
-- Season", COLOSSEUM_PLUS.md 22). An old smelters' gallery the crew put back to work. Mt. Battle's magma-cavern sheet by
-- reference; the Under's pipes / girders and the Cipher lab's metal pieces by reference; lava / falls / glow TownFx's; the
-- gates, wheels and the crust over a channel the flow has left are plus/lava's (original geometry).
-- PUZZLE 2 - THE SLUICES: a magma fall pours into the HEAD CHANNEL along the east wall; three SLUICE GATES let it out west
-- into the NORTH, MIDDLE and SOUTH channels across the floor (lava.net: gate var 0 = OPEN = the flow turns into that
-- channel; 1 = SHUT = it runs on down the head; the last gate shut = the DRAIN). The flow always ends somewhere, so exactly
-- ONE channel is hot: send it AHEAD of you, then PAST you. Each wheel stands on the bank NORTH of its own channel (the
-- north bank, island 1, island 2), so the gate behind Wes is out of reach and every island keeps a cool side (never a
-- soft-lock). A channel the flow has left needs 3 s before its crust holds. SLUICE HAND MERA (sight) on island 2.
-- The progress runs TOWARD THE CAMERA (entered from the rift by the north arch; the way on is the south porch).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local STEEL = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
local NET = { start = "g1", gates = {
  g1 = { var = "lq04.g1", [0] = "n", [1] = "g2" },
  g2 = { var = "lq04.g2", [0] = "m", [1] = "g3" },
  g3 = { var = "lq04.g3", [0] = "s", [1] = "drain" },
} }
return {
  kind = "room",
  id = "plus:lq04_sluices",
  base = "M1_houseA_1F",
  title = "SLUICE GALLERY",
  -- 1 = in from the rift (the north arch, facing the camera); 2 = back from the obsidian hall (the south bank)
  entries = { { -40, 0, -226, 0 }, { 0, 0, 212, 180 } },
  ground = {
    kind = "cave", x0 = -200, z0 = -260, x1 = 200, z1 = 240,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = WALL, trim = WALL, plate = PLATE },
    blocks = {
      -- the HEAD CHANNEL along the east wall (always a wall: its magma comes and goes, nobody walks it) and the DRAIN
      { 160, -260, 200, 90 },
      -- the north bank's back corners (the arch is in the middle)
    },
    clear = { 0.1, 0.03, 0.02 },
    light = { amb = { 0.4, 0.29, 0.26 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.36, 0.28 } },
      pts = { { 180, 40, -230, 1.0, 0.45, 0.15, k = { 1, 0.003, 0.00006 } }, { 0, 16, -150, 0.9, 0.4, 0.14, k = { 1, 0.003, 0.00006 } },
        { 0, 16, -60, 0.9, 0.4, 0.14, k = { 1, 0.003, 0.00006 } }, { 0, 16, 30, 0.9, 0.4, 0.14, k = { 1, 0.003, 0.00006 } },
        { 180, 20, 70, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { -120, 50, 160, 0.6, 0.42, 0.3, k = { 1, 0.004, 0.0001 } },
        { -40, 50, -220, 0.6, 0.42, 0.3, k = { 1, 0.004, 0.0001 } } },
      fog = { 260, 1000, 0.16, 0.05, 0.025 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, steel = STEEL, rail = STEEL, ash = ROCK },
      sink = 9,
      lumps = {
        { x = -186, z = -230, r = 14, h = 12 }, { x = -186, z = 200, r = 14, h = 12 }, { x = 120, z = 220, r = 12, h = 10 },
        { x = -186, z = -100, r = 9, h = 7 }, { x = -186, z = -18, r = 9, h = 7 },
        { x = 186, y = -9, z = 120, r = 12, h = 26 }, { x = 176, y = -9, z = -40, r = 8, h = 20 },
        -- polishE2 (shape standard 23: the gallery read as a box): rock buttresses breaking the straight west / north walls,
        -- off every walk, channel and island
        { x = -190, y = -9, z = 112, r = 18, h = 34 }, { x = -186, y = -9, z = 212, r = 16, h = 28 }, { x = -184, y = -9, z = -236, r = 18, h = 36 },
        { x = -186, y = -9, z = -200, r = 12, h = 22 }, { x = 150, y = -9, z = 228, r = 14, h = 26 }, { x = 120, y = -9, z = -248, r = 14, h = 26 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = -60, z = 160, r = 60, s = "ash", tint = { 120, 104, 98 } }, { x = 0, z = -220, r = 50, s = "ash", tint = { 124, 104, 96 } },
        { x = -40, z = -105, r = 40, s = "ash", tint = { 116, 100, 96 } }, { x = 40, z = -15, r = 40, s = "ash", tint = { 116, 100, 96 } } },
    },
  },
  -- the user's rule (2026-12-18, "rooms like the Pyrite caves"): the banks and the two islands are IRREGULAR rock
  -- shelves in a magma lake (plus/lava/LavaShape); the three channels cross the whole gallery
  shape = {
    cell = 6, fill = "lava", region = { -200, -260, 160, 240 }, crags = 0.11, -- polishE2: more crags out of the magma (was 0.05)
    open = { { -200, -176, 160, -124 }, { -200, -86, 160, -34 }, { -200, 4, 160, 56 } },   -- the channels (their own moving blocks)
    paths = {
      { pts = { { -40, -252 }, { -70, -218 }, { -10, -194 }, { 80, -202 }, { 146, -190 } }, w = { 56, 62, 54, 60, 50 } },   -- the north bank
      { pts = { { -176, -104 }, { -90, -112 }, { 10, -98 }, { 90, -108 }, { 146, -98 } }, w = { 40, 46, 50, 42, 48 } },     -- island 1
      { pts = { { -168, -12 }, { -100, -20 }, { -10, -6 }, { 70, -16 }, { 146, -8 } }, w = { 42, 50, 44, 50, 46 } },        -- island 2
      { pts = { { -80, 62 }, { 0, 92 }, { -50, 140 }, { 20, 190 }, { 0, 248 } }, w = { 80, 70, 62, 66, 52 } },              -- the south bank
      { pts = { { 20, 190 }, { 70, 186 }, { 110, 176 } }, w = { 40, 34, 40 } },                                          -- a side shelf (the hidden find)
      { pts = { { -50, 140 }, { -100, 160 }, { -130, 168 } }, w = { 40, 36, 40 } },                                       -- the west nook
    },
    discs = { { -130, 168, 38 }, { 110, 176, 34 }, { 100, -196, 30 } },
  },
  look = {
    cam = { dist = 240, pitch = 0.78 },
    cave = {
      pts = { { -200, 250 }, { -200, 80 }, { -200, -100 }, { -196, -220 }, { -170, -258 }, { -40, -262 }, { 60, -262 }, { 170, -258 },
        { 198, -220 }, { 200, -100 }, { 200, 80 }, { 200, 250 } },
      h = 200, over = 12, amp = 14, scale = 30, foot = 4, tile = 60, seed = 43, drips = 22,
      tex = WALL, crownTex = WALL, crown = 220, tint = { 200, 150, 130 }, topDark = 0.9,
      lip = { pts = { { -210, -26 }, { 26, 210 } }, z = 244, h = 6, r = 8 },
      apron = { z = 242, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    alcoveTex = WALL,
    alcoves = { { x = -40, z = -260, f = 0, w = 22, h = 34, sill = 0, open = true } },
    rubbleTex = ROCK,
    rubble = { { -170, 220, 14, 9, s = 4 }, { 120, 226, 12, 8, s = 3.4 }, { -180, -200, 10, 7, s = 3 }, { -180, -96, 8, 6, s = 2.6 },
      { -180, -10, 8, 6, s = 2.6 }, { -100, 140, 8, 6, s = 2.4 }, { 80, -236, 10, 7, s = 3 } },
    mist = { { 180, -200, 40, y = 10, c = { 0.55, 0.32, 0.22 }, a = 0.18, rise = 7, top = 140 }, { 180, 70, 40, y = 0, c = { 0.5, 0.3, 0.2 }, a = 0.16, rise = 6, top = 120 } },
    grade = { 0.32, 0.12, 0.04, 0.06, vignette = 0.5, vr = 0.05, vg = 0.01, vb = 0.0 },
  },
  lava = {
    net = NET,
    channels = {
      { id = "n", x0 = -200, z0 = -170, x1 = 160, z1 = -130, cool = 3 },
      { id = "m", x0 = -200, z0 = -80, x1 = 160, z1 = -40, cool = 3 },
      { id = "s", x0 = -200, z0 = 10, x1 = 160, z1 = 50, cool = 3 },
      -- the head channel below each gate (drawn only: the room's blocks keep it a wall) and the drain
      { id = "head2", x0 = 160, z0 = -130, x1 = 200, z1 = -80, upstream = "g2", solid = true, cool = 3 },
      { id = "head3", x0 = 160, z0 = -40, x1 = 200, z1 = 10, upstream = "g3", solid = true, cool = 3 },
      { id = "head2b", x0 = 160, z0 = -80, x1 = 200, z1 = -40, upstream = "g2", solid = true, cool = 3 },
      { id = "head3b", x0 = 160, z0 = 10, x1 = 200, z1 = 50, upstream = "g3", solid = true, cool = 3 },
      { id = "drain", x0 = 160, z0 = 50, x1 = 200, z1 = 90, solid = true, cool = 3 },
    },
    -- the gates at the channels' mouths (turned along the head: f = 90); each wheel on the bank north of its channel
    gates = {
      { id = "g1", x = 160, z = -150, f = 90, w = 40, h = 26, var = "lq04.g1", invert = true, wx = 140, wz = -188 },
      { id = "g2", x = 160, z = -60, f = 90, w = 40, h = 26, var = "lq04.g2", invert = true, wx = 140, wz = -98 },
      { id = "g3", x = 160, z = 30, f = 90, w = 40, h = 26, var = "lq04.g3", invert = true, wx = 140, wz = -8 },
    },
    cracks = {
      { pts = { { -170, -210 }, { -120, -196 }, { -80, -214 } }, w = 2.0 },
      { pts = { { -150, -110 }, { -90, -96 }, { -40, -110 } }, w = 1.8, ph = 1.2 },
      { pts = { { -140, -20 }, { -60, -10 }, { 0, -22 } }, w = 1.8, ph = 2.4 },
      { pts = { { -150, 110 }, { -80, 96 }, { -20, 120 }, { 40, 104 } }, w = 2.2, ph = 0.4 },
    },
    glows = { { -40, 30, -252, 20, c = { 1, 0.5, 0.2 }, a = 0.22 } },
  },
  fx = {
    lava = {
      { 160, -260, 200, -130, 0, flow = { 0, 1, 0.8 } },                                      -- the head channel under the fall
      { 160, -130, 200, 90, 0, flow = { 0, 1, 0.8 } },                                        -- the head channel on (the crust covers it when dry)
      { -200, -170, 160, -130, 0, flow = { -1, 0, 0.5 } }, { -200, -80, 160, -40, 0, flow = { -1, 0, 0.5 } }, { -200, 10, 160, 50, 0, flow = { -1, 0, 0.5 } },
    },
    falls = { { 164, 196, -258, 150, 0, face = 1, reach = 22 } },
    vents = { { -150, 0, -200 }, { 60, 0, -105, dark = true }, { -100, 0, -15 }, { 80, 0, 160, dark = true }, { 180, 0, 80 } },
    embers = 46,
    haze = { 1, 0.36, 0.12, 0.08 },
  },
  obstacles = {
    { id = "lq04_sluice_board", kind = "sign", x = 100, y = 0, z = -196, f = 0, look = "lq04.sluice_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq04_mera", char = 43, x = -100, y = 0, z = -14, f = 180, trainer = "lq04.mera", sight = 56, name = "lq04.mera_name" },
  },
  triggers = {
    { id = "sq51_spot2", x = -120, y = 0, z = 164, w = 16, d = 12, script = "sq51.spot2" }, -- groudon2: SQ51
    { id = "lq04_gallery", x = -40, y = 0, z = -214, w = 60, d = 14, script = "lq04.gallery", when = { flag = "lq04.seen_gallery", is = false } },
    -- the three wheels (walk up to the wheel post: YES / NO)
    { id = "lq04_gate1", x = 140, y = 0, z = -184, w = 14, d = 10, script = "lq04.gate1" },
    { id = "lq04_gate2", x = 140, y = 0, z = -94, w = 14, d = 10, script = "lq04.gate2" },
    { id = "lq04_gate3", x = 140, y = 0, z = -4, w = 14, d = 10, script = "lq04.gate3" },
    { id = "lq04_sluiced", x = 0, y = 0, z = 90, w = 300, d = 12, script = "lq04.sluiced", when = { flag = "lq04.sluiced", is = false } },
  },
  props = {
    -- the north bank: the arch from the rift, the crew's slag carts, the head's pipework
    { id = "n_lantern_w", piece = "lights.barrel_lantern", x = -76, y = 0, z = -236, f = 0, solid = false },
    { id = "n_lantern_e", piece = "lights.barrel_lantern", x = -4, y = 0, z = -236, f = 0, solid = false },
    { id = "n_crates", piece = "under.crate_stack", x = -170, y = 0, z = -236, f = 0 },
    { id = "n_pipe", piece = "under.pipe_bent", x = 150, y = 0, z = -236, f = 0, solid = false },
    { id = "n_spire", piece = "mt_battle.magma_spire", x = -180, y = 0, z = -190, f = 30, scale = 0.45, solid = false },
    -- island 1 / island 2: old smelter pieces
    { id = "i1_drums", piece = "under.barrels_shadow", x = -170, y = 0, z = -112, f = 0, solid = false },
    { id = "i1_lantern", piece = "lights.barrel_lantern", x = 100, y = 0, z = -100, f = 0, solid = false },
    { id = "i2_cyls", piece = "cipher_lab.steel_cylinders", x = -176, y = 0, z = -20, f = 90, scale = 0.7 },
    { id = "i2_lantern", piece = "lights.barrel_lantern", x = 100, y = 0, z = -12, f = 0, solid = false },
    -- the south bank: the way on, spires and the drain's pipe
    { id = "s_spire_w", piece = "mt_battle.magma_spire", x = -176, y = 0, z = 120, f = 70, scale = 0.5, solid = false },
    { id = "s_rock_e", piece = "mt_battle.magma_rock", x = 130, y = 0, z = 150, f = 220, scale = 0.42, solid = false },
    { id = "s_basalt", piece = "original3.basalt_rock", x = -140, y = 0, z = 210, f = 0 },
    { id = "s_vent", piece = "original3.lava_vent", x = 80, y = 0, z = 200, f = 0 },
    { id = "s_lantern_w", piece = "lights.barrel_lantern", x = -36, y = 0, z = 220, f = 0, solid = false },
    { id = "s_lantern_e", piece = "lights.barrel_lantern", x = 36, y = 0, z = 220, f = 0, solid = false },
    { id = "sl_box1", model = "t_box_00", x = -180, y = 0, z = -104, f = 90, solid = true },
  },
  finds = {
    { id = "sl_f1", x = -180, z = -104, item = 2, n = 3 },                -- ULTRA BALL x3 (island 1's west end)
    { id = "sl_f2", x = 110, z = 176, item = 23, n = 1, hidden = true },  -- FULL HEAL (the south bank)
  },
  doors = {
    { id = "to_rift", x = -40, y = 0, z = -252, r = 10, to = { room = "plus:lq04_rift", entry = 2 } },
    { id = "to_glass", x = 0, y = 0, z = 262, r = 10, to = { room = "plus:lq04_glass", entry = 1 } },
  },
}
