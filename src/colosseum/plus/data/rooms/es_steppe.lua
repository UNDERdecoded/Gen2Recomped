-- COLOSSEUM+ LEGENDS round 19 room "plus:es_steppe": THE EMBER STEPPE (COLOSSEUM_PLUS.md 9 #30, 10.5 `embersteppe`: E4 tier,
-- Lv 54-60). East of the SUNSCAR CALDERA's flank, off the rim trail's trailhead (legends/LegendKeys roomAdds on plus:e4_rim):
-- a scorched grass plain the caldera's ash falls on. A NEW outdoor layout (hm/HmGround `canyon`, legends/LegendShape: the
-- plain, the drovers' camp east, the thorn-choked gully west down to the HOT-SPRING SHELF behind its steaming channel, the
-- EMBER STONE on its rise north-east) ASSEMBLED BY REFERENCE: Mt. Battle's dust and magma-cavern rock (D2_out / D2_magma_1),
-- Agate's grass tinted to straw; the library's dry grass, shrubs, cacti, basalt and cinder vents, Mt. Battle's magma rocks /
-- spires, the desert's rocks, camp tents, round 17's wagon / hay / trough, Outskirt fences; real water for the springs.
-- SQ68 THE STEPPE FIRES (quests/sq68): DROVER MAREN's springs stopped when the caldera woke - the grass dries, the fires start.
--   P1 THE THORN GULLY: dry thorn brakes choke the gully (TypePuzzle `brambles`, FIRE).
--   P2 THE HOT CHANNEL: the spring shelf lies across a steaming channel - SURF (HM03).
--   On the shelf the OLD VENT's valve, choked with ash (A): open it - the springs flow again (the scene).
--   The fires were set: drover-turned-thief COLE (+ Shadow FLAREON) on the shelf.
-- Wild: `dex_evo.embersteppe_flats` (day) / `_night` on the plain, `_springs` surfing the channel.
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local BURNT = { flag = "sq68.thorns" }
local FLOWING = { flag = "sq68.vent" }
local DRY = { flag = "sq68.vent", is = false }
return {
  kind = "room",
  outdoors = true,
  id = "plus:es_steppe",
  base = "M1_houseA_1F",
  title = "EMBER STEPPE",
  townMap = { near = "plus:cinderstep", at = { 384, 34 }, entry = 1, blurb = "mapmarks.ember_steppe", visitedIf = { flag = "sq68.seen" } }, -- mapmarks1: east of the caldera above CINDERSTEP; lands at the rim trail's mouth
  -- 1 = in from the rim trail (south)
  entries = { { 0, 0, 252, 180 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -300, z0 = -300, x1 = 300, z1 = 300,
    camCut = { h = 12 },
    blocks = { { -300, 282, 300, 300 } },
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = EARTH },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 190, 150, 110 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 170, 120, 100 } }, scree = { n = 4, r = 7, h = 5 },
      surfaces = { grass = GRASS, earth = EARTH },
      patches = {
        { x = 60, z = 120, r = 90, s = "grass", tint = { 200, 180, 110 } }, { x = -60, z = -20, r = 100, s = "grass", tint = { 190, 170, 100 } },
        { x = 140, z = -60, r = 70, s = "grass", tint = { 200, 176, 104 } }, { x = 180, z = 110, r = 50, s = "earth", tint = { 170, 140, 110 } },
      },
      trails = {
        { pts = { { 0, 280 }, { 10, 180 }, { 0, 60 }, { -20, -60 }, { -10, -180 }, { 140, -200 } }, w = 18, lift = 1.0, tint = { 150, 120, 96 } },
        { pts = { { 0, 60 }, { 170, 90 } }, w = 14, lift = 1.0, tint = { 150, 120, 96 } },
        { pts = { { -20, -60 }, { -150, -40 }, { -200, -100 } }, w = 14, lift = 1.0, tint = { 150, 120, 96 } },
      },
      relief = { seed = 191, noise = { amp = 2.4, scale = 48 }, trails = 1.0,
        mounds = { { 110, 200, 50, 40, 8, 0 }, { -160, 160, 60, 50, 10, 0 }, { 240, -20, 40, 50, 9, 0 }, { -90, 60, 40, 30, 6, 0 } },
        flat = { { 0, 252, 30 }, { 170, 110, 60 }, { -235, -255, 36 } },
        shore = {
          { water = "es_channel1", band = 12, rise = 0.5, depth = 6, wav = 3, slope = 0.5, edge = 1 }, { water = "es_channel2", band = 12, rise = 0.5, depth = 6, wav = 3, slope = 0.5, edge = 1 },
          { water = "es_pool1", band = 10, rise = 0.5, depth = 5, wav = 2, slope = 0.5, edge = 1 }, { water = "es_pool2", band = 10, rise = 0.5, depth = 5, wav = 2, slope = 0.5, edge = 1 },
        },
        shade = { k = 0.4 } } },
    clear = { 0.82, 0.62, 0.48 },
    light = { amb = { 0.66, 0.54, 0.46 }, inf = { { 0.4, 0.85, 0.3, 1.0, 0.82, 0.62 } } },
    terrain = { surfaces = { rock = ROCK, dust = DUST, grass = GRASS }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.9, 0.7, 0.55, 0.1 } },
  look = {
    decals = {
      { 28, 206, 54, 35, 265, kind = "blot", c = { 50, 36, 26 }, a = 0.38 },
      { -4, -276, 34, 28, 29, kind = "blot", c = { 50, 36, 26 }, a = 0.28 },
      { -55, -39, 33, 43, 291, kind = "blot", c = { 50, 36, 26 }, a = 0.26 },
      { 22, 75, 30, 44, 166, kind = "blot", c = { 50, 36, 26 }, a = 0.40 },
      { 140, 5, 33, 35, 328, kind = "blot", c = { 50, 36, 26 }, a = 0.25 },
      { 201, 18, 53, 37, 107, kind = "blot", c = { 50, 36, 26 }, a = 0.29 },
      { -28, 263, 30, 40, 121, kind = "blot", c = { 50, 36, 26 }, a = 0.39 },
      { -107, -14, 35, 42, 144, kind = "blot", c = { 50, 36, 26 }, a = 0.33 },
      { 68, -262, 37, 39, 285, kind = "blot", c = { 50, 36, 26 }, a = 0.30 },
      { 1, -66, 54, 31, 35, kind = "blot", c = { 50, 36, 26 }, a = 0.37 },
      { -186, -82, 46, 35, 70, kind = "blot", c = { 50, 36, 26 }, a = 0.40 },
      { -267, -225, 41, 36, 3, kind = "blot", c = { 50, 36, 26 }, a = 0.37 },
      { -82, 233, 48, 29, 312, kind = "blot", c = { 50, 36, 26 }, a = 0.38 },
      { -68, -204, 36, 43, 21, kind = "blot", c = { 50, 36, 26 }, a = 0.34 },
      { -182, -195, 49, 38, 293, kind = "blot", c = { 50, 36, 26 }, a = 0.27 },
      { 89, -191, 46, 41, 304, kind = "blot", c = { 50, 36, 26 }, a = 0.30 },
      -- burn scars on the grass, ash drifts, the camp's trodden yard
      { 40, 20, 90, 60, 20, kind = "blot", c = { 40, 32, 26 }, a = 0.45 }, { -80, 120, 70, 50, 60, kind = "blot", c = { 40, 32, 26 }, a = 0.4 },
      { 120, -40, 60, 40, 0, kind = "cracks", c = { 50, 40, 32 }, a = 0.35 }, { 170, 110, 80, 60, 0, kind = "blot", c = { 120, 96, 70 }, a = 0.45 },
      { 200, -170, 60, 50, 0, kind = "cracks", c = { 60, 30, 20 }, a = 0.5 },
    },
    pools = {
      { 200, -170, 30, c = { 1.0, 0.5, 0.2 }, a = 0.25 }, { 175, 100, 14, c = { 1.0, 0.7, 0.4 }, a = 0.25 },
      { -235, -255, 40, c = { 0.9, 0.95, 1.0 }, a = 0.12, when = FLOWING },
    },
    -- the springs' steam (thin while the vent is choked, thick once it flows), the steppe's smoke haze
    mist = {
      { -230, -200, 70, y = 0, c = { 0.95, 0.95, 0.95 }, a = 0.12, rise = 6, top = 40, when = DRY },
      { -232, -220, 90, y = 0, c = { 1.0, 1.0, 1.0 }, a = 0.3, rise = 14, top = 90, when = FLOWING },
      { 60, 40, 220, y = 0, c = { 0.6, 0.5, 0.45 }, a = 0.08, rise = 3, top = 30 },
    },
    dust = { rate = 24, x0 = -300, z0 = -300, x1 = 300, z1 = 300, h = 60, c = { 0.6, 0.5, 0.45 }, a = 0.5, wind = 2.2 },
    birds = { { 0, 0, 280, 280, n = 3, speed = 0.2, c = { 60, 50, 40 } } },
    flags = { { 150, 140, 60, w = 12, h = 6, f = 0, c = { 180, 60, 40 }, c2 = { 220, 200, 160 }, wind = 1.6 } },
    grade = { 1.05, 0.95, 0.86, 0.06, vignette = 0.3 },
  },
  obstacles = {
    -- the HOT CHANNEL between the gully's shore and the spring shelf (SURF), the spring pools on the shelf (real water)
    { id = "es_channel1", kind = "water", x = -232, y = 0, z = -160, r = 38, wild = "dex_evo.embersteppe_springs", chance = 0.25 },
    { id = "es_channel2", kind = "water", x = -226, y = 0, z = -196, r = 36, wild = "dex_evo.embersteppe_springs", chance = 0.25 },
    { id = "es_pool1", kind = "water", x = -262, y = 0, z = -266, r = 18 },
    { id = "es_pool2", kind = "water", x = -208, y = 0, z = -284, r = 16 },
    -- P1 THE THORN GULLY (FIRE): dry thorn brakes across the gully
    { id = "es_thorns", kind = "type", thing = "brambles", x = -212, y = 0, z = -112, f = 0, w = 96, d = 14, flag = "sq68.thorns", look = "sq68.thorns_look", doneLook = "sq68.thorns_done" },
    { id = "es_sign", kind = "sign", x = 40, y = 0, z = 230, f = 0, look = "sq68.sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "sq68_maren", char = 19, x = 150, y = 0, z = 90, f = 270, talk = "sq68.talk_maren", name = "sq68.maren_name" },
    { id = "sq68_hollis", char = 12, x = 60, y = 0, z = -100, f = 90, trainer = "sq68.hollis", sight = 40, name = "sq68.hollis_name" },
    { id = "sq68_tam", char = 48, x = -60, y = 0, z = 120, f = 180, trainer = "sq68.tam", sight = 40, name = "sq68.tam_name" },
    { id = "sq68_cole", char = 108, x = -214, y = 0, z = -236, f = 0, talk = "sq68.cole", name = "sq68.cole_name", when = { flag = "sq68.beat_cole", is = false } },
  },
  triggers = {
    { id = "sq68_arrive", x = 0, y = 0, z = 236, w = 40, d = 12, script = "sq68.arrive" },
    { id = "sq68_vent", x = -252, y = 0, z = -238, w = 14, d = 10, script = "sq68.vent", uxHint = { icon = "gear", spent = FLOWING } },
    { id = "sq68_stone", x = 200, y = 12, z = -150, w = 14, d = 10, script = "sq68.stone", uxHint = "clue" },
    { id = "sq68_aid", x = 186, y = 0, z = 130, w = 12, d = 10, script = "sq68.aid", uxHint = "heal" },
  },
  zones = {
    { id = "es_flats", x = 40, y = 0, z = 20, w = 120, d = 110, h = 30, table = "dex_evo.embersteppe_flats", night = "dex_evo.embersteppe_night", rate = 0.035 },
    { id = "es_east", x = 140, y = 0, z = -60, w = 50, d = 50, h = 30, table = "dex_evo.embersteppe_flats", night = "dex_evo.embersteppe_night", rate = 0.035 },
  },
  props = {
    -- THE EMBER STONE on its rise: a black monolith split by a glowing seam, magma spires, cinder vents round it
    { id = "es_stone", piece = "legends.crag_spur", x = 214, y = 12, z = -184, f = 200, scale = 0.7 },
    { id = "es_spire1", piece = "mt_battle.magma_spire", x = 180, y = 12, z = -200, f = 0, scale = 0.8 },
    { id = "es_spire2", piece = "mt_battle.lava_spire", x = 236, y = 12, z = -150, f = 90, scale = 0.7 },
    { id = "es_vent1", piece = "original3.lava_vent", x = 170, y = 12, z = -150, f = 0, scale = 0.7, solid = false },
    { id = "es_vent2", piece = "original3.lava_vent", x = 226, y = 12, z = -200, f = 0, scale = 0.6, solid = false },
    { id = "es_basalt1", piece = "original3.basalt_rock", x = 150, y = 0, z = -220, f = 30, scale = 0.9 },
    -- THE DROVERS' CAMP (east): tents, a fire, a wagon, hay, a trough, fences, the rest
    { id = "es_tent1", piece = "original.camp_tent", x = 200, y = 0, z = 140, f = 270, scale = 0.9 },
    { id = "es_tent2", piece = "original.camp_tent", x = 220, y = 0, z = 80, f = 250, scale = 0.8 },
    { id = "es_fire", piece = "original.campfire", x = 170, y = 0, z = 110, f = 0, solid = false },
    { id = "es_wagon", piece = "legends.wagon", x = 130, y = 0, z = 160, f = 300, scale = 1.0 },
    { id = "es_hay", piece = "legends.hay_bales", x = 240, y = 0, z = 120, f = 0, scale = 0.9 },
    { id = "es_trough", piece = "legends.trough", x = 120, y = 0, z = 60, f = 90, scale = 0.9 },
    { id = "es_fence1", piece = "outskirt.fence_run_a", x = 90, y = 0, z = 190, f = 0, scale = 0.8 },
    { id = "es_fence2", piece = "outskirt.fence_run_b", x = 250, y = 0, z = 40, f = 90, scale = 0.8 },
    { id = "es_aid", piece = "original2.produce_crates", x = 196, y = 0, z = 140, f = 0, scale = 0.45 },
    { id = "es_line", piece = "original3.laundry_line", x = 230, y = 0, z = 180, f = 0, scale = 0.8, solid = false },
    -- THE SPRING SHELF: the old vent (a cinder vent in a ring of stones), stones, steaming rocks
    { id = "es_oldvent", piece = "original.fog_vent", x = -260, y = 0, z = -248, f = 0, scale = 0.7, solid = false },
    { id = "es_ventring", piece = "desert.rock_cluster", x = -276, y = 0, z = -250, f = 0, scale = 0.5 },
    { id = "es_sh_rock1", piece = "desert.boulder_c", x = -190, y = 0, z = -276, f = 0, scale = 0.6 },
    { id = "es_sh_rock2", piece = "original3.basalt_rock", x = -282, y = 0, z = -220, f = 60, scale = 0.7 },
    -- the gully's walls: hoodoos and burnt trees
    { id = "es_hoodoo1", piece = "desert.hoodoo_a", x = -120, y = 0, z = 10, f = 0, scale = 0.8 },
    { id = "es_hoodoo2", piece = "desert.hoodoo_b", x = -200, y = 0, z = -40, f = 90, scale = 0.8 },
    { id = "es_dead1", piece = "relic_forest.trunk_tall", x = -40, y = 0, z = 200, f = 0, scale = 0.5 },
    { id = "es_dead2", piece = "relic_forest.trunk_thick", x = 90, y = 0, z = -150, f = 40, scale = 0.5 },
    { id = "es_dead3", piece = "relic_forest.trunk_tall", x = -150, y = 0, z = 100, f = 120, scale = 0.45 },
    -- (more: lua19/dress19.lua)
    -- legends19 dressing (lua19/dress19.lua)
    { id = "d19_1", piece = "original3.dry_grass", x = -283, y = 0, z = -174, f = 95, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_2", piece = "original3.dry_grass", x = -280, y = 0, z = -112, f = 279, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_3", piece = "original.desert_shrub", x = -279, y = 0, z = -78, f = 91, scale = 0.70, solid = false }, -- legends19 area dressing
    { id = "d19_4", piece = "original.desert_shrub", x = -267, y = 0, z = -257, f = 264, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_5", piece = "original3.prickly_pear", x = -260, y = 0, z = -123, f = 309, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_6", piece = "original3.dry_grass", x = -260, y = 0, z = -104, f = 332, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_7", piece = "original3.dry_grass", x = -267, y = 0, z = -80, f = 345, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_8", piece = "original3.dry_grass", x = -268, y = 0, z = -48, f = 148, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_9", piece = "original3.prickly_pear", x = -228, y = 0, z = -291, f = 29, scale = 1.16, solid = false }, -- legends19 area dressing
    { id = "d19_10", piece = "original3.dry_grass", x = -234, y = 0, z = -267, f = 166, scale = 1.07, solid = false }, -- legends19 area dressing
    { id = "d19_11", piece = "original3.dry_grass", x = -240, y = 0, z = -54, f = 338, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_12", piece = "original.desert_shrub", x = -238, y = 0, z = -33, f = 131, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_13", piece = "original3.dry_grass", x = -214, y = 0, z = -240, f = 277, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_14", piece = "original.desert_shrub", x = -200, y = 0, z = -72, f = 184, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_15", piece = "original3.dry_grass", x = -208, y = 0, z = -52, f = 125, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_16", piece = "original.desert_shrub", x = -190, y = 0, z = -291, f = 137, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_17", piece = "original3.prickly_pear", x = -189, y = 0, z = -235, f = 207, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_18", piece = "original3.dry_grass", x = -190, y = 0, z = -49, f = 357, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_19", piece = "original3.dry_grass", x = -191, y = 0, z = 18, f = 263, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_20", piece = "original3.dry_grass", x = -165, y = 0, z = -19, f = 139, scale = 1.09, solid = false }, -- legends19 area dressing
    { id = "d19_21", piece = "original3.dry_grass", x = -164, y = 0, z = 18, f = 172, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_22", piece = "original3.dry_grass", x = -135, y = 0, z = -199, f = 143, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_23", piece = "original3.dry_grass", x = -129, y = 0, z = -173, f = 340, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_24", piece = "original3.dry_grass", x = -125, y = 0, z = -133, f = 135, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_25", piece = "original.desert_shrub", x = -125, y = 0, z = -99, f = 85, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_26", piece = "original3.dry_grass", x = -130, y = 0, z = -85, f = 128, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_27", piece = "original3.dry_grass", x = -125, y = 0, z = 104, f = 226, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_28", piece = "original3.prickly_pear", x = -138, y = 0, z = 126, f = 316, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_29", piece = "original3.dry_grass", x = -110, y = 0, z = -174, f = 63, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_30", piece = "original.desert_shrub", x = -102, y = 0, z = -128, f = 333, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_31", piece = "original3.dry_grass", x = -112, y = 0, z = -102, f = 2, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_32", piece = "original3.dry_grass", x = -103, y = 0, z = -74, f = 240, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_33", piece = "original.desert_shrub", x = -96, y = 0, z = -30, f = 219, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_34", piece = "original3.dry_grass", x = -99, y = 0, z = 3, f = 157, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_35", piece = "original3.dry_grass", x = -101, y = 0, z = 110, f = 108, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_36", piece = "original.desert_shrub", x = -95, y = 0, z = 161, f = 328, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_37", piece = "original3.dry_grass", x = -107, y = 0, z = 191, f = 130, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_38", piece = "original3.dry_grass", x = -78, y = 0, z = -251, f = 162, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_39", piece = "original3.dry_grass", x = -79, y = 0, z = -210, f = 253, scale = 1.07, solid = false }, -- legends19 area dressing
    { id = "d19_40", piece = "original3.dry_grass", x = -75, y = 0, z = -173, f = 39, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_41", piece = "original.desert_shrub", x = -69, y = 0, z = -105, f = 248, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_42", piece = "original3.dry_grass", x = -75, y = 0, z = -83, f = 244, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_43", piece = "original.desert_shrub", x = -86, y = 0, z = -18, f = 112, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_44", piece = "original3.dry_grass", x = -71, y = 0, z = -8, f = 98, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_45", piece = "original3.prickly_pear", x = -72, y = 0, z = 87, f = 47, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_46", piece = "original3.prickly_pear", x = -76, y = 0, z = 108, f = 24, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_47", piece = "original3.dry_grass", x = -81, y = 0, z = 173, f = 292, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_48", piece = "original3.dry_grass", x = -74, y = 0, z = 206, f = 260, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_49", piece = "original3.dry_grass", x = -69, y = 0, z = 256, f = 327, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_50", piece = "original3.prickly_pear", x = -56, y = 0, z = -293, f = 54, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_51", piece = "original3.prickly_pear", x = -54, y = 0, z = -237, f = 282, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_52", piece = "original3.dry_grass", x = -59, y = 0, z = -165, f = 151, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_53", piece = "original3.dry_grass", x = -47, y = 0, z = 7, f = 1, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_54", piece = "original3.dry_grass", x = -47, y = 0, z = 50, f = 53, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_55", piece = "original3.dry_grass", x = -49, y = 0, z = 108, f = 80, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_56", piece = "original.desert_shrub", x = -60, y = 0, z = 138, f = 161, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_57", piece = "original3.dry_grass", x = -44, y = 0, z = 173, f = 322, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_58", piece = "original3.dry_grass", x = -54, y = 0, z = 234, f = 152, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_59", piece = "original3.dry_grass", x = -22, y = 0, z = -285, f = 307, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_60", piece = "original3.prickly_pear", x = -23, y = 0, z = -241, f = 263, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_61", piece = "original3.prickly_pear", x = -35, y = 0, z = -205, f = 353, scale = 1.07, solid = false }, -- legends19 area dressing
    { id = "d19_62", piece = "original3.prickly_pear", x = -29, y = 0, z = -98, f = 132, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_63", piece = "original.desert_shrub", x = -24, y = 0, z = 8, f = 64, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_64", piece = "original3.prickly_pear", x = -24, y = 0, z = 20, f = 194, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_65", piece = "original3.dry_grass", x = -19, y = 0, z = 103, f = 276, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_66", piece = "original.desert_shrub", x = -30, y = 0, z = 124, f = 188, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_67", piece = "original3.dry_grass", x = -24, y = 0, z = 232, f = 102, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_68", piece = "original.desert_shrub", x = -34, y = 0, z = 267, f = 277, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_69", piece = "original3.dry_grass", x = -1, y = 0, z = -236, f = 123, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_70", piece = "original3.dry_grass", x = -9, y = 0, z = -209, f = 143, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_71", piece = "original3.dry_grass", x = 4, y = 0, z = -83, f = 219, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_72", piece = "original.desert_shrub", x = -2, y = 0, z = -59, f = 320, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_73", piece = "original3.dry_grass", x = 32, y = 0, z = -295, f = 338, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_74", piece = "original3.dry_grass", x = 22, y = 0, z = -256, f = 81, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_75", piece = "original3.dry_grass", x = 19, y = 0, z = -231, f = 199, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_76", piece = "original3.dry_grass", x = 31, y = 0, z = -164, f = 195, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_77", piece = "original3.dry_grass", x = 23, y = 0, z = -112, f = 66, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_78", piece = "original3.dry_grass", x = 19, y = 0, z = -75, f = 54, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_79", piece = "original3.dry_grass", x = 30, y = 0, z = -44, f = 212, scale = 0.78, solid = false }, -- legends19 area dressing
    { id = "d19_80", piece = "original3.prickly_pear", x = 28, y = 0, z = -20, f = 94, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_81", piece = "original3.dry_grass", x = 27, y = 0, z = 112, f = 248, scale = 1.16, solid = false }, -- legends19 area dressing
    { id = "d19_82", piece = "original.desert_shrub", x = 24, y = 0, z = 159, f = 31, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_83", piece = "original3.dry_grass", x = 35, y = 0, z = 176, f = 103, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_84", piece = "original3.dry_grass", x = 27, y = 0, z = 253, f = 55, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_85", piece = "original3.prickly_pear", x = 54, y = 0, z = -269, f = 79, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_86", piece = "original3.prickly_pear", x = 48, y = 0, z = -232, f = 152, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_87", piece = "original.desert_shrub", x = 47, y = 0, z = -210, f = 163, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_88", piece = "original.desert_shrub", x = 60, y = 0, z = -46, f = 244, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_89", piece = "original3.prickly_pear", x = 51, y = 0, z = 5, f = 37, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_90", piece = "original3.dry_grass", x = 56, y = 0, z = 26, f = 334, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_91", piece = "original3.dry_grass", x = 54, y = 0, z = 45, f = 240, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_92", piece = "original.desert_shrub", x = 54, y = 0, z = 100, f = 3, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_93", piece = "original3.dry_grass", x = 59, y = 0, z = 132, f = 78, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_94", piece = "original3.dry_grass", x = 59, y = 0, z = 163, f = 83, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_95", piece = "original3.prickly_pear", x = 56, y = 0, z = 187, f = 83, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_96", piece = "original3.dry_grass", x = 45, y = 0, z = 208, f = 197, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_97", piece = "original3.dry_grass", x = 72, y = 0, z = -281, f = 300, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_98", piece = "original.desert_shrub", x = 71, y = 0, z = -229, f = 217, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_99", piece = "original3.prickly_pear", x = 84, y = 0, z = -215, f = 181, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_100", piece = "original3.dry_grass", x = 82, y = 0, z = -128, f = 324, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_101", piece = "original3.prickly_pear", x = 76, y = 0, z = -105, f = 224, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_102", piece = "original3.dry_grass", x = 81, y = 0, z = -73, f = 326, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_103", piece = "original3.dry_grass", x = 81, y = 0, z = 3, f = 0, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_104", piece = "original3.dry_grass", x = 78, y = 0, z = 31, f = 0, scale = 0.96, solid = false }, -- legends19 area dressing
    { id = "d19_105", piece = "original3.dry_grass", x = 69, y = 0, z = 54, f = 99, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_106", piece = "original3.dry_grass", x = 80, y = 0, z = 106, f = 33, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_107", piece = "original3.dry_grass", x = 72, y = 0, z = 163, f = 29, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_108", piece = "original3.dry_grass", x = 84, y = 0, z = 262, f = 155, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_109", piece = "original3.dry_grass", x = 104, y = 0, z = -227, f = 214, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_110", piece = "original3.prickly_pear", x = 100, y = 0, z = -210, f = 312, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_111", piece = "original3.dry_grass", x = 105, y = 0, z = -128, f = 5, scale = 0.87, solid = false }, -- legends19 area dressing
    { id = "d19_112", piece = "original.desert_shrub", x = 104, y = 0, z = -99, f = 292, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_113", piece = "original3.prickly_pear", x = 106, y = 0, z = -86, f = 137, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_114", piece = "original3.dry_grass", x = 106, y = 0, z = -19, f = 313, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_115", piece = "original3.dry_grass", x = 97, y = 0, z = 137, f = 208, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_116", piece = "original3.dry_grass", x = 106, y = 0, z = 158, f = 8, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_117", piece = "original3.dry_grass", x = 137, y = 0, z = -253, f = 92, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_118", piece = "original3.dry_grass", x = 126, y = 0, z = -130, f = 17, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_119", piece = "original3.dry_grass", x = 128, y = 0, z = -45, f = 145, scale = 0.97, solid = false }, -- legends19 area dressing
    { id = "d19_120", piece = "original3.dry_grass", x = 122, y = 0, z = -30, f = 83, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_121", piece = "original3.dry_grass", x = 128, y = 0, z = 95, f = 244, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_122", piece = "original3.dry_grass", x = 139, y = 0, z = 125, f = 352, scale = 1.07, solid = false }, -- legends19 area dressing
    { id = "d19_123", piece = "original3.prickly_pear", x = 127, y = 0, z = 231, f = 267, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_124", piece = "original3.dry_grass", x = 155, y = 0, z = -241, f = 257, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_125", piece = "original3.dry_grass", x = 161, y = 0, z = 25, f = 160, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_126", piece = "original3.dry_grass", x = 158, y = 0, z = 129, f = 164, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_127", piece = "original3.prickly_pear", x = 184, y = 12, z = -161, f = 149, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_128", piece = "original3.dry_grass", x = 173, y = 0, z = 19, f = 216, scale = 0.79, solid = false }, -- legends19 area dressing
    { id = "d19_129", piece = "original3.dry_grass", x = 176, y = 0, z = 58, f = 71, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_130", piece = "original3.dry_grass", x = 199, y = 0, z = -98, f = 312, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_131", piece = "original3.dry_grass", x = 201, y = 0, z = 27, f = 298, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_132", piece = "original3.dry_grass", x = 205, y = 0, z = 80, f = 172, scale = 0.78, solid = false }, -- legends19 area dressing
    { id = "d19_133", piece = "original.desert_shrub", x = 201, y = 0, z = 101, f = 207, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_134", piece = "original3.dry_grass", x = 204, y = 0, z = 157, f = 130, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_135", piece = "original3.dry_grass", x = 205, y = 0, z = 173, f = 91, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_136", piece = "original3.prickly_pear", x = 227, y = 0, z = -110, f = 105, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_137", piece = "original3.prickly_pear", x = 236, y = 0, z = 147, f = 228, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_138", piece = "original.desert_shrub", x = 243, y = 0, z = 187, f = 94, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_139", piece = "original3.prickly_pear", x = 258, y = 0, z = 181, f = 309, scale = 0.74, solid = false }, -- legends19 area dressing
    { id = "d19_140", piece = "original3.dry_grass", x = 286, y = 0, z = 133, f = 101, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_141", piece = "original3.prickly_pear", x = 283, y = 0, z = 158, f = 251, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_142", piece = "original3.cactus_barrel", x = -140, y = 0, z = -217, f = 263, scale = 0.71 }, -- legends19 area dressing
    { id = "d19_143", piece = "desert.rock_pair_low", x = -85, y = 0, z = -257, f = 50, scale = 0.52 }, -- legends19 area dressing
    { id = "d19_144", piece = "original3.cactus_barrel", x = -92, y = 0, z = 90, f = 214, scale = 0.87 }, -- legends19 area dressing
    { id = "d19_145", piece = "original3.cactus_barrel", x = -96, y = 0, z = 246, f = 295, scale = 0.80 }, -- legends19 area dressing
    { id = "d19_146", piece = "original3.basalt_rock", x = -53, y = 0, z = -279, f = 130, scale = 0.74 }, -- legends19 area dressing
    { id = "d19_147", piece = "mt_battle.magma_rock", x = -39, y = 0, z = 91, f = 315, scale = 0.84 }, -- legends19 area dressing
    { id = "d19_148", piece = "original3.cactus_barrel", x = -42, y = 0, z = 153, f = 154, scale = 0.51 }, -- legends19 area dressing
    { id = "d19_149", piece = "mt_battle.magma_rock", x = 31, y = 0, z = -94, f = 255, scale = 0.79 }, -- legends19 area dressing
    { id = "d19_150", piece = "original3.cactus_barrel", x = 34, y = 0, z = 10, f = 224, scale = 0.58 }, -- legends19 area dressing
    { id = "d19_151", piece = "desert.stone_c", x = 92, y = 0, z = 245, f = 274, scale = 0.82 }, -- legends19 area dressing
    { id = "d19_152", piece = "mt_battle.magma_rock", x = 144, y = 0, z = -43, f = 329, scale = 0.62 }, -- legends19 area dressing
    { id = "d19_153", piece = "mt_battle.magma_rock", x = 152, y = 0, z = 6, f = 288, scale = 0.68 }, -- legends19 area dressing
    { id = "d19_154", piece = "original3.cactus_barrel", x = 117, y = 0, z = 196, f = 343, scale = 0.83 }, -- legends19 area dressing
    { id = "d19_155", piece = "original3.cactus_barrel", x = 210, y = 0, z = 119, f = 95, scale = 0.86 }, -- legends19 area dressing
    { id = "d19_156", piece = "original3.basalt_rock", x = 262, y = 0, z = 142, f = 187, scale = 0.79 }, -- legends19 area dressing
    { id = "d19_157", piece = "original.desert_shrub", x = -260, y = 0, z = -77, f = 27, scale = 0.62 }, -- legends19 area dressing
    { id = "d19_158", piece = "original3.lava_vent", x = 216, y = 0, z = 39, f = 294, scale = 0.67 }, -- legends19 area dressing
  },
  doors = {
    { id = "to_rim", x = 0, y = 0, z = 290, r = 14, to = { room = "plus:e4_rim", entry = 3 } },
  },
  finds = {
    { id = "es_find_stone", x = 236, y = 12, z = -180, item = 95, n = 1 },                 -- FIRE STONE by the EMBER STONE
    { id = "es_find_camp", x = 100, y = 0, z = 200, item = 22, n = 2, hidden = true },     -- SUPER POTION x2 by the wagon (hidden)
  },
}
