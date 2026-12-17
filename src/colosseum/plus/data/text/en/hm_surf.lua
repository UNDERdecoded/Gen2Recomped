-- COLOSSEUM+ round 9: original lines of the main quest "The Last Ferry" (ns "hm_surf").
return {
  kind = "text", lang = "en", ns = "hm_surf",
  lines = {
    where = "PHENAC CITY (the reservoir edge)",
    offer_hint = "Opens once Phenac's troubles reach the Under. JOSS waits by the city's water.",
    joss_name = "JOSS",
    step_ask = "Talk to JOSS by Phenac's water",
    step_whistle = "Find the ferry POKeMON's whistle",
    step_valve = "Open the reservoir valve",
    step_back = "Go back to JOSS",
    joss_ask = {
      "Before the city grew, a LAPRAS ferried people across the old reservoir. Grandpa kept the ferry machine that taught its SURF.",
      "I want to take her out one last time, but I've lost her whistle somewhere in the plaza, and the reservoir valve's been shut for years. Help me?",
    },
    joss_whistle = "The whistle must be somewhere in the plaza. It's brass, about this long.",
    joss_valve = "The whistle! Now the valve - it's the big wheel by the water's edge.",
    joss_ride = "Listen to that water flow... and there she comes when I whistle. One last ride - hop on! ...Thanks. That was the best ride of my life. The machine's yours.",
    joss_explain = {
      "That's HM04, the old ferry's SURF. With my sister's CURRENT BADGE, a POKeMON that knows it can carry you across water.",
      "It's in your BAG with the TMs. It never wears out.",
    },
    joss_after = "Ilka says the pumps have never run better. Must be the company.",
    whistle_found = "Something brass glints by the fountain... the ferry whistle!",
    valve_stuck = "A big valve wheel, rusted shut. Maybe JOSS knows the trick.",
    valve_ask = "The reservoir valve. Put your back into it and turn?",
    valve_open = "The wheel creaks round... water rushes into the old reservoir!",
  },
}
