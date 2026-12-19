-- COLOSSEUM+ LEGENDS round 8: side quest SQ07 "Courier's Errand" (ns "sq07"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq07",
  lines = {
    title = "Courier's Errand",
    where = "PHENAC CITY - ODELL the postmaster on the south plaza",
    offer_hint = "Phenac's postmaster is holding something of CORRA's.",
    done_hint = "CORRA has her route book back, and her run is in the journal.",
    odell_name = "POSTMASTER ODELL",
    corra_name = "CORRA",
    step_ask = "See ODELL the postmaster on Phenac's south plaza",
    step_back = "Bring CORRA her ROUTE BOOK",
    odell_ask = {
      "You're helping CORRA? Then do me a favour - she left her ROUTE BOOK on my counter when that crate went missing.",
      "Every stop from the Outskirt Stand to Pyrite is in there. She can't run without it. Take it to her, would you?",
    },
    got_book = "Wes received CORRA's ROUTE BOOK!",
    odell_wait = "CORRA's by the south gate. She'll be lost without that book.",
    odell_after = "Mail's moving again. Phenac runs on letters, you know.",
    corra_book = {
      "My ROUTE BOOK! I've been patting my pockets all morning.",
      "Here - I'll mark my run in your journal: the Outskirt Stand, Phenac, the Pyrite road. If you see my cart, wave me down.",
      "And take these for your trouble.",
    },
    got_route = "CORRA marked her courier route in the journal.",
  },
}
