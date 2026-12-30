-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Prism (ach2b). Titles and descriptions are our own. Flags are
-- the EVENT_G2_nnnn its own scripts set; species numbers are the hack's own
-- (243 is Groudon here). The end is Lance's room, whose script goes to the
-- Hall of Fame (Gen2HackField RunHallOfFameFromScript).
-- Ids and keys never change once released.

local Common = require("src.achievements.lists.common")

local function F(n) return ("EVENT_G2_%04d"):format(n) end
local function FF(...) return Common.names("EVENT_G2_%04d", ...) end
local function MON(...) return Common.names("SPECIES_%03d", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Naljo
  story(1, "first_partner", "Cave-in Company", "Team up with the lonely Larvitar in the caves.", 5, "heart:green", { party = 1 })
  story(2, "prof_ilk", "Belated Introductions", "Meet Professor Ilk in his lab.", 5, "book:red", { flag = F(47) })
  story(3, "badge_1", "First Spark", "Win the Pyre Badge in Oxalis City.", 10, "medal:red", { badge = "PYREBADGE" })
  story(4, "badge_2", "Deep Roots", "Win the Nature Badge from Rinji in Heath Village.", 10, "medal:green", { badge = "NATUREBADGE" })
  story(5, "badge_3", "Knock First", "Win the Charm Badge from Brooklyn in Laurel City.", 10, "medal:pink", { badge = "CHARMBADGE" })
  story(6, "badge_4", "Lights Out at Noon", "Win the Midnight Badge from Edison in Torenia City.", 10, "medal:purple", { badge = "MIDNIGHTBADGE" })
  story(7, "badge_5", "Unplugged", "Win the Muscle Badge from Andre in Phacelia City.", 10, "medal:orange", { badge = "MUSCLEBADGE" })
  story(8, "badge_6", "Clear the Air", "Win the Haze Badge from Ayaka in Acania.", 10, "medal:gray", { badge = "HAZEBADGE" })
  story(9, "badge_7", "Encore", "Win the Raucous Badge from Cadence on Saxifrage Island.", 10, "medal:blue", { badge = "RAUCOUSBADGE" })
  story(10, "badge_8", "Hide and Seek Champion", "Win the Naljo Badge from Bruce in Spurge City.", 25, "medal:gold", { badge = "NALJOBADGE" })
  b.win(11, "champion", "Family Reunion", "Win the Rijon League against Lance and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- on the way
  side(12, "mound", "Rush Hour Underground", "Help a stuck traveller out of the mound cave.", 5, "mountain:orange", { flag = F(57) })
  side(13, "cut", "Gate Crasher", "Get the machine that teaches Cut on the way to Heath Village.", 5, "leaf:green", { flag = F(328) })
  side(14, "totodile", "Among Its Own", "Go into Laurel Forest as a Pokemon and bring the lost Totodile home.", 10, "leaf:blue", { flag = F(100) })
  side(15, "totodile_joins", "Homesick for You", "Let that Totodile join your party.", 5, "heart:blue", { flag = F(69) })
  side(16, "surf", "Old Sailor's Lesson", "Listen to the old man in the Acania lighthouse and learn to surf.", 5, "anchor:cyan", { flag = F(9) })
  side(17, "phlox_lab", "Break-in for a Good Cause", "Reach the head scientist on the top floor of the Phlox lab.", 10, "build:red", { flag = F(1225) })
  side(18, "prison", "Time Off", "Find a way out of the Saxifrage prison.", 10, "unlock:orange", { flag = F(831) })
  side(19, "bridge", "Under Construction", "Help the bridge builder of Route 81 finish the job.", 5, "build:orange", { flag = F(124) })
  side(20, "cyndaquil", "House Prize", "Win the Cyndaquil at the Trainer House.", 5, "flame:orange", { flag = F(55) })
  side(21, "rods", "Good, Better", "Get the Good Rod and the Super Rod.", 10, "fish:blue", { flags = FF(141, 26) })
  side(22, "orphanage", "Room for One More", "Be welcomed at the Pokemon orphanage.", 5, "heart:pink", { flag = F(63) })
  side(23, "karate_king", "Dojo Etiquette", "Beat the Karate King in Saffron City.", 10, "swords:orange", { flag = F(295) })
  side(24, "blue", "Between Meetings", "Beat Blue at Silph Co.", 25, "sword:blue", { flag = F(287) })
  side(25, "brown", "Off the Map", "Beat Brown in the Mystery Zone.", 50, "compass:purple", { flag = F(24) }, { secret = true })
  side(26, "prism_jewel", "Every Colour at Once", "Find the Prism Jewel at the top of the ruins.", 25, "gem:pink", { flag = F(889) })

  -- the badges beyond Naljo
  side(27, "badges_12", "Border Crossing", "Hold twelve badges.", 10, "medal:cyan", { badges = 12 })
  side(28, "badges_16", "Two Leagues' Worth", "Hold sixteen badges.", 25, "award:blue", { badges = 16 })
  side(29, "badges_20", "Four Regions, One Case", "Hold all twenty badges.", 50, "award:gold", { badges = 20 })

  -- legends
  side(30, "birds", "Cold, Shock, Heat", "Catch Articuno, Zapdos and Moltres.", 25, "sun:orange", { has = MON(144, 145, 146) })
  side(31, "groudon", "Not a Statue", "Catch Groudon in the Firelight Caverns.", 25, "mountain:red", { has = MON(243) }, { secret = true })
  side(32, "kyogre", "High Water", "Catch Kyogre in Clathrite Tunnel.", 25, "fish:cyan", { has = MON(244) }, { secret = true })
  side(33, "rayquaza", "The Challenge Has Ended", "Catch Rayquaza.", 25, "sparkles:green", { has = MON(245) }, { secret = true })
  side(34, "guardians", "Fire, Tide and Thunder", "Catch Fambaco, Libabeel and Raiwato.", 50, "shield:gold", { has = MON(238, 254, 251) }, { secret = true })
  side(35, "phancero", "Corrupted Data", "Catch Phancero.", 25, "ghost:purple", { has = MON(252) }, { secret = true })
  side(36, "metagross", "Cell Block Heavyweight", "Own a Metagross.", 10, "gem:blue", { has = MON(149) })
  side(37, "tyranitar", "It Was So Small", "Own a Tyranitar.", 25, "steps:green", { has = MON(248) })

  -- the Pokedex
  side(38, "dex_25", "Local Wildlife", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(39, "dex_60", "Ilk's Assistant", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(40, "dex_120", "Naljo Naturalist", "Register 120 kinds of Pokemon as owned.", 50, "book:gold", { owned = 120 })
  side(41, "dex_220", "Refracted", "Register 220 kinds of Pokemon as owned.", 50, "star:gold", { owned = 220 }, { bonus = true })
  side(42, "seen_120", "Far from Home", "See 120 kinds of Pokemon.", 10, "target:cyan", { seen = 120 })

  b.raising(60)
  return b.list("Pokemon Prism")
end

return build
