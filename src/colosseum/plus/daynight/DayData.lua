-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DAYNIGHT round 1: the SCHEDULES (plain data; DayNight.apply writes them into the loaded content, never into
-- another author's room file). COLOSSEUM_PLUS.md 44.2 - 42.4. All people / pieces are by reference: the rooms' own ids,
-- the asset library's pieces, the disc's character rows by index (`char`).

local M = {}

-- the hours (DayClock conditions)
M.HOURS = {
  shop = { "06:00", "23:00" },      -- a town shop's counter is staffed
  folk = { "06:30", "21:30" },      -- townsfolk out of doors (the rest of the time: home)
  stall = { "05:00", "20:30" },     -- Pyrite's day stalls
  market = { "20:30", "05:00" },    -- Pyrite's NIGHT MARKET
  night = { "20:30", "05:00" },     -- night people (watchman, fisher, stargazer)
  roadDay = { "05:00", "20:30" },   -- a road trainer's day shift
  roadNight = { "20:30", "05:00" }, -- and the night shift on the same spot
}

-- TOWN SHOPS keep hours (the roadside stops' marts never close: drivers come through all night; RIMEHOLD's mart stays open too -
-- the Northreach's only shop, and its counter is POLISH's fullness set, tests/colosseum_polish10_test.lua)
M.SHOPS = {
  { room = "plus:driftwood_mart", npc = "isle_clerk" },
  { room = "plus:phenac_canal_shop", npc = "canal_clerk" },
  { room = "plus:pyrite_market_shop", npc = "junk_clerk" },
  { room = "plus:hollowmere_stores", npc = "mere_clerk" },
}

-- TOWNSFOLK who go home at night (flavour people only: no quest steps hang on them)
M.HOME = {
  ["plus:cinderstep"] = { "pond_kid", "potter_son", "neighbour", "hiker" },
  ["plus:driftwood_town"] = { "isle_folk1", "isle_folk2" },
  ["plus:pyrite_market"] = { "stall_keeper_b", "market_kid" },
  ["plus:phenac_canal"] = { "canal_girl" },
  ["plus:saltwind_cove"] = { "cove_boy", "cove_lady" },
}
-- people with their own day hours
M.DAYHOURS = {
  ["plus:pyrite_market"] = { stall_keeper_a = "stall" },
}

-- NIGHT PEOPLE: on a spot a day person leaves at night (`spot` = that person's id: never a new spot to walk into)
M.NIGHT_NPCS = {
  { room = "plus:pyrite_market", id = "dn_vesna", spot = "stall_keeper_a", char = 25, talk = "dn.talk_vesna", name = "dn.vesna_name", hours = "market", across = 26, -- (talked to across her stall: assets/Counter)
    props = { { piece = "lights.barrel_lantern", dx = 14, dz = 8, scale = 0.7 } } },
  { room = "plus:phenac_canal", id = "dn_lio", spot = "canal_girl", char = 29, talk = "dn.talk_lio", name = "dn.lio_name", hours = "night",
    props = { { piece = "legends.telescope", dx = 12, dz = -6, scale = 0.6, f = 200 } } },
  { room = "plus:cinderstep", id = "dn_odo", spot = "pond_kid", char = 46, talk = "dn.talk_odo", name = "dn.odo_name", hours = "night",
    props = { { piece = "lights.barrel_lantern", dx = 12, dz = 6, scale = 0.7 } } },
  { room = "plus:driftwood_town", id = "dn_maren", spot = "isle_folk2", char = 14, talk = "dn.talk_maren", name = "dn.maren_name", hours = "night",
    props = { { piece = "lights.barrel_lantern_b", dx = -12, dz = 6, scale = 0.7 } } },
  { room = "plus:saltwind_cove", id = "dn_wick", spot = "cove_lady", char = 11, talk = "dn.talk_wick", name = "dn.wick_name", hours = "night",
    props = { { piece = "original3.lantern_post", dx = 14, dz = 0, scale = 0.8 } } },
}

-- ROAD SHIFTS: the road trainer `day` keeps the spot by day; `night` (a dn trainer) holds it at night
M.SHIFTS = {
  { room = "plus:road_r2", day = "r2_rt1", id = "dn_night_owl", trainer = "dn.night_owl", char = 18, name = "dn.night_owl_name" },
  { room = "plus:road_r3", day = "r3_rt2", id = "dn_moth", trainer = "dn.moth_chaser", char = 48, name = "dn.moth_name" },
  { room = "plus:road_r5", day = "r5_rt1", id = "dn_lantern", trainer = "dn.lantern_hiker", char = 33, name = "dn.lantern_name" },
  { room = "plus:road_r8", day = "r8_rt1", id = "dn_celes", trainer = "dn.stargazer", char = 19, name = "dn.celes_name" },
  { room = "plus:road_r9", day = "r9_rt2", id = "dn_rider", trainer = "dn.night_rider", char = 21, name = "dn.rider_name" },
}

-- NIGHT WILD TABLES for the + zones that had one table day and night (the road's own night table: the same land)
M.NIGHT_ZONES = {
  ["plus:oasis_r2"] = { oasis_shore = "road_r2.night" },
  ["plus:i1_trail"] = { i1_trail_wild_s = "road_r2.night", i1_trail_wild_n = "road_r2.night" },
  ["plus:road_r1"] = { relay_spring = "road_r1.dunes_night", sable_ranch_wild = "road_r1.dunes_night" },
  ["plus:road_r2"] = { wash_pool = "road_r2.night", wash_depot_wild = "road_r2.night" },
  ["plus:road_r4"] = { rustgate_wild = "roads.r4_night" },
  ["plus:road_r5"] = { riverbend_wild = "roads.r5_night" },
  ["plus:road_r6"] = { research_wild = "roads.r6_night" },
  ["plus:road_r8"] = { busstop_wild = "roads.r8_night" },
  ["plus:road_r9"] = { scrapyard_wild = "roads.r9_night" },
}

-- DN1 STARLIGHT SURVEY: the STAR SHARDS that glitter at night beside three road stops (road units, beside the stop)
M.SHARDS = {
  { id = "r1", room = "plus:road_r1", x = 330, z = 9230 }, -- csys2: on the open sand north of the relay hut (r3's spot stood among the hut's carts, parcels and generator deck - the generator's slab hid the glint; kit csys2 DNGLOW SCAN)  -- the relay hut (R1)
  { id = "r2", room = "plus:road_r2", x = -700 + 96, z = 8000 }, -- the wash camp (R2)
  { id = "r3", room = "plus:road_r3", x = -760 + 96, z = 7600 }, -- the train wreck (R3)
}

return M
