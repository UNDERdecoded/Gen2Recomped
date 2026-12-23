-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROAD-HM round 1 (COLOSSEUM_PLUS.md 41; user 2026-12-22: "Add more puzzles, hidden areas, etc, outside in the roads that
-- require HMs to be used as well"). PLAIN DATA, original: the HM SITES on the + roads and the HIDDEN AREAS they open.
-- road/RoadHm1.apply joins it to the loaded content (the road rooms' own files stay untouched).
--
--   GATES   on a road (road units: z along the road, `off` = u from the road centre at that z, + = east of it):
--           kind "crack" (ROCK SMASH; a cracked boulder in front of a hidden cave mouth - the door works once it is
--           broken, flag kept), "drift" (a TypePuzzle snow pile, FIRE), "open" (no HM: a worn path that ends at a mouth),
--           "glint" (a split boulder with an item in its seam: ROCK SMASH, kept broken), "tunnel" (a crack over the far end
--           of a hidden room's second way out). `room` / `entry` = where the mouth leads.
--   ROOMS   the hidden areas (hm/HmGround caves, made by RoadHm1.buildRoom): an organic cave (polish/PolishShape:
--           chambers + paths), the donor road cave's textures / light (by reference), STRENGTH sites in hm/StrengthLink34's
--           templates (pocket / fissure / ledge / chasm / raw), extra obstacles (water, switch, gate, type puzzles, signs,
--           climb faces), finds, people, wild zones, levels. Local units, the way in at the south porch.
--   SITES   the survey (the journal's LORE tab: ROAD SECRETS): one row per HM site - road, HM, stage, the hint a player
--           sees, the reward, and the + flag that says it is found.
-- STAGE = the HMs a player can hold (StrengthReach34: 1 ROCK SMASH, 2 + STRENGTH, 3 + FLASH, 4 + SURF; 5 = ROCK CLIMB,
-- after the credits). Every site is OPTIONAL: nothing on a chapter's way needs it.

local M = {}

local TM = function(n) return 288 + n end

-- ---- the gates on the roads ---------------------------------------------------------------------------------------
M.GATES = {
  { id = "rh1_r1_gate", road = "plus:road_r1", z = 6200, off = 430, kind = "crack", room = "plus:r1_rh_cellar", look = "roadhm1.gate_crack_look" },
  { id = "rh1_r1_glint", road = "plus:road_r1", z = 14200, off = -300, kind = "glint", item = 109, look = "roadhm1.glint_look" },     -- STAR PIECE
  { id = "rh1_r2_mouth", road = "plus:road_r2", z = 12400, off = -430, kind = "open", room = "plus:r2_rh_cistern" },
  { id = "rh1_r3_gate", road = "plus:road_r3", z = 15600, off = 236, kind = "crack", room = "plus:r3_rh_kiln", look = "roadhm1.gate_crack_look" },
  { id = "rh1_r3_tunnel", road = "plus:road_r3", z = 3600, off = -222, kind = "tunnel", room = "plus:r9_rh_stash", entry = 2,
    flag = "roadhm1.r9_tunnel", look = "roadhm1.tunnel_crack_look" },
  { id = "rh1_r4_gate", road = "plus:road_r4", z = 6800, off = 238, kind = "crack", room = "plus:r4_rh_adit", look = "roadhm1.gate_crack_look" },
  { id = "rh1_r5_mouth", road = "plus:road_r5", z = 19000, off = -420, kind = "open", room = "plus:r5_rh_spring" },
  { id = "rh1_r6_gate", road = "plus:road_r6", z = 8300, off = -430, kind = "crack", room = "plus:r6_rh_bunker", look = "roadhm1.gate_crack_look" },
  { id = "rh1_r8_gate", road = "plus:road_r8", z = 8000, off = 420, kind = "crack", room = "plus:r8_rh_vault", look = "roadhm1.gate_crack_look" },
  { id = "rh1_r9_gate", road = "plus:road_r9", z = 7300, off = 196, kind = "crack", room = "plus:r9_rh_stash", look = "roadhm1.gate_crack_look" },
  { id = "rh1_ice_gate", road = "plus:ice_road", z = 9700, off = 420, kind = "drift", room = "plus:ice_rh_hollow", look = "roadhm1.drift_look" },
}

-- ---- the hidden rooms ---------------------------------------------------------------------------------------------
-- bounds x -160..160, z -220..200 (the porch at the south edge, the way out at z 222); `look` = the dressing kit
local B = { x0 = -160, z0 = -220, x1 = 160, z1 = 200 }
M.BOUNDS = B

M.ROOMS = {
  -- R1 THE LONG ROAD: SANDCUT CELLAR - the wash-cutters' dry cellar under the dunes (gate: ROCK SMASH)
  ["plus:r1_rh_cellar"] = {
    title = "SANDCUT CELLAR", road = "plus:road_r1", gate = "rh1_r1_gate", donor = "plus:r1_hollow", look = "desert", seed = 41,
    shape = { chambers = { { 0, 128, 70 }, { -62, -72, 88 }, { 96, -96, 58 } },
      paths = { { pts = { { 0, 140 }, { -24, 60 }, { -58, -20 } }, w = 62 }, { pts = { { 20, 110 }, { 70, 10 }, { 96, -70 } }, w = 46 } },
      nooks = { { -70, 50, 26 }, { 60, 160, 24 } } },
    sites = {
      { id = "rh1_r1_ledge", kind = "ledge", x = -66, z = -112, f = 0, h = 16, item = TM(39) }, -- TM39 on the old cut shelf
    },
    obstacles = {
      { id = "rh1_r1_lore", kind = "sign", x = 116, y = 0, z = -132, piece = "legends.standing_stone", scale = 0.55, look = "roadhm1.r1_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r1_stardust", x = 76, z = -66, item = 108, n = 2, hidden = true } },
    zones = { { id = "rh1_r1_wild", x = 96, z = -96, w = 76, d = 76, table = "roadhm1.r1_cellar", rate = 0.12 } },
    landmarks = { { "original3.ruin_column", -128, -40, 0, 1.0 }, { "desert.rock_arch", 98, -150, 0, 0.55, solid = false } },
  },
  -- R2 THE WASH ROAD: OLD WASH CISTERN - a flooded outer cistern of Phenac's waterworks (SURF across; a fissure alcove)
  ["plus:r2_rh_cistern"] = {
    title = "OLD WASH CISTERN", road = "plus:road_r2", gate = "rh1_r2_mouth", donor = "plus:r2_grotto", look = "wet", seed = 42,
    shape = { chambers = { { 0, 126, 70 }, { 0, -140, 74 }, { -98, 28, 60 } },
      paths = { { pts = { { 0, 120 }, { 0, -120 } }, w = 50 }, { pts = { { -20, 118 }, { -80, 104 }, { -108, 70 } }, w = 48 },
        { pts = { { 50, 96 }, { 104, 62 }, { 124, 4 } }, w = 30 } }, -- roadhm2: the east overflow bay (a narrow side cut to a nook)
      nooks = { { 64, 150, 28 }, { 86, -150, 30 }, { -80, -150, 26 }, { -140, 60, 22 }, { 60, 100, 24 }, { 110, 120, 20 }, { -110, -120, 22 },
        { 126, -8, 22 } }, -- roadhm2
      pillars = { { -44, 124, 8 }, { -30, -170, 8 } } },
    sites = {
      { id = "rh1_r2_fissure", kind = "fissure", x = -100, z = 14, f = 0, item = 110 }, -- NUGGET in the sealed alcove
    },
    obstacles = {
      { id = "rh1_r2_pool", kind = "water", x = 0, y = 0, z = -16, r = 50, chan = { 30, 40 }, wild = "roadhm1.r2_cistern", rate = 0.08 },
      { id = "rh1_r2_lore", kind = "sign", x = 46, y = 0, z = 150, piece = "legends.sighting_stone", scale = 0.5, look = "roadhm1.r2_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r2_stone", x = 30, z = -154, item = 97 }, { id = "rh1_r2_pearl", x = -40, z = -124, item = 107, hidden = true } }, -- WATER STONE, BIG PEARL (far shore)
    landmarks = { { "original3.ruin_column", 56, -118, 0, 1.0 }, { "original3.ruin_column", -66, -118, 20, 0.9 } },
  },
  -- R3 THE DUST ROAD: EMBER KILN GROTTO - an old potters' kiln cut into the canyon wall, dark (FLASH), two braziers (FIRE)
  ["plus:r3_rh_kiln"] = {
    title = "EMBER KILN GROTTO", road = "plus:road_r3", gate = "rh1_r3_gate", donor = "plus:r3_hollow", look = "canyon", seed = 43,
    dark = { radius = 22, flash = 300, pools = {
      { id = "rh1_r3_pool_a", x = -52, z = -58, r = 42, off = true }, { id = "rh1_r3_pool_b", x = 52, z = -58, r = 42, off = true },
      { id = "rh1_r3_pool_k", x = 0, z = -164, r = 56, when = { all = { { flag = "roadhm1.r3_brazier_a" }, { flag = "roadhm1.r3_brazier_b" } } } } } },
    shape = { chambers = { { 0, 128, 68 }, { 0, -30, 82 }, { 0, -166, 52 } },
      paths = { { pts = { { 0, 130 }, { 0, -30 } }, w = 58 }, { pts = { { 0, -40 }, { 0, -160 } }, w = 40 },
        { pts = { { 56, 96 }, { 110, 70 }, { 132, 16 } }, w = 30 }, { pts = { { -56, 100 }, { -112, 84 }, { -132, 30 } }, w = 30 } }, -- roadhm2: two clay-pit side cuts
      nooks = { { 70, 150, 28 }, { -60, 40, 26 }, { -70, -40, 26 }, { 84, -6, 22 }, { 40, -190, 22 }, { -60, 140, 24 },
        { 134, 4, 22 }, { -134, 18, 22 } }, -- roadhm2
      pillars = { { -24, 10, 9 }, { 20, 60, 8 } }, jag = 9 },
    obstacles = {
      { id = "rh1_r3_brazier_a", kind = "type", thing = "brazier", x = -56, y = 0, z = -62, f = 0, flag = "roadhm1.r3_brazier_a", lend = false,
        look = "roadhm1.r3_brazier_look", act = { lights = { "rh1_r3_pool_a" } } },
      { id = "rh1_r3_brazier_b", kind = "type", thing = "brazier", x = 56, y = 0, z = -62, f = 0, flag = "roadhm1.r3_brazier_b", lend = false,
        look = "roadhm1.r3_brazier_look", act = { lights = { "rh1_r3_pool_b" } } },
      { id = "rh1_r3_kiln_door", kind = "gate", x = 0, y = 0, z = -110, w = 52, d = 10, piece = "legends.crag_wall", scale = 0.5,
        when = { all = { { flag = "roadhm1.r3_brazier_a" }, { flag = "roadhm1.r3_brazier_b" } } }, look = "roadhm1.kiln_door_look" },
      { id = "rh1_r3_lore", kind = "sign", x = -34, y = 0, z = -186, piece = "legends.standing_stone", scale = 0.5, look = "roadhm1.r3_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r3_tm", x = 26, z = -176, item = TM(35) }, { id = "rh1_r3_stone", x = -20, z = -150, item = 95 } }, -- TM35, FIRE STONE
    npcs = { { id = "rh1_r3_holt", char = 23, x = 60, y = 0, z = -10, f = 270, trainer = "roadhm1.r3_holt", sight = 40, name = "roadhm1.r3_holt_name", optional = true } },
    landmarks = { { "desert.hoodoo_pair", -64, 10, 0, 0.45 }, { "desert.rock_pair_tall", 72, -24, 90, 0.8 } },
  },
  -- R4 THE MINE ROAD: SEALED ADIT - a closed mine drift; the lower drift's chasm takes two loads of spoil (STRENGTH x2)
  ["plus:r4_rh_adit"] = {
    title = "SEALED ADIT", road = "plus:road_r4", gate = "rh1_r4_gate", donor = "plus:r3_hollow", look = "mine", seed = 44,
    shape = { chambers = { { 0, 128, 70 }, { 0, 20, 62 }, { 0, -150, 66 } },
      paths = { { pts = { { 0, 130 }, { 0, -60 } }, w = 70 } },
      nooks = { { -60, 60, 28 }, { 70, 0, 28 } },
      pillars = { { 24, 54, 8 } } },
    sites = {
      { id = "rh1_r4_chasm", kind = "chasm", x = 0, z = -96, f = 0, item = TM(23), crackLook = "str34.chasm_look" }, -- TM23 past the chasm
    },
    obstacles = {
      { id = "rh1_r4_board", kind = "sign", x = 44, y = 0, z = 40, piece = "original3.village_sign", scale = 0.8, look = "roadhm1.r4_board", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r4_nugget", x = -60, z = 64, item = 110, hidden = true } },
    landmarks = { { "desert.rock_pair_tall", -52, 16, 0, 0.8 }, { "pyrite.crate_stack_a", -40, 104, 20, 0.6 } },
  },
  -- R5 THE VALLEY ROAD: FERNWATER SPRING - a spring cave under the valley; SURF to the far shore, ROCK CLIMB (post-credits)
  ["plus:r5_rh_spring"] = {
    title = "FERNWATER SPRING", road = "plus:road_r5", gate = "rh1_r5_mouth", donor = "plus:r5_bankcave", look = "green", seed = 45,
    shape = { chambers = { { 0, 126, 70 }, { 0, -150, 78 }, { 90, 40, 52 } },
      paths = { { pts = { { 0, 120 }, { 0, -130 } }, w = 50 }, { pts = { { 20, 110 }, { 90, 40 } }, w = 44 },
        { pts = { { -50, 104 }, { -108, 62 }, { -122, 6 } }, w = 30 }, { pts = { { 100, 10 }, { 124, -34 }, { 112, -74 } }, w = 28 } }, -- roadhm2: seep bays
      nooks = { { -74, 90, 28 }, { -80, -150, 26 }, { 80, -170, 24 }, { 130, 60, 22 }, { -60, 170, 22 }, { -90, -110, 22 },
        { -120, -6, 22 }, { 108, -84, 20 } }, -- roadhm2
      pillars = { { -20, 104, 8 }, { -40, -150, 8 }, { 40, 150, 7 } } },
    levels = { { -40, -222, 40, -186, 30 } },
    obstacles = {
      { id = "rh1_r5_pool", kind = "water", x = 0, y = 0, z = -22, r = 50, chan = { 30, 40 }, wild = "roadhm1.r5_spring", rate = 0.08 },
      { id = "rh1_r5_climb", kind = "climb", x = 0, y = 0, z = -186, f = 0, w = 30, h = 30, d = 22, look = "roadhm1.climb_look" },
      { id = "rh1_r5_lore", kind = "sign", x = 96, y = 0, z = 20, piece = "relic_forest.rock_moss_a", scale = 0.35, look = "roadhm1.r5_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r5_stone", x = 50, z = -150, item = 98 }, { id = "rh1_r5_ppmax", x = 0, z = -206, y = 30, item = 71 } }, -- LEAF STONE (far shore), PP MAX (ledge)
    landmarks = { { "relic_forest.root_arch_grass", -70, -150, 0, 0.6, solid = false }, { "relic_forest.hollow_log", 108, 60, 30, 0.6 } },
  },
  -- R6 THE LAB TRACK: SURVEY BUNKER - the salt survey's sealed stores (STRENGTH onto a plate; ELECTRIC runs the dynamo)
  ["plus:r6_rh_bunker"] = {
    title = "SURVEY BUNKER", road = "plus:road_r6", gate = "rh1_r6_gate", donor = "plus:r6_shaft", look = "salt", seed = 46,
    shape = { chambers = { { 0, 126, 70 }, { 0, -34, 78 }, { -112, -170, 44 }, { 112, -170, 44 } },
      paths = { { pts = { { 0, 130 }, { 0, -40 } }, w = 60 }, { pts = { { -40, -90 }, { -40, -150 }, { -110, -170 } }, w = 40 },
        { pts = { { 40, -90 }, { 40, -150 }, { 110, -170 } }, w = 40 },
        { pts = { { 56, 98 }, { 118, 72 }, { 138, 22 } }, w = 30 }, { pts = { { -56, 104 }, { -116, 84 }, { -136, 34 } }, w = 30 } }, -- roadhm2: two store bays
      nooks = { { 66, 150, 26 }, { -80, 10, 26 }, { 84, -10, 22 }, { -150, -140, 20 }, { 150, -140, 20 }, { -60, 160, 22 },
        { 138, 10, 20 }, { -136, 22, 20 } }, -- roadhm2
      pillars = { { -22, 30, 9 }, { 40, 90, 7 } }, jag = 9 },
    sites = {
      { id = "rh1_r6_plate", kind = "raw", keepBox = { -20, -90, 80, 60 }, start = { 30, 30 }, window = { -150, -200, 80, 60 }, goal = { -110, -168 },
        obstacles = { { id = "rh1_r6_boulder", kind = "boulder", x = 30, y = 0, z = -10, look = "str34.boulder_look" } } },
    },
    obstacles = {
      { id = "rh1_r6_switch", kind = "switch", x = 30, y = 0, z = -58, opens = "rh1_r6_shutter_a", flag = "roadhm1.r6_plate" },
      { id = "rh1_r6_shutter_a", kind = "gate", x = -40, y = 0, z = -118, w = 52, d = 8, piece = "interiors.shutter", flag = "roadhm1.r6_plate", look = "roadhm1.r6_shutter_look" },
      { id = "rh1_r6_dynamo", kind = "type", thing = "generator", x = 66, y = 0, z = -44, f = 270, flag = "roadhm1.r6_power", lend = false, opens = "rh1_r6_shutter_b",
        look = "roadhm1.r6_dynamo_look" },
      { id = "rh1_r6_shutter_b", kind = "gate", x = 40, y = 0, z = -118, w = 52, d = 8, piece = "interiors.shutter", flag = "roadhm1.r6_power", look = "roadhm1.r6_shutter_b_look" },
      { id = "rh1_r6_log", kind = "sign", x = -40, y = 0, z = 80, piece = "original3.village_sign", scale = 0.8, look = "roadhm1.r6_log", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r6_tm", x = -118, z = -176, item = TM(24) }, { id = "rh1_r6_stone", x = 118, z = -176, item = 96 } }, -- TM24, THUNDER STONE
    zones = { { id = "rh1_r6_wild", x = 0, z = -34, w = 100, d = 90, table = "roadhm1.r6_bunker", rate = 0.1 } },
    landmarks = { { "cipher_lab.machine_pipes", -66, -20, 90, 0.6 }, { "cipher_lab.steel_cylinders", -50, 20, 0, 0.6 } },
  },
  -- R8 THE TOWER ROAD: OLD TOLL VAULT - the walled-up coffers of the old toll (a fissure and a broken stair: STRENGTH)
  ["plus:r8_rh_vault"] = {
    title = "OLD TOLL VAULT", road = "plus:road_r8", gate = "rh1_r8_gate", donor = "plus:r2_grotto", look = "vault", seed = 48,
    shape = { chambers = { { 0, 128, 70 }, { 0, -30, 88 } },
      paths = { { pts = { { 0, 130 }, { 0, -40 } }, w = 64 } },
      nooks = { { 70, 150, 26 }, { -70, 150, 26 } },
      pillars = { { -28, 0, 10 }, { 30, -6, 9 } } },
    sites = {
      { id = "rh1_r8_fissure", kind = "fissure", x = -62, z = -104, f = 0, item = 68 },        -- RARE CANDY in the walled coffer
      { id = "rh1_r8_ledge", kind = "ledge", x = 62, z = -126, f = 0, h = 16, item = 25 },      -- MAX REVIVE on the counting shelf
    },
    obstacles = {
      { id = "rh1_r8_lore", kind = "sign", x = 0, y = 0, z = -112, piece = "legends.standing_stone", scale = 0.5, look = "roadhm1.r8_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_r8_nugget", x = 70, z = 150, item = 110, hidden = true } },
    npcs = { { id = "rh1_r8_roan", char = 16, x = -56, y = 0, z = 20, f = 90, trainer = "roadhm1.r8_roan", sight = 50, name = "roadhm1.r8_roan_name", optional = true } },
    landmarks = { { "original3.ruin_column", -84, -30, 0, 1.0 }, { "original3.ruin_column", 84, -30, 0, 1.0 } },
  },
  -- R9 THE CANYON ROAD: SNAGEM STASH - a gang cache in the canyon wall; a tunnel out to the Dust Road (a SHORTCUT to R3)
  ["plus:r9_rh_stash"] = {
    title = "SNAGEM STASH", road = "plus:road_r9", gate = "rh1_r9_gate", donor = "plus:r9_slot", look = "canyon", seed = 49,
    entries2 = { { 126, 0, -176, 180 } }, -- 2: in from R3's tunnel end (facing into the stash)
    shape = { chambers = { { 0, 128, 70 }, { -20, -30, 80 }, { 120, -168, 40 } },
      paths = { { pts = { { 0, 130 }, { -20, -40 } }, w = 60 }, { pts = { { 40, -40 }, { 96, -96 }, { 124, -150 }, { 126, -222 } }, w = 38 } },
      nooks = { { 64, 160, 26 } } },
    sites = {
      { id = "rh1_r9_pocket", kind = "pocket", x = -78, z = -92, f = 0, item = 110, n = 3 }, -- NUGGET x3 behind the jammed boulder
      { id = "rh1_r9_neck", kind = "raw", nokeep = true, start = { 40, -30 }, window = { 40, -140, 150, -40 }, goal = { 124, -160 },
        blocks = { { 60, -112, 86, -90 }, { 106, -112, 136, -90 } } },
    },
    obstacles = {
      { id = "rh1_r9_tunnel_rock", kind = "crack", x = 96, y = 0, z = -101, f = 0, flag = "roadhm1.r9_tunnel", when = { flag = "roadhm1.r9_tunnel", is = false },
        look = "roadhm1.tunnel_crack_look" },
      { id = "rh1_r9_note", kind = "sign", x = -40, y = 0, z = 40, piece = "pyrite.crates_low", scale = 0.6, --[[ rpol1: was the Outskirt weathered crate (b) - a pale flat box in the room ]] look = "roadhm1.r9_note", uxHint = { icon = "clue" } },
    },
    doors2 = { { id = "rh1_r9_to_r3", x = 126, y = 0, z = -210, r = 12, gate = "rh1_r3_tunnel" } }, -- the tunnel out to R3 (THE DUST ROAD)
    mouths = { { x0 = 112, x1 = 140, y = 0, h = 26, z = -220, depth = 20 } },
    finds = { { id = "rh1_r9_ultra", x = 20, z = 70, item = 2, n = 3, hidden = true } },
    landmarks = { { "pyrite.crate_stack_a", -70, 30, 20, 0.6 }, { "desert.rock_pair_tall", -90, 0, 0, 0.8 } },
  },
  -- R15 THE FROSTLINE ROAD: RIME HOLLOW - the ice-cutters' store, pitch dark (FLASH), a broken stair (STRENGTH)
  ["plus:ice_rh_hollow"] = {
    title = "RIME HOLLOW", road = "plus:ice_road", gate = "rh1_ice_gate", donor = "plus:ice_cave1", look = "ice", seed = 50,
    dark = { radius = 24, flash = 300 },
    shape = { chambers = { { 0, 128, 70 }, { 0, -60, 84 }, { -100, 40, 44 } },
      paths = { { pts = { { 0, 130 }, { 0, -60 } }, w = 60 }, { pts = { { -20, 110 }, { -100, 40 } }, w = 44 } },
      nooks = { { 66, 150, 26 }, { 70, -20, 26 }, { 90, -60, 24 }, { -90, -110, 22 } },
      pillars = { { -60, -20, 8 } }, jag = 9 },
    sites = {
      { id = "rh1_ice_ledge", kind = "ledge", x = 0, z = -126, f = 0, h = 16, item = TM(13) }, -- TM13 on the cutters' shelf
    },
    obstacles = {
      { id = "rh1_ice_lore", kind = "sign", x = -104, y = 0, z = 26, piece = "legends.standing_stone", scale = 0.5, look = "roadhm1.ice_lore", uxHint = { icon = "clue" } },
    },
    finds = { { id = "rh1_ice_candy", x = 66, z = 150, item = 68, hidden = true } },
    zones = { { id = "rh1_ice_wild", x = 0, z = -40, w = 110, d = 90, table = "roadhm1.ice_hollow", rate = 0.1 } },
    landmarks = { { "legends.crystal_cluster", 70, -90, 0, 0.6 }, { "legends.crystal_cluster", -70, -96, 40, 0.5 } },
  },
}

-- ---- the survey: one row per HM site (the journal's ROAD SECRETS) -------------------------------------------------
-- done = the + flag that says it is found (a broken gate, a solved puzzle, a reward taken: roads2._find_<id>)
local function F(id) return "roads2._find_" .. id end
M.SITES = {
  { id = "rh1_r1_gate", road = "R1", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r1_gate", hint = "a cracked boulder in the wash bank, cool air behind it", reward = "SANDCUT CELLAR (hidden cave, rare wild zone, a tablet)" },
  { id = "rh1_r1_ledge", road = "R1", hm = "strength", stage = 2, done = F("rh1_r1_ledge_find"), hint = "a shelf whose cut steps broke away, a boulder with grit marks", reward = "TM39" },
  { id = "rh1_r1_glint", road = "R1", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r1_glint", hint = "a split boulder with a glint in its seam", reward = "STAR PIECE" },
  { id = "rh1_r2_surf", road = "R2", hm = "surf", stage = 4, done = F("rh1_r2_stone"), hint = "a worn path that ends at a cave mouth; a flooded cistern with a far shore", reward = "WATER STONE, BIG PEARL, a rare water table" },
  { id = "rh1_r2_fissure", road = "R2", hm = "strength", stage = 2, done = F("rh1_r2_fissure_find"), hint = "a split floor before a sealed alcove", reward = "NUGGET" },
  { id = "rh1_r3_gate", road = "R3", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r3_gate", hint = "a cracked boulder at the foot of the canyon wall", reward = "EMBER KILN GROTTO (dark: FLASH; a hidden trainer)" },
  { id = "rh1_r3_kiln", road = "R3", hm = "flash", stage = 3, type = "FIRE", done = F("rh1_r3_tm"), hint = "two cold braziers, a slab ringed with soot", reward = "TM35, FIRE STONE" },
  { id = "rh1_r4_gate", road = "R4", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r4_gate", hint = "a cracked boulder over an old adit", reward = "SEALED ADIT" },
  { id = "rh1_r4_chasm", road = "R4", hm = "strength", stage = 2, done = F("rh1_r4_chasm_find"), hint = "a chasm two strides across, two loose boulders", reward = "TM23" },
  { id = "rh1_r5_surf", road = "R5", hm = "surf", stage = 4, done = F("rh1_r5_stone"), hint = "a fern-hung mouth where a path ends; a spring with a far shore", reward = "LEAF STONE, a rare water table" },
  { id = "rh1_r5_climb", road = "R5", hm = "rock_climb", stage = 5, done = F("rh1_r5_ppmax"), hint = "worn handholds up the back wall", reward = "PP MAX (after the credits)" },
  { id = "rh1_r6_gate", road = "R6", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r6_gate", hint = "a cracked boulder against a buried bunker", reward = "SURVEY BUNKER (rare wild zone)" },
  { id = "rh1_r6_plate", road = "R6", hm = "strength", stage = 2, done = "roadhm1.r6_plate", hint = "a pressure plate and a boulder; a rusted shutter", reward = "TM24" },
  { id = "rh1_r6_dynamo", road = "R6", hm = nil, stage = 1, type = "ELECTRIC", done = "roadhm1.r6_power", hint = "a dry dynamo cabled to a shutter", reward = "THUNDER STONE" },
  { id = "rh1_r8_gate", road = "R8", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r8_gate", hint = "a cracked boulder below the highway's shoulder", reward = "OLD TOLL VAULT (a hidden trainer)" },
  { id = "rh1_r8_fissure", road = "R8", hm = "strength", stage = 2, done = F("rh1_r8_fissure_find"), hint = "a split floor before a walled coffer", reward = "RARE CANDY" },
  { id = "rh1_r8_ledge", road = "R8", hm = "strength", stage = 2, done = F("rh1_r8_ledge_find"), hint = "a counting shelf whose stair broke away", reward = "MAX REVIVE" },
  { id = "rh1_r9_gate", road = "R9", hm = "rock_smash", stage = 1, done = "roadhm1.rh1_r9_gate", hint = "a cracked boulder at the canyon wall's foot", reward = "SNAGEM STASH" },
  { id = "rh1_r9_pocket", road = "R9", hm = "strength", stage = 2, done = F("rh1_r9_pocket_find"), hint = "a boulder jammed in a rubble pocket's mouth", reward = "NUGGET x3" },
  { id = "rh1_r9_tunnel", road = "R9", hm = "rock_smash", stage = 1, done = "roadhm1.r9_tunnel", hint = "a draught through cracked rubble", reward = "the tunnel out to R3 (a shortcut)" },
  { id = "rh1_ice_gate", road = "R15", hm = nil, stage = 1, type = "FIRE", done = "roadhm1.rh1_ice_gate", hint = "hard-packed snow drifted against a dark gap", reward = "RIME HOLLOW (dark: FLASH; a rare wild zone)" },
  { id = "rh1_ice_ledge", road = "R15", hm = "strength", stage = 3, done = F("rh1_ice_ledge_find"), hint = "a cutters' shelf in the dark, its stair broken", reward = "TM13" },
}
M.ROAD_ORDER = { "R1", "R2", "R3", "R4", "R5", "R6", "R8", "R9", "R15" }
M.ROAD_SHORT = { R1 = "R1 LONG ROAD", R2 = "R2 WASH ROAD", R3 = "R3 DUST ROAD", R4 = "R4 MINE ROAD", R5 = "R5 VALLEY ROAD", R6 = "R6 LAB TRACK",
  R8 = "R8 TOWER ROAD", R9 = "R9 CANYON ROAD", R15 = "R15 FROSTLINE" }
M.ROAD_TITLE = { R1 = "R1 THE LONG ROAD", R2 = "R2 THE WASH ROAD", R3 = "R3 THE DUST ROAD", R4 = "R4 THE MINE ROAD", R5 = "R5 THE VALLEY ROAD",
  R6 = "R6 THE LAB TRACK", R8 = "R8 THE TOWER ROAD", R9 = "R9 THE CANYON ROAD", R15 = "R15 THE FROSTLINE ROAD" }

return M
