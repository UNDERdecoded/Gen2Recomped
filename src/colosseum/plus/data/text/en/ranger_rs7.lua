-- COLOSSEUM+ RANGER round 4: original lines of RANGER SPOT 7's main quest "The Sunken Trap" (ns "ranger_rs7").
return {
  kind = "text", lang = "en", ns = "ranger_rs7",
  lines = {
    where = "R11 THE COAST ROAD (the ranger jetty by the fishing shack's lagoon)",
    offer_hint = "Opens with the FLOE BADGE. A ranger keeps a jetty post at the lagoon by the fishing shack on the Coast Road.",
    marek_name = "RANGER MAREK",
    step_ask = "Talk to RANGER MAREK at the Cove Jetty post",
    step_cages = "Open the three TRAP CAGES pulled up from the lagoon",
    step_diver = "Find the diver who set the traps",
    step_back = "Go back to RANGER MAREK",
    marek_ask = {
      "Ahoy. MAREK, ORRE FIELD RANGERS - the Cove Jetty post. Mind the nets.",
      "Someone's been sinking trap cages in the lagoon and hauling them up at night, full of water POKeMON.",
      "Three of them are up on the shore right now, waiting to be collected. Get them open before the diver comes back?",
    },
    marek_waiting = "That's {n} of the three cages open. The others will be along the lagoon shore.",
    marek_diver = "All three open! The diver who set them won't be happy. Watch the water.",
    marek_thanks = "A RUSTFANG diver - and you beat them on their own beach. KINGDRA, show Wes your thanks.",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALL DIVE! (While Wes is out on the water, a deep patch offers DIVE - and DIVE brings him back up.)",
    marek_explain = {
      "When you're out on the water over a deep, dark patch, send up a signal. KINGDRA will take you down.",
      "And it'll bring you back up again through any shaft of light from below.",
    },
    marek_after = "The lagoon's quiet. Good water, good POKeMON. Thank you, Wes.",
    cage_found = "A trap cage full of frightened water POKeMON... Wes cut the ropes, and they slipped back into the lagoon!",
    cages_all = "That's all three CAGES open. Time to tell RANGER MAREK.",
    diver_name = "RUSTFANG DIVER WRASSE",
    diver_intro = "Those were MY cages! Do you know how cold that water is at night?",
    diver_beaten = "Glub... sunk again.",
    diver_after = "Fine. I'll go fish somewhere with fewer rangers.",
  },
}
