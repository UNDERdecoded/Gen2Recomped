-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Pokemon XD (ach4). Our own words; what is read is explained in
-- src/achievements/GcHost.lua: "s:270" = the story value has reached 270,
-- "sn:73" / "pu:73" = Shadow Pokemon number 73 snagged / purified, a number =
-- a story flag.
-- Ids and keys never change or get reused once released: new ones go on the end.

local Common = require("src.achievements.lists.common")

return function()
  local b = Common.new()
  local story, side = b.story, b.side
  local SECRET, BONUS = { secret = true }, { bonus = true }

  -- the story
  story(1, "jovi", "Hide and Seek Champion", "Find Jovi at Kaminko's house.", 5, "secret:pink", { flag = "s:60" })
  story(2, "lab_raid", "Uninvited Guests", "Drive the Cipher agent away from the HQ Lab.", 5, "shield:red", { flag = "s:100" })
  story(3, "part", "Spare Parts", "Fetch the Machine Part from Gateon Port.", 5, "unlock:gray", { flag = "s:180" })
  story(4, "eagun", "Old Friends at the Shrine", "Follow Eagun to Agate Village's shrine.", 5, "leaf:green", { flag = "s:270" })
  story(5, "lovrina", "Off Key", "Beat Lovrina in the Cipher Lab.", 10, "music:pink", { flag = "s:350" })
  story(6, "chamber", "Power On", "Start up the Purify Chamber.", 10, "gem:cyan", { flag = "s:370" })
  story(7, "mirorb", "The Hair Arrives First", "Beat Miror B. at the Cave Poke Spot.", 10, "music:orange", { flag = "s:480" })
  story(8, "onbs", "Back on the Air", "Get Cipher out of the ONBS building.", 10, "flag:blue", { flag = "s:500" })
  story(9, "snattle", "Vote of No Confidence", "Beat Snattle under Phenac City's stadium lights.", 10, "award:purple", { flag = "s:580" })
  story(10, "phenac", "Real Neighbours", "Set the people of Phenac City free.", 10, "key:blue", { flag = "s:630" })
  story(11, "libra", "Ship out of Water", "Search the bridge of the S.S. Libra.", 10, "anchor:gray", { flag = "s:750" })
  story(12, "outskirt", "Encore", "Beat Miror B. at the Outskirt Stand.", 10, "star:orange", { flag = "s:770" })
  story(13, "snagem", "Mine, Thank You", "Take the Snag Machine back from Team Snagem.", 10, "target:red", { flag = "s:800" })
  story(14, "gorigan", "Muscle and Machinery", "Beat Gorigan at the Cipher Key Lair.", 10, "bomb:red", { flag = "s:860" })
  story(15, "robo", "Seaworthy, Mostly", "See Robo Kyogre finished in Gateon Port.", 10, "fish:blue", { flag = "s:880" })
  story(16, "rematch", "Term Limit", "Beat Snattle again on Citadark Isle.", 10, "sword:purple", { flag = "s:900" })
  story(17, "ardos", "Older Brother", "Beat Ardos at the top of Citadark Isle.", 10, "flame:orange", { flag = "s:910" })
  story(18, "eldes", "Younger Brother", "Beat Eldes in Citadark's dome.", 10, "bolt:blue", { flag = "s:940" })
  story(19, "darkness", "Storm Front", "Get past Shadow Lugia.", 25, "moon:purple", { flag = "s:950" })
  b.win(20, "credits", "Clear Skies over Orre", "Beat Cipher's grand master, watch the credits and come home.", 50, "crown:gold", { flag = "s:end" })

  -- Shadow Pokemon: 83 of them
  side(21, "snag_1", "First Throw", "Have your first Shadow Pokemon.", 5, "target:gray", { value = "snagged", at = 1 })
  side(22, "snag_10", "Ten Fewer Problems", "Have had 10 Shadow Pokemon.", 10, "target:blue", { value = "snagged", at = 10 })
  side(23, "snag_30", "Professional Catcher", "Have had 30 Shadow Pokemon.", 10, "target:green", { value = "snagged", at = 30 })
  side(24, "snag_60", "Cipher's Empty Shelves", "Have had 60 Shadow Pokemon.", 25, "target:orange", { value = "snagged", at = 60 })
  side(25, "snag_83", "The Whole Catalogue", "Have had all 83 Shadow Pokemon.", 50, "target:gold", { value = "snagged", at = 83 })
  side(26, "purify_1", "Unlocked Heart", "Purify a Shadow Pokemon.", 5, "heart:pink", { value = "purified", at = 1 })
  side(27, "purify_10", "Good Company", "Purify 10 Shadow Pokemon.", 10, "heart:orange", { value = "purified", at = 10 })
  side(28, "purify_30", "Chamber Regular", "Purify 30 Shadow Pokemon.", 25, "heart:cyan", { value = "purified", at = 30 })
  side(29, "purify_83", "Not a Shadow in Sight", "Purify all 83 Shadow Pokemon.", 50, "heart:gold", { value = "purified", at = 83 })
  side(30, "full_set", "Round Table", "Put a Shadow Pokemon and four friends in one Purify Chamber set.", 5, "together:cyan", { value = "fullSets", at = 1 })
  side(31, "nine_sets", "No Vacancies", "Have a Shadow Pokemon in all nine Purify Chamber sets at once.", 25, "together:gold", { value = "busySets", at = 9 })
  side(32, "birds", "Three Sets of Wings", "Snag Articuno, Zapdos and Moltres.", 25, "sparkles:cyan", { flags = { "sn:76", "sn:74", "sn:75" } }, SECRET)
  side(33, "dragonite", "Greevil's Pride", "Snag Greevil's Dragonite.", 25, "swords:orange", { flag = "sn:80" }, SECRET)
  side(34, "lugia", "Eye of the Storm", "Snag Shadow Lugia.", 25, "ghost:purple", { flag = "sn:73" }, SECRET)
  side(35, "lugia_pure", "Silver Again", "Purify Lugia.", 50, "magic:gold", { flag = "pu:73" }, SECRET)
  side(36, "second_chance", "Finders, Keepers", "Snag a Shadow Pokemon that got away from you once.", 10, "compass:orange", { value = "regained", at = 1 }, BONUS)

  -- out and about
  side(37, "spot_rock", "Under the Rocks", "Own a Pokemon that lives at the Rock Poke Spot.", 5, "mountain:orange", { value = "spotRock", at = 1 })
  side(38, "spot_oasis", "By the Water", "Own a Pokemon that lives at the Oasis Poke Spot.", 5, "leaf:cyan", { value = "spotOasis", at = 1 })
  side(39, "spot_cave", "Out of the Dark", "Own a Pokemon that lives at the Cave Poke Spot.", 5, "bug:purple", { value = "spotCave", at = 1 })
  side(40, "spot_all", "Snacks for Everyone", "Own all nine kinds that live at the Poke Spots.", 25, "gift:green", { value = "spotKinds", at = 9 })
  side(41, "eevee", "One of Five", "Evolve an Eevee.", 5, "star:cyan", { value = "eevee", at = 1 })
  side(42, "togepi", "Safe Hands", "Bring Hordel his Togepi back, purified.", 10, "gift:pink", { value = "hordel", at = 2 })
  side(43, "trades", "Duking's Best Customer", "Make all three of Duking's trades.", 10, "dice:orange", { flags = { 1653, 1654, 1655 } })
  side(44, "kinds_25", "Growing Family", "Own 25 different kinds of Pokemon.", 10, "book:green", { value = "kinds", at = 25 })
  side(45, "kinds_60", "Room in the PC?", "Own 60 different kinds of Pokemon.", 25, "book:gold", { value = "kinds", at = 60 })

  -- battles for their own sake
  side(46, "mt_10", "First Rest Stop", "Clear the first area of Mt. Battle's 100 battles.", 5, "steps:green", { flag = 2290 })
  side(47, "mt_50", "Thin Air", "Clear the fifth area of Mt. Battle's 100 battles.", 25, "steps:orange", { flag = 2304 })
  side(48, "mt_100", "Hundred and Done", "Win all 100 battles of Mt. Battle in one climb.", 50, "mountain:gold", { value = "mtBattle", at = 100 })
  side(49, "cd_1", "Press Play", "Win a Battle CD.", 5, "puzzle:blue", { value = "cds", at = 1 })
  side(50, "cd_10", "Track Ten", "Win 10 different Battle CDs.", 10, "puzzle:green", { value = "cds", at = 10 })
  side(51, "cd_25", "Side B", "Win 25 different Battle CDs.", 25, "puzzle:orange", { value = "cds", at = 25 })
  side(52, "cd_50", "Complete Collection", "Win all 50 Battle CDs.", 50, "puzzle:gold", { value = "cds", at = 50 }, BONUS)
  side(53, "pyrite_colo", "Street Rules", "Win the knockout challenge at the Pyrite Colosseum.", 10, "trophy:orange", { value = "pyriteColo", at = 1 })
  side(54, "realgam_colo", "Tower Lights", "Win the knockout challenge at Realgam Tower.", 10, "trophy:blue", { value = "realgamColo", at = 1 })
  side(55, "orre_1", "By Invitation", "Win a challenge at the Orre Colosseum.", 25, "trophy:red", { value = "orreColo", at = 1 })
  side(56, "orre_7", "Undisputed", "Win all seven challenges at the Orre Colosseum.", 50, "trophy:gold", { value = "orreColo", at = 7 })

  -- the team and the purse
  side(57, "full_party", "Scooter for Seven", "Travel with a full party.", 5, "together:blue", { party = 6 })
  side(58, "level_50", "Well Travelled", "Raise a Pokemon to level 50.", 10, "steps:blue", { level = 50 })
  side(59, "level_100", "Nothing Left to Learn", "Raise a Pokemon to level 100.", 25, "steps:gold", { level = 100 })
  side(60, "rich", "Weekend Money", "Carry 100,000 in cash.", 10, "coins:gold", { money = 100000 })

  return b.list("Pokemon XD")
end
