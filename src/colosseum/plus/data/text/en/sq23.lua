-- COLOSSEUM+ LEGENDS round 7: side quest SQ23 "Quill's Lamp" (ns "sq23"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq23",
  lines = {
    title = "Quill's Lamp",
    where = "PYRITE TOWN - MARA QUILL at the RUSTGATE MINE HEAD",
    offer_hint = "MARA QUILL worked the Rustgate Mine for forty years.",
    done_hint = "MARA has her old lamp back.",
    mara_name = "MARA QUILL",
    step_ask = "Talk to MARA QUILL at the mine head",
    step_lamp = "Find MARA's old lamp at the bottom of the HAULAGE SHAFT",
    step_back = "Bring the lamp to MARA",
    mara_ask = {
      "Forty years I worked the Rustgate. The day they closed it, I hung my lamp on the hook at the bottom of the shaft and walked out.",
      "Silly, I know. If you're going down there anyway... I'd like it back.",
    },
    mara_wait = "The hook's by the bottom station of the haulage shaft. An old brass carbide lamp.",
    mara_thanks = {
      "My lamp! Still got the dent from the No. 3 roof fall. Thank you, dear.",
      "Here - my old GEODUDE. It followed me through every drift in that mine. It'll be happier digging with you than sitting in my yard.",
    },
    geodude_joined = "The GEODUDE joins Wes!",
    geodude_pc = "Wes's party is full - the GEODUDE was sent to the PC.",
    geodude_full = "The GEODUDE will wait with MARA for now.",
    mara_after = "I'll hang it in the lamp house where it belongs.",
    got_lamp = "An old brass carbide lamp hangs on a hook by the station. Wes takes MARA's LAMP.",
  },
}
