-- COLOSSEUM+ asset library (assets round 1): Signs and screens pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Neon, posters, boards, signposts and screens. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "signage", title = "Signs and screens", room = "M4_subway_B2_1",
  list = {
    { id = "neon_station", title = "STATION neon", tags = { "sign", "neon", "text" }, coll = "none", box = { -99, 28.3, -84.2, -62.4, 43.8, -83.8 } },
    { id = "neon_arrow", title = "Neon arrow", tags = { "sign", "neon", "arrow" }, coll = "none", box = { -103.6, 26.9, -88.2, -58.4, 44.7, -84.8 } },
    { id = "chalkboard", title = "Menu chalkboard", tags = { "sign", "board" }, room = "S1_shop_1F", coll = "none", box = { -29.9, -0.7, -11.4, -13.3, 21.2, -9.2 } },
    { id = "wall_terminal", title = "Wall terminal", tags = { "terminal", "screen" }, room = "M2_police_1F", coll = "none", box = { 82.9, 7.7, 9.4, 87.4, 15.9, 10.5 } },
    { id = "poster", title = "Wanted poster", tags = { "poster", "sign" }, room = "M2_police_1F", coll = "none", box = { 23.2, 12, -22.5, 31.1, 21.8, -21.2 } },
    { id = "portrait", title = "Portrait", tags = { "painting", "picture" }, room = "M2_hotel_1F", coll = "none", box = { -45.4, 9.5, -108.1, -39.9, 19.8, -103.4 } },
    { id = "painting", title = "Framed painting", tags = { "painting", "picture" }, room = "M1_houseB_1F", coll = "none", box = { -20.2, 11.3, -61.2, -19.4, 16, -56.8 } },
    { id = "screen_green", title = "Green screen panel", tags = { "screen", "display" }, room = "M2_out", coll = "none", box = { -101, 27.1, -268.2, -74.9, 48.9, -267.8 } },
    { id = "signpost", title = "Signpost", tags = { "sign", "post" }, room = "M2_out", coll = { "cyl", r = 2 }, box = { -81.5, -1.4, 49.5, -38.1, 50.6, 87.8 } },
    { id = "lit_panel", title = "Lit wall panel", tags = { "panel", "light", "window" }, room = "M1_houseB_1F", coll = "none", box = { -10.8, 10.1, -73, 6.7, 20.5, -66.1 } },
  },
}
