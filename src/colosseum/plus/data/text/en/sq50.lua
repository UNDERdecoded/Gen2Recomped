-- COLOSSEUM+ GROUDON round 2: original lines of SQ50 "Dry Wells" (ns "sq50"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq50",
  lines = {
    title = "Dry Wells",
    where = "The CONTAINMENT HALL - the drain's three pumps",
    offer_hint = "Opens once the containment hall's drain is taken over.",
    done_hint = "The wells of PHENAC, PYRITE and AGATE are filling again.",
    step_v1 = "Open the PHENAC line's reversal valve (the west pump)",
    step_v2 = "Open the PYRITE line's reversal valve (the east pump)",
    step_v3 = "Open the AGATE line's reversal valve (the north pump)",
    valve_locked = { "A reversal valve stencilled \"{town} LINE\".", "It is chained shut to the drain's own board. Not while KESSIT's drain runs." },
    valve_ask = "The {town} LINE's reversal valve. Open it and send the heat back up?",
    valve_turned = "The valve spins free. Deep in the rock something thuds - and the line to {town} starts to tick as it warms.",
    valve_open = "The {town} LINE runs warm and steady.",
    valve_count = "{n} of the three lines turned back.",
    wells_rising = {
      "The survey radio on the pump crackles: \"...HALE? HALE, this is the PHENAC well. The gauge is MOVING. Pyrite and Agate say the same!\"",
      "\"Whoever turned those lines - the well-keepers want them to have this.\"",
      "Wes got two RARE CANDIES.",
    },
  },
}
