-- COLOSSEUM+ asset library (assets round 2): ORIGINAL models (COLOSSEUM_PLUS.md 17.11) - harbour / market / gym
-- facade pieces and round 1's fixes, made by tools/colosseum_plus/assets/make_library_models2.py (data/models/library2.lua).
-- Drawn unlit like the disc pieces in disc rooms (their light is baked into vertex colours).
return {
  kind = "pieces", theme = "original2", title = "Original, round 2 (Colosseum style)",
  list = {
    { id = "gym_emblem", model = "plus:lib_gym_emblem", title = "Gym emblem (facade)", tags = { "gym", "emblem", "sign", "badge", "facade" }, coll = "none" },
    { id = "stone_bench", model = "plus:lib_stone_bench", title = "Stone bench", tags = { "bench", "seat", "stone", "phenac" }, coll = { "box" } },
    { id = "market_stall", model = "plus:lib_market_stall", title = "Market stall", tags = { "market", "stall", "shop", "canopy", "pyrite" }, coll = { "box", w = 13, d = 7 } },
    { id = "scrap_pile", model = "plus:lib_scrap_pile", title = "Scrap pile", tags = { "scrap", "junk", "pile", "pyrite" }, coll = { "cyl", r = 7 }, disc = { ref = "snagem.scrap_bars", scale = 0.55 } },
    { id = "scrap_fence", model = "plus:lib_scrap_fence", title = "Scrap fence run", tags = { "fence", "scrap", "wall", "pyrite", "edge", "south_edge" }, coll = { "box" }, disc = { ref = "outskirt.fence_run_b", scale = 0.48 } },
    { id = "lamp_post", model = "plus:lib_lamp_post", title = "Lamp post", tags = { "lamp", "light", "post", "street", "harbour" }, coll = { "cyl", r = 2 }, disc = { ref = "lights.street_lamp", scale = 0.55 } },
    { id = "fish_crates", model = "plus:lib_fish_crates", title = "Fish crates", tags = { "crate", "fish", "harbour", "port" }, coll = { "box" } },
    { id = "net_rack", model = "plus:lib_net_rack", title = "Net drying rack", tags = { "net", "rack", "harbour", "port", "fishing" }, coll = { "box", w = 11, d = 1.5 } },
    { id = "rope_coil", model = "plus:lib_rope_coil", title = "Rope coil", tags = { "rope", "harbour", "port" }, coll = "none" },
    { id = "rowboat", model = "plus:lib_rowboat", title = "Rowboat", tags = { "boat", "harbour", "port", "water" }, coll = { "box" } },
    { id = "bollard", model = "plus:lib_bollard", title = "Mooring bollard", tags = { "bollard", "harbour", "port", "post" }, coll = { "cyl", r = 3.4 } }, -- (polish2: rebuilt on a stone footing, make_library_models5.py)
    { id = "buoy", model = "plus:lib_buoy", title = "Buoy", tags = { "buoy", "water", "sea", "harbour" }, coll = "none" },
    { id = "anchor", model = "plus:lib_anchor", title = "Anchor", tags = { "anchor", "harbour", "port", "decor" }, coll = { "cyl", r = 4 } },
    { id = "produce_crates", model = "plus:lib_produce_crates", title = "Produce crates", tags = { "crate", "market", "fruit", "produce" }, coll = { "box" } },
    { id = "canvas_awning", model = "plus:lib_canvas_awning", title = "Striped canvas awning", tags = { "awning", "canopy", "canvas", "shop" }, coll = "none" },
    { id = "roof_tank", model = "plus:lib_roof_tank", title = "Rooftop water tank", tags = { "tank", "water", "roof", "pyrite" }, coll = { "cyl", r = 6 } },
    { id = "neon_frame", model = "plus:lib_neon_frame", title = "Neon sign frame", tags = { "neon", "sign", "under", "light" }, coll = "none" },
    { id = "mailbox_post", model = "plus:lib_mailbox_post", title = "Mailbox signpost", tags = { "mailbox", "sign", "post", "village" }, coll = { "cyl", r = 2 } },
    { id = "climb_face_v2", model = "plus:lib_climb_face_v2", title = "Climb face v2 (ROCK CLIMB, calmer strata)", tags = { "climb", "rock", "cliff", "wall", "hm" }, coll = { "box" } },
    { id = "palm_short_v2", model = "plus:lib_palm_short_v2", title = "Short palm v2 (lighter)", tags = { "palm", "tree", "plant", "oasis", "desert" }, coll = { "cyl", r = 2 }, disc = { ref = "phenac.palm", scale = 0.6, yaw = 140 } },
    { id = "coast_cliff", model = "plus:lib_coast_cliff", title = "Coastal cliff segment (round 2b)", tags = { "cliff", "rock", "coast", "terrain", "edge" }, coll = { "box" } },
    { id = "dune_skirt", model = "plus:lib_dune_skirt", title = "Dune skirt (round 2b)", tags = { "dune", "sand", "terrain", "edge", "desert" }, coll = "none" },
    { id = "pier", model = "plus:lib_pier", title = "Wooden pier (round 2b)", tags = { "pier", "harbour", "port", "water", "dock" }, coll = "none" },
  },
}
