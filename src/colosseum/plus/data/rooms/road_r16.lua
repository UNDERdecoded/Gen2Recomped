-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): road segment R16 "THE BRIGHTVEIN CUT" - R4 THE MINE ROAD's east canyon
-- wall -> the BRIGHTVEIN CLAIM (chapter I9, quests/i9.lua; docs/colosseum/COLOSSEUM_PLUS.md "I9 The Brightvein"). The 1117 band,
-- Lv 43-47. ORIGINAL data only (terrain generated from these numbers; the bike, music, battle stage, people and the kits'
-- library pieces by reference). ROAD units: z along the road from R4's mouth, x across (+ = the rider's left).
-- The way: out of R4's BRIGHTVEIN MOUTH (quests/r16.lua roadMark; it opens at 1117) east up a narrow box canyon that climbs
-- into the hills toward Agate. The SURVEY CHECKPOINT (two "surveyors" - Cipher peons - and their pole barrier, open once
-- both are beaten) -> a dry-wash dip -> the violet-stained TAILINGS dumped down the slope (the first hint) -> the SURVEY CAMP
-- (a Cipher post until the checkpoint falls; then the rangers' camp: rest + save, FLY) -> the claim gate (b: plus:i9_claim).
-- Neither end is a world-map place: `a` / `b` name Pyrite for RoadNet.validate (as R13 / R14 / R15 do); umbral/R13Road
-- hands the a end back to R4 at the mouth's way-back entry and the b end into the claim yard.
-- Wild: dex_i9.r16_rock / r16_night.
local LEN = 6144
local CURVE = { { 0, 0 }, { 1200, 0 }, { 2400, 180 }, { 3600, -140 }, { 4800, 120 }, { 5600, 0 }, { LEN, 0 } }
local function RX(z) -- (road/Terrain.curve's Catmull-Rom through CURVE, inlined: content files load without require)
  local P = CURVE
  if z <= P[1][1] then return P[1][2] end
  if z >= P[#P][1] then return P[#P][2] end
  local i = 1
  while P[i + 1] and P[i + 1][1] < z do i = i + 1 end
  local p0, p1, p2, p3 = P[i - 1] or P[i], P[i], P[i + 1], P[i + 2] or P[i + 1]
  local t = (z - p1[1]) / (p2[1] - p1[1])
  return 0.5 * ((2 * p1[2]) + (-p0[2] + p2[2]) * t + (2 * p0[2] - 5 * p1[2] + 4 * p2[2] - p3[2]) * t * t + (-p0[2] + 3 * p1[2] - 3 * p2[2] + p3[2]) * t * t * t)
end
local function A(off, z) return math.floor(RX(z) + off + 0.5) end
local CHECK = { all = { { flag = "i9.beat_holt" }, { flag = "i9.beat_maren" } } }
local room = {
  kind = "room",
  id = "plus:road_r16",
  base = "M2_out",
  title = "R16 The Brightvein Cut",
  road = "R16",
  entries = {
    { 0, 0, 1100, 0 },                  -- 1 the a end (riding out of R4's mouth)
    { 0, 0, 5600, 180 },                -- 2 the b end (riding back from the claim)
    { A(-110, 4100), 0, 4100, 270 },    -- 3 FLY: THE SURVEY CAMP
    { A(60, 1500), 0, 1500, 0 },        -- 4 on foot in from R4's BRIGHTVEIN MOUTH
    { A(20, 5950), 0, 5950, 180 },      -- 5 on foot in from the claim yard's gate
  },
  segment = {
    id = "R16",
    title = "R16 THE BRIGHTVEIN CUT",
    seed = 1616,
    grade = 240,
    dir = -165,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 2 },  -- 8,192 x 6,144 u, 12 chunks
    curve = CURVE,
    a = { place = "M2_out", entry = 1, title = "R4 THE MINE ROAD", impostor = { pieces = false } },
    b = { place = "M2_out", entry = 1, title = "THE BRIGHTVEIN CLAIM", impostor = { pieces = false } },
    stage = "M2_out_bf",
    terrain = { outcrop = 0.8, outcropH = 190, relief = 1.2, tint = { [4] = { 172, 98, 84 }, [1] = { 190, 140, 112 } } },
    canyons = { { 1300, 5800, wall = 310, half = 170 } },   -- THE CUT: the whole spur is a box canyon climbing east -- cpmine3: narrower + taller walls (read as open desert at 230 / 240)
    decor = { style = "desert", every = 460, place = {} },
    biomes = {
      sand = { table = "dex_i9.r16_rock", night = "dex_i9.r16_night", rate = 0.05 },
      hardpan = { table = "dex_i9.r16_rock", night = "dex_i9.r16_night", rate = 0.05 },
      rock = { table = "dex_i9.r16_rock", night = "dex_i9.r16_night", rate = 0.06 },
    },
    stops = {
      { id = "survey_check", title = "THE SURVEY CHECKPOINT", kind = "checkpoint", x = A(0, 2300), z = 2300, r = 220,
        decor = { { "original.road_gate_post", -70, 0, 90, 1.0 }, { "original.road_gate_post", 70, 0, 90, 1.0 }, { "camp1.watchtower", 150, -60, 270, 0.8 },
          { "lights.street_lamp", -110, 40, 90, 1.0 }, { "pyrite.crate_stack_a", 140, 70, 10, 0.9 } } },
      { id = "survey_camp", title = "THE SURVEY CAMP", kind = "camp", x = A(-260, 4100), z = 4100, r = 240, fly = 3,
        decor = { { "original.camp_tent", -60, 60, 80, 1.0 }, { "original.camp_tent", -70, -60, 100, 0.95 }, { "original.campfire", 40, 0, 0, 1.0 },
          { "lights.barrel_lantern", 60, 50, 0, 1.0 }, { "pyrite.barrel_group", -20, -110, 20, 0.9 }, { "league3.shoring_frame", -120, 0, 90, 0.6 } } },
      { id = "tailings", title = "THE VIOLET TAILINGS", kind = "overlook", x = A(300, 3300), z = 3300, r = 260,
        decor = { { "desert.rock_shards", 0, 0, 20, 1.2 }, { "desert.rock_shards", 60, 40, 140, 1.0 }, { "glasslab.shards", -50, 30, 200, 0.9 } } },
    },
    flats = {
      { id = "survey_check", x = A(0, 2300), z = 2300, r = 150, ramp = 200, y = 0, road = true },
      { id = "survey_camp", x = A(-260, 4100), z = 4100, r = 140, ramp = 200, y = 20, road = false },
      { id = "tailings", x = A(300, 3300), z = 3300, r = 110, ramp = 170, y = 36, road = false },   -- cpmine3: the overlook's ledge in the narrower canyon wall
    },
  },
  npcs = {
    { id = "r16_holt", char = 30, x = A(-60, 2240), y = 0, z = 2240, f = 0, trainer = "i9.holt", sight = 80, name = "i9.holt_name" },
    { id = "r16_maren", char = 19, x = A(60, 2380), y = 0, z = 2380, f = 0, trainer = "i9.maren", sight = 80, name = "i9.maren_name" },
    { id = "r16_roan", char = 43, x = A(150, 3260), y = 0, z = 3260, f = 270, trainer = "i9.roan", sight = 70, name = "i9.roan_name" },
    { id = "r16_ranger", char = 52, x = A(-220, 4060), y = 18, z = 4060, f = 90, talk = "r16.talk_camp", name = "r16.camp_name", when = CHECK },
  },
  obstacles = {
    -- the checkpoint's pole barrier across the road: open once both surveyors are beaten (never a soft-lock: they stand in
    -- front of it, in sight of the road)
    { id = "r16_check_gate", kind = "gate", piece = "original.road_barrier", x = A(0, 2310), y = 0, z = 2310, f = 0, w = 130, d = 8, scale = 1.3, when = CHECK, look = "r16.check_gate" },
    { id = "r16_check_sign", kind = "sign", x = A(-130, 2150), y = 0, z = 2150, f = 270, look = "r16.check_sign", piece = "original3.signpost_old" },
    { id = "r16_camp_sign", kind = "sign", x = A(-110, 3940), y = 0, z = 3940, f = 270, look = "r16.camp_sign", piece = "original3.signpost_old" },
    { id = "r16_claim_sign", kind = "sign", x = A(110, 5500), y = 0, z = 5500, f = 90, look = "r16.claim_sign", piece = "original3.signpost_old" },
  },
  finds = {
    { id = "r16_box1", x = A(-140, 1800), z = 1800, item = 21, n = 2, f = 90 },          -- HYPER POTION x2
    { id = "r16_hid1", x = A(330, 3360), z = 3360, item = 108, n = 1, hidden = true },   -- STARDUST in the violet tailings
    { id = "r16_box2", x = A(130, 5100), z = 5100, item = 24, n = 1, f = 270 },          -- REVIVE
  },
}

-- the road's furniture: the canyon's rock on both shoulders, the survey company's stakes and lamps, violet-stained spoil
-- thickening toward the claim. A fixed LCG (no math.random: the same road on every machine); nothing nearer than 150 u to the
-- road's line, none on the checkpoint / camp flats.
do
  local place = room.segment.decor.place
  local seed = 161605
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  local ROCKS = { "desert.rock_pair_low", "desert.rock_blocks", "desert.boulder_e", "desert.rock_shards", "desert.boulder_g", "desert.rock_cluster", "desert.rock_split" }
  local flats = { { A(0, 2300), 2300, 260 }, { A(-260, 4100), 4100, 300 }, { A(300, 3300), 3300, 200 } }
  local function clear(x, z) for _, f in ipairs(flats) do if (x - f[1]) ^ 2 + (z - f[2]) ^ 2 < f[3] * f[3] then return false end end return true end
  for z = 1250, LEN - 300, 210 do
    local side = (rnd() < 0.5) and -1 or 1
    local x = A(side * (150 + rnd() * 70), z)
    if clear(x, z) then place[#place + 1] = { ROCKS[1 + math.floor(rnd() * #ROCKS)], x, z, math.floor(rnd() * 360), 0.8 + rnd() * 0.7 } end
  end
  for _, m in ipairs({ { "original.road_gate_post", -150, 1350, 90, 1.0 }, { "original.road_gate_post", 150, 1350, 90, 1.0 },
    { "lights.street_lamp", 140, 2900, 270, 1.0 }, { "lights.street_lamp", -140, 3700, 90, 1.0 }, { "lights.street_lamp", 140, 4700, 270, 1.0 },
    { "desert.rock_shards", 260, 3100, 60, 1.1 }, { "desert.rock_shards", 320, 3520, 200, 1.0 }, { "glasslab.shards", 230, 3420, 10, 0.8 },
    { "glasslab.shards", 200, 4900, 90, 0.7 }, { "glasslab.shards", -210, 5300, 30, 0.7 },
    { "original.road_gate_post", -120, 5850, 0, 1.1 }, { "original.road_gate_post", 120, 5850, 0, 1.1 }, { "lights.street_lamp", 100, 5800, 0, 1.0 } }) do
    place[#place + 1] = { m[1], A(m[2], m[3]), m[3], m[4], m[5] }
  end
end
return room
