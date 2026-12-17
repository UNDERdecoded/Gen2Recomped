-- COLOSSEUM+ OPEN ROAD, ROAD round 4: road segment R3 "The Dust Road", Outskirt Stand <-> Pyrite Town (COLOSSEUM_PLUS.md
-- 15.3: "canyon, mesa - the Train Wreck, Cipher checkpoint #1, Watchtower Mesa turn-off"; the one segment between two
-- disc towns that rounds 1-3 left unbuilt). ORIGINAL data only (terrain generated from these numbers; places, bike, music,
-- stages, people, the wreck's pieces and the destination rooms are the player's own disc data by reference). ROAD units:
-- z along the road from the Stand, x across (+ = the rider's left riding toward Pyrite); the frame turns to the world map's
-- markers (`dir` is only the fallback). A canyon out of the Stand, open MESA country, a dry wash the road dips through, the
-- TRAIN WRECK (rest + save at the wreck-watchers' camp), CIPHER CHECKPOINT #1 (a road event that stops the bike), the
-- WATCHTOWER MESA turn-off (a signpost: the place of a later chapter), item finds and a roadside cave. Wild POKeMON are
-- DEX's own R3 tables (dex_roads.r3_*: Spinda, Spoink, Baltoy, Sentret ... no other road has them).
local room = {
  kind = "room",
  id = "plus:road_r3",
  base = "S1_out",
  title = "R3 The Dust Road",
  road = "R3",
  entries = {
    { 0, 0, 1150, 0 },        -- from Outskirt Stand
    { 0, 0, 17282, 180 },     -- from Pyrite Town
    { -760, 0, 7600, 90 },    -- FLY to the Train Wreck camp
    { 240, 0, 12930, 0 },     -- 4 back out of the Dust Hollow cave (road4)
  },
  segment = {
    id = "R3",
    title = "R3 The Dust Road",
    seed = 37,
    grade = 230,
    dir = -88,
    chunks = { x0 = -2, x1 = 1, z0 = 0, z1 = 8 },  -- 8,192 x 18,432 u, 36 chunks (~65 s at cruise)
    curve = { { 0, 0 }, { 1500, 0 }, { 3200, -260 }, { 5200, 180 }, { 7600, -120 }, { 9800, 300 }, { 12000, 60 }, { 14500, -240 },
      { 16300, 0 }, { 17332, 0 }, { 18432, 0 } },
    a = { place = "S1_out", entry = 1, title = "OUTSKIRT STAND", impostor = { style = "stand" } },
    b = { place = "M2_out", entry = 1, title = "PYRITE TOWN", impostor = { style = "mine" } },
    stage = "S1_out_bf",
    terrain = { outcrop = 0.58, outcropH = 190, relief = 1.2, dunes = 0.6, tint = { [4] = { 176, 112, 78 } } },
    canyons = { { 1900, 4600, wall = 230, half = 240 }, { 14800, 16200, wall = 200, half = 260 } },
    decor = { style = "canyon", every = 480, place = {
      -- the TRAIN WRECK by its camp (the Stand's locomotive / rust blocks / crate wheels cut from the disc by reference)
      { "outskirt.locomotive", -460, 7820, 112, 1.5 }, { "outskirt.rust_block", -560, 7560, 20, 1.6 }, { "outskirt.crate_wheel", -380, 7460, -40, 1.3 },
      { "outskirt.wagon_wheel", -300, 7700, 0, 1.3 }, { "desert.rock_shards", -620, 7980, 0, 1.3 },
      -- the WATCHTOWER MESA turn-off (a weathered signpost pointing north-east, a hoodoo pair beyond)
      { "signage.signpost", 300, 11400, 180, 1.4 }, { "desert.hoodoo_pair", 900, 11700, 0, 2.4 }, { "desert.stone_peak_a", 2400, 12600, 0, 22 },
      -- the DUST HOLLOW's mouth (rock ledges either side of the door, a hoodoo pair over it - faces the road)
      { "desert.rock_ledge", 170, 12880, 0, 1.6 }, { "desert.rock_ledge", 310, 12880, 180, 1.6 }, { "desert.hoodoo_pair", 240, 12810, 0, 1.5 },
      { "desert.boulder_b", 130, 12930, 40, 1.2 },
    } },
    rivers = {
      { id = "r3_wash", dry = true, width = 130, bank = 46, valley = 210, depth = 11, level = { 5, -7 },
        pts = { { -3800, 9100 }, { -1800, 9500 }, { 0, 9800 }, { 1800, 10200 }, { 3800, 10700 } } },
    },
    biomes = {
      sand = { table = "dex_roads.r3_sand", night = "dex_roads.r3_night", rate = 0.05 },
      hardpan = { table = "dex_roads.r3_hardpan", night = "dex_roads.r3_night", rate = 0.05 },
      rock = { table = "dex_roads.r3_rock", night = "dex_roads.r3_night", rate = 0.06 },
      wash = { table = "dex_roads.r3_sand", night = "dex_roads.r3_night", rate = 0.05 },
    },
    regions = {
      { id = "r3_mesa", kind = "mesa", z0 = 5200, z1 = 13800, blend = 900 },
    },
    stops = {
      { id = "train_wreck", title = "THE TRAIN WRECK", kind = "camp", x = -760, z = 7600, r = 300, fly = 3,
        decor = { { "original.camp_tent", -80, 70, 90, 1 }, { "original.campfire", 10, 10, 0, 1 }, { "outskirt.drums_green_trio", -120, -80, 20, 1 },
          { "outskirt.crate_weathered_a", 70, -100, 0, 1 }, { "lights.barrel_lantern", 60, 60, 0, 1 } } },
      { id = "watchtower_turnoff", title = "WATCHTOWER MESA TURN-OFF", kind = "sign", x = 330, z = 11400, r = 160 },
      { id = "r3_hollow", title = "DUST HOLLOW", kind = "cave", x = 240, z = 12900, r = 160 },
    },
    events = {
      { id = "checkpoint1", kind = "roadblock", title = "CIPHER CHECKPOINT #1", z = 4900, r = 240,
        trainer = "roads4.r3_grunt", cleared = "roads4.r3_block_cleared", script = "roads4.r3_roadblock", npc = "r3_grunt" },
    },
  },
  npcs = {
    { id = "r3_keeper", char = 25, x = -700, y = 18, z = 7600, f = 90, talk = "roads4.talk_r3_keeper", name = "roads4.r3_keeper_name" },
    { id = "r3_grunt", char = 41, x = 40, y = 18, z = 5040, f = 180, talk = "roads4.r3_roadblock", name = "roads4.r3_grunt_name",
      when = { flag = "roads4.r3_block_cleared", is = false } },
    { id = "r3_rt1", char = 16, x = 520, y = 18, z = 12600, f = 270, trainer = "roads4.r3_rt1", sight = 70, name = "roads4.r3_rt1_name" },
    { id = "r3_rt2", char = 23, x = -60, y = 18, z = 2600, f = 270, trainer = "roads4.r3_rt2", sight = 70, name = "roads4.r3_rt2_name" },
  },
  doors = {
    { id = "to_r3_hollow", x = 240, y = 0, z = 12900, r = 14, h = 4000, to = { room = "plus:r3_hollow", entry = 1 } },
  },
  obstacles = {
    { id = "r3_sign", kind = "sign", x = 300, y = 0, z = 11380, look = "roads4.sign_watchtower" }, -- the turn-off's signpost (a later chapter's place)
  },
  finds = {
    { id = "r3_box1", x = -110, z = 3000, item = 22, n = 1, f = 180 },          -- on the canyon floor: a SUPER POTION
    { id = "r3_box2", x = -560, z = 7380, item = 23, n = 2, f = 0 },           -- at the wreck: FULL HEAL x2
    { id = "r3_hid1", x = 100, z = 9830, item = 26, n = 1, hidden = true },  -- in the dry wash's bed: a FRESH WATER
    { id = "r3_box3", x = -330, z = 15400, item = 2, n = 1, f = 180 },         -- in the second canyon: an ULTRA BALL
  },
}

-- ROAD round 5: the WATCHTOWER MESA TURN-OFF opens (LEGENDS' plus:lq02_mesa, Zapdos - R13 "to Watchtower Mesa" is not
-- built: the turn-off stands for it): a door up the trail beside the signpost, and the entry that brings Wes back out
-- in front of it (R3 entry 5: LEGENDS' `mesa_out` door should point to { room = "plus:road_r3", entry = 5 }).
do
  room.entries[#room.entries + 1] = { 380, 0, 11470, 0 }
  room.watchtowerEntry = #room.entries
  room.doors[#room.doors + 1] = { id = "to_lq02_mesa", x = 380, y = 0, z = 11440, r = 16, h = 4000, to = { room = "plus:lq02_mesa", entry = 1 } }
  for _, o in ipairs(room.obstacles) do if o.id == "r3_sign" then o.look = "roads4.sign_watchtower_open" end end
end

return room
