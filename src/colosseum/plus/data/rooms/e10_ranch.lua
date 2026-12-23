-- COLOSSEUM+ LEGENDS round 17 room "plus:e10_ranch": THE FOUNDING - about sixty years ago, the frontier oasis where PHENAC
-- is being laid out and PYRITE's first shaft has just opened (COLOSSEUM_PLUS.md 3.6 Era 2, 9 #21; chapter E10 "Echoes of
-- Orre"). Reached only when CELEBI's flash slips forward out of the GREEN AGE (quests/e10.lua); CELEBI waits where it set Wes
-- and Rui down and takes them on (the glimpse ahead) and home. A NEW outdoor layout (hm/HmGround `canyon`, shaped by
-- legends/LegendShape: the arrival flat, the oasis with the dig round it, the ranch and its corrals, the raised rocky shelf of
-- the first shaft with its ramp) ASSEMBLED BY REFERENCE: Phenac's sand and Pyrite's red rock and dirt; Phenac's palms and
-- fountain-less plinths, the building kits' shells, Pyrite's crates / barrels / pipes, Outskirt's fences / wagon wheels /
-- drums, the desert's rocks, the library's dry grass / cacti / tents / campfires / workbenches, round 17's originals (the
-- FIRST PUMP, the wind pump, scaffolding, half-built adobe, hay, troughs, a covered wagon, the headframe) and the disc's
-- TAUROS / PONYTA / MAREEP (battle models by reference, plus/lava/LavaField captives) in the corrals. No disc geometry is
-- copied. THE ERA'S LOOK: a warm gold sky and sepia grade (the GREEN AGE is green and blue, the ridge is night).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local PUMP_ON = { flag = "e10.valve" }
local PUMP_OFF = { flag = "e10.valve", is = false }
local MARKED = { flag = "sq59.marked" }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e10_ranch",
  base = "M1_houseA_1F",
  title = "THE FOUNDING",
  -- 1 = where CELEBI set Wes and Rui down (south)
  entries = { { 0, 0, 200, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -250, z0 = -270, x1 = 250, z1 = 260,
    camCut = { h = 12 },
    blocks = { { -250, 242, 250, 260 } },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 200, 160, 120 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 210, 150, 110 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 240 }, { 0, 160 }, { -10, 60 }, { -20, -40 }, { -10, -140 }, { 40, -170 }, { 100, -175 } }, w = 18, lift = 1.0, tint = { 176, 130, 92 } },
        { pts = { { -10, 40 }, { -120, 30 }, { -190, 0 }, { -200, -110 } }, w = 16, lift = 1.0, tint = { 180, 136, 96 } },
        { pts = { { -10, 60 }, { 100, 80 }, { 180, 50 }, { 196, -50 } }, w = 16, lift = 1.0, tint = { 180, 136, 96 } },
      },
      relief = { seed = 171, noise = { amp = 2.2, scale = 50 }, trails = 1.0,
        mounds = { { -200, 180, 50, 40, 8, 0 }, { 200, 200, 46, 40, 9, 0 }, { -200, -220, 44, 40, 8, 0 }, { 60, -230, 40, 26, 6, 0 } },
        flat = { { 0, 200, 30 }, { -70, -10, 70 }, { 160, 70, 60 }, { 175, -195, 46 } },
        shore = { { water = "oasis", band = 16, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 } },
        shade = { k = 0.35 } } },
    clear = { 0.94, 0.78, 0.52 },
    light = { amb = { 0.7, 0.6, 0.48 }, inf = { { 0.4, 0.85, 0.3, 1.0, 0.88, 0.66 } } },
    terrain = { surfaces = { rock = ROCK, sand = SAND, earth = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.96, 0.82, 0.6, 0.08 } },
  legendShow = { species = 251, x = 40, y = 16, z = 176, f = 0, h = 8, bob = 3 },   -- CELEBI waits where it set them down
  look = {
    decals = {
      -- the dig's trodden ground, mortar spills, the corrals' churned earth, the oasis' damp ring
      { -120, 40, 120, 80, 0, kind = "blot", c = { 150, 110, 76 }, a = 0.45 }, { -170, -60, 70, 60, 30, kind = "blot", c = { 190, 170, 150 }, a = 0.35 },
      { 160, 70, 110, 90, 0, kind = "blot", c = { 120, 86, 58 }, a = 0.5 }, { 170, 100, 60, 50, 0, kind = "cracks", c = { 100, 74, 50 }, a = 0.35 },
      { -70, -10, 130, 120, 0, kind = "blot", c = { 120, 110, 70 }, a = 0.35 },
      { 175, -195, 90, 80, 0, kind = "blot", c = { 70, 58, 50 }, a = 0.5 }, { 170, -170, 50, 30, 20, kind = "cracks", c = { 50, 40, 34 }, a = 0.4 },
      { 10, -30, 40, 30, 0, kind = "blot", c = { 70, 60, 50 }, a = 0.4 },
      -- trodden dust (lua17/dress17.lua)
      { -129, 102, 51, 42, 338, kind = "blot", c = { 150, 112, 76 }, a = 0.31 },
      { 6, -217, 51, 42, 29, kind = "blot", c = { 150, 112, 76 }, a = 0.30 },
      { 180, -138, 50, 41, 231, kind = "blot", c = { 150, 112, 76 }, a = 0.27 },
      { 121, -198, 32, 39, 259, kind = "blot", c = { 150, 112, 76 }, a = 0.35 },
      { 22, -17, 38, 25, 181, kind = "blot", c = { 150, 112, 76 }, a = 0.39 },
      { 85, -72, 30, 31, 298, kind = "blot", c = { 150, 112, 76 }, a = 0.37 },
      { 86, 120, 50, 28, 212, kind = "blot", c = { 150, 112, 76 }, a = 0.39 },
      { -41, -97, 50, 31, 198, kind = "blot", c = { 150, 112, 76 }, a = 0.39 },
      { -7, -69, 40, 30, 349, kind = "blot", c = { 150, 112, 76 }, a = 0.33 },
      { 92, -85, 57, 37, 22, kind = "blot", c = { 150, 112, 76 }, a = 0.29 },
      { 169, -49, 37, 24, 298, kind = "blot", c = { 150, 112, 76 }, a = 0.34 },
      { -64, 186, 33, 25, 296, kind = "blot", c = { 150, 112, 76 }, a = 0.36 },
      { -57, -6, 39, 33, 277, kind = "blot", c = { 150, 112, 76 }, a = 0.29 },
      { 95, -204, 59, 43, 91, kind = "blot", c = { 150, 112, 76 }, a = 0.25 },
      { -176, 7, 37, 43, 15, kind = "blot", c = { 150, 112, 76 }, a = 0.38 },
      { 63, 224, 49, 33, 149, kind = "blot", c = { 150, 112, 76 }, a = 0.34 },
      { 74, 146, 38, 25, 31, kind = "blot", c = { 150, 112, 76 }, a = 0.33 },
      { 140, 159, 33, 33, 317, kind = "blot", c = { 150, 112, 76 }, a = 0.37 },
    },
    pools = { { -70, -10, 70, c = { 0.6, 0.85, 0.7 }, a = 0.12 }, { 12, -22, 24, c = { 1.0, 0.8, 0.5 }, a = 0.2 } },
    dust = { rate = 26, x0 = -250, z0 = -270, x1 = 250, z1 = 260, h = 50, c = { 1.0, 0.86, 0.62 }, a = 0.55, wind = 1.6 },
    birds = { { 0, 0, 260, 280, n = 4, speed = 0.2, c = { 80, 60, 40 } } },
    flags = { { -60, 120, 70, w = 16, h = 7, f = 0, c = { 190, 60, 50 }, c2 = { 230, 210, 170 }, wind = 1.3 } },   -- the town-to-be's survey flag
    grade = { 1.06, 0.96, 0.8, 0.06, vignette = 0.3 },
  },
  lava = {
    ns = "e10",
    -- the ranch's POKeMON in the corrals (the disc's battle models by reference; scenery)
    captives = {
      { id = "tauros", species = 128, x = 150, z = 96, y = 0, f = 250, mh = 20 },
      { id = "ponyta", species = 77, x = 196, z = 76, y = 0, f = 200, mh = 18 },
      { id = "mareep", species = 179, x = 130, z = 54, y = 0, f = 160, mh = 10 },
    },
  },
  obstacles = {
    -- THE OASIS (real water): the reason the town will stand here
    { id = "oasis", shape = { seed = 7, lobes = { 2, 3, 5 }, amp = 0.2, cove = { 300, 0.25, 40 } }, kind = "water", x = -80, y = 0, z = -20, r = 52 }, -- polishD
    { id = "survey_sign", kind = "sign", x = 70, y = 0, z = 110, f = 0, look = "e10.sign_survey", piece = "original3.village_sign" },
    { id = "mine_sign", kind = "sign", x = 96, y = 0, z = -150, f = 0, look = "e10.sign_mine", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e10_orval", char = 12, x = 26, y = 2.7, z = -56, f = 270, talk = "e10.talk_orval", name = "e10.orval_name" }, -- polishD
    { id = "e10_dessa", char = 49, x = -130, y = 0, z = 90, f = 90, talk = "e10.talk_dessa", name = "e10.dessa_name" },
    { id = "e10_hank", char = 48, x = 110, y = 0, z = 30, f = 0, trainer = "e10.hank", sight = 40, name = "e10.hank_name" },
    { id = "e10_lupe", char = 14, x = -110, y = 0, z = 150, f = 90, trainer = "e10.lupe", sight = 40, name = "e10.lupe_name" },
    { id = "e10_gage", char = 12, x = 150, y = 10, z = -176, f = 0, trainer = "e10.gage", sight = 30, name = "e10.gage_name" },
  },
  triggers = {
    { id = "e10_ranch_arrive", x = 0, y = 0, z = 186, w = 40, d = 12, script = "e10.ranch_arrive" },
    { id = "e10_ranch_go", x = 40, y = 0, z = 160, w = 14, d = 10, script = "e10.ranch_go", uxHint = "light" },
    { id = "e10_ranch_aid", x = -40, y = 0, z = 140, w = 12, d = 10, script = "e10.ranch_aid", uxHint = "heal" },
    -- THE FIRST PUMP's three valves on the pipe run (the order is on ORVAL's chalk board)
    { id = "e10_valve_a", x = 46, y = 0, z = -14, w = 10, d = 10, script = "e10.valve_a", uxHint = { icon = "gear", spent = PUMP_ON } },
    { id = "e10_valve_b", x = 74, y = 0, z = -40, w = 10, d = 10, script = "e10.valve_b", uxHint = { icon = "gear", spent = PUMP_ON } },
    { id = "e10_valve_c", x = 58, y = 0, z = -76, w = 10, d = 10, script = "e10.valve_c", uxHint = { icon = "gear", spent = PUMP_ON } },
    { id = "e10_board", x = 2, y = 0, z = -78, w = 12, d = 8, script = "e10.board", uxHint = "clue" },
    -- SQ59: the maker's plate on the pump's plinth
    { id = "sq59_plate", x = 0, y = 0, z = -8, w = 14, d = 8, script = "sq59.plate", when = PUMP_ON, uxHint = { icon = "hand", spent = MARKED } },
  },
  props = {
    -- THE FIRST PUMP at the oasis' east edge, its pipe run and the three valve stands; the chalk board; the water it lifts
    { id = "rn_pump", piece = "legends.first_pump", x = 0, y = 0, z = -22, f = 0, scale = 1.1 },
    { id = "rn_pipe1", piece = "pyrite.pipe_l", x = 30, y = 0, z = -20, f = 90, scale = 0.5, solid = false },
    { id = "rn_pipe2", piece = "pyrite.pipe_u", x = 62, y = 0, z = -28, f = 45, scale = 0.5, solid = false },
    { id = "rn_pipe3", piece = "pyrite.pipe_bend", x = 66, y = 0, z = -60, f = 0, scale = 0.5, solid = false },
    { id = "rn_valve_a", piece = "pyrite.grate_plate", x = 46, y = 0, z = -14, f = 0, scale = 0.4, solid = false },
    { id = "rn_valve_b", piece = "pyrite.grate_plate", x = 74, y = 0, z = -40, f = 0, scale = 0.4, solid = false },
    { id = "rn_valve_c", piece = "pyrite.grate_plate", x = 58, y = 0, z = -76, f = 0, scale = 0.4, solid = false },
    { id = "rn_board", piece = "original3.village_sign", x = 2, y = 0, z = -88, f = 0, scale = 0.8 },
    { id = "rn_bench", piece = "original3.workbench", x = 40, y = 0, z = -100, f = 0, scale = 0.7 },
    { id = "rn_trough", piece = "legends.trough", x = 26, y = 0, z = 8, f = 0, scale = 1.0 },
    { id = "rn_spout", piece = "original.fog_vent", x = 0, y = 4, z = -34, f = 0, scale = 0.4, solid = false, when = PUMP_ON },
    -- the oasis: palms, reeds, lily pads
    { id = "rn_palm1", piece = "phenac.palm", x = -140, y = 0, z = -50, f = 0, scale = 0.9 },
    { id = "rn_palm2", piece = "phenac.palm", x = -130, y = 0, z = 30, f = 60, scale = 1.0 },
    { id = "rn_palm3", piece = "phenac.palm", x = -30, y = 0, z = 34, f = 120, scale = 0.85 },
    { id = "rn_palm4", piece = "phenac.palm", x = -40, y = 0, z = -78, f = 200, scale = 0.95 },
    { id = "rn_palm5", piece = "original.palm_short", x = -100, y = 0, z = -86, f = 20, scale = 0.9 },
    { id = "rn_palm6", piece = "original.palm_short", x = -150, y = 0, z = 0, f = 80, scale = 0.8 },
    { id = "rn_reeds1", piece = "original.reeds", x = -120, y = 0, z = -60, f = 0, scale = 0.9, solid = false },
    { id = "rn_reeds2", piece = "original.reeds", x = -40, y = 0, z = 20, f = 90, scale = 0.8, solid = false },
    { id = "rn_lily", piece = "original.lily_pads", x = -80, y = 1, z = -30, f = 0, scale = 1.0, solid = false },
    -- THE DIG: Phenac's first walls going up round the oasis - half-built adobe, scaffolding, shells, the brick stacks
    { id = "dig_wall1", piece = "legends.adobe_wall", x = -170, y = 0, z = 60, f = 90, scale = 1.0 },
    { id = "dig_wall2", piece = "legends.adobe_wall", x = -120, y = 0, z = 110, f = 0, scale = 1.0 },
    { id = "dig_wall3", piece = "legends.adobe_wall", x = -210, y = 0, z = -60, f = 90, scale = 0.9 },
    { id = "dig_scaf1", piece = "legends.scaffold", x = -190, y = 0, z = 100, f = 30, scale = 1.0 },
    { id = "dig_scaf2", piece = "legends.scaffold", x = -200, y = 0, z = -140, f = 80, scale = 0.9 },
    { id = "dig_shell1", piece = "bk_phenac.shell_hut", x = -210, y = 0, z = 20, f = 90, scale = 0.8 },
    { id = "dig_shell2", piece = "bk_phenac.shell_house", x = -160, y = 0, z = -170, f = 0, scale = 0.8 },
    { id = "dig_found", piece = "bk_phenac.foundation", x = -60, y = 0, z = 100, f = 0, scale = 1.0, solid = false },
    { id = "dig_stairs", piece = "bk_phenac.stairs", x = -100, y = 0, z = 70, f = 0, scale = 0.8, solid = false },
    { id = "dig_bench", piece = "original3.workbench", x = -150, y = 0, z = 140, f = 0, scale = 0.7 },
    { id = "dig_tent1", piece = "original.camp_tent", x = -60, y = 0, z = 170, f = 20, scale = 0.9 },
    { id = "dig_tent2", piece = "original.camp_tent", x = -110, y = 0, z = 200, f = 340, scale = 0.8 },
    { id = "dig_fire", piece = "original.campfire", x = -80, y = 0, z = 150, f = 0, solid = false },
    { id = "dig_wagon", piece = "legends.wagon", x = -170, y = 0, z = 180, f = 60, scale = 1.0 },
    { id = "dig_crates", piece = "pyrite.crate_stack_a", x = -200, y = 0, z = 150, f = 0, scale = 0.6 },
    { id = "dig_barrels", piece = "pyrite.barrel_group", x = -140, y = 0, z = -110, f = 0, scale = 0.6 },
    { id = "dig_line", piece = "original3.laundry_line", x = -40, y = 0, z = 200, f = 0, scale = 0.8, solid = false },
    -- THE RANCH: corral fences, the wind pump, troughs, hay, the barn shell, a wagon, drums
    { id = "rn_fence1", piece = "outskirt.fence_run_a", x = 120, y = 0, z = 120, f = 0, scale = 0.8 },
    { id = "rn_fence2", piece = "outskirt.fence_run_b", x = 190, y = 0, z = 124, f = 0, scale = 0.8 },
    { id = "rn_fence3", piece = "outskirt.fence_run_a", x = 222, y = 0, z = 80, f = 90, scale = 0.8 },
    { id = "rn_fence4", piece = "outskirt.fence_corner", x = 226, y = 0, z = 122, f = 0, scale = 0.8 },
    { id = "rn_fence5", piece = "outskirt.fence_run_b", x = 100, y = 0, z = 70, f = 90, scale = 0.8 },
    { id = "rn_wind", piece = "legends.wind_pump", x = 210, y = 0, z = -20, f = 0, scale = 1.0 },
    { id = "rn_trough2", piece = "legends.trough", x = 170, y = 0, z = 60, f = 90, scale = 0.9 },
    { id = "rn_hay1", piece = "legends.hay_bales", x = 220, y = 0, z = 20, f = 0, scale = 1.0 },
    { id = "rn_hay2", piece = "legends.hay_bales", x = 140, y = 0, z = 150, f = 40, scale = 0.8 },
    { id = "rn_barn", piece = "bk_outskirt.shell_warehouse", x = 200, y = 0, z = 190, f = 0, scale = 0.7 },
    { id = "rn_wagon", piece = "legends.wagon", x = 90, y = 0, z = 170, f = 300, scale = 1.0 },
    { id = "rn_wheel", piece = "outskirt.wagon_wheel", x = 120, y = 0, z = 200, f = 0, scale = 0.7, solid = false },
    { id = "rn_drums", piece = "outskirt.drums_green_trio", x = 230, y = 0, z = -70, f = 0, scale = 0.6 },
    { id = "rn_crate", piece = "outskirt.crate_weathered_a", x = 160, y = 0, z = -40, f = 20, scale = 0.6 },
    -- PYRITE's FIRST SHAFT on the rocky shelf: the headframe, ore carts, the rails, lamps, a powder store
    { id = "mine_frame", piece = "legends.headframe", x = 190, y = 10, z = -214, f = 0, scale = 1.0 },
    { id = "mine_crates", piece = "pyrite.crates_low", x = 220, y = 10, z = -170, f = 0, scale = 0.6 },
    { id = "mine_barrel", piece = "pyrite.barrel_lying", x = 140, y = 10, z = -214, f = 30, scale = 0.6 },
    { id = "mine_lamp", piece = "original3.lantern_post", x = 132, y = 10, z = -170, f = 0, scale = 0.8 },
    { id = "mine_bench", piece = "original3.workbench", x = 214, y = 10, z = -150, f = 270, scale = 0.6 },
    { id = "mine_rock1", piece = "desert.rock_cluster", x = 230, y = 10, z = -230, f = 0, scale = 0.8 },
    { id = "mine_rock2", piece = "desert.boulder_c", x = 120, y = 10, z = -236, f = 0, scale = 0.7 },
    -- the arrival flat: CELEBI's rock, a cairn, dry scrub
    { id = "rn_cairn", piece = "desert.rock_stack", x = 64, y = 0, z = 196, f = 0, scale = 0.6 },
    { id = "rn_post", piece = "original3.lantern_post", x = -24, y = 0, z = 150, f = 0, scale = 0.8 },
    -- more frontier dressing (lua17/dress17.lua): scrub and dry grass, rocks, barrel cacti, the workers' clutter
    { id = "d17_1", piece = "original3.prickly_pear", x = -242, y = 0, z = -149, f = 344, scale = 1.12, solid = false }, -- legends17 frontier dressing
    { id = "d17_2", piece = "original3.dry_grass", x = -233, y = 0, z = -134, f = 40, scale = 0.82, solid = false }, -- legends17 frontier dressing
    { id = "d17_3", piece = "original.desert_shrub", x = -240, y = 0, z = -92, f = 187, scale = 0.78, solid = false }, -- legends17 frontier dressing
    { id = "d17_4", piece = "original3.dry_grass", x = -243, y = 0, z = -44, f = 211, scale = 0.98, solid = false }, -- legends17 frontier dressing
    { id = "d17_5", piece = "original3.dry_grass", x = -236, y = 0, z = 34, f = 212, scale = 0.98, solid = false }, -- legends17 frontier dressing
    { id = "d17_6", piece = "original3.dry_grass", x = -239, y = 0, z = 61, f = 41, scale = 0.77, solid = false }, -- legends17 frontier dressing
    { id = "d17_7", piece = "original3.dry_grass", x = -236, y = 0, z = 77, f = 165, scale = 0.78, solid = false }, -- legends17 frontier dressing
    { id = "d17_8", piece = "original.desert_shrub", x = -215, y = 0, z = -170, f = 262, scale = 1.07, solid = false }, -- legends17 frontier dressing
    { id = "d17_9", piece = "original.desert_shrub", x = -206, y = 0, z = -123, f = 41, scale = 0.80, solid = false }, -- legends17 frontier dressing
    { id = "d17_10", piece = "original3.dry_grass", x = -203, y = 0, z = 73, f = 45, scale = 0.71, solid = false }, -- legends17 frontier dressing
    { id = "d17_11", piece = "original3.prickly_pear", x = -190, y = 0, z = -123, f = 335, scale = 0.89, solid = false }, -- legends17 frontier dressing
    { id = "d17_12", piece = "original.desert_shrub", x = -175, y = 0, z = -25, f = 288, scale = 0.71, solid = false }, -- legends17 frontier dressing
    { id = "d17_13", piece = "original3.prickly_pear", x = -193, y = 0, z = 37, f = 175, scale = 1.18, solid = false }, -- legends17 frontier dressing
    { id = "d17_14", piece = "original3.prickly_pear", x = -192, y = 0, z = 59, f = 21, scale = 0.90, solid = false }, -- legends17 frontier dressing
    { id = "d17_15", piece = "original3.prickly_pear", x = -185, y = 0, z = 80, f = 337, scale = 0.74, solid = false }, -- legends17 frontier dressing
    { id = "d17_16", piece = "original3.dry_grass", x = -155, y = 0, z = -156, f = 71, scale = 1.02, solid = false }, -- legends17 frontier dressing
    { id = "d17_17", piece = "original3.dry_grass", x = -163, y = 0, z = -123, f = 175, scale = 0.75, solid = false }, -- legends17 frontier dressing
    { id = "d17_18", piece = "original.desert_shrub", x = -166, y = 0, z = -99, f = 138, scale = 0.99, solid = false }, -- legends17 frontier dressing
    { id = "d17_19", piece = "original3.dry_grass", x = -163, y = 0, z = 37, f = 270, scale = 1.02, solid = false }, -- legends17 frontier dressing
    { id = "d17_20", piece = "original3.dry_grass", x = -166, y = 0, z = 102, f = 68, scale = 0.87, solid = false }, -- legends17 frontier dressing
    { id = "d17_21", piece = "original.desert_shrub", x = -133, y = 0, z = -98, f = 167, scale = 0.82, solid = false }, -- legends17 frontier dressing
    { id = "d17_22", piece = "original3.dry_grass", x = -135, y = 0, z = -77, f = 296, scale = 0.85, solid = false }, -- legends17 frontier dressing
    { id = "d17_23", piece = "original3.dry_grass", x = -126, y = 0, z = 56, f = 124, scale = 0.92, solid = false }, -- legends17 frontier dressing
    { id = "d17_24", piece = "original.desert_shrub", x = -136, y = 0, z = 114, f = 359, scale = 0.90, solid = false }, -- legends17 frontier dressing
    { id = "d17_25", piece = "original3.dry_grass", x = -113, y = 0, z = -171, f = 92, scale = 1.08, solid = false }, -- legends17 frontier dressing
    { id = "d17_26", piece = "original.desert_shrub", x = -111, y = 0, z = -147, f = 85, scale = 0.78, solid = false }, -- legends17 frontier dressing
    { id = "d17_27", piece = "original.desert_shrub", x = -101, y = 0, z = -131, f = 300, scale = 1.15, solid = false }, -- legends17 frontier dressing
    { id = "d17_28", piece = "original3.dry_grass", x = -102, y = 0, z = 53, f = 106, scale = 1.10, solid = false }, -- legends17 frontier dressing
    { id = "d17_29", piece = "original3.dry_grass", x = -105, y = 0, z = 180, f = 299, scale = 1.04, solid = false }, -- legends17 frontier dressing
    { id = "d17_30", piece = "original3.prickly_pear", x = -84, y = 0, z = -158, f = 180, scale = 0.95, solid = false }, -- legends17 frontier dressing
    { id = "d17_31", piece = "original3.dry_grass", x = -72, y = 0, z = -125, f = 257, scale = 1.15, solid = false }, -- legends17 frontier dressing
    { id = "d17_32", piece = "original3.prickly_pear", x = -86, y = 0, z = 110, f = 118, scale = 0.90, solid = false }, -- legends17 frontier dressing
    { id = "d17_33", piece = "original3.dry_grass", x = -48, y = 0, z = -258, f = 75, scale = 0.80, solid = false }, -- legends17 frontier dressing
    { id = "d17_34", piece = "original3.prickly_pear", x = -63, y = 0, z = -210, f = 169, scale = 0.91, solid = false }, -- legends17 frontier dressing
    { id = "d17_35", piece = "original3.dry_grass", x = -60, y = 0, z = -73, f = 287, scale = 0.98, solid = false }, -- legends17 frontier dressing
    { id = "d17_36", piece = "original3.dry_grass", x = -48, y = 0, z = 63, f = 199, scale = 0.87, solid = false }, -- legends17 frontier dressing
    { id = "d17_37", piece = "original3.dry_grass", x = -58, y = 0, z = 81, f = 200, scale = 1.14, solid = false }, -- legends17 frontier dressing
    { id = "d17_38", piece = "original3.dry_grass", x = -57, y = 0, z = 113, f = 113, scale = 1.13, solid = false }, -- legends17 frontier dressing
    { id = "d17_39", piece = "original3.dry_grass", x = -56, y = 0, z = 134, f = 207, scale = 1.05, solid = false }, -- legends17 frontier dressing
    { id = "d17_40", piece = "original.desert_shrub", x = -54, y = 0, z = 153, f = 68, scale = 1.12, solid = false }, -- legends17 frontier dressing
    { id = "d17_41", piece = "original3.prickly_pear", x = -46, y = 0, z = 221, f = 341, scale = 0.86, solid = false }, -- legends17 frontier dressing
    { id = "d17_42", piece = "original.desert_shrub", x = -37, y = 0, z = -254, f = 40, scale = 1.19, solid = false }, -- legends17 frontier dressing
    { id = "d17_43", piece = "original3.dry_grass", x = -33, y = 0, z = -197, f = 303, scale = 1.02, solid = false }, -- legends17 frontier dressing
    { id = "d17_44", piece = "original3.dry_grass", x = -29, y = 0, z = -119, f = 123, scale = 0.73, solid = false }, -- legends17 frontier dressing
    { id = "d17_45", piece = "original.desert_shrub", x = -26, y = 0, z = 189, f = 172, scale = 0.93, solid = false }, -- legends17 frontier dressing
    { id = "d17_46", piece = "original3.prickly_pear", x = -25, y = 0, z = 210, f = 166, scale = 1.09, solid = false }, -- legends17 frontier dressing
    { id = "d17_47", piece = "original3.dry_grass", x = -6, y = 0, z = -257, f = 215, scale = 0.90, solid = false }, -- legends17 frontier dressing
    { id = "d17_48", piece = "original3.prickly_pear", x = 7, y = 0, z = -239, f = 133, scale = 0.73, solid = false }, -- legends17 frontier dressing
    { id = "d17_49", piece = "original3.dry_grass", x = 3, y = 0, z = -207, f = 41, scale = 0.86, solid = false }, -- legends17 frontier dressing
    { id = "d17_50", piece = "original3.dry_grass", x = -7, y = 0, z = -179, f = 281, scale = 0.97, solid = false }, -- legends17 frontier dressing
    { id = "d17_51", piece = "original.desert_shrub", x = -1, y = 0, z = -106, f = 160, scale = 1.13, solid = false }, -- legends17 frontier dressing
    { id = "d17_52", piece = "original3.dry_grass", x = 28, y = 0, z = -263, f = 357, scale = 0.84, solid = false }, -- legends17 frontier dressing
    { id = "d17_53", piece = "original.desert_shrub", x = 27, y = 0, z = -223, f = 182, scale = 0.72, solid = false }, -- legends17 frontier dressing
    { id = "d17_54", piece = "original.desert_shrub", x = 16, y = 0, z = -201, f = 172, scale = 0.85, solid = false }, -- legends17 frontier dressing
    { id = "d17_55", piece = "original3.dry_grass", x = 31, y = 0, z = -186, f = 322, scale = 0.70, solid = false }, -- legends17 frontier dressing
    { id = "d17_56", piece = "original3.dry_grass", x = 16, y = 0, z = 33, f = 104, scale = 1.17, solid = false }, -- legends17 frontier dressing
    { id = "d17_57", piece = "original3.dry_grass", x = 15, y = 0, z = 83, f = 200, scale = 0.93, solid = false }, -- legends17 frontier dressing
    { id = "d17_58", piece = "original.desert_shrub", x = 32, y = 0, z = 138, f = 275, scale = 1.06, solid = false }, -- legends17 frontier dressing
    { id = "d17_59", piece = "original3.dry_grass", x = 31, y = 0, z = 180, f = 348, scale = 0.83, solid = false }, -- legends17 frontier dressing
    { id = "d17_60", piece = "original3.dry_grass", x = 30, y = 0, z = 221, f = 38, scale = 0.90, solid = false }, -- legends17 frontier dressing
    { id = "d17_61", piece = "original3.dry_grass", x = 51, y = 0, z = -233, f = 241, scale = 1.13, solid = false }, -- legends17 frontier dressing
    { id = "d17_62", piece = "original3.prickly_pear", x = 44, y = 0, z = -205, f = 352, scale = 1.00, solid = false }, -- legends17 frontier dressing
    { id = "d17_63", piece = "original.desert_shrub", x = 42, y = 0, z = -43, f = 348, scale = 1.12, solid = false }, -- legends17 frontier dressing
    { id = "d17_64", piece = "original3.dry_grass", x = 51, y = 0, z = 1, f = 161, scale = 1.06, solid = false }, -- legends17 frontier dressing
    { id = "d17_65", piece = "original3.dry_grass", x = 57, y = 0, z = 159, f = 123, scale = 1.19, solid = false }, -- legends17 frontier dressing
    { id = "d17_66", piece = "original3.prickly_pear", x = 58, y = 0, z = 181, f = 335, scale = 0.76, solid = false }, -- legends17 frontier dressing
    { id = "d17_67", piece = "original.desert_shrub", x = 48, y = 0, z = 218, f = 6, scale = 1.17, solid = false }, -- legends17 frontier dressing
    { id = "d17_68", piece = "original3.dry_grass", x = 79, y = 0, z = -260, f = 351, scale = 0.95, solid = false }, -- legends17 frontier dressing
    { id = "d17_69", piece = "original3.dry_grass", x = 83, y = 0, z = -143, f = 68, scale = 1.03, solid = false }, -- legends17 frontier dressing
    { id = "d17_70", piece = "original.desert_shrub", x = 69, y = 0, z = -120, f = 39, scale = 0.81, solid = false }, -- legends17 frontier dressing
    { id = "d17_71", piece = "original3.dry_grass", x = 68, y = 0, z = -102, f = 344, scale = 0.77, solid = false }, -- legends17 frontier dressing
    { id = "d17_72", piece = "original3.prickly_pear", x = 74, y = 0, z = 37, f = 207, scale = 1.05, solid = false }, -- legends17 frontier dressing
    { id = "d17_73", piece = "original.desert_shrub", x = 79, y = 0, z = 113, f = 90, scale = 0.92, solid = false }, -- legends17 frontier dressing
    { id = "d17_74", piece = "original3.prickly_pear", x = 85, y = 0, z = 137, f = 238, scale = 0.89, solid = false }, -- legends17 frontier dressing
    { id = "d17_75", piece = "original3.dry_grass", x = 83, y = 0, z = 211, f = 243, scale = 1.16, solid = false }, -- legends17 frontier dressing
    { id = "d17_76", piece = "original3.prickly_pear", x = 98, y = 0, z = -207, f = 50, scale = 0.86, solid = false }, -- legends17 frontier dressing
    { id = "d17_77", piece = "original.desert_shrub", x = 106, y = 0, z = -2, f = 134, scale = 1.16, solid = false }, -- legends17 frontier dressing
    { id = "d17_78", piece = "original3.dry_grass", x = 103, y = 0, z = 52, f = 320, scale = 0.95, solid = false }, -- legends17 frontier dressing
    { id = "d17_79", piece = "original.desert_shrub", x = 123, y = 0, z = -221, f = 312, scale = 0.81, solid = false }, -- legends17 frontier dressing
    { id = "d17_80", piece = "original3.prickly_pear", x = 120, y = 0, z = -153, f = 291, scale = 1.16, solid = false }, -- legends17 frontier dressing
    { id = "d17_81", piece = "original.desert_shrub", x = 134, y = 0, z = -30, f = 79, scale = 0.95, solid = false }, -- legends17 frontier dressing
    { id = "d17_82", piece = "original3.dry_grass", x = 133, y = 0, z = 9, f = 328, scale = 1.08, solid = false }, -- legends17 frontier dressing
    { id = "d17_83", piece = "original3.dry_grass", x = 121, y = 0, z = 159, f = 139, scale = 1.09, solid = false }, -- legends17 frontier dressing
    { id = "d17_84", piece = "original3.dry_grass", x = 155, y = 0, z = -256, f = 332, scale = 0.99, solid = false }, -- legends17 frontier dressing
    { id = "d17_85", piece = "original3.prickly_pear", x = 159, y = 0, z = -125, f = 124, scale = 0.83, solid = false }, -- legends17 frontier dressing
    { id = "d17_86", piece = "original.desert_shrub", x = 152, y = 0, z = -65, f = 221, scale = 1.19, solid = false }, -- legends17 frontier dressing
    { id = "d17_87", piece = "original3.dry_grass", x = 149, y = 0, z = 7, f = 170, scale = 0.86, solid = false }, -- legends17 frontier dressing
    { id = "d17_88", piece = "original3.prickly_pear", x = 146, y = 0, z = 38, f = 185, scale = 1.03, solid = false }, -- legends17 frontier dressing
    { id = "d17_89", piece = "original3.dry_grass", x = 160, y = 0, z = 111, f = 119, scale = 1.02, solid = false }, -- legends17 frontier dressing
    { id = "d17_90", piece = "original3.dry_grass", x = 159, y = 0, z = 155, f = 71, scale = 0.96, solid = false }, -- legends17 frontier dressing
    { id = "d17_91", piece = "original3.dry_grass", x = 173, y = 0, z = -185, f = 241, scale = 0.97, solid = false }, -- legends17 frontier dressing
    { id = "d17_92", piece = "original.desert_shrub", x = 187, y = 0, z = -143, f = 314, scale = 0.97, solid = false }, -- legends17 frontier dressing
    { id = "d17_93", piece = "original3.dry_grass", x = 179, y = 0, z = -130, f = 145, scale = 1.05, solid = false }, -- legends17 frontier dressing
    { id = "d17_94", piece = "original3.prickly_pear", x = 179, y = 0, z = -75, f = 294, scale = 1.12, solid = false }, -- legends17 frontier dressing
    { id = "d17_95", piece = "original.desert_shrub", x = 183, y = 0, z = 65, f = 21, scale = 1.07, solid = false }, -- legends17 frontier dressing
    { id = "d17_96", piece = "original.desert_shrub", x = 172, y = 0, z = 106, f = 70, scale = 1.12, solid = false }, -- legends17 frontier dressing
    { id = "d17_97", piece = "original.desert_shrub", x = 201, y = 0, z = -186, f = 334, scale = 1.07, solid = false }, -- legends17 frontier dressing
    { id = "d17_98", piece = "original.desert_shrub", x = 203, y = 0, z = -126, f = 73, scale = 0.79, solid = false }, -- legends17 frontier dressing
    { id = "d17_99", piece = "original3.prickly_pear", x = 213, y = 0, z = -105, f = 70, scale = 0.92, solid = false }, -- legends17 frontier dressing
    { id = "d17_100", piece = "original3.dry_grass", x = 205, y = 0, z = -67, f = 139, scale = 0.91, solid = false }, -- legends17 frontier dressing
    { id = "d17_101", piece = "original3.dry_grass", x = 201, y = 0, z = 47, f = 19, scale = 1.08, solid = false }, -- legends17 frontier dressing
    { id = "d17_102", piece = "original3.dry_grass", x = 239, y = 0, z = -21, f = 148, scale = 1.08, solid = false }, -- legends17 frontier dressing
    { id = "d17_103", piece = "original3.dry_grass", x = 225, y = 0, z = 7, f = 189, scale = 0.89, solid = false }, -- legends17 frontier dressing
    { id = "d17_104", piece = "original.desert_shrub", x = 238, y = 0, z = 61, f = 310, scale = 1.09, solid = false }, -- legends17 frontier dressing
    { id = "d17_105", piece = "original3.dry_grass", x = 241, y = 0, z = 103, f = 244, scale = 1.18, solid = false }, -- legends17 frontier dressing
    { id = "d17_106", piece = "desert.rock_flat_a", x = -221, y = 0, z = -9, f = 170, scale = 0.58 }, -- legends17 frontier dressing
    { id = "d17_107", piece = "original3.cactus_barrel", x = -229, y = 0, z = 55, f = 244, scale = 0.80 }, -- legends17 frontier dressing
    { id = "d17_108", piece = "desert.stone_b", x = -164, y = 0, z = -74, f = 117, scale = 0.81 }, -- legends17 frontier dressing
    { id = "d17_109", piece = "original3.cactus_barrel", x = -97, y = 0, z = -124, f = 242, scale = 0.75 }, -- legends17 frontier dressing
    { id = "d17_110", piece = "desert.rock_flat_a", x = -90, y = 0, z = 176, f = 189, scale = 0.85 }, -- legends17 frontier dressing
    { id = "d17_111", piece = "original3.cactus_barrel", x = -36, y = 0, z = -223, f = 159, scale = 0.64 }, -- legends17 frontier dressing
    { id = "d17_112", piece = "desert.rock_pair_low", x = -38, y = 0, z = -199, f = 130, scale = 0.88 }, -- legends17 frontier dressing
    { id = "d17_113", piece = "desert.stone_b", x = -47, y = 0, z = -140, f = 239, scale = 0.61 }, -- legends17 frontier dressing
    { id = "d17_114", piece = "desert.stone_b", x = 63, y = 0, z = -223, f = 27, scale = 0.60 }, -- legends17 frontier dressing
    { id = "d17_115", piece = "original3.cactus_barrel", x = 63, y = 0, z = 42, f = 172, scale = 0.84 }, -- legends17 frontier dressing
    { id = "d17_116", piece = "desert.stone_b", x = 126, y = 0, z = -116, f = 348, scale = 0.66 }, -- legends17 frontier dressing
    { id = "d17_117", piece = "original3.cactus_barrel", x = 122, y = 0, z = 4, f = 323, scale = 0.87 }, -- legends17 frontier dressing
    { id = "d17_118", piece = "original3.cactus_barrel", x = 188, y = 0, z = -136, f = 347, scale = 0.69 }, -- legends17 frontier dressing
    { id = "d17_119", piece = "pyrite.crates_low", x = -151, y = 0, z = -27, f = 279, scale = 0.54 }, -- legends17 frontier dressing
    { id = "d17_120", piece = "outskirt.drum_green", x = 182, y = 0, z = 102, f = 135, scale = 0.65 }, -- legends17 frontier dressing
    { id = "d17_121", piece = "pyrite.barrel_lying", x = 208, y = 0, z = 142, f = 140, scale = 0.54 }, -- legends17 frontier dressing
    { id = "d17_122", piece = "pyrite.barrel_lying", x = -77, y = 0, z = 236, f = 262, scale = 0.60 }, -- legends17 frontier dressing
    { id = "d17_123", piece = "pyrite.barrel", x = -30, y = 0, z = 177, f = 170, scale = 0.68 }, -- legends17 frontier dressing
  },
  doors = {},
  zones = {
    { id = "e10_ranch_grass", x = 60, y = 0, z = 140, w = 90, d = 60, h = 30, table = "dex_post.founding_ranch", night = "dex_post.founding_night", rate = 0.04 },
  },
  finds = {
    { id = "e10_find_dig", x = -180, y = 0, z = -100, item = 110, n = 1 },                   -- NUGGET in the dig's spoil
    { id = "e10_find_mine", x = 226, y = 10, z = -196, item = 204, n = 1, hidden = true },   -- HARD STONE by the shaft (hidden)
  },
}
