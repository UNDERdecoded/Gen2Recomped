-- COLOSSEUM+ DAYNIGHT round 1: original lines of the night people, DN1 "Starlight Survey", the night trainers and the
-- roaming Shadow POKeMON (ns "dn"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "dn",
  lines = {
    title = "Starlight Survey",
    where = "PHENAC's canal after dark - LIO the stargazer",
    offer_hint = "At night, a stargazer sets up on Phenac's canal.",
    done_hint = "LIO's chart of the fallen STAR SHARDS is complete.",
    step_ask = "Find LIO by Phenac's canal at night (20:30 - 05:00)",
    step_shards = "Find the three STAR SHARDS that glint at night: R1's relay hut, R2's wash camp, R3's train wreck",
    step_back = "Bring the shards' news back to LIO at night",
    -- names
    lio_name = "LIO", vesna_name = "VESNA", odo_name = "WATCHMAN ODO", maren_name = "OLD MAREN", wick_name = "LAMPLIGHTER WICK",
    -- the shops after hours
    closed_board = { "The shutters are down. A board hangs on the counter:", "\"OPEN 06:00 - 23:00. Night shoppers: PYRITE's NIGHT MARKET trades until dawn.\"" },
    -- VESNA's night market
    vesna_hi = "The day stalls pack up at half past eight. Mine opens. Night trade's quieter - and the prices know it.",
    vesna_bye = "Mind the dark on the way home. The roads aren't empty at night.",
    -- LIO
    lio_ask = { "Shh - look. There. Every night something burns up over the desert, and every so often a piece of it lands.", "I've charted three falls by the roads: R1's relay hut, R2's wash camp, R3's old train wreck. The shards only glint at night." },
    lio_yesno = "Would you look for them on your rides?",
    lio_no = "The sky will keep. Come back any clear night.",
    lio_go = "They give off a faint light after dark - you'll see them beside the stops. Daylight hides them completely.",
    lio_wait = "Still {n} to go? Ride at night - they only show after dark.",
    lio_all = { "All three! Then my chart is right - they came from the same fall.", "Keep the dust. And take these: a MOON STONE and a STAR PIECE from my own collection." },
    lio_after = "Some nights I think the sky is closer to Orre than anywhere else.",
    shard_found = "Something glints in the dark... a STAR SHARD! Wes gathered its STARDUST.",
    shard_more = "LIO charted {n} more of these.",
    shard_all = "That's all three of LIO's falls. Back to the canal - at night.",
    -- the night people
    odo_quiet = "Night watch. Quiet nights, mostly. Long may it last.",
    odo_roamers = { "You hear the talk on the roads? Shadow POKeMON loose out there - ones Cipher lost hold of.", "A LINOONE by day, something that sleepwalks the roads at night, and a little cloud of a thing that rides the storms. They don't stay to fight." },
    maren_night = "Daylight brings out the lizards; the dark brings the owls and the moths. Same land, different neighbours. Walk the grass at night and see.",
    wick_raids = { "Cipher's not gone, you know. Bits of it raid a town shop now and then - a few hours, then they're off before the law comes.", "Out on the open roads it's the RUSTFANG RING instead - poachers, not Cipher. Different crooks, same trouble.", "Mind your PDA's journal. The rumours of the next raid go round fast." }, -- daynight2: the RUSTFANG RING (enemycamp, COLOSSEUM_PLUS.md 47) works the roads; Cipher's cells raid the towns
    -- the night trainers (roads)
    night_owl_name = "NIGHT OWL JUNO", moth_name = "MOTH CHASER PIM", lantern_name = "LANTERN HIKER BRAM", celes_name = "STARGAZER CELES", rider_name = "NIGHT RIDER KADE",
    owl_intro = "Day people go home. The good battles start after dark.", owl_after = "Fine. The night's still young.", owl_beaten = "Hoo. I'll find someone sleepier.",
    moth_intro = "My lantern brings them in! And you, apparently.", moth_after = "All right, all right - lantern's out.", moth_beaten = "The moths like you more than me now.",
    lantern_intro = "Nothing on this road at night but me and my light. Show me yours.", lantern_after = "That's a bright one.", lantern_beaten = "Watch your step. The road's darker than it looks.",
    celes_intro = "You're blocking my view of the sky. Battle to move me.", celes_after = "The stars don't mind losing.", celes_beaten = "Look up. Seriously, look up.",
    rider_intro = "No cars, no heat. The road's mine at night.", rider_after = "Fine - share it.", rider_beaten = "See you on the next stretch.",
    -- the roaming Shadow POKeMON
    roam_linoone = "The SHADOW {mon} tore out of the dust!",
    roam_hypno = "A SHADOW {mon} drifted out of the dark, swinging its pendulum!",
    roam_castform = "The storm took a shape - the SHADOW {mon}!",
    roam_fled = "The SHADOW {mon} fled!",
    roam_near = "A cold aura hangs over this road... a {mon} is roaming here.",
    rumour_linoone = "A blur on the desert roads by day.",
    rumour_hypno = "Something walks the roads asleep, at night.",
    rumour_castform = "Seen inside the weather zones while they blow.",
  },
}
