-- COLOSSEUM+ LIGHT round 2: SQ28 "Archive Gaps" (ns "sq28"). Original lines.
return {
  kind = "text", lang = "en", ns = "sq28",
  lines = {
    title = "Archive Gaps",
    where = "AGATE - the RELIC STONE's sanctuary",
    offer_hint = "The archive's other keeper is missing pages.",
    done_hint = "The LIGHT record is whole again.",
    oda_name = "ODA",
    step_ask = "Talk to ODA, keeper of the archive, by the RELIC STONE",
    step_page1 = "Find the first lost page on the HOLLOW STAIR",
    step_page2 = "Find the second lost page in the ROOT GALLERY",
    step_page3 = "Find the third lost page in the ECHO HALL",
    step_back = "Bring the three pages to ODA",
    oda_idle = "ODA: The archive is SEFA's and mine. Mostly hers. I mind the dust.",
    oda_ask = {
      "ODA: You're going down? Then look for paper. Three pages of the old LIGHT record went down with the last elders who sealed it.",
      "ODA: The record skips from the stone's raising to the sealing. A whole story is missing in between.",
    },
    oda_wait = "ODA: Three pages: the stair, the roots, the hall of carvings. Old paper, rolled and tied.",
    oda_thanks = "ODA: All three! Let's see... yes. Yes! Listen to this.",
    lore = {
      [["In the dry years a traveller came in a long coat, and a girl who could see into the hearts of POKeMON."]],
      [["Where she pointed, our forebears cared, and hearts that men had closed grew bright again - brighter than before."]],
      [["The brightest of them all lit the stone we now call the RELIC STONE. They left before we could thank them."]],
      [["Let no one make a weapon of the light. Let it be found only by those who care."]],
    },
    oda_glow = "The old words seem to warm Wes's POKeMON. Their Glow grew!",
    oda_after = "ODA: A traveller in a long coat... I wonder where they went.",
    got_page1 = "Wes found an old page, rolled and tied with grass cord.",
    got_page2 = "Wes found a second page, tucked dry between two roots.",
    got_page3 = "Wes found the third page, behind a carved panel.",
  },
}
