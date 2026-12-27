-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4): side quest SQ72 "Assay Samples" (ns "sq72"; quests/sq72.lua). Original wording.
return {
  kind = "text", lang = "en", ns = "sq72",
  lines = {
    title = "Assay Samples",
    where = "THE BRIGHTVEIN B2 - TOMAS DELL on the far bank",
    offer_hint = "TOMAS DELL, freed on the far gallery's bank, may have more to ask.",
    done_hint = "TOMAS has his three samples for the Pyrite council.",
    tomas_name = "TOMAS DELL",
    step_ask = "Talk to TOMAS DELL on the far gallery's bank",
    step_b2 = "Take a sample of untouched light crystal from the SUNSHAFT's spire (B2)",
    step_b3 = "Take a sample from the drowned seam in the GENERATOR nook (B3)",
    step_b4 = "Take a sample of shadow crystal beside the INVERSION PRESS (B4)",
    step_back = "Bring the samples to TOMAS",
    tomas_ask = { "Wait - one more thing. Nobody in Pyrite will believe what's down here without proof.", "Bring me three samples: true light crystal from the sunshaft spire, a piece of the drowned seam by the generator, and one of their black crystals from the press." },
    tomas_wait = "That's {have} of three. The council will want all three.",
    tomas_thanks = { "Light, drowned, and... that. Look at it. It's like it's swallowing the lamp.", "Father kept these two in his case for a lifetime. He'd want you to have them." },
    tomas_done = "The council's going to shut every claim Cipher bought. Thanks to you.",
    got_b2 = "You chip a sliver of warm gold crystal from the spire's foot. TOMAS's first sample!",
    got_b3 = "You prise a dripping chunk of the drowned seam loose. TOMAS's second sample!",
    got_b4 = "You wrap a shard of shadow crystal in a rag. It's cold through the cloth. TOMAS's third sample!",
  },
}
