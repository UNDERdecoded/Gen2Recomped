-- COLOSSEUM+ RANGER round 4: original lines of RANGER SPOT 8's main quest "The Rangers' Crest" (ns "ranger_rs8").
return {
  kind = "text", lang = "en", ns = "ranger_rs8",
  lines = {
    where = "R13 THE STAR TRAIL (the MESA WATCH, the rangers' head post by the stargazers' van)",
    offer_hint = "Opens with the CREST BADGE. The head ranger keeps the MESA WATCH on the Star Trail.",
    audra_name = "HEAD RANGER AUDRA",
    step_ask = "Talk to HEAD RANGER AUDRA at the Mesa Watch",
    step_beacons = "Light the three SIGNAL BEACONS of the Mesa Watch",
    step_audra = "Show HEAD RANGER AUDRA what you can do",
    step_back = "Receive the RANGER CREST",
    audra_ask = {
      "So you're Wes. Every post from the Mine Road to the Coast has been talking about you. I'm AUDRA KESTREL - I head the ORRE FIELD RANGERS.",
      "Once a season we send a signal from this watch to every post at once. Tonight it's yours to send.",
      "Light the three SIGNAL BEACONS around the Watch. When every post answers, come back to me.",
    },
    audra_waiting = "{n} of the three beacons are lit. Every post is watching the sky - don't keep them waiting.",
    audra_battle = {
      "Listen - every post is answering. The Mine Road, the Valley, the Lab Track, the Oasis, the Rim, the Windward, the Jetty...",
      "One more thing, the old way: a ranger earns the CREST by showing the head ranger what they can do. Ready?",
    },
    audra_lost = "Not yet, Wes. Rest your team and come back when you're ready.",
    audra_crest = { "You fight for your POKeMON, and they fight for you. That's a ranger.", "Wes, this is yours." },
    crest_got = "Wes received the RANGER CREST! (Every RANGER CALL is his now, wherever he is, and the crest marks him as a friend of the rangers.)",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALL SOAR! (When no POKeMON with Wes knows FLY, the FLY prompt outdoors offers SOAR.)",
    audra_explain = {
      "Outdoors, send up a signal and my SKARMORY will carry you to any place you've been.",
      "The CREST does the rest: every post's partner will answer you now. And there are places in Orre that only open to a trainer with every badge and the CREST... you'll know them when you see them.",
    },
    audra_after = "Every post answers to that CREST. Wear it well, Wes.",
    beacon_look = "A SIGNAL BEACON of the Mesa Watch.",
    beacon_lit_look = "The SIGNAL BEACON burns bright against the sky.",
    beacon_found = "Wes lit the SIGNAL BEACON! Far off across the desert, an answering light flickers.",
    beacons_all = "All three BEACONS are lit, and every post is answering. Time to see HEAD RANGER AUDRA.",
    audra_intro = "Show me how you and your POKeMON work together.",
    audra_beaten = "That's how it's done. Well fought.",
    audra_after_battle = "Come and get your CREST.",
  },
}
