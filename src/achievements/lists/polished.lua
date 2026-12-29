-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Polished Crystal (ach2b). Titles and descriptions are our own.
-- The hack numbers its events its own way, so nothing here is shared with
-- lists/gen2.lua: every EVENT_G2_nnnn below was read from its own scripts.
-- Ids and keys never change once released.

local Common = require("src.achievements.lists.common")

local function F(n) return ("EVENT_G2_%04d"):format(n) end
local function FF(...) return Common.names("EVENT_G2_%04d", ...) end
local function MON(...) return Common.names("SPECIES_%03d", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Johto
  story(1, "first_partner", "Lyra Picks Next", "Choose your first partner in Professor Elm's lab.", 5, "heart:green", { party = 1 })
  story(2, "mystery_egg", "Not an Omelette", "Fetch Mr. Pokemon's discovery.", 5, "gift:pink", { flag = F(31) })
  story(3, "badge_1", "Clipped Wings", "Win the Zephyr Badge from Falkner in Violet City.", 10, "medal:gray", { badge = "ZEPHYRBADGE" })
  story(4, "slowpoke_well", "Well, Well", "Chase Team Rocket out of the Slowpoke Well.", 10, "fish:pink", { flag = F(49) })
  story(5, "badge_2", "Swatted", "Win the Hive Badge from Bugsy in Azalea Town.", 10, "medal:green", { badge = "HIVEBADGE" })
  story(6, "cut", "Charcoal Apprentice", "Help out in Ilex Forest and learn how to clear small trees.", 5, "leaf:green", { flag = F(16) })
  story(7, "badge_3", "There, There", "Win the Plain Badge from Whitney in Goldenrod City.", 10, "medal:orange", { badge = "PLAINBADGE" })
  story(8, "odd_tree", "Bark and Bite", "Splash the tree that blocks Route 36.", 5, "leaf:orange", { flag = F(48) })
  story(9, "beasts", "Through the Floorboards", "Fall in on three legends below the Burned Tower.", 10, "flame:purple", { flag = F(125) })
  story(10, "badge_4", "Seance Over", "Win the Fog Badge from Morty in Ecruteak City.", 10, "medal:purple", { badge = "FOGBADGE" })
  story(11, "badge_5", "Rock Lifter", "Win the Storm Badge from Chuck in Cianwood City.", 10, "medal:blue", { badge = "STORMBADGE" })
  story(12, "amphy", "House Call at Sea", "Cure the Ampharos of the Olivine Lighthouse.", 10, "sun:gold", { flag = F(38) })
  story(13, "badge_6", "Iron Nerves", "Win the Mineral Badge from Jasmine in Olivine City.", 10, "medal:cyan", { badge = "MINERALBADGE" })
  story(14, "hideout", "Behind the Gift Shop", "Switch off the machine under Mahogany Town with Lance.", 10, "secret:red", { flag = F(40) })
  story(15, "badge_7", "Snow Shovel", "Win the Glacier Badge from Pryce in Mahogany Town.", 10, "medal:pink", { badge = "GLACIERBADGE" })
  story(16, "radio_tower", "Regular Programming", "Free the Radio Tower and its director.", 25, "build:red", { flag = F(39) })
  story(17, "badge_8", "Clan Approval", "Win the Rising Badge of the Blackthorn dragon clan.", 25, "medal:red", { badge = "RISINGBADGE" })
  b.win(18, "champion", "Polished to a Shine", "Beat the Elite Four and the Champion, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- Kanto, afterwards
  side(19, "machine_part", "Spare Parts", "Get the Power Plant running again.", 10, "bolt:gold", { flag = F(318) })
  side(20, "snorlax", "Rise and Shine", "Wake the Snorlax that sleeps on the road.", 10, "music:green", { flag = F(1834) })
  side(21, "badges_16", "Full Badge Case", "Hold all sixteen badges.", 50, "medal:gold", { badges = 16 })
  side(22, "professors", "Peer Review", "Beat both Professor Elm and Professor Oak in battle.", 25, "book:purple", { flags = FF(1455, 1454) })
  side(23, "red", "Summit Meeting", "Beat the trainer who says nothing on Mt. Silver.", 50, "mountain:red", { flag = F(351) }, { secret = true })
  side(24, "clefairy_doll", "Torn Ear and All", "Bring back the doll the Copycat lost.", 5, "heart:pink", { flag = F(322) })
  side(25, "hyper_test", "Honorary Degree", "Pass the Hyper Test at Celadon University.", 25, "book:gold", { flag = F(370) })
  side(26, "celadon_four", "Top of the Class", "Beat all of the Celadon Four on campus.", 10, "swords:blue", { flags = FF(1409, 1410, 1411, 1432) })
  side(27, "agatha", "Respect Your Elders", "Beat Agatha at the Soul House.", 10, "ghost:purple", { flag = F(1463) })

  -- people on the road
  side(28, "steven", "Rock Collector", "Beat Steven inside the Embedded Tower.", 25, "gem:gray", { flag = F(1464) })
  side(29, "cynthia", "Trainer's Intuition", "Beat Cynthia at the Mystri Stage.", 25, "star:cyan", { flag = F(1465) })
  side(30, "go_leaders", "Pick a Colour", "Beat Candela, Blanche and Spark.", 25, "target:orange", { flags = FF(1474, 1475, 1476) })
  side(31, "stat_trainers", "Travelling Companions", "Beat Cheryl, Riley, Buck and Marley where they train.", 25, "shield:green", { flags = FF(1466, 1467, 1468, 1469) })
  side(32, "anabel", "Eyes on the Tower", "Beat Anabel outside the Battle Tower.", 10, "castle:purple", { flag = F(1471) })

  -- side roads
  side(33, "sprout", "Bend, Don't Break", "Beat the elder of Sprout Tower.", 5, "castle:green", { flag = F(22) })
  side(34, "good_rod", "Better Tackle", "Get the Good Rod in Olivine City.", 5, "fish:blue", { flag = F(25) })
  side(35, "surf", "Between Two Dances", "Learn to surf in Ecruteak's theater.", 5, "music:pink", { flag = F(18) })
  side(36, "bicycle", "First-Rate Wheels", "Get a Bicycle in Goldenrod City.", 5, "fast:cyan", { flag = F(96) })
  side(37, "shuckle", "House Sitting", "Mind a frightened man's Shuckle.", 5, "shield:orange", { flag = F(74) })
  side(38, "dratini", "Gift of the Clan", "Be given a Dratini in the Dragon Shrine.", 10, "gift:blue", { flag = F(288) }) -- (6, set with it, is a passing one: gone after a load)
  side(39, "kanto_partner", "Friends of Yellow", "Be given a partner by Professor Oak, Ivy or Yellow.", 10, "heart:red", { anyFlag = FF(738, 734, 735, 736, 739, 1833) })
  side(40, "ruins", "Tile by Tile", "Solve all four stone puzzles in the Ruins of Alph.", 10, "puzzle:purple", { flags = FF(545, 546, 547, 548) })
  side(41, "gyarados", "Tide Turner", "Own a Gyarados.", 10, "flame:blue", { has = MON(130) })

  -- legends
  side(42, "birds", "Fire, Ice and Lightning", "Catch Articuno, Zapdos and Moltres.", 25, "sun:orange", { has = MON(144, 145, 146) })
  side(43, "mewtwo", "The Deepest Room", "Catch Mewtwo in Cerulean Cave.", 25, "magic:purple", { has = MON(150) }, { secret = true })
  side(44, "sky_sea", "Silver and Rainbow", "Catch both Lugia and Ho-Oh.", 50, "moon:blue", { has = MON(249, 250) }, { secret = true })

  -- the Pokedex
  side(45, "dex_25", "Short List", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(46, "dex_60", "Lab Darling", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(47, "dex_120", "Ribbon Bookmark", "Register 120 kinds of Pokemon as owned.", 50, "book:gold", { owned = 120 })
  side(48, "dex_240", "The Long Way Round", "Register 240 kinds of Pokemon as owned.", 50, "star:gold", { owned = 240 }, { bonus = true })
  side(49, "seen_150", "Wide Eyes", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60)
  return b.list("Pokemon Polished Crystal")
end

return build
