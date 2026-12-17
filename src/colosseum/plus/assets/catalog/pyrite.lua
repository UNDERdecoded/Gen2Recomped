-- COLOSSEUM+ asset library (assets round 1): Pyrite Town pieces - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17).
-- Pyrite's rust and corrugated metal: crates, barrels, pipes, sheds. Every piece is cut AT RUN TIME from the player's own imported
-- cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
return {
  kind = "pieces", theme = "pyrite", title = "Pyrite Town", room = "M2_out",
  list = {
    { id = "ore_works", title = "Ore works building", tags = { "building", "machinery", "factory", "rust" }, coll = { "box" }, box = { 15.7, -19.9, -505.5, 257.1, 120.3, -299.7 } },
    { id = "water_tank", title = "Riveted water tank", tags = { "tank", "machinery", "rust" }, box = { 32.7, -2.6, 25.1, 144.2, 69.9, 136.6 } },
    { id = "furnace_shed", title = "Furnace shed", tags = { "building", "shed", "machinery" }, coll = { "box" }, box = { -84.1, -1.5, -384.1, 20.1, 94.9, -279.5 } },
    { id = "street_clutter", title = "Street clutter (signs, crates)", tags = { "junk", "clutter", "signs" }, coll = "none", box = { -162.8, -0.4, -150.3, -84.3, 55.2, -17.3 } },
    { id = "crate_stack_barrel", title = "Crate stack with barrels", tags = { "crate", "barrel", "stack" }, coll = { "box" }, box = { 81.2, -1, 131.8, 114.1, 22.8, 168.9 } },
    { id = "pipe_bend", title = "Pipe bend", tags = { "pipe", "rust" }, coll = "none", box = { 205.2, 100.3, -369.3, 216.7, 104.2, -353.4 } },
    { id = "grate_plate", title = "Holed floor plate", tags = { "plate", "grate", "floor", "rust", "edge", "south_edge" }, coll = "none", box = { 20.2, 35.5, -679.3, 52, 36.7, -657.9 } },
    { id = "pipe_l", title = "L pipe", tags = { "pipe", "rust" }, coll = "none", box = { 187.1, 92.5, -410.7, 212.8, 95.5, -381.3 } },
    { id = "crates_red_teal", title = "Red and teal crates with barrel", tags = { "crate", "barrel", "stack" }, coll = { "box" }, box = { 144.2, -0.2, -282.1, 168.8, 22.6, -255.1 } },
    { id = "crate_stack_a", title = "Teal crate stack", tags = { "crate", "stack", "container" }, coll = { "box" }, box = { 176.8, -0.2, -624.4, 198.9, 22.8, -603 } },
    { id = "pipe_u", title = "U pipe", tags = { "pipe", "rust" }, coll = "none", box = { 201.1, 101.4, -385.5, 215.6, 114.5, -379.4 } },
    { id = "crate_stack_b", title = "Teal crate stack (tall)", tags = { "crate", "stack", "container" }, coll = { "box" }, box = { 164.2, -0.2, -302.9, 184.9, 22.8, -281.6 } },
    { id = "crates_barrel", title = "Crates and barrel", tags = { "crate", "barrel" }, coll = { "box" }, box = { -162.3, -0.2, 105.4, -126.1, 22.6, 140.1 } },
    { id = "crate_pair", title = "Crate pair", tags = { "crate", "container" }, coll = { "box" }, box = { -9, -0.2, -30.2, 58.5, 22.8, 49 } },
    { id = "crates_low", title = "Low crates with barrel", tags = { "crate", "barrel" }, coll = { "box" }, box = { -44.6, -0.2, -106.6, -16.1, 16.3, -59.7 } },
    { id = "barrel_group", title = "Barrel group", tags = { "barrel", "rust" }, box = { 156.7, -0.2, -623.3, 180.3, 9.8, -606.8 } },
    { id = "barrel_sheet", title = "Barrel and rusted sheet", tags = { "barrel", "rust", "sheet" }, box = { 88.3, -0.3, 124.5, 104, 13.3, 136.8 } },
    { id = "barrel_lying_box", title = "Lying barrel and box", tags = { "barrel", "box", "rust" }, coll = { "box" }, box = { -129.1, -0.2, 106.5, -110.9, 6.1, 119.3 } },
    { id = "barrel_lying", title = "Lying barrel", tags = { "barrel", "rust" }, box = { 152.9, -0.2, -299.8, 162.8, 6.1, -288.2 } },
    { id = "barrel", title = "Rusty barrel", tags = { "barrel", "rust" }, box = { -82, -0.2, -305.5, -75.3, 9.8, -298.8 } },
  },
}
