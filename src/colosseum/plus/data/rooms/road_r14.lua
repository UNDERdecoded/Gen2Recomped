-- COLOSSEUM+ POSTGAME round 15: road segment R14 "THE GLASS FLATS", R1's deep desert -> THE GLASS LABYRINTH's flats (COLOSSEUM_PLUS.md
-- 15.3: "(deep desert) -> Glass Labyrinth, opens with E14; glass sand - shard fields, the retrieval team camp (SQ56)"; Lv 66-72).
-- ORIGINAL data only (the terrain is generated from these numbers; the bike, music, battle stage, people and the glass kit's /
-- library pieces by reference). ROAD units: z along the road from R1's turn-off, x across (+ = the rider's left).
-- The way: out of R1's GLASS ROAD mouth in the deep desert west of the relay hut (quests/r14.lua: it opens with E14) across
-- pale, lightning-struck sand where the crust turns to GLASS - shard fields and fulgurites standing out of it (glasslab kit),
-- THE RETRIEVAL OUTPOST (the retrieval team's forward camp: rest + save, FLY), THE SHARD FIELD (an overlook; a hidden find among
-- the shards), three trainers, to the labyrinth flats' south-east track (the b end: plus:e14_flats). Neither end is a world-map
-- place: `a` / `b` name the Outskirt Stand only for RoadNet.validate (as R13 does); umbral/R13Road hands the a end back to R1 at
-- the mouth's way-back entry and the b end into the flats, keeps RoadNet.between off this road and leaves out the town vistas.
-- (E14's own door from R1 into the flats stays: the road is the long way round through the shard fields.)
-- Wild: DEX's own R14 tables (dex_roads.r14_sand / r14_night). BUILDABLE: two open, flattened lots (segment.buildable).
local LEN = 10240
local CURVE = { { 0, 0 }, { 1500, 0 }, { 3200, 260 }, { 5000, -240 }, { 6800, 220 }, { 8200, -80 }, { 9090, 0 }, { LEN, 0 } }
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
local function A(off, z) return math.floor(RX(z) + off + 0.5) end   -- (positions as offsets from the road)
local room = {
  kind = "room",
  id = "plus:road_r14",
  base = "S1_out",
  title = "R14 The Glass Flats",
  road = "R14",
  entries = {
    { 0, 0, 1150, 0 },                  -- 1 the a end (riding out of R1's turn-off)
    { 0, 0, 9090, 180 },                -- 2 the b end (riding out of the labyrinth flats)
    { A(-110, 3800), 0, 3800, 270 },    -- 3 FLY: THE RETRIEVAL OUTPOST (on the road's edge, looking at it)
    { A(60, 1750), 0, 1750, 0 },        -- 4 on foot in from R1's GLASS ROAD mouth (the bike waits beside)
    { A(20, 8500), 0, 8500, 180 },      -- 5 on foot in from the labyrinth flats' south-east track
  },
  segment = {
    id = "R14",
    title = "R14 THE GLASS FLATS",
    seed = 149,
    grade = 90,
    dir = -120,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 4 },  -- 8,192 x 10,240 u, 20 chunks
    curve = CURVE,
    a = { place = "S1_out", entry = 1, title = "R1 THE LONG ROAD", impostor = { pieces = false } },
    b = { place = "S1_out", entry = 1, title = "THE GLASS LABYRINTH", impostor = { pieces = false } },
    stage = "S1_out_bf",
    terrain = { outcrop = 0.8, outcropH = 80, relief = 0.7, dunes = 0.6, hardpan = 0.45, tint = { [1] = { 222, 208, 190 }, [2] = { 206, 200, 196 } } },
    decor = { style = "salt", every = 540, flavour = "desert", place = {} },
    biomes = {
      sand = { table = "dex_roads.r14_sand", night = "dex_roads.r14_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r14_sand", night = "dex_roads.r14_night", rate = 0.05 },
      rock = { table = "dex_roads.r14_sand", night = "dex_roads.r14_night", rate = 0.05 },
    },
    regions = {
      { id = "r14_glass", kind = "salt", z0 = 1800, z1 = LEN + 1500, blend = 1600 },
    },
    stops = {
      { id = "retrieval_post", title = "THE RETRIEVAL OUTPOST", kind = "camp", x = A(-300, 3800), z = 3800, r = 260, fly = 3,
        decor = { { "glasslab.tent", -60, 60, 80, 1.0 }, { "glasslab.tent", -70, -60, 100, 0.95 }, { "glasslab.console", 40, 70, 90, 1.0 },
          { "glasslab.crates", 50, -60, 90, 1.0 }, { "original.campfire", 40, 0, 0, 1.0 }, { "original3.lantern_post", 70, 40, 90, 1.0 },
          { "legends.scope_small", -130, 10, 60, 1.0 } } },
      { id = "shard_field", title = "THE SHARD FIELD", kind = "overlook", x = A(340, 6600), z = 6600, r = 300,
        decor = { { "glasslab.shards", 0, 0, 0, 1.0 }, { "glasslab.shards", 70, 60, 120, 0.9 }, { "glasslab.shards", -70, 50, 240, 0.85 },
          { "glasslab.shards", 60, -70, 60, 0.8 }, { "glasslab.fulgurite", -90, -40, 0, 1.0 }, { "glasslab.fulgurite", 110, 10, 40, 0.9 },
          { "glasslab.fulgurite", 20, 110, 80, 1.1 }, { "glasslab.spire", 160, 120, 0, 0.7 } } },
    },
    flats = {
      { id = "retrieval_post", x = A(-300, 3800), z = 3800, r = 140, ramp = 220, y = 48, road = false },   -- (y: the road's own height there)
      { id = "shard_field", x = A(340, 6600), z = 6600, r = 120, ramp = 220, y = -22, road = false },
      { id = "r14_lot1", x = A(440, 2800), z = 2800, r = 150, ramp = 240, y = 40, road = false },    -- BUILDABLE (segment.buildable)
      { id = "r14_lot2", x = A(-440, 7800), z = 7800, r = 150, ramp = 240, y = -8, road = false },
    },
    buildable = {
      { id = "r14_lot1", x = A(440, 2800), z = 2800, r = 140, note = "unstruck sand on the rider's left before the glass begins" },
      { id = "r14_lot2", x = A(-440, 7800), z = 7800, r = 140, note = "a fused-glass pan on the rider's right before the labyrinth flats" },
    },
  },
  npcs = {
    { id = "r14_tracker", char = 52, x = A(-250, 3760), y = 18, z = 3760, f = 90, talk = "r14.talk_tracker", name = "r14.tracker_name" },
    { id = "r14_vale", char = 23, x = A(260, 2600), y = 18, z = 2600, f = 270, trainer = "r14.vale", sight = 70, name = "r14.vale_name" },
    { id = "r14_osk", char = 43, x = A(-260, 5400), y = 18, z = 5400, f = 90, trainer = "r14.osk", sight = 70, name = "r14.osk_name" },
    { id = "r14_lyra", char = 20, x = A(260, 7900), y = 18, z = 7900, f = 270, trainer = "r14.lyra", sight = 70, name = "r14.lyra_name" },
  },
  obstacles = {
    { id = "r14_post_sign", kind = "sign", x = A(-120, 3620), y = 0, z = 3620, f = 270, look = "r14.post_sign", piece = "original3.signpost_old", _legendSign = "r14" },
    { id = "r14_field_sign", kind = "sign", x = A(160, 6460), y = 0, z = 6460, f = 60, look = "r14.field_sign", piece = "original3.signpost_old", _legendSign = "r14" },
  },
  finds = {
    { id = "r14_box1", x = A(-130, 2300), z = 2300, item = 21, n = 1, f = 90 },          -- by the road: a HYPER POTION
    { id = "r14_box2", x = A(-390, 3670), z = 3670, item = 2, n = 2, f = 90 },           -- at the outpost: ULTRA BALL x2
    { id = "r14_hid1", x = A(230, 6560), z = 6560, item = 109, n = 1, hidden = true },   -- among the shards: a STAR PIECE
    { id = "r14_box3", x = A(130, 5000), z = 5000, item = 19, n = 1, f = 270 },          -- on the glass: a FULL RESTORE
    { id = "r14_hid2", x = A(-170, 8800), z = 8800, item = 68, n = 1, hidden = true },   -- before the labyrinth flats: a RARE CANDY
  },
}

-- the road's furniture: fulgurites and shards on the struck ground (denser toward the labyrinth), the flats' gate posts near b
do
  local place = room.segment.decor.place
  local more = {
    { "glasslab.fulgurite", A(380, 2400), 2400, 0, 1.0 }, { "glasslab.shards", A(-420, 3000), 3000, 40, 0.8 }, { "glasslab.fulgurite", A(-360, 4700), 4700, 30, 1.1 },
    { "glasslab.shards", A(420, 5200), 5200, 90, 0.9 }, { "glasslab.fulgurite", A(-300, 6200), 6200, 60, 1.0 }, { "glasslab.shards", A(-380, 7200), 7200, 200, 1.0 },
    { "glasslab.spire", A(600, 7600), 7600, 0, 0.8 }, { "glasslab.fulgurite", A(340, 8300), 8300, 10, 1.2 }, { "glasslab.spire", A(-700, 8600), 8600, 0, 0.9 },
    { "desert.stone_peak_c", -2600, 5200, 0, 14 }, { "desert.stone_peak_a", 2600, 8200, 0, 12 },
    { "original.road_gate_post", A(-150, 8960), 8960, 0, 1.0 }, { "original.road_gate_post", A(150, 8960), 8960, 0, 1.0 }, { "original3.lantern_post", A(120, 8900), 8900, 0, 1.0 },
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
end

local PARK = { id = "r14_crawler", flag = "crawl16.at_r14", x = A(-520, 4700), z = 4700, y = 13 }   -- postgame16 (y: the road's height there)
-- postgame16: THE COLLECTOR'S CRAWLER PARKED here (COLOSSEUM_PLUS.md 15.3: "a moving stop: it drives a loop over R10 / R13 / R14 and
-- can be boarded where it parks"). After E13 the crawler's freed driver (quests/crawl16.lua, in its CARGO HOLD) drives it where Wes
-- asks; while `crawl16.at_<road>` holds it stands here: the hull (the crawler kit's pieces in the crawler's own frame, bow toward the
-- b end), the stern ramp's BOARDING DOOR into the hold, and entry 6 at the ramp's foot (the hold's way out comes back here).
do
  local CRAWLER = { -- { piece, ox, oy, oz, rot } (plus/spire/CrawlerField's frame: bow at -oy)
    { "crawler.track_band", 38, 0, 0, 0 }, { "crawler.track_wheels", 38, 0, 0, 0 }, { "crawler.track_band", -38, 0, 0, 180 }, { "crawler.track_wheels", -38, 0, 0, 180 },
    { "crawler.hull_bow", 0, 0, 0, 0 }, { "crawler.hull_section", 0, -22.5, 0, 0 }, { "crawler.hull_section", 0, 12.5, 0, 0 }, { "crawler.hull_section", 0, 47.5, 0, 0 },
    { "crawler.hull_section", 0, 82.5, 0, 0 }, { "crawler.hull_stern", 0, 0, 0, 0 }, { "crawler.racks", 0, 0, 0, 0 }, { "crawler.racks", 0, 0, 0, 180 },
    { "crawler.stack", 22, 80, 0, 0 }, { "crawler.stack", -22, 80, 0, 0 }, { "crawler.bridge", 0, -55, 72, 0 }, { "crawler.crane", 0, 30, 72, 0 },
  }
  local P = PARK
  local when = { flag = P.flag }
  room.props = room.props or {}
  for i, p in ipairs(CRAWLER) do
    room.props[#room.props + 1] = { id = P.id .. "_" .. i, piece = p[1], x = P.x + p[2], y = P.y + p[4], z = P.z - p[3], f = p[5], solid = false, noSeat = true, when = when, crawlerPark = true }
  end
  room.doors = room.doors or {}
  room.doors[#room.doors + 1] = { id = P.id .. "_board", x = P.x, y = P.y, z = P.z - 136, r = 14, h = 4000, to = { room = "plus:e13_hold", entry = 1 }, when = when }
  room.entries[6] = { P.x, P.y, P.z - 168, 0 }   -- 6: out of the crawler's hold, at the ramp's foot (turned back to it: the camera frames the crawler, never inside its hull)
  room.segment.stops[#room.segment.stops + 1] = { id = P.id, title = "THE COLLECTOR'S CRAWLER", kind = "overlook", x = P.x, z = P.z, r = 260 }
  room.segment.flats[#room.segment.flats + 1] = { id = P.id, x = P.x, z = P.z, r = 190, ramp = 220, y = P.y, road = false }
end
return room
