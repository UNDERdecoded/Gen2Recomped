-- COLOSSEUM+ LEGENDS round 9: side quest SQ33 "Valley Mail" (ns "sq33"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq33",
  lines = {
    title = "Valley Mail",
    where = "AGATE VILLAGE - MARGIT, by the village's west houses",
    offer_hint = "OLD TOBIN has a letter he has put off sending for years.",
    done_hint = "TOBIN's letter reached MARGIT in Agate.",
    tobin_name = "OLD TOBIN",
    margit_name = "MARGIT",
    step_letter = "Take OLD TOBIN's letter",
    step_margit = "Deliver the letter to MARGIT in Agate Village",
    tobin_letter = {
      "Before you go - would you carry something down to Agate for me? A letter, for MARGIT. We walked these trails together once.",
      "I've written it a dozen times over the years. This time I'm sending it. Tell her the trail's open again.",
    },
    got_letter = "Wes took OLD TOBIN's letter.",
    margit_hello = "Agate's a fine place to rest your feet. Are you two travelling far?",
    margit_letter = {
      "A letter? From... TOBIN? That old goat. Twenty years and not a word, and now he sends it with a courier!",
      "...The valley trail's open again? He walked it? No - you walked it for him. Of course you did.",
      "Here. A courier gets paid - that's how it was done on the mountain.",
    },
    margit_reply = "Tell him I'll come up when the weather turns. And tell him to answer his door this time.",
    margit_after = "I've started a reply. It's only taken me one afternoon - unlike some people.",
  },
}
