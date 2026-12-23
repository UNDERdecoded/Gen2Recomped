-- COLOSSEUM+ asset library (POSTGAME round 15, 2026-12-22): original pieces for the post-game roads R10 / R11 / R12
-- (data/models/library_pg15.lua, tools/colosseum_plus/assets/make_library_models_pg15.py). Front = the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "pg15", title = "Original, postgame 15 (R10 / R11 / R12 road stops)",
  list = {
    { id = "dry_well", model = "plus:lib_dry_well_pg15", title = "Dry fieldstone well (windlass, bucket, trough)", tags = { "well", "stone", "desert", "volcanic" }, coll = { "cyl", r = 14 } },
    { id = "stranded_boat", model = "plus:lib_stranded_boat_pg15", title = "Stranded fishing boat on the sand (nets, crate)", tags = { "boat", "coast", "wreck", "beach" }, coll = { "box", w = 58, d = 20 } },
    { id = "vault_door", model = "plus:lib_vault_door_pg15", title = "Sealed vault door in a cut-stone frame", tags = { "door", "vault", "ice", "glyph", "cliff" }, coll = { "box", w = 60, d = 16 } },
  },
}
