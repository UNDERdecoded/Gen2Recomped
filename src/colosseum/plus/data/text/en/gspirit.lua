-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): original lines of "Spirits of the Altar" - the spirit rematches at the RESONANCE
-- ALTAR's lit pedestals (ns "gspirit"; plus/legends/GemCrafts2). All writing is ours.
return {
  kind = "text", lang = "en", ns = "gspirit",
  lines = {
    title = "Spirits of the Altar",
    where = "THE RESONANCE ALTAR - A LIT PEDESTAL",
    sefa_from = "SEFA (AGATE ARCHIVE)",
    offer_hint = "With six sockets lit, the RESONANCE ALTAR can call a legendary's spirit to battle at its full strength.",
    done_hint = "You have beaten all eighteen spirits. They still answer, once a day each.",
    step_first = "Call a legendary's spirit at its lit pedestal and win",
    step_all = "Beat all eighteen spirits",
    mail_subject = "Spirits at the altar",
    mail_body = { "Six lights! The archive has a line I skipped before: 'when six burn, the stone remembers the great ones as they were, and they may be met again.'",
      "A spirit battle at full strength, once a day for each. It won't touch your gems - the stone only remembers. - SEFA" },
    call = { "The light over {mon}'s pedestal stirs. Call {mon}'s spirit to battle?" },
    rises = { "{mon}'s spirit rises from the light at its full strength - no Shadow in it, nothing to catch. Only the battle." },
    won = { "{mon}'s spirit bows and sinks back into the light. Something is left on the pedestal." },
    lost = { "{mon}'s spirit fades. The altar's warmth closes your wounds. It will rise again tomorrow." },
    rested = { "{mon}'s light is resting. Its spirit can be called again tomorrow." },
    all_done = { "All eighteen spirits beaten. The altar hums like a held note." },
  },
}
