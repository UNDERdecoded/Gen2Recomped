-- COLOSSEUM+ LEGENDS round 5: original lines of the KEY QUEST "The Yard Key" (ns "lq03k"; LQ03's area key, the YARD KEY).
-- All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "lq03k",
  lines = {
    title = "The Yard Key",
    where = "R4 (the IRONHOLLOW DEPOT SPUR)",
    offer_hint = "Opens with THE KILN CAR: once the trouble in the Under is settled and Wes holds three circuit badges. The depot's old switchwoman waits at the spur gate.",
    done_hint = "The YARD KEY opens the IRONHOLLOW DEPOT spur gate.",
    dorrit_name = "SWITCHWOMAN DORRIT",
    lookout_name = "SNAGEM LOOKOUT",
    step_ask = "Ask SWITCHWOMAN DORRIT why the depot spur is chained",
    step_box = "Uncover the yard's old key box by the road (a FIGHTING-type POKeMON can smash the crate on it)",
    step_lookout = "Take the YARD KEY back from the SNAGEM LOOKOUT watching the road",
    step_key = "Bring the YARD KEY to SWITCHWOMAN DORRIT",
    dorrit_ask = {
      "Forty years I threw the switches in that yard, and now I can't get through my own gate. I'm DORRIT.",
      "Smugglers came in on the night freight. Chained the spur and dumped a crate on our old key box so nobody could get at it.",
      "My hands won't shift that crate. Yours might, with the right sort of help. The box is just up the road from here.",
    },
    dorrit_wait = "The key box is by the road, under the crate with the SNAGEM paint on it. You'll want a strong POKeMON.",
    dorrit_lookout = "Empty, and a SNAGEM tag on the hook? Then the key's on one of them. They keep a lookout further up the road.",
    dorrit_key = {
      "That's it - the old spike fob. I'd know it in the dark.",
      "Old HENNICK minds the yard inside these days. If something's hot in there, he'll have felt it. Go on.",
    },
    got_key = "{player} received the YARD KEY! It went into the KEY ITEMS pocket.",
    dorrit_go = "Mind the kiln yard. Those cars weren't built to be lived in, and something's living in one.",
    dorrit_after = "The spur's yours. I'll keep the road side.",
    lookout_intro = "Hey - you came from the key box. Then you know what I'm holding. Walk away!",
    lookout_after = "Ugh... KILNER's going to skin me. Take the key.",
    lookout_beaten = "I've got nothing else. The boss has the rest.",
    crate_look = "A Snagem crate sits on top of an old steel key box. SNAGEM is painted across it.",
    crate_hint = "A FIGHTING-type POKeMON could smash it.",
    crate_done = "The key box stands open. The YARD KEY's hook is empty - a SNAGEM tag hangs on it instead.",
  },
}
