-- COLOSSEUM+ UMBRAL round 3: side quest SQ61 "Dosing Tables" (ns "sq61"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq61",
  lines = {
    title = "Dosing Tables",
    where = "THE UMBRAL WORKS - torn pages on B2 and B3; TAMSIN on the Cipher Lab's mesa",
    offer_hint = "TAMSIN tore up her own work on the way out of the Works. Some of the pages are still down there.",
    done_hint = "TAMSIN's dosing tables are ash.",
    tamsin_name = "TAMSIN",
    step_page1 = "Find a torn page in the B2 CONTROL ROOM",
    step_page2 = "Find a torn page in the B3 CONTAINMENT CORE",
    step_page3 = "Find a torn page in DIRECTOR THANE's chamber",
    step_burn = "Bring the three pages to TAMSIN on the mesa",
    page1 = "Stuffed behind the staff lockers: a torn page of figures. DOSE PER KG - CONCENTRATE GRADE 3 - signed T. ROE.",
    page2 = "Under the tech desk's keyboard: another torn page. INFUSION RATES BY SPECIES, in the same neat hand - T. ROE.",
    page3 = "On THANE's desk, pinned under a paperweight like a trophy: the last torn page. HEART-LOCK THRESHOLDS - T. ROE.",
    started = "(TAMSIN's dosing tables... the journal noted it: DOSING TABLES.)",
    more_pages = "That makes {n} of TAMSIN's pages.",
    all_pages = "That's all three of TAMSIN's torn pages.",
    tamsin_some = "You found my pages? ...How many - {n}? There were three. I tore them up on the stairs. I'd rather nobody ever read them.",
    tamsin_pages = {
      "My dosing tables. All three. I worked those numbers out. Every one of those pods ran on my figures.",
      "I don't want them filed or kept. I want them gone.",
    },
    burn = "TAMSIN strikes a match on the pump house's wall. The three pages curl up and blow away over the mesa as ash.",
    tamsin_thanks = "...Thank you. Take this. I kept it for the day I'd need to be brave - I think you've been brave enough for both of us.",
    tamsin_after = "The wind took the last of the ash. Good.",
  },
}
