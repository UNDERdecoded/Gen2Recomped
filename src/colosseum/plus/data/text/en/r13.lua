-- COLOSSEUM+ POSTGAME round 10: original lines of R13 THE STAR TRAIL (E8's road segment, Watchtower Mesa -> Starfall Basin).
return {
  kind = "text", lang = "en", ns = "r13",
  lines = {
    -- the trail mouth on R3 (the gate opens with E8 STAR WATCH)
    sign_trail = { "R13 THE STAR TRAIL", "Round the foot of WATCHTOWER MESA to STARFALL BASIN. Open desert: carry water, watch the sky." },
    sign_trail_shut = { "R13 THE STAR TRAIL", "CLOSED. The basin trail is shut by order of the ORRE RANGERS while the observatory is held." },
    gate_closed = "A barrier blocks the trail. A RANGERS' notice: CLOSED UNTIL THE OBSERVATORY IS SAFE.",
    -- the basin's east gate
    sign_basin = { "R13 THE STAR TRAIL", "East out of STARFALL BASIN, round WATCHTOWER MESA to R3 THE DUST ROAD." },
    -- the stargazers' van (rest + save)
    keeper_name = "STARGAZER WYNN",
    keeper_hello = { "Out here the sky is so dark you can read by the stars. That's why IDA and I parked the van here years ago.",
      "Riders on their way to the basin stop for a rest. You're welcome under the awning." },
    keeper_again = "Back again? The telescope's still pointed at the same patch of sky. Something fell from there, you know.",
    keeper_bye = "If you reach the SCAR off the trail, look at the glassy rock. That's where the sky touched the ground.",
    rest = "The trail's been long. Let your POKeMON rest in the van's shade?",
    rested = "There. A cup of tea and a sky full of stars - nothing better.",
    save = "Want to write down how far you've come? (SAVE)",
    saved = "Written down in the logbook, next to last night's meteors.",
    not_saved = "Hm, the logbook's pages are stuck. Try again in a moment.",
    van_look = { "The STARGAZERS' VAN. A telescope rides on its roof deck, aimed at the east.", "Under the awning a star chart is pinned to the table, marked in red pencil." },
    -- THE METEOR SCAR
    scar_sign = { "THE METEOR SCAR", "Where a stone from the sky struck the desert, long before the mesa had a name. The rock at its heart is fused like glass." },
    scar_look = "The pit's floor is black and glassy. Little shards of the fallen stone glint in the sand.",
    -- the trainers
    nell_name = "STARGAZER NELL",
    nell_intro = "Shh! I'm counting meteors! ...Fine, a battle, but quickly!",
    nell_beaten = "I lost count. And the battle.",
    nell_after = "STARGAZER WYNN's van is further on. She has the best telescope in Orre.",
    brice_name = "METEOR HUNTER BRICE",
    brice_intro = "Every stone on this trail fell from the sky once. And every one of them is mine!",
    brice_beaten = "Keep your hands off my meteorites, at least!",
    brice_after = "The big one's in the SCAR. Too heavy to carry - I tried.",
    tess_name = "RANGER TESS",
    tess_intro = "The rangers watch this trail down to the basin. Show me you can handle the wild ones here!",
    tess_beaten = "You'll do. The basin's just through the rim gap.",
    tess_after = "Mind the rim gap. The wind comes down it at night.",
  },
}
