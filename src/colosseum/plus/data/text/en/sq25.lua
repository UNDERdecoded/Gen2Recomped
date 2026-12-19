-- COLOSSEUM+ LIGHT round 3: original lines of side quest SQ25 "Fence for the Yard" (ns "sq25"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq25",
  lines = {
    title = "Fence for the Yard",
    where = "AGATE VILLAGE - the village road",
    offer_hint = "BRAM the carpenter frets on the village road.",
    done_hint = "The Day-Care's second pen is fenced: ORWIN and DELLA can take two POKeMON now.",
    bram_name = "CARPENTER BRAM",
    step_ask = "Hear CARPENTER BRAM out on the village road",
    step_p1 = "Find a SOUND PLANK on the village road",
    step_p2 = "Find a SOUND PLANK on the HOLLOW STAIR's landing",
    step_p3 = "Find a SOUND PLANK by the ROOT GALLERY's fallen log",
    step_back = "Bring the planks to BRAM",
    bram_ask = {
      "Ah, a strong pair of arms! ORWIN at the Day-Care wants his second pen fenced before the next clutch of eggs.",
      "But every board in Agate went to the scaffolds round the RELIC STONE.",
      "The elders dropped three good planks on their way down into the old hollow. Bring me those three and I'll have the fence up by supper.",
    },
    bram_wait = "{n} more SOUND PLANK(S) and I can start. One by the road here, one on the stair's landing, one down by the roots.",
    bram_build = { "That's the lot! Sound as the day they were cut. Hold this end... steady...", "...There!" },
    bram_done = { "The second pen's fenced. ORWIN and DELLA can look after two POKeMON at once now.", "Here - the elders say this wood remembers the shrine. Your team seems to think so too." },
    bram_after = "Good fence, that. Not a post out of line. Go and see ORWIN if you've a pair that get on.",
    plank_look = "An old plank, still sound. Someone might have a use for it.",
    plank_got_1 = "{player} picked up a SOUND PLANK. (1 of 3)",
    plank_got_2 = "{player} picked up a SOUND PLANK. (2 of 3)",
    plank_got_3 = "{player} picked up a SOUND PLANK. (3 of 3)",
  },
}
