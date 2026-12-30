-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26: "We probably need a road heading to it as well"): road segment R15
-- "THE CRASH ROAD", R1's Sable Flats -> THE AERIE WRECK (the floating lab of the opening cinematic, fallen "deep in the Orre
-- desert"; docs/colosseum/COLOSSEUM_PLUS.md 8 "cpcred1: the crash site"). Pre-credits band Lv 33-36.
-- ORIGINAL data only (terrain generated from these numbers; the bike, music, battle stage, people and the kits' library
-- pieces by reference). ROAD units: z along the road from R1's turn-off, x across (+ = the rider's left).
-- The way: out of R1's CRASH ROAD MOUTH (quests/cpwreck.lua roadMark; west of the Sable Flats relay hut, opens with the
-- wreck's chapter) south-west into the deep desert. Half-way the sand starts to show the crash: a furrow ploughed by the
-- falling hull, torn plating, then a fused-glass scar (the crash's heat; its far edge is the GLASS FLATS' strike field) and
-- the SALVAGE CAMP (the backers' crew: rest + save, FLY), three trainers, to the ruins field's east track (b: plus:aerie_ruins).
-- Neither end is a world-map place: `a` / `b` name the Outskirt Stand for RoadNet.validate (as R13 / R14 do); umbral/R13Road
-- hands the a end back to R1 at the mouth's way-back entry and the b end into the ruins.
-- Wild: cpwreck.r15_sand / r15_night.
local LEN = 7680
local CURVE = { { 0, 0 }, { 1400, 0 }, { 2800, -320 }, { 4300, 180 }, { 5600, -200 }, { 6700, 0 }, { LEN, 0 } }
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
local room = {
  kind = "room",
  id = "plus:road_r15",
  base = "S1_out",
  title = "R15 The Crash Road",
  road = "R15",
  entries = {
    { 0, 0, 1100, 0 },                  -- 1 the a end (riding out of R1's turn-off)
    { 0, 0, 6700, 180 },                -- 2 the b end (riding out of the ruins field)
    { A(-110, 3400), 0, 3400, 270 },    -- 3 FLY: THE SALVAGE CAMP
    { A(60, 1600), 0, 1600, 0 },        -- 4 on foot in from R1's CRASH ROAD mouth
    { A(20, 7100), 0, 7100, 180 },      -- 5 on foot in from the ruins field's east track
  },
  segment = {
    id = "R15",
    title = "R15 THE CRASH ROAD",
    seed = 1515,
    grade = 70,
    dir = -150,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 3 },  -- 8,192 x 8,192 u, 16 chunks
    curve = CURVE,
    a = { place = "S1_out", entry = 1, title = "R1 THE LONG ROAD", impostor = { pieces = false } },
    b = { place = "S1_out", entry = 1, title = "THE AERIE WRECK", impostor = { pieces = false } },
    stage = "S1_out_bf",
    terrain = { outcrop = 0.6, outcropH = 70, relief = 0.6, dunes = 0.75, hardpan = 0.4, tint = { [1] = { 214, 186, 150 }, [2] = { 204, 196, 188 } } },
    decor = { style = "salt", every = 600, flavour = "desert", place = {} },
    biomes = {
      sand = { table = "dex_cpwreck.r15_sand", night = "dex_cpwreck.r15_night", rate = 0.05 },
      hardpan = { table = "dex_cpwreck.r15_sand", night = "dex_cpwreck.r15_night", rate = 0.05 },
      rock = { table = "dex_cpwreck.r15_sand", night = "dex_cpwreck.r15_night", rate = 0.05 },
    },
    regions = {
      { id = "r15_scar", kind = "salt", z0 = 4600, z1 = LEN + 1200, blend = 1400 },   -- the crash's fused scar toward the wreck
    },
    stops = {
      { id = "salvage_camp", title = "THE SALVAGE CAMP", kind = "camp", x = A(-300, 3400), z = 3400, r = 260, fly = 3,
        decor = { { "glasslab.tent", -60, 60, 80, 1.0 }, { "glasslab.tent", -70, -60, 100, 0.95 }, { "glasslab.crates", 50, -60, 90, 1.0 },
          { "glasslab.console", 40, 70, 90, 1.0 }, { "original.campfire", 40, 0, 0, 1.0 }, { "original3.lantern_post", 70, 40, 90, 1.0 } } },
      { id = "crash_furrow", title = "THE CRASH FURROW", kind = "overlook", x = A(360, 5200), z = 5200, r = 300,
        decor = { { "crawler.hull_section", 0, 0, 20, 1.0 }, { "crawler.racks", 60, 50, 140, 0.9 }, { "glasslab.shards", -70, 40, 200, 0.9 },
          { "glasslab.fulgurite", 90, -40, 0, 1.0 }, { "glasslab.shards", -40, -80, 60, 0.8 } } },
    },
    flats = {
      { id = "salvage_camp", x = A(-300, 3400), z = 3400, r = 140, ramp = 220, y = 30, road = false },
      { id = "crash_furrow", x = A(360, 5200), z = 5200, r = 120, ramp = 220, y = -10, road = false },
    },
  },
  npcs = {
    { id = "r15_quartermaster", char = 52, x = A(-250, 3360), y = 18, z = 3360, f = 90, talk = "r15.talk_camp", name = "r15.camp_name" },
    { id = "r15_rook", char = 43, x = A(260, 2300), y = 18, z = 2300, f = 270, trainer = "cpwreck.rook", sight = 70, name = "cpwreck.rook_name" },
    { id = "r15_sefa", char = 20, x = A(-260, 4400), y = 18, z = 4400, f = 90, trainer = "cpwreck.sefa", sight = 70, name = "cpwreck.sefa_name" },
    { id = "r15_dray", char = 23, x = A(250, 6200), y = 18, z = 6200, f = 270, trainer = "cpwreck.dray", sight = 70, name = "cpwreck.dray_name" },
  },
  obstacles = {
    { id = "r15_camp_sign", kind = "sign", x = A(-120, 3220), y = 0, z = 3220, f = 270, look = "r15.camp_sign", piece = "original3.signpost_old" },
    { id = "r15_furrow_sign", kind = "sign", x = A(170, 5060), y = 0, z = 5060, f = 60, look = "r15.furrow_sign", piece = "original3.signpost_old" },
  },
  finds = {
    { id = "r15_box1", x = A(-130, 2000), z = 2000, item = 20, n = 1, f = 90 },          -- a MAX POTION (by the road)
    { id = "r15_box2", x = A(-372, 3416), z = 3416, item = 3, n = 3, f = 90 },           -- GREAT BALL x3 (at the camp) -- cpwreck6: was A(-390, 3480) - the scan found it in the camp's collision (pushed 11 u); r2 at the scan's free spot
    { id = "r15_hid1", x = A(240, 5150), z = 5150, item = 109, n = 1, hidden = true },   -- in the furrow: a STAR PIECE
    { id = "r15_box3", x = A(140, 6000), z = 6000, item = 24, n = 2, f = 270 },          -- FULL HEAL x2
  },
}

-- the road's furniture: torn plating along the furrow, fused glass thickening toward the wreck, the ruins' gate posts near b
do
  local place = room.segment.decor.place
  local more = {
    { "glasslab.shards", A(-420, 4800), 4800, 40, 0.8 }, { "glasslab.fulgurite", A(380, 5800), 5800, 0, 1.0 }, { "crawler.racks", A(-460, 5600), 5600, 70, 0.8 },
    { "glasslab.shards", A(420, 6300), 6300, 90, 0.9 }, { "glasslab.spire", A(-640, 6500), 6500, 0, 0.7 }, { "crawler.hull_section", A(560, 6900), 6900, 160, 0.9 },
    { "desert.stone_peak_c", -2500, 3800, 0, 13 }, { "desert.stone_peak_a", 2600, 6000, 0, 11 },
    { "original.road_gate_post", A(-150, 6600), 6600, 0, 1.0 }, { "original.road_gate_post", A(150, 6600), 6600, 0, 1.0 }, { "original3.lantern_post", A(120, 6540), 6540, 0, 1.0 },
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
  -- cpwreck5: the density pass. The first half read as empty sand: wind-cut rock (pairs, ledges, hoodoos, shards) on both
  -- sides the whole way; from the furrow on, the crash's own litter - the AERIE's debris and plating, craters, torn cable and
  -- pipe - thickening toward the wreck, with fused glass between. A fixed LCG (no math.random: the same road on every machine);
  -- nothing nearer than 170 u to the road's line, none on the camp / furrow flats.
  local seed = 151505
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  -- (rock_ledge alone read as a floating arch: rock_blocks in its place)
  local ROCKS = { "desert.rock_pair_low", "desert.rock_blocks", "desert.hoodoo_a", "desert.boulder_e", "desert.rock_shards", "desert.rock_flat_b", "desert.boulder_g", "desert.rock_cluster", "desert.hoodoo_pair", "desert.rock_split" }
  local LITTER = { "aerie.debris", "aerie.scatter", "aerie.shards", "aerie.debris_det", "aerie.shards", "aerie.scatter", "aerie.crates", "glasslab.shards" } -- (crawler cable / pipe and the tall fulgurite arcs hung in the air on open sand: out)
  local BIG = { ["aerie.debris"] = 0.42, ["aerie.debris_det"] = 0.42 } -- (the hull's chunks are room-sized at 1.0: one lay across the road)
  local FLAT = { ["aerie.scatter"] = true, ["aerie.shards"] = true, ["glasslab.shards"] = true }
  local flats = { { A(-300, 3400), 3400, 330 }, { A(360, 5200), 5200, 330 } }
  local function clear(x, z) for _, f in ipairs(flats) do if (x - f[1]) ^ 2 + (z - f[2]) ^ 2 < f[3] * f[3] then return false end end return true end
  for z = 1250, LEN - 250, 170 do
    local side = (rnd() < 0.5) and -1 or 1
    local off = side * (170 + rnd() * 680)
    local x = A(off, z)
    if clear(x, z) then place[#place + 1] = { ROCKS[1 + math.floor(rnd() * #ROCKS)], x, z, math.floor(rnd() * 360), 0.9 + rnd() * 0.9 } end
    local crash = (z - 3900) / (LEN - 3900) -- 0 at the furrow's start -> 1 at the wreck
    if crash > 0 and rnd() < 0.35 + 0.55 * crash then
      local o2 = (rnd() - 0.5) * 2 * (190 + 520 * (1 - crash * 0.4))
      if math.abs(o2) < 170 then o2 = (o2 < 0 and -1 or 1) * (170 + rnd() * 60) end
      local pc = LITTER[1 + math.floor(rnd() * #LITTER)]
      if BIG[pc] and math.abs(o2) < 300 then o2 = (o2 < 0 and -1 or 1) * (300 + rnd() * 200) end
      local x2, z2 = A(o2, z + 60), z + 60
      if clear(x2, z2) then place[#place + 1] = { pc, x2, z2, math.floor(rnd() * 360), (BIG[pc] or 1) * (0.7 + rnd() * 0.5), solid = not FLAT[pc] } end -- (flat litter is walked over)
    end
    if crash > 0.25 and rnd() < 0.12 then place[#place + 1] = { "aerie.crater", A((rnd() < 0.5 and -1 or 1) * (260 + rnd() * 300), z), z, math.floor(rnd() * 360), 0.6 + rnd() * 0.4, solid = false } end
  end
  -- (the build-right density audit: "near" from the on-foot ways in was 246 u of open sand - a rock shoulder at each)
  for _, r in ipairs({ { "desert.rock_cluster", 100, 1590, 20, 1.2 }, { "desert.boulder_e", 96, 1650, 80, 1.0 }, { "desert.rock_pair_low", 140, 1620, 200, 1.1 },
    { "desert.rock_split", 62, 7120, 0, 1.1 }, { "desert.boulder_g", 120, 7160, 130, 1.0 }, { "aerie.debris_det", 70, 7040, 40, 0.4 } }) do
    place[#place + 1] = { r[1], A(r[2], r[3]), r[3], r[4], r[5] }
  end
  for i, m in ipairs({ { -1900, 2200, 9 }, { 2100, 3000, 10 }, { -2800, 5400, 12 }, { 1700, 7000, 9 } }) do -- far mesas on the horizon
    place[#place + 1] = { (i % 2 == 0) and "desert.stone_peak_b" or "desert.stone_peak_a", m[1], m[2], i * 70, m[3] }
  end
end
-- cpwreck5: a rougher desert (the crash country is broken ground, not the R1 flats)
room.segment.terrain.outcrop, room.segment.terrain.outcropH, room.segment.terrain.relief = 0.78, 95, 0.78
room.segment.decor.every = 440
return room
