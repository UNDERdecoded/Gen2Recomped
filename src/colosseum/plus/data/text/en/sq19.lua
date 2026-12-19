-- COLOSSEUM+ LEGENDS round 7: side quest SQ19 "Ore Samples" (ns "sq19"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq19",
  lines = {
    title = "Ore Samples",
    where = "PYRITE TOWN - ASSAYER DELL at the RUSTGATE MINE HEAD",
    offer_hint = "ASSAYER DELL at the Rustgate mine head wants samples from the old seams.",
    done_hint = "DELL has her three samples.",
    dell_name = "ASSAYER DELL",
    step_ask = "Talk to ASSAYER DELL at the mine head",
    step_s1 = "Chip a sample from the seam in the ADIT's west wall",
    step_s2 = "Chip a sample on the HAULAGE SHAFT's floor",
    step_s3 = "Chip a sample at the ORE GALLERY's head",
    step_back = "Bring the three samples to DELL",
    dell_ask = {
      "If you're going down the Rustgate, do me a favour. Town wants to know if the old seams are worth reopening.",
      "Three samples: the seam in the adit's west wall, the shaft floor, and the No. 3 gallery. Just chip a piece off where the rock's bright.",
    },
    dell_wait = "You've brought {have} of the three samples. The adit, the shaft floor and the No. 3 gallery.",
    dell_thanks = {
      "All three! Let's see... pyrite, pyrite, and - oh, look at that seam. No wonder they dug so deep.",
      "These came out of the same rock years ago. Stones like these don't turn up anywhere else in Orre. Take them.",
    },
    dell_after = "I'll write the report tonight. Whether they reopen it is up to the town.",
    got_s1 = "Wes chips a bright piece of ore from the seam. (ORE SAMPLE 1 of 3)",
    got_s2 = "Wes chips a piece of ore from the shaft floor's seam. (ORE SAMPLE 2 of 3)",
    got_s3 = "Wes chips a piece of glittering ore from the gallery's seam. (ORE SAMPLE 3 of 3)",
  },
}
