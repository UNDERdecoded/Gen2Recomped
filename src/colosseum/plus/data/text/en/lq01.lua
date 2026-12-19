-- COLOSSEUM+ LEGENDS round 1: original lines of LQ01 "Frostvein Hollow" (ns "lq01"; COLOSSEUM_PLUS.md 8, chapter I5
-- Valley Echoes). All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "lq01",
  lines = {
    title = "Frostvein Hollow",
    where = "MT. BATTLE (the old trail from the west lawn)",
    offer_hint = "Opens once DAKIM has been beaten at Mt. Battle and Wes holds two circuit badges (the RIVET BADGE allows STRENGTH), after OLD TOBIN's old valley trail is walked (chapter I5). He then keeps watch by the west lawn.",
    done_hint = "The valley springs run warm again. ARTICUNO's story is in your hands now.",
    tobin_name = "OLD TOBIN",
    mail_springs_subject = "The springs are freezing",
    mail_springs_body = "Wes - TOBIN here, the old tracker at MT. BATTLE. The springs up the west trail froze overnight, in high summer. That isn't weather. Come and see me on the west lawn when you can.",
    scout_name = "WEATHER UNIT SCOUT RIME-7",
    grunt_name = "WEATHER UNIT TECH",
    halvard_name = "ADMIN HALVARD",
    tech_name = "PLANT TECHNICIAN",
    trail_title = "FROSTLINE TRAIL",
    -- journal steps
    step_ask = "Hear out OLD TOBIN at the trailhead on Mt. Battle's west lawn",
    step_clues = "Follow the frost line up the old trail (three signs of the cold)",
    step_scout = "Get past the WEATHER UNIT scout at the trail's end",
    step_boulder = "Shift the boulder from the cave mouth (STRENGTH)",
    step_pipes = "Shut the frozen cooling pipe in each ice cavern (three)",
    step_halvard = "Stop ADMIN HALVARD at the cold-plant",
    step_snag = "SNAG the Shadow ARTICUNO",
    step_resnag = "ARTICUNO was knocked out. It is still chained to the plant - come back to the chamber for one more chance",
    step_back = "Tell OLD TOBIN what you found",
    -- Tobin
    tobin_ask = {
      "You there - you've the look of someone who just walked out of that valley in one piece. Sit a moment.",
      "Name's TOBIN. I've tracked these slopes since before they put a stadium on them. I mark the springs, the burrows, the weather.",
      "Something's wrong. The springs up the old west trail are freezing over. In summer. In ORRE. Ice doesn't come here on its own.",
      "Follow the frost line up the trail for me. Where the cold is coming from, that's where your answer is.",
    },
    tobin_chain = "Mind, somebody's chained the trail's gate since yesterday. The RANGER standing by it knows more than I do. Get past that chain first.", -- legends r5
    tobin_waiting = "The frost runs up the old trail through that cleft in the rock. Find where it starts.",
    tobin_clues = "Pipes? Up MY trail? Somebody dug into the mountain and is pumping cold out of it. Go see who.",
    tobin_after_halvard = "WEATHER UNIT... a cold-plant fed by a POKeMON's own chill. I've heard of the legendary bird of ice in old songs. Never thought I'd see one chained.",
    tobin_thanks = {
      "The meltwater came down the trail an hour ago. Warm. You can hear the springs again.",
      "Here. A stone from the hollow's ice that never melts - I picked it up years ago and never knew what it was for. A POKeMON of ice will know.",
    },
    tobin_relic = "That bird's heart is shut tight. The elders in AGATE have the RELIC STONE. Walk with it a long while first - a heart that big takes time.",
    tobin_after = "The valley's quiet again. Just the way an old tracker likes it.",
    tobin_lost = "So it got away from you... A POKeMON chained to a machine won't go far. That plant'll keep it, for now. Go back up.",
    -- the clues
    clue1 = { "The spring by the trail is frozen solid. Thin pipes of ice hang from the rocks around it.", "The cold is coming from further up the trail." },
    clue2 = { "Frost has crept up the trunks of these pines, though the sun is high.", "A line of white runs north along the ground, straight as a rule." },
    clue3 = { "A metal pipe sticks out of the rock, white with frost. It hums.", "Someone has laid pipe into the mountain. The frost line follows it north." },
    clues_all = "Three signs, one direction. The cold is coming from the cave at the trail's end.",
    -- the scout
    scout_intro = "Halt! This trail is closed by order of the WEATHER UNIT. Nobody gets near the Hollow!",
    scout_after = "My SNORUNT... it never even flinched. What ARE you?",
    scout_beaten = "Go ahead, push the rock. ADMIN HALVARD will freeze you solid in there.",
    boulder_note = "A huge boulder has been rolled across the cave mouth. Frost breathes out around its edges.",
    -- the caverns
    ice_title1 = "FROSTVEIN HOLLOW - UPPER SLIDE",
    ice_title2 = "FROSTVEIN HOLLOW - PIPE GALLERY",
    ice_title3 = "FROSTVEIN HOLLOW - DEEP SLIDE",
    ice_sign = "The floor is sheer ice. Once you set off, you won't stop until something stops you.",
    pipe_found = "A cooling pipe runs along the rock here, rimed thick with frost. A valve wheel juts out of it.",
    pipe_seal = "The valve is sealed under a crust of ice... Wes braced and wrenched it round. With a groan, the flow stopped.",
    pipe_done = "The pipe has gone quiet. Its frost is already starting to drip.",
    pipes_left = "That's {n} of the three cooling pipes shut.",
    pipes_all = "The last pipe shudders and stops. Somewhere below, a machine coughs.",
    grunt_intro = "You shut off a coolant line?! Do you know how long it took to lay that?",
    grunt_after = "Ugh. ADMIN HALVARD is going to put ME in the plant.",
    grunt_beaten = "The chamber's right through there. I'm staying here where it's warm. Ish.",
    -- the chamber
    chamber_title = "THE COLD-PLANT",
    plant_look = "A machine of pipes and tanks, frosted white. Chains run from it to the bird at its heart.",
    halvard_intro = {
      "So you're the one shutting my lines. Do you know what you're looking at?",
      "ARTICUNO. Caught by the WEATHER UNIT, its heart shut tight, its chill fed into this plant. A few more months and the whole valley would be ours to freeze or thaw.",
      "Cipher wants storms, droughts, frost on command. I am going to give it to them. Starting with you.",
    },
    halvard_phase = "HALVARD: Plant - full vent! Bury them in it!",
    halvard_after = "My plant... my bird... You have no idea what you've just thrown away.",
    halvard_snagged = {
      "You SNAGGED it? With that machine on your arm?",
      "Fine. Keep it. A Shadow heart that cold will never open for you.",
      "The WEATHER UNIT has more than one sky to take.",
    },
    halvard_ko = {
      "Hah! You knocked it out cold - and it's STILL chained to my plant.",
      "Without its chill the plant's dead weight anyway. I'm done here.",
    },
    halvard_gone = "(ADMIN HALVARD vanished up the service shaft.)",
    halvard_beaten = "...",
    -- the re-snag (3.7: a knocked-out Shadow returns once, about 5 levels higher)
    tech_intro = "You came back for the bird? It came round angrier than ever. I'm under orders to keep it!",
    tech_after = "Gah! Take it, take it - I just mend pipes!",
    tech_beaten = "I'm getting out of here before the roof thaws.",
    resnag_lost = "ARTICUNO broke its chains and soared out through the shaft. It won't come back here.",
    gone_note = "(ARTICUNO flew off. The quest closes with a journal note.)",
    articuno_freed = "The chains hang empty. The plant is cold and silent.",
    -- the TYPE PUZZLES (TODO next round, plus/puzzle/TypePuzzle): see the quest's typePuzzles list
    tp_seal = "The valve is frozen into a solid block of ice. A FIRE-type POKeMON could melt it.", -- legends r2
    pipe_frozen = "...but the valve is locked inside a block of ice. There's no turning it like this.", -- legends r2
    pipe_seal2 = "With the ice melted off, Wes wrenched the valve round. With a groan, the flow stopped.", -- legends r2
    tp_spring = "The spring's run-off chatters past, too wide to jump. An ICE-type POKeMON could freeze it over.", -- legends r2
  },
}
