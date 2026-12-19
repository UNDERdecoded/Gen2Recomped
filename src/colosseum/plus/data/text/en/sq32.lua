-- COLOSSEUM+ LEGENDS round 9: side quest SQ32 "Lost Climber" (ns "sq32"; also the gully's type-puzzle lines). Original wording.
return {
  kind = "text", lang = "en", ns = "sq32",
  lines = {
    title = "Lost Climber",
    where = "ECHO RIDGE",
    offer_hint = "Someone is calling from across a gully on Echo Ridge.",
    done_hint = "LARK is off the shelf, and Wes has her spare ESCAPE ROPES.",
    lark_name = "CLIMBER LARK",
    step_hear = "Find out who's calling on Echo Ridge",
    step_rope = "Get a rope across the gully to the shelf (a FLYING-type POKeMON could carry it)",
    step_lark = "Reach LARK on her shelf",
    lark_call = {
      "Hey! Over here! Across the gully!",
      "My rope snapped when I crossed - I've been stuck on this shelf since this morning. If you can get a line over to the post on my side, I can clip in!",
    },
    rope_look = "A deep gully, too wide to jump. On the far side, a rope post with a frayed end hanging from it.",
    rope_hint = "A FLYING-type POKeMON could carry a rope across.",
    rope_solved = "The rope goes taut across the gully - a rope bridge to the shelf!",
    rope_done = "A rope bridge spans the gully.",
    lark_thanks = {
      "You did it! I was starting to plan which rock I'd sleep on.",
      "Here - my spare ESCAPE ROPES. I always carry three. Today I learned I should carry four.",
    },
    lark_off = "I'm heading down to the CENTER for a long sit. Thank you!",
  },
}
