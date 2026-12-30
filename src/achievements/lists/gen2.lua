-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Gold, Silver and Crystal (ach2). Titles and descriptions are
-- our own. Flags are this port's EVENT_G2_nnnn story flags (Gen2Flags.lua);
-- the numbers are the same in all three unless a line says otherwise.
-- Ids and keys never change once released (Crystal's own start at 101).

local Common = require("src.achievements.lists.common")

local NAMES = { gold = "Pokemon Gold", silver = "Pokemon Silver", crystal = "Pokemon Crystal" }

local function F(n) return ("EVENT_G2_%04d"):format(n) end
local function FF(...) return Common.names("EVENT_G2_%04d", ...) end
local function MON(...) return Common.names("SPECIES_%03d", ...) end

local function build(game)
  local crystal = game == "crystal"
  local b = Common.new()
  local story, side = b.story, b.side

  -- Johto
  story(1, "first_partner", "Borrowed for an Errand", "Choose a partner in Elm's lab before running his errand.", 5, "heart:green", { flag = F(26) })
  story(2, "mystery_egg", "Handle with Care", "Collect a very odd egg from Mr. Pokemon.", 5, "gift:pink", { flag = F(30) })
  story(3, "badge_1", "Out of the Sky", "Win the Zephyr Badge from Falkner in Violet City.", 10, "medal:gray", { badge = "ZEPHYRBADGE" })
  story(4, "slowpoke_well", "Tails Off Limits", "Clear Team Rocket out of the Slowpoke Well.", 10, "fish:pink", { flag = F(43) })
  story(5, "badge_2", "Bug Report", "Win the Hive Badge from Bugsy in Azalea Town.", 10, "medal:green", { badge = "HIVEBADGE" })
  story(6, "farfetchd", "Herding Lessons", "Chase a runaway Farfetch'd back to its owner in Ilex Forest.", 5, "leaf:green", { flag = F(41) })
  story(7, "badge_3", "Don't Mention the Milk", "Win the Plain Badge from Whitney in Goldenrod City.", 10, "medal:orange", { badge = "PLAINBADGE" })
  story(8, "sudowoodo", "Watering the Plants", "Find out why one tree on Route 36 is not a tree.", 5, "leaf:orange", { flag = F(42) })
  story(9, "beasts", "Three in the Cellar", "Wake what was sleeping under the Burned Tower.", 10, "flame:purple", { flag = F(123) })
  story(10, "badge_4", "Sees Dead People", "Win the Fog Badge from Morty in Ecruteak City.", 10, "medal:purple", { badge = "FOGBADGE" })
  story(11, "badge_5", "Waterfall Workout", "Win the Storm Badge from Chuck in Cianwood City.", 10, "medal:blue", { badge = "STORMBADGE" })
  story(12, "amphy", "The Light Comes Back", "Carry medicine across the sea to the sick light of Olivine.", 10, "sun:gold", { flag = F(32) })
  story(13, "badge_6", "Tempered", "Win the Mineral Badge from Jasmine in Olivine City.", 10, "medal:cyan", { badge = "MINERALBADGE" })
  story(14, "hideout", "Bad Reception", "Shut down the signal under Mahogany's souvenir shop.", 10, "secret:red", { flag = F(34) })
  story(15, "badge_7", "Thin Ice", "Win the Glacier Badge from Pryce in Mahogany Town.", 10, "medal:pink", { badge = "GLACIERBADGE" })
  story(16, "radio_tower", "Off the Air", "Take the Radio Tower back from Team Rocket.", 25, "build:red", { flag = F(33) })
  story(17, "badge_8", "Say It Nicely", "Win the Rising Badge that Clair did not want to give.", 25, "medal:red", { badge = "RISINGBADGE" })
  b.win(18, "champion", "Cape and All", "Beat the Elite Four and Lance, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- Kanto, afterwards
  side(19, "ss_ticket", "One Way to Vermilion", "Be given a ticket for the S.S. Aqua.", 5, "anchor:cyan", { flag = F(36) })
  side(20, "machine_part", "Lights On", "Bring the Power Plant's missing part back.", 10, "bolt:gold", { flag = F(201) })
  side(21, "copycat", "Found in Lost Property", "Return a treasured doll to the girl who copies everyone.", 5, "heart:pink", { flag = F(208) })
  side(22, "snorlax", "Turn It Up", "Wake Vermilion's sleeper with the right radio station.", 10, "music:green", { flag = F(1872) })
  side(23, "badges_16", "Two Regions Deep", "Hold all sixteen badges.", 50, "medal:gold", { badges = 16 })
  -- the man on the peak is taken off the map for good once he is beaten; his
  -- flag is on in a new game too, so the road up there has to be open as well
  side(24, "red", "No Words Needed", "Beat the silent trainer at the top of Mt. Silver.", 50, "mountain:red", { all = { { badges = 16 }, { flag = F(1871) }, { flag = F(1890) } } }, { secret = true })

  -- side roads
  side(25, "sprout", "Swaying Pillar", "Earn the elder's respect at the top of Sprout Tower.", 5, "castle:green", { flag = F(20) })
  side(26, "rods", "Hook, Line and Sinker", "Be given the Old, the Good and the Super Rod.", 10, "fish:blue", { flags = FF(23, 24, 25) })
  side(27, "all_hms", "Nowhere You Can't Go", "Collect all seven Hidden Machines.", 10, "compass:green", { flags = FF(16, 17, 18, 19, 20, 21, 1672) })
  side(28, "bicycle", "Rolling Advertisement", "Promise to ride a new Bicycle all over town.", 5, "fast:cyan", { flag = F(91) })
  side(29, "togepi", "Contents May Hatch", "Own a Togepi.", 5, "sparkles:gold", { has = MON(175) })
  side(30, "eevee", "Foster Home", "Take in the Eevee that Bill cannot look after.", 5, "heart:orange", { flag = F(79) })
  side(31, "shuckle", "Hold This for Me", "Look after a worried man's Shuckle.", 5, "shield:orange", { flag = F(69) })
  side(32, "kenya", "Special Delivery", "Hand a letter to a man who would rather be asleep.", 5, "award:orange", { flag = F(81) })
  side(33, "kiyo", "Lost in Mt. Mortar", "Beat the fighter training in the dark of Mt. Mortar.", 10, "swords:orange", { flag = F(1193) })
  side(34, "kurt", "Handmade", "Let Kurt turn an Apricorn into a Ball.", 5, "gift:red", { anyFlag = FF(53, 600, 601, 602, 603, 604, 605, 606) })
  side(35, "ruins", "Four Pictures", "Solve all four stone puzzles in the Ruins of Alph.", 10, "puzzle:purple", { flags = FF(672, 673, 674, 675) })
  side(36, "unown", "Spelling It Out", "Catch every letter of Unown from A to Z.", 25, "book:purple", { value = "unown", at = 26 })
  side(37, "master_ball", "Save It", "Be handed the one Ball that never misses.", 5, "gift:purple", { flag = F(124) })
  side(38, "gyarados", "Seeing Red", "Own a Gyarados.", 10, "flame:red", { has = MON(130) })
  side(39, "coins", "Lucky Streak", "Hold 1,000 Game Corner coins at once.", 10, "coins:gold", { value = "coins", at = 1000 })

  -- legends
  side(40, "beast_caught", "Caught Mid-Stride", "Catch one of the three that never stand still.", 25, "fast:orange", { hasAny = MON(243, 244, 245) })
  side(41, "ho_oh", "Rainbow's End", "Catch Ho-Oh on the roof of the Tin Tower.", 25, "sun:red", { has = MON(250) }, { secret = true })
  side(42, "lugia", "Below the Whirlpools", "Catch Lugia in the depths of the Whirl Islands.", 25, "moon:blue", { has = MON(249) }, { secret = true })

  -- the Pokedex
  side(43, "dex_25", "First Chapter", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(44, "dex_60", "Second Shelf", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(45, "dex_120", "Half the Library", "Register 120 kinds of Pokemon as owned.", 50, "book:gold", { owned = 120 })
  side(46, "dex_250", "Every Last Page", "Register 250 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 250 }, { bonus = true })
  side(47, "seen_150", "Eyes Everywhere", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60, crystal and { clears_3 = true } or nil) -- Crystal has its own four below

  if crystal then
    side(101, "eusine", "Professional Rivalry", "Beat the man in white who follows Suicune.", 5, "sword:purple", { flag = F(819) })
    side(102, "suicune", "It Chose You", "Face Suicune inside the Tin Tower.", 25, "sparkles:cyan", { flag = F(821) })
    side(103, "dragon_test", "The Right Answers", "Pass the elder's quiz in the Dragon Shrine.", 10, "book:red", { flag = F(189) })
    side(104, "odd_egg", "Free to a Good Home", "Take an odd egg from the Day-Care couple.", 5, "gift:gold", { flag = F(830) })
  end
  return b.list(NAMES[game] or game)
end

return build
