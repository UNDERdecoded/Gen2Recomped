-- COLOSSEUM+ RANGER round 3: the ranger obstacles' and the new calls' own lines (ns "ranger3"; original text).
return {
  kind = "text", lang = "en", ns = "ranger3",
  lines = {
    relay_look = "A dead machine. Its motor is cold and its lamp is out - it needs a jolt of electricity.",
    relay_done_look = "The machine hums steadily, its lamp glowing.",
    relay_needs = "None of Wes's POKeMON knows an electric move that could power it.",
    relay_party_ask = "{mon} could power it with an electric move. Give it a jolt?",
    relay_fixed = { "{mon} sent a crackling charge into the machine!", "The motor coughed, caught, and hummed back to life!" },
    jet_look = "A burst pipe is gushing water across the way. Nobody could get past that spray.",
    jet_done_look = "The burst pipe is plugged with a cap of solid ice.",
    jet_needs = "None of Wes's POKeMON knows an ice move that could plug it.",
    jet_party_ask = "{mon} could freeze the burst with an ice move. Plug it?",
    jet_fixed = { "{mon} blasted the spray with freezing cold!", "The burst froze solid - the way is clear!" },
    ferry_on = { "{mon} slid into the water beside Wes.", "Wes climbed onto its back! It will carry him while he's on the water." },
    light_on = { "{mon}'s tail blazed with light!", "The darkness rolled back from every corner!" },
  },
}
