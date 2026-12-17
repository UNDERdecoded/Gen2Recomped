-- COLOSSEUM+ round 9: original lines of the main quest "Lamps of the Under" (ns "hm_flash").
return {
  kind = "text", lang = "en", ns = "hm_flash",
  lines = {
    where = "THE UNDER (the market)",
    offer_hint = "Opens once Wes reaches the Under. TAM, the lamplighter's apprentice, waits in the market.",
    tam_name = "TAM",
    step_ask = "Talk to TAM in the Under's market",
    step_lamps = "Relight the four dead lamps around the Under",
    step_oil = "Find the stolen lamp oil",
    step_back = "Go back to TAM",
    tam_ask = {
      "Oh no, oh no... Four of the Under's lamps have gone out, and somebody nicked my can of lamp oil!",
      "Miss ODILE trusted me with the lamps. Could you relight the dead ones? They're the dark posts around the market. And keep an eye out for my oil can!",
    },
    tam_waiting = "There are still dead lamps around the market. Just give each one a turn of the key.",
    tam_oil = "All four lamps lit! But without the oil they won't last the night...",
    tam_thanks = "My oil can! And every lamp burning! Miss ODILE would be proud. Here - she said this should go to whoever helped.",
    tam_explain = {
      "That's the old FLASH machine. With the LANTERN BADGE, a POKeMON that knows it can light the darkest cave.",
      "It's in your BAG with the TMs: HM03. It never wears out.",
    },
    tam_after = "The lamps have never burned so bright!",
    lamp_lit = "A dead lamp. Wes turned its key... the flame caught!",
    lamps_all = "That's all four lamps relit. Better tell TAM.",
    oil_found = "A dented can tucked behind a crate - TAM's lamp oil! Some peon must have stashed it here.",
  },
}
