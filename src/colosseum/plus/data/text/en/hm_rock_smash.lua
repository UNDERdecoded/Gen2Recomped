-- COLOSSEUM+ round 7: original lines of the main quest "The Quarry Machine" (ns "hm_rock_smash").
return {
  kind = "text", lang = "en", ns = "hm_rock_smash",
  lines = {
    where = "PYRITE ORE HALL (lobby)",
    offer_hint = "Opens once Pyrite's own troubles are over. MARA QUILL waits in the Pyrite Ore Hall's lobby.",
    mara_name = "MARA QUILL",
    step_ask = "Talk to MARA QUILL in the Ore Hall's lobby",
    step_find = "Find her machine case on the sorting floor",
    step_back = "Bring the case back to MARA",
    mara_no_badge = "Forty years in the quarries, me. Win the foreman's STRATA BADGE, youngster, then we'll talk machines.",
    mara_ask = {
      "That's Brant's badge! Then you've earned a look at my old ROCK SMASH machine.",
      "Trouble is, I left its case on the sorting floor and these knees don't do stairs. Fetch it for me? Green-grey case, by the leader's dais.",
    },
    mara_ask_early = {
      "A new face in the Ore Hall! Forty years in the quarries, me, and I still keep the old work machines.",
      "I left my ROCK SMASH machine's case on the sorting floor and these knees don't do stairs. Fetch it for me? Green-grey case, by the leader's dais.",
      "Mind you, out in the field it only answers to a trainer with the foreman's STRATA BADGE.",
    },
    mara_waiting = "The case is on the sorting floor, by the dais. Can't miss it.",
    case_found = "A battered green-grey case with MARA's initials scratched on the lid. Better take it back to her.",
    mara_thanks = "That's the one! Still smells of rock dust. Here, this is what's inside.",
    mara_explain = {
      "That HM teaches ROCK SMASH. With the STRATA BADGE, a POKeMON that knows it can split cracked rocks out in the field.",
      "The machine never wears out. Use it as often as you like.",
    },
    mara_bag = "It's in your BAG now, with the TMs: HM01. Use it on a POKeMON whenever you like.",
    mara_teach_now = "Want me to teach it to one of your POKeMON right now?",
    mara_bye = "There's a cracked rock blocking the passage behind the foreman. Go and see what's past it.",
    mara_after = "Rock dust and good POKeMON. That's all a miner needs.",
  },
}
