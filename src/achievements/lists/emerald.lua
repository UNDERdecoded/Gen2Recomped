-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Emerald (ach2). Titles and descriptions are our own. Flags are
-- the port's FLAG_G3_xxxx story flags; none of them is one a new game sets to
-- keep somebody off the map. Ids and keys never change once released.

local Common = require("src.achievements.lists.common")

local function F(n) return ("FLAG_G3_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G3_%04X", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Hoenn
  story(1, "first_partner", "Someone Else's Bag", "Save a professor with a Pokemon out of his own bag.", 5, "heart:green", { flag = F(0x860) })
  story(2, "pokedex", "Family Friend", "Be given a Pokedex in Littleroot Town.", 5, "book:red", { flag = F(0x861) })
  story(3, "devon", "Goods Returned", "Get the stolen Devon Goods back from a tunnel thief.", 5, "gift:gray", { flag = F(0x8F) })
  story(4, "badge_1", "Top of the Class", "Win the Stone Badge from Roxanne in Rustboro City.", 10, "medal:gray", { flag = F(0x867) })
  story(5, "badge_2", "Fighting in the Dark", "Win the Knuckle Badge from Brawly in Dewford Town.", 10, "medal:orange", { flag = F(0x868) })
  story(6, "steven", "Letter for a Collector", "Deliver a letter to the back of Granite Cave.", 5, "gem:blue", { flag = F(0xBD) })
  story(7, "badge_3", "Trick Circuit", "Win the Dynamo Badge from Wattson in Mauville City.", 10, "medal:gold", { flag = F(0x869) })
  story(8, "chimney", "Cool It", "Stop Team Magma at the crater of Mt. Chimney.", 10, "mountain:red", { flag = F(0x8B) })
  story(9, "badge_4", "Hot Spring Heat", "Win the Heat Badge from Flannery in Lavaridge Town.", 10, "medal:red", { flag = F(0x86A) })
  story(10, "badge_5", "Dad's Day Job", "Win the Balance Badge from your own father.", 25, "medal:purple", { flag = F(0x86B) })
  story(11, "weather", "Chance of Aqua", "Clear Team Aqua out of the Weather Institute.", 10, "shield:blue", { flag = F(0x97) })
  story(12, "badge_6", "Head for Heights", "Win the Feather Badge from Winona in Fortree City.", 10, "medal:cyan", { flag = F(0x86C) })
  story(13, "magma", "It Woke Up Anyway", "Reach the heart of Team Magma's hideout.", 10, "flame:red", { flag = F(0x6F) })
  story(14, "submarine", "Missed the Boat", "Chase Team Aqua through their hideout to the dock.", 10, "anchor:blue", { flag = F(0x70) })
  story(15, "badge_7", "Two Minds, One Badge", "Win the Mind Badge from Tate and Liza in Mossdeep City.", 10, "medal:pink", { flag = F(0x86D) })
  story(16, "dive", "Launch Protected", "Defend the Space Center and learn how to Dive.", 10, "rocket:orange", { flag = F(0x7B) })
  story(17, "cavern", "Deep Trouble", "Catch up with Archie at the bottom of the sea.", 10, "fish:blue", { flag = F(0x81) })
  story(18, "sky", "Break It Up", "Bring the sky down on two giants fighting in Sootopolis.", 25, "sparkles:green", { flag = F(0x9E) })
  story(19, "badge_8", "Walking on Thin Water", "Win the Rain Badge from Juan in Sootopolis City.", 25, "medal:blue", { flag = F(0x86E) })
  story(20, "wally", "Look How He's Grown", "Meet Wally one more time at the end of Victory Road.", 10, "swords:green", { flag = F(0x7E) })
  b.win(21, "champion", "Ever Grande Finale", "Beat the Elite Four and Wallace, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- side roads
  side(22, "bicycle", "Mach or Acro", "Pick a free bike from Rydel in Mauville.", 5, "fast:cyan", { flag = F(0x5A) })
  side(23, "wally_1", "First Real Battle", "Take on Wally outside Mauville's Gym.", 5, "sword:green", { flag = F(0xBE) })
  side(24, "seashore", "Beach Cleanup", "Win every battle in the seashore house on Route 109.", 5, "sun:orange", { flag = F(0x8D) })
  side(25, "winstrate", "Meet the Family", "Beat four Winstrates in a row.", 10, "together:orange", { flag = F(0x8A3) })
  side(26, "fossil", "Before the Tower Falls", "Take a fossil from the tower in the desert.", 5, "hourglass:orange", { anyFlag = FF(0x14F, 0x150) })
  side(27, "fossil_alive", "Out of the Sand", "Have your fossil brought back to life in Rustboro.", 10, "leaf:pink", { flag = F(0x10B) })
  side(28, "lavaridge_egg", "Hot Spring Souvenir", "Accept an egg from the old lady at the hot springs.", 5, "gift:pink", { flag = F(0x10A) })
  side(29, "castform", "Under the Weather", "Own a Castform.", 5, "sun:cyan", { has = { "CASTFORM" } })
  side(30, "all_hms", "Every Path Open", "Collect all eight Hidden Machines.", 10, "compass:green", { flags = FF(0x89, 0x6D, 0x6B, 0x6A, 0x7A, 0x6E, 0x7B, 0x138) })
  side(31, "rods", "Good, Better, Best", "Be given the Old, the Good and the Super Rod.", 10, "fish:cyan", { flags = FF(0x101, 0xE3, 0x98) })
  side(32, "painting", "Hung in Lilycove", "Have a contest winner's portrait hung in the museum.", 25, "award:pink", { anyFlag = FF(0xA0, 0xA1, 0xA2, 0xA3, 0xA4) })
  side(33, "gyarados", "Splash Was a Warm-Up", "Own a Gyarados.", 10, "flame:blue", { has = { "GYARADOS" } })
  side(34, "milotic", "Hidden Beauty", "Own a Milotic.", 25, "sparkles:pink", { has = { "MILOTIC" } })
  side(35, "coins", "Jackpot Fever", "Hold 1,000 Game Corner coins at once.", 10, "coins:gold", { value = "coins", at = 1000 })
  side(36, "beldum", "What the Champion Left", "Collect the present waiting in Steven's empty house.", 10, "gift:blue", { flag = F(0x12A) })
  side(37, "first_symbol", "Frontier Material", "Earn a silver symbol at the Battle Frontier.", 25, "star:gray", { anyFlag = FF(0x8C4, 0x8C6, 0x8C8, 0x8CA, 0x8CC, 0x8CE, 0x8D0) })
  side(38, "silver_symbols", "Full Set of Silver", "Earn the silver symbol of all seven Frontier facilities.", 50, "castle:gray", { flags = FF(0x8C4, 0x8C6, 0x8C8, 0x8CA, 0x8CC, 0x8CE, 0x8D0) }, { bonus = true })

  -- legends
  side(39, "regis", "Three Sealed Doors", "Catch Regirock, Regice and Registeel.", 25, "puzzle:orange", { has = { "REGIROCK", "REGICE", "REGISTEEL" } })
  side(40, "rayquaza", "Ozone Neighbour", "Catch Rayquaza at the top of the Sky Pillar.", 25, "moon:green", { has = { "RAYQUAZA" } }, { secret = true })
  side(41, "weather_duo", "Sea and Land", "Catch both Kyogre and Groudon.", 25, "gem:purple", { has = { "KYOGRE", "GROUDON" } }, { secret = true })
  side(42, "lati", "Blink and You Miss It", "Catch the dragon that roams Hoenn after the League.", 25, "fast:red", { hasAny = { "LATIAS", "LATIOS" } }, { secret = true })

  -- the Pokedex
  side(43, "dex_25", "Local Wildlife", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(44, "dex_60", "Field Notes", "Register 60 kinds of Pokemon as owned.", 10, "book:blue", { owned = 60 })
  side(45, "dex_120", "Hoenn Expert", "Register 120 kinds of Pokemon as owned.", 50, "book:gold", { owned = 120 })
  side(46, "dex_200", "Beyond Hoenn", "Register 200 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 200 }, { bonus = true })
  side(47, "seen_150", "Nothing Gets Past You", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60)
  local list = b.list("Pokemon Emerald")
  list.engineFlags = {} -- set by Gen3BattleFrontier.lua (F.FLAG_TOWER_SILVER + facility * 2), not by a script
  for n = 0x8C4, 0x8D0, 2 do list.engineFlags[F(n)] = true end
  return list
end

return build
