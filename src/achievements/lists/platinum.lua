-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Platinum (ach2). Titles and descriptions are our own. Flags
-- are the port's FLAG_G4_xxxx story flags; species are dex numbers. Ids and
-- keys never change once released.

local Common = require("src.achievements.lists.common")

local function F(n) return ("FLAG_G4_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G4_%04X", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Sinnoh
  story(1, "first_partner", "Not Your Briefcase", "Borrow a partner when wild Pokemon attack.", 5, "heart:green", { party = 1 })
  story(2, "pokedex", "Rowan's Homework", "Accept a Pokedex in Sandgem Town.", 5, "book:red", { flag = F(0x90) })
  story(3, "badge_1", "Hard Hat Area", "Win the Coal Badge from Roark in Oreburgh City.", 10, "medal:gray", { badge = "BADGE_COAL" })
  story(4, "windworks", "Key to the Windmills", "Unlock the Valley Windworks.", 5, "key:gold", { flag = F(0x10F) })
  story(5, "badge_2", "Tangled Up", "Win the Forest Badge from Gardenia in Eterna City.", 10, "medal:green", { badge = "BADGE_FOREST" })
  story(6, "eterna_building", "Matching Haircuts", "Drive Team Galactic out of their Eterna building.", 10, "build:cyan", { flag = F(0x81) })
  story(7, "badge_3", "The Show Must Go On", "Win the Relic Badge from Fantina in Hearthome City.", 10, "medal:purple", { badge = "BADGE_RELIC" })
  story(8, "badge_4", "Barefoot Boxing", "Win the Cobble Badge from Maylene in Veilstone City.", 10, "medal:orange", { badge = "BADGE_COBBLE" })
  story(9, "badge_5", "Masked and Soaked", "Win the Fen Badge from Crasher Wake in Pastoria City.", 10, "medal:blue", { badge = "BADGE_FEN" })
  story(10, "psyduck", "A Cure for Headaches", "Clear the Psyduck off the road to Celestic Town.", 5, "gift:orange", { flag = F(0x107) })
  story(11, "old_charm", "Return to Sender", "Take an old charm home to Celestic Town.", 5, "award:purple", { flag = F(0xA6) })
  story(12, "badge_6", "Like Father, Like Drill", "Win the Mine Badge from Byron in Canalave City.", 10, "medal:red", { badge = "BADGE_MINE" })
  story(13, "valor", "Lake Without Water", "Fight your way through the cavern under Lake Valor.", 10, "bomb:red", { flag = F(0x13E) })
  story(14, "verity", "Where It All Began", "Chase Team Galactic away from Lake Verity.", 10, "shield:cyan", { flag = F(0xBA) })
  story(15, "badge_7", "Snow Day", "Win the Icicle Badge from Candice in Snowpoint City.", 10, "medal:cyan", { badge = "BADGE_ICICLE" })
  story(16, "galactic_hq", "Locked Up in the Lab", "Reach the control room deep in Galactic Headquarters.", 25, "unlock:red", { flag = F(0xAD) })
  story(17, "badge_8", "Blackout", "Win the Beacon Badge from Volkner in Sunyshore City.", 25, "medal:gold", { badge = "BADGE_BEACON" })
  b.win(18, "champion", "Curtain Call", "Beat the Elite Four and Cynthia, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- side roads
  side(19, "poketch", "Three Clowns, One Watch", "Track down every clown in Jubilife and get a Poketch.", 5, "timer:blue", { flag = F(0xF3) })
  side(20, "cheryl", "Safe Through the Woods", "Walk Cheryl through Eterna Forest.", 5, "leaf:green", { flag = F(0xE3) })
  side(21, "explorer_kit", "Sixty Feet Under", "Get an Explorer Kit from the man who digs.", 5, "mountain:orange", { flag = F(0x79) })
  side(22, "bicycle", "Slippery Slopes", "Get a Bicycle in Eterna City.", 5, "fast:cyan", { flag = F(0x82) })
  side(23, "rods", "Bigger Hooks", "Be given the Old, the Good and the Super Rod.", 10, "fish:blue", { flags = FF(0x84, 0xA2, 0x6B) })
  side(24, "eevee", "Bebe's Spare", "Take in the Eevee that Bebe cannot keep.", 5, "heart:orange", { flag = F(0x131) })
  side(25, "porygon", "Boxed Pet", "Be given a Porygon in Veilstone City.", 5, "puzzle:pink", { flag = F(0x97) })
  side(26, "riley", "Island Training", "Be trusted with Riley's egg on Iron Island.", 10, "gift:blue", { flag = F(0xE5) })
  side(27, "rotom", "Something on Television", "Catch what haunts the TV in the Old Chateau.", 10, "ghost:orange", { flag = F(0x149) })
  side(28, "gyarados", "Never Laugh at a Magikarp", "Own a Gyarados.", 10, "flame:blue", { has = { 130 } })
  side(29, "milotic", "Four Lucky Tiles", "Own a Milotic.", 25, "sparkles:pink", { has = { 350 } })
  side(30, "gold_prints", "Hall of Mirrors", "Earn the gold print of every Battle Frontier facility.", 50, "castle:gold", { flag = F(0x89) }, { bonus = true })

  -- legends
  side(31, "giratina", "The World Upside Down", "Catch Giratina.", 25, "moon:purple", { has = { 487 } }, { secret = true })
  side(32, "lake_trio", "Will, Emotion, Knowledge", "Catch Uxie, Mesprit and Azelf.", 25, "gem:pink", { has = { 480, 481, 482 } })
  side(33, "time_space", "Then and There", "Catch both Dialga and Palkia.", 50, "hourglass:cyan", { has = { 483, 484 } }, { secret = true })
  side(34, "heatran", "Boiling Point", "Catch Heatran.", 25, "flame:red", { has = { 485 } }, { secret = true })
  side(35, "cresselia", "Moonlight Chase", "Catch Cresselia.", 25, "moon:gold", { has = { 488 } }, { secret = true })
  side(36, "birds", "Birds of Three Feathers", "Catch Articuno, Zapdos and Moltres on the run.", 25, "sun:orange", { has = { 144, 145, 146 } })

  -- the Pokedex
  side(37, "dex_25", "Warming Up", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(38, "dex_60", "Lab Regular", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(39, "dex_130", "Sinnoh Scholar", "Register 130 kinds of Pokemon as owned.", 50, "book:gold", { owned = 130 })
  side(40, "dex_300", "Every Corner of the World", "Register 300 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 300 }, { bonus = true })
  side(41, "seen_150", "People Watching", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60)
  return b.list("Pokemon Platinum")
end

return build
