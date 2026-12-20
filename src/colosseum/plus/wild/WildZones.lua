-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WILDMON round 2: FIELD-ONLY SPAWN AREAS for the + rooms that have no encounter zone (COLOSSEUM_PLUS.md 33.8;
-- user 2026-12-19: "more Pokemon in the road areas and new areas"). Original design data - no room file is edited.
--
-- A row puts visible wild POKeMON (wild/WildField) into a room from the dex plan's area tables (data/encounters dex_areas /
-- dex_post / dex_evo, by ref; the night table at night). Random encounters are NOT added: these rooms stay walk-quiet,
-- only the POKeMON Wes can see and choose to fight. The spawn areas are circles round the room's own entry points and
-- people (where the floor is known to be walkable), `r` u wide, kept within `h` u of the circle's own floor height:
--   ["plus:<room>"] = { table = "<ns.id>", night = "<ns.id>"?, count = n, r = u?, h = u?, stage = "<disc _bf>"?,
--                       at = { { x, z }, ... }? (extra centres), when = <PlusCond>?, ambient = "cave" | "sea"? }
-- `ambient` alone (no table) = only ambient life (wild/WildRules.AMBIENT). Story-boss rooms and puzzle rooms are left out
-- on purpose (the crowns, the vaults, the cores, the labs, the gyms, the spire's puzzle floors).

return {
  -- MT. BATTLE's summit (E12): the trail and the ridge; the CROWN is the legend's stage (quiet)
  ["plus:e12_trail"] = { table = "dex_areas.mtb_trails_day", night = "dex_areas.mtb_trails_night", count = 3, stage = "D2_valley_1_bf" },
  ["plus:e12_ridge"] = { table = "dex_post.summit_ridge", count = 3, stage = "D2_cloud_1_bf" },
  -- SUNSCAR CALDERA (E4)
  ["plus:e4_rim"] = { table = "dex_post.caldera_vents", count = 3, stage = "D2_magma_1_bf" },
  ["plus:e4_head"] = { table = "dex_post.caldera_vents", count = 2, stage = "D2_magma_1_bf" },
  -- HIGHMESA (E6 / LQ09): the plateau
  ["plus:lq09_mesa"] = { table = "dex_post.highmesa_grass", night = "dex_post.highmesa_night", count = 4, stage = "D2_valley_1_bf" },
  -- STARFALL RANGE (LQ14's yard: the meteor basin)
  ["plus:lq14_yard"] = { table = "dex_post.starfall_day", night = "dex_post.starfall_night", count = 3, stage = "D1_out_bf" },
  -- THE TIME GROVE's heart (LQ15): a few, gentle
  ["plus:lq15_heart"] = { table = "dex_post.timegrove_grove", night = "dex_post.timegrove_night", count = 2, stage = "M3_out_bf" },
  -- RELIC HOLLOW: the circle and its two caves
  ["plus:relic_circle"] = { table = "dex_areas.relic_hollow_day", night = "dex_areas.relic_hollow_night", count = 3, stage = "M3_out_bf" },
  ["plus:i4_echo"] = { table = "dex_areas.relic_hollow_day", night = "dex_areas.relic_hollow_night", count = 2, stage = "M3_cave_1F_1_bf", ambient = "cave" },
  ["plus:i4_stair"] = { table = "dex_areas.relic_hollow_day", night = "dex_areas.relic_hollow_night", count = 2, stage = "M3_cave_1F_1_bf", ambient = "cave" },
  -- the QUARRY TRAIL behind gym 1 (the HM canyon)
  ["plus:hm_lab"] = { table = "dex_areas.quarry_rock", count = 3, stage = "M2_out_bf" },
  -- THE COLD CAVES above Highmesa (LQ11's way in; the vault itself is quiet)
  ["plus:lq11_caves"] = { table = "dex_post.icevault_floor", count = 3, stage = "D2_cloud_1_bf", ambient = "cave" },
  ["plus:lq11_floor"] = { table = "dex_post.icevault_floor", count = 2, stage = "D2_cloud_1_bf" },
  -- the train wreck's flooded hold (R3 stop)
  ["plus:wreck_hold"] = { table = "dex_areas.wreck_day", night = "dex_areas.wreck_night", count = 2, stage = "M2_cave_3F_1_bf" },
  -- the CHOIR CAVE under Hollowmere's outskirts (LQ05's deep cave table)
  ["plus:choir_cave"] = { table = "dex_post.deep_cave", count = 2, stage = "M3_cave_1F_1_bf", ambient = "cave" },
  -- ambient life only
  ["plus:e6_cave"] = { ambient = "cave" },
  ["plus:hm_cave"] = { ambient = "cave" },
}
