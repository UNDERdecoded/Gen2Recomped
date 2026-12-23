-- COLOSSEUM+ POSTGAME round 15: road segment R12 "THE HIGHMESA CLIMB", AGATE VILLAGE -> the HIGHMESA plateau (COLOSSEUM_PLUS.md 15.3:
-- "Agate -> Highmesa plateau, opens with E6; switchbacks up a mesa - the wind gap, the Ice Vault door (E7)"; Lv 56-62). ORIGINAL data
-- only (the terrain is generated from these numbers; the bike, music, battle stage, people and library / disc pieces by reference;
-- the Ice Vault door is an original model, library_pg15). ROAD units: z along the road from Agate, x across (+ = the rider's left).
-- The way: out of R5's HIGHMESA CLIMB gate just past Agate (quests/r12.lua: it opens with E6 HIGHMESA) up red MESA country in long
-- SWITCHBACKS (the curve swings hard left and right as the grade climbs), past THE NOMADS' WAYSTATION (rest + save, FLY), through
-- THE WIND GAP (a canyon cut through the mesa's shoulder, the wind's own road), past THE ICE VAULT DOOR (E7: a sealed door in the
-- cliff, its six glyph stones - the vault itself is reached by the COLD CAVES' cleft behind the camp; a hidden find at its sill),
-- to the WINDWARD CAMP's east gate (the b end: the HIGHMESA plateau, plus:e6_camp). The a end is Agate itself (RoadPatch's own
-- hand-off); the b end is joined by umbral/R13Road (M.JOINS); RoadNet.between never picks this road. Wild: DEX's own R12 tables.
-- BUILDABLE: two open, flattened lots (segment.buildable) left clear for the BUILD agent's outposts.
local LEN = 12288
local CURVE = { { 0, 0 }, { 1500, 0 }, { 2700, 380 }, { 3900, -360 }, { 5100, 380 }, { 6300, -40 }, { 7600, 0 }, { 8800, -360 }, { 10000, 300 }, { 11138, 0 }, { LEN, 0 } }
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
local function A(off, z) return math.floor(RX(z) + off + 0.5) end   -- (positions as offsets from the switchbacking road)
local room = {
  kind = "room",
  id = "plus:road_r12",
  base = "M3_out",
  title = "R12 The Highmesa Climb",
  road = "R12",
  entries = {
    { 0, 0, 1150, 0 },            -- 1 the a end (riding out of Agate)
    { 0, 0, 11138, 180 },         -- 2 the b end (riding out of the plateau's east gate)
    { A(-110, 4300), 0, 4300, 270 }, -- 3 FLY: THE NOMADS' WAYSTATION (on the road's edge, looking at it)
    { A(60, 1750), 0, 1750, 0 },  -- 4 on foot in from R5's HIGHMESA CLIMB gate (the bike waits beside)
    { A(20, 10500), 0, 10500, 180 }, -- 5 on foot in from the WINDWARD CAMP's east gate
  },
  segment = {
    id = "R12",
    title = "R12 THE HIGHMESA CLIMB",
    seed = 127,
    grade = 260,
    dir = -10,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 5 },  -- 8,192 x 12,288 u, 24 chunks
    curve = CURVE,
    a = { place = "M3_out", entry = 1, title = "AGATE VILLAGE", impostor = { style = "village" } },
    b = { place = "M3_out", entry = 1, title = "THE HIGHMESA", impostor = { pieces = false } },
    stage = "M3_out_bf",
    terrain = { outcrop = 0.5, outcropH = 210, relief = 1.35, dunes = 0.25, tint = { [4] = { 176, 96, 70 } } },
    canyons = { { 6000, 7300, wall = 230, half = 210 } },   -- THE WIND GAP: the road through the mesa's shoulder
    decor = { style = "canyon", every = 520, flavour = "mesa", place = {} },
    biomes = {
      sand = { table = "dex_roads.r12_rock", night = "dex_roads.r12_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r12_rock", night = "dex_roads.r12_night", rate = 0.05 },
      rock = { table = "dex_roads.r12_rock", night = "dex_roads.r12_night", rate = 0.06 },
      green = { table = "dex_roads.r12_rock", night = "dex_roads.r12_night", rate = 0.05 },
    },
    regions = {
      { id = "r12_scrub", kind = "foothill", z0 = -1500, z1 = 2600, blend = 1200 },
      { id = "r12_mesa", kind = "mesa", z0 = 2600, z1 = LEN + 1500, blend = 1400 },
    },
    stops = {
      { id = "waystation", title = "THE NOMADS' WAYSTATION", kind = "camp", x = A(-300, 4300), z = 4300, r = 260, fly = 3,
        decor = { { "original.camp_tent", -70, 60, 80, 1.0 }, { "original.camp_tent", -60, -70, 100, 0.95 }, { "original.campfire", 30, 0, 0, 1.0 },
          { "original3.lantern_post", 60, 60, 90, 1.0 }, { "original3.workbench", -10, 110, 90, 0.8 }, { "outskirt.drums_green_pair", -120, 0, 20, 0.9 },
          { "original3.dry_grass", 80, -100, 0, 1.0 }, { "desert.hoodoo_pair", -170, 130, 0, 1.2 } } },
      { id = "wind_gap", title = "THE WIND GAP", kind = "overlook", x = A(0, 6650), z = 6650, r = 280 },
      { id = "ice_vault_door", title = "THE ICE VAULT DOOR", kind = "overlook", x = A(330, 8800), z = 8800, r = 220,
        decor = { { "pg15.vault_door", 40, 0, 270, 1.0 }, { "desert.rock_ledge", 70, -80, 0, 1.6 }, { "desert.rock_ledge", 70, 80, 180, 1.6 },
          { "desert.boulder_f", -40, -90, 30, 1.0 }, { "original3.dry_grass", -50, 70, 0, 1.0 } } },
    },
    flats = {
      { id = "waystation", x = A(-300, 4300), z = 4300, r = 140, ramp = 220, y = -29, road = false },   -- (y: the road's own height there)
      { id = "ice_vault_door", x = A(330, 8800), z = 8800, r = 100, ramp = 200, y = -47, road = false },
      { id = "r12_lot1", x = A(420, 3300), z = 3300, r = 150, ramp = 240, y = -46, road = false },    -- BUILDABLE (segment.buildable)
      { id = "r12_lot2", x = A(-420, 9800), z = 9800, r = 150, ramp = 240, y = -95, road = false },
    },
    buildable = {
      { id = "r12_lot1", x = A(420, 3300), z = 3300, r = 140, note = "a level shelf on the rider's left at the first switchback" },
      { id = "r12_lot2", x = A(-420, 9800), z = 9800, r = 140, note = "a mesa-top bench on the rider's right below the plateau's gate" },
    },
  },
  npcs = {
    { id = "r12_nomad", char = 52, x = A(-250, 4260), y = 18, z = 4260, f = 90, talk = "r12.talk_nomad", name = "r12.nomad_name" },
    { id = "r12_tova", char = 20, x = A(260, 2900), y = 18, z = 2900, f = 270, trainer = "r12.tova", sight = 70, name = "r12.tova_name" },
    { id = "r12_grum", char = 23, x = A(-260, 5600), y = 18, z = 5600, f = 90, trainer = "r12.grum", sight = 70, name = "r12.grum_name" },
    { id = "r12_sky", char = 12, x = A(200, 9300), y = 18, z = 9300, f = 270, trainer = "r12.sky", sight = 70, name = "r12.sky_name" },
  },
  obstacles = {
    { id = "r12_gap_sign", kind = "sign", x = A(-120, 5900), y = 0, z = 5900, f = 270, look = "r12.gap_sign", piece = "original3.signpost_old", _legendSign = "r12" },
    { id = "r12_vault_sign", kind = "sign", x = A(200, 8660), y = 0, z = 8660, f = 60, look = "r12.vault_sign", piece = "original3.signpost_old", _legendSign = "r12" },
  },
  finds = {
    { id = "r12_box1", x = A(-130, 2400), z = 2400, item = 21, n = 1, f = 90 },              -- on the first switchback: a HYPER POTION
    { id = "r12_box2", x = A(-390, 4170), z = 4170, item = 98, n = 1, f = 90 },              -- at the waystation: a LEAF STONE
    { id = "r12_hid1", x = A(300, 8780), z = 8780, item = 19, n = 1, hidden = true },        -- at the vault door's sill: a FULL RESTORE
    { id = "r12_box3", x = A(120, 6700), z = 6700, item = 23, n = 2, f = 270 },              -- in the wind gap: FULL HEAL x2
    { id = "r12_hid2", x = A(-170, 10700), z = 10700, item = 68, n = 1, hidden = true },      -- below the plateau's gate: a RARE CANDY
  },
}

-- the road's furniture: hoodoos and ledges on the switchbacks, wind-worn rock in the gap, the plateau's gate posts near the b end
do
  local place = room.segment.decor.place
  local more = {
    { "desert.hoodoo_a", 420, 2200, 0, 1.6 }, { "desert.hoodoo_b", -420, 3500, 0, 1.5 }, { "desert.rock_ledge", 620, 5000, 90, 1.5 },
    { "desert.rock_arch", -460, 7900, 90, 1.4 }, { "desert.hoodoo_pair", 420, 9300, 0, 1.6 }, { "desert.rock_shards", -300, 6400, 0, 1.2 },
    { "desert.rock_split", 300, 7000, 0, 1.1 }, { "desert.stone_peak_b", 2400, 6000, 0, 18 }, { "desert.stone_peak_a", -2600, 10400, 0, 20 },
    { "original.road_gate_post", -150, 11010, 0, 1.0 }, { "original.road_gate_post", 150, 11010, 0, 1.0 }, { "original3.lantern_post", 120, 10950, 0, 1.0 },
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
end

return room
