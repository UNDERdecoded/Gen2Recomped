-- COLOSSEUM+ POSTGAME round 2: original lines of SQ47 "Cove Nets" (ns "sq47"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq47",
  lines = {
    title = "Cove Nets",
    where = "SALTWIND COVE - DELLA the netter",
    offer_hint = "Once the RECOVERY SQUAD hunt has begun.",
    done_hint = "DELLA's nets are out again - and a FEEBAS came with Wes.",
    della_name = "DELLA",
    step_ask = "Hear out DELLA, the netter at Saltwind Cove",
    step_floats = "Find DELLA's net floats in DACE's scrap shack (E2 cell 7, off R1)",
    step_back = "Bring the floats back to DELLA at Saltwind Cove",
    della_ask = { "The squad's boats ran the cove one night and took every float off my nets. Cork and glass, my grandmother's.", "One of them laughed about a tarp at DACE's shack, off the Long Road. If you're ever in there..." },
    della_wait = "Cork and glass floats. A string of them. DACE's shack off R1.",
    floats_look = "A string of old cork and glass net floats, used to weigh down a tarp.",
    floats_found = "A string of cork and glass net floats, used to weigh down DACE's tarp. Wes took them for DELLA.",
    floats_taken = "Just the tarp now.",
    della_thanks = { "My floats! Every one!", "Here - something keeps swimming into my nets. A FEEBAS. Shabby little thing, but it won't leave me alone. It wants a trainer." },
    got_feebas = "Wes received FEEBAS!",
    feebas_full = "(Wes's party and PC have no room.)",
    della_notes = "Treat it gently and it grows into a MILOTIC - the most beautiful thing in the sea. My grandmother said so, and she was never wrong about fish.",
    della_after = "The nets are out. Your FEEBAS says hello. Probably.",
  },
}
