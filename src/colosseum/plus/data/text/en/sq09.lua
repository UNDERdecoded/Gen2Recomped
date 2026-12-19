-- COLOSSEUM+ LEGENDS round 8: side quest SQ09 "Lost Purse" (ns "sq09"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq09",
  lines = {
    title = "Lost Purse",
    where = "PHENAC CITY - NELL on the south plaza's west walk",
    offer_hint = "Someone on Phenac's south plaza has been robbed.",
    done_hint = "NELL has her purse back.",
    nell_name = "NELL",
    step_ask = "Talk to NELL on the south plaza's west walk",
    step_purse = "Find NELL's purse (the man in the Cipher suit went out of the gate)",
    step_back = "Return the purse to NELL",
    nell_ask = {
      "Oh, it's hopeless. A man in one of those Cipher suits bumped into me by the gate, and now my purse is gone.",
      "He went straight out onto the sand. Who would follow anyone out THERE?",
    },
    nell_wait = "A little blue purse with a shell clasp. He went out of the south gate, toward the dunes.",
    nell_thanks = { "My purse! And everything still in it!", "Here, take these - I won them at the stadium and I never use them." },
    got_coupons = "Wes received 300 POKe COUPONS!",
    nell_after = "I hold on to my purse with both hands now. Thank you again.",
    sack_guarded = "A lumpy sack of loot beside the tent. DACE is right there by the fire.",
    sack_found = "DACE's loot sack: a watch, a fishing reel... and a little blue purse with a shell clasp. That must be NELL's!",
  },
}
