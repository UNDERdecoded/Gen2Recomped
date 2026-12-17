-- COLOSSEUM+ data manifest (original content only; see PlusContent.lua for the format).
-- Every file listed here returns one record. Disc rooms, characters and items are
-- named by reference and read from the player's own imported disc at run time.
return {
  format = 1,
  files = {
    "text/en/plus.lua",
    "quests/test_ledger.lua",
    "text/en/test_ledger.lua",
    "overlays/M1_out.lua",
    "rooms/test_annex.lua",
    "trainers/test_ledger.lua",
    "encounters/test_ledger.lua",
    "models/models.lua",
    "models/library.lua", -- assets1: the asset library's original models (assets/catalog/original.lua)
    "rooms/model_lab.lua",
    "rooms/road_test.lua",
    -- round 5: the first real road segment (OR-R1) and its stop
    "rooms/road_r1.lua",
    "encounters/road_r1.lua",
    "quests/road_r1.lua",
    "text/en/road_r1.lua",
    -- round 6: the next segment (Phenac -> Pyrite), its camp and the first story road event
    "rooms/road_r2.lua",
    "encounters/road_r2.lua",
    "trainers/road_r2.lua",
    "quests/road_r2.lua",
    "text/en/road_r2.lua",
    -- round 7: the ORRE GYM CIRCUIT's field moves (HMs), the field-move test rooms and GYM 1
    "hm/hms.lua",
    "text/en/hm.lua",
    "quests/hm.lua",
    "encounters/hm.lua",
    "rooms/hm_lab.lua",
    "rooms/hm_cave.lua",
    "gyms/gym1.lua",
    "rooms/gym1_hall.lua",
    "trainers/gym1.lua",
    "quests/gym1.lua",
    "text/en/gym1.lua",
    "overlays/M2_out.lua",
    -- round 7 (user decision 2026-12-16): HMs come from NPC main quests
    "quests/hm_rock_smash.lua",
    "text/en/hm_rock_smash.lua",
    -- round 8: the first OASIS (R2's wash bend, 15.13) with SURF / DIVE, and its underwater spring
    "rooms/oasis_r2.lua",
    "rooms/oasis_r2_deep.lua",
    "encounters/oasis_r2.lua",
    "quests/oasis_r2.lua",
    "text/en/oasis_r2.lua",
    -- round 9: GYM 2 (Outskirt Stand's rail yard, STEEL) and OLD HENNICK's main quest (HM02 STRENGTH)
    "gyms/gym2.lua",
    "rooms/gym2_yard.lua",
    "trainers/gym2.lua",
    "quests/gym2.lua",
    "text/en/gym2.lua",
    "overlays/S1_out.lua",
    "quests/hm_strength.lua",
    "trainers/hm_strength.lua",
    "text/en/hm_strength.lua",
    -- round 9: ROCK CLIMB (the field-move canyon's ledge) and DEFOG (the fog flats)
    "rooms/hm_fog.lua",
    "moves/plus_moves.lua",
    -- round 9: GYM 3 (the Under, GHOST) + TAM's quest (HM03 FLASH); GYM 4 (Phenac, ELECTRIC) + JOSS's quest (HM04 SURF)
    "gyms/gym3.lua",
    "rooms/gym3_hall.lua",
    "trainers/gym3.lua",
    "quests/gym3.lua",
    "text/en/gym3.lua",
    "overlays/M4_out.lua",
    "quests/hm_flash.lua",
    "text/en/hm_flash.lua",
    "gyms/gym4.lua",
    "rooms/gym4_pumps.lua",
    "trainers/gym4.lua",
    "quests/gym4.lua",
    "text/en/gym4.lua",
    "overlays/M1_out_hm_surf.lua",
    "quests/hm_surf.lua",
    "text/en/hm_surf.lua",
    -- ROAD round 1: the full road network (every disc place by road), rivers, oases; shared stop data
    "rooms/road_r4.lua",
    "rooms/road_r5.lua",
    "rooms/road_r6.lua",
    "rooms/road_r8.lua",
    "rooms/road_r9.lua",
    "encounters/roads.lua",
    "trainers/roads.lua",
    "quests/roads.lua",
    "text/en/roads.lua",
    -- assets2: the asset library's round-2 original models, the gym exteriors + town gates (kit buildings in the
    -- disc towns), Phenac's Canal Terrace, Pyrite's Scrap Market, Saltwind Cove (their interiors are generated
    -- from the rooms' `buildings` by assets/Buildings)
    "models/library2.lua",
    "overlays/M2_out_assets2.lua",
    "overlays/S1_out_assets2.lua",
    "overlays/M4_out_assets2.lua",
    "overlays/M1_out_assets2.lua",
    "rooms/phenac_canal.lua",
    "rooms/pyrite_market.lua",
    "rooms/saltwind_cove.lua",
    "quests/towns2.lua",
    "text/en/towns2.lua",
    "encounters/towns2.lua",
    -- dex round 1: every road segment / area gets its own wild tables (COLOSSEUM_PLUS.md 10; DexRoute)
    "encounters/dex_roads.lua", -- dex
    "encounters/dex_areas.lua", -- dex
    "encounters/dex_post.lua", -- dex
    -- dex round 2: the Agate Day-Care in a new Agate section (Agate Hillside), its people, the gate in Agate
    "rooms/agate_daycare.lua", -- dex2
    "overlays/M3_out_dex2.lua", -- dex2
    "quests/daycare.lua", -- dex2
    "text/en/daycare.lua", -- dex2
    "encounters/dex_evo.lua", -- dex2: the evolved-form areas (D-DEX3)
    -- ROAD round 2: roadside outposts / caves / finds / trainers / events, the SEA ROUTE + DRIFTWOOD ISLE
    "encounters/roads2.lua", -- road2
    "trainers/roads2.lua", -- road2
    "quests/roads2.lua", -- road2
    "text/en/roads2.lua", -- road2
    "rooms/driftwood_town.lua", -- road2
    "rooms/r1_hollow.lua", -- road2
    "rooms/r2_grotto.lua", -- road2
    "rooms/r4_wellcave.lua", -- road2
    "rooms/r5_bankcave.lua", -- road2
    "rooms/r6_shaft.lua", -- road2
    "rooms/r8_culvert.lua", -- road2
    "rooms/r9_slot.lua", -- road2
    "rooms/sea_cave.lua", -- road2
    "rooms/sea_s1.lua", -- road2
    -- ROAD round 3: the ONE connected SEABED map under the sea (replaces round 2's sea_reef_deep), world-map biomes,
    -- the round-3 originals (forest / desert / volcanic / underwater models)
    "rooms/sea_s1_deep.lua", -- road3
    "encounters/roads3.lua", -- road3
    "trainers/roads3.lua", -- road3
    "text/en/roads3.lua", -- road3
    "models/library3.lua", -- road3
    -- ROAD round 4: R3 The Dust Road (Outskirt Stand <-> Pyrite), its cave, scripts, lines, trainers
    "rooms/road_r3.lua", "rooms/r3_hollow.lua", "quests/roads4.lua", "text/en/roads4.lua", "trainers/roads4.lua", -- road4
    "encounters/roads7.lua", -- road7: the waterfalls' pools, streams, the lake, R6's meadow (road/RoadFalls)
    "text/en/items.lua", -- items: the + items' lines (plus/items/PlusItems, COLOSSEUM_PLUS.md 18)
    -- COLOSSEUM+ round 11: GYMS 5-8 after the credits (16.16) and their HM main quests (HM05-HM08)
    "gyms/gym5.lua", "rooms/gym5_ember.lua", "trainers/gym5.lua", "quests/gym5.lua", "text/en/gym5.lua", -- plus11
    "quests/hm_rock_climb.lua", "text/en/hm_rock_climb.lua", -- plus11 (plus12: overlays/D2_out_gym5.lua removed - gym 5 moved to CINDERSTEP)
    "gyms/gym6.lua", "rooms/gym6_wind.lua", "trainers/gym6.lua", "quests/gym6.lua", "text/en/gym6.lua", -- plus11
    "overlays/D2_out_gym6.lua", "quests/hm_defog.lua", "text/en/hm_defog.lua", -- plus11
    "gyms/gym7.lua", "rooms/gym7_ice.lua", "trainers/gym7.lua", "quests/gym7.lua", "text/en/gym7.lua", -- plus11
    "quests/hm_dive.lua", "trainers/hm_dive.lua", "text/en/hm_dive.lua", -- plus11
    "gyms/gym8.lua", "rooms/gym8_arena.lua", "trainers/gym8.lua", "quests/gym8.lua", "text/en/gym8.lua", -- plus11
    "rooms/cinderstep.lua", "quests/cinderstep.lua", "text/en/cinderstep.lua", -- plus12: CINDERSTEP, the volcano town (gym 5's new home)
    "rooms/cinder_cave1.lua", "rooms/cinder_cave2.lua", "rooms/cinder_cave3.lua", "rooms/cinder_core.lua", -- plus13: EMBER CAVE (4 rooms) + the INNER VOLCANO
    "encounters/cinder_cave.lua", "trainers/cinder_cave.lua", "text/en/cinder_cave.lua", -- plus13
    -- LEGENDS round 1: LQ01 "Frostvein Hollow" (ARTICUNO, I5) - the Mt. Battle side trail, the Hollow's three ice caverns,
    -- the cold-plant chamber; LQ02 / LQ03 foundations (COLOSSEUM_PLUS.md 8 / 19)
    "text/en/lq01.lua", "quests/lq01.lua", "trainers/lq01.lua", "overlays/D2_out_lq01.lua", -- legends
    "rooms/lq01_trail.lua", "rooms/lq01_ice1.lua", "rooms/lq01_ice2.lua", "rooms/lq01_ice3.lua", "rooms/lq01_chamber.lua", -- legends
    "text/en/lq02.lua", "quests/lq02.lua", "trainers/lq02.lua", "rooms/lq02_mesa.lua", -- legends (LQ02 foundation)
    "text/en/lq03.lua", "quests/lq03.lua", "trainers/lq03.lua", "rooms/lq03_depot.lua", "rooms/lq03_b4.lua", -- legends (LQ03 foundation)
    "overlays/D1_out_gym8.lua", "quests/hm_fly.lua", "text/en/hm_fly.lua", "overlays/M1_out_hm_fly.lua", "overlays/M2_out_hm_fly.lua", "overlays/M3_out_hm_fly.lua", -- plus11
    "text/en/tp.lua", "text/en/g14.lua", -- plus14: the TYPE PUZZLE kit + the gym mechanics' lines (puzzle/*)
    "text/en/legend_keys.lua", "text/en/lq01k.lua", "quests/lq01k.lua", "trainers/lq01k.lua", "overlays/D2_out_lq01k.lua", -- legends r5: the legendary areas' KEYS (plus/legends/LegendKeys)
    "text/en/lq02k.lua", "quests/lq02k.lua", "trainers/lq02k.lua", "text/en/lq03k.lua", "quests/lq03k.lua", "trainers/lq03k.lua", -- legends r5
    "quests/desert.lua", "text/en/desert.lua", "text/en/desert_items.lua", "encounters/desert.lua", "trainers/desert.lua", "rooms/desert_dugout.lua", "rooms/desert_ruin.lua", -- desert: the DEEP DESERT zones + the DUST GOGGLES quest (plus/desert, COLOSSEUM_PLUS.md 15.22)
    "quests/dh1.lua", "text/en/dh1.lua", "text/en/dh1_items.lua", "trainers/dh1.lua", "overlays/M4_out_dischunt1.lua", "rooms/annex_dock.lua", "rooms/annex_slides.lua", "rooms/annex_lab.lua", -- dischunt1: THE GLASS ANNEX + "The Annex Line" (plus/dischunt, COLOSSEUM_PLUS.md 9 #33)
    "quests/ice.lua", "quests/ice_key.lua", "text/en/ice.lua", "text/en/ice_key.lua", "text/en/ice_items.lua", "encounters/ice.lua", "trainers/ice.lua", "trainers/ice_key.lua", "overlays/M3_out_ice.lua", "rooms/ice_road.lua", "rooms/ice_cave1.lua", "rooms/ice_cave2.lua", -- ice: THE NORTHREACH north of Agate (plus/ice, COLOSSEUM_PLUS.md 15.23)
  },
}
