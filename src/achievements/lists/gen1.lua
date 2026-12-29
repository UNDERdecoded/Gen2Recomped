-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Red, Blue and Yellow (ach1). Titles and descriptions are our
-- own; flags are this port's own event names (src/script/Flags.lua).
-- Ids and keys never change or get reused once released: new ones go on the
-- end (Yellow's own start at 101).

local NAMES = { red = "Pokemon Red", blue = "Pokemon Blue", yellow = "Pokemon Yellow" }

local TRADES = {
  "EVENT_TRADED_ABRA_FOR_MR_MIME", "EVENT_TRADED_NIDORAN_M_FOR_NIDORAN_F",
  "EVENT_TRADED_NIDORINO_FOR_NIDORINA", "EVENT_TRADED_POLIWHIRL_FOR_JYNX",
  "EVENT_TRADED_PONYTA_FOR_SEEL", "EVENT_TRADED_RAICHU_FOR_ELECTRODE",
  "EVENT_TRADED_SLOWBRO_FOR_LICKITUNG", "EVENT_TRADED_SPEAROW_FOR_FARFETCHD",
  "EVENT_TRADED_VENONAT_FOR_TANGELA",
}

local function link(b) return b ~= nil and b.kind == "link" end

-- won with one member standing, on a tenth of its HP or less
local function byAThread(p, save)
  if p.result ~= "win" or p.skipped or link(p.battle) or not save then return false end
  local up
  for _, m in ipairs(save.party or {}) do
    if (m.hp or 0) > 0 then
      if up then return false end
      up = m
    end
  end
  local max = up and up.stats and up.stats.hp or 0
  return max >= 20 and up.hp * 10 <= max
end

-- caught without having taken a scratch
local function untouched(p)
  local m = p.mon
  return m ~= nil and m.stats ~= nil and (m.stats.hp or 0) > 0 and m.hp == m.stats.hp
end

local function build(game)
  local yellow = game == "yellow"
  local out = {}
  local function add(e) out[#out + 1] = e end
  local function story(id, key, title, desc, points, icon, when)
    add({ id = id, key = key, title = title, desc = desc, points = points, icon = icon, when = when, type = "progression" })
  end
  local function side(id, key, title, desc, points, icon, when, more)
    local e = { id = id, key = key, title = title, desc = desc, points = points, icon = icon, when = when }
    for k, v in pairs(more or {}) do e[k] = v end
    add(e)
  end

  -- the road to Indigo
  story(1, "first_partner", "Someone to Walk With", yellow and "Leave the lab with a stubborn Pikachu." or "Choose a partner from the three on the lab table.", 5, yellow and "bolt:gold" or "heart:red", { flag = "EVENT_GOT_STARTER" })
  story(2, "pokedex", "Blank Pages", "Run the errand to Viridian and be trusted with a Pokedex.", 5, "book:red", { flag = "EVENT_GOT_POKEDEX" })
  story(3, "badge_1", "Harder Than Rock", "Win the Boulder Badge from Brock in Pewter City.", 10, "medal:gray", { badge = "BOULDERBADGE" })
  story(4, "fossil", "Sharing Is Caring", "Settle who keeps which fossil deep inside Mt. Moon.", 5, "mountain:purple", { anyFlag = { "EVENT_GOT_DOME_FOSSIL", "EVENT_GOT_HELIX_FOSSIL" } })
  story(5, "badge_2", "Against the Current", "Win the Cascade Badge from Misty in Cerulean City.", 10, "medal:blue", { badge = "CASCADEBADGE" })
  story(6, "bill", "Teleporter Trouble", "Put Bill back together and get the S.S. Ticket for your help.", 5, "gift:cyan", { flag = "EVENT_GOT_SS_TICKET" })
  story(7, "captain", "Seasick Captain", "Settle the S.S. Anne captain's stomach and learn to Cut.", 5, "anchor:blue", { flag = "EVENT_GOT_HM01" })
  story(8, "badge_3", "Grounded", "Win the Thunder Badge from Lt. Surge in Vermilion City.", 10, "medal:orange", { badge = "THUNDERBADGE" })
  story(9, "badge_4", "Pressed Flowers", "Win the Rainbow Badge from Erika in Celadon City.", 10, "medal:green", { badge = "RAINBOWBADGE" })
  story(10, "hideout", "Behind the Poster", "Chase Giovanni out of the hideout under the Game Corner.", 10, "secret:red", { flag = "EVENT_BEAT_ROCKET_HIDEOUT_GIOVANNI" })
  story(11, "marowak", "Rest Now", "Bring peace to the restless ghost of the Pokemon Tower.", 10, "ghost:purple", { flag = "EVENT_BEAT_GHOST_MAROWAK" })
  story(12, "fuji", "A Kind Old Man", "Bring Mr. Fuji home and accept his Poke Flute.", 10, "music:green", { flag = "EVENT_GOT_POKE_FLUTE" })
  story(13, "silph", "Hostile Takeover", "Drive Giovanni out of the Silph Co. boardroom.", 10, "build:red", { flag = "EVENT_BEAT_SILPH_CO_GIOVANNI" })
  story(14, "badge_5", "Antidote", "Win the Soul Badge from Koga in Fuchsia City.", 10, "medal:pink", { badge = "SOULBADGE" })
  story(15, "badge_6", "You Saw This Coming", "Win the Marsh Badge from Sabrina in Saffron City.", 10, "medal:gold", { badge = "MARSHBADGE" })
  story(16, "badge_7", "Quiz Night", "Win the Volcano Badge from Blaine on Cinnabar Island.", 10, "medal:red", { badge = "VOLCANOBADGE" })
  story(17, "badge_8", "The Eighth Door", "Win the Earth Badge from Viridian City's missing leader.", 25, "medal:cyan", { badge = "EARTHBADGE" })
  side(18, "champion", "Top of the League", "Beat the Elite Four and your rival, and enter the Hall of Fame.", 50, "crown:gold", { clears = 1 }, { type = "win" })

  -- side roads
  side(19, "old_amber", "Sealed in Amber", "Get the Old Amber from the back room of Pewter's museum.", 5, "gem:orange", { flag = "EVENT_GOT_OLD_AMBER" })
  side(20, "fossil_alive", "Out of Extinction", "Have an ancient Pokemon brought back to life on Cinnabar.", 10, "hourglass:orange", { hasAny = { "OMANYTE", "KABUTO", "AERODACTYL" } })
  side(21, "bicycle", "A Million Reasons", "Own a Bicycle without paying a million for it.", 5, "fast:cyan", { flag = "EVENT_GOT_BICYCLE" })
  side(22, "snorlax", "Rise and Shine", "Clear both sleeping Snorlax off the road.", 10, "sun:gold", { flags = { "EVENT_BEAT_ROUTE12_SNORLAX", "EVENT_BEAT_ROUTE16_SNORLAX" } })
  side(23, "dojo", "Bare Knuckles", "Beat the master of Saffron's Fighting Dojo.", 10, "shield:orange", { flag = "EVENT_BEAT_KARATE_MASTER" })
  side(24, "eevee", "Back Door in Celadon", "Find the Eevee nobody is watching at the top of the mansion.", 5, "unlock:orange", { flag = "EVENT_GOT_EEVEE" })
  side(25, "lapras", "Rescued at Work", "Take in the Lapras an employee is hiding in Silph Co.", 5, "heart:cyan", { flag = "EVENT_GOT_LAPRAS" })
  side(26, "master_ball", "The Only One", "Get the Master Ball from Silph's grateful president.", 10, "gift:purple", { flag = "EVENT_GOT_MASTER_BALL" })
  side(27, "teeth", "Speak Clearly", "Give the Safari Zone's warden his teeth back.", 10, "award:gold", { flag = "EVENT_GOT_HM04" })
  side(28, "all_hms", "Off the Beaten Path", "Collect all five Hidden Machines.", 10, "compass:green", { items = { "HM_CUT", "HM_FLY", "HM_SURF", "HM_STRENGTH", "HM_FLASH" } })
  side(29, "rods", "Three Rods Deep", "Be given the Old, the Good and the Super Rod.", 10, "fish:blue", { flags = { "EVENT_GOT_OLD_ROD", "EVENT_GOT_GOOD_ROD", "EVENT_GOT_SUPER_ROD" } })
  side(30, "salesman", "No Refunds", "Buy a very special fish from the man by Mt. Moon.", 5, "coins:orange", { flag = "EVENT_BOUGHT_MAGIKARP" })
  side(31, "gyarados", "It Was Worth It", "Own a Gyarados.", 10, "flame:blue", { has = { "GYARADOS" } })
  side(32, "npc_trade", "Fair Deal", "Swap Pokemon with someone who lives in Kanto.", 5, "together:green", { anyFlag = TRADES })
  side(33, "coins", "House Money", "Hold 1,000 Game Corner coins at once.", 10, "coins:gold", { value = "coins", at = 1000 })
  side(34, "rich", "Deep Pockets", "Carry 100,000 in cash.", 10, "gem:green", { money = 100000 })

  -- legends
  side(35, "articuno", "Coldest Room in Kanto", "Catch Articuno.", 10, "sparkles:cyan", { has = { "ARTICUNO" } })
  side(36, "zapdos", "Live Wire", "Catch Zapdos.", 10, "bolt:gold", { has = { "ZAPDOS" } })
  side(37, "moltres", "Firelight", "Catch Moltres.", 10, "flame:orange", { has = { "MOLTRES" } })
  side(38, "mewtwo", "What They Made", "Catch the thing waiting at the bottom of Cerulean Cave.", 25, "magic:purple", { has = { "MEWTWO" } }, { secret = true })

  -- the Pokedex
  side(39, "dex_10", "Ten Entries", "Register 10 kinds of Pokemon as owned.", 5, "book:green", { owned = 10 })
  side(40, "dex_30", "Field Researcher", "Register 30 kinds of Pokemon as owned.", 10, "book:blue", { owned = 30 })
  side(41, "dex_60", "Assistant Professor", "Register 60 kinds of Pokemon as owned.", 25, "book:purple", { owned = 60 })
  side(42, "dex_100", "Three Figures", "Register 100 kinds of Pokemon as owned.", 50, "book:gold", { owned = 100 })
  side(43, "dex_150", "Nothing Left to Find", "Register 150 kinds of Pokemon as owned. Needs trades.", 50, "star:gold", { owned = 150 }, { bonus = true })
  side(44, "seen_100", "Keen Eye", "See 100 kinds of Pokemon.", 10, "target:cyan", { seen = 100 })

  -- raising and battling
  add({ id = 45, key = "evolve", title = "Growing Up", desc = "Watch one of your Pokemon evolve.", points = 5, icon = "sparkles:pink", on = { event = "pokemon.evolved" } })
  side(46, "full_party", "Room for Six", "Travel with a full party.", 5, "dice:blue", { party = 6 })
  side(47, "level_50", "Halfway There", "Raise a Pokemon to level 50.", 10, "steps:blue", { level = 50 })
  side(48, "level_100", "As Far as It Goes", "Raise a Pokemon to level 100.", 25, "steps:gold", { level = 100 })
  add({ id = 49, key = "untouched", title = "Clean Throw", desc = "Catch a wild Pokemon that is still at full health.", points = 5, icon = "target:red", on = { event = "pokemon.caught", where = untouched } })
  add({ id = 50, key = "thread", title = "By a Thread", desc = "Win with one Pokemon standing on a tenth of its HP or less.", points = 10, icon = "timer:red", on = { event = "battle.ended", where = byAThread } })
  add({ id = 51, key = "wins_100", title = "Seasoned", desc = "Win 100 battles.", points = 10, icon = "swords:gray", on = { event = "battle.ended", count = 100, where = function(p) return p.result == "win" and not p.skipped and not link(p.battle) end } })
  side(52, "clears_3", "Regular at Indigo", "Enter the Hall of Fame three times.", 25, "castle:purple", { clears = 3 })

  if yellow then
    side(101, "three_starters", "The Other Three", "Be given Bulbasaur, Charmander and Squirtle in one journey.", 10, "leaf:green", { flags = { "EVENT_GOT_BULBASAUR_IN_CERULEAN", "EVENT_54F", "EVENT_GOT_SQUIRTLE_FROM_OFFICER_JENNY" } })
    side(102, "jessie_james", "Blasting Off", "Beat Jessie and James in all four of their hideaways.", 10, "rocket:red", { flags = { "EVENT_BEAT_MT_MOON_3_JESSIE_JAMES", "EVENT_BEAT_ROCKET_HIDEOUT_4_JESSIE_JAMES", "EVENT_BEAT_POKEMONTOWER_7_JESSIE_JAMES", "EVENT_BEAT_SILPH_CO_11F_JESSIE_JAMES" } })
    side(103, "best_friends", "Best Friends", "Make Pikachu as happy as it can be.", 25, "heart:pink", { value = "pikachuHappiness", at = 250 })
  end
  return { name = NAMES[game] or game, achievements = out }
end

return build
