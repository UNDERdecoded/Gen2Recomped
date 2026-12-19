-- COLOSSEUM+ LEGENDS round 8: side quest SQ08 "The Busker's Tune" (ns "sq08"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq08",
  lines = {
    title = "The Busker's Tune",
    where = "PHENAC CITY - FENWICK the busker on the south plaza",
    offer_hint = "A busker on Phenac's south plaza has lost his music.",
    done_hint = "FENWICK's tune for Phenac is finished.",
    fenwick_name = "BUSKER FENWICK",
    step_ask = "Hear out FENWICK the busker on the south plaza",
    step_p1 = "Find a page of music at the outskirts trail's foot",
    step_p2 = "Find a page on the north flats beyond the ridge",
    step_p3 = "Find a page in the pocket behind the brambles (a FIRE-type POKeMON could clear them)",
    step_back = "Bring the pages to FENWICK",
    fenwick_ask = {
      "Ah, an audience! ...No? Well, I'd play for you, but the wind just stole my song.",
      "Three pages - a tune I've been writing for the city, about water in the desert. They blew straight out of the gate.",
      "If you're headed out on the old trail, keep an eye out for them? They're the only copy.",
    },
    fenwick_wait = "You've found {have} of the three pages? Bless you. The rest must still be out on the trail.",
    fenwick_plays = { "All three! Let me see... yes, yes!", "(FENWICK plays the whole tune. It sounds like running water.)" },
    fenwick_thanks = "That one's for you, friend. A tune for every POKeMON - no two play it the same.",
    fenwick_after = "Come back any evening. I play it for the fountain now.",
    got_p1 = "A page of handwritten music, snagged on a cactus!",
    got_p2 = "Another page of music, half buried in the sand!",
    got_p3 = "The last page of music, caught in the hollow out of the wind!",
  },
}
