-- COLOSSEUM+ POSTGAME round 2: original lines of SQ48 "Jory's Way Out" (ns "sq48"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq48",
  lines = {
    title = "Jory's Way Out",
    where = "THE SNAGEM HIDEOUT - JORY's old locker in the bunk room",
    offer_hint = "JORY, once he is out of the vault pens.",
    done_hint = "JORY's go-bag held the gang's LEDGER.",
    jory_name = "JORY",
    step_ask = "Hear what JORY left behind",
    step_bag = "Fetch JORY's go-bag from his old locker in the bunk room (the halls' north-east)",
    jory_ask = { "Wes - one thing. My go-bag's still in my old locker in the bunk room.", "There's a book in it I took off GONZAP's desk. Their LEDGER. Everything they ever stole, and where from. Bring it." },
    locker = "JORY's old locker. A canvas go-bag is wedged behind the door.",
    ledger = { "Inside: a NUGGET, a photo of the gang, and a fat ledger in GONZAP's hand.", "THE GANG'S LEDGER: years of jobs. Three of them are marked VAULT - SEALED - LATER: under SABLE FLATS, in HIGHMESA's cold caves, and in RUSTGATE." },
  },
}
