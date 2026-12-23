-- COLOSSEUM+ LEGENDS round 19 room "plus:bv_basin": BLOOMVALE BASIN (COLOSSEUM_PLUS.md 9 #29, 10.5 `bloomvale`: E6 tier, Lv
-- 58-64). Under the HIGHMESA's west rim (legends/LegendKeys roomAdds on plus:lq09_mesa: the climbers' notch): a green basin
-- the desert never reached. A NEW outdoor layout (hm/HmGround `canyon`, legends/LegendShape: the climbers' ledge 40 u up in
-- the south with its ROCK CLIMB face, the meadow, the moated island of the OLD BLOOM, the canopy wood north and east, the
-- botanist's camp west) ASSEMBLED BY REFERENCE: Agate's meadow grass and the sanctuary's mossy cliff, the Agate cave's
-- earth; the sanctuary's leafy pines and canopies (legends/CanopyFade thins them in the camera's way), the Relic Forest's
-- roots / logs / mossy rocks, Agate's spire trees, Mt. Battle's flowers / ferns / bushes, the library's tents, workbench,
-- lily pads, reeds; real water for the moat.
-- SQ69 THE OLD BLOOM (quests/sq69): BOTANIST WILLA has watched the OLD BLOOM - a tree that flowers once a decade - for
-- years; this is its year, and the Collector's crew is on the island stripping its buds.
--   P1 THE CLIMBERS' LEDGE: ROCK CLIMB (HM05) down the face into the basin.
--   P2 THE MOAT: the island's only way across is a gap a GRASS-type POKeMON grows a vine bridge over (TypePuzzle).
--   COLLECTOR VESNA (+ Shadow BELLOSSOM) on the island -> the OLD BLOOM opens (the scene) -> back to WILLA.
-- Wild: `dex_evo.bloomvale_meadow` (day) / `_canopy` (night), `_pond` surfing the moat.
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 }
local CLIFF = { room = "M3_shrine_1F", mat = 1, px = { 770, 770, 252, 252 }, tile = 60 }
local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }
local BRIDGED = { flag = "sq69.vines" }
local OPEN = { flag = "sq69.bloom" }
local SHUT = { flag = "sq69.bloom", is = false }
local function moat(n, x, z) return { id = "bv_moat" .. n, kind = "water", x = x, y = 0, z = z, r = 34, wild = "dex_evo.bloomvale_pond", chance = 0.2 } end
return {
  kind = "room",
  outdoors = true,
  id = "plus:bv_basin",
  base = "M1_houseA_1F",
  title = "BLOOMVALE BASIN",
  townMap = { near = "plus:e6_camp", at = { 172, 152 }, entry = 2, fly = true, blurb = "mapmarks.bloomvale", visitedIf = { flag = "sq69.seen" } }, -- mapmarks1: FLY only (the way back up is ROCK CLIMB) - below the HIGHMESA's west rim; lands on the climbers' ledge
  -- 1 = down from the HIGHMESA (the climbers' ledge, south)
  entries = { { 0, 40, 268, 180 }, { -150, 0, 4, 270 } }, -- mapmarks2: 2 = FLY / map arrival at the botanist's camp (on the meadow, facing the fire)
  ground = {
    seatProps = true,
    canopyFade = true,
    kind = "canyon", x0 = -320, z0 = -320, x1 = 320, z1 = 310,
    camCut = { h = 12 },
    blocks = { { -320, 292, 320, 310 } },
    dress = { floor = GRASS, wall = CLIFF, trim = CLIFF, plate = EARTH },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 120, 160, 100 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 140, 170, 130 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { trail = EARTH },
      trails = {
        { pts = { { 0, 170 }, { 0, 100 }, { -10, 20 }, { 0, 46 } }, w = 16, lift = 1.0, tint = { 150, 128, 96 } },
        { pts = { { -10, 60 }, { -170, 40 }, { -220, -20 } }, w = 14, lift = 1.0, tint = { 156, 134, 100 } },
        { pts = { { 40, 40 }, { 180, -60 }, { 220, -150 } }, w = 14, lift = 1.0, tint = { 156, 134, 100 } },
      },
      relief = { seed = 192, noise = { amp = 2.4, scale = 46 }, trails = 1.0,
        mounds = { { -220, 160, 50, 40, 8, 0 }, { 220, 160, 50, 40, 9, 0 }, { -230, -230, 50, 40, 9, 0 }, { 200, -240, 50, 40, 8, 0 } },
        flat = { { 0, -40, 40 }, { -200, -20, 50 } },
        shore = {
          { water = "bv_moat1", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 }, { water = "bv_moat2", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 },
          { water = "bv_moat3", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 }, { water = "bv_moat4", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 },
          { water = "bv_moat5", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 }, { water = "bv_moat6", band = 10, rise = 0.6, depth = 6, wav = 3, slope = 0.5, edge = 1 },
        },
        shade = { k = 0.4 } } },
    clear = { 0.66, 0.84, 0.94 },
    light = { amb = { 0.62, 0.7, 0.6 }, inf = { { 0.3, 0.9, 0.35, 1.0, 0.98, 0.88 } } },
    terrain = { surfaces = { rock = CLIFF, grass = GRASS, earth = EARTH }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.8, 0.92, 0.84, 0.06 } },
  look = {
    decals = {
      { -103, 61, 60, 42, 210, kind = "blot", c = { 30, 50, 26 }, a = 0.36 },
      { -295, -82, 34, 30, 101, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { -154, -103, 54, 41, 202, kind = "blot", c = { 30, 50, 26 }, a = 0.28 },
      { -83, -189, 52, 25, 189, kind = "blot", c = { 30, 50, 26 }, a = 0.39 },
      { -70, -179, 47, 29, 253, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { 78, 233, 52, 35, 308, kind = "blot", c = { 30, 50, 26 }, a = 0.29 },
      { 104, 198, 53, 34, 44, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { 4, -169, 57, 32, 316, kind = "blot", c = { 30, 50, 26 }, a = 0.39 },
      { -256, 10, 38, 30, 177, kind = "blot", c = { 30, 50, 26 }, a = 0.33 },
      { 70, -211, 37, 42, 99, kind = "blot", c = { 30, 50, 26 }, a = 0.38 },
      { -71, -251, 47, 37, 302, kind = "blot", c = { 30, 50, 26 }, a = 0.27 },
      { 200, -137, 58, 35, 11, kind = "blot", c = { 30, 50, 26 }, a = 0.34 },
      { -12, 79, 39, 37, 165, kind = "blot", c = { 30, 50, 26 }, a = 0.37 },
      { 0, -40, 60, 60, 0, kind = "blot", c = { 70, 110, 50 }, a = 0.4 }, { -200, -20, 70, 50, 0, kind = "blot", c = { 120, 96, 70 }, a = 0.4 },
      { 160, -100, 90, 70, 30, kind = "blot", c = { 22, 40, 20 }, a = 0.45 }, { -60, -200, 80, 60, 0, kind = "blot", c = { 22, 40, 20 }, a = 0.4 },
    },
    pools = {
      { 0, -40, 40, c = { 1.0, 0.8, 0.95 }, a = 0.25, when = OPEN }, { -200, -20, 18, c = { 1.0, 0.75, 0.45 }, a = 0.2 },
      { 120, -160, 22, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { -120, -230, 20, c = { 1.0, 0.95, 0.65 }, a = 0.14 }, { 60, 120, 24, c = { 1.0, 0.95, 0.7 }, a = 0.12 },
    },
    mist = { { 0, -40, 120, y = -2, c = { 0.85, 0.95, 0.95 }, a = 0.12, rise = 3, top = 24 } },
    dust = { rate = 18, x0 = -320, z0 = -320, x1 = 320, z1 = 310, h = 60, c = { 1.0, 0.95, 0.8 }, a = 0.5, wind = 0.8 },
    birds = { { 0, -40, 280, 260, n = 6, speed = 0.22, c = { 60, 80, 60 } } },
    flags = { { -210, 10, 50, w = 10, h = 5, f = 90, c = { 120, 170, 90 }, c2 = { 240, 230, 200 }, wind = 1.0 } },
    grade = { 0.94, 1.02, 0.92, 0.05, vignette = 0.26 },
  },
  obstacles = {
    -- P1 THE CLIMBERS' LEDGE: the ROCK CLIMB face down from the ledge (HM05)
    { id = "bv_climb", kind = "climb", x = 0, y = 0, z = 178, f = 180, w = 34, h = 40, d = 22 },
    -- THE MOAT round the OLD BLOOM's island (real water; an opening on the south side)
    moat(1, -66, -6), moat(2, -78, -58), moat(3, -40, -100), moat(4, 22, -104), moat(5, 66, -64), moat(6, 62, -8),
    -- P2 the opening: a gap a GRASS-type POKeMON grows a vine bridge over
    { id = "bv_vines", kind = "type", thing = "vine_bridge", gap = "water", x = -2, y = 0, z = 12, f = 0, w = 66, d = 30, flag = "sq69.vines", look = "sq69.vines_look", doneLook = "sq69.vines_done" },
    { id = "bv_sign", kind = "sign", x = -40, y = 40, z = 240, f = 0, look = "sq69.sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "sq69_willa", char = 14, x = -190, y = 0, z = -10, f = 90, talk = "sq69.talk_willa", name = "sq69.willa_name" },
    { id = "sq69_brin", char = 12, x = 150, y = 0, z = 40, f = 270, trainer = "sq69.brin", sight = 40, name = "sq69.brin_name" },
    { id = "sq69_ora", char = 49, x = -100, y = 0, z = 120, f = 90, trainer = "sq69.ora", sight = 40, name = "sq69.ora_name" },
    { id = "sq69_thessaly", char = 30, x = 20, y = 0, z = -26, f = 0, talk = "sq69.thessaly", name = "sq69.thessaly_name", when = { flag = "sq69.beat_thessaly", is = false } },
  },
  triggers = {
    { id = "sq69_arrive", x = 0, y = 40, z = 254, w = 40, d = 12, script = "sq69.arrive" },
    { id = "sq69_bloom", x = -26, y = 0, z = -26, w = 14, d = 10, script = "sq69.bloom", uxHint = { icon = "hand", spent = OPEN } },
    { id = "sq69_aid", x = -170, y = 0, z = 20, w = 12, d = 10, script = "sq69.aid", uxHint = "heal" },
  },
  zones = {
    { id = "bv_meadow", x = 0, y = 0, z = 90, w = 120, d = 50, h = 30, table = "dex_evo.bloomvale_meadow", night = "dex_evo.bloomvale_canopy", rate = 0.035 },
    { id = "bv_wood", x = 170, y = 0, z = -150, w = 70, d = 70, h = 30, table = "dex_evo.bloomvale_meadow", night = "dex_evo.bloomvale_canopy", rate = 0.035 },
  },
  props = {
    -- THE OLD BLOOM on its island: a great tree (shut buds -> open blossom), roots, flowers
    { id = "bv_bloom", piece = "agate.spire_tree_c", x = 0, y = 0, z = -60, f = 0, scale = 1.3 },
    { id = "bv_bloom_roots", piece = "agate.root_knot", x = -18, y = 0, z = -50, f = 40, scale = 1.0, solid = false },
    { id = "bv_bloom_fl1", piece = "mt_battle.flower_pink", x = -14, y = 0, z = -30, f = 0, scale = 1.4, solid = false, when = OPEN },
    { id = "bv_bloom_fl2", piece = "mt_battle.flower_pink", x = 20, y = 0, z = -36, f = 120, scale = 1.3, solid = false, when = OPEN },
    { id = "bv_bloom_fl3", piece = "mt_battle.flower_orange", x = 6, y = 0, z = -80, f = 240, scale = 1.3, solid = false, when = OPEN },
    { id = "bv_bloom_bud", piece = "mt_battle.sprout", x = 16, y = 0, z = -46, f = 0, scale = 1.4, solid = false, when = SHUT },
    { id = "bv_lily1", piece = "original.lily_pads", x = -66, y = 1, z = -10, f = 0, scale = 1.0, solid = false },
    { id = "bv_lily2", piece = "original.lily_pads", x = 50, y = 1, z = -90, f = 60, scale = 0.9, solid = false },
    { id = "bv_reeds1", piece = "original.reeds", x = -100, y = 0, z = -40, f = 0, scale = 0.9, solid = false },
    { id = "bv_reeds2", piece = "original.reeds", x = 96, y = 0, z = -30, f = 90, scale = 0.9, solid = false },
    -- the Collector's crew camp by the moat (east): crates, a tent
    { id = "bv_crew_tent", piece = "original.camp_tent", x = 120, y = 0, z = 10, f = 270, scale = 0.8, when = { flag = "sq69.beat_thessaly", is = false } },
    { id = "bv_crew_crates", piece = "cipher_lab.metal_crates", x = 100, y = 0, z = 40, f = 20, scale = 0.5, when = { flag = "sq69.beat_thessaly", is = false } },
    -- THE BOTANIST's camp (west)
    { id = "bv_tent", piece = "original.camp_tent", x = -230, y = 0, z = -40, f = 90, scale = 0.9 },
    { id = "bv_bench", piece = "original3.workbench", x = -200, y = 0, z = 30, f = 0, scale = 0.7 },
    { id = "bv_fire", piece = "original.campfire", x = -200, y = 0, z = -20, f = 0, solid = false },
    { id = "bv_aid", piece = "original2.produce_crates", x = -180, y = 0, z = 32, f = 0, scale = 0.45 },
    { id = "bv_line", piece = "original3.laundry_line", x = -250, y = 0, z = 20, f = 90, scale = 0.7, solid = false },
    -- the climbers' ledge: ropes, a post, the rim's spire trees
    { id = "bv_rope", piece = "original2.rope_coil", x = 30, y = 40, z = 210, f = 0, scale = 0.7, solid = false },
    { id = "bv_post", piece = "original3.lantern_post", x = -30, y = 40, z = 210, f = 0, scale = 0.8 },
    { id = "bv_spire1", piece = "agate.spire_tree_a", x = -260, y = 0, z = 200, f = 0, scale = 1.1 },
    { id = "bv_spire2", piece = "agate.spire_tree_b", x = 260, y = 0, z = 190, f = 0, scale = 1.1 },
    -- (the canopy wood, meadow flowers, logs and roots: lua19/forest19 + dress)
    -- legends19 dressing (lua19/dress19.lua)
    { id = "d19_1", piece = "mt_battle.sprout", x = -286, y = 0, z = -50, f = 159, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_2", piece = "mt_battle.fern_a", x = -284, y = 0, z = -20, f = 140, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_3", piece = "mt_battle.flower_orange", x = -249, y = 0, z = -95, f = 258, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_4", piece = "relic_forest.tall_plants", x = -260, y = 0, z = -79, f = 285, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_5", piece = "mt_battle.flower_pink", x = -258, y = 0, z = -41, f = 302, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_6", piece = "mt_battle.flower_pink", x = -263, y = 0, z = 2, f = 256, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_7", piece = "mt_battle.sprout", x = -245, y = 0, z = 35, f = 308, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_8", piece = "mt_battle.flower_pink", x = -234, y = 0, z = -53, f = 253, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_9", piece = "mt_battle.sprout", x = -229, y = 0, z = 11, f = 265, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_10", piece = "mt_battle.flower_pink", x = -220, y = 0, z = 23, f = 317, scale = 0.77, solid = false }, -- legends19 area dressing
    { id = "d19_11", piece = "mt_battle.flower_pink", x = -236, y = 0, z = 85, f = 50, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_12", piece = "mt_battle.bush_a", x = -209, y = 0, z = -81, f = 47, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_13", piece = "mt_battle.flower_orange", x = -210, y = 0, z = 79, f = 254, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_14", piece = "mt_battle.flower_pink", x = -205, y = 0, z = 105, f = 303, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_15", piece = "mt_battle.sprout", x = -185, y = 0, z = -74, f = 253, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_16", piece = "mt_battle.fern_a", x = -173, y = 0, z = -28, f = 311, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_17", piece = "mt_battle.sprout", x = -170, y = 0, z = 61, f = 291, scale = 1.09, solid = false }, -- legends19 area dressing
    { id = "d19_18", piece = "mt_battle.leaf_plant", x = -179, y = 0, z = 84, f = 291, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_19", piece = "mt_battle.bush_a", x = -174, y = 0, z = 115, f = 32, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_20", piece = "relic_forest.tall_plants", x = -150, y = 0, z = -130, f = 142, scale = 1.09, solid = false }, -- legends19 area dressing
    { id = "d19_21", piece = "mt_battle.fern_a", x = -159, y = 0, z = -89, f = 210, scale = 1.06, solid = false }, -- legends19 area dressing
    { id = "d19_22", piece = "mt_battle.flower_orange", x = -155, y = 0, z = 88, f = 10, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_23", piece = "mt_battle.bush_a", x = -158, y = 0, z = 112, f = 287, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_24", piece = "mt_battle.leaf_plant", x = -118, y = 0, z = -225, f = 358, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_25", piece = "mt_battle.fern_a", x = -129, y = 0, z = -173, f = 19, scale = 0.91, solid = false }, -- legends19 area dressing
    { id = "d19_26", piece = "relic_forest.tall_plants", x = -118, y = 0, z = -80, f = 250, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_27", piece = "relic_forest.tall_plants", x = -118, y = 0, z = -39, f = 33, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_28", piece = "relic_forest.tall_plants", x = -115, y = 0, z = -20, f = 0, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_29", piece = "mt_battle.flower_orange", x = -117, y = 0, z = 15, f = 222, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_30", piece = "mt_battle.leaf_plant", x = -122, y = 0, z = 30, f = 43, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_31", piece = "mt_battle.sprout", x = -107, y = 0, z = -119, f = 8, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_32", piece = "mt_battle.flower_orange", x = -103, y = 0, z = -107, f = 63, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_33", piece = "mt_battle.sprout", x = -105, y = 0, z = -79, f = 141, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_34", piece = "relic_forest.tall_plants", x = -92, y = 0, z = 34, f = 31, scale = 0.79, solid = false }, -- legends19 area dressing
    { id = "d19_35", piece = "relic_forest.tall_plants", x = -92, y = 0, z = 90, f = 312, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_36", piece = "mt_battle.leaf_plant", x = -104, y = 0, z = 139, f = 188, scale = 1.16, solid = false }, -- legends19 area dressing
    { id = "d19_37", piece = "mt_battle.bush_a", x = -104, y = 0, z = 157, f = 0, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_38", piece = "mt_battle.fern_a", x = -101, y = 0, z = 193, f = 130, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_39", piece = "mt_battle.fern_a", x = -94, y = 0, z = 207, f = 320, scale = 1.20, solid = false }, -- legends19 area dressing
    { id = "d19_40", piece = "mt_battle.leaf_plant", x = -64, y = 0, z = -272, f = 113, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_41", piece = "mt_battle.bush_a", x = -72, y = 0, z = -247, f = 101, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_42", piece = "mt_battle.leaf_plant", x = -65, y = 0, z = -229, f = 195, scale = 0.97, solid = false }, -- legends19 area dressing
    { id = "d19_43", piece = "mt_battle.fern_a", x = -70, y = 0, z = -141, f = 49, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_44", piece = "relic_forest.tall_plants", x = -79, y = 0, z = -131, f = 197, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_45", piece = "mt_battle.flower_pink", x = -79, y = 0, z = 91, f = 279, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_46", piece = "mt_battle.flower_pink", x = -81, y = 0, z = 164, f = 303, scale = 0.73, solid = false }, -- legends19 area dressing
    { id = "d19_47", piece = "mt_battle.sprout", x = -65, y = 0, z = 194, f = 71, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_48", piece = "relic_forest.tall_plants", x = -77, y = 0, z = 213, f = 273, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_49", piece = "mt_battle.flower_orange", x = -55, y = 0, z = -289, f = 164, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_50", piece = "mt_battle.leaf_plant", x = -49, y = 0, z = -248, f = 105, scale = 1.12, solid = false }, -- legends19 area dressing
    { id = "d19_51", piece = "relic_forest.tall_plants", x = -53, y = 0, z = -198, f = 43, scale = 0.75, solid = false }, -- legends19 area dressing
    { id = "d19_52", piece = "mt_battle.bush_a", x = -52, y = 0, z = -170, f = 151, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_53", piece = "mt_battle.flower_orange", x = -47, y = 0, z = -152, f = 10, scale = 0.72, solid = false }, -- legends19 area dressing
    { id = "d19_54", piece = "mt_battle.fern_a", x = -41, y = 0, z = -69, f = 250, scale = 0.97, solid = false }, -- legends19 area dressing
    { id = "d19_55", piece = "mt_battle.sprout", x = -39, y = 0, z = 87, f = 39, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_56", piece = "mt_battle.leaf_plant", x = -22, y = 0, z = -305, f = 209, scale = 0.99, solid = false }, -- legends19 area dressing
    { id = "d19_57", piece = "relic_forest.tall_plants", x = -13, y = 0, z = -237, f = 78, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_58", piece = "mt_battle.flower_orange", x = -19, y = 0, z = -208, f = 58, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_59", piece = "mt_battle.leaf_plant", x = -19, y = 0, z = -183, f = 136, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_60", piece = "mt_battle.fern_a", x = -19, y = 0, z = -157, f = 69, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_61", piece = "mt_battle.flower_pink", x = -20, y = 0, z = -75, f = 114, scale = 1.20, solid = false }, -- legends19 area dressing
    { id = "d19_62", piece = "mt_battle.bush_a", x = -23, y = 0, z = 10, f = 291, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_63", piece = "mt_battle.flower_orange", x = -15, y = 0, z = 114, f = 41, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_64", piece = "mt_battle.sprout", x = -21, y = 0, z = 140, f = 74, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_65", piece = "mt_battle.flower_orange", x = 11, y = 0, z = -310, f = 98, scale = 0.76, solid = false }, -- legends19 area dressing
    { id = "d19_66", piece = "mt_battle.flower_orange", x = -2, y = 0, z = -275, f = 323, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_67", piece = "mt_battle.sprout", x = 1, y = 0, z = -210, f = 296, scale = 0.86, solid = false }, -- legends19 area dressing
    { id = "d19_68", piece = "mt_battle.sprout", x = 3, y = 0, z = -179, f = 141, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_69", piece = "mt_battle.sprout", x = 5, y = 0, z = -151, f = 282, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_70", piece = "mt_battle.leaf_plant", x = 5, y = 0, z = -17, f = 300, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_71", piece = "mt_battle.flower_orange", x = 1, y = 40, z = 222, f = 308, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_72", piece = "mt_battle.sprout", x = 38, y = 0, z = -283, f = 83, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_73", piece = "mt_battle.leaf_plant", x = 37, y = 0, z = -253, f = 312, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_74", piece = "relic_forest.tall_plants", x = 27, y = 0, z = -228, f = 258, scale = 0.79, solid = false }, -- legends19 area dressing
    { id = "d19_75", piece = "mt_battle.fern_a", x = 41, y = 0, z = -185, f = 40, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_76", piece = "mt_battle.fern_a", x = 40, y = 0, z = -37, f = 160, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_77", piece = "mt_battle.sprout", x = 29, y = 0, z = 29, f = 346, scale = 0.98, solid = false }, -- legends19 area dressing
    { id = "d19_78", piece = "mt_battle.flower_pink", x = 36, y = 0, z = 106, f = 215, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_79", piece = "mt_battle.flower_pink", x = 36, y = 0, z = 129, f = 134, scale = 0.91, solid = false }, -- legends19 area dressing
    { id = "d19_80", piece = "mt_battle.fern_a", x = 30, y = 0, z = 165, f = 279, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_81", piece = "mt_battle.flower_pink", x = 57, y = 0, z = -249, f = 102, scale = 0.93, solid = false }, -- legends19 area dressing
    { id = "d19_82", piece = "mt_battle.flower_orange", x = 63, y = 0, z = -224, f = 258, scale = 1.16, solid = false }, -- legends19 area dressing
    { id = "d19_83", piece = "relic_forest.tall_plants", x = 50, y = 0, z = -206, f = 62, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_84", piece = "mt_battle.flower_pink", x = 53, y = 0, z = -169, f = 245, scale = 0.87, solid = false }, -- legends19 area dressing
    { id = "d19_85", piece = "mt_battle.flower_orange", x = 61, y = 0, z = -144, f = 142, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_86", piece = "mt_battle.leaf_plant", x = 51, y = 0, z = -129, f = 330, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_87", piece = "mt_battle.flower_orange", x = 59, y = 0, z = 50, f = 337, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_88", piece = "mt_battle.flower_pink", x = 61, y = 0, z = 88, f = 19, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_89", piece = "mt_battle.fern_a", x = 51, y = 0, z = 168, f = 325, scale = 1.01, solid = false }, -- legends19 area dressing
    { id = "d19_90", piece = "mt_battle.bush_a", x = 58, y = 0, z = 188, f = 240, scale = 0.83, solid = false }, -- legends19 area dressing
    { id = "d19_91", piece = "mt_battle.sprout", x = 62, y = 0, z = 208, f = 75, scale = 0.88, solid = false }, -- legends19 area dressing
    { id = "d19_92", piece = "mt_battle.leaf_plant", x = 78, y = 0, z = -249, f = 251, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_93", piece = "mt_battle.sprout", x = 85, y = 0, z = -231, f = 302, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_94", piece = "relic_forest.tall_plants", x = 75, y = 0, z = -154, f = 283, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_95", piece = "mt_battle.flower_pink", x = 80, y = 0, z = -124, f = 267, scale = 0.91, solid = false }, -- legends19 area dressing
    { id = "d19_96", piece = "mt_battle.flower_pink", x = 75, y = 0, z = -95, f = 23, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_97", piece = "relic_forest.tall_plants", x = 83, y = 0, z = 32, f = 348, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_98", piece = "mt_battle.leaf_plant", x = 77, y = 0, z = 49, f = 0, scale = 0.80, solid = false }, -- legends19 area dressing
    { id = "d19_99", piece = "mt_battle.bush_a", x = 91, y = 0, z = 160, f = 86, scale = 1.05, solid = false }, -- legends19 area dressing
    { id = "d19_100", piece = "mt_battle.flower_orange", x = 106, y = 0, z = -300, f = 205, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_101", piece = "mt_battle.flower_pink", x = 110, y = 0, z = -280, f = 1, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_102", piece = "mt_battle.sprout", x = 104, y = 0, z = -227, f = 236, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_103", piece = "mt_battle.flower_orange", x = 104, y = 0, z = -204, f = 345, scale = 1.17, solid = false }, -- legends19 area dressing
    { id = "d19_104", piece = "relic_forest.tall_plants", x = 112, y = 0, z = -132, f = 283, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_105", piece = "mt_battle.sprout", x = 112, y = 0, z = 30, f = 129, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_106", piece = "mt_battle.leaf_plant", x = 102, y = 0, z = 64, f = 233, scale = 1.16, solid = false }, -- legends19 area dressing
    { id = "d19_107", piece = "mt_battle.flower_pink", x = 106, y = 0, z = 83, f = 134, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_108", piece = "mt_battle.bush_a", x = 116, y = 0, z = 142, f = 40, scale = 1.10, solid = false }, -- legends19 area dressing
    { id = "d19_109", piece = "mt_battle.flower_orange", x = 113, y = 0, z = 155, f = 150, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_110", piece = "mt_battle.leaf_plant", x = 101, y = 0, z = 182, f = 254, scale = 1.03, solid = false }, -- legends19 area dressing
    { id = "d19_111", piece = "relic_forest.tall_plants", x = 129, y = 0, z = -207, f = 306, scale = 1.08, solid = false }, -- legends19 area dressing
    { id = "d19_112", piece = "mt_battle.fern_a", x = 142, y = 0, z = -126, f = 87, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_113", piece = "mt_battle.flower_orange", x = 128, y = 0, z = -102, f = 155, scale = 1.18, solid = false }, -- legends19 area dressing
    { id = "d19_114", piece = "mt_battle.leaf_plant", x = 140, y = 0, z = -79, f = 5, scale = 1.19, solid = false }, -- legends19 area dressing
    { id = "d19_115", piece = "mt_battle.flower_orange", x = 138, y = 0, z = -52, f = 8, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_116", piece = "mt_battle.flower_pink", x = 140, y = 0, z = 7, f = 281, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_117", piece = "mt_battle.fern_a", x = 134, y = 0, z = 49, f = 334, scale = 0.95, solid = false }, -- legends19 area dressing
    { id = "d19_118", piece = "relic_forest.tall_plants", x = 129, y = 0, z = 80, f = 278, scale = 0.85, solid = false }, -- legends19 area dressing
    { id = "d19_119", piece = "mt_battle.flower_orange", x = 169, y = 0, z = -3, f = 204, scale = 1.20, solid = false }, -- legends19 area dressing
    { id = "d19_120", piece = "mt_battle.leaf_plant", x = 163, y = 0, z = 29, f = 60, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_121", piece = "mt_battle.flower_pink", x = 188, y = 0, z = -203, f = 349, scale = 0.82, solid = false }, -- legends19 area dressing
    { id = "d19_122", piece = "mt_battle.flower_pink", x = 185, y = 0, z = -177, f = 53, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_123", piece = "mt_battle.flower_orange", x = 197, y = 0, z = -39, f = 20, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_124", piece = "mt_battle.leaf_plant", x = 189, y = 0, z = 12, f = 188, scale = 1.11, solid = false }, -- legends19 area dressing
    { id = "d19_125", piece = "mt_battle.flower_pink", x = 216, y = 0, z = -228, f = 278, scale = 0.90, solid = false }, -- legends19 area dressing
    { id = "d19_126", piece = "mt_battle.flower_pink", x = 218, y = 0, z = -200, f = 164, scale = 1.14, solid = false }, -- legends19 area dressing
    { id = "d19_127", piece = "mt_battle.leaf_plant", x = 216, y = 0, z = -71, f = 128, scale = 0.89, solid = false }, -- legends19 area dressing
    { id = "d19_128", piece = "relic_forest.tall_plants", x = 209, y = 0, z = -50, f = 187, scale = 1.13, solid = false }, -- legends19 area dressing
    { id = "d19_129", piece = "mt_battle.flower_pink", x = 209, y = 0, z = -25, f = 350, scale = 1.02, solid = false }, -- legends19 area dressing
    { id = "d19_130", piece = "mt_battle.sprout", x = 220, y = 0, z = 2, f = 203, scale = 0.92, solid = false }, -- legends19 area dressing
    { id = "d19_131", piece = "mt_battle.fern_a", x = 240, y = 0, z = -234, f = 201, scale = 1.04, solid = false }, -- legends19 area dressing
    { id = "d19_132", piece = "relic_forest.tall_plants", x = 238, y = 0, z = -204, f = 126, scale = 0.87, solid = false }, -- legends19 area dressing
    { id = "d19_133", piece = "mt_battle.flower_orange", x = 236, y = 0, z = -176, f = 143, scale = 0.72, solid = false }, -- legends19 area dressing
    { id = "d19_134", piece = "mt_battle.flower_orange", x = 247, y = 0, z = -65, f = 27, scale = 0.84, solid = false }, -- legends19 area dressing
    { id = "d19_135", piece = "mt_battle.sprout", x = 244, y = 0, z = -49, f = 254, scale = 0.94, solid = false }, -- legends19 area dressing
    { id = "d19_136", piece = "mt_battle.bush_a", x = 239, y = 0, z = -16, f = 175, scale = 1.15, solid = false }, -- legends19 area dressing
    { id = "d19_137", piece = "mt_battle.flower_orange", x = 237, y = 0, z = -2, f = 123, scale = 0.71, solid = false }, -- legends19 area dressing
    { id = "d19_138", piece = "relic_forest.tall_plants", x = 275, y = 0, z = -167, f = 286, scale = 0.81, solid = false }, -- legends19 area dressing
    { id = "d19_139", piece = "mt_battle.fern_a", x = 291, y = 0, z = -201, f = 307, scale = 1.00, solid = false }, -- legends19 area dressing
    { id = "d19_140", piece = "original3.cactus_barrel", x = -244, y = 0, z = 68, f = 174, scale = 0.57 }, -- legends19 area dressing
    { id = "d19_141", piece = "mt_battle.bush_c", x = -132, y = 0, z = -226, f = 114, scale = 0.80 }, -- legends19 area dressing
    { id = "d19_142", piece = "mt_battle.bush_e", x = -125, y = 0, z = -181, f = 136, scale = 0.78 }, -- legends19 area dressing
    { id = "d19_143", piece = "agate.stump", x = -116, y = 0, z = -130, f = 340, scale = 0.56 }, -- legends19 area dressing
    { id = "d19_144", piece = "mt_battle.bush_e", x = -118, y = 0, z = 97, f = 109, scale = 0.85 }, -- legends19 area dressing
    { id = "d19_145", piece = "mt_battle.bush_e", x = -118, y = 0, z = 172, f = 246, scale = 0.85 }, -- legends19 area dressing
    { id = "d19_146", piece = "original3.cactus_barrel", x = -73, y = 0, z = -279, f = 77, scale = 0.72 }, -- legends19 area dressing
    { id = "d19_147", piece = "agate.stump", x = -70, y = 0, z = -212, f = 207, scale = 0.88 }, -- legends19 area dressing
    { id = "d19_148", piece = "mt_battle.bush_e", x = 47, y = 0, z = -190, f = 317, scale = 0.65 }, -- legends19 area dressing
    { id = "d19_149", piece = "original3.cactus_barrel", x = 112, y = 0, z = 77, f = 61, scale = 0.87 }, -- legends19 area dressing
    { id = "d19_150", piece = "mt_battle.bush_e", x = 132, y = 0, z = 114, f = 310, scale = 0.73 }, -- legends19 area dressing
    { id = "d19_151", piece = "mt_battle.bush_c", x = 185, y = 0, z = 18, f = 159, scale = 0.82 }, -- legends19 area dressing
    { id = "d19_152", piece = "original3.cactus_barrel", x = 214, y = 0, z = 11, f = 270, scale = 0.65 }, -- legends19 area dressing
    { id = "d19_153", piece = "agate.root_knot", x = 261, y = 0, z = -218, f = 298, scale = 0.63 }, -- legends19 area dressing
    { id = "d19_154", piece = "mt_battle.fern_cluster_a", x = 232, y = 0, z = -210, f = 161, scale = 0.65 }, -- legends19 area dressing
    { id = "d19_155", piece = "agate.root_knot", x = -265, y = 0, z = -39, f = 275, scale = 0.60 }, -- legends19 area dressing
    -- legends19 the canopy wood (lua16/forest16.lua, kept to the wood: north / east / the west corner)
    { id = "w19_3", piece = "relic_forest.bough_a", x = -304, y = 47, z = -85, f = 18, scale = 0.90, solid = false }, -- legends19 canopy wood
    { id = "w19_5", piece = "relic_forest.tree_tall_b", x = -253, y = 0, z = -88, f = 94, scale = 0.84 }, -- legends19 canopy wood
    { id = "w19_6", piece = "relic_forest.canopy_a", x = -262, y = 84, z = -85, f = 203, scale = 1.46, solid = false }, -- legends19 canopy wood
    { id = "w19_7", piece = "relic_forest.bough_a", x = -246, y = 40, z = -83, f = 237, scale = 0.87, solid = false }, -- legends19 canopy wood
    { id = "w19_21", piece = "mt_battle.bush_a", x = -213, y = 0, z = -87, f = 274, scale = 0.89, solid = false }, -- legends19 canopy wood
    { id = "w19_44", piece = "relic_forest.tree_tall_d", x = -117, y = 0, z = -248, f = 206, scale = 1.20 }, -- legends19 canopy wood
    { id = "w19_45", piece = "relic_forest.canopy_a", x = -124, y = 76, z = -257, f = 40, scale = 1.09, solid = false }, -- legends19 canopy wood
    { id = "w19_46", piece = "relic_forest.bough_a", x = -116, y = 34, z = -254, f = 96, scale = 0.91, solid = false }, -- legends19 canopy wood
    { id = "w19_47", piece = "mt_battle.bush_c", x = -126, y = 0, z = -238, f = 204, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_48", piece = "mt_battle.fern_cluster_a", x = -114, y = 0, z = -231, f = 234, scale = 0.72, solid = false }, -- legends19 canopy wood
    { id = "w19_49", piece = "relic_forest.tree_pine_d", x = -122, y = 0, z = -202, f = 317, scale = 0.83 }, -- legends19 canopy wood
    { id = "w19_50", piece = "relic_forest.canopy_a", x = -122, y = 78, z = -203, f = 156, scale = 1.03, solid = false }, -- legends19 canopy wood
    { id = "w19_51", piece = "relic_forest.bough_a", x = -121, y = 43, z = -194, f = 191, scale = 0.90, solid = false }, -- legends19 canopy wood
    { id = "w19_52", piece = "mt_battle.bush_c", x = -110, y = 0, z = -207, f = 242, scale = 0.89, solid = false }, -- legends19 canopy wood
    { id = "w19_53", piece = "relic_forest.tree_tall_a", x = -122, y = 0, z = -172, f = 256, scale = 0.96 }, -- legends19 canopy wood
    { id = "w19_54", piece = "relic_forest.canopy_b", x = -127, y = 95, z = -181, f = 276, scale = 1.20, solid = false }, -- legends19 canopy wood
    { id = "w19_55", piece = "relic_forest.bough_a", x = -120, y = 43, z = -179, f = 9, scale = 1.04, solid = false }, -- legends19 canopy wood
    { id = "w19_57", piece = "relic_forest.tall_plants", x = -111, y = 0, z = -168, f = 222, scale = 1.20, solid = false }, -- legends19 canopy wood
    { id = "w19_84", piece = "relic_forest.tree_pine_d", x = -82, y = 0, z = -308, f = 137, scale = 0.84 }, -- legends19 canopy wood
    { id = "w19_85", piece = "relic_forest.canopy_a", x = -84, y = 81, z = -314, f = 54, scale = 1.49, solid = false }, -- legends19 canopy wood
    { id = "w19_86", piece = "relic_forest.tall_plants", x = -91, y = 0, z = -301, f = 235, scale = 1.19, solid = false }, -- legends19 canopy wood
    { id = "w19_87", piece = "mt_battle.leaf_plant", x = -67, y = 0, z = -315, f = 191, scale = 1.00, solid = false }, -- legends19 canopy wood
    { id = "w19_88", piece = "relic_forest.tree_tall_c", x = -78, y = 0, z = -252, f = 138, scale = 0.85 }, -- legends19 canopy wood
    { id = "w19_89", piece = "relic_forest.canopy_a", x = -68, y = 93, z = -242, f = 76, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_90", piece = "relic_forest.bough_a", x = -84, y = 46, z = -248, f = 171, scale = 0.87, solid = false }, -- legends19 canopy wood
    { id = "w19_91", piece = "mt_battle.bush_c", x = -81, y = 0, z = -236, f = 95, scale = 0.83, solid = false }, -- legends19 canopy wood
    { id = "w19_92", piece = "relic_forest.tall_plants", x = -93, y = 0, z = -242, f = 123, scale = 1.01, solid = false }, -- legends19 canopy wood
    { id = "w19_93", piece = "relic_forest.tree_tall_a", x = -86, y = 0, z = -220, f = 182, scale = 1.06 }, -- legends19 canopy wood
    { id = "w19_94", piece = "relic_forest.bough_a", x = -80, y = 35, z = -215, f = 43, scale = 1.08, solid = false }, -- legends19 canopy wood
    { id = "w19_95", piece = "mt_battle.fern_a", x = -83, y = 0, z = -209, f = 43, scale = 0.74, solid = false }, -- legends19 canopy wood
    { id = "w19_96", piece = "mt_battle.fern_a", x = -84, y = 0, z = -208, f = 86, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_97", piece = "relic_forest.tall_plants", x = -82, y = 0, z = -210, f = 155, scale = 1.04, solid = false }, -- legends19 canopy wood
    { id = "w19_100", piece = "mt_battle.fern_cluster_a", x = -70, y = 0, z = -174, f = 278, scale = 1.03, solid = false }, -- legends19 canopy wood
    { id = "w19_102", piece = "relic_forest.tall_plants", x = -92, y = 0, z = -167, f = 161, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_116", piece = "relic_forest.tree_tall_a", x = -33, y = 0, z = -291, f = 183, scale = 1.13 }, -- legends19 canopy wood
    { id = "w19_117", piece = "relic_forest.canopy_a", x = -38, y = 74, z = -300, f = 126, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_118", piece = "relic_forest.bough_a", x = -40, y = 43, z = -284, f = 324, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_119", piece = "relic_forest.tall_plants", x = -22, y = 0, z = -283, f = 206, scale = 1.01, solid = false }, -- legends19 canopy wood
    { id = "w19_120", piece = "mt_battle.fern_cluster_b", x = -29, y = 0, z = -303, f = 36, scale = 0.91, solid = false }, -- legends19 canopy wood
    { id = "w19_121", piece = "relic_forest.tree_tall_d", x = -36, y = 0, z = -263, f = 133, scale = 0.95 }, -- legends19 canopy wood
    { id = "w19_122", piece = "relic_forest.canopy_a", x = -38, y = 99, z = -272, f = 39, scale = 1.42, solid = false }, -- legends19 canopy wood
    { id = "w19_123", piece = "mt_battle.bush_c", x = -24, y = 0, z = -250, f = 248, scale = 0.86, solid = false }, -- legends19 canopy wood
    { id = "w19_124", piece = "relic_forest.tree_pine_c", x = -34, y = 0, z = -222, f = 78, scale = 0.79 }, -- legends19 canopy wood
    { id = "w19_125", piece = "mt_battle.fern_cluster_a", x = -46, y = 0, z = -210, f = 9, scale = 0.85, solid = false }, -- legends19 canopy wood
    { id = "w19_126", piece = "mt_battle.fern_cluster_b", x = -44, y = 0, z = -221, f = 80, scale = 0.94, solid = false }, -- legends19 canopy wood
    { id = "w19_127", piece = "mt_battle.bush_c", x = -18, y = 0, z = -224, f = 275, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_131", piece = "mt_battle.bush_a", x = -48, y = 0, z = -166, f = 344, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_148", piece = "relic_forest.tree_tall_d", x = -1, y = 0, z = -295, f = 358, scale = 0.90 }, -- legends19 canopy wood
    { id = "w19_149", piece = "relic_forest.bough_a", x = -4, y = 34, z = -298, f = 336, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_150", piece = "mt_battle.leaf_plant", x = 0, y = 0, z = -310, f = 247, scale = 0.92, solid = false }, -- legends19 canopy wood
    { id = "w19_151", piece = "mt_battle.fern_cluster_b", x = 4, y = 0, z = -304, f = 340, scale = 0.76, solid = false }, -- legends19 canopy wood
    { id = "w19_152", piece = "mt_battle.bush_a", x = -5, y = 0, z = -304, f = 207, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_153", piece = "relic_forest.tree_tall_d", x = 11, y = 0, z = -256, f = 9, scale = 0.94 }, -- legends19 canopy wood
    { id = "w19_154", piece = "relic_forest.canopy_a", x = 5, y = 75, z = -251, f = 318, scale = 1.16, solid = false }, -- legends19 canopy wood
    { id = "w19_155", piece = "relic_forest.bough_a", x = 3, y = 39, z = -258, f = 132, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_156", piece = "mt_battle.bush_e", x = 2, y = 0, z = -246, f = 122, scale = 0.90, solid = false }, -- legends19 canopy wood
    { id = "w19_157", piece = "relic_forest.tree_tall_c", x = 9, y = 0, z = -204, f = 67, scale = 0.86 }, -- legends19 canopy wood
    { id = "w19_158", piece = "relic_forest.canopy_a", x = 12, y = 92, z = -204, f = 201, scale = 1.37, solid = false }, -- legends19 canopy wood
    { id = "w19_159", piece = "mt_battle.fern_a", x = 0, y = 0, z = -210, f = 105, scale = 1.14, solid = false }, -- legends19 canopy wood
    { id = "w19_160", piece = "mt_battle.fern_a", x = 6, y = 0, z = -213, f = 131, scale = 0.76, solid = false }, -- legends19 canopy wood
    { id = "w19_165", piece = "relic_forest.tall_plants", x = 1, y = 0, z = -180, f = 54, scale = 0.72, solid = false }, -- legends19 canopy wood
    { id = "w19_166", piece = "relic_forest.tall_plants", x = -6, y = 0, z = -173, f = 225, scale = 0.83, solid = false }, -- legends19 canopy wood
    { id = "w19_167", piece = "relic_forest.tree_pine_b", x = 47, y = 0, z = -299, f = 177, scale = 0.89 }, -- legends19 canopy wood
    { id = "w19_168", piece = "mt_battle.fern_cluster_a", x = 50, y = 0, z = -285, f = 286, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_169", piece = "relic_forest.tree_pine_d", x = 49, y = 0, z = -246, f = 127, scale = 0.91 }, -- legends19 canopy wood
    { id = "w19_170", piece = "relic_forest.canopy_b", x = 46, y = 108, z = -250, f = 75, scale = 1.03, solid = false }, -- legends19 canopy wood
    { id = "w19_171", piece = "mt_battle.fern_a", x = 40, y = 0, z = -252, f = 273, scale = 0.75, solid = false }, -- legends19 canopy wood
    { id = "w19_172", piece = "mt_battle.bush_e", x = 41, y = 0, z = -230, f = 83, scale = 0.78, solid = false }, -- legends19 canopy wood
    { id = "w19_173", piece = "mt_battle.leaf_plant", x = 39, y = 0, z = -239, f = 120, scale = 0.95, solid = false }, -- legends19 canopy wood
    { id = "w19_174", piece = "relic_forest.tree_pine_c", x = 43, y = 0, z = -211, f = 167, scale = 0.81 }, -- legends19 canopy wood
    { id = "w19_175", piece = "relic_forest.canopy_b", x = 34, y = 101, z = -213, f = 309, scale = 1.29, solid = false }, -- legends19 canopy wood
    { id = "w19_176", piece = "relic_forest.bough_a", x = 45, y = 35, z = -207, f = 321, scale = 0.88, solid = false }, -- legends19 canopy wood
    { id = "w19_177", piece = "mt_battle.bush_c", x = 39, y = 0, z = -196, f = 189, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_178", piece = "relic_forest.tree_tall_c", x = 58, y = 0, z = -172, f = 261, scale = 0.75 }, -- legends19 canopy wood
    { id = "w19_179", piece = "relic_forest.canopy_a", x = 56, y = 71, z = -168, f = 203, scale = 1.08, solid = false }, -- legends19 canopy wood
    { id = "w19_180", piece = "relic_forest.bough_a", x = 55, y = 39, z = -172, f = 236, scale = 0.85, solid = false }, -- legends19 canopy wood
    { id = "w19_181", piece = "mt_battle.bush_a", x = 47, y = 0, z = -171, f = 327, scale = 0.95, solid = false }, -- legends19 canopy wood
    { id = "w19_201", piece = "relic_forest.tree_tall_a", x = 98, y = 0, z = -303, f = 218, scale = 1.11 }, -- legends19 canopy wood
    { id = "w19_202", piece = "relic_forest.canopy_a", x = 88, y = 88, z = -313, f = 78, scale = 1.06, solid = false }, -- legends19 canopy wood
    { id = "w19_203", piece = "relic_forest.bough_a", x = 93, y = 42, z = -305, f = 92, scale = 0.86, solid = false }, -- legends19 canopy wood
    { id = "w19_204", piece = "mt_battle.bush_e", x = 91, y = 0, z = -315, f = 160, scale = 1.07, solid = false }, -- legends19 canopy wood
    { id = "w19_205", piece = "mt_battle.fern_cluster_b", x = 80, y = 0, z = -301, f = 267, scale = 1.06, solid = false }, -- legends19 canopy wood
    { id = "w19_206", piece = "relic_forest.tree_tall_b", x = 101, y = 0, z = -261, f = 259, scale = 0.77 }, -- legends19 canopy wood
    { id = "w19_207", piece = "mt_battle.fern_cluster_b", x = 107, y = 0, z = -247, f = 288, scale = 1.13, solid = false }, -- legends19 canopy wood
    { id = "w19_208", piece = "mt_battle.bush_c", x = 107, y = 0, z = -250, f = 189, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_209", piece = "mt_battle.fern_cluster_b", x = 112, y = 0, z = -265, f = 106, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_210", piece = "relic_forest.tree_pine_a", x = 94, y = 0, z = -219, f = 163, scale = 0.93 }, -- legends19 canopy wood
    { id = "w19_211", piece = "relic_forest.canopy_a", x = 102, y = 99, z = -221, f = 65, scale = 1.48, solid = false }, -- legends19 canopy wood
    { id = "w19_212", piece = "mt_battle.fern_cluster_a", x = 106, y = 0, z = -219, f = 94, scale = 1.14, solid = false }, -- legends19 canopy wood
    { id = "w19_213", piece = "relic_forest.tree_pine_d", x = 87, y = 0, z = -162, f = 103, scale = 0.95 }, -- legends19 canopy wood
    { id = "w19_214", piece = "relic_forest.canopy_a", x = 81, y = 70, z = -157, f = 227, scale = 1.42, solid = false }, -- legends19 canopy wood
    { id = "w19_215", piece = "relic_forest.bough_a", x = 85, y = 48, z = -168, f = 28, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_216", piece = "mt_battle.bush_e", x = 96, y = 0, z = -170, f = 151, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_217", piece = "relic_forest.tree_pine_c", x = 100, y = 0, z = -127, f = 20, scale = 0.95 }, -- legends19 canopy wood
    { id = "w19_218", piece = "relic_forest.canopy_a", x = 94, y = 77, z = -134, f = 106, scale = 1.34, solid = false }, -- legends19 canopy wood
    { id = "w19_222", piece = "mt_battle.leaf_plant", x = 117, y = 0, z = -89, f = 238, scale = 0.72, solid = false }, -- legends19 canopy wood
    { id = "w19_248", piece = "relic_forest.tree_tall_d", x = 143, y = 0, z = -175, f = 185, scale = 1.08 }, -- legends19 canopy wood
    { id = "w19_249", piece = "relic_forest.canopy_b", x = 136, y = 104, z = -168, f = 210, scale = 1.41, solid = false }, -- legends19 canopy wood
    { id = "w19_250", piece = "mt_battle.bush_e", x = 133, y = 0, z = -170, f = 70, scale = 0.87, solid = false }, -- legends19 canopy wood
    { id = "w19_251", piece = "relic_forest.tree_pine_a", x = 136, y = 0, z = -123, f = 11, scale = 1.04 }, -- legends19 canopy wood
    { id = "w19_252", piece = "mt_battle.leaf_plant", x = 124, y = 0, z = -133, f = 300, scale = 0.72, solid = false }, -- legends19 canopy wood
    { id = "w19_253", piece = "mt_battle.leaf_plant", x = 147, y = 0, z = -117, f = 339, scale = 1.13, solid = false }, -- legends19 canopy wood
    { id = "w19_254", piece = "relic_forest.tree_pine_b", x = 142, y = 0, z = -72, f = 172, scale = 0.78 }, -- legends19 canopy wood
    { id = "w19_255", piece = "mt_battle.bush_e", x = 155, y = 0, z = -63, f = 315, scale = 0.84, solid = false }, -- legends19 canopy wood
    { id = "w19_256", piece = "mt_battle.fern_cluster_b", x = 136, y = 0, z = -81, f = 335, scale = 0.81, solid = false }, -- legends19 canopy wood
    { id = "w19_257", piece = "relic_forest.tree_tall_c", x = 141, y = 0, z = 9, f = 76, scale = 0.92 }, -- legends19 canopy wood
    { id = "w19_258", piece = "relic_forest.canopy_b", x = 138, y = 72, z = 2, f = 31, scale = 1.06, solid = false }, -- legends19 canopy wood
    { id = "w19_259", piece = "mt_battle.leaf_plant", x = 134, y = 0, z = -5, f = 142, scale = 1.18, solid = false }, -- legends19 canopy wood
    { id = "w19_263", piece = "relic_forest.tree_tall_a", x = 179, y = 0, z = -159, f = 293, scale = 1.15 }, -- legends19 canopy wood
    { id = "w19_264", piece = "relic_forest.canopy_a", x = 182, y = 75, z = -155, f = 177, scale = 1.13, solid = false }, -- legends19 canopy wood
    { id = "w19_265", piece = "relic_forest.bough_a", x = 182, y = 46, z = -160, f = 243, scale = 0.92, solid = false }, -- legends19 canopy wood
    { id = "w19_266", piece = "mt_battle.fern_cluster_b", x = 190, y = 0, z = -147, f = 333, scale = 0.90, solid = false }, -- legends19 canopy wood
    { id = "w19_267", piece = "relic_forest.tree_pine_d", x = 188, y = 0, z = -35, f = 117, scale = 1.00 }, -- legends19 canopy wood
    { id = "w19_268", piece = "mt_battle.bush_a", x = 198, y = 0, z = -37, f = 96, scale = 0.77, solid = false }, -- legends19 canopy wood
    { id = "w19_269", piece = "relic_forest.tall_plants", x = 184, y = 0, z = -22, f = 279, scale = 0.80, solid = false }, -- legends19 canopy wood
    { id = "w19_270", piece = "relic_forest.tree_pine_a", x = 174, y = 0, z = -1, f = 163, scale = 0.88 }, -- legends19 canopy wood
    { id = "w19_271", piece = "mt_battle.fern_cluster_b", x = 163, y = 0, z = -4, f = 237, scale = 1.09, solid = false }, -- legends19 canopy wood
    { id = "w19_272", piece = "relic_forest.tall_plants", x = 170, y = 0, z = 14, f = 307, scale = 1.17, solid = false }, -- legends19 canopy wood
    { id = "w19_273", piece = "mt_battle.fern_cluster_a", x = 185, y = 0, z = -12, f = 135, scale = 0.81, solid = false }, -- legends19 canopy wood
    { id = "w19_274", piece = "relic_forest.tree_pine_d", x = 225, y = 0, z = -218, f = 305, scale = 1.12 }, -- legends19 canopy wood
    { id = "w19_275", piece = "relic_forest.canopy_a", x = 221, y = 109, z = -210, f = 338, scale = 1.44, solid = false }, -- legends19 canopy wood
    { id = "w19_276", piece = "relic_forest.bough_a", x = 221, y = 45, z = -214, f = 88, scale = 0.88, solid = false }, -- legends19 canopy wood
    { id = "w19_277", piece = "mt_battle.fern_cluster_b", x = 211, y = 0, z = -222, f = 106, scale = 0.93, solid = false }, -- legends19 canopy wood
    { id = "w19_278", piece = "mt_battle.fern_cluster_a", x = 225, y = 0, z = -230, f = 193, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_279", piece = "relic_forest.tree_pine_d", x = 231, y = 0, z = -80, f = 167, scale = 1.03 }, -- legends19 canopy wood
    { id = "w19_280", piece = "relic_forest.canopy_b", x = 237, y = 104, z = -70, f = 333, scale = 1.07, solid = false }, -- legends19 canopy wood
    { id = "w19_281", piece = "mt_battle.fern_cluster_a", x = 237, y = 0, z = -89, f = 171, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_282", piece = "relic_forest.tree_pine_c", x = 224, y = 0, z = -44, f = 260, scale = 0.85 }, -- legends19 canopy wood
    { id = "w19_283", piece = "relic_forest.canopy_a", x = 232, y = 95, z = -42, f = 349, scale = 1.03, solid = false }, -- legends19 canopy wood
    { id = "w19_284", piece = "relic_forest.bough_a", x = 228, y = 45, z = -41, f = 183, scale = 1.04, solid = false }, -- legends19 canopy wood
    { id = "w19_285", piece = "mt_battle.bush_e", x = 208, y = 0, z = -39, f = 124, scale = 1.18, solid = false }, -- legends19 canopy wood
    { id = "w19_286", piece = "mt_battle.bush_a", x = 225, y = 0, z = -30, f = 270, scale = 1.05, solid = false }, -- legends19 canopy wood
    { id = "w19_287", piece = "mt_battle.fern_a", x = 230, y = 0, z = -36, f = 289, scale = 1.01, solid = false }, -- legends19 canopy wood
    { id = "w19_288", piece = "relic_forest.tree_pine_b", x = 222, y = 0, z = 1, f = 167, scale = 0.83 }, -- legends19 canopy wood
    { id = "w19_289", piece = "relic_forest.canopy_a", x = 230, y = 96, z = 6, f = 279, scale = 1.33, solid = false }, -- legends19 canopy wood
    { id = "w19_290", piece = "relic_forest.bough_a", x = 219, y = 48, z = 0, f = 113, scale = 0.85, solid = false }, -- legends19 canopy wood
    { id = "w19_291", piece = "mt_battle.leaf_plant", x = 208, y = 0, z = -6, f = 284, scale = 1.06, solid = false }, -- legends19 canopy wood
    { id = "w19_292", piece = "mt_battle.bush_a", x = 228, y = 0, z = -7, f = 255, scale = 0.73, solid = false }, -- legends19 canopy wood
    { id = "w19_293", piece = "mt_battle.bush_c", x = 221, y = 0, z = -13, f = 114, scale = 1.04, solid = false }, -- legends19 canopy wood
    { id = "w19_294", piece = "relic_forest.tree_pine_d", x = 264, y = 0, z = -220, f = 311, scale = 0.81 }, -- legends19 canopy wood
    { id = "w19_295", piece = "mt_battle.fern_a", x = 257, y = 0, z = -231, f = 172, scale = 0.95, solid = false }, -- legends19 canopy wood
    { id = "w19_296", piece = "relic_forest.tree_pine_d", x = 271, y = 0, z = -178, f = 195, scale = 1.12 }, -- legends19 canopy wood
    { id = "w19_297", piece = "relic_forest.canopy_a", x = 277, y = 81, z = -181, f = 15, scale = 1.27, solid = false }, -- legends19 canopy wood
    { id = "w19_298", piece = "mt_battle.fern_cluster_a", x = 275, y = 0, z = -165, f = 272, scale = 0.88, solid = false }, -- legends19 canopy wood
    { id = "w19_299", piece = "relic_forest.tall_plants", x = 255, y = 0, z = -172, f = 359, scale = 1.02, solid = false }, -- legends19 canopy wood
    { id = "w19_300", piece = "relic_forest.tree_pine_d", x = 272, y = 0, z = -125, f = 88, scale = 0.83 }, -- legends19 canopy wood
    { id = "w19_301", piece = "relic_forest.canopy_a", x = 272, y = 80, z = -131, f = 131, scale = 1.29, solid = false }, -- legends19 canopy wood
    { id = "w19_302", piece = "relic_forest.tall_plants", x = 278, y = 0, z = -132, f = 49, scale = 1.19, solid = false }, -- legends19 canopy wood
    { id = "w19_303", piece = "relic_forest.tree_pine_b", x = 264, y = 0, z = -84, f = 17, scale = 1.04 }, -- legends19 canopy wood
    { id = "w19_304", piece = "relic_forest.bough_a", x = 260, y = 48, z = -88, f = 130, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_305", piece = "mt_battle.fern_cluster_a", x = 249, y = 0, z = -93, f = 48, scale = 1.08, solid = false }, -- legends19 canopy wood
    { id = "w19_306", piece = "mt_battle.fern_cluster_a", x = 276, y = 0, z = -77, f = 238, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_309", piece = "relic_forest.root_snake", x = 236, y = 0, z = -139, f = 151, scale = 0.77, solid = false }, -- legends19 canopy wood
    { id = "w19_314", piece = "mt_battle.bush_a", x = -262, y = 0, z = -101, f = 48, scale = 0.80, solid = false }, -- legends19 canopy wood
    { id = "w19_317", piece = "mt_battle.fern_a", x = -241, y = 0, z = -88, f = 355, scale = 0.71, solid = false }, -- legends19 canopy wood
    { id = "w19_335", piece = "mt_battle.fern_cluster_b", x = -126, y = 0, z = -239, f = 220, scale = 0.86, solid = false }, -- legends19 canopy wood
    { id = "w19_336", piece = "mt_battle.fern_cluster_a", x = -126, y = 0, z = -214, f = 46, scale = 0.61, solid = false }, -- legends19 canopy wood
    { id = "w19_338", piece = "mt_battle.bush_a", x = -108, y = 0, z = -191, f = 268, scale = 0.94, solid = false }, -- legends19 canopy wood
    { id = "w19_345", piece = "mt_battle.bush_c", x = -81, y = 0, z = -267, f = 140, scale = 0.79, solid = false }, -- legends19 canopy wood
    { id = "w19_353", piece = "mt_battle.bush_e", x = -64, y = 0, z = -244, f = 263, scale = 0.84, solid = false }, -- legends19 canopy wood
    { id = "w19_354", piece = "mt_battle.fern_cluster_b", x = -68, y = 0, z = -214, f = 17, scale = 0.95, solid = false }, -- legends19 canopy wood
    { id = "w19_355", piece = "mt_battle.bush_c", x = -57, y = 0, z = -165, f = 346, scale = 0.65, solid = false }, -- legends19 canopy wood
    { id = "w19_362", piece = "mt_battle.bush_c", x = -45, y = 0, z = -312, f = 94, scale = 1.01, solid = false }, -- legends19 canopy wood
    { id = "w19_371", piece = "mt_battle.fern_cluster_b", x = -20, y = 0, z = -302, f = 270, scale = 0.60, solid = false }, -- legends19 canopy wood
    { id = "w19_372", piece = "mt_battle.fern_cluster_a", x = -16, y = 0, z = -264, f = 325, scale = 0.74, solid = false }, -- legends19 canopy wood
    { id = "w19_379", piece = "mt_battle.fern_cluster_b", x = 6, y = 0, z = -307, f = 25, scale = 0.69, solid = false }, -- legends19 canopy wood
    { id = "w19_380", piece = "relic_forest.tall_plants", x = 2, y = 0, z = -187, f = 122, scale = 0.69, solid = false }, -- legends19 canopy wood
    { id = "w19_381", piece = "mt_battle.fern_a", x = 8, y = 0, z = -176, f = 3, scale = 0.80, solid = false }, -- legends19 canopy wood
    { id = "w19_385", piece = "mt_battle.fern_cluster_a", x = 20, y = 0, z = -282, f = 83, scale = 0.80, solid = false }, -- legends19 canopy wood
    { id = "w19_386", piece = "mt_battle.fern_cluster_a", x = 26, y = 0, z = -256, f = 288, scale = 0.73, solid = false }, -- legends19 canopy wood
    { id = "w19_387", piece = "mt_battle.bush_c", x = 30, y = 0, z = -215, f = 35, scale = 0.79, solid = false }, -- legends19 canopy wood
    { id = "w19_397", piece = "mt_battle.fern_a", x = 45, y = 0, z = -286, f = 273, scale = 0.97, solid = false }, -- legends19 canopy wood
    { id = "w19_398", piece = "mt_battle.bush_e", x = 51, y = 0, z = -195, f = 261, scale = 0.67, solid = false }, -- legends19 canopy wood
    { id = "w19_406", piece = "relic_forest.tall_plants", x = 70, y = 0, z = -258, f = 253, scale = 0.97, solid = false }, -- legends19 canopy wood
    { id = "w19_407", piece = "mt_battle.bush_e", x = 73, y = 0, z = -200, f = 339, scale = 0.98, solid = false }, -- legends19 canopy wood
    { id = "w19_415", piece = "mt_battle.fern_cluster_a", x = 91, y = 0, z = -237, f = 63, scale = 0.66, solid = false }, -- legends19 canopy wood
    { id = "w19_418", piece = "relic_forest.tall_plants", x = 99, y = 0, z = 27, f = 147, scale = 0.80, solid = false }, -- legends19 canopy wood
    { id = "w19_423", piece = "mt_battle.leaf_plant", x = 113, y = 0, z = -259, f = 170, scale = 1.04, solid = false }, -- legends19 canopy wood
    { id = "w19_424", piece = "mt_battle.bush_e", x = 119, y = 0, z = -215, f = 119, scale = 0.97, solid = false }, -- legends19 canopy wood
    { id = "w19_425", piece = "mt_battle.fern_cluster_b", x = 115, y = 0, z = -167, f = 167, scale = 1.01, solid = false }, -- legends19 canopy wood
    { id = "w19_426", piece = "mt_battle.bush_c", x = 116, y = 0, z = -129, f = 356, scale = 0.74, solid = false }, -- legends19 canopy wood
    { id = "w19_427", piece = "mt_battle.fern_a", x = 112, y = 0, z = -114, f = 85, scale = 0.79, solid = false }, -- legends19 canopy wood
    { id = "w19_433", piece = "mt_battle.bush_a", x = 144, y = 0, z = -100, f = 257, scale = 0.76, solid = false }, -- legends19 canopy wood
    { id = "w19_434", piece = "mt_battle.bush_c", x = 135, y = 0, z = -83, f = 172, scale = 0.74, solid = false }, -- legends19 canopy wood
    { id = "w19_435", piece = "relic_forest.tall_plants", x = 129, y = 0, z = -44, f = 286, scale = 0.69, solid = false }, -- legends19 canopy wood
    { id = "w19_436", piece = "mt_battle.leaf_plant", x = 163, y = 0, z = -131, f = 174, scale = 0.86, solid = false }, -- legends19 canopy wood
    { id = "w19_437", piece = "mt_battle.bush_a", x = 164, y = 0, z = -61, f = 309, scale = 1.06, solid = false }, -- legends19 canopy wood
    { id = "w19_438", piece = "mt_battle.bush_c", x = 165, y = 0, z = -23, f = 38, scale = 1.00, solid = false }, -- legends19 canopy wood
    { id = "w19_439", piece = "mt_battle.bush_c", x = 180, y = 0, z = -190, f = 128, scale = 0.86, solid = false }, -- legends19 canopy wood
    { id = "w19_440", piece = "mt_battle.fern_a", x = 185, y = 0, z = -11, f = 109, scale = 0.99, solid = false }, -- legends19 canopy wood
    { id = "w19_441", piece = "relic_forest.tall_plants", x = 186, y = 0, z = 3, f = 163, scale = 0.72, solid = false }, -- legends19 canopy wood
    { id = "w19_442", piece = "mt_battle.fern_cluster_b", x = 174, y = 0, z = 21, f = 20, scale = 0.66, solid = false }, -- legends19 canopy wood
    { id = "w19_443", piece = "mt_battle.bush_c", x = 202, y = 0, z = -33, f = 216, scale = 0.82, solid = false }, -- legends19 canopy wood
    { id = "w19_444", piece = "relic_forest.tall_plants", x = 207, y = 0, z = -3, f = 102, scale = 0.75, solid = false }, -- legends19 canopy wood
    { id = "w19_445", piece = "mt_battle.fern_a", x = 204, y = 0, z = 18, f = 232, scale = 1.10, solid = false }, -- legends19 canopy wood
    { id = "w19_446", piece = "mt_battle.bush_c", x = 227, y = 0, z = -235, f = 133, scale = 0.63, solid = false }, -- legends19 canopy wood
    { id = "w19_447", piece = "mt_battle.bush_a", x = 226, y = 0, z = -65, f = 128, scale = 0.81, solid = false }, -- legends19 canopy wood
    { id = "w19_448", piece = "mt_battle.leaf_plant", x = 243, y = 0, z = -224, f = 288, scale = 0.77, solid = false }, -- legends19 canopy wood
    { id = "w19_449", piece = "mt_battle.fern_cluster_a", x = 273, y = 0, z = -199, f = 316, scale = 0.90, solid = false }, -- legends19 canopy wood
    { id = "w19_450", piece = "mt_battle.fern_cluster_b", x = 274, y = 0, z = -150, f = 262, scale = 0.64, solid = false }, -- legends19 canopy wood
    { id = "w19_451", piece = "mt_battle.fern_cluster_a", x = 275, y = 0, z = -65, f = 334, scale = 0.89, solid = false }, -- legends19 canopy wood
    { id = "w19_452", piece = "mt_battle.leaf_plant", x = 296, y = 0, z = -129, f = 60, scale = 0.77, solid = false }, -- legends19 canopy wood
  },
  doors = {
    { id = "to_mesa", x = 0, y = 40, z = 300, r = 14, to = { room = "plus:lq09_mesa", entry = 4 } },
  },
  finds = {
    { id = "bv_find_isle", x = 26, y = 0, z = -44, item = 98, n = 1 },                   -- LEAF STONE under the OLD BLOOM (legends20: off the moat's edge - it lay in the water)
    { id = "bv_find_wood", x = 210, y = 0, z = -170, item = 32, n = 2, hidden = true },  -- HEAL POWDER x2 in the wood (hidden)
  },
}
