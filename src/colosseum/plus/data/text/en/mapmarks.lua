-- COLOSSEUM+ MAPMARKS round 1: the world map's description box for the + towns and camps (town/MapMarks), written like
-- the disc's own place lines - the name on top (the room's / townMap's title), then three short lines. Original words.
return {
  kind = "text", lang = "en", ns = "mapmarks",
  lines = {
    cinderstep = { "Stone stairs on the fire", "mountain's flank, and the EMBER", "STATION's GYM over the lava." },
    northreach = { "Snowfields and frozen lakes", "north of AGATE. RIMEHOLD keeps", "a warm hearth for travelers." },
    saltwind_cove = { "A fishing hamlet where the wash", "road reaches the sea. Surfers", "set out from its beach." },
    driftwood_isle = { "An island town built of the", "timber the tide brings in, far", "across the SALTWIND SEA." },
    hollowmere = { "A hidden city terraced up a", "sea crater's walls. Only those", "who dive or fly can reach it." },
    windward_camp = { "The nomads' summer camp on", "the HIGHMESA under the SPIRE,", "where the elders keep trials." },
    bloomvale = { "A green basin under the", "HIGHMESA's west rim that the", "desert's dust never reached." },
    ember_steppe = { "A scorched grass plain east of", "the caldera, where drovers camp", "by springs that run hot." },
    camp = { "A place to rest and save on", "the open road." },
    -- mapmarks2: the FLY camps / road stops, one each (keyed camp_<stop id>)
    camp_relay_hut = { "A relay hut on the SABLE FLATS", "where the convoys stop to rest." },
    camp_star_van = { "The stargazers' van on R13,", "under the open desert sky." }, -- postgame10
    camp_signal_box = { "The signal box on R7, where", "the freight line meets the road." }, -- postgame13
    camp_geo_camp = { "A survey camp on R10, out on", "the lava fields under the rim." }, -- postgame15
    camp_fish_shack = { "A fishing shack on R11 by the", "lagoon in the salt marsh." }, -- postgame15
    camp_waystation = { "A nomads' waystation on R12,", "half way up the HIGHMESA." }, -- postgame15
    camp_retrieval_post = { "The retrieval team's outpost", "on R14, out on the glass." }, -- postgame15
    camp_sable_ranch = { "A ranch off the long road, its", "yard ringed by old huts." },
    camp_wash_camp = { "A camp in the dry wash where", "the road dips across its bed." },
    camp_wash_depot = { "A CIPHER depot by the wash", "road, fenced in and watched." },
    camp_train_wreck = { "A derailed train on the dust", "road, its cars left to rust." },
    camp_rustgate_camp = { "The miners' tents and fire", "below the RUSTGATE MINE." },
    camp_old_well = { "An old stone well on the mine", "road, and a patch of shade." },
    camp_rustgate = { "A mining outpost on the mine", "road, by the RUSTGATE MINE." },
    camp_riverbend = { "A camp where the valley road", "bends along the river." },
    camp_r5_spring = { "A spring at the foot of the", "hills on the valley road." },
    camp_outpost = { "A research post on the lab", "track, empty and half-buried." },
    camp_research = { "A research outpost out on the", "lab track's open sand." },
    camp_bus_stop = { "A bus stop on the tower road", "where travelers wait it out." },
    camp_busstop = { "A shelter on the tower road,", "halfway to the tower's gate." },
    camp_lookout = { "A lookout high on the canyon", "road, left behind by a gang." },
    camp_scrapyard = { "TEAM SNAGEM's scrapyard on the", "canyon road, heaped with junk." },
    camp_rimehold = { "The NORTHREACH's outpost, warm", "among the snowfields." },
    camp_driftwood_quay = { "DRIFTWOOD ISLE's quay, where", "surfers come ashore." },
    camp_glasswater = { "A frozen lake north of AGATE.", "Its ice shines like glass." },
  },
}
