-- COLOSSEUM+ round 11: original lines of the main quest "Clear Skies" (ns "hm_defog").
return {
  kind = "text", lang = "en", ns = "hm_defog",
  lines = {
    where = "MT. BATTLE (the plaza)",
    offer_hint = "Opens after the credits. OLD TOBIN waits on Mt. Battle's plaza.",
    tobin_name = "OLD TOBIN",
    step_ask = "Talk to OLD TOBIN at Mt. Battle",
    step_bell = "Find Tobin's lookout bell",
    step_flock = "Count the SWABLU flock on the east lawn",
    step_back = "Go back to OLD TOBIN",
    tobin_ask = {
      "Ah, young one. Fifty years I've rung my lookout bell when the valley fog came in. Now I've gone and dropped it somewhere on this plaza.",
      "And the SWABLU flock - they roost on the lawn when fog's coming. Count them for me, and find my bell?",
    },
    tobin_waiting = "The bell, and the SWABLU count. My old eyes can't manage the hill anymore.",
    bell_found = "Half buried in the grass: a small brass bell with a worn rope. TOBIN's lookout bell!",
    flock_counted = "A flock of SWABLU dozes on the ledge... seven, eight, nine. Nine SWABLU.",
    tobin_thanks = "Nine! Then the fog will lift by morning. And my bell! Here - my grand-niece WREN would want you to have this.",
    tobin_explain = {
      "That's HM06, DEFOG. With WREN's GALE BADGE, a POKeMON that knows it can blow away the thickest fog.",
      "Teach it from your bag's TMs pocket. It's yours to keep.",
    },
    tobin_rest_ask = "Sit by my fire a while, young one?",
    tobin_rested = "You rest by TOBIN's little fire. Your POKeMON are full of energy again!",
    tobin_after = "Clear skies today. I can see all the way to Mt. Battle.",
  },
}
