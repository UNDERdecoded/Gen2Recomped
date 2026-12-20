-- COLOSSEUM+ KYOGRE round 10: the lines of TIDEWRACK ATOLL (ns "tw": the main line "The Tidewrack Hoard" and the side quest
-- "Tide Pool Treasures"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "tw",
  lines = {
    title = "THE TIDEWRACK HOARD",
    title_atoll = "TIDEWRACK ATOLL",
    title_cave = "THE DROWNED CAVE",
    where = "TIDEWRACK ATOLL - the wreck-strewn beach",
    offer_hint = "Past the Whirl Shoals, a ring of reef and wreckage. Beachcombers say a salvage crew has been digging there.",
    done_hint = "The Tidewrack hoard is safe in NELL's keeping, and the salvagers are gone from the atoll.",
    step_arrive = "SURF north-west past the Whirl Shoals to TIDEWRACK ATOLL",
    step_nell = "Talk to NELL, the beachcomber on the atoll's beach",
    step_tide = "Work the two sluices to drain the lagoon (low tide)",
    step_cave = "Cross the causeway at low tide into the drowned cave",
    step_dredge = "Stop SALVAGER DREDGE in the cave",
    shells_title = "TIDE POOL TREASURES",
    shells_offer_hint = "PIP on the atoll's beach wants the treasures the tide pools hide at low water.",
    shells_done_hint = "PIP has all three tide-pool treasures.",
    step_shells = "At low tide, search the three tide pools on the reef",
    step_shells_back = "Bring the tide-pool treasures to PIP",
    rui_name = "RUI",
    nell_name = "NELL",
    pip_name = "PIP",
    oswin_name = "OLD OSWIN",
    rook_name = "SALVAGER ROOK",
    marlo_name = "SALVAGER MARLO",
    gant_name = "SALVAGER GANT",
    holl_name = "SALVAGER HOLL",
    dredge_name = "SALVAGER DREDGE",

    -- arrival
    arrive = {
      "A broken ring of reef rises out of the open sea - sand, coral and the bones of ships.",
      "Inside the ring, a still green lagoon. To the north, a dark mouth in a rock just above the water.",
    },
    rui_arrive = "Look at all those wrecks, WES... This must be where the currents dump everything the Shoals swallow.",

    -- NELL, the beachcomber
    nell_1 = {
      "A visitor! Out here! I'm NELL - I comb these wrecks for a living.",
      "My grandfather was keeper of the old light up there, before the storm took it. He left a chest in the sea cave.",
      "Now salvagers have come for it. Their boss, DREDGE, keeps a vicious POKeMON - one of those with a heart gone black.",
    },
    nell_2 = {
      "The cave's mouth is under water except at the lowest tide. But the lagoon has two old sluices Grandfather built:",
      "shut the REEF GATE on the west channel, and open the OUTLET on the south-east reef - the lagoon will drain.",
      "Then the causeway to the cave comes out of the water. OSWIN by the old light knows more.",
    },
    nell_again = "Shut the REEF GATE, open the OUTLET. Then the causeway rises.",
    nell_done = "Grandfather's lamp-oil money and his logbook... thank you. Take this - he'd want the one who saved it to have it.",
    nell_after = "The tide's back in. It'll come and go as you leave the sluices, now.",

    -- OSWIN by the light
    oswin = {
      "This stump was the Tidewrack light. The sea knocked it down the year the Shoals began to spin.",
      "The lagoon breathes with the sluices. Water rises when the sea gets in - falls when it can only get out.",
      "Mind the order: if the REEF GATE stands open, the sea just pours back in.",
    },
    sign_light = "A plaque on the broken tower: \"TIDEWRACK LIGHT - KEEPER A. MARROW\". The rest is worn away.",
    sign_gauge = "A tide gauge on a post, its marks green with weed. The causeway beyond only shows at the lowest mark.",

    -- the sluices
    gate_a_shut = "WES turns the great wheel... The REEF GATE grinds shut across the west channel.",
    gate_a_open = "WES turns the wheel back. The REEF GATE swings open; the sea pours into the lagoon.",
    gate_b_open = "WES spins the wheel. Deep in the reef, the OUTLET opens with a gurgle.",
    gate_b_shut = "WES closes the OUTLET again.",
    gate_wrong = "The water swirls... but the sea pours in as fast as it drains out. Nothing changes.",
    drain = {
      "With the sea shut out and the outlet open, the lagoon begins to drain.",
      "Slowly a causeway of old stones rises from the water - north, to the cave's mouth.",
    },
    flood = "The sea flows back into the lagoon. The causeway sinks under the water.",
    rui_drain = "It worked! Look - the tide pools are draining too. We can walk to the cave now!",
    channel_shut = "The REEF GATE is shut: the west channel is closed.",

    -- the cave
    cave_in = {
      "The cave drips. Weed hangs from the roof - the sea fills all this at high tide.",
      "Lantern light, deeper in. And voices.",
    },
    hoard_seen = "At the back of the cave, on a dry shelf: an old iron-bound sea chest, and a salvage crew around it.",
    dredge_intro = {
      "So the beachcomber sent a hero. This chest is salvage - finders keepers.",
      "And KINGDRA here doesn't share. Its heart's as cold as the bottom of the sea. Watch!",
    },
    dredge_again = "Back for more? KINGDRA's still in a foul mood.",
    dredge_ko = "Bah! Knocked it out cold. Fine - we'll do this again when it wakes.",
    dredge_beaten = "The tide's turning on us anyway. Take your chest. We're done with this rock.",
    dredge_after = "Salvage is salvage... but you fought fair. Keep the chest.",
    hoard_open = "WES opens the sea chest: a keeper's logbook, lamp-oil money... and treasure the old man gathered from the wrecks.",
    tw_done = "The Tidewrack hoard is safe!",

    -- PIP's tide pools
    pip_ask = {
      "I'm PIP! When the tide is really, REALLY low, the pools on the reef have treasure in them.",
      "But the tide never gets that low... Could you look, if it ever does?",
    },
    pip_again = "Three pools on the reef! One by the beach, one by the outlet, one by the old wreck.",
    pip_done = "All three! Wow... you can have this. I found it in a ship's cabin, it's shiny!",
    pip_after = "When I grow up I'm going to comb wrecks like NELL.",
    pool_dry = "The pool is full of sea water. Whatever is in there can't be reached at high tide.",
    pool_found = "Something glints in the drained pool... WES found a treasure for PIP!",
    pool_empty = "Just weed and a startled crab.",

    -- trainers
    rook_intro = "Off the beach! This reef's ours - every plank and every pebble!",
    rook_after = "Hmph. Plenty more wreck where that came from.",
    rook_beaten = "DREDGE won't like this.",
    marlo_intro = "This hulk's ours! You want to board, you go through me!",
    marlo_after = "Fine, the deck's yours. Nothing on it but gull droppings anyway.",
    marlo_beaten = "Mind the hole by the mast.",
    gant_intro = "The cave's off limits! The boss is busy!",
    gant_after = "The boss is deeper in. Don't say I didn't warn you.",
    gant_beaten = "Go on then.",
    holl_intro = "Tide's out, so you think you can just walk in? Think again!",
    holl_after = "...The tide's turned on us all right.",
    holl_beaten = "DREDGE is by the chest.",
  },
}
