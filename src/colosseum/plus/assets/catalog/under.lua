-- COLOSSEUM+ asset library (assets round 1): The Under pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- The Under's dark steel: girders, ducts, pipes, crates. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "under", title = "The Under", room = "M4_out",
  list = {
    { id = "girder_tower", title = "Girder tower", tags = { "girder", "tower", "steel", "scaffold" }, coll = { "box" }, box = { 121.5, 24.5, -114.2, 227.3, 125.4, -57.6 } },
    { id = "lamp_platform", title = "Platform with lamp", tags = { "platform", "lamp", "steel" }, coll = { "box" }, box = { -361.2, -2.3, -314.5, -296.8, 124.2, -228.8 } },
    { id = "chimney_tv", title = "Chimney pipe and TV", tags = { "pipe", "chimney", "tv" }, box = { -179.3, 24.8, 141.5, -145.7, 96.8, 162.4 } },
    { id = "lamp_platform_small", title = "Small lamp platform", tags = { "platform", "lamp", "steel" }, coll = { "box" }, box = { 66.8, -2.3, -287.4, 102.2, 94.6, -228.9 } },
    { id = "duct_elbow_a", title = "Duct elbow", tags = { "duct", "pipe" }, coll = "none", box = { -184.8, 22.6, 143.4, -152.4, 77.1, 289.8 } },
    { id = "duct_elbow_b", title = "Duct elbow (short)", tags = { "duct", "pipe" }, coll = "none", box = { 54.1, 46.1, 225.7, 77.4, 78.8, 302.2 } },
    { id = "duct_elbow_c", title = "Duct elbow (long)", tags = { "duct", "pipe" }, coll = "none", box = { 142, 49.8, 229.2, 222.1, 103.8, 262.8 } },
    { id = "awning", title = "Steel awning", tags = { "awning", "roof", "steel", "edge", "south_edge" }, coll = "none", box = { 75.6, 24.8, -410.2, 225.7, 62.5, -325 } },
    { id = "crates_barrels", title = "Crates and barrels", tags = { "crate", "barrel" }, coll = { "box" }, box = { -182.6, 24.7, -347.2, -152.1, 47.8, -307.2 } },
    { id = "vent_pipe", title = "Vent pipe", tags = { "pipe", "vent" }, box = { 168, 24.5, -327.1, 231.1, 53.1, -290.1 } },
    { id = "pipe_straight", title = "Straight pipe", tags = { "pipe" }, coll = "none", box = { -159.8, 108.6, -37.9, -127.6, 117.3, -29.3 } },
    { id = "crate_stack", title = "Crate stack (dark)", tags = { "crate", "stack" }, coll = { "box" }, box = { -180.8, 24.7, -370.3, -157.4, 47.6, -338.8 } },
    { id = "pipe_section", title = "Pipe section", tags = { "pipe" }, coll = "none", box = { 209.2, 115.1, 45.8, 221.6, 121.2, 51.9 } },
    { id = "duct_corrugated", title = "Corrugated duct", tags = { "duct", "pipe" }, coll = "none", box = { 210, 131.5, 0.2, 220.6, 136.6, 5.9 } },
    { id = "pipe_bent", title = "Bent pipe", tags = { "pipe" }, coll = "none", box = { -164.4, 82.7, 64, -140.6, 92.2, 66.8 } },
    { id = "crate_pair", title = "Crate pair (dark)", tags = { "crate" }, coll = { "box" }, box = { 146.1, 24.7, -322.2, 167.8, 47.6, -300.6 } },
    { id = "crate_box", title = "Crate with box", tags = { "crate", "box" }, coll = { "box" }, box = { -78.8, 24.7, 200.9, -58.7, 41.3, 215.7 } },
    { id = "barrels_pair", title = "Barrel pair", tags = { "barrel" }, box = { -50.7, 24.7, 196.1, -37, 34.7, 208.5 } },
    { id = "barrel", title = "Barrel (dark)", tags = { "barrel" }, box = { 210.1, 24.7, 131.5, 219.2, 34.7, 141.4 } },
    { id = "barrels_shadow", title = "Barrels with shadow", tags = { "barrel" }, box = { 139.5, 24.7, 77.8, 168.2, 34.7, 107.5 } },
    { id = "barrel_lying", title = "Lying barrel (dark)", tags = { "barrel" }, box = { 191.5, 24.8, 1.9, 222.8, 31.1, 39 } },
    { id = "metal_box", title = "Metal box", tags = { "box", "crate", "steel" }, coll = { "box" }, box = { -20.3, 23.5, -309, -9.7, 25.7, -299.8 } },
    { id = "pipe_hook", title = "Hooked pipe", tags = { "pipe" }, room = "M4_subway_B2_1", coll = "none", box = { -123.2, 67.8, -23.2, -96.8, 78.2, 67.2 } },
    { id = "pipe_elbow", title = "Pipe elbow (dark)", tags = { "pipe" }, room = "M4_subway_B2_1", coll = "none", box = { 91.8, -13.2, -51.2, 118.2, 39.2, -40.8 } },
  },
}
