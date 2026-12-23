-- COLOSSEUM+ asset library (POSTGAME round 15): ORIGINAL models for the post-game roads (R10's dry well, R11's stranded boat,
-- R12's Ice Vault door), made headless in Blender by tools/colosseum_plus/assets/make_library_models_pg15.py (seeded; no disc
-- data). assets/catalog/pg15.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_dry_well_pg15", file = "models/lib_dry_well_pg15.glb", title = "LIB-PG15: Dry fieldstone well with a windlass" },
    { id = "lib_stranded_boat_pg15", file = "models/lib_stranded_boat_pg15.glb", title = "LIB-PG15: Stranded fishing boat heeled on the sand" },
    { id = "lib_vault_door_pg15", file = "models/lib_vault_door_pg15.glb", title = "LIB-PG15: Sealed vault door in a cut-stone frame (glyph stones, frost)" },
  },
}
