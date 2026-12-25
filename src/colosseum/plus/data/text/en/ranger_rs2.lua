-- COLOSSEUM+ RANGER round 1: original lines of RANGER SPOT 2's main quest "Snares on the Valley Road" (ns "ranger_rs2").
return {
  kind = "text", lang = "en", ns = "ranger_rs2",
  lines = {
    where = "R5 THE VALLEY ROAD (the ranger post at RIVERBEND CAMP)",
    offer_hint = "Opens with the RIVET BADGE. A ranger waits at the post by R5's RIVERBEND CAMP.",
    hugo_name = "RANGER HUGO",
    step_ask = "Talk to RANGER HUGO at the Valley Road post",
    step_snares = "Find and spring the three SNARES hidden around the camp",
    step_trapper = "Deal with the trapper who set them",
    step_back = "Go back to RANGER HUGO",
    hugo_ask = {
      "Hold up, trainer - watch where you step. Name's HUGO, ORRE FIELD RANGERS. I keep the Valley Road safe for travellers and POKeMON alike.",
      "Someone's been setting wire SNARES round Riverbend Camp. My URSARING nearly put a paw in one this morning.",
      "I count three. Find them and spring them before some poor POKeMON does, would you?",
    },
    hugo_waiting = "That's {n} of the three snares sprung. Check the brush round the camp.",
    hugo_trapper = "All three sprung - good work. Whoever set them will be back to check them. Keep your eyes open on the way.",
    hugo_thanks = "A RUSTFANG trapper, eh? And you sent him packing. URSARING's grateful - and so am I.",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALL HAUL! (When no POKeMON with Wes knows STRENGTH, A at a boulder offers the call.)",
    hugo_explain = {
      "If a boulder's in your way and none of your POKeMON can shift it, fire a signal. URSARING will come and push for you.",
      "It's strong enough to move boulders all over an area - just keep pushing until you leave.",
    },
    hugo_after = "URSARING's ready whenever you are. A signal at a boulder, and it'll come lumbering over.",
    snare_found = "A wire SNARE is hidden in the brush... Wes sprang it safely!",
    snares_all = "That's all three SNARES sprung. Time to tell RANGER HUGO.",
    trapper_name = "RUSTFANG TRAPPER VOSS",
    trapper_intro = "My snares! Sprung, every one... You'll pay for that!",
    trapper_beaten = "Grr... Fine, I'll pull up stakes!",
    trapper_after = "No more snares on this road. Happy now?",
  },
}
