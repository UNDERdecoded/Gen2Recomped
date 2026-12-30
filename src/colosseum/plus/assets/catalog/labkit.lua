-- COLOSSEUM+ asset library (CPLUS-MODELS-2, 2026-12-29, "-- cpmodel2"): LAB AND CLINIC pieces the map rounds asked for
-- (data/models/library_cpmodel2.lua). Front = the field camera (south) at f = 0; origins on the ground.
return {
  kind = "pieces", theme = "labkit", title = "Original, LAB AND CLINIC (sign, landmarks, transit case, bed)",
  list = {
    -- cpmodel3: the same steel board with other words (data/models/library_cpmodel3.lua)
    { id = "sign_dock", model = "plus:lib_sign_dock", title = "Steel sign: DOCK (landing pad)", tags = { "sign", "board", "dock", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "sign_slides", model = "plus:lib_sign_slides", title = "Steel sign: SLIDES (moving floors)", tags = { "sign", "board", "lab", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "sign_cells", model = "plus:lib_sign_cells", title = "Steel sign: CELLS", tags = { "sign", "board", "cells", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "sign_hall", model = "plus:lib_sign_hall", title = "Steel sign: HALL", tags = { "sign", "board", "hall", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "sign_tower", model = "plus:lib_sign_tower", title = "Steel sign: TOWER (mast)", tags = { "sign", "board", "tower", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "lab_sign", model = "plus:lib_lab_sign", title = "Lab sign: steel board on two posts (22 u wide, 20 u tall)", tags = { "sign", "board", "lab", "steel" }, coll = { "box", w = 11, d = 2 } },
    { id = "lab_column", model = "plus:lib_lab_column", title = "Landmark: sample column, lit fluid in glass (46 u tall)", tags = { "lab", "landmark", "tank", "machine" }, coll = { "cyl", r = 11 } },
    { id = "lab_scanner", model = "plus:lib_lab_scanner", title = "Landmark: ring scanner with a slide bed (32 u tall)", tags = { "lab", "landmark", "scanner", "machine" }, coll = { "box" } },
    { id = "lab_core", model = "plus:lib_lab_core", title = "Landmark: power core, three field coils (44 u tall)", tags = { "lab", "landmark", "power", "machine" }, coll = { "cyl", r = 12 } },
    { id = "lab_crate", model = "plus:lib_lab_crate", title = "Transit case (11 u; the next one stacks at y + 10)", tags = { "crate", "box", "lab", "storage" }, coll = { "box" } },
    { id = "sick_bed", model = "plus:lib_sick_bed", title = "Clinic bed with a drip stand (head to the back)", tags = { "bed", "clinic", "hospital", "furniture" }, coll = { "box" } },
  },
}
