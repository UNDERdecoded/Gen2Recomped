-- COLOSSEUM+ RAYQUAZA round 6: the SAND-CRAWLER kit (chapter E13; data/models/library_r6.lua) - the crawler's outside pieces
-- (in the crawler's own frame: origin its centre, bow -Y; plus/spire/CrawlerField moves them) and its decks' dressing.
-- Drawn unlit like the disc pieces (light baked into vertex colours).
return {
  kind = "pieces", theme = "crawler", title = "Sand-crawler (E13)",
  list = {
    { id = "bridge", model = "plus:lib_cr_bridge", title = "Crawler bridge cab, searchlights, mast", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "bridge_wall", model = "plus:lib_cr_bridge_wall", title = "Bridge house rear wall", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 100, d = 4 } },
    { id = "cable", model = "plus:lib_cr_cable", title = "Cable reel", tags = { "crawler", "e13", "machine", "rust" }, coll = { "cyl", r = 8 } },
    { id = "case", model = "plus:lib_cr_case", title = "Collector's display case", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 8, d = 8 } },
    { id = "catwalk", model = "plus:lib_cr_catwalk", title = "Catwalk truss (64 u)", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "crane", model = "plus:lib_cr_crane", title = "Crawler roof crane", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "deck_crane", model = "plus:lib_cr_deck_crane", title = "Deck crane", tags = { "crawler", "e13", "machine", "rust" }, coll = { "cyl", r = 9 } },
    { id = "deck_rail", model = "plus:lib_cr_deck_rail", title = "Deck railing section", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 1.5, d = 12 } },
    { id = "gauge_panel", model = "plus:lib_cr_gauge_panel", title = "Gauge panel", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 11, d = 3 } },
    { id = "hatch", model = "plus:lib_cr_hatch", title = "Raised deck hatch", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 11, d = 9 } },
    { id = "hull_bow", model = "plus:lib_cr_hull_bow", title = "Crawler bow: glacis, dozer blade, insignia", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "hull_section", model = "plus:lib_cr_hull_section", title = "Crawler hull section (35 u)", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "hull_stern", model = "plus:lib_cr_hull_stern", title = "Crawler stern: ramp bay, ladders", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "pipe_run", model = "plus:lib_cr_pipe_run", title = "Wall pipe run with valves + gauges", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "piston", model = "plus:lib_cr_piston", title = "V engine block", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 16, d = 30 } },
    { id = "racks", model = "plus:lib_cr_racks", title = "Crawler flank cargo racks + ladder", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "stack", model = "plus:lib_cr_stack", title = "Crawler exhaust stack", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "track_band", model = "plus:lib_cr_track_band", title = "Crawler track band + skirt", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "track_wheels", model = "plus:lib_cr_track_wheels", title = "Crawler track running gear", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "vault_ring", model = "plus:lib_cr_vault_ring", title = "Vault door ring", tags = { "crawler", "e13", "machine", "rust" }, coll = "none" },
    { id = "vent", model = "plus:lib_cr_vent", title = "Mushroom vents", tags = { "crawler", "e13", "machine", "rust" }, coll = { "box", w = 10, d = 6 } },
    { id = "windsock", model = "plus:lib_cr_windsock", title = "Wind sock", tags = { "crawler", "e13", "machine", "rust" }, coll = { "cyl", r = 2 } },
  },
}
