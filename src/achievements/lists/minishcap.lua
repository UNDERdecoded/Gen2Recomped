-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: The Minish Cap (ach4). Our own words; what is read is explained
-- in src/achievements/ZeldaHost.lua: "i:40" = that item is owned, a number = a
-- global story flag, { value = "stage" } = the game's own count of the story.
-- Ids and keys never change or get reused once released: new ones go on the end.

local Common = require("src.achievements.lists.common")

return function()
  local b = Common.new()
  local story, side = b.story, b.side
  local BONUS = { bonus = true }

  -- the story
  story(1, "delivery", "Special Delivery", "Pick up the sword the smith made for the king.", 5, "sword:gray", { flag = "i:01" })
  story(2, "language", "Small Talk", "Eat a Jabber Nut and understand the Minish.", 5, "book:green", { flag = "i:5B" })
  story(3, "earth", "Solid Ground", "Bring home the Earth Element.", 10, "gem:green", { flag = "i:40" })
  story(4, "fire", "Warm to the Touch", "Bring home the Fire Element.", 10, "gem:red", { flag = "i:41" })
  story(5, "red_sword", "Two of a Kind", "Let the second element into your sword.", 10, "swords:red", { flag = "i:03" })
  story(6, "winds", "Nobody Home", "Get through the Fortress of Winds.", 10, "compass:orange", { flag = 4 })
  story(7, "water", "On the Rocks", "Bring home the Water Element.", 10, "gem:blue", { flag = "i:42" })
  story(8, "crypt", "A Word with the King", "Visit the royal crypt.", 10, "ghost:gray", { value = "stage", at = 7 })
  story(9, "wind", "Above the Clouds", "Bring home the Wind Element.", 10, "gem:cyan", { flag = "i:43" })
  story(10, "four_sword", "All Four at Once", "Awaken the Four Sword.", 25, "sword:gold", { flag = "i:06" })
  story(11, "glass", "What the Window Shows", "Learn where the light force is hidden.", 10, "sun:gold", { value = "stage", at = 9 })
  b.win(12, "credits", "Hat Trick", "Beat Vaati and see the credits.", 50, "crown:gold", { flag = "sawStaffroll" })

  -- the bag
  side(13, "boots", "Shoes for Sleepwalkers", "Get the Pegasus Boots.", 5, "fast:red", { flag = "i:15" })
  side(14, "jar", "Bag of Wind", "Get the Gust Jar.", 5, "puzzle:cyan", { flag = "i:11" })
  side(15, "cane", "Flip Side", "Get the Cane of Pacci.", 5, "magic:orange", { flag = "i:12" })
  side(16, "mitts", "Can You Dig It", "Get the Mole Mitts.", 5, "build:orange", { flag = "i:13" })
  side(17, "bow", "Straight Shooter", "Get the bow.", 5, "target:green", { flag = "i:09" })
  side(18, "ocarina", "Bird Call", "Get the Ocarina of Wind.", 5, "music:cyan", { flag = "i:17" })
  side(19, "cape", "Hang Time", "Get Roc's Cape.", 10, "star:blue", { flag = "i:14" })
  side(20, "bottles_4", "Four Corks", "Own all four bottles.", 25, "gift:gold", { value = "bottles", at = 4 })
  side(21, "boomerang", "Comes When It Is Called", "Own the Magic Boomerang.", 10, "compass:red", { flag = "i:0C" })
  side(22, "light_arrows", "Bright Idea", "Get the Light Arrows.", 25, "sun:cyan", { flag = "i:0A" }, BONUS)
  side(23, "mirror_shield", "Slow Digestion", "Get a Mirror Shield back from Biggoron.", 25, "shield:cyan", { flag = "i:0E" }, BONUS)
  side(24, "butterflies", "Butterfly Effect", "Catch the three butterflies that help you.", 10, "bug:cyan", { flags = { "i:70", "i:71", "i:72" } })

  -- the sword schools
  side(25, "skill_1", "First Lesson", "Learn a sword technique.", 5, "swords:green", { value = "skills", at = 1 })
  side(26, "skill_4", "Quick Study", "Learn four sword techniques.", 10, "swords:blue", { value = "skills", at = 4 })
  side(27, "skill_8", "Every Tiger's Favourite", "Learn eight sword techniques.", 25, "swords:gold", { value = "skills", at = 8 })

  -- kinstones and figurines
  side(28, "fuse_1", "It Fits!", "Fuse kinstones with somebody.", 5, "puzzle:green", { value = "fusions", at = 1 })
  side(29, "fuse_10", "Good Neighbours", "Make 10 kinstone fusions.", 5, "puzzle:blue", { value = "fusions", at = 10 })
  side(30, "fuse_25", "Town Matchmaker", "Make 25 kinstone fusions.", 10, "puzzle:red", { value = "fusions", at = 25 })
  side(31, "fuse_50", "Half the Kingdom", "Make 50 kinstone fusions.", 25, "puzzle:orange", { value = "fusions", at = 50 })
  side(32, "fuse_100", "Nobody Left to Ask", "Make all 100 kinstone fusions.", 50, "puzzle:gold", { value = "fusions", at = 100 }, BONUS)
  side(33, "figure_1", "For the Shelf", "Win a figurine from Carlov.", 5, "award:green", { value = "figurines", at = 1 })
  side(34, "figure_50", "Bigger Shelf Needed", "Own 50 figurines.", 25, "award:orange", { value = "figurines", at = 50 })
  side(35, "figure_all", "Carlov's Apprentice", "Complete the figurine collection.", 50, "award:gold", { flag = "hasAllFigurines" }, BONUS)

  -- everything else
  side(36, "hearts_10", "Big Heart, Small Hero", "Have ten hearts.", 10, "heart:red", { value = "hearts", at = 10 })
  side(37, "hearts_20", "Nothing but Heart", "Have all twenty hearts.", 50, "heart:gold", { value = "hearts", at = 20 }, BONUS)
  side(38, "rupees_300", "Room for More", "Carry 300 rupees.", 5, "coins:green", { value = "rupees", at = 300 })
  side(39, "rupees_999", "Wallet Won't Close", "Carry 999 rupees.", 25, "coins:gold", { value = "rupees", at = 999 })
  side(40, "shells_200", "Beachcomber", "Carry 200 mysterious shells.", 5, "gem:pink", { value = "shells", at = 200 })
  side(41, "kills_500", "Pest Control", "Defeat 500 enemies.", 10, "swords:gray", { value = "kills", at = 500 })

  return b.list("The Minish Cap")
end
