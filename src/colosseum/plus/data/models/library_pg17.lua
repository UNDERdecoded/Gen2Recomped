-- COLOSSEUM+ asset library (POSTGAME round 17): ORIGINAL models for R7's DRY GULCH (an eroded rock bank, cracked mud, a dry channel),
-- made headless in Blender by tools/colosseum_plus/assets/make_library_models_pg17.py (seeded; no disc data). assets/catalog/pg17.lua.
return {
  kind = "models",
  list = {
    { id = "lib_gulch_bank_pg17", file = "models/lib_gulch_bank_pg17_cpm4.glb", title = "LIB-PG17: Eroded rock bank (strata ledges, overhang, talus; 130 u)" }, -- cpmodel4
    { id = "lib_mud_cracks_pg17", file = "models/lib_mud_cracks_pg17.glb", title = "LIB-PG17: Mud crackle decal (thin cracks, ~80 u; rpol1)" },
    { id = "lib_dry_channel_pg17", file = "models/lib_dry_channel_pg17.glb", title = "LIB-PG17: Dry channel with gravel (140 u)" },
  },
}