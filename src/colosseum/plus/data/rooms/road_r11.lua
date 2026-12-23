-- COLOSSEUM+ POSTGAME round 15: road segment R11 "THE COAST ROAD", PHENAC CITY -> SALTWIND COVE (COLOSSEUM_PLUS.md 15.3: "(west) ->
-- Saltwind Cove, opens with E5; dunes to salt marsh to beach - a fishing shack, a stranded boat"; Lv 50-56). ORIGINAL data only (the
-- terrain is generated from these numbers; the bike, music, battle stage, people, the coast kit's shack and library / disc pieces by
-- reference; the stranded boat is an original model, library_pg15). ROAD units: z along the road from Phenac, x across (+ = the
-- rider's left).
-- The way: out of R6's COAST ROAD gate just past Phenac (quests/r11.lua: it opens with E5 SALTWIND) west over the DUNES, down into
-- a SALT MARSH (white crust, brackish pools - their water animated, a surf spot at the lagoon), past THE STRANDED BOAT (heeled over
-- on the old shoreline; a hidden find in its hull), to THE FISHING SHACK by the lagoon (rest + save, FLY) and along the beach
-- grass to SALTWIND COVE's west gate (the b end, plus:saltwind_cove). The a end is Phenac itself (RoadPatch's own hand-off); the b
-- end is joined by umbral/R13Road (M.JOINS); RoadNet.between never picks this road. Wild: DEX's own R11 tables (dex_roads.r11_*).
-- BUILDABLE: two open, flattened lots (segment.buildable) left clear for the BUILD agent's outposts.
local LEN = 12288
local CURVE = { { 0, 0 }, { 1500, 0 }, { 3400, 300 }, { 5600, -200 }, { 7800, 240 }, { 9800, -160 }, { 11138, 0 }, { LEN, 0 } }
local room = {
  kind = "room",
  id = "plus:road_r11",
  base = "M1_out",
  title = "R11 The Coast Road",
  road = "R11",
  entries = {
    { 0, 0, 1150, 0 },            -- 1 the a end (riding out of Phenac)
    { 0, 0, 11138, 180 },         -- 2 the b end (riding out of the cove's west gate)
    { -260, 0, 9800, 270 },       -- 3 FLY: THE FISHING SHACK (on the road's edge, looking at it)
    { 60, 0, 1750, 0 },           -- 4 on foot in from R6's COAST ROAD gate (the bike waits beside)
    { 20, 0, 10500, 180 },        -- 5 on foot in from SALTWIND COVE's west gate
  },
  segment = {
    id = "R11",
    title = "R11 THE COAST ROAD",
    seed = 113,
    grade = 60,   -- (low country: the land falls to the sea)
    dir = -100,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 5 },  -- 8,192 x 12,288 u, 24 chunks
    curve = CURVE,
    a = { place = "M1_out", entry = 1, title = "PHENAC CITY", impostor = { style = "city" } },
    b = { place = "M1_out", entry = 1, title = "SALTWIND COVE", impostor = { pieces = false } },
    stage = "M1_out_bf",
    terrain = { outcrop = 0.78, outcropH = 90, relief = 0.8, dunes = 1.2, hardpan = 0.7 },
    decor = { style = "desert", every = 560, flavour = "desert", place = {} },
    biomes = {
      sand = { table = "dex_roads.r11_sand", night = "dex_roads.r11_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r11_shore", night = "dex_roads.r11_night", rate = 0.05 },
      shore = { table = "dex_roads.r11_shore", night = "dex_roads.r11_night", rate = 0.07 },
      green = { table = "dex_roads.r11_shore", night = "dex_roads.r11_night", rate = 0.06 },
      wash = { table = "dex_roads.r11_shore", night = "dex_roads.r11_night", rate = 0.05 },
      rock = { table = "dex_roads.r11_sand", night = "dex_roads.r11_night", rate = 0.05 },
    },
    regions = {
      { id = "r11_dunes", kind = "dunes", z0 = -1500, z1 = 5000, blend = 1400 },
      { id = "r11_marsh", kind = "salt", z0 = 5400, z1 = LEN + 1500, blend = 1400 },
    },
    -- THE SALT MARSH's brackish pools and the LAGOON by the shack (animated water; the lagoon a surf spot)
    pools = {
      { id = "r11_marsh_a", x = -560, z = 6500, r = 120, depth = 10, flat = 160 },
      { id = "r11_marsh_b", x = 760, z = 7300, r = 100, depth = 8, flat = 150 },
      { id = "r11_lagoon", x = -820, z = 10300, r = 240, depth = 16, flat = 220, wild = "dex_roads.r11_lagoon", rate = 0.04 },
    },
    stops = {
      { id = "fish_shack", title = "THE FISHING SHACK", kind = "camp", x = -420, z = 9800, r = 280, fly = 3,
        decor = { { "original2.net_rack", 60, -60, 90, 1.0 }, { "original2.fish_crates", 40, 50, 90, 1.0 }, { "original.campfire", 70, 10, 0, 1.0 },
          { "original2.rowboat", -120, 120, 40, 1.0 }, { "original3.lantern_post", 80, 70, 90, 1.0 }, { "outskirt.drums_green_pair", -40, -110, 20, 0.9 },
          { "original.palm_short", -150, -60, 0, 1.2 }, { "original.palm_short", 120, 140, 0, 1.1 } } },
      { id = "stranded_boat", title = "THE STRANDED BOAT", kind = "overlook", x = 560, z = 8400, r = 240,
        decor = { { "pg15.stranded_boat", 0, 0, 30, 1.0 }, { "desert.boulder_e", 70, -50, 0, 0.9 }, { "original.reeds", -60, 60, 0, 1.0 },
          { "original3.dry_grass", 40, 70, 0, 1.0 } } },
    },
    flats = {
      { id = "fish_shack", x = -420, z = 9800, r = 140, ramp = 220, y = 9, road = false },   -- (y: the road's own height there)
      { id = "stranded_boat", x = 560, z = 8400, r = 90, ramp = 180, y = -9, road = false },
      { id = "r11_lot1", x = 640, z = 3600, r = 160, ramp = 240, y = 24, road = false },    -- BUILDABLE (segment.buildable)
      { id = "r11_lot2", x = -600, z = 7800, r = 150, ramp = 240, y = -16, road = false },
    },
    buildable = {
      { id = "r11_lot1", x = 640, z = 3600, r = 150, note = "a dune hollow on the rider's left, out of the wind" },
      { id = "r11_lot2", x = -600, z = 7800, r = 140, note = "hard salt crust on the rider's right between the marsh pools" },
    },
  },
  buildings = {
    { id = "r11_shack", style = "coast", kit = "shell_shack", x = -560, y = 9, z = 9800, f = 90, door = false },
  },
  npcs = {
    { id = "r11_fisher", char = 52, x = -350, y = 18, z = 9770, f = 90, talk = "r11.talk_fisher", name = "r11.fisher_name" },
    { id = "r11_ilsa", char = 20, x = 480, y = 18, z = 2700, f = 270, trainer = "r11.ilsa", sight = 70, name = "r11.ilsa_name" },
    { id = "r11_corwin", char = 43, x = -440, y = 18, z = 5800, f = 90, trainer = "r11.corwin", sight = 70, name = "r11.corwin_name" },
    { id = "r11_bree", char = 23, x = 160, y = 18, z = 9000, f = 270, trainer = "r11.bree", sight = 70, name = "r11.bree_name" },
  },
  obstacles = {
    { id = "r11_boat_sign", kind = "sign", x = 400, y = 0, z = 8260, f = 60, look = "r11.boat_sign", piece = "original3.signpost_old", _legendSign = "r11" },
    { id = "r11_shack_sign", kind = "sign", x = -260, y = 0, z = 9640, f = 270, look = "r11.shack_sign", piece = "original3.signpost_old", _legendSign = "r11" },
  },
  finds = {
    { id = "r11_box1", x = -160, z = 3000, item = 21, n = 1, f = 90 },              -- in the dunes: a HYPER POTION
    { id = "r11_box2", x = -500, z = 9660, item = 97, n = 1, f = 90 },              -- at the shack: a WATER STONE
    { id = "r11_hid1", x = 560, z = 8370, item = 107, n = 1, hidden = true },       -- in the stranded boat's hull: a BIG PEARL
    { id = "r11_box3", x = 260, z = 6600, item = 23, n = 2, f = 270 },              -- in the marsh: FULL HEAL x2
    { id = "r11_hid2", x = -220, z = 10800, item = 2, n = 2, hidden = true },       -- in the beach grass: ULTRA BALL x2
  },
}

-- the road's furniture: dune grass and shrubs, driftwood and shells on the marsh, the cove's gate posts near the b end
do
  local place = room.segment.decor.place
  local more = {
    { "original3.dry_grass", 300, 2000, 0, 1.2 }, { "original.desert_shrub", -320, 2600, 0, 1.2 }, { "original3.dry_grass", -260, 4300, 0, 1.1 },
    { "original.reeds", 420, 6900, 0, 1.2 }, { "original.reeds", -380, 7200, 0, 1.1 }, { "original.reeds", 300, 9400, 0, 1.0 },
    { "desert.rock_flat_b", 520, 5800, 0, 1.2 }, { "desert.stone_a", -420, 8600, 0, 1.2 }, { "original.palm_short", 360, 10600, 0, 1.3 },
    { "desert.stone_peak_c", -2600, 4000, 0, 14 }, { "desert.stone_peak_a", 2800, 9000, 0, 12 },
    { "original.road_gate_post", -150, 11010, 0, 1.0 }, { "original.road_gate_post", 150, 11010, 0, 1.0 }, { "original3.lantern_post", 120, 10950, 0, 1.0 },
  }
  for _, m in ipairs(more) do place[#place + 1] = m end
end

return room
