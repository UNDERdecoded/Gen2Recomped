-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Renegade Platinum (ach2b). Sinnoh's story keeps its flags, so
-- the list starts from Platinum's; what the hack changed is swapped here and
-- what only it has comes after (ids 42 and up; 60-69 are the shared ones).
-- Titles and descriptions are our own.

local Common = require("src.achievements.lists.common")
local platinum = require("src.achievements.lists.platinum")

local function F(n) return ("FLAG_G4_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G4_%04X", ...) end

-- the same story, another giver / place / way to get it
local CHANGED = {
  eevee = { title = "House Guest", desc = "Take in the Eevee waiting next door in Twinleaf Town.", when = { flag = F(0xA09) } },
  porygon = { title = "Left Behind", desc = "Adopt the Porygon Team Galactic abandoned in Eterna City.", when = { flag = F(0x9F7) } },
  rotom = { desc = "Catch a Rotom.", when = { has = { 479 } } },
  birds = { title = "Three Storms", desc = "Catch Articuno, Zapdos and Moltres.", icon = "sun:orange" },
  dex_300 = { desc = "Register 300 kinds of Pokemon as owned. No trades needed here." },
}

-- left out so the hack's own ones fit (their ids 20, 21, 23, 29 and 41 stay unused)
local DROPPED = { cheryl = true, explorer_kit = true, rods = true, milotic = true, seen_150 = true }

local function build()
  local list = platinum()
  local kept = {}
  for _, e in ipairs(list.achievements) do
    for k, v in pairs(CHANGED[e.key] or {}) do e[k] = v end
    if not DROPPED[e.key] then kept[#kept + 1] = e end
  end
  list.achievements = kept
  local b = Common.new()
  local side = b.side

  side(42, "camera_shows", "Three, Two, One, Action", "Win the camera crew's battle in Jubilife, Oreburgh and Floaroma.", 10, "target:orange", { flags = FF(0x8C4, 0x8C5, 0x8C6) })
  side(43, "beldum", "From One Champion", "Be trusted with Steven's Beldum in Oreburgh City.", 5, "gift:blue", { flag = F(0x8D1) })
  side(44, "lapras", "Back to the Sea", "Take on the Lapras of an old swimmer in Pastoria City.", 5, "anchor:cyan", { flag = F(0x8B0) })
  side(45, "mansion", "House Call", "Save every room of the Pokemon Mansion from Team Galactic.", 10, "castle:pink", { flags = FF(0xA01, 0xA02, 0xA03, 0xA04, 0xA05) })
  side(46, "manaphy_egg", "The Blue Egg", "Accept Mr. Backlot's strange egg.", 10, "heart:blue", { flag = F(0xA06) })
  side(47, "island_badges", "Six Useless Badges", "Collect all six island badges of the Battle Zone.", 25, "medal:green", { flags = FF(0x8C9, 0x8CA, 0x8CB, 0x8CE, 0x908, 0x909) })
  side(48, "type_masters", "Sixteen Specialists", "Beat all sixteen Type Masters around Sinnoh.", 50, "award:gold",
    { flags = FF(0x8DF, 0x8E0, 0x8E1, 0x8E2, 0x8E3, 0x8E4, 0x8E5, 0x8E6, 0x8E7, 0x8E8, 0x8E9, 0x8EA, 0x8EB, 0x8EC, 0x8ED, 0x8EE) })
  side(49, "dray", "Lakeside Rival", "Beat Dray by the Grand Lake once you are Champion.", 25, "swords:purple", { flag = F(0x8FC) })
  side(50, "beasts", "Rifts on the Road", "Catch Raikou, Entei and Suicune.", 25, "bolt:gold", { has = { 243, 244, 245 } })
  side(51, "mewtwo", "Under Oreburgh", "Catch Mewtwo.", 25, "magic:purple", { has = { 150 } }, { secret = true })
  side(52, "weather", "Land, Sea and Sky", "Catch Groudon, Kyogre and Rayquaza.", 50, "mountain:green", { has = { 382, 383, 384 } }, { secret = true })
  side(53, "titans", "Rock, Ice, Steel and Their King", "Catch Regirock, Regice, Registeel and Regigigas.", 25, "gem:gray", { has = { 377, 378, 379, 486 } }, { secret = true })
  side(54, "jirachi", "A Fourth Wish", "Grant three wishes for others and meet Jirachi.", 25, "star:cyan", { has = { 385 } }, { secret = true })
  side(55, "arceus", "Before Everything", "Catch Arceus.", 50, "sun:gold", { has = { 493 } }, { secret = true })

  for _, e in ipairs(b.list("").achievements) do list.achievements[#list.achievements + 1] = e end
  list.name = "Pokemon Renegade Platinum"
  return list
end

return build
