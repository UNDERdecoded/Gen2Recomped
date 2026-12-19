-- COLOSSEUM+ asset library (LEGENDS round 4): rail pieces for the legendary quests' freight line (LQ03 IRONHOLLOW
-- RAIL DEPOT, THE UNDER B4) - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17). Every piece is cut AT RUN TIME from the
-- player's own imported cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
--   * the Outskirt Stand's corrugated FREIGHT CARS (S1_out, the two coupled boxcars west of the locomotive);
--   * the Under subway's TRAIN (M4_subway_B3: the three-car blue train on the lower track) and one car of it;
--   * the subway track's SLEEPERS (M4_subway_B3: eight tie pairs, 20 u apart - laid end to end every 160 u they make a
--     continuous track bed; the steel rails over them are legends/LegendLook `rails`).
return {
  kind = "pieces", theme = "legends", title = "Legendary quests: rail", room = "S1_out",
  list = {
    { id = "boxcar_a", title = "Freight car (corrugated)", tags = { "train", "car", "freight", "boxcar", "rail" }, coll = { "box", w = 34, d = 34 },
      box = { -181, -1, -67, -146, 34, -32 } },
    { id = "boxcar_b", title = "Freight car (corrugated, b)", tags = { "train", "car", "freight", "boxcar", "rail" }, coll = { "box", w = 40, d = 40 },
      box = { -223, -1, -74, -181, 34, -32 } },
    { id = "subway_train", title = "Subway train (three cars)", tags = { "train", "subway", "car", "rail", "under" }, room = "M4_subway_B3",
      coll = { "box", w = 158, d = 28 }, box = { -110, -14, -26, 50, 26, 6 } },
    { id = "subway_car", title = "Subway car", tags = { "train", "subway", "car", "rail", "under" }, room = "M4_subway_B3",
      coll = { "box", w = 60, d = 28 }, box = { -111, -14, -26, -50, 26, 6 } }, -- (the lead car: body, bogies, the front coupler)
    { id = "track_ties", title = "Track sleepers (8 ties, 160 u)", tags = { "rail", "track", "sleeper", "tie", "under" }, room = "M4_subway_B3",
      coll = "none", mats = { 28 }, box = { -105, -17.5, -21, 49, -15.5, 1 } },
    -- legends r10: ORIGINAL models (data/models/library_l10.lua, tools/colosseum_plus/assets/make_library_models_l10.py).
    -- The cliff segments are 100 u wide, ~56 u tall, their crest running 26 u back (+z of the piece = away from the camera
    -- at f 0): set one along a room's box wall, face out, and the wall reads as a cliff; the buttresses break its line.
    { id = "crag_wall", model = "plus:lib_crag_wall", title = "Mountain cliff segment (granite)", tags = { "cliff", "rock", "mountain", "wall", "edge" }, coll = "none" },
    { id = "crag_spur", model = "plus:lib_crag_spur", title = "Mountain buttress (granite)", tags = { "cliff", "rock", "mountain", "spur" }, coll = { "cyl", r = 16 } },
    { id = "mesa_wall", model = "plus:lib_mesa_wall", title = "Sandstone cliff segment", tags = { "cliff", "rock", "desert", "sandstone", "wall", "edge" }, coll = "none" },
    { id = "mesa_spur", model = "plus:lib_mesa_spur", title = "Sandstone buttress", tags = { "cliff", "rock", "desert", "sandstone", "spur" }, coll = { "cyl", r = 16 } },
    { id = "trail_box", model = "plus:lib_trail_box", title = "Rangers' trail box", tags = { "box", "chest", "ranger", "rest" }, coll = { "box", w = 17, d = 10 } },
    { id = "relay_dish", model = "plus:lib_relay_dish", title = "Relay dish on a lattice stand", tags = { "dish", "antenna", "relay", "signal", "mast" }, coll = { "box", w = 12, d = 12 } },
    { id = "relay_rack", model = "plus:lib_relay_rack", title = "Signals equipment rack", tags = { "rack", "radio", "signal", "machine", "screen" }, coll = { "box", w = 15, d = 9 } },
  },
}
