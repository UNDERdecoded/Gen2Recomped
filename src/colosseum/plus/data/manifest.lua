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
    "text/en/str34.lua", -- strength34: the STRENGTH sites' lines (COLOSSEUM_PLUS.md 34)
    "text/en/roadhm1.lua", "encounters/roadhm1.lua", "trainers/roadhm1.lua", -- roadhm1: the roads' HM sites + hidden areas (road/RoadHm1, COLOSSEUM_PLUS.md 41)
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
    "text/en/fixplus1_roads.lua", -- fix-plus 1: R8 before Realgam opens (PlusStoryText)
    "text/en/fixplus1_roads2.lua", -- fix-plus 1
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
    "models/library_l10.lua", -- legends r10: cliff segments / buttresses, the trail box, I6's relay dish + signals rack (make_library_models_l10.py)
    "models/library_mp1.lua", -- modelsplus1: the rebuilt trail box / relay dish / signals rack (make_library_models_mp1.py; swap lines in the MODELS+ report)
    "models/library_mp2.lua", -- modelsplus2: the rebuilt signpost / cinder vent / basalt columns (make_library_models_mp2.py; library3 points at them)
    "models/library_mp3.lua", -- modelsplus3: the rebuilt lamp post / conifer / palms / scrap heap (make_library_models_mp3.py; library / library2 / library3 point at them)
    "models/library_mp4.lua", -- modelsplus4: more of the white-town kit for Hollowmere (stairs, railing, awning, stall, planters, lamps; make_library_models_mp4.py)
    -- rt1: ORRE RADIO on R8 (four floors), the desert hauler, the carved cave mouths
    "models/library_gl1.lua", -- glide1: the four gliders (plus/glide)
    "models/library_eg1.lua", -- eg1: the egg and its shell pieces (plus/egg)
    "models/library_im1.lua", -- im1: insides that match their buildings
    "models/library_uw1.lua", "models/library_oc1.lua", --[[ ocean1 ]] "models/library_fos1.lua", "text/en/fos1.lua", "quests/fos1.lua", "trainers/fos1.lua", "encounters/fos1.lua", "rooms/st_f1.lua", "rooms/st_f2.lua", "rooms/st_f3.lua", "rooms/st_f4.lua", "rooms/st_f5.lua", "rooms/st_f6.lua", "rooms/st_f7.lua", "rooms/fossil_lab.lua", -- fos1: the sandstone fossil tower + the laboratory on R1
    "models/library_da1.lua", "text/en/da1.lua", "quests/da1.lua", "trainers/da1.lua", "encounters/da1.lua", "text/en/da2.lua", "quests/da2.lua", "trainers/da2.lua", "encounters/da2.lua", "text/en/da3.lua", "quests/da3.lua", "trainers/da3.lua", "encounters/da3.lua", "rooms/da_inn1.lua", "rooms/da_inn2.lua", "rooms/da_wind1.lua", "rooms/da_wind2.lua", "rooms/da_salt1.lua", "rooms/da_salt2.lua", "rooms/da_ship1.lua", "rooms/da_ship2.lua", -- da1: the deep desert's hidden places (THE LANTERN REST, THE HOWLING TEMPLE, THE SALT NAVE, THE LONG MERCY)
    "models/library_rt1.lua", "text/en/rt1.lua", "quests/rt1.lua", "trainers/rt1.lua", "rooms/rt_f1.lua", "rooms/rt_f2.lua", "rooms/rt_f3.lua", "rooms/rt_f4.lua",
    "models/library_pola.lua", -- polishA: the road cave mouths (make_library_models_pola.py)
    "models/library_rh2.lua", -- roadhm2: the per-biome hidden cave mouths - snow / moss / salt (make_library_models_rh2.py)
    "models/library_polB.lua", -- polishB: the rail handcar (make_library_models_polB.py)
    "models/library_pole.lua", -- polishE: the station / lab / dome gates' blast shutter (make_library_models_pole.py)
    "models/library_k11.lua", "models/library_k16.lua", --[[ kyogre16: the sea expansion's coast pieces (make_library_models_k16.py) ]] -- kyogre11: ship ladders, keel breach, mast foot for LQ07 / LQ08 (make_library_models_k11.py)
    "models/library_or1.lua", -- offroad1: the roads' off-road land (pylon, dead tree, scrub / rock patches, snow rock / pine, ruin arch, fence posts; make_library_models_or1.py)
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
    "text/en/mapmarks.lua", -- mapmarks1: the + towns' / camps' world-map description lines (town/MapMarks)
    "rooms/cinder_cave1.lua", "rooms/cinder_cave2.lua", "rooms/cinder_cave3.lua", "rooms/cinder_core.lua", -- plus13: EMBER CAVE (4 rooms) + the INNER VOLCANO
    "encounters/cinder_cave.lua", "trainers/cinder_cave.lua", "text/en/cinder_cave.lua", -- plus13
    -- LEGENDS round 1: LQ01 "Frostvein Hollow" (ARTICUNO, I5) - the Mt. Battle side trail, the Hollow's three ice caverns,
    -- the cold-plant chamber; LQ02 / LQ03 foundations (COLOSSEUM_PLUS.md 8 / 19)
    "text/en/lq01.lua", "quests/lq01.lua", "trainers/lq01.lua", "overlays/D2_out_lq01.lua", "overlays/D2_out_polish6.lua", -- legends (+ polish6: the trailhead's rock arch)
    "rooms/lq01_trail.lua", "rooms/lq01_ice1.lua", "rooms/lq01_ice2.lua", "rooms/lq01_ice3.lua", "rooms/lq01_chamber.lua", -- legends
    "text/en/lq02.lua", "quests/lq02.lua", "trainers/lq02.lua", "rooms/lq02_mesa.lua", -- legends (LQ02 foundation)
    "text/en/lq03.lua", "quests/lq03.lua", "trainers/lq03.lua", "rooms/lq03_depot.lua", "rooms/lq03_b4.lua", -- legends (LQ03 foundation)
    "overlays/D1_out_gym8.lua", "quests/hm_fly.lua", "text/en/hm_fly.lua", "overlays/M1_out_hm_fly.lua", "overlays/M2_out_hm_fly.lua", "overlays/M3_out_hm_fly.lua", -- plus11
    "text/en/tp.lua", "text/en/g14.lua", -- plus14: the TYPE PUZZLE kit + the gym mechanics' lines (puzzle/*)
    "text/en/legend_keys.lua", "text/en/lq01k.lua", "quests/lq01k.lua", "trainers/lq01k.lua", "overlays/D2_out_lq01k.lua", -- legends r5: the legendary areas' KEYS (plus/legends/LegendKeys)
    "text/en/lq02k.lua", "quests/lq02k.lua", "trainers/lq02k.lua", "text/en/lq03k.lua", "quests/lq03k.lua", "trainers/lq03k.lua", -- legends r5
    "quests/desert.lua", "text/en/desert.lua", "text/en/desert_items.lua", "encounters/desert.lua", "trainers/desert.lua", "rooms/desert_dugout.lua", "rooms/desert_ruin.lua", -- desert: the DEEP DESERT zones + the DUST GOGGLES quest (plus/desert, COLOSSEUM_PLUS.md 15.22)
    "encounters/weather2.lua", -- weather2: the HEAT / RAIN / HAIL zones' own wild tables (plus/weather/WeatherZones2)
    "quests/dh1.lua", "text/en/dh1.lua", "text/en/dh1_items.lua", "trainers/dh1.lua", "overlays/M4_out_dischunt1.lua", "rooms/annex_dock.lua", "rooms/annex_slides.lua", "rooms/annex_lab.lua", -- dischunt1: THE GLASS ANNEX + "The Annex Line" (plus/dischunt, COLOSSEUM_PLUS.md 9 #33)
    "quests/ice.lua", "quests/ice_key.lua", "text/en/ice.lua", "text/en/ice_key.lua", "text/en/ice_items.lua", "encounters/ice.lua", "trainers/ice.lua", "trainers/ice_key.lua", "overlays/M3_out_ice.lua", "rooms/ice_road.lua", "rooms/ice_cave1.lua", "rooms/ice_cave2.lua", -- ice: THE NORTHREACH north of Agate (plus/ice, COLOSSEUM_PLUS.md 15.23)
    "text/en/i2.lua", "quests/i2.lua", "trainers/i2.lua", "overlays/M1_out_i2.lua", "rooms/i2_intake.lua", "rooms/i2_tunnels.lua", "rooms/i2_cistern.lua", "rooms/i2_oldpump.lua", "rooms/i2_transfer.lua", -- legends r6: chapter I2 THE OLD WATERWORKS (COLOSSEUM_PLUS.md 3 / 9 #4)
    "text/en/sq12.lua", "quests/sq12.lua", "text/en/i2_items.lua", "text/en/sq14.lua", "quests/sq14.lua", "text/en/sq16.lua", "quests/sq16.lua", -- legends r6: I2's side quests SQ12 / SQ14 / SQ16
    "text/en/i3.lua", "quests/i3.lua", "trainers/i3.lua", "overlays/M2_out_i3.lua", "rooms/i3_adit.lua", "rooms/i3_haulage.lua", "rooms/i3_gallery.lua", "rooms/i3_cells.lua", "rooms/i3_lab.lua", -- legends r7: chapter I3 RUSTGATE (COLOSSEUM_PLUS.md 3 / 9 #5)
    "text/en/sq19.lua", "quests/sq19.lua", "text/en/sq20.lua", "quests/sq20.lua", "text/en/sq21.lua", "quests/sq21.lua", "text/en/i3_items.lua", "text/en/sq23.lua", "quests/sq23.lua", -- legends r7: I3's side quests SQ19 / SQ20 / SQ21 / SQ23
    "text/en/i1.lua", "quests/i1.lua", "trainers/i1.lua", "overlays/M1_out_i1.lua", "rooms/i1_trail.lua", "rooms/i1_camp.lua", -- legends r8: chapter I1 DUST TRAIL (COLOSSEUM_PLUS.md 3 / 9 #3)
    "text/en/sq07.lua", "quests/sq07.lua", "text/en/sq08.lua", "quests/sq08.lua", "text/en/sq09.lua", "quests/sq09.lua", "text/en/sq10.lua", "quests/sq10.lua", "trainers/sq10.lua", "text/en/sq11.lua", "quests/sq11.lua", -- legends r8: I1's side quests SQ07-SQ11
    "text/en/i5.lua", "quests/i5.lua", "trainers/i5.lua", "encounters/i5.lua", "overlays/D2_out_i5.lua", "rooms/i5_ridge.lua", "rooms/i5_vista.lua", -- legends r9: chapter I5 VALLEY ECHOES (COLOSSEUM_PLUS.md 3 / 9 #8)
    "text/en/sq30.lua", "quests/sq30.lua", "text/en/sq31.lua", "quests/sq31.lua", "trainers/sq31.lua", "text/en/sq32.lua", "quests/sq32.lua", "text/en/sq33.lua", "quests/sq33.lua", "overlays/M3_out_sq33.lua", -- legends r9: I5's side quests SQ30-SQ33
    "text/en/i6.lua", "text/en/i6_items.lua", "quests/i6.lua", "trainers/i6.lua", "rooms/i6_yard.lua", "rooms/i6_hall.lua", "rooms/i6_vault.lua", "rooms/i6_tower.lua", "rooms/i6_roof.lua", -- legends r10: chapter I6 SIGNAL AT THE MESA (the Watchtower relay station; COLOSSEUM_PLUS.md 3 / 9 #9)
    "text/en/sq34.lua", "quests/sq34.lua", "text/en/sq35.lua", "quests/sq35.lua", "text/en/sq36.lua", "quests/sq36.lua", "text/en/sq37.lua", "quests/sq37.lua", -- legends r10: I6's side quests SQ34-SQ37
    "text/en/i7.lua", "text/en/i7_items.lua", "quests/i7.lua", "trainers/i7.lua", "rooms/i7_platform.lua", "rooms/i7_box.lua", "rooms/i7_shed.lua", "rooms/i7_b4.lua", "rooms/i7_cars.lua", -- legends r11: chapter I7 FREIGHT LINE (the Ironhollow freight platform; COLOSSEUM_PLUS.md 3 / 9 #10)
    "text/en/sq38.lua", "quests/sq38.lua", "text/en/sq39.lua", "quests/sq39.lua", "text/en/sq40.lua", "quests/sq40.lua", "text/en/sq41.lua", "quests/sq41.lua", -- legends r11: I7's side quests SQ38-SQ41
    "text/en/i8.lua", "quests/i8.lua", "trainers/i8.lua", "rooms/i8_oreline.lua", "rooms/i8_vault.lua", "overlays/M2_out_i8.lua", "overlays/M1_out_i8.lua", "overlays/M3_out_i8.lua", "overlays/M4_out_i8.lua", "text/en/sq42.lua", "quests/sq42.lua", "text/en/sq43.lua", "quests/sq43.lua", -- legends13: chapter I8 EVE OF THE TOWER + SQ42 / SQ43 (COLOSSEUM_PLUS.md 3.4 I8)
    "models/library_l14.lua", "text/en/e8.lua", "text/en/e8_items.lua", "quests/e8.lua", "trainers/e8.lua", "rooms/e8_grounds.lua", "rooms/e8_trail.lua", "rooms/e8_basin.lua", "rooms/e8_scar.lua", "text/en/lq13.lua", "quests/lq13.lua", "trainers/lq13.lua", "rooms/lq13_dome.lua", "text/en/sq66.lua", "quests/sq66.lua", "text/en/sq67.lua", "quests/sq67.lua", -- legends14: chapter E8 STAR WATCH (the MESA OBSERVATORY, the STAR TRAIL, STARFALL BASIN, THE SCAR; LQ13's key quest: the STAR CHART) + LQ13 THE WISHING NIGHT (the GREAT DOME, VESK, Shadow JIRACHI) + SQ66 / SQ67 (COLOSSEUM_PLUS.md 3.5 E8 / 8 / 9 #9 #18)
    "text/en/lq15k.lua", "text/en/lq15.lua", "text/en/lq15_items.lua", "quests/lq15k.lua", "quests/lq15.lua", "trainers/lq15k.lua", "trainers/lq15.lua", "rooms/lq15_grove.lua", "rooms/lq15_heart.lua", -- legends15: LQ15 THE GROVE HUNT (CELEBI) - the key quest "The Ring of Hours" (KEEPER LIORA, the HOURS KEY, on the SHIFTING HALL) + the TIME GROVE and the GROVE'S HEART (FENN, Shadow CELEBI) (COLOSSEUM_PLUS.md 3.5 E9 / 8 / 9 #19)
    "text/en/e10.lua", "quests/e10.lua", "trainers/e10.lua", "rooms/e10_valley.lua", -- legends16: chapter E10 ECHOES OF ORRE begun - CELEBI's departure from the GROVE'S HEART, ERA 1 THE GREEN AGE valley (the caretakers, the drowned grove, the three rises) (COLOSSEUM_PLUS.md 3.6)
    "models/library_l17.lua", "rooms/e10_ranch.lua", "rooms/e10_ridge.lua", "text/en/sq58.lua", "quests/sq58.lua", "text/en/sq59.lua", "quests/sq59.lua", "text/en/sq60.lua", "quests/sq60.lua", -- legends17: E10 finished - the stone + the first purification (SQ58), SQ60's seeds, ERA 2 THE FOUNDING (the oasis / Phenac's first pump / the ranch / Pyrite's first shaft; SQ59), ERA 3 the ridge (COLOSSEUM_PLUS.md 3.6)
    "text/en/e11.lua", "quests/e11.lua", "trainers/e11.lua", "rooms/e11_stair.lua", "rooms/e11_archive.lua", "rooms/e11_deep.lua", -- legends18: chapter E11 THE DEEPEST LIGHT (the lower Relic Depths: the ROOT STAIR, the LIGHT ARCHIVE, the DEEPEST LIGHT; Shadows sh146-148; COLOSSEUM_PLUS.md 3.5)
    "models/library_l19.lua", "text/en/sq68.lua", "quests/sq68.lua", "trainers/sq68.lua", "rooms/es_steppe.lua", "text/en/sq69.lua", "quests/sq69.lua", "trainers/sq69.lua", "rooms/bv_basin.lua", "text/en/sq70.lua", "quests/sq70.lua", "trainers/sq70.lua", "rooms/ds_rift.lua", -- legends19: the planned DEX r2 areas - EMBER STEPPE (SQ68), BLOOMVALE BASIN (SQ69), DRAGONSPINE RIFT (SQ70) (COLOSSEUM_PLUS.md 9 #29 #30 #32)
    "text/en/e16w.lua", -- legends20: E16 ORRE SURVEY's wild-region sites (legends/E16Wilds, from umbral/E16Link)
    "models/library_l21.lua", "text/en/mqh.lua", "trainers/mqh.lua", "quests/mqh.lua", "rooms/bw_yard.lua", "rooms/bw_hall.lua", "rooms/bw_records.lua", "rooms/bw_nursery.lua", "rooms/bw_lamp.lua", -- legends21: MQH SHADOW FROM THE SHELL - THE BROOD WORKS (COLOSSEUM_PLUS.md 9 #28, 10.6a)
    "text/en/sq17.lua", "quests/sq17.lua", "rooms/i3_sump.lua", "rooms/i3_shaft.lua", -- legends22: SQ17 MINER'S LAMENT - the RUSTGATE MINE's rooms 6-7 (COLOSSEUM_PLUS.md 9 #5)
    "text/en/sq15.lua", "trainers/sq15.lua", "quests/sq15.lua", "rooms/sq15_wing.lua", "overlays/M1_stadium_1F_sq15.lua", -- legends23: SQ15 EXHIBITION NIGHT - PHENAC STADIUM's side wing (COLOSSEUM_PLUS.md 4 / 9 #4)
    "text/en/sq18.lua", "text/en/sq18_items.lua", "quests/sq18.lua", "rooms/sq18_line.lua", -- legends25: SQ18 CART TIME TRIAL - the RUSTGATE MINE's OLD ORE LINE (COLOSSEUM_PLUS.md 4)
    "text/en/sq22.lua", "trainers/sq22.lua", "quests/sq22.lua", "rooms/sq22_alleys.lua", -- legends26: SQ22 ALLEY RUMBLE - PYRITE's BACK ALLEYS (COLOSSEUM_PLUS.md 3.4 I3 / 4)
    "text/en/sq13.lua", "quests/sq13.lua", -- legends28: SQ13 ILKA's BROTHER - the first IN-FIELD TRADE (plus/trade/FieldTrade; COLOSSEUM_PLUS.md 4 / 19.42j)
    "text/en/bt.lua", "trainers/bt.lua", "quests/bt.lua", "rooms/bt_lobby.lua", "rooms/bt_arena.lua", "text/en/elite.lua", "trainers/elite.lua", "quests/elite.lua", "overlays/D4_out_elite.lua", -- legends29: THE ORRE BATTLE HALL (Cinderstep) + THE REALGAM ELITE (COLOSSEUM_PLUS.md 19.42k)
    "text/en/research.lua", "quests/research.lua", "encounters/research.lua", -- legends30: FIELD RESEARCH (Cinderstep camp; COLOSSEUM_PLUS.md 19.42l)
    "models/library_l31.lua", -- legends31: the research camp's refractor + wall tent (make_library_models_l31.py)
    "text/en/raid.lua", "quests/raid.lua", -- legends31: SHADOW RAIDS - the RAID BEACON (Cinderstep; plus/raid; COLOSSEUM_PLUS.md 19.42m)
    "text/en/i4.lua", "quests/i4.lua", "trainers/i4.lua", "encounters/i4.lua", "overlays/M3_shrine_1F_i4.lua", "overlays/M3_out_i4.lua", "rooms/i4_stair.lua", "rooms/i4_roots.lua", "rooms/i4_echo.lua", "rooms/relic_circle.lua", "text/en/sq24.lua", "quests/sq24.lua", "text/en/sq26.lua", "quests/sq26.lua", "text/en/sq27.lua", "quests/sq27.lua", "text/en/sq28.lua", "quests/sq28.lua", "text/en/sq57.lua", "quests/sq57.lua", -- light2: chapter I4 THE FIRST GLOW (Relic Hollow + the Relic Circle; COLOSSEUM_PLUS.md 3 / 7 / 9 #7) and SQ24 / SQ26 / SQ27 / SQ28 / SQ57
    "text/en/sq25.lua", "text/en/sq25_daycare.lua", "quests/sq25.lua", "text/en/sq29.lua", "text/en/sq29_items.lua", "quests/sq29.lua", "text/en/lboard.lua", "quests/lboard.lua", -- light3: I4's SQ25 / SQ29 and the elders' board's LIGHT REQUESTS (COLOSSEUM_PLUS.md 4 / 6 / 7)
    "text/en/e9.lua", "quests/e9.lua", "trainers/e9.lua", "overlays/M3_shrine_1F_e9.lua", "rooms/e9_well.lua", "rooms/e9_beams.lua", "rooms/e9_shift.lua", -- light4: chapter E9 RELIC DEPTHS, the upper Depths (COLOSSEUM_PLUS.md 3.5 / 7.12)
    "text/en/e17.lua", "quests/e17.lua", "trainers/e17.lua", "overlays/D1_out_e17.lua", "rooms/e17_intake.lua", "rooms/e17_tanks.lua", "rooms/e17_pumps.lua", -- umbral1: chapter E17 THE UMBRAL WORKS, floor B1 (COLOSSEUM_PLUS.md 21, plus/umbral)
    "text/en/e17_items.lua", "rooms/e17_ward.lua", "rooms/e17_galleries.lua", "rooms/e17_control.lua", -- umbral2: E17 floor B2 (tube ward, settling galleries, control room) + the UMBRAL LENS
    "rooms/e17_core.lua", "rooms/e17_chamber.lua", "text/en/sq61.lua", "quests/sq61.lua", "text/en/sq62.lua", "quests/sq62.lua", "text/en/sq63.lua", "quests/sq63.lua", "overlays/M3_shrine_1F_e17.lua", -- umbral3: E17 floor B3 (containment core, director's chamber) + SQ61-SQ63
    "text/en/lq14k.lua", "text/en/lq14.lua", "text/en/lq14_items.lua", "quests/lq14k.lua", "quests/lq14.lua", "trainers/lq14k.lua", "trainers/lq14.lua", "rooms/lq14_yard.lua", "rooms/lq14_lobby.lua", "rooms/lq14_fuel.lua", "rooms/lq14_control.lua", "rooms/lq14_cockpit.lua", "rooms/lq14_dock.lua", "rooms/lq14_drift.lua", -- deoxys1: LQ14 THE FALLEN STAR redesigned - the STARFALL RANGE takeover (key quest lq14k), the SKYLARK II launch, the HALO PLATFORM (COLOSSEUM_PLUS.md 8 / 22, plus/space)
    "rooms/lq14_spine.lua", "rooms/lq14_lander.lua", "rooms/lq14_moon.lua", "rooms/lq14_lab0.lua", "rooms/lq14_lab1.lua", "rooms/lq14_lab2.lua", "rooms/lq14_lab3.lua", -- deoxys2: LQ14 round 2 - the spine, the lander bay, MARE ORRIS (the moon), the SELENE DEEP LAB (dome, B1, B2, B3: MARRICK + SHADOW DEOXYS) (COLOSSEUM_PLUS.md 24, plus/space)
    "text/en/p1.lua", "quests/p1.lua", "trainers/p1.lua", "rooms/p1_hall.lua", "rooms/p1_snag.lua", "rooms/p1_lounge.lua", "rooms/p1_yard.lua", "rooms/p1_canyon.lua", "text/en/sq01.lua", "quests/sq01.lua", "text/en/sq02.lua", "quests/sq02.lua", -- plus17: the PROLOGUE P1 LAST JOB (the Snagem hideout before the opening; COLOSSEUM_PLUS.md 3.4 / 9 #1) + SQ01 / SQ02 -- plus18: P1 on the opening's intact rooms (p1_hall / p1_snag new, p1_bunks gone)
    "text/en/e1.lua", "quests/e1.lua", "text/en/e2.lua", "quests/e2.lua", "trainers/e2.lua", "overlays/S1_out_e2.lua", "overlays/M2_out_e2.lua", "overlays/M2_out_e2c5.lua", "overlays/D1_out_e2.lua", "rooms/e2_cellar.lua", "rooms/e2_coldstore.lua", "rooms/e2_rootcellar.lua", "rooms/e2_quarry.lua", "rooms/e2_pumproom.lua", "rooms/e2_depot.lua", "rooms/e2_shack.lua", "rooms/e2_pit.lua", -- postgame1: chapters E1 AFTER THE TOWER + E2 RECOVERY SQUAD (COLOSSEUM_PLUS.md 3.5, plus/postgame)
    "text/en/e3.lua", "quests/e3.lua", "trainers/e3.lua", "overlays/S2_out_2_e3.lua", "rooms/e3_hall.lua", "rooms/e3_office.lua", "rooms/e3_vault.lua", "rooms/e3_dig.lua", "rooms/e3_chute.lua", "text/en/sq48.lua", "quests/sq48.lua", "text/en/sq49.lua", "quests/sq49.lua", "trainers/sq49.lua", -- postgame2: chapter E3 SNAGEM REGROUPS (COLOSSEUM_PLUS.md 3.5, plus/postgame) + SQ48 / SQ49
    "text/en/e16.lua", "text/en/sq54.lua", "text/en/e16_items.lua", "quests/e16.lua", "quests/sq54.lua", "overlays/M1_out_e16.lua", "overlays/M2_out_e16.lua", "overlays/M3_out_e16.lua", "overlays/S1_out_e16.lua", "overlays/M4_out_e16.lua", "overlays/D2_out_e16.lua", "overlays/D1_out_e16.lua", "overlays/D4_out_e16.lua", -- postgame6: chapter E16 ORRE SURVEY + SQ54 (LINDE, the SURVEY BOARD, a benchmark + panorama in each town; umbral/E16Survey)
    "text/en/e15.lua", "quests/e15.lua", -- postgame5: chapter E15 FORESHADOW (the Isles lighthouse: NESSA, the telescope, joined by umbral/E15Link)
    "text/en/e12.lua", "quests/e12.lua", "trainers/e12.lua", "text/en/lq16.lua", "quests/lq16.lua", "trainers/lq16.lua", "overlays/D4_out_e12.lua", "overlays/D2_out_e12.lua", "rooms/e12_trail.lua", "rooms/e12_ridge.lua", "rooms/e12_crown.lua", -- postgame4: chapter E12 SUMMIT AND CUPS + LQ16 ASHES ON THE SUMMIT (COLOSSEUM_PLUS.md 3.5 / 8 / 9 #23, plus/umbral/E12Link)
    "text/en/e4.lua", "quests/e4.lua", "trainers/e4.lua", "overlays/M1_out_e4.lua", "overlays/M2_out_e4.lua", "overlays/M3_out_e4.lua", "rooms/e4_rim.lua", "rooms/e4_flats.lua", "rooms/e4_head.lua", -- postgame3: chapter E4 THE DRY SEASON - the town wells, the SUNSCAR CALDERA's surface (COLOSSEUM_PLUS.md 3.5 / 9 #13, plus/umbral/E4Link)
    "text/en/sq44.lua", "quests/sq44.lua", "overlays/M1_out_sq44.lua", "text/en/sq45.lua", "quests/sq45.lua", "trainers/sq45.lua", "overlays/D4_out_sq45.lua", "text/en/sq46.lua", "quests/sq46.lua", "trainers/sq46.lua", "text/en/sq47.lua", "quests/sq47.lua", -- postgame2: E1 / E2 side quests SQ44-SQ47 (COLOSSEUM_PLUS.md 4)
    "text/en/p2.lua", "quests/p2.lua", "trainers/p2.lua", "encounters/p2.lua", "overlays/S1_out_p2.lua", "text/en/sq03.lua", "quests/sq03.lua", "text/en/sq04.lua", "quests/sq04.lua", "text/en/sq05.lua", "quests/sq05.lua", "text/en/sq06.lua", "quests/sq06.lua", -- plus17: chapter P2 THE LONG ROAD (R1: the Sable Drift, the relay hut, Sable Ranch; prologue/P2Road) + SQ03-SQ06
    "text/en/lq04k.lua", "quests/lq04k.lua", "trainers/lq04k.lua", "text/en/lq04.lua", "text/en/lq04_items.lua", "quests/lq04.lua", "trainers/lq04.lua", "rooms/lq04_rift.lua", "rooms/lq04_sluices.lua", "rooms/lq04_glass.lua", "rooms/lq04_lab.lua", -- groudon1: LQ04 THE DRY SEASON - the FURNACE KEY quest, the deep lava cavern under the INNER VOLCANO and the MAGMA LAB's first room (COLOSSEUM_PLUS.md 22, plus/lava)
    "text/en/lq04b.lua", "rooms/lq04_rig.lua", "rooms/lq04_span.lua", "rooms/lq04_core.lua", "text/en/sq50.lua", "quests/sq50.lua", "text/en/sq51.lua", "quests/sq51.lua", "text/en/sq52.lua", "quests/sq52.lua", -- groudon2: LQ04 round 2 - the containment hall, the collapsing span, the converter core, KESSIT; SQ50-SQ52 (COLOSSEUM_PLUS.md 26.5)
    "text/en/lq12k.lua", "quests/lq12k.lua", "trainers/lq12k.lua", "overlays/M2_out_lq12.lua", "text/en/lq12.lua", "text/en/lq12_items.lua", "quests/lq12.lua", "trainers/lq12.lua", "rooms/lq12_upper.lua", "rooms/lq12_magnet.lua", "rooms/lq12_lasers.lua", "rooms/lq12_vault.lua", "rooms/lq12_chamber.lua", -- registeel1: LQ12 THE DEEP LAB - the WINDING KEY quest (Pyrite's old shaft), RUSTGATE's LEVEL FOUR: the upper floor, the magnet gallery, the laser hall, the weight vault, VOSSLER's test chamber (COLOSSEUM_PLUS.md 28, plus/deeplab)
    "text/en/lq05.lua", "text/en/lq05k.lua", "quests/lq05.lua", "quests/lq05k.lua", "trainers/lq05.lua", "rooms/lq05_shelf.lua", "rooms/lq05_trench.lua", "rooms/lq05_grotto.lua", "rooms/hollowmere.lua", "text/en/hollowmere.lua", "quests/hollowmere.lua", "text/en/sq64.lua", "quests/sq64.lua", "text/en/sq65.lua", "quests/sq65.lua", "text/en/lq05_items.lua", "trainers/lq05k.lua", "rooms/lq05_airlock.lua", "rooms/lq05_ballast.lua", "rooms/lq05_spine.lua", "rooms/lq05_cage.lua", -- kyogre2: the TIDE KEY, VASK, the PRESSURE DOME (airlock, ballast hall, pump spine, cage hall); kyogre1: LQ05 THE TIDE CAVE - the deep under the Gull Trench (Kelp Steps, Blackwater Trench, Mere Tunnel) + HOLLOWMERE, the crater city; LQ05's key quest start, SQ64 / SQ65
    "rooms/mere_shrine.lua", "quests/mere_shrine.lua", "text/en/mere_shrine.lua", -- kyogre3: the TIDE SHRINE inside (HOLLOWMERE island tower)
    "text/en/choir.lua", "trainers/choir.lua", "quests/choir.lua", "rooms/choir_cave.lua", "rooms/choir_heart.lua", -- kyogre3: MAIN "The Drowned Choir" (the cave behind HOLLOWMERE's north fall)
    "text/en/e5.lua", "trainers/e5.lua", "quests/e5.lua", "rooms/saltwind_isles.lua", "rooms/saltwind_light.lua", "text/en/sq53.lua", "quests/sq53.lua", -- kyogre6: E5 SALTWIND "The Net Raiders" + SQ53
    "text/en/lq06.lua", "trainers/lq06.lua", "quests/lq06.lua", -- kyogre7: LQ06 "Nets over the Isles" (Latias)
    "text/en/lq07.lua", "trainers/lq07.lua", "quests/lq07.lua", "rooms/wreck_deck.lua", "rooms/wreck_hold.lua", "rooms/wreck_cabin.lua", -- kyogre8: LQ07 "The Wreck Reef" (Latios)
    "text/en/lq08.lua", "trainers/lq08.lua", "quests/lq08.lua", "encounters/whirl.lua", "rooms/whirl_shoals.lua", "rooms/whirl_grotto.lua", "rooms/whirl_cave.lua", "rooms/morrow_hold.lua", -- kyogre9: LQ08 "Silver in the Storm" (LUGIA)
    "text/en/lq06k_items.lua", "text/en/lq06k.lua", "trainers/lq06k.lua", "quests/lq06k.lua", "text/en/lq07k.lua", "trainers/lq07k.lua", "quests/lq07k.lua", "text/en/lq08k.lua", "trainers/lq08k.lua", "quests/lq08k.lua", "text/en/lq10k.lua", "trainers/lq10k.lua", "quests/lq10k.lua", "text/en/lq16k.lua", "trainers/lq16k.lua", "quests/lq16k.lua", --[[ kyogre14: LQ10 "The Keystone", LQ16 "The Crown Stair" ]] "encounters/isles15.lua", "text/en/sea15.lua", "trainers/sea15.lua", "quests/sea15.lua", --[[ kyogre15: the sea expansion "Charted Waters" ]] -- kyogre12: the sea line's KEY QUESTS - LQ06 "The Boom Key", LQ07 "The Boarding Line", LQ08 "The Storm Glass" (COLOSSEUM_PLUS.md 8 keys)
    "text/en/tw.lua", "trainers/tw.lua", "quests/tw.lua", "quests/tw_shells.lua", "rooms/tidewrack_atoll.lua", "rooms/tidewrack_cave.lua", -- kyogre10: TIDEWRACK ATOLL
    "text/en/lq09k.lua", "quests/lq09k.lua", "trainers/lq09k.lua", "overlays/D1_out_lq09.lua", "text/en/lq09.lua", "text/en/lq09_items.lua", "quests/lq09.lua", "trainers/lq09.lua", "rooms/lq09_mesa.lua", "rooms/lq09_root.lua", "rooms/lq09_well.lua", "rooms/lq09_gale.lua", "rooms/lq09_veil.lua", "rooms/lq09_dock.lua", "rooms/lq09_crown.lua", -- rayquaza1: LQ09 TETHERED SKY - the SKY CHART key quest (the HIGHMESA TRAIL by the WIND ARENA), HIGHMESA, the SPIRE: root hall, updraft well, gale bridges, veiled stair, sky dock, the crown (COLOSSEUM_PLUS.md 31, plus/spire)
    "text/en/e6.lua", "quests/e6.lua", "trainers/e6.lua", "overlays/D1_out_e6.lua", "rooms/e6_camp.lua", "rooms/e6_cave.lua", -- rayquaza2: chapter E6 HIGHMESA "The Elders' Trials" (the NOMADS' WAY, the WINDWARD CAMP, the SINGING CAVE; COLOSSEUM_PLUS.md 31.6, plus/spire/HighmesaRules)
    "text/en/e7.lua", "quests/e7.lua", "text/en/lq11.lua", "quests/lq11.lua", "trainers/lq11.lua", "rooms/lq11_caves.lua", "rooms/lq11_floor.lua", "rooms/lq11_vault.lua", -- rayquaza3: chapter E7 THE GOLEM VAULTS + LQ11 THE ICE VAULT (REGICE; the COLD CAVES, the RIME FLOOR, the vault; COLOSSEUM_PLUS.md 31.10, plus/spire/VaultRules)
    "text/en/lq10.lua", "quests/lq10.lua", "trainers/lq10.lua", "rooms/lq10_hall.lua", "rooms/lq10_quarry.lua", "rooms/lq10_vault.lua", -- rayquaza4: LQ10 THE ROCK VAULT (REGIROCK; the STONE STAIR, the BOULDER GALLERY, the vault; COLOSSEUM_PLUS.md 31.12)
    "text/en/e13.lua", "text/en/e13_items.lua", "text/en/lq17.lua", "quests/e13.lua", "quests/lq17.lua", "trainers/e13.lua", "trainers/lq17.lua", "rooms/e13_flats.lua", "rooms/e13_hold.lua", "rooms/e13_engine.lua", "rooms/e13_deck.lua", "rooms/e13_keepers.lua", "rooms/e13_vault.lua", "models/library_r6.lua", -- rayquaza5 (+ rayquaza6: the crawler kit, library_r6): E13 THE COLLECTOR + LQ17 MEW (the sand-crawler; COLOSSEUM_PLUS.md 31.14)
    "text/en/e14.lua", "text/en/e14_items.lua", "text/en/lq18.lua", "quests/e14.lua", "quests/lq18.lua", "trainers/e14.lua", "trainers/lq18.lua", "rooms/e14_flats.lua", "rooms/e14_gate.lua", "rooms/e14_mirrors.lua", "rooms/e14_echo.lua", "rooms/e14_prism.lua", "rooms/e14_heart.lua", "models/library_r7.lua", -- rayquaza7: E14 THE GLASS LABYRINTH + LQ18 MEWTWO (the glass kit; COLOSSEUM_PLUS.md 31.18)
    "models/library_pg7.lua", "text/en/sq55.lua", "text/en/sq55_items.lua", "text/en/sq56.lua", "quests/sq55.lua", "quests/sq56.lua", "trainers/sq56.lua", "rooms/sq56_wash.lua", -- postgame7: E14's side quests SQ55 GLASS SHARDS + SQ56 HUNTER'S BOUNTY (THE SCORCH WASH; joined by umbral/E14Side + the quests' roomAdds)
    "models/library_pg10.lua", "models/library_pg13.lua", "text/en/r13.lua", "trainers/r13.lua", "quests/r13.lua", "rooms/road_r13.lua", "text/en/r7.lua", "trainers/r7.lua", "quests/r7.lua", "rooms/road_r7.lua", -- postgame10: R13 THE STAR TRAIL (E8's road segment; joined by umbral/R13Road + the quest's roadMark / roomAdds); postgame13: R7 THE RAIL LINE (the same way)
    "models/library_pg15.lua", "models/library_pg16.lua", "models/library_pg17.lua", "text/en/crawl16.lua", "quests/crawl16.lua", "text/en/r10.lua", "trainers/r10.lua", "quests/r10.lua", "rooms/road_r10.lua", "text/en/r11.lua", "trainers/r11.lua", "quests/r11.lua", "rooms/road_r11.lua", "text/en/r12.lua", "trainers/r12.lua", "quests/r12.lua", "rooms/road_r12.lua", "text/en/r14.lua", "trainers/r14.lua", "quests/r14.lua", "rooms/road_r14.lua", -- postgame15: R10 THE CALDERA ROAD (Mt. Battle -> the SUNSCAR CALDERA's rim), R11 THE COAST ROAD (Phenac -> SALTWIND COVE's west gate), R12 THE HIGHMESA CLIMB (Agate -> the WINDWARD CAMP's east gate), R14 THE GLASS FLATS (R1's deep desert -> the labyrinth flats); joined by umbral/R13Road + the quests' roadMark / roomAdds
    "models/library_cpol2.lua", -- cpol2: polish 2 originals (quarry spur / collapse, sunk skiff, reef spine; make_library_models_cpol2.py)
    "models/library_cpol4.lua", -- cpol4: polish 4 originals (the isles' timber cliff stairs, the net shed; make_library_models_cpol4.py)
    "models/library_snow1.lua", -- snow1: ORIGINAL BATTLE STAGES - the Northreach snowfield (the ice road) and the Sable Flats (R1); plus/stage/PlusStage, make_library_models_snow1.py
    "models/library_rb2.lua", -- railbike2: the passenger car rebuilt from original bays, the scenery outside, the train (COLOSSEUM_PLUS.md 42.5)
    "models/library_rb1.lua", "text/en/rail.lua", "text/en/bike.lua", "text/en/railbike_items.lua", "trainers/rail.lua", "quests/rail.lua", "quests/bike.lua", "quests/bike2.lua", "rooms/rail_car.lua", "overlays/M2_out_rail.lua", "overlays/M1_out_rail.lua", "overlays/S1_out_rail.lua", "overlays/M3_out_rail.lua", -- railbike1: THE ORRE RAIL LINE (stations, the passenger car, the CIPHER hijack) + BIKE TUNING (TALLY's workshop, the DIRT TRACK yards, time trials; plus/railbike, COLOSSEUM_PLUS.md 42)
    "models/library_ob2.lua", -- build2: ORRE OUTPOSTS' tools (4 kinds x 6 tiers) and gem / star veins (make_library_models_ob2.py, plus/outpost)
    "models/library_ob3.lua", -- build3: ORRE OUTPOSTS' editor kit + the nodes' new looks (make_library_models_ob3.py, plus/outpost)
    "models/library_cpdoor1.lua", -- cpdoor1: sliding door leaves (steel, League bronze) for the + buildings' doors (make_library_models_cpdoor1.py, polish/DoorHall)
    "models/library_ob4.lua", -- build4: ORRE OUTPOSTS' animated door (frame + hinged leaf; make_library_models_ob4.py, plus/outpost)
    "models/library_ob1.lua", -- build1: ORRE OUTPOSTS' original pieces (nodes, buildables, machines, power; make_library_models_ob1.py, plus/outpost)
    "models/library_b13.lua", -- build13: ORRE OUTPOSTS' house kits and yard / town pieces (make_library_models_b13.py, plus/outpost)
    "models/library_b17.lua", -- build17: ORRE OUTPOSTS' new route resource nodes (boulder, rich seam, coal, gravel, cactus, log, driftwood, quartz, scrap; make_library_models_b17.py, plus/outpost)
    "models/library_b14.lua", -- build14: ORRE OUTPOSTS' warp door frame, the rooms behind doors, the interior void (make_library_models_b14.py, plus/outpost)
    "text/en/dn.lua", "quests/dn.lua", "trainers/dn.lua", "text/en/dnraid.lua", "quests/dnraid.lua", "trainers/dnraid.lua", "overlays/M1_out_dn.lua", "overlays/M1_shop_1F_dn.lua", "overlays/M3_out_dn.lua", "overlays/M3_shop_1F_dn.lua", "overlays/S1_out_dn.lua", "overlays/S1_shop_1F_dn.lua", -- daynight1: DAY / NIGHT life - night people, DN1 STARLIGHT SURVEY, night trainers, CIPHER RAIDS (plus/daynight, COLOSSEUM_PLUS.md 44)
    "models/library_j1.lua", "text/en/jump1.lua", "text/en/jump1_items.lua", "quests/jump1.lua", "trainers/jump1.lua", -- jump1: WES's JUMP - the TRAIL BOOTS (quest jump1), the road jump sites and the two jump rooms (plus/jump, COLOSSEUM_PLUS.md 46)
    "models/library_sm1.lua", "text/en/summon.lua", "quests/summon.lua", -- summon1 (summon2: quests/summon.lua = the roadside altars' script): THE SUMMONING SIGNAL - tomes, the signal (an outpost buildable), summon battles, special eggs (plus/summon)
    "models/library_ranger2.lua", "text/en/ranger1.lua", "text/en/ranger_rs1.lua", "trainers/ranger_rs1.lua", "quests/ranger_rs1.lua", "text/en/ranger_rs2.lua", "trainers/ranger_rs2.lua", "quests/ranger_rs2.lua", -- ranger1: RANGER SPOTS 1-2 + the RANGER CALLS SMASH / HAUL (plus/ranger, COLOSSEUM_PLUS.md 49); ranger2: the flare case model
    "text/en/ranger3.lua", "text/en/ranger_rs3.lua", "trainers/ranger_rs3.lua", "quests/ranger_rs3.lua", "text/en/ranger_rs4.lua", "trainers/ranger_rs4.lua", "quests/ranger_rs4.lua", -- ranger3: RANGER SPOTS 3-4 + the calls LIGHT / SPARK / FERRY / FREEZE, the relay / jet obstacles (plus/ranger, COLOSSEUM_PLUS.md 49.8)
    "text/en/ranger4.lua", "text/en/ranger_rs5.lua", "trainers/ranger_rs5.lua", "quests/ranger_rs5.lua", "text/en/ranger_rs6.lua", "trainers/ranger_rs6.lua", "quests/ranger_rs6.lua", "text/en/ranger_rs7.lua", "trainers/ranger_rs7.lua", "quests/ranger_rs7.lua", "text/en/ranger_rs8.lua", "trainers/ranger_rs8.lua", "quests/ranger_rs8.lua", -- ranger4: RANGER SPOTS 5-8 + the calls CLIMB / BURN / GUST / DIVE / SOAR, the bramble obstacle, the RANGER CREST (plus/ranger, COLOSSEUM_PLUS.md 49.9)
    "models/library_camp1.lua", "text/en/camp1.lua", "trainers/camp1.lua", "quests/camp1.lua", -- camp1: ENEMY CAMPS - the RUSTFANG RING's poacher camps on the roads, their captives and cages (plus/enemycamp, COLOSSEUM_PLUS.md 47)
    "text/en/league.lua", "trainers/league.lua", "encounters/league.lua", "quests/league.lua", "rooms/vr_gate.lua", "rooms/vr_gallery.lua", "rooms/vr_deep.lua", "rooms/vr_lake.lua", "rooms/vr_sunken.lua", "rooms/vr_spring.lua", "models/library_league3.lua", --[[ league3: VR 4-6 + the shoring models ]] "rooms/vr_exit.lua", "rooms/league_plaza.lua", "rooms/league_lobby.lua", "rooms/league_hall1.lua", "models/library_league4.lua", --[[ league4: VR's exit, the LEAGUE PLAZA + HALL, the LOBBY, the first hall (stub) ]] "rooms/league_m1.lua", "rooms/league_hall2.lua", "rooms/league_m2.lua", "rooms/league_hall3.lua", "rooms/league_m3.lua", "rooms/league_hall4.lua", "rooms/league_m4.lua", "rooms/league_champ.lua", --[[ league5: THE RUN - the four ELITE FOUR rooms, the halls between, the CHAMPION's chamber ]] "rooms/league_fame.lua", "models/library_league6.lua", --[[ league6: THE HALL OF FAME room + its models ]]-- league1: THE ORRE LEAGUE - the VICTORY GATE on R13 + VICTORY ROAD 1-3 (plus/league, COLOSSEUM_PLUS.md 50)
    "text/en/cpcred1.lua", "quests/cpcred1.lua", "overlays/D4_out_cpcred1.lua", -- cpcred1: Mew / Mewtwo before the credits - Realgam waits for LQ18 (quests/cpcred1.lua)
    "text/en/cpwreck.lua", "text/en/cpwreck_items.lua", "text/en/cpwreck_mapmarks.lua", "text/en/r15.lua", "quests/cpwreck.lua", "quests/cpwreck2.lua", "quests/r15.lua", "encounters/cpwreck.lua", "trainers/cpwreck.lua",
    "rooms/aerie_lab.lua", "rooms/aerie_quarters.lua", "rooms/aerie_core.lua", -- cpwreck2: the wreck's LAB WING (power puzzle), CREW QUARTERS (blocked corridor), REACTOR CORE (couplers, the PSI TRACE)
    "rooms/road_r15.lua", "rooms/aerie_ruins.lua", "rooms/aerie_hall.lua", -- cpcred1: THE AERIE WRECK (the crash site; the AERIE's records -> MEW / MEWTWO's trails) + R15 THE CRASH ROAD
    "models/library_cpintro4.lua", -- cpintro4: THE AERIE'S WRECK models (catalog aerie, layout intro/CpiWreckLayout.lua)
    "models/library_cpintro12.lua", -- cpintro12: THE HUNTER CRAFT (hover-bike, gunship, jet boat, sub, drone + LOD; intro/CpiCraft.lua)
    "models/library_cpcraft2.lua", -- cpcraft2: THE HUNTER CRAFT detail pass 3 (detail / breakable / damage + ember parts per craft, swarm LOD 2; CpiCraft.XPARTS)
    "models/library_cpworld2.lua", -- cpworld2: THE MONTAGE NATURE KIT (forest / pine / snow pine / dead trees + LODs, fern, bush, moss, boulders; intro/CpcWorld.lua)
    "models/library_cpworld3.lua", -- cpworld3: THE MONTAGE SET-PIECE KIT (cottage, lighthouse, boats, containers, wrecks, sub, crawler, camp, vault gear, shrine, ruins, stones, carved face, coral, spikes, drifts, plumes, perches; intro/CpcWorld.lua)
    "models/library_cpworld4.lua", -- cpworld4: THE MONTAGE SET-PIECE KIT 2 (lamp posts, fence posts, buoys, ridge tents, scope, telescope, radio dish, weather mast, lightning mast + stub, radio mast; intro/CpcWorld.lua)
    "models/library_cpcmod3.lua", -- cpcmod3: THE CUTSCENE KIT, PASS 11 (GROUDON's basalt + mountain, KYOGRE's sea bed, containers, RAIKOU's stones, the observatory's annex, the vaults' walls + pillars, each with a LOD; intro/CpcWorld.lua W.CUT11)
    "models/library_cpcmod2.lua", -- cpcmod2: THE CUTSCENE KIT, PASS 10 (perches, sea stacks, buttes, the sky spire, meteorite + crystals, observatory, freighter, containers, vents, spring stone, each with a LOD; intro/CpcWorld.lua W.CUT10)
    "models/library_cpcmod1.lua", -- cpcmod1: THE CUTSCENE KIT, PASS 9 (net launcher, carrier, telescope, REGI portal + plinth, Ho-Oh's gate / banners / lanterns / stage, each with a LOD; intro/CpcWorld.lua W.CUT9)
    "models/library_cpplaces1.lua", -- cpplaces1: the montage's crown models again at THREE CROWNS room size (same .glb files)
    "models/library_cpplaces2.lua", -- cpplaces2: the montage's nature / ruin models again at ROAMING LANDS room size (same .glb files)
    "models/library_cpaerie2.lua", "text/en/cpaerie2.lua", "text/en/cpaerie2_items.lua", "quests/cpaerie2.lua", "quests/cpaerie2k.lua", "trainers/cpaerie2.lua", "rooms/aerie2_hold.lua", "rooms/aerie2_deck.lua",
    "models/library_cpaerie2b.lua", "text/en/cpaerie2l.lua", "trainers/cpaerie2l.lua", "quests/cpaerie2l.lua", "rooms/aerie2_lab_hall.lua", "rooms/aerie2_lab_main.lua", "rooms/aerie2_lab_wing.lua", -- cpaerie2b: RIMEWATCH STATION, the hunters' ice lab at the tether (security hall, tracking lab with the 16 tips, containment wing + DIRECTOR KAEL)
    -- cpaerie2: THE AERIE II (the montage's carrier) moored over the Northreach - THE BOARDING TETHER on the ice road, the CARGO HOLD, the RESEARCH DECK hub (16 record terminals)
    "text/en/lgem.lua", "text/en/lgem_items.lua", "text/en/home1.lua", "quests/lgem.lua", "quests/home1.lua", -- cphome1: THE SIXTEEN GEMS (legendaries' gems at their capture spots; JIRACHI / CELEBI seals) + HOMECOMING (plus/legends/LegendGems)
    "text/en/home3.lua", -- cphome3: THE BIRDS' ECHO at THE THREE CROWNS (plus/legends/CrownEcho)
    "models/library_cphome2.lua", "text/en/home2.lua", "quests/home2.lua", -- cphome2:the 18 GEM MODELS (plus/legends/GemView) + A DISTANT CALL (the purified legendaries' homeward riddles, MEWTWO's MASTER BALL rule: plus/legends/Homecoming2)
    "text/en/i9.lua", "text/en/r16.lua", "text/en/i9_mapmarks.lua", "quests/i9.lua", "quests/r16.lua", "trainers/i9.lua", "encounters/i9.lua", "rooms/road_r16.lua", "rooms/i9_claim.lua", "rooms/i9_drifts.lua", "rooms/i9_haulage.lua", "overlays/M2_out_i9.lua", "overlays/M1_out_i9.lua", "overlays/M3_out_i9.lua", -- cpmine2: chapter I9 THE BRIGHTVEIN (Cipher's crystal mine under R4) - R16 THE BRIGHTVEIN CUT, the CLAIM YARD, B1 OLD WORKINGS + HAULAGE DRIFT
    "models/library_i9.lua", "rooms/i9_galleries.lua", "rooms/i9_gallery2.lua", -- cpmine3: THE BRIGHTVEIN's original mine kit (assets/catalog/brightvein.lua) + B2 THE GLOWING GALLERIES / THE FAR GALLERY
    "rooms/i9_seam.lua", "rooms/i9_press.lua", "rooms/i9_cradles.lua", "rooms/i9_heart.lua", -- cpmine4: B3 THE DROWNED SEAM, B4 THE WORKS (press hall + cradle hall), B5 THE HEARTVEIN
    "rooms/i9_escape.lua", -- cpmine7: THE ESCAPE (the short playable cart ride out of the collapse; mine/MineCart7)
    "text/en/sq71.lua", "text/en/sq72.lua", "text/en/sq73.lua", "text/en/i9_items.lua", "quests/sq71.lua", "quests/sq72.lua", "quests/sq73.lua", "quests/i9k.lua", -- cpmine4: the mine's side quests (given by the freed miners OLIN / TOMAS / BETTE when talked to) + the LUMEN HEART key
    "models/library_salv.lua", "text/en/salv.lua", "quests/salv.lua", "trainers/salv.lua", "encounters/salv.lua", "rooms/salv_camp.lua", "rooms/salv_trench.lua", "rooms/salv_narrows.lua", "rooms/salv_roost.lua", "rooms/salv_climb.lua", --[[ cpsalv3c: + THE SKYFALL CLIMB (R15's mouth -> the camp) ]]
     "rooms/salv_hollow.lua", "quests/salvk.lua", "text/en/salv_items.lua", --[[ cpsalv7: THE HUMMING HOLLOW (the POWER CELLS) + the AERIE PASS key ]] -- cpsalv2: chapter SV SKYFALL (rebuilding the AERIE; DR. ISCA's call = a P*DA mail, quests/salv.lua `mails`) - SKYFALL CAMP + the DRY DOCK (assets/catalog/salvage.lua), THE LONG FURROW (trench, narrows, roost)
    "models/library_ms3.lua", -- ms3: far versions of the third set of re-made pieces (assets/PieceLod)
    "models/library_ms4.lua", -- ms4: far versions of the fourth set
    "models/library_ms5.lua", -- ms5: far versions of the fifth set
    "models/library_ms6.lua", -- ms6: far versions of the sixth set
    "models/library_ms9.lua", -- ms9: far versions of the ninth set
    "models/library_ms7.lua", -- ms7: far versions of the seventh set
    "models/library_ms8.lua", -- ms8: far versions of the salvage dock
    "models/library_dp1.lua", "text/en/dp1.lua", "quests/dp1.lua", "trainers/dp1.lua", "encounters/dp1.lua", "rooms/dp_rav1.lua", "rooms/dp_rav2.lua", "rooms/dp_coral.lua", "rooms/dp_air.lua", "rooms/dp_glow.lua", "rooms/dp_vill.lua", "rooms/dp_hall.lua", "rooms/dp_cargo.lua", "rooms/dp_spring.lua", -- deep1: the ravine, the caves, the drowned village, the spilled cargo under the SALTWIND SEA
    "models/library_cpmodel7.lua", -- cpmodel7: far versions of the seventh batch's pieces (assets/PieceLod)
    "models/library_cpmodel6.lua", -- cpmodel6: far versions of the sixth batch's pieces (assets/PieceLod)
    "models/library_cpmodel5.lua", -- cpmodel5: far versions of the fifth batch's pieces (assets/PieceLod)
    "models/library_cpmodel4.lua", -- cpmodel4: far versions of the fourth batch's pieces (assets/PieceLod)
    "models/library_cpmodel3.lua", -- cpmodel3: steel signs DOCK / SLIDES / CELLS / HALL / TOWER (assets/catalog/labkit.lua) + far versions (assets/PieceLod)
    "models/library_cpmodel2.lua", -- cpmodel2: lab / clinic pieces (assets/catalog/labkit.lua) + far versions of library pieces (assets/PieceLod)
    "models/library_cpstat1.lua","text/en/cpstat1.lua", -- cpstat1: STATUE PEDESTALS (assets/catalog/statues.lua) + the plaques; placed by plus/statue/StatueLink, the POKeMON on top by StatueField
    "text/en/qflow1.lua", -- cpqflow1: the ANNOUNCE MAILS that give the quests no person hands out (plus/ux/QuestGivers)
    "text/en/crowns.lua", "quests/crowns.lua", "rooms/three_crowns.lua", -- cpplaces1: THE THREE CROWNS (the montage's birds' crowns as a walkable place; KIT's drop skiff from the AERIE II; assets/catalog/crowns.lua)
    "text/en/roamlands.lua", "text/en/roamlands_mapmarks.lua", "quests/roamlands.lua", "rooms/rl_stormplain.lua", "rooms/rl_ashen.lua", "rooms/rl_mirrorlake.lua", -- cpplaces2: THE ROAMING LANDS (the intro's beast lands as walkable places; KIT's skiff menu; FLY markers; assets/catalog/beastlands.lua)
    "text/en/shoes1.lua", "text/en/shoes1_items.lua", "quests/shoes1.lua", -- shoes1: the RUNNING SHOES (plus/shoes/RunShoes)
    "text/en/bagup.lua", "quests/bagup.lua", -- cpbag1: RONA's mail about the BAG UPGRADES (mail only; plus/bag/BagUpgrade)
    "text/en/gcut.lua", "text/en/gshrine.lua", "text/en/gems1_items.lua", "quests/gcut.lua", "quests/gshrine.lua", "rooms/gem_altar.lua", "overlays/M2_out_gcut.lua", -- cpgems1: HOSK THE GEM CUTTER (Pyrite; a sliver only, the gem is kept) + THE RESONANCE ALTAR off the RELIC CIRCLE + the signature CHARMS / HEART CREST (plus/legends/GemCrafts)
    "text/en/gcrest.lua", "text/en/gsets.lua", "text/en/gspirit.lua", "text/en/gradar.lua", "text/en/gtutor.lua", "quests/gcrest.lua", "quests/gsets.lua", "quests/gspirit.lua", "quests/gradar.lua", "quests/gtutor.lua", "encounters/gems2.lua", "overlays/D2_out_gcrest.lua", -- cpgems2: the CREST's true ending on MT. BATTLE + MEWTWO / MEW's last challenge, the families' gifts, spirit rematches, the GEM RADAR, the old moves (plus/legends/GemCrafts2)
    "models/library_rk1.lua", "models/library_rd1.lua", "text/en/roadmore.lua", "roadmore/ramps.lua", "text/en/roadkit.lua", "text/en/rk1.lua", "trainers/roadkit.lua", "encounters/roadkit.lua", "quests/rk1.lua", "roadmore/road_r1.lua", "text/en/rk2.lua", "text/en/rk3.lua", "quests/rk2.lua", "quests/rk3.lua", "roadmore/road_r5.lua", -- roadkit1: THE ROADS FILLED (road/RoadMore1): the kit's lines, the ramps
    "text/en/gstone.lua", "quests/gstone.lua", -- cpgems3: THE WEATHER STONES (seven road-stop stones; a gem's light sets that road's weather / hour + opens a hidden spot; the gem is kept) (plus/legends/GemCrafts3)
  },
}
