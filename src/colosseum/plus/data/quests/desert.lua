-- COLOSSEUM+ DEEP DESERT, round 1 (user request 2026-12-16: "Add areas to the drivable desert, a ways away from the road and
-- cities/outposts and people, with THICK SANDSTORMS that are IMPASSABLE without a new GOGGLE KEY ITEM retrieved through a MAIN
-- QUEST, with HIDDEN RARE/LEGENDARY POKeMON and ITEMS there"). COLOSSEUM_PLUS.md 15.22. ORIGINAL data only: places, characters,
-- models, pieces, textures and species are the player's own disc data BY REFERENCE.
--
-- MAIN QUEST "Eyes for the Deep" -> the DUST GOGGLES (a + key item row, plus/desert/DesertStorm). Giver: ROSKA, an old sand
-- surveyor (new character; the disc's old-woman character row by reference) who lives in a dugout off R1 by the Sable Flats
-- relay hut. GATE: three circuit badges (gym 3, the Under: FLASH) - the + plan's I6 band (wild 30-44), so the deep desert's
-- Lv 33-40 tables sit just above the road's, and by then Wes has met the Snagem bikers on R1 (the patrol) whose last
-- straggler stole Roska's goggle frame. Steps: Roska -> fire her old glass kiln (a FIRE-type POKeMON, the TYPE PUZZLE kit; the
-- ORRE RANGERS lend one when nobody can) -> the DUST RIDER at the stripped truck below the storm wall -> back to Roska: the
-- DUST GOGGLES -> into the SABLE DEEP.
--
-- `deserts` (read by plus/desert/DesertLink at content load - the road files stay ROAD's): each zone is a storm ELLIPSE in a
-- road room's ROAD units (x across, z along the road): the storm shows from e = haze, the wind pushes back from e = push, the
-- wall stands at e = 1 (e = the ellipse metric). Inside: stacked DUNES regions (relief), a MESA spire field, its own wild
-- tables (the region's biomes), set pieces + a scatter (disc / library pieces by reference, fronts turned to the way in), item
-- finds, doors. `adds` = road content outside the storm (Roska's dugout door, the rider's camp).
local GATE = { badges = 3 }
-- LQ10 (COLOSSEUM_PLUS.md 8: Regirock, "E7 The Golem Vaults; E3 done + STRENGTH", post-credits): the vault seal in the Sunken
-- Shrine answers only after the credits with STRENGTH's badge (2); E3 (the rebuilt hideout) is not built yet - LQ10's own
-- round adds { flag = "lq10..." } to this condition when its quest exists.
local VAULT = { all = { { credits = true }, { badges = 2 } } }
return {
  kind = "quest",
  id = "desert",
  title = "Eyes for the Deep",
  type = "main",
  offer = GATE,
  offerHint = "offer_hint",
  where = { room = "plus:road_r1", x = 700, z = 8700, label = "desert.where" },
  giver = "roska",
  flags = { "asked", "wall_seen", "kiln_lit", "glass", "frame", "goggles", "entered_sable_deep", "entered_saltglare_deep", "vault_seen", "vault_found", "done" },
  speakers = { roska = { name = "roska_name", npc = "desert_roska" }, rider = { name = "rider_name", npc = "desert_rider" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r1", x = 700, z = 8700 } },
    { id = "kiln", text = "step_kiln", flag = "glass", where = { room = "plus:desert_dugout" } },
    { id = "rider", text = "step_rider", flag = "frame", where = { room = "plus:road_r1", x = 1250, z = 8820 } },
    { id = "goggles", text = "step_goggles", flag = "goggles", where = { room = "plus:desert_dugout" } },
    { id = "deep", text = "step_deep", flag = "done", where = { room = "plus:road_r1", x = 2950, z = 9900 } },
  },
  -- the deep desert zones (plus/desert/DesertLink + DesertStorm)
  deserts = {
    {
      id = "sable_deep", title = "SABLE DEEP", road = "plus:road_r1", area = "R1",
      x = 2950, z = 9900, rx = 1180, rz = 2300, haze = 1.42, push = 1.17, face = 270, seed = 91,
      dunes = 3, -- stacked dunes regions (relief x3)
      mesa = { x0 = 3150, x1 = 3900, z0 = 8200, z1 = 9300 },
      biomes = {
        sand = { table = "desert.sable_sand", night = "desert.sable_night", rate = 0.11 },
        hardpan = { table = "desert.sable_sand", night = "desert.sable_night", rate = 0.11 },
        rock = { table = "desert.sable_rock", rate = 0.11 },
      },
      set = {
        -- the SUNKEN SHRINE's mouth (the door into plus:desert_ruin): a natural arch half-choked with sand, broken columns
        { "desert.rock_arch", 3300, 10620, 270, 1.5 },
        { "original3.ruin_column", 3262, 10560, 0, 1.6 }, { "original3.ruin_column", 3262, 10680, 0, 1.4 },
        { "original3.ruin_column", 3200, 10540, 0, 1.1 }, { "original3.ruin_column", 3200, 10700, 0, 1.25 },
        { "desert.rock_blocks", 3350, 10520, 270, 1.4 }, { "desert.rock_blocks", 3350, 10720, 270, 1.3 },
        { "desert.stone_peak_b", 3400, 10560, 0, 1.8 }, { "desert.stone_peak_c", 3400, 10690, 0, 1.7 },
        { "desert.rock_flat_a", 3240, 10620, 0, 1.4, solid = false }, { "desert.rock_flat_b", 3190, 10630, 50, 1.3, solid = false },
        { "original3.bones", 3150, 10580, 270, 1.2 },
        -- a SAND-SKIFF's bow half under a dune (the library's sunken bow, on its side in the sand) and its scattered cargo
        { "original3.ship_bow", 2450, 9300, 300, 1.6 }, { "outskirt.crate_weathered_a", 2380, 9240, 20, 1 },
        { "outskirt.crate_weathered_b", 2520, 9380, 60, 1 }, { "outskirt.drum_green", 2410, 9390, 0, 1 },
        { "original3.bones", 2560, 9220, 120, 1.0 },
        -- the ANTLION PITS: rings of flat rock round the sand pits, bones at their lips
        { "desert.rock_flat_c", 2700, 10900, 0, 1.6, solid = false }, { "desert.rock_flat_a", 2780, 10960, 70, 1.5, solid = false },
        { "desert.rock_flat_b", 2640, 10980, 140, 1.5, solid = false }, { "original3.bones", 2720, 10990, 200, 1.1 },
        { "desert.rock_flat_c", 2300, 11500, 30, 1.6, solid = false }, { "desert.rock_flat_a", 2380, 11560, 100, 1.4, solid = false },
        { "original3.bones", 2310, 11600, 40, 0.9 },
        -- the SPIRES (the mesa field): tall stone peaks and hoodoos
        { "desert.stone_peak_a", 3500, 8600, 0, 2.6 }, { "desert.stone_peak_b", 3650, 8900, 0, 2.3 }, { "desert.stone_peak_c", 3380, 8950, 0, 2.4 },
        { "desert.hoodoo_a", 3720, 8500, 270, 2.2 }, { "desert.hoodoo_b", 3300, 8450, 270, 2.0 }, { "desert.hoodoo_pair", 3850, 9150, 270, 1.9 },
        { "desert.mushroom_rock", 3550, 9200, 270, 1.8 }, { "desert.rock_pair_tall", 3250, 8700, 270, 1.8 },
        -- the bones of something huge, a lone signpost the wind has stripped
        { "original3.bones", 2150, 10150, 270, 2.2 }, { "original3.bones", 2230, 10230, 60, 1.6 },
        { "original3.signpost_old", 1900, 9650, 270, 1.3 },
      },
      avoid = { { 2560, 8560, 300 }, { 2340, 8560, 160 }, { 3060, 11560, 290 }, { 2820, 11560, 150 }, { 2640, 11560, 120 }, { 2372, 9330, 110 }, { 2890, 8090, 130 } }, -- da1: THE LANTERN REST, THE HOWLING TEMPLE, TARN, the palm hollow (quests/da1.lua)
      scatter = { n = 70, pieces = { "desert.boulder_a", "desert.boulder_d", "desert.rock_cluster", "desert.rock_pair_low", "desert.stone_a",
        "desert.stone_b", "original3.dry_grass", "original3.bones", "desert.hoodoo_a", "desert.rock_shards", "original3.cactus_barrel", "desert.boulder_g" },
        scale = { 0.9, 1.9 }, keep = 90 },
      finds = {
        { id = "sable_deep_f1", x = 2470, z = 9200, item = 93, n = 1 },                 -- SUN STONE by the skiff
        { id = "sable_deep_f2", x = 2710, z = 10950, item = 109, n = 1, hidden = true }, -- STAR PIECE in a pit's lip
        { id = "sable_deep_f3", x = 3560, z = 8780, item = 204, n = 1, hidden = true },  -- HARD STONE under the spires
        { id = "sable_deep_f4", x = 2190, z = 10190, item = 110, n = 1, hidden = true }, -- NUGGET in the great bones
        { id = "sable_deep_f5", x = 3150, z = 10640, item = 325, n = 1 },                -- TM37 SANDSTORM at the shrine's mouth
      },
      doors = {
        { id = "to_desert_ruin", x = 3300, z = 10620, r = 16, to = { room = "plus:desert_ruin", entry = 1 }, back = { 3240, 10620, 270 }, backFor = { room = "plus:desert_ruin", door = "ruin_out" } },
      },
    },
    {
      id = "saltglare_deep", title = "SALTGLARE DEEP", road = "plus:road_r6", area = "R6",
      x = -2950, z = 10300, rx = 1180, rz = 2050, haze = 1.42, push = 1.17, face = 90, seed = 93,
      dunes = 2,
      mesa = { x0 = -3800, x1 = -3100, z0 = 11000, z1 = 12000 },
      biomes = {
        sand = { table = "desert.saltglare_sand", night = "desert.saltglare_night", rate = 0.11 },
        hardpan = { table = "desert.saltglare_sand", night = "desert.saltglare_night", rate = 0.11 },
        rock = { table = "desert.saltglare_rock", rate = 0.11 },
      },
      set = {
        -- the GLARE CIRCLE: an old ring of standing stones on the white pan
        { "original3.ruin_column", -2900, 9700, 0, 1.7 }, { "original3.ruin_column", -2780, 9760, 0, 1.4 }, { "original3.ruin_column", -2740, 9880, 0, 1.6 },
        { "original3.ruin_column", -2800, 10000, 0, 1.2 }, { "original3.ruin_column", -2920, 10030, 0, 1.5 }, { "original3.ruin_column", -3020, 9940, 0, 1.3 },
        { "original3.ruin_column", -3030, 9800, 0, 1.6 }, { "desert.rock_flat_b", -2880, 9860, 0, 2.0, solid = false },
        -- a Cipher survey truck the salt has half swallowed, its crates
        { "cipher_lab.cipher_truck", -2300, 11150, 70, 1.25 }, { "cipher_lab.metal_crates", -2230, 11060, 20, 1 },
        { "cipher_lab.steel_cylinders", -2380, 11230, 0, 1 },
        -- salt spires
        { "desert.stone_peak_a", -3400, 11300, 0, 2.5 }, { "desert.stone_peak_c", -3600, 11600, 0, 2.2 }, { "desert.hoodoo_pair", -3300, 11750, 90, 2.0 },
        { "desert.hoodoo_b", -3700, 11150, 90, 2.1 }, { "desert.mushroom_rock", -3500, 11900, 90, 1.7 },
        -- bones, a sand pit
        { "original3.bones", -2500, 9300, 90, 2.0 }, { "original3.bones", -2560, 9360, 200, 1.4 },
        { "desert.rock_flat_c", -3300, 9200, 0, 1.6, solid = false }, { "desert.rock_flat_a", -3380, 9260, 70, 1.4, solid = false },
      },
      avoid = { { -3160, 10640, 280 }, { -2980, 10640, 140 }, { -2760, 8720, 320 }, { -2540, 8720, 170 }, { -2620, 10420, 130 }, { -2880, 11180, 130 }, { -2710, 11620, 150 } }, -- da1: THE SALT NAVE, THE LONG MERCY (quests/da2.lua, da3.lua)
      scatter = { n = 60, pieces = { "desert.boulder_b", "desert.boulder_e", "desert.rock_cluster", "desert.stone_c", "desert.rock_shards",
        "original3.bones", "desert.hoodoo_a", "original3.dry_grass", "desert.boulder_h" }, scale = { 0.9, 1.8 }, keep = 90 },
      finds = {
        { id = "saltglare_f1", x = -2870, z = 9860, item = 96, n = 1 },                 -- THUNDERSTONE in the stone circle
        { id = "saltglare_f2", x = -2260, z = 11080, item = 69, n = 1, hidden = true },  -- PP UP in the truck's crates
        { id = "saltglare_f3", x = -3340, z = 9230, item = 203, n = 1, hidden = true },  -- SOFT SAND in the pit
        { id = "saltglare_f4", x = -2530, z = 9330, item = 25, n = 1, hidden = true },   -- MAX REVIVE by the bones
        { id = "saltglare_f5", x = -3520, z = 11450, item = 108, n = 3 },                -- STARDUST x3 under the spires
      },
    },
  },
  -- road content outside the storms (road units): Roska's dugout door + its mouth, the rider's camp below the wall
  adds = {
    {
      road = "plus:road_r1",
      doors = { { id = "to_desert_dugout", x = 700, z = 8700, r = 14, to = { room = "plus:desert_dugout", entry = 1 }, back = { 655, 8700, 270 }, backFor = { room = "plus:desert_dugout", door = "dugout_out" } } },
      decor = {
        { "desert.rock_ledge", 712, 8640, 270, 1.4 }, { "desert.rock_ledge", 712, 8760, 270, 1.4 }, { "desert.hoodoo_pair", 780, 8700, 270, 1.5 },
        { "original3.signpost_old", 664, 8648, 270, 1.2 }, { "lights.barrel_lantern", 676, 8668, 0, 1 }, { "outskirt.drums_green_pair", 690, 8790, 0, 1 },
        { "desert.rock_flat_a", 670, 8700, 0, 1.2, solid = false },
        -- the DUST RIDER's camp by a stripped truck, below the storm wall
        { "cipher_lab.cipher_truck", 1390, 8930, 250, 1.1 }, { "snagem.scrap_plate", 1290, 8740, 20, 1 }, { "original.campfire", 1300, 8840, 0, 1 },
        { "outskirt.wagon_wheel", 1330, 8720, 0, 1 },
      },
      -- the camp stood on an outcrop (the rider 67 u above the sand beside him): level ground under it
      flats = { { id = "desert_rider_camp", x = 1300, z = 8830, r = 130, ramp = 220, y = 0, road = false } },
      npcs = {
        { id = "desert_rider", char = 41, x = 1250, y = 18, z = 8820, f = 270, talk = "desert.talk_rider", name = "desert.rider_name", when = { flag = "desert.asked" } },
      },
    },
  },
  scripts = {
    talk_roska = function(p)
      p.speaker("roska")
      if p.flag("goggles") then
        if p.flag("done") then p.say("roska_after") else p.say("roska_go") end
        return
      end
      if not p.flag("asked") then
        p.say("roska_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if not p.flag("kiln_lit") then p.say("roska_kiln"); return end
      if not p.flag("glass") then
        p.say("roska_glass")
        p.setFlag("glass")
      end
      if not p.flag("frame") then p.say("roska_frame"); return end
      p.say("roska_fit")
      p.setFlag("goggles")
      p.speaker(nil)
      p.say("got_goggles")
      p.speaker("roska")
      p.say("roska_explain")
    end,
    talk_rider = function(p)
      p.speaker("rider")
      if p.flag("frame") then p.say("rider_after"); return end
      p.say("rider_intro")
      local r = p.trainer("rider")
      if r ~= "won" then return end
      p.speaker("rider")
      p.say("rider_beaten")
      p.setFlag("frame")
      p.speaker(nil)
      p.say("got_frame")
    end,
    -- the storm wall (plus/desert/DesertStorm runs it the first time the wind drives Wes back on a visit)
    storm_wall = function(p)
      p.speaker(nil)
      p.say("wall")
      if not p.flag("wall_seen") then p.setFlag("wall_seen") end
      if not p.flag("asked") then p.say("wall_hint") else p.say("wall_hint_asked") end
    end,
    -- the dugout's kiln: the TYPE PUZZLE (kind "type", thing "brazier", flag desert.kiln_lit) does the work; this is its look
    kiln_look = function(p) p.speaker(nil); if p.flag("kiln_lit") then p.say("kiln_hot") else p.say("kiln_cold") end end,
    -- the Sunken Shrine (plus:desert_ruin)
    shrine_tablet = function(p) p.speaker(nil); p.say("tablet") end,
    vault_seal = function(p)
      p.speaker(nil)
      if not p.flag("vault_seen") then p.setFlag("vault_seen") end
      local credits, badges = p.discFlag(1144), p.badges()
      if credits and badges >= 2 then
        p.say("vault_awake")
        if not p.flag("vault_found") then p.setFlag("vault_found") end
        return
      end
      p.say("vault_sealed")
    end,
  },
}
