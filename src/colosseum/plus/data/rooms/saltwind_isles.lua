-- COLOSSEUM+ KYOGRE round 6 room "plus:saltwind_isles": THE SALTWIND ISLES (COLOSSEUM_PLUS.md 9 #14), chapter E5 SALTWIND
-- "The Net Raiders" (ns "e5"). Out on the Saltwind Sea north-east of the Cove (sea_s1's islet "SALTWIND ISLES": SURF there,
-- land on the beach). An island in the open sea (plus/ocean/OceanShape; the sea all round runs to the horizon -
-- OceanLook.rimCap's sea plane; the water outline is SURFable):
--   * THE BEACH (3): the landing from the sea; NETTER BRISA; the raiders' cut nets drying on poles;
--   * THE HEADLAND (24) up the west cliff path, and THE LIGHTHOUSE KNOLL (48): the old LIGHTHOUSE (its keeper BRAM inside:
--     SQ53; the lamp room's MIRRORS - PUZZLE 1, plus:saltwind_light);
--   * THE REEF PATH (3) east to the camp: in the dark the path is lost among the reef rocks - only the relit lighthouse beam
--     shows it (OceanField lock); RAIDER GULLY (+ Shadow GOREBYSS);
--   * THE RAIDERS' CAMP (6) on the north-east point: tents of stolen nets, crates, the JETTY with the SALVAGE WINCH and its
--     DIVING BELL (PUZZLE 2: the bell's depth from the camp's three notes); BOSUN KELLAN (+ Shadow WAILORD).
-- Pieces by reference / originals; the people are disc characters.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local GRASS = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local LIT = { flag = "e5.lit" }
local BEACH = { { -200, 150 }, { -150, 210 }, { -60, 250 }, { 60, 252 }, { 160, 212 }, { 200, 150 }, { 120, 108 }, { 0, 118 }, { -120, 106 } }
local HEAD = { { -270, 70 }, { -140, 70 }, { -104, 0 }, { -136, -80 }, { -250, -96 }, { -296, -10 } }
local CAMP = { { 140, -10 }, { 262, -26 }, { 296, -130 }, { 230, -196 }, { 120, -172 }, { 100, -84 } }
local SEA = { { -640, -960 }, { 960, -960 }, { 960, 640 }, { -640, 640 } } -- kyogre9: out east / north to take in the WRECK REEF
-- kyogre7: LQ06 "Nets over the Isles" - three OUTER ISLES north across open water (SURF between them; none a circle)
local GANNET = { { -300, -420 }, { -220, -384 }, { -142, -402 }, { -112, -470 }, { -158, -540 }, { -262, -560 }, { -322, -500 } }
local SKERRY = { { 8, -402 }, { 92, -380 }, { 158, -412 }, { 104, -482 }, { 52, -476 }, { -2, -452 } }
local YARD = { { 196, -416 }, { 330, -398 }, { 424, -448 }, { 434, -560 }, { 344, -612 }, { 228, -594 }, { 186, -508 } }
local HOLES = { BEACH, HEAD, CAMP, GANNET, SKERRY, YARD,
  { { -184, 156 }, { -116, 156 }, { -116, 56 }, { -184, 56 } },        -- the cliff path's foot
  { { -218, -110 }, { -166, -110 }, { -166, -64 }, { -218, -64 } },    -- the knoll's stair
  { { -262, -100 }, { -118, -100 }, { -118, -214 }, { -262, -214 } },   -- the knoll
  { { 158, 196 }, { 246, 96 }, { 244, -34 }, { 200, -34 }, { 214, 96 }, { 140, 170 } }, -- the reef path
  { { 186, -180 }, { 214, -180 }, { 214, -272 }, { 186, -272 } },       -- the jetty
}
return {
  kind = "room",
  id = "plus:saltwind_isles",
  base = "M1_houseA_1F",
  title = "SALTWIND ISLES",
  outdoors = true,
  -- 1 = landed from the sea (the beach); 2 = out of the lighthouse (its door.back); 3 = (spare) the jetty
  entries = { { 0, 3, 200, 180 }, { -190, 48, -120, 0 }, { 200, 6, -190, 0 }, { -200, 4, -420, 180 }, { 50, 4, -420, 180 }, { 236, 5, -430, 180 }, { 600, 0, -560, 270 }, { -470, 0, -570, 180 } }, -- kyogre7: 4-6 the outer isles' landings (LQ06); kyogre8: 7 back from the WRECK REEF (surfing); kyogre9: 8 back from the WHIRL SHOALS (surfing)
  ground = {
    kind = "canyon", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -640, z0 = -960, x1 = 960, z1 = 640,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    polish = { faces = false, fit = true, surfaces = { grass = GRASS, sand = SAND },
      patches = { { x = -200, z = -10, r = 60, s = "grass", y = 24 }, { x = -190, z = -150, r = 50, s = "grass", y = 48 }, { x = 200, z = -100, r = 50, s = "grass", y = 6 } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, openEdge = true, simplify = 6, smoothTops = true, -- kyogre9: organic shores (the tiers' tops drawn as smoothed outlines, not stepped slabs)
      -- kyogre9: the sea to the horizon all round (no rock ring at the square's edge: the wreck on the outer reef shows)
      areas = {
        { "poly", h = 0, pts = SEA },
        { "poly", h = 3, pts = BEACH }, { "disc", -150, 128, 30, h = 3 },
        { "poly", h = 24, pts = HEAD },
        { "disc", -190, -150, 62, h = 48 }, { "disc", -230, -180, 36, h = 48 },
        { "poly", h = 6, pts = CAMP },
        { "path", h = 3, w = 28, pts = { { 160, 176 }, { 228, 96 }, { 222, -6 } } },     -- THE REEF PATH
        { "path", h = 6, w = 26, pts = { { 200, -170 }, { 200, -266 } } },             -- the jetty
        -- kyogre7: the outer isles (LQ06)
        { "poly", h = 4, pts = GANNET }, { "poly", h = 4, pts = SKERRY } --[[ kyogre8: h 6 -> 4, played: the SURF landing is one step (HmGround.STEP 5) ]], { "poly", h = 5, pts = YARD },
      },
      ramps = {
        { -176, 64, -128, 112, 24, 3, axis = "z" },     -- the cliff path: the beach -> the headland
        { -214, -104, -170, -72, 48, 24, axis = "z" },  -- the headland -> the lighthouse knoll
        { 206, -18, 240, 10, 6, 3, axis = "z" },        -- the reef path -> the camp
      },
      face = { h = 60, over = 0, open = true, back = 20, amp = 10, scale = 40, low = 10, lowCrown = 20, tile = 50, tex = ROCK, crownTex = GRASS,
        tint = { 214, 204, 190 }, topDark = 0.1, seed = 71, strata = { period = 18, amp = 0.8, seam = 0.4, wave = 4 } },
      ledge = { amp = 3, tex = ROCK, tint = { 220, 210, 196 } },
    },
    lake = { water = { "isles_sea" }, y = 0.8, minY = 0.4 },
    -- kyogre10: THE STORM over the Whirl Shoals on the north-west horizon while LQ08 runs (OceanLook farStorm: a dark cloud
    -- wall, rain curtains, lightning walking along its foot)
    farStorm = { x = -620, z = -1180, r = 380, h = 280, every = 4.5, when = { all = { { flag = "lq08.asked" }, { flag = "lq08.done", is = false } } } },
    -- kyogre9: THE WRECK REEF's ship seen across the open sea (draw only - ocean/OceanHull; the same ship as plus:wreck_deck,
    -- moved out past the yard: `at`); its door is the SURF spot off its port side
    hull = {
      at = { 770, -640 },
      walk = { inset = 8, rise = 99, hole = "isles_sea" }, -- (its footprint out of reach: no SURFing through the hull)
      ship = { 0, -300, 250, 110, { n = 22, bow = 0.42, teeth = 7, bite = 22 } },
      list = { -110, 32, 110, 2 }, off = 1.6, keel = -10, plank = 9, seam = 56,
      rails = { gaps = { { 30, 150, side = 1 }, { -240, -175, side = -1 } } },
      mast = { -10, 20, 46, fall = { 150, -1, -40 }, stays = { { -100, -40 }, { -98, 90 }, { -60, 200 } } },
      crates = { { -70, 60, 16, 16, 14, 10, stack = true }, { -52, 92, 14, 14, 12, -15 }, { 60, -60, 18, 14, 12, 30 }, { 40, 140, 16, 16, 12, 5, stack = true } },
      hatches = { { 0, -205, 28, 20, lid = true }, { -30, 165, 24, 18 } },
      stern = { z = 250, teeth = 14 },
      wash = { side = 1, w = 18, below = 7 },
    },
    -- kyogre7: LATIAS caught in the poachers' net (OceanField captives: the disc's battle model by reference) until the net drops
    captives = { { id = "latias", species = 407, x = 318, y = 5, z = -512, f = 200, mh = 34, when = { all = { { flag = "lq06.seen_net" }, { flag = "lq06.net_down", is = false } } } } },
    -- the sea to the horizon (OceanLook.rimCap's sea plane; the cap itself flat at the water over the room's edge)
    rimCap = { h = 0.6, rise = 0, crest = 10, top = 0.6, hold = 0, out = 10, foot = 0.6, ellipse = 1.0, step = 32, smooth = 0, sea = { y = 0.2, r = 7000, c = { 0.09, 0.25, 0.38 } }, tint = { 0.1, 0.27, 0.4 } }, -- kyogre9: the far sea in the lake's own deep blue (the open edge)
    -- THE REEF PATH in the dark: only the relit beam shows it
    locks = { { id = "reef_dark", x0 = 166, z0 = 120, x1 = 236, z1 = 164, open = LIT, line = "e5.reef_dark" } },
    falls = {},
    glows = {
      { -190, 130, -165, 18, c = { 1.0, 0.92, 0.6 }, pulse = 0.6, when = LIT },
      { 228, 8, 96, 8, c = { 1.0, 0.9, 0.6 }, when = LIT }, { 214, 8, 40, 8, c = { 1.0, 0.9, 0.6 }, when = LIT }, { 196, 8, 150, 8, c = { 1.0, 0.9, 0.6 }, when = LIT },
      { 200, 14, -250, 7, c = { 0.5, 0.9, 1.0 } },
    },
    boulders = { { -260, 140, 16, 10 }, { 260, 60, 14, 9 }, { -60, 270, 12, 7 }, { 250, 120, 12, 8, y = 0 }, { 190, 60, 10, 7, y = 0 }, { 170, 120, 9, 6, y = 0 },
      { -300, -150, 18, 12 }, { 300, -200, 16, 10 } },
  },
  look = { cam = { dist = 270, pitch = 0.86 } },
  obstacles = {
    { id = "isles_sea", kind = "water", x = 160, y = 0, z = -160, r = 1130, poly = SEA, holes = HOLES, wild = "dex_roads.sea1_surf", rate = 0.03 },
    { id = "e5_note_a", kind = "sign", x = 150, y = 6, z = -40, f = 180, look = "e5.note_a", piece = "signage.chalkboard" },
    { id = "e5_note_b", kind = "sign", x = 270, y = 6, z = -110, f = 270, look = "e5.note_b", piece = "desert.stone_a" },
    { id = "e5_note_c", kind = "sign", x = 160, y = 6, z = -150, f = 90, look = "e5.note_c", piece = "original2.fish_crates" },
  },
  buildings = {
    { id = "isles_light", style = "coast", kit = "shell_tower", w = 44, d = 44, floors = 4, x = -190, y = 48, z = -170, f = 0,
      door = { at = 0, to = { room = "plus:saltwind_light", entry = 1 }, back = 2 } },
  },
  npcs = {
    { id = "e5_brisa", char = 49, x = 60, y = 3, z = 150, f = 200, trainer = "e5.brisa", sight = 70, name = "e5.brisa_name" },
    { id = "e5_gully", char = 27, x = 230, y = 3, z = 60, f = 0, trainer = "e5.gully", sight = 60, name = "e5.gully_name" },
    { id = "e5_kellan", char = 29, x = 200, y = 6, z = -200, f = 0, talk = "e5.talk_kellan", name = "e5.kellan_name", when = { flag = "e5.kellan_gone", is = false } },
    -- kyogre7: LQ06 - HASK's crew on each outer isle, HASK at the netting yard
    { id = "lq06_dorry", char = 43, x = -210, y = 4, z = -440, f = 0, trainer = "lq06.dorry", sight = 70, name = "lq06.dorry_name", when = { flag = "lq06.asked" } },
    { id = "lq06_prue", char = 49, x = 66, y = 4, z = -430, f = 0, trainer = "lq06.prue", sight = 60, name = "lq06.prue_name", when = { flag = "lq06.asked" } },
    { id = "lq06_cole", char = 27, x = 250, y = 5, z = -450, f = 340, trainer = "lq06.cole", sight = 75, name = "lq06.cole_name", when = { flag = "lq06.asked" } }, -- kyogre8: faces the YARD's landing (played: his 22-degree cone missed Wes coming ashore)
    { id = "lq06_hask", char = 29, x = 380, y = 5, z = -470, f = 270, talk = "lq06.talk_hask", name = "lq06.hask_name", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.hask_gone", is = false } } } },
  },
  triggers = {
    { id = "e5_landed", x = 0, y = 3, z = 196, w = 80, d = 16, h = 30, script = "e5.arrive_isles", when = { flag = "e5.isles", is = false } },
    { id = "e5_camp", x = 214, y = 6, z = -40, w = 40, d = 14, h = 30, script = "e5.arrive_camp", when = { flag = "e5.camp", is = false } },
    { id = "e5_winch", x = 200, y = 6, z = -236, w = 20, d = 14, h = 30, script = "e5.winch" },
    -- kyogre7: LQ06 - the isles' arrivals, the NET PULLEYS (the yard's puzzle: three levers, each heaves its own corner and
    -- slackens the next one round)
    { id = "lq06_gannet", x = -205, y = 4, z = -428, w = 64, d = 30, h = 30, script = "lq06.gannet", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.gannet", is = false } } } },
    { id = "lq06_skerry", x = 55, y = 4, z = -426, w = 50, d = 30, h = 30, script = "lq06.skerry", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.skerry", is = false } } } },
    { id = "lq06_yard", x = 230, y = 5, z = -440, w = 40, d = 16, h = 30, script = "lq06.yard", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.seen_net", is = false } } } },
    { id = "lq08_storm", x = -440, y = 0, z = -560, w = 90, d = 50, h = 30, script = "lq08.storm", when = { all = { { flag = "e5.done" }, { flag = "hm.badge_7" }, { flag = "lq08.asked", is = false } } } }, -- kyogre9: LQ08 - the storm seen out past GANNET ISLE
    { id = "lq07_call", x = 360, y = 5, z = -555, w = 36, d = 30, h = 30, script = "lq07.call", when = { all = { { flag = "lq06.done" }, { flag = "lq07.asked", is = false } } } }, -- kyogre8: LQ07 - LATIAS calls across the reef
    { id = "lq06_lever1", x = 262, y = 5, z = -488, w = 16, d = 14, h = 30, script = "lq06.lever1", when = { flag = "lq06.asked" } },
    { id = "lq06_lever2", x = 380, y = 5, z = -510, w = 16, d = 14, h = 30, script = "lq06.lever2", when = { flag = "lq06.asked" } },
    { id = "lq06_lever3", x = 312, y = 5, z = -572, w = 16, d = 14, h = 30, script = "lq06.lever3", when = { flag = "lq06.asked" } },
  },
  props = {
    -- the beach: the stolen nets drying, a dinghy, driftwood
    { id = "b_nets1", piece = "original2.net_rack", x = -60, y = 3, z = 170, f = 0 },
    { id = "b_nets2", piece = "original2.net_rack", x = 110, y = 3, z = 150, f = 30 },
    { id = "b_boat", seat = false, piece = "original2.rowboat", x = -10, y = 1, z = 262, f = 80, solid = false },
    { id = "b_palm1", piece = "phenac.palm", x = -140, y = 3, z = 170, f = 0 },
    { id = "b_palm2", piece = "phenac.palm", x = 150, y = 3, z = 196, f = 60 },
    { id = "b_crates", piece = "original2.fish_crates", x = 40, y = 3, z = 128, f = 20 },
    { id = "b_lamp", piece = "original3.lantern_post", x = -170, y = 3, z = 128, f = 0 },
    -- the headland and the knoll
    { id = "h_bush1", piece = "mt_battle.bush_a", x = -250, y = 24, z = 30, f = 0, scale = 1.4 },
    { id = "h_bush2", piece = "mt_battle.bush_c", x = -150, y = 24, z = 40, f = 0, scale = 1.2 },
    { id = "h_lamp", piece = "original3.lantern_post", x = -170, y = 48, z = -112, f = 0 },
    { id = "h_rock", piece = "desert.stone_b", x = -250, y = 48, z = -190, f = 0 },
    -- the camp: tents of stolen nets, crates, the winch and the bell
    { id = "c_tent1", piece = "original2.net_rack", x = 250, y = 6, z = -60, f = 270 },
    { id = "c_tent2", piece = "original2.net_rack", x = 140, y = 6, z = -110, f = 90 },
    { id = "c_crates1", piece = "pyrite.crate_pair", x = 270, y = 6, z = -150, f = 30 },
    { id = "c_crates2", piece = "cipher_lab.metal_crates", x = 130, y = 6, z = -150, f = 0, scale = 0.8 },
    { id = "c_rope", piece = "original2.rope_coil", x = 230, y = 6, z = -170, f = 0, solid = false },
    { id = "c_lamp1", piece = "lights.barrel_lantern", x = 160, y = 6, z = -30, f = 0, solid = false },
    { id = "c_lamp2", piece = "lights.barrel_lantern", x = 260, y = 6, z = -20, f = 0, solid = false },
    { id = "c_winch", piece = "outskirt.wagon_wheel", x = 214, y = 6, z = -246, f = 90, scale = 0.8 },
    { id = "c_bell", piece = "cipher_lab.steel_cylinders", x = 186, y = 6, z = -258, f = 0, scale = 0.6 },
    { id = "c_buoy1", seat = false, piece = "original2.buoy", x = 240, y = 0, z = -280, f = 0, solid = false },
    { id = "c_buoy2", seat = false, piece = "original2.buoy", x = 150, y = 0, z = -300, f = 0, solid = false },
    -- kyogre7: the outer isles - GANNET ISLE (rock and gull scrub), THE SKERRY (a bare rock with the crew's beacon), THE
    -- NETTING YARD (racks, the great net over LATIAS on three pulley posts, the poachers' crates)
    { id = "g_rock1", piece = "desert.rock_trio", x = -280, y = 4, z = -500, f = 30 },
    { id = "g_bush", piece = "mt_battle.bush_b", x = -160, y = 4, z = -500, f = 0, scale = 1.3 },
    { id = "g_palm", piece = "phenac.palm", x = -250, y = 4, z = -410, f = 40 },
    { id = "g_nets", piece = "original2.net_rack", x = -200, y = 4, z = -520, f = 0 },
    { id = "s_beacon", piece = "lights.barrel_lantern", x = 100, y = 4, z = -460, f = 0, solid = false },
    { id = "s_rock", piece = "desert.rock_pair_tall", x = 30, y = 4, z = -470, f = 0, scale = 0.8 },
    { id = "y_post1", piece = "outskirt.wagon_wheel", x = 262, y = 5, z = -502, f = 90, scale = 0.8 },
    { id = "y_post2", piece = "outskirt.wagon_wheel", x = 392, y = 5, z = -522, f = 0, scale = 0.8 },
    { id = "y_post3", piece = "outskirt.wagon_wheel", x = 312, y = 5, z = -586, f = 0, scale = 0.8 },
    { id = "y_net1", piece = "original2.net_rack", x = 272, y = 5, z = -526, f = 20, solid = false },
    { id = "y_net2", piece = "original2.net_rack", x = 362, y = 5, z = -490, f = 300, solid = false },
    { id = "y_racks", piece = "original2.net_rack", x = 400, y = 5, z = -440, f = 270 },
    { id = "y_crates", piece = "pyrite.crate_pair", x = 220, y = 5, z = -560, f = 30 },
    { id = "y_lamp", piece = "lights.barrel_lantern", x = 230, y = 5, z = -470, f = 0, solid = false },
    { id = "y_boat", seat = false, piece = "original2.rowboat", x = 440, y = 1, z = -600, f = 60, solid = false },
  },
  finds = {
    { id = "isles_f1", x = -260, z = 0, item = 109, n = 1 },                  -- STAR PIECE (the headland)
    { id = "isles_f2", x = 280, z = -90, item = 22, n = 3, hidden = true },   -- SUPER POTION x3 (the camp)
  },
  doors = {
    { id = "to_sea", x = 0, y = 0, z = 300, r = 22, to = { room = "plus:sea_s1", entry = 15 }, surface = true },
    { id = "to_shoals", x = -470, y = 0, z = -614, r = 26, to = { room = "plus:whirl_shoals", entry = 1 }, surface = true, when = { flag = "lq08.asked" } }, -- kyogre9: LQ08 - SURF north-west into the storm
    { id = "to_wreck", x = 636, y = 0, z = -560, r = 26, to = { room = "plus:wreck_deck", entry = 1 } }, -- kyogre8: LQ07 - SURF to the poachers' wreck on the outer reef
  },
}
