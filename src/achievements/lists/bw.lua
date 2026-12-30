-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Black / White (ach2b). Titles and descriptions are our own.
-- Flags are the port's FLAG_G4_xxxx story flags; species and items are the
-- game's own numbers. Ids and keys never change once released.
--
-- The endings are not flags: Gen4Commands.g4_bw_game_clear marks the save
-- (gen5GameClear after N's Castle, gen5ChampionClear after the Champion);
-- Gen15.VALUES reads them, and the Subway's, the Musical's and Cynthia's.

local Common = require("src.achievements.lists.common")

local function F(n) return ("FLAG_G4_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G4_%04X", ...) end

local function build(game)
  local b = Common.new()
  local story, side = b.story, b.side
  local black = game == "black"

  -- Unova
  story(1, "first_partner", "Unwrap the Box", "Pick a partner from the present in your bedroom.", 5, "gift:green", { party = 1 })
  story(2, "pokedex", "Bedroom Demolition", "Tidy up after your first battles and get a Pokedex.", 5, "book:red", { flag = F(0x962) })
  story(3, "badge_1", "Table for Three", "Win the Trio Badge at the Striaton City restaurant.", 10, "medal:green", { badge = "BADGE_TRIO" })
  story(4, "cgear", "Sweet Dreams, Sweet Gadget", "Help Fennel's dream research and get a C-Gear.", 5, "controller:pink", { flag = F(0x96D) })
  story(5, "wellspring", "Give It Back", "Return a stolen Pokemon from Wellspring Cave.", 5, "heart:blue", { flag = F(0x23E) })
  story(6, "badge_2", "Overdue Books", "Win the Basic Badge from Lenora in Nacrene City.", 10, "medal:gray", { badge = "BADGE_BASIC" })
  story(7, "dragon_skull", "Bone to Pick", "Bring the museum its stolen skull back from Pinwheel Forest.", 10, "skull:gray", { flag = F(0x225) })
  story(8, "badge_3", "Walls of Honey", "Win the Insect Badge from Burgh in Castelia City.", 10, "medal:orange", { badge = "BADGE_INSECT" })
  story(9, "ferris_wheel", "View from the Top", "Ride the Ferris wheel with N and hear who he is.", 10, "sun:green", { flag = F(0x229) })
  story(10, "badge_4", "Catwalk Current", "Win the Bolt Badge from Elesa in Nimbasa City.", 10, "medal:gold", { badge = "BADGE_BOLT" })
  story(11, "cold_storage", "Defrosted", "Find Team Plasma's hiding place in the Cold Storage.", 10, "crosshair:cyan", { flag = F(0x272) })
  story(12, "badge_5", "Mind the Lift", "Win the Quake Badge from Clay in Driftveil City.", 10, "medal:red", { badge = "BADGE_QUAKE" })
  story(13, "chargestone", "Floating Stones", "Get past Team Plasma and N in Chargestone Cave.", 10, "bolt:blue", { flag = F(0x249) })
  story(14, "bell", "A Clear Note", "Ring the bell at the top of Celestial Tower.", 5, "music:purple", { flag = F(0x2AE) })
  story(15, "badge_6", "Fired from a Cannon", "Win the Jet Badge from Skyla in Mistralton City.", 10, "medal:cyan", { badge = "BADGE_JET" })
  story(16, "badge_7", "Thin Ice", "Win the Freeze Badge from Brycen in Icirrus City.", 10, "medal:blue", { badge = "BADGE_FREEZE" })
  story(17, "dragonspiral", "Too Late at the Top", "Climb Dragonspiral Tower and see what N has woken.", 25, "castle:red", { flag = F(0x264) })
  story(18, "relic_castle", "Buried Answers", "Follow Team Plasma down into the Relic Castle.", 10, "hourglass:orange", { flag = F(0x24E) })
  story(19, "badge_8", "Old Town, New Town", "Win the Legend Badge in Opelucid City.", 25, "medal:purple", { badge = "BADGE_LEGEND" })
  story(20, "elite_four", "Four Rooms, Any Order", "Beat the Elite Four and climb to the Champion's room.", 25, "steps:purple", { flag = F(0x253) })
  story(21, "hero", "The Other Hero", "Have the stone you carry wake up, and catch the dragon in it.", 25, black and "flame:red" or "bolt:purple",
    { any = { { hasAny = { 643, 644 } }, { value = "unovaEnding", at = 1 } } })
  b.win(22, "ending", "Truth and Ideals", "Beat N and Ghetsis in the castle and see the story's end.", 50, "crown:gold", { value = "unovaEnding", at = 1 })

  -- after the credits
  side(23, "champion", "Unfinished Business", "Go back to the Pokemon League and beat Alder.", 50, "trophy:gold", { value = "unovaLeague", at = 1 })
  side(24, "cynthia", "Summer Guest", "Beat Cynthia at the villa in Undella Town.", 25, "star:cyan", { value = "unovaCynthia", at = 1 })
  side(25, "super_rod", "Looker's Thanks", "Get the Super Rod.", 5, "fish:blue", { item = 447 })

  -- side roads
  side(26, "monkey", "The Missing Third", "Own a Pansage, a Pansear or a Panpour.", 5, "leaf:green", { hasAny = { 511, 513, 515 } })
  side(27, "bicycle", "Test Rider", "Get a Bicycle.", 5, "fast:red", { item = 450 })
  side(28, "fossil", "Back from the Stone", "Own a Tirtouga or an Archen.", 10, "hourglass:blue", { hasAny = { 564, 566 } })
  side(29, "lucky_egg", "Professor's Favourite", "Be given a Lucky Egg by Professor Juniper.", 5, "gift:gold", { flag = F(0xA9) })
  side(30, "statues", "Anger Management", "Wake all five sleeping statues in the Desert Resort.", 25, "flame:orange", { flags = FF(0x297, 0x298, 0x299, 0x29A, 0x29B) })
  side(31, "treasure_egg", "Sun in a Shell", "Look after the egg a trainer on Route 18 gives away.", 5, "sun:red", { flag = F(0x13B) })
  side(32, "wingull", "Air Mail", "Find every lost letter for the Wingull on Route 13.", 10, "flag:blue", { flag = F(0x2FA) })
  side(33, "musical", "Break a Leg", "Dress up a Pokemon and finish a Musical show.", 5, "music:pink", { value = "unovaMusicals", at = 1 })
  side(34, "musical_10", "Matinee Idol", "Finish ten Musical shows.", 10, "star:pink", { value = "unovaMusicals", at = 10 })
  side(35, "subway_7", "Mind the Doors", "Win seven battles in a row on the Battle Subway.", 10, "build:blue", { value = "unovaSubway", at = 7 })
  side(36, "subway_21", "Boss of the Line", "Win 21 battles in a row on the Battle Subway.", 25, "build:gold", { value = "unovaSubway", at = 21 })

  -- legends and rarities
  side(37, "swords", "Three Swords", "Catch Cobalion, Terrakion and Virizion.", 25, "sword:green", { has = { 638, 639, 640 } })
  side(38, "storm", "Chasing Weather", black and "Catch Tornadus on the run." or "Catch Thundurus on the run.", 25, "bolt:gold",
    { has = { black and 641 or 642 } })
  side(39, "kyurem", "What Fell from the Sky", "Catch Kyurem in the Giant Chasm.", 25, "gem:cyan", { has = { 646 } }, { secret = true })
  side(40, "volcarona", "Embers under the Sand", "Catch the Volcarona at the bottom of the Relic Castle.", 25, "sun:orange", { has = { 637 } }, { secret = true })
  side(41, "landorus", "Lord of the Field", "Catch Landorus. Needs a trade with the other version.", 25, "mountain:orange", { has = { 645 } }, { bonus = true, secret = true })
  side(42, "hydreigon", "Late Bloomer", "Own a Hydreigon.", 25, "flame:purple", { has = { 635 } })

  -- the Pokedex
  side(43, "dex_25", "New Faces", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(44, "dex_60", "Field Assistant", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(45, "dex_120", "Unova by Heart", "Register 120 kinds of Pokemon as owned.", 50, "book:gold", { owned = 120 })
  side(46, "dex_300", "World Collection", "Register 300 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 300 }, { bonus = true })
  side(47, "seen_120", "Tall Grass Tourist", "See 120 kinds of Pokemon.", 10, "target:cyan", { seen = 120 })

  b.raising(60, { clears_3 = true })
  return b.list(black and "Pokemon Black" or "Pokemon White")
end

return build
