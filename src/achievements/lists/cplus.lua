-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Heart of Orre (ach3). Our own words; read through
-- src/achievements/GcHost.lua: numbers are the story's flags, "ns.name" the
-- mod's own flags, "q:id" a finished quest.
-- Ids and keys never change or get reused once released: new ones go on the end.

local Common = require("src.achievements.lists.common")

local function snag(...)
  local out = {}
  for i = 1, select("#", ...) do out[i] = ("shadow.snag_sh%d"):format((select(i, ...))) end
  return out
end

local function quests(fmt, from, to)
  local out = {}
  for i = from, to do out[#out + 1] = ("q:" .. fmt):format(i) end
  return out
end

return function()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Orre's own story
  story(1, "gate", "Heavier Than It Looks", "Stop the two men dragging a sack out of Phenac City.", 5, "unlock:orange", { flag = 995 })
  story(2, "phenac", "False Faces", "Clear Cipher's people out of Phenac City's gym.", 5, "shield:blue", { flag = 1015 })
  story(3, "pyrite", "Crowd Favourite", "Win the tournament at the Pyrite Colosseum.", 10, "trophy:orange", { flag = 1033 })
  story(4, "mirorb", "Music Off", "Beat Miror B. in the cave under Pyrite Town.", 10, "music:pink", { flag = 1043 })
  story(5, "dakim", "Landslide", "Beat Dakim at the top of Mt. Battle's trail.", 10, "mountain:red", { flag = 2678 })
  story(6, "venus", "Off the Air", "Beat Venus in The Under.", 10, "heart:purple", { flag = 1098 })
  story(7, "ein", "Lab Safety", "Beat Ein at the bottom of the Shadow Pokemon Lab.", 10, "bolt:cyan", { flag = 2644 })
  story(8, "tower", "The Tallest Lie in Orre", "Reach the foot of Realgam Tower.", 5, "build:gray", { flag = 1118 })
  story(9, "credits", "Orre Breathes Again", "Bring down Cipher's leader and see the first credits.", 25, "flag:gold", { flag = 1144 })

  -- the gym circuit
  story(10, "gym1", "Down the Mine", "Win a badge in the Pyrite Ore Hall.", 10, "medal:orange", { flag = "hm.badge_1" })
  story(11, "gym2", "Right on Schedule", "Win a badge in the Stand Rail Yard.", 10, "medal:gray", { flag = "hm.badge_2" })
  story(12, "gym3", "Lights Down", "Win a badge in the Under Lamp Hall.", 10, "medal:purple", { flag = "hm.badge_3" })
  story(13, "gym4", "High Pressure", "Win a badge in the Phenac Pump Hall.", 10, "medal:blue", { flag = "hm.badge_4" })
  story(14, "gym5", "Handle With Tongs", "Win a badge at Ember Station.", 10, "medal:red", { flag = "hm.badge_5" })
  story(15, "gym6", "Lean Into It", "Win a badge in the Windward Gym.", 10, "medal:green", { flag = "hm.badge_6" })
  story(16, "gym7", "Cold Reception", "Win a badge in the Saltwind Ice House.", 10, "medal:cyan", { flag = "hm.badge_7" })
  story(17, "gym8", "Nothing Above You", "Win the eighth badge in the Highmesa Wind Arena.", 25, "medal:gold", { flag = "hm.badge_8" })

  -- the league
  story(18, "crest", "One of Ours", "Answer every Ranger call and be given the Rangers' crest.", 25, "award:green", { flag = "ranger_rs8.crest" })
  story(19, "victory_road", "The Long Way Up", "Cross Victory Road and enter the Orre League.", 10, "mountain:gold", { flag = "league.lobby" })
  story(20, "elite_four", "Four Doors", "Beat all four of the Orre League's Elite Four.", 25, "swords:purple",
    { flags = { "league.beat_e1_marisol", "league.beat_e2_grier", "league.beat_e3_soren", "league.beat_e4_kaela" } })
  b.win(21, "champion", "The Heart of Orre", "Become Champion and enter Orre's Hall of Fame.", 50, "crown:gold", { value = "fame" })

  -- the mod's story
  side(22, "last_job", "Two Weeks' Notice", "Play the prologue and leave Team Snagem the loud way.", 10, "bomb:red", { flag = "q:p1" }, { type = "missable" })
  side(23, "interludes", "Between the Lines", "Finish the nine chapters that lead up to the tower.", 25, "book:blue", { flags = quests("i%d", 1, 9) })
  side(24, "after_tower", "Mopping Up", "Finish Recovery Squad and Snagem Regroups after the tower.", 10, "shield:green", { flags = { "q:e2", "q:e3" } })
  side(25, "echoes", "Out of Time", "Finish the chapter Echoes of Orre.", 10, "hourglass:cyan", { flag = "q:e10" }, { secret = true })
  side(26, "umbral", "Lights On Below", "Shut the Umbral Works down for good.", 25, "ghost:purple", { flag = "q:e17" }, { secret = true })
  side(27, "collector", "Not for Sale", "Put an end to the Collector's trade.", 25, "gem:red", { flag = "q:e13" }, { secret = true })
  side(28, "skyfall", "Off the Ground", "Finish Skyfall and give the Aerie its sky back.", 25, "rocket:orange", { flag = "q:salv" }, { secret = true })
  side(29, "brightvein", "Closed for Good", "Shut Cipher's crystal mine in the Brightvein.", 10, "gem:cyan", { flag = "q:i9" })
  side(30, "north", "Dress Warmly", "Take the ice road into the Northreach and finish Word from the North.", 10, "compass:cyan", { flag = "q:ice" })
  side(31, "tidewrack", "Finders Keepers", "Find the Tidewrack Hoard.", 10, "anchor:blue", { flag = "q:tw" })

  -- field moves and roads
  side(32, "field_moves", "No Road Needed", "Earn all eight field moves.", 25, "compass:green",
    { flags = { "hm.has_rock_smash", "hm.has_strength", "hm.has_flash", "hm.has_surf", "hm.has_rock_climb", "hm.has_defog", "hm.has_dive", "hm.has_fly" } })
  side(33, "bike", "Grease Monkey", "Get the bike running the way it should in Grease and Gears.", 5, "car:orange", { flag = "q:bike" })
  side(34, "rail", "All Aboard", "Get the Orre Rail Line running again.", 10, "steps:gray", { flag = "q:rail" })
  side(35, "jump", "Mind the Gap", "Finish the Pillar Running quest.", 10, "fast:green", { flag = "q:jump1" })
  side(36, "errands_10", "Glad to Help", "Finish 10 numbered side quests.", 10, "together:green", { value = "sideQuests", at = 10 })
  side(37, "errands_30", "Everybody Knows You", "Finish 30 numbered side quests.", 25, "together:blue", { value = "sideQuests", at = 30 })
  side(38, "errands_60", "Orre's Handyman", "Finish 60 numbered side quests.", 50, "together:gold", { value = "sideQuests", at = 60 })

  -- Shadow Pokemon and light
  side(39, "snag_1", "Not Yours Any More", "Snag a Shadow Pokemon.", 5, "target:purple", { value = "snaggedAll", at = 1 })
  side(40, "snag_25", "Sticky Fingers", "Snag 25 Shadow Pokemon.", 10, "target:orange", { value = "snaggedAll", at = 25 })
  side(41, "snag_75", "Clean Sweep", "Snag 75 Shadow Pokemon.", 50, "target:gold", { value = "snaggedAll", at = 75 })
  side(42, "purify_1", "Door Opened", "Purify a Shadow Pokemon.", 5, "sun:pink", { value = "purified", at = 1 })
  side(43, "purify_20", "Warm Again", "Purify 20 of the Shadow Pokemon Cipher made.", 25, "sun:orange", { value = "purified", at = 20 })
  side(44, "light", "First Glow", "Raise a Pokemon until it becomes a Light Pokemon.", 10, "sparkles:gold", { value = "light", at = 1 })
  side(45, "radiant", "Bright Enough to Read By", "Have a Pokemon pass the Radiant trial.", 25, "sun:gold", { value = "light", at = 2 })

  -- legends
  side(46, "birds", "Three Storms", "Snag Articuno, Zapdos and Moltres.", 25, "flame:orange", { flags = snag(12, 15, 17) }, { secret = true })
  side(47, "weather", "Land, Sea and Sky", "Snag Groudon, Kyogre and Rayquaza.", 25, "mountain:green", { flags = snag(27, 29, 33) }, { secret = true })
  side(48, "golems", "Set in Stone", "Snag Regirock, Regice and Registeel.", 25, "castle:gray", { flags = snag(34, 35, 36) }, { secret = true })
  side(49, "eons", "Two of a Kind", "Snag Latias and Latios.", 25, "heart:red", { flags = snag(30, 31) }, { secret = true })
  side(50, "tower_duo", "Silver and Rainbow", "Snag Lugia and Ho-Oh.", 25, "magic:cyan", { flags = snag(32, 41) }, { secret = true })
  side(51, "small_wonders", "Hard to Believe", "Snag Jirachi, Deoxys and Celebi.", 25, "star:cyan", { flags = snag(38, 39, 40) }, { secret = true })
  side(52, "genes", "Copy and Original", "Snag Mew and Mewtwo.", 25, "magic:pink", { flags = snag(45, 46) }, { secret = true })
  side(53, "homecoming", "Where You Belong", "Bring a purified legendary back to the place it was taken from.", 10, "heart:gold", { value = "homecomings", at = 1 })
  side(54, "gems", "A Pocketful of Weather", "Hold the gems of all eighteen legendaries.", 50, "gem:gold", { value = "gems", at = 18 })

  -- side games
  side(55, "raid", "Strength in Numbers", "Win a Shadow raid and bring home its purified Pokemon.", 10, "skull:purple", { value = "raidPrizes", at = 1 })
  side(56, "hall", "Seven in a Row", "Clear a full set in the Orre Battle Hall.", 10, "sword:blue", { flag = "bt.set_any" })
  side(57, "realgam_elite", "Tower Tops", "Win the Realgam Elite.", 25, "trophy:purple", { flag = "elite.champion" })
  side(58, "camp", "Cages Open", "Free the Pokemon held in one of the Rustfang Ring's camps.", 10, "key:red",
    { test = function(v) for k, on in pairs(v.doc and v.doc.flags or {}) do if on and k:match("^camp1%.%w+_claimed$") then return true end end return false end })
  side(59, "summon", "Is Anybody There?", "Win a battle called up by the Summoning Signal.", 10, "magic:blue", { value = "summonWins", at = 1 })
  side(60, "research_daily", "Field Notes", "Finish 10 daily research tasks.", 10, "book:green", { value = "dailyResearch", at = 10 })
  side(61, "research_long", "Peer Reviewed", "Finish all six long research tasks.", 25, "book:gold", { value = "longResearch", at = 6 })
  side(62, "wild_30", "Out in the Open", "Catch 30 wild Pokemon.", 10, "leaf:green", { value = "wildCaught", at = 30 })
  side(63, "hatch", "Worth the Walk", "Travel with a Pokemon you hatched from an Egg.", 5, "heart:green", { value = "hatched", at = 1 })

  -- the outposts
  side(64, "outpost", "Home Sweet Home", "Claim a plot and start your first outpost.", 5, "flag:orange", { value = "outposts", at = 1 })
  side(65, "build_100", "Measure Twice", "Place 100 pieces in your outposts.", 10, "build:orange", { value = "outpostPlaced", at = 100 })
  side(66, "builder_10", "Handy with a Hammer", "Reach builder level 10.", 10, "build:blue", { value = "outpostLevel", at = 10 })
  side(67, "builder_25", "Master Builder", "Reach builder level 25.", 25, "build:purple", { value = "outpostLevel", at = 25 })
  side(68, "builder_40", "Orre's Architect", "Reach builder level 40, the highest there is.", 50, "build:gold", { value = "outpostLevel", at = 40 }, { bonus = true })
  side(69, "statue", "Put Them on a Pedestal", "Set up a Pokemon statue in one of your outposts.", 5, "award:gray", { value = "statues", at = 1 })

  -- the team
  side(70, "full_party", "Room for Six", "Travel with a full party.", 5, "dice:blue", { party = 6 })
  side(71, "level_100", "As Far as It Goes", "Raise a Pokemon to level 100.", 25, "steps:gold", { level = 100 })
  side(72, "rich", "Deep Pockets", "Carry 100,000 in cash.", 10, "coins:gold", { money = 100000 })

  return b.list("Heart of Orre")
end
