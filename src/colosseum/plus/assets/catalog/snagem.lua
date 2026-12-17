-- COLOSSEUM+ asset library (assets round 1): Snagem Hideout pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Team Snagem's scrap: the hideout engine, scrap plates, wreck hull. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "snagem", title = "Snagem Hideout", room = "S2_out_1",
  list = {
    { id = "hideout_engine", title = "Hideout engine block", tags = { "machinery", "building", "scrap" }, coll = { "box" }, box = { -185.9, -17.5, -40.2, 151.5, 198.6, 243 } },
    { id = "scrap_plate", title = "Scrap plate", tags = { "scrap", "metal", "plate", "edge", "south_edge" }, room = "S2_out_2", coll = "none", box = { -37.5, -0.3, 166, -18, 4.3, 185.6 } },
    { id = "scrap_bars", title = "Scrap bars", tags = { "scrap", "metal" }, room = "S2_out_2", coll = "none", box = { 30.1, -1.9, 169.3, 63.8, 7.6, 207.9 } },
    { id = "scrap_seat", title = "Scrap seat", tags = { "scrap", "metal", "seat" }, room = "S2_out_2", coll = { "box" }, box = { -30.5, -0.5, 198.1, -19.6, 3.2, 210.3 } },
    { id = "scrap_block", title = "Scrap block", tags = { "scrap", "metal", "block" }, room = "S2_out_2", coll = { "box" }, box = { -43.6, -0.9, 196.1, -39, 2.5, 201.3 } },
    { id = "wreck_hull", title = "Wreck hull", tags = { "wreck", "hull", "scrap", "vehicle" }, room = "S2_out_3", coll = { "box" }, box = { -65.5, -0.7, 183.5, -49.4, 2.3, 190.1 } },
  },
}
