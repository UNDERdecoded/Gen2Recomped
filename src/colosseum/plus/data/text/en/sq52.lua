-- COLOSSEUM+ GROUDON round 2: original lines of SQ52 "Kessit's Notes" (ns "sq52"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq52",
  lines = {
    title = "Kessit's Notes",
    where = "The MAGMA LAB, the CONVERTER CORE, the CONTAINMENT HALL",
    offer_hint = "Opens once Wes has seen KESSIT's magma lab.",
    done_hint = "Wes knows how the rig sealed GROUDON's heart.",
    step_n1 = "Find KESSIT's notes on the lab's north deck",
    step_n2 = "Find KESSIT's notes in the converter core",
    step_n3 = "Find KESSIT's notes by the containment rig's machinery",
    note1 = { "A page in a tight hand: \"Day 40. The beast's heart fights the conversion. Every time we push, it pushes back - with heat.\"", "\"Solution: don't fight it. Seal it. Close the heart so it cannot answer at all.\"" },
    note2 = { "\"The crown is done. THREE BANDS, each tuned to one of the heart's three rhythms. While all three hold, the heart cannot open.\"", "\"A purifier would need three lights at once to break it. Nobody alive has three.\"" },
    note3 = { "\"If the beast is ever taken from me, it will take its seal along. Let them try their Relic Stone. A sealed heart does not purify.\"", "\"...unless three RADIANT ones stand together. Hah. Let them find three.\"" },
    read_again1 = "KESSIT's page about sealing the heart.", read_again2 = "KESSIT's page about the crown's three bands.", read_again3 = "KESSIT's page about the seal and the RADIANT ones.",
    count = "{n} of KESSIT's pages found.",
    all = { "Three pages. Three bands, three lights. GROUDON's seal can be broken - by three RADIANT POKeMON together, at the crown that made it.", "Tucked behind the last page, a field kit: Wes found a MAX REVIVE." },
  },
}
