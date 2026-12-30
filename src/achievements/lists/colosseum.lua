-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Pokemon Colosseum (ach3). Our own words; numbers are the
-- story's flags, read through src/achievements/GcHost.lua.
-- Ids and keys never change or get reused once released: new ones go on the end.

local Common = require("src.achievements.lists.common")

return function()
  local b = Common.new()
  local story, side = b.story, b.side

  -- the story
  story(1, "left_snagem", "Burned Bridges", "Leave Team Snagem behind and see your face on the news.", 5, "bomb:orange", { flag = 987 })
  story(2, "gate", "What's in the Sack?", "Beat the two men at Phenac City's gate.", 5, "unlock:orange", { flag = 995 })
  story(3, "phenac", "Imposters", "Beat Cipher's people in Phenac City's gym.", 10, "shield:blue", { flag = 1015 })
  story(4, "duking", "A Big Man's Worry", "Hear out Duking in Pyrite Town.", 5, "gift:pink", { flag = 1029 })
  story(5, "pyrite", "First Prize", "Win the tournament at the Pyrite Colosseum.", 10, "trophy:orange", { flag = 1033 })
  story(6, "mirorb", "Last Dance", "Beat Miror B. in his cave hideout.", 10, "music:pink", { flag = 1043 })
  story(7, "agate", "Among the Trees", "Reach Agate Village.", 5, "leaf:green", { flag = 1056 })
  story(8, "relic", "Hands Off the Stone", "Keep Cipher away from Agate's Relic Stone.", 10, "gem:green", { flag = 1064 })
  story(9, "dakim", "Shaky Ground", "Beat Dakim at Mt. Battle.", 10, "mountain:red", { flag = 2678 })
  story(10, "under", "Going Down", "Get the lift to The Under running.", 5, "key:gray", { flag = 1079 })
  story(11, "venus", "End of Broadcast", "Beat Venus in her own studio.", 10, "heart:purple", { flag = 1098 })
  story(12, "ein", "Peer Pressure", "Beat Ein in the Shadow Pokemon Lab.", 10, "bolt:cyan", { flag = 2644 })
  story(13, "tower", "Doors Are Open", "Reach Realgam Tower.", 10, "build:gray", { flag = 1118 })
  b.win(14, "credits", "Nothing Left to Snag From", "Beat Cipher's leader and see the credits.", 50, "crown:gold", { flag = 1144 })

  -- Shadow Pokemon
  side(15, "snag_1", "Legal Grey Area", "Snag a Shadow Pokemon.", 5, "target:purple", { value = "snagged", at = 1 })
  side(16, "snag_6", "Half a Dozen", "Snag 6 Shadow Pokemon.", 5, "target:gray", { value = "snagged", at = 6 })
  side(17, "snag_15", "Practised Hands", "Snag 15 Shadow Pokemon.", 10, "target:blue", { value = "snagged", at = 15 })
  side(18, "snag_30", "Cipher's Worst Customer", "Snag 30 Shadow Pokemon.", 25, "target:orange", { value = "snagged", at = 30 })
  side(19, "snag_48", "Every Last One", "Snag all 48 Shadow Pokemon.", 50, "target:gold", { value = "snagged", at = 48 })
  side(20, "purify_1", "First Thaw", "Purify a Shadow Pokemon.", 5, "sun:pink", { value = "purified", at = 1 })
  side(21, "purify_5", "Bedside Manner", "Purify 5 Shadow Pokemon.", 10, "sun:orange", { value = "purified", at = 5 })
  side(22, "purify_15", "Open Hearts", "Purify 15 Shadow Pokemon.", 25, "sun:cyan", { value = "purified", at = 15 })
  side(23, "purify_30", "Patience of a Saint", "Purify 30 Shadow Pokemon.", 25, "sun:purple", { value = "purified", at = 30 })
  side(24, "purify_48", "No Shadows Left", "Purify all 48 Shadow Pokemon.", 50, "sun:gold", { value = "purified", at = 48 })

  -- the ones to look out for
  side(25, "entei", "Out of the Fire", "Snag Entei.", 10, "flame:red", { flag = 2146 }, { secret = true })
  side(26, "suicune", "Still Water", "Snag Suicune.", 10, "sparkles:cyan", { flag = 2148 }, { secret = true })
  side(27, "raikou", "Caught in the Act", "Snag Raikou.", 10, "bolt:gold", { flag = 2159 }, { secret = true })
  side(28, "beasts_home", "The Pack Runs Free", "Purify Entei, Suicune and Raikou.", 25, "heart:gold", { flags = { 1282, 1284, 1295 } }, { secret = true })
  side(29, "skarmory", "Old Boss, New Pokemon", "Snag the Skarmory of Team Snagem's boss.", 10, "sword:gray", { flag = 2163 }, { secret = true })
  side(30, "metagross", "Heavy Metal", "Snag Metagross.", 10, "shield:cyan", { flag = 2168 }, { secret = true })
  side(31, "tyranitar", "One Throw Left", "Snag the Tyranitar of Cipher's leader.", 25, "skull:green", { flag = 2169 }, { secret = true })
  side(32, "hooh", "Seven Colours", "Purify everyone, finish the story and meet Ho-Oh.", 50, "magic:gold", { flag = 2813 }, { secret = true })

  -- the team and the purse
  side(33, "full_party", "Room for Six", "Travel with a full party.", 5, "dice:blue", { party = 6 })
  side(34, "level_50", "Halfway There", "Raise a Pokemon to level 50.", 10, "steps:blue", { level = 50 })
  side(35, "level_100", "As Far as It Goes", "Raise a Pokemon to level 100.", 25, "steps:gold", { level = 100 })
  side(36, "rich", "Deep Pockets", "Carry 100,000 in cash.", 10, "coins:gold", { money = 100000 })
  side(37, "coupons_1", "Loyalty Card", "Win your first Poke Coupons.", 5, "award:green", { value = "coupons", at = 1 })
  side(38, "coupons_10000", "Big Winner", "Hold 10,000 Poke Coupons at once.", 25, "award:gold", { value = "coupons", at = 10000 })

  return b.list("Pokemon Colosseum")
end
