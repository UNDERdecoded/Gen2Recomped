-- COLOSSEUM+ RANGER round 1: original lines of RANGER SPOT 1's main quest "Rockfall on the Mine Road" (ns "ranger_rs1").
return {
  kind = "text", lang = "en", ns = "ranger_rs1",
  lines = {
    where = "R4 THE MINE ROAD (the ranger post at the RUSTGATE MINE CAMP)",
    offer_hint = "Opens with the STRATA BADGE. A ranger waits at the post by R4's RUSTGATE MINE CAMP.",
    tess_name = "RANGER TESS",
    step_ask = "Talk to RANGER TESS at the Mine Road post",
    step_flares = "Find Tess's three SIGNAL FLARE cases around the camp",
    step_blaster = "Stop whoever set off the rockfall",
    step_back = "Go back to RANGER TESS",
    tess_ask = {
      "Easy there! Mind the loose stones. I'm TESS, ORRE FIELD RANGERS - this stretch of the Mine Road is my patch.",
      "Somebody blasted the cliff above my post last night. The rockfall flattened my tent and scattered my SIGNAL FLARE cases all over the camp.",
      "Without those flares my MACHOKE can't find me when a hiker's in trouble. Could you round up the three cases for me?",
    },
    tess_waiting = "That's {n} of the three flare cases. The rockfall threw them right across the camp.",
    tess_blaster = "The flares are all here - thank you! But whoever blasted that cliff is still about. Blasting caps and fresh tracks, heading for the road...",
    tess_thanks = "You stopped the blaster? A RUSTFANG poacher, scaring POKeMON out of the rocks to net them... Orre owes you one, and so do I.",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALL SMASH! (When no POKeMON with Wes knows ROCK SMASH, A at a cracked rock offers the call.)",
    tess_explain = {
      "Here's how it works: fire one of these flares at a cracked rock, and my MACHOKE will come running to smash it for you.",
      "Rangers all over Orre keep a partner like mine. Help them out and they'll answer your signal too.",
    },
    tess_after = "MACHOKE's back to work clearing the trail. Fire a flare at any cracked rock and it'll come running.",
    flare_found = "A battered metal case lies among the stones... Wes found one of TESS's SIGNAL FLARE cases!",
    flares_all = "That makes three SIGNAL FLARE cases. Time to take them back to RANGER TESS.",
    blaster_name = "RUSTFANG BLASTER KEEL",
    blaster_intro = "A kid with a POKeMON? This canyon's my netting ground. Scram, or you're next!",
    blaster_beaten = "Tch! My blasting days are over, I suppose...",
    blaster_after = "Fine, fine. No more blasting. Tell your ranger she won.",
  },
}
