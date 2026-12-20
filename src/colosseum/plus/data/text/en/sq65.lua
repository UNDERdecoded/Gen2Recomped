-- COLOSSEUM+ KYOGRE round 1: original lines of SQ65 "Word to the Shrine" (ns "sq65"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq65",
  lines = {
    title = "Word to the Shrine",
    where = "HOLLOWMERE - the quay and the TIDE SHRINE",
    offer_hint = "Opens once Wes has reached HOLLOWMERE.",
    done_hint = "The ferryman and his daughter speak again.",
    toll_name = "FERRYMAN TOLL",
    maren_name = "ACOLYTE MAREN",
    step_ask = "Talk to FERRYMAN TOLL by the boats",
    step_maren = "Take TOLL's net-mender's whistle up to ACOLYTE MAREN at the TIDE SHRINE",
    step_back = "Bring MAREN's answer down to TOLL",
    toll_ask = {
      "I row the mere. Used to row it twice as often, before those divers paid me for fish and the whole crater turned its back on me.",
      "My girl MAREN went up to the shrine that spring. Haven't spoken since.",
      "This whistle was her mother's. Take it up to her. Don't say anything. Just... give it to her.",
    },
    toll_wait = "She's on the shrine terrace, by the east column. Up the stair past the houses.",
    maren_idle = "The springs never stop, even when the bell is silent. I like to listen to them.",
    maren_whistle = {
      "That's... my mother's whistle. He sent you?",
      "...Tell him the springs still sing the tide-song she taught us. Tell him I hum it every evening. He'll know which one.",
    },
    maren_wait = "Go on - tell him.",
    toll_hears = {
      "The tide-song... every evening?",
      "Then I'll row out under the springs tonight and listen. Thank you, stranger. Take this - it's all a ferryman has worth giving.",
    },
    toll_after = "Maren came down to the quay last night. We didn't say much. We didn't have to.",
    maren_after = "Father rows under the springs now, every evening. The song carries.",
  },
}
