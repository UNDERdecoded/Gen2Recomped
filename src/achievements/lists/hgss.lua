-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: HeartGold and SoulSilver (ach2). Titles and descriptions are
-- our own. Flags are the port's FLAG_G4_xxxx story flags; species are dex
-- numbers. Ids and keys never change once released.

local Common = require("src.achievements.lists.common")

local NAMES = { heartgold = "Pokemon HeartGold", soulsilver = "Pokemon SoulSilver" }

local function F(n) return ("FLAG_G4_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G4_%04X", ...) end

local function build(game)
  local b = Common.new()
  local story, side = b.story, b.side

  -- Johto
  story(1, "first_partner", "It Follows You Home", "Choose a partner in Elm's lab and take it for a walk.", 5, "heart:green", { flag = F(0x6A) })
  story(2, "pokedex", "A Professor's Trust", "Be handed a Pokedex on your very first errand.", 5, "book:red", { flag = F(0x6B) })
  story(3, "badge_1", "Grounded Flyer", "Win the Zephyr Badge from Falkner in Violet City.", 10, "medal:gray", { badge = "BADGE_ZEPHYR" })
  story(4, "slowpoke_well", "Leave Their Tails Alone", "Clear Team Rocket out of the Slowpoke Well.", 10, "fish:pink", { flag = F(0x7B) })
  story(5, "badge_2", "Net Result", "Win the Hive Badge from Bugsy in Azalea Town.", 10, "medal:green", { badge = "BADGE_HIVE" })
  story(6, "farfetchd", "Two Birds in the Woods", "Round up the charcoal maker's Farfetch'd and learn to Cut.", 5, "leaf:green", { flag = F(0x80) })
  story(7, "badge_3", "Rolled Over", "Win the Plain Badge from Whitney in Goldenrod City.", 10, "medal:orange", { badge = "BADGE_PLAIN" })
  story(8, "surf", "Dance Lesson", "Stand up for a dancer in Ecruteak and learn to Surf.", 5, "music:pink", { flag = F(0xA2) })
  story(9, "badge_4", "Shadow Boxing", "Win the Fog Badge from Morty in Ecruteak City.", 10, "medal:purple", { badge = "BADGE_FOG" })
  story(10, "badge_5", "Under the Falls", "Win the Storm Badge from Chuck in Cianwood City.", 10, "medal:blue", { badge = "BADGE_STORM" })
  story(11, "secretpotion", "Doctor's Orders", "Collect medicine in Cianwood for a sick Ampharos.", 5, "gift:cyan", { flag = F(0xB9) })
  story(12, "badge_6", "Iron Nerves", "Win the Mineral Badge from Jasmine in Olivine City.", 10, "medal:cyan", { badge = "BADGE_MINERAL" })
  story(13, "red_scale", "Wrong Colour", "Settle the raging Gyarados at the Lake of Rage.", 10, "gem:red", { flag = F(0xC9) })
  story(14, "hideout", "Ninja Shop Basement", "Clear out the hideout under Mahogany Town.", 10, "secret:red", { flag = F(0xCA) })
  story(15, "badge_7", "Winter Swimmer", "Win the Glacier Badge from Pryce in Mahogany Town.", 10, "medal:pink", { badge = "BADGE_GLACIER" })
  story(16, "radio_tower", "We Interrupt This Broadcast", "Take the Radio Tower back from Team Rocket.", 25, "build:red", { flag = F(0xC6) })
  story(17, "badge_8", "Dragon's Blessing", "Win the Rising Badge from Clair in Blackthorn City.", 25, "medal:red", { badge = "BADGE_RISING" })
  b.win(18, "champion", "Dragons All the Way Up", "Beat the Elite Four and Lance, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- Kanto, afterwards
  side(19, "ss_ticket", "Bound for Kanto", "Be given a ticket for the S.S. Aqua.", 5, "anchor:cyan", { flag = F(0xF2) })
  side(20, "power", "Back on the Grid", "Restore the power that Kanto was missing.", 10, "bolt:gold", { flag = F(0x118) })
  side(21, "kanto_half", "Old Friends, New Gyms", "Hold twelve badges.", 25, "medal:gold", { badges = 12 })
  side(22, "badges_16", "Both Sides of the Mountain", "Hold all sixteen badges.", 50, "star:gold", { badges = 16 })
  side(23, "steven", "Visitor from Hoenn", "Get a partner from a stone collector in Saffron City.", 25, "gem:blue", { flag = F(0x177) })

  -- side roads
  side(24, "togepi", "Early Hatcher", "Own a Togepi.", 5, "sparkles:gold", { has = { 175 } })
  side(25, "rods", "Two on the Line", "Be given the Old and the Good Rod.", 5, "fish:blue", { flags = FF(0x75, 0xBD) })
  side(26, "apricorns", "Seven Colours", "Get a box to carry Apricorns in.", 5, "leaf:orange", { flag = F(0x6D) })
  side(27, "dowsing", "Something Down There", "Get a Dowsing Machine.", 5, "compass:orange", { flag = F(0xA3) })
  side(28, "eevee", "One Too Many for Bill", "Take in the Eevee that Bill cannot look after.", 5, "heart:orange", { flag = F(0x95) })
  side(29, "shuckle", "Temporary Guardian", "Look after a worried man's Shuckle.", 5, "shield:orange", { flag = F(0xBF) })
  side(30, "karate_king", "Alone in the Dark", "Beat the Karate King deep inside Mt. Mortar.", 10, "swords:orange", { flag = F(0x10D) })
  side(31, "dratini", "Worthy in the Elder's Eyes", "Be given a Dratini in the Dragon's Den.", 10, "book:purple", { anyFlag = FF(0xDC, 0xDD) })
  side(32, "gyarados", "Scales Up", "Own a Gyarados.", 10, "flame:red", { has = { 130 } })
  side(33, "frontier", "Four Prints Framed", "Bring home the full set of four Battle Frontier prints.", 50, "castle:gold", { flag = F(0xFD) }, { bonus = true })

  -- legends
  side(34, "beast", "Quicker Than Lightning", "Catch Raikou or Entei on the run.", 25, "fast:orange", { hasAny = { 243, 244 } })
  side(35, "suicune", "North Wind", "Catch Suicune.", 25, "sparkles:cyan", { has = { 245 } }, { secret = true })
  side(36, "ho_oh", "Bells and Feathers", "Catch Ho-Oh.", 25, "sun:red", { has = { 250 } }, { secret = true })
  side(37, "lugia", "Song of the Sea", "Catch Lugia.", 25, "moon:blue", { has = { 249 } }, { secret = true })
  side(38, "birds", "Kanto's Cold, Heat and Thunder", "Catch Articuno, Zapdos and Moltres.", 25, "sun:orange", { has = { 144, 145, 146 } })
  side(39, "mewtwo", "Still Down There", "Catch Mewtwo.", 25, "magic:purple", { has = { 150 } }, { secret = true })

  -- the Pokedex
  side(40, "dex_25", "Pocket Notes", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(41, "dex_60", "Well Travelled", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(42, "dex_130", "Johto Authority", "Register 130 kinds of Pokemon as owned.", 50, "book:gold", { owned = 130 })
  side(43, "dex_300", "Two Regions Are Not Enough", "Register 300 kinds of Pokemon as owned. Needs trades.", 50, "star:orange", { owned = 300 }, { bonus = true })
  side(44, "seen_150", "Familiar Faces", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60)
  return b.list(NAMES[game] or game)
end

return build
