-- COLOSSEUM+ asset library (KYOGRE round 11, 2026-12-22): ORIGINAL ship pieces for LQ07 (the wreck) and LQ08 (MORROW's
-- storm-ship), made headless in Blender by tools/colosseum_plus/assets/make_library_models_k11.py (seeded; vertex-coloured;
-- no disc data, no game art, no reference image) and packed by pack_glb.py. Catalog theme ship_k11 (assets/catalog/ship_k11.lua).
return {
  kind = "models",
  list = {
    { id = "lib_ship_ladder_k11", file = "models/lib_ship_ladder_k11.glb", title = "LIB-K11: Companion ladder (stringers, treads, hand-ropes, the open hatch it climbs to)" },
    { id = "lib_rope_ladder_k11", file = "models/lib_rope_ladder_k11.glb", title = "LIB-K11: Rope ladder hanging from a breach in a keel (frames, splintered planks)" },
    { id = "lib_keel_breach_k11", file = "models/lib_keel_breach_k11.glb", title = "LIB-K11: Breach in a hold's floor (ragged plank ends, the ladder's top on its bitts)" },
    { id = "lib_mast_foot_k11", file = "models/lib_mast_foot_k11.glb", title = "LIB-K11: Mast foot in a hold (iron-banded spar, fife rail, belaying pins, lines)" },
  },
}
