-- COLOSSEUM+ asset library (assets round 1): Lights and lamps pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Lamps, lanterns, tube lights, light bars. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "lights", title = "Lights and lamps", room = "M2_hotel_1F",
  list = {
    { id = "barrel_lantern", title = "Lantern on a barrel", tags = { "lantern", "lamp", "barrel" }, room = "M2_guild_1F_2", box = { -45.9, -0.5, -21.6, -37.1, 18.1, -12.9 } },
    { id = "barrel_lantern_b", title = "Lantern on a barrel (b)", tags = { "lantern", "lamp", "barrel" }, room = "M2_guild_1F_2", box = { 38.4, -0.5, -22.4, 47.2, 19.6, -13.8 } },
    { id = "wall_lamp_round", title = "Round wall lamp", tags = { "lamp", "wall", "light" }, coll = "none", box = { -14, 14.3, -84.8, -7.5, 22.1, -80.9 } },
    { id = "wall_sconce", title = "Wall sconce", tags = { "lamp", "wall", "light" }, coll = "none", box = { -67.9, 10.1, -70.4, -63.4, 24.2, -66.3 } },
    { id = "glass_lamp", title = "Glass column lamp", tags = { "lamp", "light" }, box = { -7.5, 10.4, -0.8, -5.2, 16.1, 1.5 } },
    { id = "lamp_cone", title = "Green cone lamp", tags = { "lamp", "light" }, coll = "none", box = { 4.6, 10.8, -1, 7.4, 17.2, 1.7 } },
    { id = "street_lamp", title = "Street lamp", tags = { "lamp", "street", "light", "post" }, room = "M4_out", coll = { "cyl", r = 1.5 }, box = { 205.7, 24.8, -47.2, 219.2, 98.6, -44.8 } },
    { id = "tube_light", title = "Tube light", tags = { "light", "tube", "wall" }, room = "M4_subway_B2_1", coll = "none", box = { -17.2, 67.1, -14.2, -11, 78.9, -10.9 } },
    { id = "tube_light_b", title = "Tube light (wide)", tags = { "light", "tube", "wall" }, room = "M4_subway_B2_1", coll = "none", box = { -18.4, 22.3, -14.2, -9.8, 39.7, -9.7 } },
    { id = "red_light_bar", title = "Red light bar", tags = { "light", "bar", "red" }, room = "D1_out", coll = "none", box = { -182.2, -0.2, 39.8, -175.8, 1.2, 49.2 } },
    { id = "lamp_stand", title = "Curved lamp stand", tags = { "lamp", "stand" }, room = "M2_police_1F", coll = { "cyl", r = 1.5 }, box = { 1.7, -7.3, -24.6, 5.8, 9.9, -17.3 } },
  },
}
