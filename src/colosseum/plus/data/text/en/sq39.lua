-- COLOSSEUM+ LEGENDS round 11: side quest SQ39 "Missing Manifest" (ns "sq39"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq39",
  lines = {
    title = "Missing Manifest",
    where = "THE IRONHOLLOW FREIGHT LINE",
    offer_hint = "Vesk's loaders tore the shipment's manifest to pieces. The pages could say where the rest of the cargo went.",
    done_hint = "HENNICK read the whole manifest: the rest of the shipment went out on an earlier train to the OLD MAIN.",
    hennick_name = "OLD HENNICK",
    step_p1 = "Find a manifest page among the yard's crates (the freight platform)",
    step_p2 = "Find a manifest page on the signalwoman's desk (the SIGNAL BOX)",
    step_p3 = "Find a manifest page in the freight cars",
    step_back = "Take the three manifest pages to OLD HENNICK",
    got_p1 = { "A crumpled sheet between the crates: a MANIFEST PAGE. 'SHIPMENT 7 - CAGES 1-9 - IRONHOLLOW TO ...' The rest is torn off.", "Somebody else might make sense of it." },
    got_p2 = "In the desk's tray, under a mug: another MANIFEST PAGE. 'CAGES 10-14 - TRANSFER AT THE OLD MAIN - RECEIVED BY ...'",
    got_p3 = "Wedged behind a crate: the last MANIFEST PAGE, with a stamp. 'RECEIVED: R. TOWER YARD.'",
    page_gone = "Nothing else here.",
    hennick_pages = { "Let's see... shipment seven, nine cages... transfer at the OLD MAIN... received at 'R. TOWER YARD'.", "The OLD MAIN runs under the desert toward the big tower they're building out east. REALGAM. That's where the first shipments went." },
    hennick_where = "Here - a RARE CANDY from my tin. And keep your eyes on that tower, young fellow.",
  },
}
