-- COLOSSEUM+ asset library (POSTGAME round 17, 2026-12-22): R7's DRY GULCH pieces (data/models/library_pg17.lua,
-- tools/colosseum_plus/assets/make_library_models_pg17.py). The bank's rock face is its front (-Y: the camera at f = 0); it runs along X.
return {
  kind = "pieces", theme = "pg17", title = "Original, postgame 17 (R7's dry gulch)",
  list = {
    { id = "gulch_bank", model = "plus:lib_gulch_bank_pg17", title = "Eroded red-rock bank (strata ledges, overhang, talus; 130 u along X)", tags = { "rock", "bank", "cliff", "gulch", "canyon" }, coll = "none" },
    { id = "mud_cracks", model = "plus:lib_mud_cracks_pg17", title = "Mud crackle decal (thin cracks, ~80 u; rpol1)", tags = { "mud", "ground", "dry", "gulch" }, coll = "none" },
    { id = "dry_channel", model = "plus:lib_dry_channel_pg17", title = "Dry channel with gravel (140 u along X)", tags = { "channel", "ground", "dry", "gulch" }, coll = "none" },
  },
}