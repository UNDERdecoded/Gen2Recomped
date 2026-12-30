-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4): side quest SQ71 "The Lost Shift" (ns "sq71"; quests/sq71.lua). Original wording.
return {
  kind = "text", lang = "en", ns = "sq71",
  lines = {
    title = "The Lost Shift",
    where = "THE BRIGHTVEIN B1 - MINER OLIN in the lamp room",
    offer_hint = "MINER OLIN, freed in the B1 lamp room, may have more to ask.",
    done_hint = "OLIN's whole shift is free.",
    olin_name = "MINER OLIN",
    step_ask = "Talk to MINER OLIN in the B1 lamp room",
    step_free = "Free the rest of OLIN's shift - BETTE, TOMAS, REN and GUS - then tell OLIN",
    step_back = "Tell OLIN his shift is free",
    olin_ask = { "Kid... before you go. There were five of us on the night shift. They took the other four deeper.", "BETTE, young TOMAS DELL, REN and old GUS. If you find them - cut them loose. Then come tell me." },
    olin_wait = "You've found {have} of the four. Keep going, kid - they're down there somewhere.",
    olin_thanks = { "All four? Free?", "Here. My wife packed this for my lunch tin forty years ago, for luck. It's yours now." },
    olin_done = "The whole shift, out in the air again. I owe you a lifetime of luck.",
    bag_full = "Your bag's full. Make room and come back - I'm not going anywhere.",
  },
}
