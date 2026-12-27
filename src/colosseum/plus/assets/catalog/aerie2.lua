-- COLOSSEUM+ asset library (CPLUS-AERIE2-1, 2026-12-26, "-- cpaerie2"): original pieces for THE AERIE II - the backers'
-- hunter carrier from the post-credits montage, moored over the NORTHREACH's great glacier (data/models/library_cpaerie2.lua,
-- tools/colosseum_plus/assets/make_library_models_cpaerie2.py). Front = the field camera (south) at f = 0; origins on the ground.
-- The SHIP's origin is the ground under its belly hatch (the lift goes there); the hull lies north of it (+170 u), its rim
-- ~95 u up, its belly ~45-62 u up - it has NO collision (a room blocks the ground under the hull itself). Place ship_det at
-- the SAME spot / facing / scale as ship.
return {
  kind = "pieces", theme = "aerie2", title = "Original, the AERIE II (the hunters' carrier, moored over the Northreach)",
  list = {
    { id = "ship", model = "plus:lib_aerie2_ship_cpa2", title = "AERIE II lens hull, bridge dome, engine pods, belly hatch (~520 x 400 u, rim ~95 u up; origin under the hatch)", tags = { "aerie2", "ship", "landmark", "metal" } },
    { id = "ship_det", model = "plus:lib_aerie2_shipdet_cpa2", title = "Detail for aerie2.ship (same spot): rotor rings, running lights, boarding cable, four mooring lines + bollards, masts", tags = { "aerie2", "ship", "detail" } },
    { id = "lift", model = "plus:lib_aerie2_lift_cpa2", title = "THE BOARDING TETHER's lift: octagonal deck, cage frame open south, winch drum, control post (~44 x 40 u, 32 u tall)", tags = { "aerie2", "lift", "door", "machine", "metal" } },
    { id = "cradle", model = "plus:lib_aerie2_cradle_cpa2", title = "Empty stasis-pod cradle: sprung clamps, the pod shell open (~32 u across)", tags = { "aerie2", "lab", "machine", "cargo" }, coll = { "box", w = 28, d = 28 } },
    { id = "holo", model = "plus:lib_aerie2_holo_cpa2", title = "THE MANIFEST holo table: sixteen pod marks round a light projection (~60 u across)", tags = { "aerie2", "lab", "computer", "landmark" }, coll = { "box", w = 56, d = 56 } },
    { id = "terminal", model = "plus:lib_aerie2_terminal_cpa2", title = "Research-deck record terminal, lit screen to the camera (14 x 10 u, 21 u tall)", tags = { "aerie2", "lab", "computer", "machine" }, coll = { "box", w = 14, d = 10 } },
  },
}
