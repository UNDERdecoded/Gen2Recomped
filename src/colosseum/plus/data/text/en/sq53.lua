-- COLOSSEUM+ KYOGRE round 6: SQ53 "Lighthouse Keeper" lines (ns "sq53"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq53",
  lines = {
    title = "Lighthouse Keeper",
    where = "SALTWIND ISLES - the lighthouse",
    offer_hint = "The old keeper of the Saltwind Isles' lighthouse has been sitting in the dark since the raiders came.",
    done_hint = "The Isles' lamp burns again. KEEPER BRAM spoke of two winged POKeMON on the far isle that answer only light.",
    step_ask = "Talk to KEEPER BRAM in the Isles' lighthouse",
    step_lamp = "Set the lamp room's mirrors right so the beam reaches the window",
    bram_name = "KEEPER BRAM",
    bram_intro = { "Forty years I've kept this light, and now it's dark. Those divers smashed the lens stand and spun my mirrors round.",
      "The lamp still burns, up the stair. But the beam has to bounce off all three mirrors to reach the seaward window.",
      "My knees won't take the stair today. Would you set them right? Turn each one until the beam goes on to the next." },
    bram_wait = "Lamp, first mirror, second, third, then out the window. Where the beam stops tells you which one's wrong.",
    bram_thanks = { "There she is! I can see the reef from here - every rock. Thank you, young one.", "Take these. A keeper doesn't need much." },
    bram_hint = { "One more thing, since you lit her. On the far isle, past the reef, there are two winged POKeMON - red and blue.",
      "They won't come near a ship, or a net. But when my lamp swings over the water, they fly in the beam. They answer only light." },
    bram_after = "The light's steady. Watch for red and blue wings on the far isle, out past the beam.",
  },
}
