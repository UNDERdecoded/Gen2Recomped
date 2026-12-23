-- COLOSSEUM+ KYOGRE round 8 room "plus:wreck_deck": THE WRECK REEF - the poachers' half-sunk ship on the Saltwind Isles'
-- outer reef (COLOSSEUM_PLUS.md 9 #26; LQ07 "The Wreck Reef", ns "lq07"). Reached by SURF from the Isles' north-east water.
-- The ship lies TILTED to starboard on the reef: its deck in three long steps (the low starboard rail awash at the waterline,
-- the mid deck, the high port rail), the masts leaning out over the sea; the hatch forward drops into THE FLOODED HOLD
-- (plus:wreck_hold), the hold runs aft to RELL's CABIN (plus:wreck_cabin). The sea all round (OceanLook.rimCap's sea plane).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local PLANK = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 } -- kyogre8 played: M3_out's strip drew as green turf; the dock planks (lq09_dock)
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local SEA = { { -520, -520 }, { 520, -520 }, { 520, 520 }, { -520, 520 } }
-- kyogre9 (coordinator: "reads as a flat paved slab, not a ship"): THE HULL is drawn (ocean/OceanHull) - a smooth ship's
-- outline, planked deck following it, sides, rails (some broken), the snapped mast with its rigging and torn sail, lashed
-- cargo tilted with the list, hatches, the broken stern, the sea washing over the low starboard side. The walk under it:
-- bands across x, 2 u apart (walked without ramps), the outline pulled in 8 u (built by OceanShape from `hull.walk`).
local REEF = { { 96, 262 }, { 140, 250 }, { 190, 262 }, { 206, 300 }, { 180, 334 }, { 130, 330 }, { 100, 304 } }
return {
  kind = "room",
  id = "plus:wreck_deck",
  base = "M1_houseA_1F",
  title = "THE WRECK REEF",
  outdoors = true,
  -- 1 = climbed aboard from the sea (the awash starboard rail, aft); 2 = up from the hold (the hatch)
  entries = { { 80, 8, 195, 0 }, { 0, 17, -175, 180 } },
  ground = {
    kind = "canyon", x0 = -520, z0 = -520, x1 = 520, z1 = 520,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PLANK }, -- kyogre9: the reef's sand (the deck is drawn by ocean.hull)
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, openEdge = true, simplify = 6, smoothTops = true, -- kyogre9: the open sea all round; smooth tops (no slabs under the drawn deck)
      areas = {
        { "poly", h = 0, pts = SEA },
        { "poly", h = 2, pts = REEF }, -- the reef shelf aft (the landing)
        -- (the deck's bands are added by OceanShape from ocean.hull.walk)
      },
      face = { h = 30, over = 0, open = true, back = 16, amp = 3, scale = 30, low = 6, lowCrown = 10, tile = 40, tex = ROCK, crownTex = ROCK, --[[ kyogre11: the reef shelf's rim is rock (a planked rim read as a jetty; the deck is drawn by ocean.hull) ]]
        tint = { 150, 120, 92 }, topDark = 0.2, seed = 91, strata = { period = 6, amp = 0.6, seam = 0.4, wave = 1 } },
      ledge = { amp = 0, tex = PLANK, tint = { 120, 90, 60 } }, -- (under the drawn deck)
    },
    lake = { water = { "wreck_sea" }, y = 0.8, minY = 0.4 },
    rimCap = { h = 0.6, rise = 0, crest = 10, top = 0.6, hold = 0, out = 10, foot = 0.6, ellipse = 1.0, step = 32, smooth = 0, sea = { y = 0.2, r = 7000, c = { 0.14, 0.32, 0.52 } }, tint = { 0.18, 0.36, 0.56 } },
    hull = {
      ship = { 0, -300, 250, 110, { n = 22, bow = 0.42, teeth = 7, bite = 22 } },  -- cx, bow z, stern z, half-beam
      list = { -110, 32, 110, 2 },          -- port high (32) .. starboard awash (2): the list reads from any camera
      walk = { inset = 8, rise = 2, hole = "wreck_sea" },
      off = 1.6, keel = -10, plank = 9, seam = 56,
      rails = { gaps = { { 30, 150, side = 1 }, { -240, -175, side = -1 } } },
      mast = { -10, 20, 46, fall = { 150, -1, -40 }, stays = { { -100, -40 }, { -98, 90 }, { -60, 200 } } },
      crates = { { -70, 60, 16, 16, 14, 10, stack = true }, { -52, 92, 14, 14, 12, -15 }, { 60, -60, 18, 14, 12, 30 },
        { 40, 140, 16, 16, 12, 5, stack = true }, { -62, -120, 14, 14, 12, 20 }, { 70, 200, 12, 12, 10, 40 } },
      hatches = { { 0, -205, 28, 20, lid = true }, { -30, 165, 24, 18 } },
      stern = { z = 250, teeth = 14 },
      wash = { side = 1, w = 18, below = 7 },
    },
    glows = { { 0, 30, -180, 10, c = { 0.4, 0.6, 1.0 }, pulse = 1.2, when = { flag = "lq07.called" } } },
  },
  look = { cam = { dist = 260, pitch = 0.84 } },
  obstacles = {
    { id = "wreck_sea", kind = "water", x = 0, y = 0, z = 0, r = 520, poly = SEA, holes = { REEF }, wild = "dex_roads.sea1_surf", rate = 0 },
  },
  npcs = {
    { id = "lq07_tack", char = 43, x = 0, y = 17, z = 40, f = 0, trainer = "lq07.tack", sight = 70, name = "lq07.tack_name", when = { flag = "lq07.asked" } },
    { id = "lq07_rell_deck", char = 92, x = -20, y = 20, z = -150, f = 0, talk = "lq07.rell_deck", name = "lq07.rell_name", when = { all = { { flag = "lq07.asked" }, { flag = "lq07.rell_ran", is = false } } } },
  },
  triggers = {
    { id = "lq07_aboard", x = 75, y = 8, z = 180, w = 50, d = 16, h = 30, script = "lq07.aboard", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { all = { { flag = "lq07.asked" }, { flag = "lq07.called", is = false } } } },
    { id = "lq07_chase1", x = 0, y = 17, z = -110, w = 60, d = 16, h = 30, script = "lq07.chase1", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { all = { { flag = "lq07.called" }, { flag = "lq07.rell_ran", is = false } } } },
  },
  props = {
    { id = "pe3_deck1", piece = "pyrite.crate_stack_a", x = -32, y = 6, z = -34, f = 20, scale = 0.9 }, -- polishE3: deck cargo round the mainmast's stump (density)
    { id = "pe3_deck2", piece = "interiors.barrels_crate", x = 24, y = 6, z = -44, f = 340 }, -- polishE3
    { id = "pe3_deck3", piece = "original2.anchor", x = 30, y = 6, z = 40, f = 60, scale = 0.8 }, -- polishE3
    { id = "pe2_d1_1", piece = "pyrite.crates_barrel", x = 62, y = 6, z = 9, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original2.net_rack", x = 80, y = 6, z = 9, f = 90, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original2.rope_coil", x = 48, y = 6, z = 15, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "pyrite.crates_barrel", x = 58, y = 6, z = 71, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "original2.net_rack", x = 76, y = 6, z = 71, f = 90, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "original2.rope_coil", x = 44, y = 6, z = 77, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "d_nets", piece = "original2.net_rack", x = -70, y = 28, z = -100, f = 90 },
    { id = "d_rope", piece = "original2.rope_coil", x = 70, y = 7, z = 0, f = 0, solid = false },
    { id = "d_lamp", piece = "lights.barrel_lantern", x = -10, y = 18, z = 220, f = 0, solid = false },
    { id = "d_barrels", piece = "interiors.barrels_crate", x = -80, y = 29, z = 10, f = 0 },
    { id = "d_boat", piece = "original2.rowboat", x = 160, y = 1, z = 300, f = 40, solid = false },
    { id = "d_rock", piece = "desert.rock_trio", x = 180, y = 2, z = 270, f = 0 },
    { id = "d_buoy", piece = "original2.buoy", x = 200, y = 0, z = 360, f = 0, solid = false },
  },
  doors = {
    { id = "to_hold", x = 0, y = 17, z = -198, r = 10, to = { room = "plus:wreck_hold", entry = 1 } },
    { id = "to_sea", x = 150, y = 0, z = 390, r = 20, to = { room = "plus:saltwind_isles", entry = 7 }, surface = true },
  },
}
