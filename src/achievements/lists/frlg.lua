-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: FireRed (ach2). Titles and descriptions are our own. Flags are
-- the port's FLAG_G3_xxxx story flags; none of them is one a new game sets to
-- keep somebody off the map. Ids and keys never change once released.

local Common = require("src.achievements.lists.common")

local function F(n) return ("FLAG_G3_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G3_%04X", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- Kanto
  story(1, "first_partner", "The Start of a Rivalry", "Pick a partner before your rival picks the one that beats it.", 5, "heart:red", { flag = F(0x828) })
  story(2, "pokedex", "Errand Paid For", "Bring the professor his parcel and get a Pokedex for it.", 5, "book:red", { flag = F(0x829) })
  story(3, "badge_1", "Rock Bottom", "Win the Boulder Badge from Brock in Pewter City.", 10, "medal:gray", { flag = F(0x820) })
  story(4, "fossil", "Finders, Sharers", "Leave Mt. Moon with one of its two fossils.", 5, "mountain:purple", { anyFlag = FF(0x272, 0x273) })
  story(5, "badge_2", "Dive Right In", "Win the Cascade Badge from Misty in Cerulean City.", 10, "medal:blue", { flag = F(0x821) })
  story(6, "bill", "Half Human", "Help Bill out of his own machine.", 5, "gift:cyan", { flag = F(0x233) })
  story(7, "captain", "Ship's Doctor", "Rub a seasick captain's back and learn to Cut.", 5, "anchor:blue", { flag = F(0x237) })
  story(8, "badge_3", "Second Switch", "Win the Thunder Badge from Lt. Surge in Vermilion City.", 10, "medal:orange", { flag = F(0x822) })
  story(9, "badge_4", "Nap in the Garden", "Win the Rainbow Badge from Erika in Celadon City.", 10, "medal:green", { flag = F(0x823) })
  story(10, "hideout", "The House Always Hides", "Take the Silph Scope from the boss below the Game Corner.", 10, "secret:red", { item = "SILPH_SCOPE" })
  story(11, "fuji", "Seven Floors of Sorrow", "Free Mr. Fuji from the top of the Pokemon Tower.", 10, "ghost:purple", { flag = F(0x23C) })
  story(12, "silph", "Meeting Adjourned", "Save Silph Co. and accept its president's thanks.", 10, "build:red", { flag = F(0x250) })
  story(13, "badge_5", "Invisible Walls", "Win the Soul Badge from Koga in Fuchsia City.", 10, "medal:pink", { flag = F(0x824) })
  story(14, "badge_6", "Mind Over Matter", "Win the Marsh Badge from Sabrina in Saffron City.", 10, "medal:gold", { flag = F(0x825) })
  story(15, "badge_7", "Hot Seat", "Win the Volcano Badge from Blaine on Cinnabar Island.", 10, "medal:red", { flag = F(0x826) })
  story(16, "badge_8", "The Boss Upstairs", "Win the Earth Badge from Viridian City's leader.", 25, "medal:cyan", { flag = F(0x827) })
  b.win(17, "champion", "One Step Ahead of Him", "Beat the Elite Four and your rival, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 })

  -- the Sevii Islands
  side(18, "lostelle", "Found in the Berries", "Bring a lost little girl home on Three Island.", 10, "leaf:pink", { flag = F(0x2A3) })
  side(19, "ruby", "Red Stone", "Find the Ruby at the foot of Mt. Ember.", 10, "gem:red", { flag = F(0x2DD) })
  side(20, "warehouse", "Closed for Good", "Break up the last of Team Rocket in their island warehouse.", 25, "shield:red", { flag = F(0x2D5) })
  side(21, "network", "Long Distance", "Get the islands' machine talking to a far region.", 25, "together:cyan", { flag = F(0x844) })
  side(22, "tanoby", "Seven Chambers Stir", "Solve the boulder riddle that wakes the Tanoby Ruins.", 10, "puzzle:gold", { flag = F(0x849) })
  side(23, "cape_brink", "Old Master's Secret", "Learn everything the old lady at Cape Brink can teach.", 10, "bolt:cyan", { flag = F(0x2E1) }, { bonus = true })

  -- side roads
  side(24, "old_amber", "Something in the Stone", "Get the Old Amber from the back of Pewter's museum.", 5, "gem:orange", { flag = F(0x25E) })
  side(25, "fossil_alive", "Not Extinct Any More", "Have a fossil brought back to life on Cinnabar.", 10, "hourglass:orange", { anyFlag = FF(0x2EC, 0x2ED, 0x2EE) })
  side(26, "bicycle", "Voucher Accepted", "Swap a voucher for a very expensive Bicycle.", 5, "fast:cyan", { flag = F(0x271) })
  side(27, "snorlax", "Roadblock Removed", "Play a tune for the sleeper on Route 12.", 5, "music:green", { flag = F(0x253) })
  side(28, "dojo", "Pick Your Fighter", "Win one of the two prizes of Saffron's Fighting Dojo.", 10, "swords:orange", { flag = F(0x278) })
  side(29, "eevee", "Rooftop Find", "Find the Eevee waiting at the top of the Celadon mansion.", 5, "heart:orange", { flag = F(0x263) })
  side(30, "lapras", "Office Pet", "Take in the Lapras hidden away in Silph Co.", 5, "heart:cyan", { flag = F(0x246) })
  side(31, "teeth", "Now He Can Say It", "Give the warden his teeth back.", 10, "award:gold", { flag = F(0x23A) })
  side(32, "all_hms", "No Dead Ends", "Collect the first six Hidden Machines.", 10, "compass:green", { flags = FF(0x237, 0x238, 0x239, 0x23A, 0x23B, 0x2EF) })
  side(33, "rods", "Patience, Patience, Patience", "Be given the Old, the Good and the Super Rod.", 10, "fish:blue", { flags = FF(0x240, 0x244, 0x255) })
  side(34, "salesman", "Sounded Like a Bargain", "Buy a very special fish from the man by Mt. Moon.", 5, "coins:orange", { flag = F(0x249) })
  side(35, "gyarados", "Money Well Spent", "Own a Gyarados.", 10, "flame:blue", { has = { "GYARADOS" } })
  side(36, "npc_trade", "Mine for Yours", "Swap Pokemon with someone who lives in Kanto.", 5, "together:green", { anyFlag = FF(0x248, 0x24A, 0x24B, 0x24D, 0x251, 0x257, 0x274, 0x275, 0x276) })
  side(37, "togepi", "It Sings to It", "Be trusted with an egg from Water Labyrinth.", 5, "gift:pink", { flag = F(0x2DA) })
  side(38, "coins", "Beating the House", "Hold 1,000 Game Corner coins at once.", 10, "coins:gold", { value = "coins", at = 1000 })

  -- legends
  side(39, "articuno", "Frozen Between Two Islands", "Catch Articuno.", 10, "sparkles:cyan", { has = { "ARTICUNO" } })
  side(40, "zapdos", "High Voltage", "Catch Zapdos.", 10, "bolt:gold", { has = { "ZAPDOS" } })
  side(41, "moltres", "On Top of the Ember", "Catch Moltres.", 10, "flame:orange", { has = { "MOLTRES" } })
  side(42, "mewtwo", "The Last Room of the Cave", "Catch what sleeps at the end of Cerulean Cave.", 25, "magic:purple", { has = { "MEWTWO" } }, { secret = true })
  side(43, "beast", "Loose in Kanto", "Catch the beast that roams Kanto after the League.", 25, "fast:orange", { hasAny = { "RAIKOU", "ENTEI", "SUICUNE" } }, { secret = true })

  -- the Pokedex
  side(44, "dex_25", "Good Start", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(45, "dex_60", "Ticket to the Islands", "Register 60 kinds of Pokemon as owned.", 25, "book:blue", { owned = 60 })
  side(46, "dex_110", "Kanto by Heart", "Register 110 kinds of Pokemon as owned.", 50, "book:gold", { owned = 110 })
  side(47, "dex_200", "Wider Than Kanto", "Register 200 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 200 }, { bonus = true })
  side(48, "seen_120", "Sharp Eyes", "See 120 kinds of Pokemon.", 10, "target:cyan", { seen = 120 })

  b.raising(60)
  return b.list("Pokemon FireRed")
end

return build
