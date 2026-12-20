-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_deck": THE SAND-CRAWLER, the TOP DECK (chapter E13 "The Collector",
-- COLOSSEUM_PLUS.md 3.5 E13, 31.14). Out of the engine stair into the open air on the crawler's roof while it drives: the
-- desert goes by far below the rails (ORIGINAL, plus/spire/CrawlerLook: dune ground drifting aft), the hot wind tears
-- across. The Under's plates for the deck, the Cipher lab's ducts and posts for the bridge house, by reference.
--   * P4 THE CARGO WELL: amidships the deck is open over the hold's cargo well; one CATWALK crosses it. The crawler's
--     wind gusts across it on a beat (plus/spire SpireField `gale` - the elders' gale bridges' rule): stand in a CARGO
--     NET's lee or cross in the calm. A gust that carries Wes off drops him into the well's net and back onto the aft deck.
--     A LIGHT / RADIANT lead braces him (as the gale bridges).
--   * VESK - the signals officer, one last time - at the BRIDGE HOUSE, before the VAULT HATCH (forward).
local DECK = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local RAIL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local H = 8
return {
  kind = "room",
  id = "plus:e13_deck",
  base = "M1_houseA_1F",
  title = "THE SAND-CRAWLER - THE TOP DECK",
  -- 1 = up the engine stair (aft); 2 = back out of the VAULT HATCH (forward)
  entries = { { 0, H, 262, 180 }, { 0, H, -262, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround)
    kind = "canyon", x0 = -112, z0 = -300, x1 = 112, z1 = 300,
    wallH = 14,
    dress = { floor = GRIME, wall = RAIL, trim = BAND, plate = DECK },
    plates = { { -40, 120, 40, 300, 0.6 }, { -16, -60, 16, 120, 0.6 }, { -40, -300, 40, -60, 0.6 }, { 50, -190, 100, -138, 0.7 } },   -- rayquaza6: plated walk lanes; bare grimy deck steel either side
    levels = {
      { -112, 120, 112, 300, H },     -- AFT  the aft deck (the engine stair's hatch)
      { -16, -60, 16, 120, H },       -- S1   the catwalk over the cargo well
      { -112, -300, 112, -60, H },    -- FORE the fore deck, the bridge house
      { 58, -182, 92, -146, H + 4 },  -- rayquaza6: the deck crane's plinth (a step up)
    },
    polish = { faces = false, edge = { h = 3, s = "wall", cap = "trim", face = "wall", drop = 6, clear = { 0 } },
      -- rayquaza6: the plating varies - sand drifted against the rails and the bridge, a worn path down the middle, oil stains
      surfaces = { sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }, worn = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 30 },
        stain = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 20 } },
      patches = {
        { x = -100, z = 220, r = 22, s = "sand", tint = { 226, 200, 160 } }, { x = 100, z = 160, r = 20, s = "sand", tint = { 226, 200, 160 } },
        { x = -98, z = -170, r = 24, s = "sand", tint = { 226, 200, 160 } }, { x = 96, z = -240, r = 26, s = "sand", tint = { 226, 200, 160 } },
        { x = -20, z = -280, r = 30, s = "sand", tint = { 220, 196, 156 } }, { x = 30, z = 290, r = 26, s = "sand", tint = { 220, 196, 156 } },
        { x = 0, z = 200, r = 30, s = "worn", tint = { 150, 140, 132 } }, { x = 0, z = -150, r = 34, s = "worn", tint = { 150, 140, 132 } },
        { x = 0, z = -230, r = 28, s = "worn", tint = { 150, 140, 132 } },
        { x = 50, z = 200, r = 10, s = "stain", tint = { 60, 50, 44 } }, { x = -40, z = -100, r = 12, s = "stain", tint = { 60, 50, 44 } },
        { x = 70, z = -200, r = 9, s = "stain", tint = { 60, 50, 44 } } } },
    clear = { 0.78, 0.72, 0.62 },
    light = { amb = { 0.72, 0.66, 0.58 }, inf = { { 0.35, 0.82, 0.45, 1.0, 0.9, 0.74 } } },
  },
  fx = { haze = { 0.92, 0.84, 0.7, 0.06 } },
  look = {
    -- rayquaza6: deck wear - sand drifted against the rails and the bridge, oil under the crane and the vents, scuffed paths
    decals = {
      { -96, 200, 18, 40, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.55 }, { 96, 150, 16, 36, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.55 },
      { -94, -170, 18, 44, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.55 }, { 92, -250, 18, 36, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.55 },
      { 0, -282, 80, 12, 0, kind = "blot", c = { 200, 174, 134 }, a = 0.5 }, { -60, 270, 30, 14, 20, kind = "pebbles", c = { 180, 156, 120 }, a = 0.5 },
      { 74, -164, 22, 22, 0, kind = "oil", a = 0.5 }, { 72, 176, 14, 10, 0, kind = "oil", a = 0.45 }, { -66, -120, 16, 12, 30, kind = "oil", a = 0.4 },
      { 0, 210, 14, 80, 0, kind = "ruts", c = { 60, 52, 46 }, a = 0.35 }, { 0, -180, 14, 110, 0, kind = "ruts", c = { 60, 52, 46 }, a = 0.35 },
      { 60, 240, 26, 16, 40, kind = "cracks", c = { 40, 34, 30 }, a = 0.35 }, { -70, -60, 24, 14, 10, kind = "cracks", c = { 40, 34, 30 }, a = 0.35 },
    },
    cam = { dist = 300, pitch = 0.84 },
    dust = { rate = 26, x0 = -110, z0 = -300, x1 = 110, z1 = 300, h = 50, c = { 0.95, 0.85, 0.7 }, a = 0.34, wind = 28 },
    pools = { { 0, 220, 40, c = { 1.0, 0.95, 0.8 }, a = 0.12 } },
    grade = { 1.0, 0.92, 0.8, 0.04, vignette = 0.3 },
  },
  lava = { ns = "e13" },
  spire = {
    ns = "e13",   -- (the gust's fall line is E13's)
    gale = {
      spans = {
        { id = "well", x0 = -16, z0 = -60, x1 = 16, z1 = 120, wind = "east", period = 4.6, calm = 2.6, warn = 0.6, offset = 0.0, push = 55,
          lees = { { -16, 60, 16, 80 }, { -16, -4, 16, 16 } } },
      },
      piers = {
        { id = "aft", x0 = -112, z0 = 120, x1 = 112, z1 = 300, back = { 0, 140, 0 } },
        { id = "fore", x0 = -112, z0 = -300, x1 = 112, z1 = -60, back = { 0, -80, 180 } },
      },
      start = { 0, 140 },
      hud = "icon",   -- rayquaza6: a wind glyph only while gusts blow (no status text on the deck)
    },
    pennants = { { x = -26, z = 118, span = "well" }, { x = 26, z = -58, span = "well" } },
    -- the desert going by below the rails (the deck itself is the hole)
    deck = {
      wear = {
        { -98, 200, 14, 40, kind = "sand", y = 8 },
        { 98, 150, 12, 36, kind = "sand", y = 8 },
        { -96, -170, 14, 44, kind = "sand", y = 8 },
        { 94, -250, 14, 36, kind = "sand", y = 8 },
        { 0, -284, 80, 10, kind = "sand", y = 8 },
        { 30, 288, 60, 9, kind = "sand", y = 8 },
        { -60, 270, 22, 10, kind = "sand", y = 8, rot = 20 },
        { 74, -164, 20, 18, kind = "oil", y = 8 },
        { 72, 176, 12, 9, kind = "oil", y = 8 },
        { -66, -120, 14, 10, kind = "oil", y = 8, rot = 30 },
        { 40, -60, 10, 7, kind = "oil", y = 8 },
        { 0, 210, 12, 80, kind = "worn", y = 8 },
        { 0, -180, 12, 110, kind = "worn", y = 8 },
        { 60, 240, 18, 12, kind = "rust", y = 8, rot = 40 },
        { -70, -60, 20, 12, kind = "rust", y = 8, rot = 10 },
        { -90, 40, 8, 8, kind = "rust", y = 8 },
      },
      desert = { y = -170, speed = 80, dir = { 0, 1 }, hole = { -112, -300, 112, 300 } },
      -- the cargo well's two halves either side of the catwalk (drawn dark with the net over it)
      well = { -108, -56, -18, 116, y = 0.6 } , well2 = { 18, -56, 108, 116, y = 0.6 } },
  },
  npcs = {
    { id = "e13_vesk", char = 113, x = 0, y = H, z = -200, f = 180, talk = "e13.talk_vesk", name = "e13.vesk_name", when = { flag = "e13.vesk_gone", is = false } },
  },
  triggers = {
    { id = "e13_deck_in", x = 0, y = H, z = 240, w = 70, d = 12, script = "e13.deck_in", when = { flag = "e13.deck_scene", is = false } },
    { id = "e13_deck_aid", x = -84, y = H, z = 210, w = 12, d = 12, script = "e13.first_aid", uxHint = "heal" },   -- the crew's supply crate (a rest)
  },
  props = {
    { id = "e13_cargo5", piece = "under.crate_stack", x = -70, y = 8, z = 254, f = 0, scale = 0.9 },
    { id = "e13_cargo6", piece = "cipher_lab.metal_crates", x = -66, y = 8, z = -180, f = 0, scale = 0.9 },
    { id = "e13_cargo1", piece = "under.crate_stack", x = -66, y = 8, z = 196, f = 0, scale = 1.0 },
    { id = "e13_cargo2", piece = "cipher_lab.metal_crates", x = 66, y = 8, z = 196, f = 90, scale = 1.0 },
    { id = "e13_cargo3", piece = "under.crate_stack", x = -64, y = 8, z = -96, f = 90, scale = 0.95 },
    { id = "e13_cargo4", piece = "cipher_lab.metal_crates", x = 60, y = 8, z = -110, f = 0, scale = 0.95 },
    -- rayquaza6: the deck's dressing - rails along the edges and round the well, the catwalk trusses, the bridge house's rear wall, hatches, vents, cable reels, the deck crane, a wind sock, crates lashed down (crawler kit, library_r6)
    { id = "e13_rail_w0", piece = "crawler.deck_rail", x = -108, y = 8, z = -276, f = 0 },
    { id = "e13_rail_w1", piece = "crawler.deck_rail", x = -108, y = 8, z = -252, f = 0 },
    { id = "e13_rail_w2", piece = "crawler.deck_rail", x = -108, y = 8, z = -228, f = 0 },
    { id = "e13_rail_w3", piece = "crawler.deck_rail", x = -108, y = 8, z = -204, f = 0 },
    { id = "e13_rail_w4", piece = "crawler.deck_rail", x = -108, y = 8, z = -180, f = 0 },
    { id = "e13_rail_w5", piece = "crawler.deck_rail", x = -108, y = 8, z = -156, f = 0 },
    { id = "e13_rail_w6", piece = "crawler.deck_rail", x = -108, y = 8, z = -132, f = 0 },
    { id = "e13_rail_w7", piece = "crawler.deck_rail", x = -108, y = 8, z = -108, f = 0 },
    { id = "e13_rail_w8", piece = "crawler.deck_rail", x = -108, y = 8, z = -84, f = 0 },
    { id = "e13_rail_w9", piece = "crawler.deck_rail", x = -108, y = 8, z = -60, f = 0 },
    { id = "e13_rail_w10", piece = "crawler.deck_rail", x = -108, y = 8, z = -36, f = 0 },
    { id = "e13_rail_w11", piece = "crawler.deck_rail", x = -108, y = 8, z = -12, f = 0 },
    { id = "e13_rail_w12", piece = "crawler.deck_rail", x = -108, y = 8, z = 12, f = 0 },
    { id = "e13_rail_w13", piece = "crawler.deck_rail", x = -108, y = 8, z = 36, f = 0 },
    { id = "e13_rail_w14", piece = "crawler.deck_rail", x = -108, y = 8, z = 60, f = 0 },
    { id = "e13_rail_w15", piece = "crawler.deck_rail", x = -108, y = 8, z = 84, f = 0 },
    { id = "e13_rail_w16", piece = "crawler.deck_rail", x = -108, y = 8, z = 108, f = 0 },
    { id = "e13_rail_w17", piece = "crawler.deck_rail", x = -108, y = 8, z = 132, f = 0 },
    { id = "e13_rail_w18", piece = "crawler.deck_rail", x = -108, y = 8, z = 156, f = 0 },
    { id = "e13_rail_w19", piece = "crawler.deck_rail", x = -108, y = 8, z = 180, f = 0 },
    { id = "e13_rail_w20", piece = "crawler.deck_rail", x = -108, y = 8, z = 204, f = 0 },
    { id = "e13_rail_w21", piece = "crawler.deck_rail", x = -108, y = 8, z = 228, f = 0 },
    { id = "e13_rail_w22", piece = "crawler.deck_rail", x = -108, y = 8, z = 252, f = 0 },
    { id = "e13_rail_w23", piece = "crawler.deck_rail", x = -108, y = 8, z = 276, f = 0 },
    { id = "e13_rail_e0", piece = "crawler.deck_rail", x = 108, y = 8, z = -276, f = 0 },
    { id = "e13_rail_e1", piece = "crawler.deck_rail", x = 108, y = 8, z = -252, f = 0 },
    { id = "e13_rail_e2", piece = "crawler.deck_rail", x = 108, y = 8, z = -228, f = 0 },
    { id = "e13_rail_e3", piece = "crawler.deck_rail", x = 108, y = 8, z = -204, f = 0 },
    { id = "e13_rail_e4", piece = "crawler.deck_rail", x = 108, y = 8, z = -180, f = 0 },
    { id = "e13_rail_e5", piece = "crawler.deck_rail", x = 108, y = 8, z = -156, f = 0 },
    { id = "e13_rail_e6", piece = "crawler.deck_rail", x = 108, y = 8, z = -132, f = 0 },
    { id = "e13_rail_e7", piece = "crawler.deck_rail", x = 108, y = 8, z = -108, f = 0 },
    { id = "e13_rail_e8", piece = "crawler.deck_rail", x = 108, y = 8, z = -84, f = 0 },
    { id = "e13_rail_e9", piece = "crawler.deck_rail", x = 108, y = 8, z = -60, f = 0 },
    { id = "e13_rail_e10", piece = "crawler.deck_rail", x = 108, y = 8, z = -36, f = 0 },
    { id = "e13_rail_e11", piece = "crawler.deck_rail", x = 108, y = 8, z = -12, f = 0 },
    { id = "e13_rail_e12", piece = "crawler.deck_rail", x = 108, y = 8, z = 12, f = 0 },
    { id = "e13_rail_e13", piece = "crawler.deck_rail", x = 108, y = 8, z = 36, f = 0 },
    { id = "e13_rail_e14", piece = "crawler.deck_rail", x = 108, y = 8, z = 60, f = 0 },
    { id = "e13_rail_e15", piece = "crawler.deck_rail", x = 108, y = 8, z = 84, f = 0 },
    { id = "e13_rail_e16", piece = "crawler.deck_rail", x = 108, y = 8, z = 108, f = 0 },
    { id = "e13_rail_e17", piece = "crawler.deck_rail", x = 108, y = 8, z = 132, f = 0 },
    { id = "e13_rail_e18", piece = "crawler.deck_rail", x = 108, y = 8, z = 156, f = 0 },
    { id = "e13_rail_e19", piece = "crawler.deck_rail", x = 108, y = 8, z = 180, f = 0 },
    { id = "e13_rail_e20", piece = "crawler.deck_rail", x = 108, y = 8, z = 204, f = 0 },
    { id = "e13_rail_e21", piece = "crawler.deck_rail", x = 108, y = 8, z = 228, f = 0 },
    { id = "e13_rail_e22", piece = "crawler.deck_rail", x = 108, y = 8, z = 252, f = 0 },
    { id = "e13_rail_e23", piece = "crawler.deck_rail", x = 108, y = 8, z = 276, f = 0 },
    { id = "e13_wrail_0_0", piece = "crawler.deck_rail", x = -96, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_0_1", piece = "crawler.deck_rail", x = -72, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_0_2", piece = "crawler.deck_rail", x = -44, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_0_3", piece = "crawler.deck_rail", x = 44, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_0_4", piece = "crawler.deck_rail", x = 72, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_0_5", piece = "crawler.deck_rail", x = 96, y = 8, z = -60, f = 90 },
    { id = "e13_wrail_1_0", piece = "crawler.deck_rail", x = -96, y = 8, z = 120, f = 90 },
    { id = "e13_wrail_1_1", piece = "crawler.deck_rail", x = -72, y = 8, z = 120, f = 90 },
    { id = "e13_wrail_1_2", piece = "crawler.deck_rail", x = -44, y = 8, z = 120, f = 90 },
    { id = "e13_wrail_1_3", piece = "crawler.deck_rail", x = 44, y = 8, z = 120, f = 90 },
    { id = "e13_wrail_1_4", piece = "crawler.deck_rail", x = 72, y = 8, z = 120, f = 90 },
    { id = "e13_wrail_1_5", piece = "crawler.deck_rail", x = 96, y = 8, z = 120, f = 90 },
    { id = "e13_catwalk0", piece = "crawler.catwalk", x = 0, y = 8, z = -24, f = 0, solid = false, noSeat = true },
    { id = "e13_catwalk1", piece = "crawler.catwalk", x = 0, y = 8, z = 40, f = 0, solid = false, noSeat = true },
    { id = "e13_catwalk2", piece = "crawler.catwalk", x = 0, y = 8, z = 104, f = 0, solid = false, noSeat = true },
    { id = "e13_bridge_wall", piece = "crawler.bridge_wall", x = 0, y = 8, z = -296, f = 0 },
    { id = "e13_hatch1", piece = "crawler.hatch", x = -60, y = 8, z = 200, f = 0 },
    { id = "e13_hatch2", piece = "crawler.hatch", x = 62, y = 8, z = 262, f = 90 },
    { id = "e13_hatch3", piece = "crawler.hatch", x = -66, y = 8, z = -120, f = 0 },
    { id = "e13_vent1", piece = "crawler.vent", x = 72, y = 8, z = 176, f = 0 },
    { id = "e13_vent2", piece = "crawler.vent", x = -84, y = 8, z = -206, f = 90 },
    { id = "e13_vent3", piece = "crawler.vent", x = 44, y = 8, z = -236, f = 0 },
    { id = "e13_cable1", piece = "crawler.cable", x = -90, y = 8, z = 146, f = 0 },
    { id = "e13_cable2", piece = "crawler.cable", x = 88, y = 8, z = -96, f = 90 },
    { id = "e13_deck_crane", piece = "crawler.deck_crane", x = 74, y = 12, z = -164, f = 180 },
    { id = "e13_windsock", piece = "crawler.windsock", x = -98, y = 8, z = -258, f = 0 },
    { id = "e13_lash1", piece = "under.crate_stack", x = -40, y = 8, z = 250, f = 90, scale = 0.6 },
    { id = "e13_lash2", piece = "cipher_lab.metal_crates", x = 84, y = 8, z = 226, f = 0, scale = 0.6 },
    { id = "e13_lash3", piece = "cipher_lab.metal_crates", x = -60, y = 8, z = -250, f = 90, scale = 0.55 },
    { id = "e13_lash_rope1", piece = "original2.rope_coil", x = -24, y = 8, z = 238, f = 0, scale = 1.0, solid = false },
    { id = "e13_lash_rope2", piece = "original2.rope_coil", x = 96, y = 8, z = 214, f = 0, scale = 0.9, solid = false },
    -- the bridge house forward (the crawler's own, seen from its roof): ducts, a generator, the mast
    { id = "e13_bridge_duct", piece = "cipher_lab.duct_block", x = -70, y = H, z = -260, f = 0, scale = 0.8 },
    { id = "e13_bridge_gen", piece = "cipher_lab.generator", x = 70, y = H, z = -260, f = 180, scale = 0.7 },
    { id = "e13_mast", piece = "cipher_lab.pipe_post_b", x = -90, y = H, z = -150, f = 0, scale = 1.2 },
    { id = "e13_hatch_lamp", piece = "lights.barrel_lantern", x = 30, y = H, z = -280, f = 0, solid = false },
    -- the cargo nets on the catwalk (the lees) and the stair hatch aft
    { id = "e13_net1", piece = "original2.rope_coil", x = -12, y = H, z = 70, f = 0, scale = 1.1, solid = false },
    { id = "e13_net2", piece = "original2.rope_coil", x = 12, y = H, z = 6, f = 90, scale = 1.1, solid = false },
    { id = "e13_aft_crates", piece = "under.crate_stack", x = -84, y = H, z = 240, f = 90, scale = 0.6 },
    { id = "e13_aft_drums", piece = "under.barrels_pair", x = 84, y = H, z = 200, f = 0, scale = 0.6, solid = false },
    { id = "e13_stack_w", piece = "cipher_lab.steel_cylinder", x = -90, y = H, z = 150, f = 0, scale = 0.9 },
    { id = "e13_stack_e", piece = "cipher_lab.steel_cylinder", x = 90, y = H, z = 150, f = 0, scale = 0.9 },
  },
  doors = {
    { id = "to_engine", x = 0, y = H, z = 290, r = 14, to = { room = "plus:e13_engine", entry = 2 } },
    { id = "to_vault", x = 0, y = H, z = -292, r = 12, to = { room = "plus:e13_keepers", entry = 1 }, when = { flag = "e13.beat_vesk" } },
  },
}
