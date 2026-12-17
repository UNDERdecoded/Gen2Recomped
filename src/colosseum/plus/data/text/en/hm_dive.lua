-- COLOSSEUM+ round 11: original lines of the main quest "The Sunken Net" (ns "hm_dive").
return {
  kind = "text", lang = "en", ns = "hm_dive",
  lines = {
    where = "SALTWIND COVE (the jetty)",
    offer_hint = "Opens after the credits. CORA waits on Saltwind Cove's jetty.",
    cora_name = "CORA",
    step_ask = "Talk to CORA on the jetty",
    step_net1 = "Find the first piece of Cora's net",
    step_net2 = "Find the second piece of Cora's net",
    step_net3 = "Find the third piece of Cora's net",
    step_thief = "Beat the net thief",
    step_back = "Go back to CORA",
    cora_ask = {
      "I'm CORA. I dive for the cove. Last night someone cut my net loose - three pieces washed up around the cove.",
      "And the rest? A thief's been selling nets down by the boats. Get my pieces back and teach that thief a lesson?",
    },
    cora_waiting = "Three pieces of net, and that thief. Thanks for helping!",
    net_found = "A tangle of torn fishing net, knotted the Saltwind way. One of CORA's pieces!",
    cora_thanks = "That's all of it! I can mend this. You've earned the old diving machine - my father's.",
    cora_explain = {
      "That's HM07, DIVE. With MAREN's FLOE BADGE, a POKeMON that knows it can take you down into the darker deep water.",
      "Teach it from your bag's TMs pocket. The sea's full of secrets down there.",
    },
    cora_rest_ask = "Want to rest in the divers' hut before you go?",
    cora_rested = "You rest in the divers' hut. Your POKeMON are full of energy again!",
    cora_after = "My net's mended and the catch is good. See you under the waves!",
    thief_name = "NET THIEF RASK",
    thief_intro = "Hey! These nets are mine now. Finders keepers!",
    thief_beaten = "Fine, fine! Take the stupid net!",
    thief_after = "I'm going straight... probably.",
  },
}
