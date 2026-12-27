-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4): side quest SQ73 "Lamp Oil" (ns "sq73"; quests/sq73.lua). Original wording.
return {
  kind = "text", lang = "en", ns = "sq73",
  lines = {
    title = "Lamp Oil",
    where = "THE BRIGHTVEIN B2 - MINER BETTE in the sunshaft chamber",
    offer_hint = "MINER BETTE, freed in the sunshaft chamber, may have more to ask.",
    done_hint = "BETTE's old lamp burns again.",
    bette_name = "MINER BETTE",
    step_ask = "Talk to MINER BETTE in the sunshaft chamber",
    step_oil = "Find lamp oil - the Cipher generator's fuel drums in B3",
    step_back = "Bring the oil to BETTE",
    bette_ask = { "Could I ask one more thing? This brass lamp was my father's. It's gone dry.", "The only oil down here is Cipher's - their generator's fuel drums, down in the drowned seam." },
    bette_wait = "The generator nook in B3, past the sump. The drums by the generator.",
    bette_thanks = { "Oh, it catches! Look at that flame.", "Take this. Father hung it on the lamp so we'd hear each other in the dark." },
    bette_done = "Every time it flickers I think of him. And of you, now.",
    bag_full = "Your bag's full. Make room - I'll keep it safe.",
    drums_look = "Cipher fuel drums, stencilled ORRE MINERAL SURVEY CO.",
    got_oil = "You fill a flask from the fuel drums. Lamp oil for BETTE!",
  },
}
