-- COLOSSEUM+ LEGENDS round 11: side quest SQ38 "Under Market Debts" (ns "sq38"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq38",
  lines = {
    title = "Under Market Debts",
    where = "THE IRONHOLLOW FREIGHT PLATFORM",
    offer_hint = "A bookkeeper from the Under's back-street market is waiting on the freight platform for a man who owes everybody.",
    done_hint = "FENN paid up and MERRIT gave Wes the market's MARKET CARD.",
    merrit_name = "MERRIT",
    fenn_name = "FENN",
    step_ask = "Hear MERRIT out on the freight platform",
    step_fenn = "Find FENN, the stowaway, somewhere on the freight",
    step_back = "Take FENN's money back to MERRIT",
    merrit_ask = { "You there. I keep the books for the stalls in the Under's back streets. Somebody owes every one of them.", "FENN. A porter. Ran up a slate from the noodle cart to the battery stall and stowed away on this freight to skip it. If you run across him, tell him the market remembers." },
    merrit_wait = "FENN's on that train somewhere, I'd bet my ledger on it.",
    merrit_paid = { "He paid? All of it? Well. Somebody finally put the fear of the market into him.", "The stallholders will want to thank you. Here - with this card, every stall in the back streets knows you're a friend." },
    got_card = "Wes received the MARKET CARD!",
    merrit_bye = "And take this too. Merchants always keep a little gold in the till.",
    merrit_after = "Show the MARKET CARD in the back streets. They'll know you - every mart down here knocks a tenth off for a friend of the market.",
    fenn_shoo = "Shh! I'm not here! I'm cargo!",
    fenn_caught = { "Oh no. MERRIT sent you, didn't he? He always finds out.", "...Fine. FINE. Here. It's everything I owe. Tell them I'm sorry about the noodle cart." },
    fenn_pays = "FENN handed over a fat roll of notes for the market.",
  },
}
