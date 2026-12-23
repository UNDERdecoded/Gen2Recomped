-- COLOSSEUM+ KYOGRE round 9: the lines of LQ08 "Silver in the Storm" (ns "lq08"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "lq08",
  lines = {
    title = "SILVER IN THE STORM",
    title_shoals = "THE WHIRL SHOALS",
    title_grotto = "THE GROTTO UNDER THE SHIP",
    title_hold = "THE STORM-SHIP'S HOLD",
    where = "SALTWIND ISLES - the open water north-west of GANNET ISLE",
    offer_hint = "Past GANNET ISLE the sky has been black for days. RELL said CAPTAIN MORROW's ship sits out there, in the Whirl Shoals.",
    done_hint = "LUGIA is out of MORROW's hold. The storm over the Whirl Shoals has broken.",
    step_storm = "SURF north-west past GANNET ISLE, toward the storm",
    step_shoals = "Cross the Whirl Shoals between the whirlpools to MORROW's ship",
    step_dive = "DIVE beside the ship's stern, into the grotto under its keel",
    step_cave = "Find the way up from the grotto into the ship",
    step_morrow = "Stop CAPTAIN MORROW in the hold and free LUGIA",
    rui_name = "RUI",
    morrow_name = "CAPTAIN MORROW",
    skiff_name = "SAILOR SKIFF",
    vane_name = "DECKHAND VANE",
    gaff_name = "BOSUN GAFF",

    -- the storm seen from the Isles
    storm_far = {
      "North-west, past GANNET ISLE, the sky is a wall of black cloud.",
      "Lightning walks along its foot. Under it, the sea is turning in great slow circles.",
    },
    storm_ship = "And in the middle of it all, riding at anchor as if the storm were nothing, a ship.",
    rui_storm = "That's no ordinary squall, WES. It's been sitting in the same place for days... RELL said MORROW's ship was out there. Something is keeping that storm there.",

    -- the shoals
    shoals_in = {
      "Rain lashes the water flat, then the wind tears it up again.",
      "Whirlpools turn all round the anchored ship - a dark eye in each one.",
    },
    shoals_ship = "On the ship's deck something pale shifts against the clouds - a long silver neck, raised to the storm.",
    rui_shoals = "That's... a LUGIA! A young one. They've got it chained below decks - it's calling the storm down on itself!",
    rui_dive = "The whirlpools are too strong to SURF right up to the hull. Look at the water by the stern - it's dark. We could DIVE there.",
    whirl_thrown = "The whirlpool takes WES round and round... and flings him back out onto the open water!",
    whirl_thrown_again = "Thrown clear of the whirlpool again!",
    sign_buoy = "A wreck buoy, half torn from its chain: \"WHIRL SHOALS - NO SAFE PASSAGE\".",

    -- the grotto
    grotto_in = "Under the storm the sea is still. A cave mouth gapes in the reef below the ship's keel.",
    grotto_keel = "Far overhead the ship's hull blots out the storm-light. Ahead, light seeps down through a shaft in the rock.",
    -- the cave under the ship
    cave_in = {
      "WES surfaces in an air pocket under the reef.",
      "A ladder runs from the rocks up through a breach in the ship's keel.",
    },
    rui_cave = "They come and go through here without ever passing the whirlpools. Clever... and quiet. Let's go up.",

    -- the hold
    hold_in = "The hold is dry and stacked with cages. The mast runs down through it to the keel - and chained to its foot, under the open hatch, a young LUGIA strains toward the sky.",
    morrow_intro = {
      "So the boy from the Isles comes knocking. RELL always talked too much.",
      "This LUGIA is the sea's own storm, boy. One heart, closed tight, and every buyer on the coast bidding for it.",
      "You want it? Then take it from me - if the sea lets you.",
    },
    morrow_again = "Still standing? LUGIA's storm hasn't broken yet. Again, then!",
    morrow_ko = "Ha! You knocked it senseless - it's no good to anyone like that. It'll wake. Come back when you're ready to lose properly.",
    morrow_beaten = {
      "...The storm's lifting. Listen to it.",
      "Thirty years at sea and I never heard it go quiet like that.",
    },
    morrow_after = "Take it. The sea's had enough of me for one night.",
    rui_lugia = "The clouds are breaking, WES! Look - moonlight on the water!",
    lq08_done = "LUGIA was freed from CAPTAIN MORROW's hold!",
    -- kyogre11: LUGIA's sealed heart (7.7) and the storm breaking over the shoals
    heart_look = "The broken chains still hang from the mast's foot. LUGIA's heart is SEALED shut - only the LIGHT can open it.",
    heart_away = "LUGIA isn't with you. Bring it here with your LIGHT POKeMON to open its sealed heart.",
    heart_short = "It needs one RADIANT POKeMON, or three LIGHT POKeMON, standing with you. (The LIGHT ritual at the RELIC STONE works too.)",
    heart_ask = "Let your LIGHT POKeMON shine on LUGIA's heart?",
    heart_ritual = { "Your LIGHT POKeMON gather round the mast's foot. Their glow runs along the broken chains...", "...and into LUGIA's ball." },
    heart_unsealed = "The seal on LUGIA's heart breaks! It can be purified now.",
    heart_open = "LUGIA's heart is open. The chains are only iron now.",
    calm_in = { "The rain has stopped. Over the WHIRL SHOALS the storm is breaking apart.", "Moonlight finds MORROW's ship, riding quiet at anchor." },
    rui_calm = "It was LUGIA all along - its fear was the storm. Now look at the sea, WES. It's calm.",

    -- trainers
    skiff_intro = "Nobody gets near the Captain's ship! Not while I'm watching the shoals!",
    skiff_after = "Blown away... like everything else out here.",
    skiff_beaten = "The Captain pays me to watch. I watched. That's all.",
    vane_intro = "How did you find the back door? Doesn't matter - you're not going up it!",
    vane_after = "You SURFed the shoals AND dived the grotto? ...I'm not paid enough for this.",
    vane_beaten = "Go on up. The Captain will deal with you.",
    gaff_intro = "Hold's off limits! The Captain's cargo is not for sightseers!",
    gaff_after = "Some cargo it turned out to be...",
    gaff_beaten = "The Captain's aft, by the big cage.",
  },
}
