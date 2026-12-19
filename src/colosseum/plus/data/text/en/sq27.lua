-- COLOSSEUM+ LIGHT round 2: SQ27 "Grandmother's Wish" (ns "sq27"). Original lines.
return {
  kind = "text", lang = "en", ns = "sq27",
  lines = {
    title = "Grandmother's Wish",
    where = "AGATE VILLAGE - by the RELIC CAVE's mouth",
    offer_hint = "A grandmother on Agate's green wants to see a heart come home.",
    done_hint = "GRANDMOTHER WYNNE has seen a purified POKeMON, and her old ABRA travels with Wes.",
    wynne_name = "GRANDMOTHER WYNNE",
    step_ask = "Talk to GRANDMOTHER WYNNE on Agate's green",
    step_show = "Show GRANDMOTHER WYNNE a POKeMON purified at the RELIC STONE (in the party)",
    wynne_ask = {
      "GRANDMOTHER WYNNE: They took my grandson's POKeMON, years ago. Men in strange suits. It never came home.",
      "GRANDMOTHER WYNNE: People say the ones they changed can be brought back at the stone. That their hearts open again.",
      "GRANDMOTHER WYNNE: I'd like to see one with my own eyes. Then I'd believe it.",
    },
    wynne_wait = "GRANDMOTHER WYNNE: If you bring one back to itself at the RELIC STONE, let me see it. Keep it with you.",
    wynne_sees = {
      "GRANDMOTHER WYNNE: Oh... look at its eyes. Clear as spring water.",
      "GRANDMOTHER WYNNE: Then it's true. Somewhere, maybe, my grandson's POKeMON...",
      "GRANDMOTHER WYNNE: Take my husband's ABRA. It's been sleeping by the stove since he passed. It should be out with someone who brings hearts home.",
    },
    wynne_full = "GRANDMOTHER WYNNE: Oh, your hands are full already. Make room, and come back for the ABRA.",
    abra_joined = "ABRA joined Wes's party!",
    abra_pc = "ABRA was sent to the PC.",
    wynne_after = "GRANDMOTHER WYNNE: I sleep better now. Look after that ABRA.",
  },
}
