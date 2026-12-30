-- COLOSSEUM+ CPLUS-LEAGUE-3 (tag "-- league3") room "plus:vr_spring": VICTORY ROAD 6 - THE WELLSPRING (COLOSSEUM_PLUS.md
-- 50.3), the MID-CAVE REST. Wes comes up from THE DROWNED GALLERY's light shaft in the SPRING POOL (south-west; its dark
-- middle DIVEs back down). On the camp floor the Orre Rangers keep WELLSPRING CAMP: CAMP KEEPER ODELL (REST + SAVE by
-- the fire), SUPPLY CLERK PIM (the mart), RANGER TAMSIN (the rope lines), and the warm WELLSPRING itself (A: a full heal).
-- The way on is up the spring's STEPPED FACE (ROCK CLIMB, hm/HmObstacles `climb`) to THE SPRING HEAD (40), where
-- VETERAN HOLLIS waits; past it the rangers' rope line up the GREAT FACE (VR 7, a later round) is a closed gate until
-- `league.vr_part3`. No FLY point (FLY never lands in caves).
-- A NEW layout (plus/ocean/OceanShape: the camp at 4, the pool at 0, the head at 40) ASSEMBLED BY REFERENCE (the Kyogre
-- caves' rock, Phenac's sand, the library's tents, campfire, crates, lanterns, reeds). Original data only.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local Y, TOP = 4, 40
local function ring(cx, cz, r, n, wob)
  local t = {}
  for i = 0, n - 1 do
    local a = i / n * math.pi * 2
    local k = r * (1 + (wob or 0) * math.sin(a * 3 + 0.4))
    t[#t + 1] = { math.floor(cx + math.cos(a) * k + 0.5), math.floor(cz + math.sin(a) * k + 0.5) }
  end
  return t
end
local POOL = ring(-136, 172, 62, 14, 0.1)
local DEEP = ring(-140, 178, 20, 8, 0.1)
local WARM = ring(126, 196, 20, 10, 0.12)
-- league4 (user: "no opening at the top - he goes through a wall"): the camp ran to z -100 and the head began at -108..-124,
-- so a thin band of rock between them drew as a tall overhanging wall over the climb. Now the camp runs on UNDER the head
-- (to -128) and the head, painted after, ends on the line z -100 at the climb: the boundary is the head's 36 u LEDGE face
-- (open above), the climb's steps on its face, the head's floor right behind the lip
local CAMP = { { -230, 110 }, { -190, 70 }, { -210, 0 }, { -214, -128 }, { -120, -128 }, { 0, -128 }, { 120, -128 }, { 212, -128 },
  { 232, 0 }, { 230, 130 }, { 196, 238 }, { 80, 266 }, { -40, 262 }, { -150, 252 }, { -222, 200 } }
local HEAD = { { -200, -112 }, { -60, -104 }, { -20, -100 }, { 20, -100 }, { 60, -104 }, { 190, -116 }, { 214, -220 }, { 150, -296 }, { 60, -306 }, -- league4: z -100 at the climb
  { -60, -300 }, { -180, -262 } }
local PART3 = { flag = "league.vr_part3" }
return {
  kind = "room",
  id = "plus:vr_spring",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - WELLSPRING",
  densityClass = "cave",
  -- 1 = surfaced from THE DROWNED GALLERY (the spring pool, riding)
  entries = { { -140, 0, 178, 90 }, { 40, 40, -306, 0 } }, -- league4: 2 = back down the rope line from VR's EXIT (the head)
  ground = {
    kind = "cave", seatProps = true, x0 = -260, z0 = -350, x1 = 260, z1 = 290,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.015, 0.02, 0.03 },
    light = { amb = { 0.36, 0.36, 0.4 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.44, 0.44 } },
      pts = { { 30, 40, 120, 1.0, 0.66, 0.36, k = { 1, 0.003, 0.00008 } }, { 126, 30, 196, 0.6, 0.85, 1.0, k = { 1, 0.004, 0.0001 } },
        { -136, 30, 172, 0.4, 0.7, 1.0, k = { 1, 0.004, 0.0001 } }, { 0, 70, -220, 1.0, 0.76, 0.46, k = { 1, 0.003, 0.00008 } } } },
  },
  ocean = {
    shape = {
      cell = 8, simplify = 5, smoothTops = true, -- br3b: no `fill` (it closed the camp's 9-12 u standing rocks)
      areas = {
        { "poly", h = Y, pts = CAMP },                                    -- the camp floor
        { "poly", h = 0, pts = POOL },                                    -- THE SPRING POOL
        { "poly", h = TOP, pts = HEAD },                                  -- THE SPRING HEAD
        { "path", h = TOP, w = 40, pts = { { 40, -290 }, { 40, -340 } } }, -- the rope line's foot (the way on, closed)
        -- alcoves and rock teeth
        { "disc", 210, 200, 22, h = Y }, { "disc", -224, -40, 20, h = Y }, { "disc", -200, -200, 22, h = TOP }, { "disc", 200, -170, 18, h = TOP },
        -- (p3a: free-standing `cut` pillars drew as tall overhanging towers across the camera - the standing rocks are solid
        -- rock PIECES now, props vp_rk*)
        { "disc", 20, 278, 18, h = Y }, { "disc", -90, 266, 16, h = Y }, { "disc", 236, 60, 16, h = Y },
        { "disc", -120, -300, 16, h = TOP }, { "disc", 110, -306, 14, h = TOP },
      },
      face = { h = 120, over = 20, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 164, 158, 150 }, drips = 26, topDark = 0.7, seed = 506,
        strata = { period = 26, amp = 0.8, seam = 0.4, wave = 5 } },
      ledge = { amp = 6, tex = ROCK, tint = { 176, 168, 156 } },
    },
    lake = { water = { "vp_pool" }, sheets = { WARM }, y = 5, minY = 0.4 },
    boulders = {
      { -220, 160, 12, 8, y = Y }, { 210, 60, 12, 8, y = Y }, { -190, -60, 10, 7, y = Y }, { 60, 240, 9, 6, y = Y },
      { 180, -260, 12, 8, y = TOP }, { -140, -280, 10, 7, y = TOP },
    },
    glows = {
      { 30, 10, 120, 14, c = { 1.0, 0.62, 0.3 }, pulse = 2.2 }, { 126, 6, 196, 14, c = { 0.55, 0.9, 1.0 }, pulse = 0.8 },
      { -140, 4, 178, 16, c = { 0.25, 0.55, 0.95 }, pulse = 0.7 }, { 40, 46, -300, 8, c = { 1.0, 0.78, 0.45 } },
    },
  },
  look = { cam = { dist = 250, pitch = 0.82 }, mist = { { x = 126, z = 196, r = 34, y = 6, c = { 0.9, 0.95, 1.0 }, a = 0.3 }, { x = -136, z = 172, r = 60, y = 5, c = { 0.6, 0.7, 0.85 }, a = 0.16 } },
    dust = { rate = 6, x0 = -250, z0 = -340, x1 = 250, z1 = 280, h = 120, c = { 1.0, 0.9, 0.8 }, a = 0.22, wind = 0.15 } },
  zones = { { id = "vr_spring_wild", x = 40, y = TOP, z = -220, w = 160, d = 100, h = 40, table = "league.vr6", rate = 0.06 } },
  obstacles = {
    { id = "vp_pool", kind = "water", x = -136, y = 0, z = 172, r = 62, poly = POOL },
    { id = "vp_deep", kind = "deep", x = -140, y = 0, z = 178, r = 20, poly = DEEP, to = { room = "plus:vr_sunken", entry = 2 } },
    -- the spring's STEPPED FACE: ROCK CLIMB up to the head
    { id = "vp_climb", kind = "climb", x = 0, y = Y, z = -100, f = 0, w = 34, h = TOP - Y, d = 22 },
    -- the rope line up the GREAT FACE (VR 7): closed until the rangers rig it
    { id = "vp_way", kind = "gate", x = 40, y = TOP, z = -322, w = 44, d = 8, look = "league.vp_way_look", when = PART3, piece = "camp1.gate", scale = 1.0 },
    { id = "vp_sign", kind = "sign", x = -40, y = Y, z = 220, f = 180, look = "league.keeper_hi", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "vp_keeper", char = 20, x = 0, y = Y, z = 150, f = 180, talk = "league.vp_keeper", name = "league.vp_keeper_name" },
    { id = "vp_clerk", char = 40, x = 120, y = Y, z = 90, f = 180, talk = "league.vp_clerk", name = "league.vp_clerk_name" },
    { id = "vp_ranger", char = 12, x = -60, y = Y, z = -70, f = 180, talk = "league.vp_ranger", name = "league.vp_ranger_name" },
    { id = "vp_vet", char = 29, x = 60, y = Y, z = -64, f = 270, --[[ br3a: at the climb's foot (on the head = sweep a REACH MED: ROCK CLIMB unmodelled) ]] trainer = "league.vr_vet_hollis", sight = 60, name = "league.vr_vet_hollis_name" },
  },
  triggers = {
    { id = "vp_spring", x = 126, y = Y, z = 196, w = 36, d = 36, h = 30, script = "league.spring", uxHint = { icon = "look" } },
  },
  props = {
    -- WELLSPRING CAMP: tents, the fire, the clerk's stock, lanterns
    { id = "vp_tent1", piece = "original.camp_tent", x = -60, y = Y, z = 110, f = 160 },
    { id = "vp_tent2", piece = "original.camp_tent", x = 70, y = Y, z = 190, f = 200 },
    { id = "vp_fire", piece = "original.campfire", x = 30, y = Y, z = 120, f = 0 },
    { id = "vp_crates1", piece = "pyrite.crate_pair", x = 150, y = Y, z = 70, f = 90, scale = 0.8 },
    { id = "vp_crates2", piece = "interiors.crate_stack_small", x = 160, y = Y, z = 110, f = 20, scale = 0.7 },
    { id = "vp_rope", piece = "original2.rope_coil", x = -30, y = Y, z = -80, f = 30, solid = false },
    { id = "vp_lan1", piece = "lights.barrel_lantern", x = -10, y = Y, z = 190, f = 0, solid = false },
    { id = "vp_lan2", piece = "lights.barrel_lantern", x = 90, y = Y, z = 60, f = 0, solid = false },
    { id = "vp_lan3", piece = "original3.lantern_post", x = 30, y = Y, z = -84, f = 0, solid = false },
    { id = "vp_lan4", piece = "original3.lantern_post", x = 70, y = TOP, z = -296, f = 0, solid = false },
    -- the pool: reeds, mossy rock; the warm spring's stones
    { id = "vp_reeds1", piece = "original.reeds", x = -70, y = Y, z = 190, f = 0, solid = false },
    { id = "vp_reeds2", piece = "original.reeds", x = -190, y = Y, z = 100, f = 0, solid = false },
    { id = "vp_moss1", piece = "relic_forest.rock_moss_a", x = -200, y = Y, z = 230, f = 0, scale = 0.8 },
    { id = "vp_moss2", piece = "relic_forest.rock_moss_b", x = 156, y = Y, z = 224, f = 90, scale = 0.6 },
    { id = "vp_stone", piece = "desert.rock_pair_low", x = 100, y = Y, z = 222, f = 40, scale = 0.6 },
    { id = "vp_fern1", piece = "mt_battle.fern_cluster_a", x = 190, y = Y, z = 160, f = 0, solid = false },
    { id = "vp_fern2", piece = "mt_battle.fern_cluster_b", x = -170, y = Y, z = -20, f = 40, solid = false },
    { id = "vp_col1", piece = "original3.ruin_column", x = -190, y = Y, z = 30, f = 0, scale = 1.0 },
    { id = "vp_hang1", piece = "agate.root_hanging", x = 60, y = 66, z = 40, f = 0, scale = 1.4, solid = false },
    -- standing rocks (solid: the shape / density standard; low, so the camera sees over them)
    { id = "vp_rk1", piece = "desert.rock_cluster", x = -40, y = Y, z = 30, f = 0, scale = 1.0 },
    { id = "vp_rk2", piece = "desert.boulder_d", x = 170, y = Y, z = 40, f = 80, scale = 1.0 },
    { id = "vp_rk3", piece = "desert.rock_pair_low", x = 20, y = Y, z = 30, f = 40, scale = 0.8 },
    { id = "vp_rk4", piece = "desert.boulder_g", x = -120, y = Y, z = 40, f = 160, scale = 0.8 },
    { id = "vp_rk5", piece = "relic_forest.rock_moss_b", x = 150, y = Y, z = 160, f = 0, scale = 0.7 },
    { id = "vp_rk6", piece = "desert.rock_cluster", x = 100, y = Y, z = -40, f = 200, scale = 0.8 },
    { id = "vp_rk7", piece = "desert.boulder_d", x = -150, y = Y, z = -60, f = 20, scale = 0.8 },
    { id = "vp_rk8", piece = "relic_forest.rock_moss_a", x = -100, y = TOP, z = -200, f = 90, scale = 0.9 },
    { id = "vp_rk9", piece = "desert.boulder_g", x = 110, y = TOP, z = -230, f = 0, scale = 0.9 },
    { id = "vp_rk10", piece = "desert.rock_pair_low", x = -30, y = TOP, z = -200, f = 0, scale = 0.8 },
    { id = "vp_rk11", piece = "desert.boulder_g", x = 60, y = Y, z = 240, f = 30, scale = 0.7 },   -- br3e: compactness 9.9
    { id = "vp_rk12", piece = "desert.rock_cluster", x = 200, y = Y, z = 136, f = 120, scale = 0.7 },
    { id = "vp_rk13", piece = "desert.rock_pair_low", x = -60, y = Y, z = -20, f = 60, scale = 0.7 }, -- league4 br4d (zoom walk 0.92 at the camp's middle 16,64): two more rocks, off Wes's way to the climb
    { id = "vp_rk14", piece = "desert.rock_cluster", x = 52, y = Y, z = 78, f = 30 },
    { id = "vp_rk15", piece = "desert.rock_pair_low", x = -6, y = Y, z = 96, f = 200, scale = 0.7 },
    { id = "vp_rk16", piece = "desert.boulder_g", x = 34, y = Y, z = 46, f = 110, scale = 0.8 }, -- league4 br4e (zoom walk 0.89)
    { id = "vp_rk17", piece = "desert.rock_pair_low", x = -14, y = Y, z = 58, f = 300, scale = 0.7 },
    { id = "vp_crates3", piece = "interiors.crate_stack_small", x = 28, y = Y, z = -10, f = 15, scale = 0.7 }, -- league4 br4f (zoom walk 0.87): the camp's stores by the climb path
    { id = "vp_crates4", piece = "pyrite.crate_pair", x = -46, y = Y, z = 10, f = 80, scale = 0.7 },
    { id = "vp_rk18", piece = "desert.rock_cluster", x = 38, y = Y, z = -50, f = 250, scale = 0.8 },
    { id = "vp_rk19", piece = "desert.boulder_d", x = -44, y = Y, z = -42, f = 20, scale = 0.7 },
    -- the spring head: the rope line's anchor, rubble
    { id = "vp_rock1", piece = "desert.rock_cluster", x = 150, y = TOP, z = -200, f = 200, scale = 0.7 },
    { id = "vp_shard1", piece = "desert.rock_shards", x = -40, y = TOP, z = -260, f = 60, scale = 0.6, solid = false },
    { id = "vp_rope2", piece = "original2.rope_coil", x = 10, y = TOP, z = -300, f = 0, solid = false },
    { id = "vp_ladder", piece = "ship_k11.rope_ladder", x = 40, y = TOP, z = -346, f = 0, solid = false }, -- league4: the rope line up the GREAT FACE
  },
  doors = {
    -- league4: up the rope line (rigged by TAMSIN: league.vr_part3) to VICTORY ROAD's EXIT
    { id = "vp_up", x = 40, y = TOP, z = -336, r = 12, to = { room = "plus:vr_exit", entry = 1 }, when = PART3 },
  },
  finds = {
    { id = "vp_f1", x = 186, z = -168, item = 19, n = 1 },                    -- FULL RESTORE (the head's east alcove)
    { id = "vp_f2", x = -214, z = -44, item = 25, n = 1, hidden = true },     -- MAX REVIVE (the camp's west nook, hidden)
  },
}
