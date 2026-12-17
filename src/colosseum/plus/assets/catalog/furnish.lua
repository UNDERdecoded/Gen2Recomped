-- COLOSSEUM+ asset library (INTERIORS round 1): the INTERIOR DRESSING kit's furniture - CUT DEFINITIONS only
-- (COLOSSEUM_PLUS.md 17.14). Every piece is cut AT RUN TIME from the player's own imported cache (assets/Pieces.lua):
-- a disc room NAME and a box in that room's units; no disc data here.
--
-- CAMERA RULE (user, 2026-12-16): the field camera looks north from a fixed angle, so every piece here is
-- NORMALISED: at f = 0 its FRONT faces +z (south, the camera). Pieces cut from a disc room's north wall face the
-- camera already; pieces that stood on a side wall carry `yaw` (270 = their front faced +x / east in the disc room,
-- 90 = it faced -x / west). The furnishing rules (assets/Furnish.lua) then turn a piece only by the wall it stands
-- against: north wall f = 0, west wall f = 90 (front to the east), east wall f = 270 (front to the west), free
-- standing f = 0. Counters that the disc keeps on a room's EAST side (`side = "east"`, the clerk behind them on the
-- east) stay there unturned: a mart's counter in Agate / Phenac stands like that.
-- Sources studied (round kit scratch_claude/colosseum/interiors1): M3_houseA/B (Agate homes), M3_shop / M3_pc (Agate
-- mart / centre), M1_houseB/C, M1_shop, M1_pc (Phenac), M2_houseA, M2_shop (Pyrite), M4_kanpo, M4_houseA, M4_shop,
-- M4_junk (the Under).
return {
  kind = "pieces", theme = "furnish", title = "Interior dressing", room = "M3_houseA_1F",
  list = {
    -- Agate (wood / green): kitchens, beds, shelves, the lounge corner
    { id = "agate_kitchen", title = "Agate kitchen run (stove, sink, fridge)", tags = { "kitchen", "counter", "agate", "north_wall" }, coll = { "box" }, box = { 1.3, -0.2, -21.0, 40.0, 18.2, -6.1 } },
    { id = "agate_kitchen_b", title = "Agate kitchen run (green fridge)", room = "M3_houseB_1F", tags = { "kitchen", "counter", "agate", "north_wall" }, coll = { "box" }, box = { -39.5, -0.1, -19.3, -0.5, 18.3, -5.9 } },
    { id = "agate_bed", title = "Agate log bed", tags = { "bed", "agate", "north_wall" }, coll = { "box" }, box = { -14.1, -0.2, -18.4, 0.2, 10.2, 5.4 } },
    { id = "agate_wall_shelf", title = "Bottle shelf (wall, y 13.8)", tags = { "shelf", "wall", "agate", "clutter" }, coll = "none", box = { 3.6, 13.8, -19.2, 28.4, 18.8, -13.8 } },
    { id = "agate_wall_shelf_b", title = "Bottle shelf b (wall, y 13.9)", room = "M3_houseB_1F", tags = { "shelf", "wall", "agate", "clutter" }, coll = "none", box = { -27.4, 13.9, -19.3, -2.6, 18.9, -13.9 } },
    { id = "agate_side_table", title = "Side table with a vase", tags = { "table", "vase", "agate", "clutter" }, coll = { "cyl", r = 5 }, box = { 26.0, -0.2, 2.4, 38.0, 16.2, 14.7 } },
    { id = "agate_chair", title = "Wooden chair", tags = { "chair", "agate" }, box = { 28.5, -0.2, -5.7, 36.2, 10.4, 3.0 } },
    { id = "agate_bookcase", title = "Low bookcase (long)", tags = { "bookcase", "shelf", "agate", "north_wall" }, coll = { "box" }, yaw = 90, box = { -39.9, -0.3, -19.9, -24.5, 17.1, 23.4 } },
    { id = "agate_lounge", title = "Rug, low table and sofa", room = "M3_houseB_1F", tags = { "rug", "sofa", "table", "agate", "centre" }, coll = "none", box = { 3.9, -0.2, -17.3, 39.2, 9.5, 27.1 } },
    { id = "agate_table_cloth", title = "Table with a check cloth", room = "M3_houseB_1F", tags = { "table", "agate", "centre" }, coll = { "box" }, box = { -25.7, -0.1, 6.7, -12.3, 9.1, 20.1 } },
    { id = "potted_plant", title = "Potted plant (leafy)", room = "M3_houseB_1F", tags = { "plant", "pot", "corner" }, coll = { "cyl", r = 4 }, box = { 28.5, -0.1, -17.6, 39.1, 15.5, -6.4 } },
    { id = "tv_flat", title = "Flat TV on a stand", room = "M3_houseB_1F", tags = { "tv", "north_wall" }, coll = { "box" }, box = { 12.7, -0.1, -15.6, 27.3, 15.6, -9.9 } },
    -- shops: shelves (north wall), counters (east side), display stands (free)
    { id = "mart_shelf_wood", title = "Mart shelves (Agate)", room = "M3_shop_1F", tags = { "mart", "shelf", "goods", "north_wall" }, coll = { "box" }, box = { -17.3, -0.2, -49.2, 27.5, 25.2, -32.4 } },
    { id = "mart_counter_wood", title = "Mart counter (Agate, east side)", room = "M3_shop_1F", tags = { "mart", "counter", "east_side" }, coll = { "box" }, side = "east", box = { 20.5, -0.2, -21.7, 50.3, 16.9, 21.0 } },
    { id = "mart_stand_wood", title = "Mart display stand (Agate)", room = "M3_shop_1F", tags = { "mart", "stand", "goods", "centre" }, coll = { "box" }, box = { -10.6, -0.2, -18.1, 9.0, 15.6, 10.5 } },
    { id = "mart_stand_white_a", title = "Mart display stand (Phenac a)", room = "M1_shop_1F", tags = { "mart", "stand", "goods", "centre" }, coll = { "box" }, box = { -48.9, -0.2, -59.8, -27.0, 15.6, -37.9 } },
    { id = "mart_stand_white_b", title = "Mart display stand (Phenac b)", room = "M1_shop_1F", tags = { "mart", "stand", "goods", "centre" }, coll = { "box" }, box = { 25.8, -0.2, -60.2, 49.7, 15.6, -36.3 } },
    { id = "mart_counter_white", title = "Mart counter (Phenac, east side)", room = "M1_shop_1F", tags = { "mart", "counter", "east_side" }, coll = { "box" }, side = "east", box = { 17.1, -0.3, 0.8, 50.2, 17.4, 43.3 } },
    { id = "mart_counter_pyrite", title = "Shop counter (Pyrite)", room = "M2_shop_1F", tags = { "mart", "counter", "north_wall" }, coll = { "box" }, box = { -14.8, -0.3, -77.8, 30.9, 19.0, -50.3 } },
    { id = "mart_case_pyrite", title = "Display case (Pyrite)", room = "M2_shop_1F", tags = { "mart", "case", "goods" }, coll = { "box" }, yaw = 90, box = { -26.4, -0.2, -39.2, -15.4, 15.6, -10.6 } },
    { id = "mart_stand_under", title = "Display stand (the Under)", room = "M4_shop_1F", tags = { "mart", "stand", "goods", "centre", "under" }, coll = { "box" }, box = { -31.7, -0.2, 2.7, -19.3, 15.6, 25.1 } },
    -- POKeMON centre / rest house
    { id = "pc_counter_wood", title = "Heal counter (Agate)", room = "M3_pc_1F", tags = { "pc", "counter", "heal", "north_wall" }, coll = { "box" }, box = { -24.7, -0.3, -40.7, 24.7, 20.9, -10.0 } },
    { id = "pc_counter_white", title = "Heal counter (Phenac)", room = "M1_pc_1F", tags = { "pc", "counter", "heal", "north_wall" }, coll = { "box" }, box = { -31.1, -0.3, -62.2, 11.2, 20.9, -19.2 } },
    { id = "pc_terminal", title = "PC terminal (green screen)", room = "M1_pc_1F", tags = { "pc", "terminal", "screen" }, coll = { "box" }, box = { -39.4, -0.3, -6.4, -20.6, 11.9, 12.5 } },
    { id = "pc_table", title = "Waiting table", room = "M1_pc_1F", tags = { "table", "pc", "centre" }, coll = { "box" }, box = { 19.8, -0.3, -20.2, 40.2, 8.2, 14.2 } },
    { id = "pc_chair", title = "Blue chair", room = "M1_pc_1F", tags = { "chair", "pc" }, box = { 41.3, -0.2, -13.7, 48.6, 9.6, -8.3 } },
    { id = "pc_sign", title = "P.C. wall sign (wall, high)", room = "M1_pc_1F", tags = { "pc", "sign", "wall" }, coll = "none", box = { -20.2, 24.8, -60.2, 0.2, 36.2, -57.7 } },
    -- Phenac (white stone): shelves, rugs, wardrobes, pictures
    { id = "plate_shelf", title = "Plate shelf (wall, y 15.8)", room = "M1_houseC_1F", tags = { "shelf", "wall", "kitchen", "clutter" }, coll = "none", box = { -20.3, 15.8, -30.2, -8.9, 21.5, -25.9 } },
    { id = "table_rug_gold", title = "Table on a gold rug", room = "M1_houseC_1F", tags = { "table", "rug", "centre" }, coll = "none", box = { -27.3, -0.2, -12.6, -0.7, 9.4, 22.5 } },
    { id = "wardrobe", title = "Wardrobe", room = "M1_houseC_1F", tags = { "wardrobe", "cabinet", "north_wall" }, coll = { "box" }, yaw = 90, box = { 31.8, -0.2, 22.7, 40.2, 18.2, 39.1 } },
    { id = "picture_red", title = "Red framed picture (wall)", room = "M1_houseB_1F", tags = { "picture", "wall", "decor" }, coll = "none", yaw = 90, box = { 21.1, 11.3, -60.3, 23.3, 16.0, -56.1 } },
    { id = "picture_torchic", title = "Framed picture (wall)", room = "M3_pc_1F", tags = { "picture", "wall", "decor" }, coll = "none", box = { -24.2, 11.8, -39.2, -19.7, 17.2, -38.5 } },
    { id = "picture_frame", title = "Framed painting (wall)", room = "M1_houseB_1F", tags = { "picture", "wall", "decor" }, coll = "none", yaw = 270, box = { -20.2, 11.3, -61.2, -19.4, 16.0, -56.8 } },
    -- Pyrite (scrap): chairs, bonsai, bins
    { id = "chair_swivel", title = "Swivel chair", room = "M2_houseA_1F", tags = { "chair", "pyrite" }, box = { -28.2, -0.1, -6.3, -19.2, 11.4, 0.7 } },
    { id = "bonsai", title = "Bonsai in a pot", room = "M2_houseA_1F", tags = { "plant", "pot", "corner", "pyrite" }, coll = { "cyl", r = 4 }, box = { -35.5, -0.2, 6.3, -24.5, 13.2, 17.8 } },
    { id = "bin", title = "Waste bin", room = "M2_houseA_1F", tags = { "bin", "clutter" }, box = { -27.6, -0.2, -13.3, -22.6, 3.6, -8.7 } },
    -- the Under (industrial): crates, tubes, drums, low tables
    { id = "under_crates", title = "Under crate pile", room = "M4_kanpo_1F", tags = { "crate", "under", "clutter", "corner" }, coll = { "box" }, box = { 9.6, -0.2, -4.4, 30.8, 15.2, 20.2 } },
    { id = "under_crate_stack", title = "Under crate stack", room = "M4_kanpo_1F", tags = { "crate", "under", "clutter", "corner" }, coll = { "box" }, box = { -25.1, -0.2, -7.8, -13.6, 15.2, 3.6 } },
    { id = "glass_tube", title = "Glass specimen tube", room = "M4_kanpo_1F", tags = { "tube", "glass", "under", "light" }, coll = { "cyl", r = 3 }, box = { 17.8, -0.2, -9.3, 24.2, 15.2, -3.7 } },
    { id = "under_low_table", title = "Low table (the Under)", room = "M4_houseA_1F", tags = { "table", "under", "centre" }, coll = { "box" }, box = { 26.4, -0.3, 8.8, 51.0, 11.2, 34.2 } },
    { id = "under_plant", title = "Potted tree (the Under)", room = "M4_houseA_1F", tags = { "plant", "pot", "corner", "under" }, coll = { "cyl", r = 4 }, box = { 37.3, -0.2, -62.7, 49.0, 20.5, -51.9 } },
    { id = "under_drums", title = "Steel drums", room = "M4_houseA_1F", tags = { "drum", "barrel", "under", "clutter", "corner" }, coll = { "box" }, box = { -37.8, -0.2, 8.0, -23.2, 14.2, 28.4 } },
    { id = "junk_heap", title = "Junk heap", room = "M4_junk_1F", tags = { "junk", "scrap", "clutter" }, coll = { "box" }, box = { 15.6, -0.2, -25.8, 24.9, 10.8, -15.2 } },
    { id = "trash_bin", title = "Trash bin", room = "M4_junk_1F", tags = { "bin", "clutter", "under" }, coll = { "cyl", r = 4 }, box = { -27.7, -0.2, -14.2, -13.8, 9.1, 1.2 } },
    -- round-1 pieces that stood on a side wall, turned to face the camera at f = 0 (CAMERA RULE)
    { id = "bed_purple", title = "Purple bed (head north)", room = "M2_hotel_1F", tags = { "bed", "north_wall" }, coll = { "box" }, yaw = 270, box = { 9.9, 0.3, -121.3, 33.4, 8.3, -99 } },
    { id = "bed_purple_bin", title = "Purple bed and bin (head north)", room = "M2_hotel_1F", tags = { "bed", "north_wall" }, coll = { "box" }, yaw = 90, box = { -59.7, -0.1, -102.3, -33.6, 10.9, -78.4 } },
    { id = "dresser", title = "Dresser (front south)", room = "M1_houseB_1F", tags = { "dresser", "north_wall" }, coll = { "box" }, yaw = 90, box = { 20.8, -0.2, 11.8, 30.2, 20.4, 32.2 } },
    { id = "shutter", title = "Window shutter (front south)", room = "M2_hotel_1F", tags = { "window", "wall" }, coll = "none", yaw = 90, box = { 64.2, 6.2, -54.6, 72.7, 19.3, -42.2 } },
    { id = "locker", title = "Locker (front south)", room = "M2_police_1F", tags = { "locker", "north_wall" }, coll = { "box" }, yaw = 270, box = { -22.8, -1.3, 9.1, -14.4, 20.8, 38.1 } },
    { id = "wall_sconce", title = "Wall sconce (front south)", room = "M2_hotel_1F", tags = { "lamp", "wall", "light" }, coll = "none", yaw = 270, box = { -67.9, 10.1, -70.4, -63.4, 24.2, -66.3 } },
  },
}
