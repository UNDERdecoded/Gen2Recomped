-- COLOSSEUM+ LEGENDS round 10: side quest SQ37 "Signal Boost" (ns "sq37"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq37",
  lines = {
    title = "Signal Boost",
    where = "THE RELAY STATION",
    offer_hint = "The old Mesa Observatory runs its dome motor off the relay station's spare fuses - Cipher scattered them.",
    done_hint = "The three relay fuses are back with JUNO, and Wes holds the OBSERVATORY KEY.",
    juno_name = "JUNO",
    step_f1 = "Find a relay fuse in the yard's spare-parts bin",
    step_f2 = "Find a relay fuse on the CABLE VAULT's workbench",
    step_f3 = "Find a relay fuse in the ROOF's junction box",
    step_back = "Bring the three relay fuses to JUNO",
    got_f1 = { "A spare-parts bin. Under the bolts: a RELAY FUSE, its tag reading MESA OBSERVATORY.", "A note is taped to the bin: 'Fuses for the dome go back to the caretaker. - the old crew'" },
    got_f2 = "On the workbench, among the solder: another RELAY FUSE tagged MESA OBSERVATORY.",
    got_f3 = "The roof's junction box hangs open. The last RELAY FUSE is still clipped inside.",
    fuse_gone = "Nothing else useful here.",
    juno_fuses = { "Those are the observatory's fuses! Old Marlowe ran the dome on the mesa for thirty years.", "He left me his spare key when his eyes went. Here - you'll get more use out of the stars than I will." },
    got_key = "Wes received the OBSERVATORY KEY!",
    juno_fuses2 = "The dome's up on the far mesa, past Starfall. Nobody's opened it in years.",
  },
}
