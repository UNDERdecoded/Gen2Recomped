-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): original lines of "The Old Moves" - a legendary remembers a move at its capture spot
-- (ns "gtutor"; plus/legends/GemCrafts2). All writing is ours.
return {
  kind = "text", lang = "en", ns = "gtutor",
  lines = {
    title = "The Old Moves",
    where = "A LEGENDARY'S OLD HOME",
    isca_name = "DR. ISCA",
    isca_from = "DR. ISCA (AERIE II)",
    offer_hint = "DR. ISCA thinks a legendary brought home again with its gem may remember a move it was never taught.",
    done_hint = "Every legendary remembered its old move at its old home. Every gem is still whole.",
    step_first = "Bring a purified legendary to its capture spot again, its gem in your bag",
    step_hint = "Any legendary's old home: walk there with it in your party and its gem in the bag.",
    mail_subject = "A move from before",
    mail_body = { "Wes - your homecoming data is extraordinary. The legendary's readings spiked at the spot it was held, and again near its gem.",
      "I believe the two together could wake a move it knew before it was ever caught. Take it home once more with its gem. - ISCA" },
    remember = { "{mon} looks round its old home. The {gem} in your bag hums - and {mon}'s eyes go far away, remembering.", "{mon} wants to learn {move}!" },
    forget = { "{mon} knows four moves. Forget one for {move}?" },
    learned = { "{mon} learned {move}! The {gem} is still in your bag, whole." },
    known = { "{mon} already knows {move}. It looks content just to be home." },
    later = { "{mon} lets the memory go for now. Bring it home again another time." },
  },
}
