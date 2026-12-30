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
    { id = "trail_box", model = "plus:lib_trail_box", title = "Rangers' trail box", tags = { "box", "chest", "ranger", "rest" }, coll = { "box", w = 8.5, d = 5 } }, -- townfit6: HALF sizes (was 17 x 10, twice the box)
    { id = "relay_dish", model = "plus:lib_relay_dish", title = "Relay dish on a lattice stand", tags = { "dish", "antenna", "relay", "signal", "mast" }, coll = { "box", w = 12, d = 12 } },
    { id = "relay_rack", model = "plus:lib_relay_rack", title = "Signals equipment rack", tags = { "rack", "radio", "signal", "machine", "screen" }, coll = { "box", w = 7.5, d = 4.8 } }, -- townfit6: HALF sizes (was 15 x 9, twice the rack)
    -- legends r14: ORIGINAL models for E8 / LQ13 (data/models/library_l14.lua, tools/colosseum_plus/assets/make_library_models_l14.py)
    { id = "obs_dome", model = "plus:lib_obs_dome", title = "Mesa Observatory (domed)", tags = { "observatory", "dome", "building", "telescope", "landmark" }, coll = { "cyl", r = 38 } },
    { id = "telescope", model = "plus:lib_telescope", title = "Great telescope on its pier", tags = { "telescope", "observatory", "machine", "landmark" }, coll = { "cyl", r = 14 } },
    { id = "scope_small", model = "plus:lib_scope_small", title = "Field telescope on a tripod", tags = { "telescope", "tripod", "camp" }, coll = { "cyl", r = 5 } },
    { id = "sighting_stone", model = "plus:lib_sighting_stone", title = "Survey sighting stone (ring sight)", tags = { "stone", "standing", "sight", "survey", "puzzle" }, coll = { "cyl", r = 8 } },
    { id = "meteorite", model = "plus:lib_meteorite", title = "Fallen meteorite", tags = { "rock", "meteorite", "space", "crater" }, coll = { "cyl", r = 10 } },
    -- legends r17: ORIGINAL models for E10's eras (box w / d are HALF extents, as Pieces.collision reads them) (data/models/library_l17.lua, tools/colosseum_plus/assets/make_library_models_l17.py)
    { id = "standing_stone", model = "plus:lib_standing_stone", title = "The first standing stone (carved leaf ring)", tags = { "stone", "standing", "monolith", "relic", "landmark" }, coll = { "cyl", r = 9 } },
    { id = "stone_sledge", model = "plus:lib_stone_sledge", title = "Cut stone on a log sledge", tags = { "stone", "sledge", "haul", "rope" }, coll = { "box", w = 10, d = 20 } },
    { id = "wind_pump", model = "plus:lib_wind_pump", title = "Ranch wind pump (lattice tower)", tags = { "windmill", "pump", "ranch", "tower", "landmark" }, coll = { "box", w = 10, d = 10 } },
    { id = "first_pump", model = "plus:lib_first_pump", title = "Phenac's first pump (stone plinth, valve wheel)", tags = { "pump", "valve", "water", "phenac", "machine" }, coll = { "box", w = 12, d = 10 } },
    { id = "scaffold", model = "plus:lib_scaffold", title = "Timber scaffolding with a ladder", tags = { "scaffold", "timber", "building", "construction" }, coll = { "box", w = 19, d = 6 } },
    { id = "adobe_wall", model = "plus:lib_adobe_wall", title = "Half-built adobe wall", tags = { "wall", "adobe", "brick", "construction" }, coll = { "box", w = 24, d = 2.5 } },
    { id = "hay_bales", model = "plus:lib_hay_bales", title = "Stacked hay bales", tags = { "hay", "ranch", "farm" }, coll = { "box", w = 11, d = 7 } },
    { id = "trough", model = "plus:lib_trough", title = "Plank water trough", tags = { "trough", "ranch", "water", "farm" }, coll = { "box", w = 14, d = 4.5 } },
    { id = "headframe", model = "plus:lib_headframe", title = "Mine headframe over a shaft", tags = { "mine", "shaft", "headframe", "pyrite", "landmark" }, coll = { "box", w = 14, d = 14 } },
    { id = "wagon", model = "plus:lib_wagon", title = "Covered wagon", tags = { "wagon", "ranch", "frontier", "canvas" }, coll = { "box", w = 8, d = 16 } },
    { id = "storm_cloud", model = "plus:lib_storm_cloud", title = "Storm cloud mass (distant)", tags = { "cloud", "storm", "sky", "distant" }, coll = "none" },
    { id = "coast_lights", model = "plus:lib_coast_lights", title = "Distant shoreline lights", tags = { "lights", "coast", "town", "distant", "night" }, coll = "none" },
    -- legends r19: ORIGINAL models for DRAGONSPINE RIFT (data/models/library_l19.lua, tools/colosseum_plus/assets/make_library_models_l19.py)
    { id = "crystal_spine", model = "plus:lib_crystal_spine", title = "Fault crystal spine (violet quartz)", tags = { "crystal", "quartz", "rift", "spire" }, coll = { "cyl", r = 8 } },
    { id = "crystal_cluster", model = "plus:lib_crystal_cluster", title = "Crystal cluster", tags = { "crystal", "quartz", "rift" }, coll = { "cyl", r = 6 } },
    { id = "dragon_spine", model = "plus:lib_dragon_spine", title = "The DRAGON'S SPINE (fossil vertebrae)", tags = { "fossil", "bone", "dragon", "landmark" }, coll = { "boxes", { -78, -10, -60, 10 }, { 60, -10, 78, 10 } } },
    { id = "roost_nest", model = "plus:lib_roost_nest", title = "Dragon roost", tags = { "nest", "roost", "dragon", "rock" }, coll = { "cyl", r = 20 } },
  },
}
