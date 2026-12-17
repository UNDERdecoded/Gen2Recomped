-- COLOSSEUM+ round 11: original lines of the main quest "Survey Lines" (ns "hm_rock_climb").
return {
  kind = "text", lang = "en", ns = "hm_rock_climb",
  lines = {
    where = "CINDERSTEP (below the Ember Station's terrace)",
    offer_hint = "Opens after the credits. PELL waits below the Ember Station in CINDERSTEP, up the Valley Road past Mt. Battle.",
    pell_name = "PELL",
    step_ask = "Talk to PELL outside the Ember Station",
    step_stake1 = "Drive the first survey stake",
    step_stake2 = "Drive the second survey stake",
    step_stake3 = "Drive the third survey stake",
    step_back = "Go back to PELL",
    pell_ask = {
      "You're a strong trainer, right? I'm PELL, the station's geologist. The mountain moved last night and my survey lines are off.",
      "I need three new stakes driven at the marked spots on the town's tiers - by the lower plaza, by the smith's corner and up by the crater pool. Look for the survey flags. Would you?",
    },
    pell_waiting = "The survey flags mark the spots. Three stakes, please!",
    stake_set = "You drive a survey stake into the ground beside the flag. Thunk!",
    pell_thanks = "All three readings are in! The mountain's settled. Here - you'll need this more than my old knees do.",
    pell_explain = {
      "That's HM05, ROCK CLIMB. With TAMAR's CINDER BADGE, a POKeMON that knows it can climb the stepped rock faces of ORRE.",
      "Teach it from your bag's TMs pocket. HMs can be used again and again.",
    },
    pell_rest_ask = "Rest a while in the station's bunk room?",
    pell_rested = "You take a rest. Your POKeMON are full of energy again!",
    pell_after = "My stakes are holding steady. Good work, partner.",
  },
}
