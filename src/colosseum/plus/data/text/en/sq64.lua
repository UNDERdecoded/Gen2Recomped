-- COLOSSEUM+ KYOGRE round 1: original lines of SQ64 "Lamps for the Mere" (ns "sq64"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq64",
  lines = {
    title = "Lamps for the Mere",
    where = "HOLLOWMERE - the quay",
    offer_hint = "Opens once Wes has reached HOLLOWMERE.",
    done_hint = "The quay's lamps glow again.",
    wren_name = "LAMPLIGHTER WREN",
    step_ask = "Talk to LAMPLIGHTER WREN on the quay",
    step_shell1 = "Find a loose GLOWSHELL in the MERE TUNNEL's siphon",
    step_shell2 = "Find a loose GLOWSHELL at the BLACKWATER TRENCH's fork",
    step_shell3 = "Find a loose GLOWSHELL by the MERE POOL",
    step_back = "Bring the three GLOWSHELLS to WREN",
    wren_ask = {
      "These lamps used to burn with GLOWSHELLS - the shells of the anemones down in the tunnel. Once they wash loose they glow for a year.",
      "Nobody goes down there now, not with those divers about. If you come across three loose ones, I'd light the whole quay with them.",
    },
    wren_count = "{n} of three GLOWSHELLS so far. They're easy to spot - they're the only light down there that doesn't move.",
    wren_thanks = { "Three! Look at them...", "There. The quay is lit again. Take these - pearls from the mere's bed. My thanks." },
    wren_after = "Every night they glow a little bluer. I think they miss the deep.",
    shell_found = "A loose GLOWSHELL, lying in the silt and shining softly. ({n} of 3)",
  },
}
