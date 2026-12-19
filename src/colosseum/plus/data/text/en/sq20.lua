-- COLOSSEUM+ LEGENDS round 7: side quest SQ20 "Missing Officer" (ns "sq20"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq20",
  lines = {
    title = "Missing Officer",
    where = "RUSTGATE MINE - the HOLDING CELLS",
    offer_hint = "Somewhere in the Rustgate Mine, someone is calling for help.",
    done_hint = "DEPUTY RHEA is back on her feet.",
    rhea_name = "DEPUTY RHEA",
    rhea_door = "A cell door of welded fence panels. Fresh padlocks - GRAVEL's.",
    step_found = "A Pyrite police officer is locked in a cell at the HOLDING CELLS",
    step_freed = "Open DEPUTY RHEA's cell (GRAVEL has the keys)",
    found = { "Hey! You - over here! DEPUTY RHEA, Pyrite police.", "I came down after the missing POKeMON three days ago. GRAVEL locked me in. He keeps the keys on his belt." },
    rhea_locked = "GRAVEL's got the keys. Get them and get me out of here - please.",
    rhea_freed = {
      "The keys! Thank you. Three days on mine water and stale bread...",
      "I'll go up and report all of this - the sheriff owes you, and so do I. Here, take this. You'll need it more than I do.",
    },
    rhea_after = "I'm going straight up the shaft. The sheriff will want every word.",
  },
}
