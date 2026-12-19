-- COLOSSEUM+ LIGHT round 2: SQ26 "Healing Herbs" (ns "sq26"). Original lines.
return {
  kind = "text", lang = "en", ns = "sq26",
  lines = {
    title = "Healing Herbs",
    where = "AGATE - the RELIC STONE's sanctuary",
    offer_hint = "SEFA's apprentice waits by the stone.",
    done_hint = "SEFA's knees will thank LIO's salve.",
    lio_name = "LIO",
    step_ask = "Talk to LIO, SEFA's apprentice, by the RELIC STONE",
    step_moss = "Gather GLOWCAP moss in the ROOT GALLERY",
    step_back = "Bring the GLOWCAP to LIO",
    lio_idle = "LIO: I'm SEFA's apprentice. She's been in the archive all week... something about the stone.",
    lio_ask = {
      "LIO: You're going down into the Hollow? Could you find GLOWCAP for me? It's a moss that shines a little in the dark.",
      "LIO: SEFA's knees ache on the steps. The old salve needs three good patches of it. It only grows where the spring seeps through.",
    },
    lio_wait = "LIO: GLOWCAP glows a little green-gold. Three patches, in the ROOT GALLERY.",
    lio_thanks = { "LIO: Three patches! Thank you! I'll grind them right now.", "LIO: SEFA always says to share what the Hollow gives. These are for your POKeMON." },
    lio_after = "LIO: The salve worked. SEFA took the steps two at a time this morning!",
    got_moss = "Wes picked a patch of GLOWCAP moss. It glows faintly in his hand.",
  },
}
