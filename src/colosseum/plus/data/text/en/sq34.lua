-- COLOSSEUM+ LEGENDS round 10: side quest SQ34 "Static on the Line" (ns "sq34"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq34",
  lines = {
    title = "Static on the Line",
    where = "THE RELAY STATION",
    offer_hint = "JUNO has been logging Cipher's static for weeks. The station's code racks might print the day's code words.",
    done_hint = "JUNO cracked the static with the station's three code words.",
    juno_name = "JUNO",
    step_c1 = "Read the code rack in the SIGNALS HALL",
    step_c2 = "Read the code rack in the CABLE VAULT",
    step_c3 = "Read the code rack in the MAST TOWER",
    step_back = "Bring the three code words to JUNO",
    got_c1 = { "A code rack, still printing. The tape ends in one word, ringed in pencil: DUNE.", "That's one of the day's code words." },
    got_c2 = "Another code rack, its tape curled on the floor. The ringed word: LANTERN.",
    got_c3 = "The tower's code rack, bolted to the lattice. The ringed word: KESTREL.",
    rack_read = "The code rack's tape has already been read.",
    juno_codes = { "DUNE, LANTERN, KESTREL... that's the key! Every burst starts with one of the three.", "Give me a minute - yes. 'LANTERN at the lab, KESTREL at the depot...' I can read the whole archive now. The rangers will want it." },
    juno_codes2 = "Here - a PP MAX. For an ear like yours.",
  },
}
