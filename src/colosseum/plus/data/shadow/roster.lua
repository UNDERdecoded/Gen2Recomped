-- COLOSSEUM+ DEX round 1: the + SHADOW ROSTER (COLOSSEUM_PLUS.md 8 / 10.6): every new Shadow POKeMON, its
-- holder (new characters: Cipher remnant / Weather Unit, Snagem remnants, the Collector's crew), area, chapter,
-- level, moves policy and purification. The disc's 48 Shadow rows are untouched and not listed (they stay the
-- disc's, by reference). Species by the disc's species index (Hoenn = GBA internal order) + `dex`.
-- DEX round 2 (D-DEX4): the Hoenn starters moved from E13's crawler to the Brood Works main quest MQH (shadow/starters.lua).
--   moves: "levelup+shadow" = SHADOW RUSH in slot 1, the species' level-up moves at that level after it
--          (hidden until purified, as the disc does); "boss" = levelup+shadow now, a hand set in balancing (P11)
--   purify: "relic" = heart gauge + the Relic Stone; "sealed" = 7.7 sealed heart (Light ritual: 1 Radiant or
--          3 Light first); "sealed_radiant" = sealed and only a RADIANT POKeMON opens it
--   copies: co-op fields one copy per player (user decision 2026-12-15); nuz = the area the snag uses
-- ROSTER r1 (user rule 2026-12-18): ONE SHADOW PER SPECIES, ANY SPECIES MAY BE A SHADOW. Before appending a row, check its
--   species is not a Shadow anywhere yet - the disc's own Shadows (your kit's cache: colosseum_battle19 `shadow`; never
--   copied here), these rows, legendaries.lua / starters.lua. plus/dex/ShadowUnique flags a duplicate at load time (a content
--   error) and tests/colosseum_roster1_test.lua fails on one. Rows that were duplicates were swapped IN PLACE (ids kept).
return {
  kind = "shadowroster",
  version = 1,
  list = {
    { id = "sh01", species = 228, dex = 228, name = "Houndour", level = 24, holder = "Peon Dace", side = "cipher",
      area = "r2", chapter = "I1", gate = "Rui joins", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r2" },
    { id = "sh02", species = 332, dex = 328, name = "Trapinch", level = 24, holder = "Peon Dace", side = "cipher",
      area = "r2", chapter = "I1", gate = "Rui joins", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r2" },
    { id = "sh03", species = 84, dex = 84, name = "Doduo", level = 27, holder = "Checkpoint #1 patrol", side = "cipher",
      area = "r3", chapter = "I3", gate = "Pyrite's marker", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r3" },
    { id = "sh04", species = 88, dex = 88, name = "Grimer", level = 29, holder = "Peon Sluice (waterworks foreman)", side = "cipher",
      area = "waterworks", chapter = "I2", gate = "the stadium won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "waterworks" },
    { id = "sh05", species = 109, dex = 109, name = "Koffing", level = 29, holder = "Peon Sluice (waterworks foreman)", side = "cipher",
      area = "waterworks", chapter = "I2", gate = "the stadium won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "waterworks" },
    { id = "sh06", species = 81, dex = 81, name = "Magnemite", level = 30, holder = "Peon Sluice (waterworks foreman)", side = "cipher",
      area = "waterworks", chapter = "I2", gate = "the stadium won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "waterworks" },
    { id = "sh07", species = 339, dex = 322, name = "Numel", level = 32, holder = "Gravel (Snagem mine boss)", side = "snagem",
      area = "rustgate", chapter = "I3", gate = "Pyrite Colosseum won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rustgate" },
    { id = "sh08", species = 318, dex = 343, name = "Baltoy", level = 32, holder = "Gravel (Snagem mine boss)", side = "snagem",
      area = "rustgate", chapter = "I3", gate = "Pyrite Colosseum won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rustgate" },
    { id = "sh09", species = 95, dex = 95, name = "Onix", level = 34, holder = "Gravel (Snagem mine boss)", side = "snagem",
      area = "rustgate", chapter = "I3", gate = "Pyrite Colosseum won", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rustgate" },
    { id = "sh10", species = 337, dex = 309, name = "Electrike", level = 32, holder = "Checkpoint #2 patrol", side = "cipher",
      area = "r6", chapter = "I6", gate = "the lab's marker", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r6" },
    { id = "sh11", species = 346, dex = 361, name = "Snorunt", level = 40, holder = "Weather Unit scout", side = "cipher",
      area = "frostvein", chapter = "I5", gate = "Dakim beaten + badge 2", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "frostvein" },
    { id = "sh12", species = 144, dex = 144, name = "Articuno", level = 44, holder = "Admin Halvard (Cipher Weather Unit)", side = "cipher",
      area = "frostvein", chapter = "I5", gate = "Dakim beaten + badge 2", moves = "boss", purify = "relic", legend = true, quest = "LQ01", copies = "per_player", nuz = "frostvein" },
    { id = "sh13", species = 100, dex = 100, name = "Voltorb", level = 41, holder = "Signals tech", side = "cipher",
      area = "mesa", chapter = "I6", gate = "the Under's lab chain + badge 3", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "mesa" },
    { id = "sh14", species = 137, dex = 137, name = "Porygon", level = 42, holder = "Signals tech", side = "cipher",
      area = "mesa", chapter = "I6", gate = "the Under's lab chain + badge 3", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "mesa" },
    { id = "sh15", species = 145, dex = 145, name = "Zapdos", level = 46, holder = "Liesel (Weather Unit storm lead)", side = "cipher",
      area = "mesa", chapter = "I6", gate = "the Under's lab chain + badge 3", moves = "boss", purify = "relic", legend = true, quest = "LQ02", copies = "per_player", nuz = "mesa" },
    { id = "sh16", species = 24, dex = 24, name = "Arbok", level = 44, holder = "Kilner's smugglers", side = "snagem",
      area = "ironhollow", chapter = "I7", gate = "the subway ride + badge 3", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "ironhollow" },
    { id = "sh17", species = 146, dex = 146, name = "Moltres", level = 48, holder = "Kilner (Snagem smuggler boss)", side = "snagem",
      area = "ironhollow", chapter = "I7", gate = "the subway ride + badge 3", moves = "boss", purify = "relic", legend = true, quest = "LQ03", copies = "per_player", nuz = "ironhollow" },
    { id = "sh18", species = 127, dex = 127, name = "Pinsir", level = 31, holder = "Checkpoint #3 patrol", side = "cipher",
      area = "r8", chapter = "I8", gate = "Realgam's marker", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r8" },
    { id = "sh19", species = 22, dex = 22, name = "Fearow", level = 42, holder = "the gang's old lookout", side = "snagem",
      area = "r9", chapter = "I8", gate = "the hideout's marker", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r9" },
    { id = "sh20", species = 147, dex = 147, name = "Dratini", level = 55, holder = "Brask's cell 2", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh21", species = 395, dex = 371, name = "Bagon", level = 55, holder = "Brask's cell 4", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh22", species = 398, dex = 374, name = "Beldum", level = 55, holder = "Brask's cell 6", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh23", species = 212, dex = 212, name = "Scizor", level = 58, holder = "Brask", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1 (cell 8)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh24", species = 246, dex = 246, name = "Larvitar", level = 55, holder = "the rebuilt hideout's guard", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    { id = "sh25", species = 321, dex = 324, name = "Torkoal", level = 58, holder = "Kessit's lieutenant", side = "cipher",
      area = "caldera", chapter = "E4", gate = "E2 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh26", species = 219, dex = 219, name = "Magcargo", level = 56, holder = "Kessit's lieutenant", side = "cipher",
      area = "caldera", chapter = "E4", gate = "E2 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh27", species = 405, dex = 383, name = "Groudon", level = 65, holder = "Dr. Kessit", side = "cipher",
      area = "caldera", chapter = "E4", gate = "E2 done", moves = "boss", purify = "sealed", legend = true, quest = "LQ04", copies = "per_player", nuz = "caldera" },
    { id = "sh28", species = 331, dex = 319, name = "Sharpedo", level = 58, holder = "Ondra's divers", side = "cipher",
      area = "deep", chapter = "E5", gate = "E4 part 1 + DIVE", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    { id = "sh29", species = 404, dex = 382, name = "Kyogre", level = 66, holder = "Captain Ondra (remnant divers)", side = "cipher",
      area = "deep", chapter = "E5", gate = "Groudon snagged + DIVE", moves = "boss", purify = "sealed", legend = true, quest = "LQ05", copies = "per_player", nuz = "deep" },
    { id = "sh30", species = 407, dex = 380, name = "Latias", level = 64, holder = "Hask (Snagem poacher)", side = "snagem",
      area = "isles", chapter = "E5", gate = "E4 part 1", moves = "boss", purify = "relic", legend = true, quest = "LQ06", copies = "per_player", nuz = "isles" },
    { id = "sh31", species = 408, dex = 381, name = "Latios", level = 64, holder = "Rell (Snagem poacher)", side = "snagem",
      area = "reef_wreck", chapter = "E5", gate = "Latias snagged", moves = "boss", purify = "relic", legend = true, quest = "LQ07", copies = "per_player", nuz = "reef_wreck" },
    { id = "sh32", species = 249, dex = 249, name = "Lugia", level = 70, holder = "Captain Morrow (Snagem ship)", side = "snagem",
      area = "whirl", chapter = "E5", gate = "E5 done + DIVE", moves = "boss", purify = "sealed", legend = true, quest = "LQ08", copies = "per_player", nuz = "whirl" },
    { id = "sh33", species = 406, dex = 384, name = "Rayquaza", level = 72, holder = "Skell (the Collector's sky crew)", side = "collector",
      area = "spire", chapter = "E6", gate = "Groudon purified + Kyogre snagged", moves = "boss", purify = "sealed", legend = true, quest = "LQ09", copies = "per_player", nuz = "spire" },
    { id = "sh34", species = 401, dex = 377, name = "Regirock", level = 66, holder = "Crag (Snagem vault digger)", side = "snagem",
      area = "rockvault", chapter = "E7", gate = "E3 done + STRENGTH", moves = "boss", purify = "relic", legend = true, quest = "LQ10", copies = "per_player", nuz = "rockvault" },
    { id = "sh35", species = 402, dex = 378, name = "Regice", level = 66, holder = "Rime (Snagem vault digger)", side = "snagem",
      area = "icevault", chapter = "E7", gate = "E3 done + STRENGTH", moves = "boss", purify = "relic", legend = true, quest = "LQ11", copies = "per_player", nuz = "icevault" },
    { id = "sh36", species = 403, dex = 379, name = "Registeel", level = 68, holder = "Vossler (remnant engineer)", side = "cipher",
      area = "deeplab", chapter = "E7", gate = "E3 done + STRENGTH + FLASH", moves = "boss", purify = "sealed", legend = true, quest = "LQ12", copies = "per_player", nuz = "deeplab" },
    { id = "sh37", species = 233, dex = 233, name = "Porygon2", level = 62, holder = "Vesk's signals team", side = "cipher",
      area = "observatory", chapter = "E8", gate = "E6 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "observatory" },
    { id = "sh38", species = 409, dex = 385, name = "Jirachi", level = 66, holder = "Vesk", side = "cipher",
      area = "observatory", chapter = "E8", gate = "E6 part 1 (event night)", moves = "boss", purify = "relic", legend = true, quest = "LQ13", copies = "per_player", nuz = "observatory" },
    { id = "sh39", species = 410, dex = 386, name = "Deoxys", level = 70, holder = "Marrick (Sable's former commander)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "Jirachi snagged", moves = "boss", purify = "sealed", legend = true, quest = "LQ14", copies = "per_player", nuz = "starfall" },
    { id = "sh40", species = 251, dex = 251, name = "Celebi", level = 68, holder = "Fenn (the Collector's tracker)", side = "collector",
      area = "timegrove", chapter = "E9", gate = "3 sealed hearts opened", moves = "boss", purify = "relic", legend = true, quest = "LQ15", copies = "per_player", nuz = "timegrove" },
    { id = "sh41", species = 250, dex = 250, name = "Ho-Oh", level = 72, holder = "Cinder (the Collector's crew)", side = "collector",
      area = "summit", chapter = "E12", gate = "all 48 disc Shadows purified (the vanilla gift's moment)", moves = "boss", purify = "relic", legend = true, quest = "LQ16", copies = "per_player", nuz = "summit" },
    { id = "sh42", species = 277, dex = 252, name = "Treecko", level = 36, holder = "Brood keeper Iska", side = "cipher",
      area = "broodworks", chapter = "I5", gate = "Dakim beaten (2678) + the Day-Care open (I4)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "broodworks", quest = "MQH" },
    { id = "sh43", species = 280, dex = 255, name = "Torchic", level = 36, holder = "Brood keeper Dorne", side = "cipher",
      area = "broodworks", chapter = "I5", gate = "Dakim beaten (2678) + the Day-Care open (I4)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "broodworks", quest = "MQH" },
    { id = "sh44", species = 283, dex = 258, name = "Mudkip", level = 38, holder = "Admin Thessaly (Cipher Brood Unit)", side = "cipher",
      area = "broodworks", chapter = "I5", gate = "Dakim beaten (2678) + the Day-Care open (I4)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "broodworks", quest = "MQH" },
    { id = "sh45", species = 151, dex = 151, name = "Mew", level = 41 --[[cpcred1: was 74]], holder = "the Collector", side = "collector",
      area = "crawler", chapter = "E13", gate = "before the credits: Mt. Battle's story (1071) + HM02 + badge 2 (cpcred1)", moves = "boss", purify = "sealed", legend = true, quest = "LQ17", copies = "per_player", nuz = "crawler" },
    { id = "sh46", species = 150, dex = 150, name = "Mewtwo", level = 46 --[[cpcred1: was 78]], holder = "Captain Vane (the retrieval team)", side = "collector",
      area = "glasslab", chapter = "E14", gate = "E13 done", moves = "boss", purify = "sealed_radiant", legend = true, quest = "LQ18", copies = "per_player", nuz = "glasslab" },
    -- UMBRAL round 1 (2026-12-18): chapter E17 THE UMBRAL WORKS (COLOSSEUM_PLUS.md 21), the remnant's dark lab under the
    -- Cipher Lab's mesa: floor B1's holders (B2 / B3 rows come with their rooms). Gen 1-2 species (index = dex).
    { id = "sh47", species = 53, dex = 53, name = "Persian", level = 60, holder = "Works hand Ivo (the Umbral Works, intake bay)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh48", species = 305, dex = 277, name = "Swellow", level = 60, holder = "Works hand Petra (the Umbral Works, intake bay)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh49", species = 28, dex = 28, name = "Sandslash", level = 61, holder = "Distiller Orsk (the Umbral Works, tank farm)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh50", species = 224, dex = 224, name = "Octillery", level = 61, holder = "Distiller Wenna (the Umbral Works, tank farm)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh51", species = 336, dex = 297, name = "Hariyama", level = 62, holder = "Pump hand Drey (the Umbral Works, pump hall)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh52", species = 203, dex = 203, name = "Girafarig", level = 64, holder = "Admin Harrow (the Umbral Works, pump hall)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh53", species = 76, dex = 76, name = "Golem", level = 64, holder = "Admin Harrow (the Umbral Works, pump hall)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    -- UMBRAL round 2 (2026-12-18): E17's floor B2 (tube ward, settling galleries, control room). APPENDED ONLY: a + Shadow's
    -- id is BASE + its index here, so rows are never inserted above. Hoenn species = the disc's index (dex_plan's `index`).
    { id = "sh54", species = 124, dex = 124, name = "Jynx", level = 63, holder = "Dosing tech Merrit (the Umbral Works, tube ward)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh55", species = 42, dex = 42, name = "Golbat", level = 63, holder = "Distiller Keste (the Umbral Works, settling galleries)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh56", species = 93, dex = 93, name = "Haunter", level = 64, holder = "Distiller Bram (the Umbral Works, settling galleries)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh57", species = 357, dex = 308, name = "Medicham", level = 65, holder = "Warden Ossian (the Umbral Works, control room; 3.7 re-issue holder)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh58", species = 317, dex = 352, name = "Kecleon", level = 65, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh59", species = 379, dex = 336, name = "Seviper", level = 65, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh60", species = 380, dex = 335, name = "Zangoose", level = 65, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh61", species = 378, dex = 354, name = "Banette", level = 66, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh62", species = 287, dex = 262, name = "Mightyena", level = 66, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh63", species = 327, dex = 342, name = "Crawdaunt", level = 66, holder = "Admin Lisette Graye (the Umbral Works, control room)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    -- LEGENDS round 10: chapter I6 "Signal at the Mesa" (the WATCHTOWER RELAY STATION) - appended after UMBRAL r2's sh54-sh63
    { id = "sh64", species = 179, dex = 179, name = "Mareep", level = 38, holder = "Signals tech Holt (the relay station yard)", side = "cipher",
      area = "mesa", chapter = "I6", gate = "the Under's lab chain (1101)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "mesa" },
    { id = "sh65", species = 239, dex = 239, name = "Elekid", level = 41, holder = "Signals officer Sable (the relay station roof)", side = "cipher",
      area = "mesa", chapter = "I6", gate = "the Under's lab chain (1101)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "mesa" },
    -- UMBRAL round 3 (2026-12-18): E17's floor B3 (the containment core, the director's chamber). APPENDED ONLY after the
    -- last row (sh65, LEGENDS r10): a + Shadow's id is BASE + its index here. Hoenn species = the disc's index.
    { id = "sh66", species = 362, dex = 356, name = "Dusclops", level = 66, holder = "Core tech Vale (the Umbral Works, containment core)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh67", species = 59, dex = 59, name = "Arcanine", level = 67, holder = "Core tech Corvin (the Umbral Works, containment core)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh68", species = 345, dex = 332, name = "Cacturne", level = 68, holder = "Director Moriko Thane (the Umbral Works, director's chamber)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh69", species = 384, dex = 306, name = "Aggron", level = 68, holder = "Director Moriko Thane (the Umbral Works, director's chamber)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh70", species = 300, dex = 275, name = "Shiftry", level = 69, holder = "Director Moriko Thane (the Umbral Works, director's chamber; his reserve)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    { id = "sh71", species = 142, dex = 142, name = "Aerodactyl", level = 70, holder = "Director Moriko Thane (the Umbral Works, director's chamber; his reserve)", side = "cipher",
      area = "umbral", chapter = "E17", gate = "credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "umbral" },
    -- LIGHT round 4 (2026-12-18): chapter E9 RELIC DEPTHS (the upper Depths). APPENDED ONLY after the last row (sh71,
    -- UMBRAL r3): a + Shadow's id is BASE + its index here.
    { id = "sh72", species = 178, dex = 178, name = "Xatu", level = 63, holder = "Remnant delver Iskar (the Relic Depths, the sealed stair)", side = "cipher",
      area = "depths_up", chapter = "E9", gate = "the three sealed hearts opened (Groudon, Registeel, Deoxys)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "depths_up" },
    { id = "sh73", species = 202, dex = 202, name = "Wobbuffet", level = 64, holder = "Remnant delver Brenn (the Relic Depths, the beam hall)", side = "cipher",
      area = "depths_up", chapter = "E9", gate = "the three sealed hearts opened (Groudon, Registeel, Deoxys)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "depths_up" },
    -- LEGENDS round 11 (2026-12-18): chapter I7 FREIGHT LINE (the Ironhollow freight platform, its signal box, Under B4's
    -- siding, the freight cars). APPENDED ONLY after the last row (sh73, LIGHT r4): a + Shadow's id is BASE + its index here.
    -- The plan's I7 line (3.4: Shadow SABLEYE, MAWILE, GRIMER) - new individuals; the other rows of these species (sh58 E17,
    -- sh19 I8, sh04 I2) stay theirs.
    { id = "sh74", species = 368, dex = 317, name = "Swalot", level = 36, holder = "Loader Drew (the Ironhollow freight platform)", side = "cipher",
      area = "ironhollow", chapter = "I7", gate = "the Under's lab chain (1101)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "ironhollow" },
    { id = "sh75", species = 322, dex = 302, name = "Sableye", level = 38, holder = "Signalwoman Tess (the Ironhollow signal box)", side = "cipher",
      area = "ironhollow", chapter = "I7", gate = "the Under's lab chain (1101)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "ironhollow" },
    { id = "sh76", species = 355, dex = 303, name = "Mawile", level = 40, holder = "Cipher officer Vesk (the freight cars)", side = "cipher",
      area = "ironhollow", chapter = "I7", gate = "the Under's lab chain (1101)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "ironhollow" },
    -- POSTGAME round 1 (2026-12-18): chapter E2 RECOVERY SQUAD (BRASK's eight cells; COLOSSEUM_PLUS.md 3.5 E2: "post-game
    -- Shadows (Dratini, Bagon, Beldum lines, Scyther, Heracross, Pinsir)"). APPENDED ONLY after the last row (sh76, LEGENDS
    -- r11): a + Shadow's id is BASE + its index here. The plan's E2 rows sh20-sh23 (DRATINI / BAGON / BELDUM / SCIZOR) stay
    -- where they are and are fielded by cells 2 / 4 / 6 / 8.
    { id = "sh77", species = 123, dex = 123, name = "Scyther", level = 54, holder = "Cell boss Rusk (E2's cell 1, the Outskirt Stand's fuel cellar)", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1 done (SABLE's intel)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh78", species = 47, dex = 47, name = "Parasect", level = 55, holder = "Cell boss Holle (E2's cell 3, the root cellar off R5)", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1 done (SABLE's intel)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh79", species = 396, dex = 372, name = "Shelgon", level = 56, holder = "Squad clerk Mott (E2's cell 5, the Under's pump room)", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1 done (SABLE's intel)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    { id = "sh80", species = 399, dex = 375, name = "Metang", level = 57, holder = "Dace (E2's cell 7, his scrap shack off R1)", side = "cipher",
      area = "cells", chapter = "E2", gate = "E1 done (SABLE's intel)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cells" },
    -- DEOXYS round 1 (2026-12-18): LQ14 THE FALLEN STAR, redesigned (the STARFALL RANGE taken over by MARRICK's crew, the
    -- SKYLARK II's flight, the HALO PLATFORM in orbit; COLOSSEUM_PLUS.md 8 / 22). APPENDED ONLY after the last row (sh80,
    -- POSTGAME r1): a + Shadow's id is BASE + its index here. SHADOW DEOXYS stays sh39 (MARRICK, sealed heart).
    { id = "sh81", species = 36, dex = 36, name = "Clefable", level = 62, holder = "Crewman Tallis (the Starfall Range yard)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh82", species = 101, dex = 101, name = "Electrode", level = 63, holder = "Crewwoman Brisa (the Starfall Range, security lobby)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh83", species = 411, dex = 358, name = "Chimecho", level = 63, holder = "Crewman Otto (the Starfall Range, security lobby)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh84", species = 340, dex = 323, name = "Camerupt", level = 64, holder = "Fuel tech Rask (the Starfall Range, propellant hall)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh85", species = 348, dex = 337, name = "Lunatone", level = 65, holder = "Lt. Odile Harke (the Starfall Range, mission control)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh86", species = 352, dex = 326, name = "Grumpig", level = 65, holder = "Lt. Odile Harke (the Starfall Range, mission control)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh87", species = 208, dex = 208, name = "Steelix", level = 65, holder = "Void hand Pike (the Halo Platform, docking ring)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh88", species = 359, dex = 334, name = "Altaria", level = 66, holder = "Void hand Isolde (the Halo Platform, drift bay)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the Starfall Range retaken (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    -- GROUDON round 1 (2026-12-18): LQ04 THE DRY SEASON - the deep lava cavern under the INNER VOLCANO (COLOSSEUM_PLUS.md 22).
    -- APPENDED ONLY after the last row (sh88, read right before writing): a + Shadow's id is BASE + its index here. The plan's
    -- E4 rows sh25 TORKOAL / sh26 SLUGMA (Kessit's lieutenants) / sh27 GROUDON stay where they are and are fielded by LQ04.
    { id = "sh89", species = 126, dex = 126, name = "Magmar", level = 58, holder = "Lookout Cindra (the INNER VOLCANO's deep point; LQ04's key quest)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh90", species = 112, dex = 112, name = "Rhydon", level = 58, holder = "Slag hand Oren (the deep lava cavern, the Cinder Rift)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; the FURNACE KEY (LQ04's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    -- KYOGRE round 1 (2026-12-18): LQ05 THE TIDE CAVE - the deep under the Gull Trench (COLOSSEUM_PLUS.md, LQ05 as built).
    -- APPENDED ONLY after the last row (sh90, read right before writing). The plan's E5 rows sh28 SHARPEDO (Ondra's divers) and
    -- sh29 KYOGRE (Captain Ondra, sealed) stay where they are and are fielded by LQ05.
    { id = "sh91", species = 381, dex = 369, name = "Relicanth", level = 59, holder = "Diver Nerise (the deep, the Kelp Steps; Ondra's divers)", side = "cipher",
      area = "deep", chapter = "E5", gate = "credits + DIVE (the Gull Trench's drop-off)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    -- (DEOXYS r2, the user's one-Shadow-per-species rule: sh84 TORKOAL -> CAMERUPT (sh25 is TORKOAL), sh87 SKARMORY -> STEELIX
    -- (the disc's own Shadow SKARMORY), in place.)
    -- DEOXYS round 2 (2026-12-18): LQ14's spine, lander bay, the moon and the Selene Deep Lab (COLOSSEUM_PLUS.md 24).
    -- APPENDED ONLY after the last row (sh91, read right before writing). SHADOW DEOXYS stays sh39 (MARRICK, sealed heart).
    { id = "sh92", species = 347, dex = 362, name = "Glalie", level = 66, holder = "Void hand Vale (the Halo Platform, the spine)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh93", species = 319, dex = 344, name = "Claydol", level = 67, holder = "Adjutant Corven (the Halo Platform, lander bay)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh94", species = 343, dex = 365, name = "Walrein", level = 67, holder = "Adjutant Corven (the Halo Platform, lander bay)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh95", species = 334, dex = 330, name = "Flygon", level = 67, holder = "Void hand Rosk (the moon, Mare Orris)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh96", species = 389, dex = 346, name = "Cradily", level = 67, holder = "Void hand Tove (the Selene Deep Lab, the dome)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh97", species = 391, dex = 348, name = "Armaldo", level = 68, holder = "Surveyor Nell (the Selene Deep Lab, B1)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh98", species = 171, dex = 171, name = "Lanturn", level = 68, holder = "Tech Brann (the Selene Deep Lab, B2 core shaft)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + LQ13 (E8 Star Watch: Jirachi snagged); the LAUNCH KEY (LQ14's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    -- GROUDON round 2 (2026-12-18): LQ04's converter core. APPENDED ONLY after the last row (sh98, read right before writing).
    -- NINETALES: not a Shadow anywhere else (roster / legendaries / starters grepped; not one of the disc's 48) - the user's
    -- one-Shadow-per-species rule of 2026-12-18.
    { id = "sh99", species = 38, dex = 38, name = "Ninetales", level = 62, holder = "Lieutenant Ashe (the deep lava cavern, the converter core; LQ04)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; the FURNACE KEY (LQ04's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    -- KYOGRE round 2 (2026-12-19): LQ05's key quest - the TIDE BELL's answer. APPENDED ONLY after the last row (sh99, read
    -- right before writing). MILOTIC: not a Shadow anywhere else (roster / legendaries / starters grepped; not one of the
    -- disc's 48) - the user's one-Shadow-per-species rule.
    { id = "sh100", species = 329, dex = 350, name = "Milotic", level = 62, holder = "Lieutenant Vask (the Blackwater Trench, the pressure hatch; LQ05)", side = "cipher",
      area = "deep", chapter = "E5", gate = "credits + DIVE; the TIDE BELL rung (LQ05's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    -- POSTGAME round 2 (2026-12-19): E3 SNAGEM REGROUPS - the rebuilt hideout (COLOSSEUM_PLUS.md 3.5 E3). APPENDED ONLY after
    -- the last row (sh100, read right before writing). The plan's sh24 LARVITAR stays where it is (SQ49's RIGGER MOSS fields it).
    -- MACHOKE / DONPHAN / WEEZING / HITMONCHAN / KANGASKHAN: not a Shadow anywhere else (roster / legendaries / starters
    -- grepped; not one of the disc's 48) - the user's one-Shadow-per-species rule.
    { id = "sh101", species = 67, dex = 67, name = "Machoke", level = 56, holder = "Hand Burl (the rebuilt hideout, the halls)", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    { id = "sh102", species = 232, dex = 232, name = "Donphan", level = 57, holder = "Digger Pike (the rebuilt hideout, the new dig)", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    { id = "sh103", species = 110, dex = 110, name = "Weezing", level = 57, holder = "Warden Slate (the rebuilt hideout, the vault pens)", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    { id = "sh104", species = 107, dex = 107, name = "Hitmonchan", level = 59, holder = "Foreman Drayce (the rebuilt hideout, the lounge)", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    { id = "sh105", species = 115, dex = 115, name = "Kangaskhan", level = 60, holder = "Foreman Drayce (the rebuilt hideout, the lounge)", side = "snagem",
      area = "hideout2", chapter = "E3", gate = "E2 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "hideout2" },
    -- REGISTEEL round 1 (2026-12-19): LQ12 THE DEEP LAB (COLOSSEUM_PLUS.md 28). APPENDED ONLY after the last row (sh105, read
    -- right before writing). GRAVELER / LAIRON / MAGNETON / NOSEPASS: not a Shadow anywhere else (roster / legendaries / starters
    -- grepped; not among the disc's 48 read from the cache) - the user's one-Shadow-per-species rule of 2026-12-18. SHADOW
    -- REGISTEEL stays sh36 (VOSSLER, sealed heart).
    { id = "sh106", species = 75, dex = 75, name = "Graveler", level = 60, holder = "Winchman Dray (the old shaft's winding house, Pyrite; LQ12's key quest)", side = "cipher",
      area = "deeplab", chapter = "E7", gate = "credits + E2 done + 3 badges", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deeplab" },
    { id = "sh107", species = 383, dex = 305, name = "Lairon", level = 63, holder = "BRASK (the Deep Lab, the upper floor; LQ12)", side = "cipher",
      area = "deeplab", chapter = "E7", gate = "credits + E2 done + 3 badges; the WINDING KEY (LQ12's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deeplab" },
    { id = "sh108", species = 82, dex = 82, name = "Magneton", level = 64, holder = "Magnet tech Ione (the Deep Lab, the magnet gallery; LQ12)", side = "cipher",
      area = "deeplab", chapter = "E7", gate = "credits + E2 done + 3 badges; the WINDING KEY (LQ12's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deeplab" },
    { id = "sh109", species = 320, dex = 299, name = "Nosepass", level = 64, holder = "Lieutenant Korr (the Deep Lab, the laser hall; LQ12)", side = "cipher",
      area = "deeplab", chapter = "E7", gate = "credits + E2 done + 3 badges; the WINDING KEY (LQ12's key quest)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deeplab" },
    -- LEGENDS round 13 (2026-12-19): chapter I8 EVE OF THE TOWER (the old ore line under Rustgate, its railhead vault).
    -- APPENDED ONLY after the last row (sh109, read right before writing). MANECTRIC / MACHAMP: not a Shadow anywhere else
    -- (roster / legendaries / starters grepped; not one of the disc's 48) - the user's one-Shadow-per-species rule.
    { id = "sh110", species = 338, dex = 310, name = "Manectric", level = 44, holder = "Loader Grusk (the old ore line under Rustgate; I8)", side = "cipher",
      area = "rustgate", chapter = "I8", gate = "Realgam opens (disc flag 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rustgate" },
    { id = "sh111", species = 68, dex = 68, name = "Machamp", level = 47, holder = "Cipher officer Vesk (the railhead vault; I8)", side = "cipher",
      area = "rustgate", chapter = "I8", gate = "Realgam opens (disc flag 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rustgate" },
    -- KYOGRE round 3 (2026-12-19): the MAIN quest "The Drowned Choir" in the cave behind HOLLOWMERE's north fall (the
    -- Collector's sky crew after the founders' SKY CHART - LQ09's lead). APPENDED ONLY after the last row (sh111, read right
    -- before writing). CORSOLA / WHISCASH / PELIPPER: not a Shadow anywhere else (roster / legendaries / starters grepped;
    -- not one of the disc's 48) - the user's one-Shadow-per-species rule.
    { id = "sh112", species = 222, dex = 222, name = "Corsola", level = 60, holder = "Sky scout Harl (the Choir Cave, the spring grotto; Hollowmere)", side = "collector",
      area = "deep", chapter = "E5", gate = "LQ05 done (the Tide Cave)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    { id = "sh113", species = 324, dex = 340, name = "Whiscash", level = 61, holder = "Sky scout Mirren (the Choir Cave, the north shelf; Hollowmere)", side = "collector",
      area = "deep", chapter = "E5", gate = "LQ05 done (the Tide Cave)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    { id = "sh114", species = 310, dex = 279, name = "Pelipper", level = 63, holder = "Pilot Quillon (the Choir, the founders' chamber; Hollowmere)", side = "collector",
      area = "deep", chapter = "E5", gate = "LQ05 done (the Tide Cave)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "deep" },
    -- RAYQUAZA round 1 (2026-12-19): LQ09 "Tethered Sky" (HIGHMESA and the SPIRE, SKELL's SKY CREW). APPENDED ONLY after the
    -- last row (sh114, read right before writing). PIDGEOT / DODRIO / CROBAT / MASQUERAIN / DRAGONAIR: not a Shadow anywhere
    -- else (roster / legendaries / starters grepped; not one of the disc's 48 read from shared_cache74) - the user's
    -- one-Shadow-per-species rule. SHADOW RAYQUAZA stays sh33 (SKELL, sealed heart).
    { id = "sh115", species = 18, dex = 18, name = "Pidgeot", level = 62, holder = "Sky scout Vey (the HIGHMESA TRAIL's mouth, the Cipher Lab's mesa; LQ09's key quest)", side = "collector",
      area = "spire", chapter = "E6", gate = "credits + LQ04 done (GROUDON's seal opened) + KYOGRE snagged + the SKY CHART's lead", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "spire" },
    { id = "sh116", species = 85, dex = 85, name = "Dodrio", level = 63, holder = "Crewman Dask (HIGHMESA, the Spire's foot; LQ09)", side = "collector",
      area = "spire", chapter = "E6", gate = "credits + LQ04 done (GROUDON's seal opened) + KYOGRE snagged + the SKY CHART's lead; the GALE KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "spire" },
    { id = "sh117", species = 169, dex = 169, name = "Crobat", level = 65, holder = "Lieutenant Hesta (the Spire, the gale bridges; LQ09)", side = "collector",
      area = "spire", chapter = "E6", gate = "credits + LQ04 done (GROUDON's seal opened) + KYOGRE snagged + the SKY CHART's lead; the GALE KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "spire" },
    { id = "sh118", species = 312, dex = 284, name = "Masquerain", level = 65, holder = "Sky scout Lira (the Spire, the veiled stair; LQ09)", side = "collector",
      area = "spire", chapter = "E6", gate = "credits + LQ04 done (GROUDON's seal opened) + KYOGRE snagged + the SKY CHART's lead; the GALE KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "spire" },
    { id = "sh119", species = 148, dex = 148, name = "Dragonair", level = 66, holder = "First mate Brandt (the Spire, the sky dock; LQ09)", side = "collector",
      area = "spire", chapter = "E6", gate = "credits + LQ04 done (GROUDON's seal opened) + KYOGRE snagged + the SKY CHART's lead; the GALE KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "spire" },
    -- POSTGAME r3 (E4 THE DRY SEASON, the SUNSCAR CALDERA's surface; trainers/e4.lua): KESSIT DRILLING's surface crew. Species
    -- not a Shadow anywhere else (roster / legendaries / starters grepped; the disc's own rows checked at run time by
    -- dex/ShadowUnique) - the one-Shadow-per-species rule. DRILL BOSS CARRAN is E4's 3.7 re-issue holder.
    { id = "sh120", species = 105, dex = 105, name = "Marowak", level = 58, holder = "Lieutenant Pyra (the SUNSCAR CALDERA, the rim trail; E4)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; E4's three wells", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh121", species = 51, dex = 51, name = "Dugtrio", level = 58, holder = "Drill hand Brix (the SUNSCAR CALDERA, the ash flats; E4)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; E4's three wells", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh122", species = 349, dex = 338, name = "Solrock", level = 59, holder = "Lieutenant Soren (the SUNSCAR CALDERA, the ash flats; E4)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; E4's three wells", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    { id = "sh123", species = 78, dex = 78, name = "Rapidash", level = 60, holder = "Drill boss Carran (the SUNSCAR CALDERA, KESSIT's drain head; E4)", side = "cipher",
      area = "caldera", chapter = "E4", gate = "credits + E2 done; E4's three wells", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "caldera" },
    -- KYOGRE round 6 (2026-12-19): E5 SALTWIND "The Net Raiders" (the remnant divers raiding Saltwind Cove's nets from the
    -- Saltwind Isles). APPENDED ONLY after the last row (sh123, read right before writing). SEALEO / GOREBYSS / WAILORD: not
    -- a Shadow anywhere else (roster / legendaries / starters grepped; not one of the disc's 48) - one Shadow per species.
    { id = "sh124", species = 342, dex = 364, name = "Sealeo", level = 56, holder = "Raider Skate (Saltwind Cove, the jetty; E5)", side = "cipher",
      area = "cove", chapter = "E5", gate = "credits + E4 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "cove" },
    { id = "sh125", species = 375, dex = 368, name = "Gorebyss", level = 58, holder = "Raider Gully (the Saltwind Isles, the reef path; E5)", side = "cipher",
      area = "isles", chapter = "E5", gate = "credits + E4 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "isles" },
    { id = "sh126", species = 314, dex = 321, name = "Wailord", level = 60, holder = "Bosun Kellan (the Saltwind Isles, the raiders' winch; E5)", side = "cipher",
      area = "isles", chapter = "E5", gate = "credits + E4 done", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "isles" },
    -- RAYQUAZA round 2 (2026-12-19): E6 HIGHMESA "The Elders' Trials" (SKELL's SKY CREW on the plateau; trainers/e6.lua). APPENDED
    -- ONLY after the last row (sh126, read right before writing). FARFETCH'D / JUMPLUFF / NINJASK: not a Shadow anywhere else
    -- (roster / legendaries / starters grepped; not one of the disc's 48 - kit rayquaza2 lua2/cand.lua) - one Shadow per species.
    { id = "sh127", species = 83, dex = 83, name = "Farfetch'd", level = 62, holder = "Crew spotter Pip (HIGHMESA, the WINDWARD CAMP; E6)", side = "collector",
      area = "highmesa", chapter = "E6", gate = "credits + KYOGRE snagged + the SKY CHART's lead (choir.lead_lq09)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "highmesa" },
    { id = "sh128", species = 189, dex = 189, name = "Jumpluff", level = 63, holder = "Crew raider Renk (HIGHMESA, the herd's grove; E6)", side = "collector",
      area = "highmesa", chapter = "E6", gate = "credits + KYOGRE snagged + the SKY CHART's lead (choir.lead_lq09)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "highmesa" },
    { id = "sh129", species = 302, dex = 291, name = "Ninjask", level = 64, holder = "Crew digger Nell (HIGHMESA, the SINGING CAVE; E6)", side = "collector",
      area = "highmesa", chapter = "E6", gate = "credits + KYOGRE snagged + the SKY CHART's lead (choir.lead_lq09)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "highmesa" },
    -- LEGENDS round 14 (2026-12-19): chapter E8 STAR WATCH + LQ13 THE WISHING NIGHT (VESK's SIGNALS TEAM: the observatory's
    -- grounds, the STAR TRAIL, STARFALL BASIN, THE SCAR, the GREAT DOME). APPENDED ONLY after the last row (sh129, read right
    -- before writing). STARMIE / MR. MIME / CLEFAIRY / HOOTHOOT: not a Shadow anywhere else (roster / legendaries / starters
    -- grepped; not one of the disc's 48 read from shared_cache74) - the one-Shadow-per-species rule. sh37 PORYGON2 / sh38
    -- JIRACHI stay the plan's rows (NOLL / VESK).
    { id = "sh130", species = 121, dex = 121, name = "Starmie", level = 60, holder = "Signals hand Kade (the MESA OBSERVATORY's grounds; E8)", side = "cipher",
      area = "observatory", chapter = "E8", gate = "credits + E6 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "observatory" },
    { id = "sh131", species = 122, dex = 122, name = "Mr. Mime", level = 60, holder = "Signals hand Dov (the STAR TRAIL; E8)", side = "cipher",
      area = "r13", chapter = "E8", gate = "credits + E6 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r13" },
    { id = "sh132", species = 35, dex = 35, name = "Clefairy", level = 61, holder = "Lieutenant Solenne (STARFALL BASIN, THE SCAR; E8)", side = "cipher",
      area = "starfall", chapter = "E8", gate = "credits + E6 part 1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "starfall" },
    { id = "sh133", species = 163, dex = 163, name = "Hoothoot", level = 62, holder = "Signals hand Lorn (the observatory's GREAT DOME; LQ13)", side = "cipher",
      area = "observatory", chapter = "E8", gate = "E8 done (the STAR CHART) + the WISHING NIGHT", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "observatory" },
    -- LEGENDS round 15 (2026-12-19): LQ15 THE GROVE HUNT (CELEBI) - the key quest "The Ring of Hours" and the TIME GROVE (FENN's
    -- trackers, the Collector's crew). APPENDED ONLY after the last row (sh133, read right before writing). TANGELA / VILEPLUME /
    -- BEEDRILL: not a Shadow anywhere else (roster / legendaries / starters grepped; not one of the disc's 48 read from shared_cache74).
    -- SHADOW CELEBI stays sh40 (FENN).
    { id = "sh134", species = 114, dex = 114, name = "Tangela", level = 64, holder = "Tracker Rush (the Relic Depths, the SHIFTING HALL; LQ15's key quest)", side = "collector",
      area = "timegrove", chapter = "E9", gate = "E9 done (the Relic Depths)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "timegrove" },
    { id = "sh135", species = 45, dex = 45, name = "Vileplume", level = 65, holder = "Tracker Sapla (the TIME GROVE; LQ15)", side = "collector",
      area = "timegrove", chapter = "E9", gate = "E9 done + the HOURS KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "timegrove" },
    { id = "sh136", species = 15, dex = 15, name = "Beedrill", level = 66, holder = "Tracker Holm (the TIME GROVE, the root wall; LQ15)", side = "collector",
      area = "timegrove", chapter = "E9", gate = "E9 done + the HOURS KEY", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "timegrove" },
    -- RAYQUAZA round 3 (2026-12-19): LQ11 "The Ice Vault" (E7; RIME's Snagem vault diggers, trainers/lq11.lua). APPENDED ONLY after
    -- the last row (sh136, read right before writing). DEWGONG / CLOYSTER: not a Shadow anywhere else (roster / legendaries /
    -- starters grepped; not one of the disc's 48 - kit rayquaza3 lua2/cand.lua) - one Shadow per species. REGICE stays sh35.
    { id = "sh137", species = 87, dex = 87, name = "Dewgong", level = 63, holder = "Digger Drift (the ICE VAULT's cold caves; LQ11)", side = "snagem",
      area = "icevault", chapter = "E7", gate = "credits + E6 (e6.icevault): ELDER ORWIN's cold caves, or the DEEP RIME seal (RIME KEY)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "icevault" },
    { id = "sh138", species = 91, dex = 91, name = "Cloyster", level = 64, holder = "Digger Shale (the ICE VAULT's rime floor; LQ11)", side = "snagem",
      area = "icevault", chapter = "E7", gate = "credits + E6 (e6.icevault): ELDER ORWIN's cold caves, or the DEEP RIME seal (RIME KEY)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "icevault" },
    -- RAYQUAZA round 4 (2026-12-19): LQ10 "The Rock Vault" (E7; CRAG's Snagem vault diggers, trainers/lq10.lua). APPENDED ONLY after the
    -- last row (sh138, read right before writing). KABUTOPS / OMASTAR: not a Shadow anywhere else (roster / legendaries / starters
    -- grepped; not one of the disc's 48 - kit rayquaza4 lua2/cand.lua) - one Shadow per species. REGIROCK stays sh34.
    { id = "sh139", species = 141, dex = 141, name = "Kabutops", level = 63, holder = "Digger Talus (the ROCK VAULT's stone stair; LQ10)", side = "snagem",
      area = "rockvault", chapter = "E7", gate = "credits + STRENGTH's badge: the SUNKEN SHRINE's seal (desert.vault_found), or ELDER ORWIN's E7 ask", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rockvault" },
    { id = "sh140", species = 139, dex = 139, name = "Omastar", level = 64, holder = "Digger Scree (the ROCK VAULT's boulder gallery; LQ10)", side = "snagem",
      area = "rockvault", chapter = "E7", gate = "credits + STRENGTH's badge: the SUNKEN SHRINE's seal (desert.vault_found), or ELDER ORWIN's E7 ask", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rockvault" },
    -- rayquaza5 (31.14): chapter E13 THE COLLECTOR's sand-crawler - appended after the last row (sh140, read right before writing).
    -- ELECTABUZZ / KINGLER / SLAKING / AMPHAROS: not a Shadow anywhere else (roster / legendaries / starters / the disc's 48 -
    -- kit rayquaza5 lua5/cand5.lua) - one Shadow per species. The Collector's SHADOW MEW stays sh45.
    { id = "sh141", species = 125, dex = 125, name = "Electabuzz", level = 35 --[[cpcred1: was 66]], holder = "Crawler scout Nix (the SCOURED FLATS; E13)", side = "collector",
      area = "crawler", chapter = "E13", gate = "E2-E8 major beats + E17 done (the SHIPPING LEDGER): THE SCOURED FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "crawler" },
    { id = "sh142", species = 99, dex = 99, name = "Kingler", level = 36 --[[cpcred1: was 67]], holder = "Deckhand Rook (the crawler's cargo hold; E13)", side = "collector",
      area = "crawler", chapter = "E13", gate = "E2-E8 major beats + E17 done (the SHIPPING LEDGER): THE SCOURED FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "crawler" },
    { id = "sh143", species = 366, dex = 289, name = "Slaking", level = 38 --[[cpcred1: was 70]], holder = "Brask (the crawler's engine deck; E13)", side = "cipher",
      area = "crawler", chapter = "E13", gate = "E2-E8 major beats + E17 done (the SHIPPING LEDGER): THE SCOURED FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "crawler" },
    { id = "sh144", species = 181, dex = 181, name = "Ampharos", level = 38 --[[cpcred1: was 70]], holder = "Vesk (the crawler's top deck; E13)", side = "cipher",
      area = "crawler", chapter = "E13", gate = "E2-E8 major beats + E17 done (the SHIPPING LEDGER): THE SCOURED FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "crawler" },
    -- kyogre10 (KYOGRE r10, TIDEWRACK ATOLL): APPENDED after the last row (sh144, read right before writing); KINGDRA not in the
    -- disc's 48 or any + row (grepped) - one Shadow per species. Fielded by SALVAGER DREDGE in the atoll's sea cave (tw).
    { id = "sh145", species = 230, dex = 230, name = "Kingdra", level = 64, holder = "Salvager Dredge (Tidewrack Atoll's sea cave)", side = "snagem",
      area = "tidewrack", chapter = "E5", gate = "E5 done + SURF (beyond the Whirl Shoals)", moves = "levelup+shadow", purify = "relic", quest = "tw", copies = "per_player", nuz = "tidewrack" },
    -- LEGENDS round 18 (2026-12-19): chapter E11 THE DEEPEST LIGHT, the lower Relic Depths - APPENDED after the last row (sh145,
    -- read right before writing). ALAKAZAM / GENGAR / GARDEVOIR: not a Shadow anywhere else (roster / legendaries / starters /
    -- the disc's 48 grepped - kit legends17 lua17/shcand18.lua) - one Shadow per species. The remnant's archive thieves.
    { id = "sh146", species = 65, dex = 65, name = "Alakazam", level = 72, holder = "Remnant delver Kess (the Relic Depths' root stair; E11)", side = "cipher",
      area = "depths_low", chapter = "E11", gate = "E10 done (the GROVE'S HEART's root stair)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "depths_low" },
    { id = "sh147", species = 94, dex = 94, name = "Gengar", level = 74, holder = "Binder Osk (the Light Archive; E11)", side = "cipher",
      area = "depths_low", chapter = "E11", gate = "E10 done (the GROVE'S HEART's root stair)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "depths_low" },
    { id = "sh148", species = 394, dex = 282, name = "Gardevoir", level = 76, holder = "Archivist Vorn (the Deepest Light; E11 boss)", side = "cipher",
      area = "depths_low", chapter = "E11", gate = "E10 done (the GROVE'S HEART's root stair)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "depths_low" },
    -- LEGENDS round 19 (2026-12-21): the planned DEX r2 areas - APPENDED after the last row (sh148, read right before writing).
    -- FLAREON / BELLOSSOM / DRAGONITE: not a Shadow anywhere else (roster / legendaries / starters / the disc's 48 grepped -
    -- kit legends17 lua17/shname.lua) - one Shadow per species.
    { id = "sh149", species = 136, dex = 136, name = "Flareon", level = 58, holder = "Drover Cole (the EMBER STEPPE's spring shelf; SQ68)", side = "snagem",
      area = "embersteppe", chapter = "E4", gate = "the caldera's rim trail reached (e4.seen_rim)", moves = "levelup+shadow", purify = "relic", quest = "sq68", copies = "per_player", nuz = "embersteppe" },
    { id = "sh150", species = 182, dex = 182, name = "Bellossom", level = 62, holder = "Collector Vesna (BLOOMVALE BASIN's old bloom; SQ69)", side = "collector",
      area = "bloomvale", chapter = "E6", gate = "HIGHMESA reached (lq09.scene_mesa) + ROCK CLIMB", moves = "levelup+shadow", purify = "relic", quest = "sq69", copies = "per_player", nuz = "bloomvale" },
    { id = "sh151", species = 149, dex = 149, name = "Dragonite", level = 73, holder = "Poacher Graff (DRAGONSPINE RIFT's roost; SQ70)", side = "collector",
      area = "dragonspine", chapter = "E14", gate = "E14 done", moves = "levelup+shadow", purify = "relic", quest = "sq70", copies = "per_player", nuz = "dragonspine" },
    -- rayquaza7 (31.18): chapter E14 THE GLASS LABYRINTH - APPENDED after the last row (sh151, read right before writing).
    -- NIDOKING / ESPEON: not a Shadow anywhere else (roster / legendaries / starters / the disc's 48 - kit rayquaza7
    -- lua5/cand7.lua) - one Shadow per species. The Collector's retrieval team; VANE's SHADOW MEWTWO stays sh46 (LQ18).
    { id = "sh152", species = 34, dex = 34, name = "Nidoking", level = 43 --[[cpcred1: was 72]], holder = "Tracker Rhet (the Glass Labyrinth's gate; E14)", side = "collector",
      area = "glasslab", chapter = "E14", gate = "E13 done (SUBJECT 150's tank): THE GLASS FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "glasslab" },
    { id = "sh153", species = 196, dex = 196, name = "Espeon", level = 44 --[[cpcred1: was 74]], holder = "Psychic Cela (the Glass Labyrinth's folding room; E14)", side = "collector",
      area = "glasslab", chapter = "E14", gate = "E13 done (SUBJECT 150's tank): THE GLASS FLATS off R1", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "glasslab" },
    -- postgame7 (COLOSSEUM_PLUS.md 4 SQ56): E14's side quest HUNTER'S BOUNTY, the SCORCH WASH - APPENDED after the last row
    -- (sh153, read right before writing). TAUROS / SNORLAX: not a Shadow anywhere else (roster / legendaries / starters / the
    -- disc's 48 - kit postgame7 lua7/cand.lua) - one Shadow per species. The last of the Collector's retrieval team.
    { id = "sh154", species = 128, dex = 128, name = "Tauros", level = 72, holder = "Hunter Kaya (the SCORCH WASH's snare terrace; SQ56)", side = "collector",
      area = "glasslab", chapter = "E14", gate = "E14 done: the SCORCH WASH east of the GLASS FLATS' camp", moves = "levelup+shadow", purify = "relic", quest = "sq56", copies = "per_player", nuz = "glasslab" },
    { id = "sh155", species = 143, dex = 143, name = "Snorlax", level = 74, holder = "Trapper Chief Odric (the SCORCH WASH's chief's camp; SQ56)", side = "collector",
      area = "glasslab", chapter = "E14", gate = "E14 done: the SCORCH WASH east of the GLASS FLATS' camp", moves = "levelup+shadow", purify = "relic", quest = "sq56", copies = "per_player", nuz = "glasslab" },
    -- kyogre12 (COLOSSEUM_PLUS.md 8 keys): the KEY QUESTS of the sea line LQ06 / LQ07 / LQ08 - APPENDED after the last row
    -- (sh155, read right before writing). TENTACRUEL / SEADRA / GYARADOS: not a Shadow anywhere else (roster / legendaries /
    -- starters / the disc's 48 - kit kyogre12 lua12/cand.lua; QWILFISH and MANTINE are the disc's own) - one Shadow per species.
    { id = "sh156", species = 73, dex = 73, name = "Tentacruel", level = 60, holder = "Boom Warden Grisk (the Isles' raider camp jetty; lq06k)", side = "snagem",
      area = "isles", chapter = "E5", gate = "E5 done (the Saltwind Isles' booms)", moves = "levelup+shadow", purify = "relic", quest = "lq06k", copies = "per_player", nuz = "isles" },
    { id = "sh157", species = 117, dex = 117, name = "Seadra", level = 62, holder = "Runner Tapp (THE SKERRY's crew beacon; lq07k)", side = "snagem",
      area = "isles", chapter = "E5", gate = "LATIAS snagged (LQ06)", moves = "levelup+shadow", purify = "relic", quest = "lq07k", copies = "per_player", nuz = "isles" },
    { id = "sh158", species = 130, dex = 130, name = "Gyarados", level = 64, holder = "Lookout Craddock (the Isles' lighthouse knoll; lq08k)", side = "snagem",
      area = "isles", chapter = "E5", gate = "E5 done + the DIVE badge (7)", moves = "levelup+shadow", purify = "relic", quest = "lq08k", copies = "per_player", nuz = "isles" },
    -- kyogre14: LQ10's KEY QUEST - APPENDED after the last row (sh158, read right before writing). RHYHORN: not a Shadow anywhere
    -- else (kit kyogre12 lua12/cand.lua) - one Shadow per species.
    { id = "sh159", species = 111, dex = 111, name = "Rhyhorn", level = 64, holder = "Digger Brack (the SUNKEN SHRINE's east colonnade; lq10k)", side = "snagem",
      area = "rockvault", chapter = "E7", gate = "the Rock Vault's seal known (E7's ask or the shrine's seal)", moves = "levelup+shadow", purify = "relic", quest = "lq10k", copies = "per_player", nuz = "rockvault" },
    -- kyogre14: LQ16's KEY QUEST - APPENDED after the last row (sh159, read right before writing). TYPHLOSION: not a Shadow
    -- anywhere else (QUILAVA is the disc's; kit kyogre12 lua12/cand.lua) - one Shadow per species.
    { id = "sh160", species = 157, dex = 157, name = "Typhlosion", level = 66, holder = "Sentry Keld of the Collector's crew (Mt. Battle's crown stair; lq16k)", side = "collector",
      area = "summit", chapter = "E12", gate = "the summit's rainbow (lq16.moment)", moves = "levelup+shadow", purify = "relic", quest = "lq16k", copies = "per_player", nuz = "summit" },
    -- daynight1: the ROAMING SHADOWS (plus/daynight/Roamers; COLOSSEUM_PLUS.md 44.6) - APPENDED after the last row (sh160, read right
    -- before writing). LINOONE / HYPNO / CASTFORM: not a Shadow anywhere else (kit daynight1 lua/cand.lua) - one Shadow per species.
    { id = "sh161", species = 289, dex = 264, name = "Linoone", level = 34, holder = "none - roams the desert roads by day (R1-R4, R6)", side = "roamer",
      area = "roads", chapter = "I2", gate = "R2's roadblock broken", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "roads" },
    { id = "sh162", species = 97, dex = 97, name = "Hypno", level = 38, holder = "none - sleepwalks the roads at night (R3, R5, R6, R8, R9)", side = "roamer",
      area = "roads", chapter = "I2", gate = "R2's roadblock broken", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "roads" },
    { id = "sh163", species = 385, dex = 351, name = "Castform", level = 42, holder = "none - rides the weather zones while they blow", side = "roamer",
      area = "weather", chapter = "I2", gate = "R2's roadblock broken", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "weather" },
    -- camp1: the ENEMY CAMPS' one Shadow captive (plus/enemycamp; COLOSSEUM_PLUS.md 47) - APPENDED after the last row (sh163, read
    -- right before writing). EEVEE: not a Shadow anywhere else (kit camp1 lua/cand.lua) - one Shadow per species. No trainer holds
    -- it: it is FREED from FERNBRAKE CAMP's pen (joins with this Shadow id; "shadow.snag_sh164" set as it joins).
    { id = "sh164", species = 133, dex = 133, name = "Eevee", level = 38, holder = "none - caged at the RUSTFANG RING's FERNBRAKE CAMP (R5), freed", side = "ring",
      area = "r5", chapter = "I2", gate = "FERNBRAKE CAMP's RING BOSS beaten", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r5" },
    -- legends31: the SHADOW RAID bosses (plus/raid; COLOSSEUM_PLUS.md 19.42m) - APPENDED after the last row (sh164, read right
    -- before writing). CHARIZARD / BLASTOISE / VENUSAUR / BLISSEY: not a Shadow anywhere else (the disc's 48 rows read from the
    -- kit's cache, this roster, legendaries / starters: kit legends21 lua23/roster31.lua). No trainer holds them: a RAID BEACON
    -- calls one (rotating by DAYNIGHT's game day); the raid's MVP may snag it (one snag per save: "shadow.snag_<id>").
    { id = "sh165", species = 6, dex = 6, name = "Charizard", level = 62, holder = "none - a SHADOW RAID boss (the RAID BEACON)", side = "raid",
      area = "raids", chapter = "E12", gate = "the credits", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "raids" },
    { id = "sh166", species = 9, dex = 9, name = "Blastoise", level = 62, holder = "none - a SHADOW RAID boss (the RAID BEACON)", side = "raid",
      area = "raids", chapter = "E12", gate = "the credits", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "raids" },
    { id = "sh167", species = 3, dex = 3, name = "Venusaur", level = 62, holder = "none - a SHADOW RAID boss (the RAID BEACON)", side = "raid",
      area = "raids", chapter = "E12", gate = "the credits", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "raids" },
    { id = "sh168", species = 242, dex = 242, name = "Blissey", level = 64, holder = "none - a SHADOW RAID boss (the RAID BEACON)", side = "raid",
      area = "raids", chapter = "E12", gate = "the credits", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "raids" },
    -- cpmine2: chapter I9 THE BRIGHTVEIN (Cipher's crystal mine under R4; trainers/i9.lua) - APPENDED after the last row (sh168,
    -- read right before writing). PHANPY / MACHOP / ARON / NINCADA / GEODUDE / DUSKULL / KIRLIA / SHUPPET / ANORITH: a Shadow
    -- nowhere else in the + data (tests/colosseum_cpmine2_test.lua); the disc's own rows are checked at run time (ShadowUnique).
    { id = "sh169", species = 231, dex = 231, name = "Phanpy", level = 45, holder = "Surveyor Holt (R16 checkpoint)", side = "cipher",
      area = "r16", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "r16" },
    { id = "sh170", species = 66, dex = 66, name = "Machop", level = 46, holder = "Runner Pik (claim yard)", side = "cipher",
      area = "i9_claim", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh171", species = 382, dex = 304, name = "Aron", level = 46, holder = "Hauler Brisco (B1)", side = "cipher",
      area = "i9_workings", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh172", species = 301, dex = 290, name = "Nincada", level = 47, holder = "Harvester Lisk (B1)", side = "cipher",
      area = "i9_workings", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh173", species = 74, dex = 74, name = "Geodude", level = 47, holder = "Mine guards Tanner & Osk (B1)", side = "cipher",
      area = "i9_workings", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh174", species = 361, dex = 355, name = "Duskull", level = 48, holder = "Harvester Voska (B1 haulage)", side = "cipher",
      area = "i9_haulage", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh175", species = 393, dex = 281, name = "Kirlia", level = 48, holder = "Scientist Aurien (B1 haulage)", side = "cipher",
      area = "i9_haulage", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    -- cpmine3: B2 THE GLOWING GALLERIES / THE FAR GALLERY (plus:i9_galleries, plus:i9_gallery2) - SHUPPET / ANORITH / LILEEP
    { id = "sh176", species = 377, dex = 353, name = "Shuppet", level = 49, holder = "Drill foreman Korvo (B2 galleries)", side = "cipher",
      area = "i9_galleries", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh177", species = 390, dex = 347, name = "Anorith", level = 49, holder = "Crystal cutter Maeve (B2 far gallery)", side = "cipher",
      area = "i9_gallery2", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh178", species = 388, dex = 345, name = "Lileep", level = 48, holder = "Harvester Dunn (B2 galleries)", side = "cipher",
      area = "i9_galleries", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    -- cpsalv2: chapter SV SKYFALL (rebuilding the AERIE; trainers/salv.lua). Ids are positions (coordinator 2026-12-26: the next free
    -- row at the moment of the edit). VIGOROTH / PRIMEAPE are a Shadow nowhere else (tests/colosseum_cpsalv2_test.lua).
    { id = "sh179", species = 365, dex = 288, name = "Vigoroth", level = 46, holder = "Scrapking Judd (the Glass Narrows)", side = "scrappers",
      area = "salv_narrows", chapter = "SV", gate = "Skyfall (the wreck done + disc 1086)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "salv" },
    { id = "sh180", species = 57, dex = 57, name = "Primeape", level = 45, holder = "Cutter Rane (the Long Furrow)", side = "board",
      area = "salv_trench", chapter = "SV", gate = "Skyfall (the wreck done + disc 1086)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "salv" },
    -- cpmine4: THE BRIGHTVEIN's deep levels (B3 THE DROWNED SEAM, B4 THE WORKS, B5 THE HEARTVEIN; trainers/i9.lua) - the next free rows
    -- at the edit. CHINCHOU / KABUTO / DROWZEE / PUPITAR / SLOWKING / SALAMENCE are a Shadow nowhere else (VIBRAVA and METAGROSS, the first picks, are Shadows on the disc: user 2026-12-31, swapped) (tests/colosseum_cpmine4_test.lua).
    { id = "sh181", species = 170, dex = 170, name = "Chinchou", level = 49, holder = "Pump tech Oda (B3 drowned seam)", side = "cipher",
      area = "i9_seam", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh182", species = 140, dex = 140, name = "Kabuto", level = 49, holder = "Pump tech Sall (B3 drowned seam)", side = "cipher",
      area = "i9_seam", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh183", species = 96, dex = 96, name = "Drowzee", level = 50, holder = "Scientist Vell (B4 press hall)", side = "cipher",
      area = "i9_press", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh184", species = 247, dex = 247, name = "Pupitar", level = 51, holder = "Refinery foreman Gramm (B4 cradle hall)", side = "cipher",
      area = "i9_cradles", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh185", species = 199, dex = 199, name = "Slowking", level = 52, holder = "Refiner-admin Cairn (B5 Heartvein)", side = "cipher",
      area = "i9_heart", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    { id = "sh186", species = 397, dex = 373, name = "Salamence", level = 54, holder = "Refiner-admin Cairn (B5 Heartvein, the ace)", side = "cipher",
      area = "i9_heart", chapter = "I9", gate = "the Brightvein (disc 1117)", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "i9" },
    -- rt1: ORRE RADIO on R8 (rooms/rt_f4): EXPLOUD is a Shadow nowhere else
    { id = "sh187", species = 372, dex = 295, name = "Exploud", level = 34, holder = "Major Static (Orre Radio, the control deck)", side = "cipher",
      area = "rt_f4", chapter = "I8", gate = "Realgam's marker", moves = "levelup+shadow", purify = "relic", copies = "per_player", nuz = "rt1" },
  },
}
