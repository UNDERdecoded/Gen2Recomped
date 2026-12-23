-- COLOSSEUM+ KYOGRE round 9 room "plus:whirl_cave": THE AIR CAVE under MORROW's ship (LQ08 "Silver in the Storm"). Wes
-- surfaces from the grotto's shaft in a tide pool inside the reef; rock shelves step up round it to a ledge where a rope
-- ladder runs up through a BREACH IN THE KEEL into the ship's hold (plus:morrow_hold). The crew's back door: DECKHAND VANE
-- keeps it, crates and a lantern line on the shelves. DIVE in the pool's dark middle back down to the grotto.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local POOL = { { -130, 60 }, { -70, 30 }, { -10, 46 }, { 30, 96 }, { 20, 160 }, { -40, 196 }, { -110, 186 }, { -160, 134 }, { -158, 90 } }
local DEEP = { { -96, 104 }, { -64, 92 }, { -40, 112 }, { -44, 146 }, { -76, 158 }, { -104, 140 } }
return {
  kind = "room",
  id = "plus:whirl_cave",
  base = "M1_houseA_1F",
  title = "THE AIR CAVE",
  -- 1 = surfaced from the grotto (the pool, riding); 2 = down the ladder from the hold
  entries = { { -70, 0, 120, 0 }, { 60, 20, -168, 180 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -220, z0 = -240, x1 = 200, z1 = 260,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.02, 0.03, 0.04 },
    light = { amb = { 0.34, 0.38, 0.44 }, inf = { { 0.2, 0.9, 0.3, 0.4, 0.44, 0.5 } },
      pts = { { 40, 40, 20, 1.0, 0.72, 0.42, k = { 1, 0.004, 0.0001 } }, { 60, 50, -170, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } }, { -70, 30, 120, 0.4, 0.7, 1.0, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, simplify = 5, smoothTops = true,
      areas = {
        { "poly", h = 4, pts = { { -200, 30 }, { -120, -10 }, { 0, -6 }, { 70, 40 }, { 90, 150 }, { 40, 230 }, { -80, 240 }, { -190, 200 }, { -210, 110 } } }, -- the low shelf round the pool
        { "poly", h = 0, pts = POOL },
        { "poly", h = 12, pts = { { -10, -20 }, { 80, -50 }, { 150, -40 }, { 170, 20 }, { 120, 70 }, { 60, 30 } } },            -- the middle shelf
        { "poly", h = 20, pts = { { 10, -120 }, { 90, -130 }, { 130, -200 }, { 100, -226 }, { 20, -220 }, { -10, -170 } } },      -- the ladder ledge
      },
      ramps = {
        { 40, 20, 72, 52, 12, 4, axis = "z" },          -- the low shelf up to the middle
        { 54, -116, 90, -50, 20, 12, axis = "z" },      -- the middle up to the ladder ledge
      },
      face = { h = 110, over = 20, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 150, 160, 172 }, drips = 26, topDark = 0.7, seed = 101 },
      ledge = { amp = 5, tex = ROCK, tint = { 160, 168, 180 } },
    },
    lake = { water = { "cave_pool" }, y = 5, minY = 0.4 }, -- polishE: was 1.4 - the low shelf's drawn top (4) covered the whole pool: no water was drawn
    glows = { { -70, 2, 125, 14, c = { 0.25, 0.55, 0.85 }, pulse = 0.7 }, { 60, 44, -200, 8, c = { 1.0, 0.78, 0.45 } } },
  },
  look = { cam = { dist = 240, pitch = 0.8 }, mist = { { x = -70, z = 120, r = 90, y = 4, c = { 0.6, 0.7, 0.8 }, a = 0.18 } } },
  obstacles = {
    { id = "cave_pool", kind = "water", x = -70, y = 0, z = 120, r = 110, poly = POOL },
    { id = "cave_deep", kind = "deep", x = -70, y = 0, z = 125, r = 30, poly = DEEP, to = { room = "plus:whirl_grotto", entry = 2 } },
  },
  npcs = {
    { id = "lq08_vane", char = 27, x = 90, y = 12, z = -10, f = 200, trainer = "lq08.vane", sight = 80, name = "lq08.vane_name", when = { flag = "lq08.asked" } },
  },
  triggers = {
    { id = "lq08_cave_in", x = -10, y = 4, z = 40, w = 60, d = 30, h = 30, script = "lq08.cave", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { flag = "lq08.seen_cave", is = false } },
  },
  props = {
    { id = "c_crates1", piece = "pyrite.crate_pair", x = -150, y = 4, z = 30, f = 20 },
    { id = "c_crates2", piece = "cipher_lab.metal_crates", x = 130, y = 12, z = 0, f = 0, scale = 0.8 },
    { id = "c_rope", piece = "original2.rope_coil", x = 30, y = 4, z = 20, f = 0, solid = false },
    { id = "c_lamp1", piece = "lights.barrel_lantern", x = 0, y = 4, z = 10, f = 0, solid = false },
    { id = "c_lamp2", piece = "lights.barrel_lantern", x = 40, y = 20, z = -200, f = 0, solid = false },
    { id = "c_boat", seat = false, piece = "original2.rowboat", x = -20, y = 1, z = 150, f = 120, solid = false },
    { id = "c_ladder", piece = "ship_k11.rope_ladder", x = 60, y = 20, z = -212, f = 0, solid = false }, -- kyogre11: the rope ladder up through the breach in MORROW's keel (an original model; was Phenac's stone stairs at half size)
    { id = "c_net", piece = "original2.net_rack", x = 110, y = 20, z = -180, f = 270, solid = false },
  },
  doors = {
    { id = "to_hold", x = 60, y = 20, z = -200, r = 12, to = { room = "plus:morrow_hold", entry = 1 } },
  },
}
