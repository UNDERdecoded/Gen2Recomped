-- COLOSSEUM+ asset library (CPLUS-MINE-3, 2026-12-26, "-- cpmine3"): original pieces for THE BRIGHTVEIN mine (chapter I9;
-- data/models/library_i9.lua, tools/colosseum_plus/assets/make_library_models_i9.py). Front = the field camera (south) at
-- f = 0; origins on the ground. The crystal pieces are baked bright (their glow); rooms add look.glows / pools beside them.
return {
  kind = "pieces", theme = "brightvein", title = "Original, THE BRIGHTVEIN (Cipher's light-crystal mine)",
  list = {
    { id = "ore_cart", model = "plus:lib_i9_orecart", title = "Ore tub on a bogie, loaded with ore + gold crystal (21 x 10 u, 13 u tall)", tags = { "mine", "cart", "vehicle", "metal" }, coll = { "box", w = 20, d = 11 }, light = { none = true } },
    { id = "ore_cart_empty", model = "plus:lib_i9_orecart_empty", title = "Ore tub on a bogie, empty", tags = { "mine", "cart", "metal" }, coll = { "box", w = 20, d = 11 }, light = { none = true } },
    { id = "points", model = "plus:lib_i9_points", title = "Rail points lever with a red target disc (10 x 6 u, 18 u tall)", tags = { "mine", "lever", "rail" }, coll = { "box", w = 9, d = 6 } },
    { id = "timber_set", model = "plus:lib_i9_timberset", title = "Shoring set: two log posts + cap + lagging (58 u wide, 42 u tall; walk through the middle)", tags = { "mine", "timber", "wood" } },
    { id = "lantern", model = "plus:lib_i9_lantern", title = "Miner's lantern on a timber post (24 u tall)", tags = { "mine", "lantern", "light" }, coll = { "box", w = 4, d = 4 } },
    { id = "crystal_s", model = "plus:lib_i9_crystal_s", title = "Gold light crystal, small cluster (~10 u)", tags = { "mine", "crystal", "glow" } },
    { id = "crystal_m", model = "plus:lib_i9_crystal_m", title = "Gold light crystal, medium cluster (~18 u)", tags = { "mine", "crystal", "glow" }, coll = { "box", w = 12, d = 12 } },
    { id = "crystal_l", model = "plus:lib_i9_crystal_l", title = "Gold light crystal, large cluster (~30 u)", tags = { "mine", "crystal", "glow", "landmark" }, coll = { "box", w = 22, d = 22 } },
    { id = "spire", model = "plus:lib_i9_spire", title = "Gold light-crystal floor spire (~45 u tall)", tags = { "mine", "crystal", "glow", "landmark" }, coll = { "box", w = 14, d = 14 } },
    { id = "scar", model = "plus:lib_i9_scar", title = "Harvested crystal scar (grey stumps, drill holes; ~14 u)", tags = { "mine", "crystal", "rock" } },
    { id = "prism", model = "plus:lib_i9_prism", title = "Prism mount (tripod + crystal pane; 17 u tall)", tags = { "mine", "puzzle", "mirror" } },
    { id = "sunlens", model = "plus:lib_i9_sunlens", title = "Sunshaft lens in its stone collar (~22 u across)", tags = { "mine", "puzzle", "lens" } },
    { id = "seal", model = "plus:lib_i9_seal", title = "Crystal seal door (dark; ~48 u wide arch)", tags = { "mine", "door", "puzzle" } },
    { id = "seal_lit", model = "plus:lib_i9_seal_lit", title = "Crystal seal door (lit gold)", tags = { "mine", "door", "puzzle", "glow" } },
    { id = "rig", model = "plus:lib_i9_rig", title = "Cipher harvest rig on rails (clamp arm + drill; 36 x 13 u, 26 u tall)", tags = { "mine", "machine", "cipher", "metal" }, coll = { "box", w = 32, d = 13 } },
    -- cpmine4: B4 THE WORKS + B5 THE HEARTVEIN (make_library_models_i9b.py)
    { id = "shadow_s", model = "plus:lib_i9_shadow_s", title = "Shadow crystal, small cluster (black-violet, red ember core; ~10 u)", tags = { "mine", "crystal", "shadow" } },
    { id = "shadow_m", model = "plus:lib_i9_shadow_m", title = "Shadow crystal, medium cluster (~18 u)", tags = { "mine", "crystal", "shadow" }, coll = { "box", w = 12, d = 12 } },
    { id = "press", model = "plus:lib_i9_press", title = "The INVERSION PRESS (40 x 22 u, 44 u tall)", tags = { "mine", "machine", "cipher", "landmark" }, coll = { "box", w = 40, d = 22 } },
    { id = "conveyor", model = "plus:lib_i9_conveyor", title = "Conveyor run with gold crystal (60 x 12 u, 9 u tall)", tags = { "mine", "machine", "conveyor" }, coll = { "box", w = 60, d = 12 } },
    { id = "vat", model = "plus:lib_i9_vat", title = "Concentrate vat (18 u across, 34 u tall)", tags = { "mine", "machine", "tank" }, coll = { "box", w = 18, d = 18 } },
    { id = "cradle", model = "plus:lib_i9_cradle", title = "Dosing cradle under a glass canopy (14 x 29 u)", tags = { "mine", "machine", "cipher" }, coll = { "box", w = 14, d = 28 } },
    { id = "emitter", model = "plus:lib_i9_emitter", title = "Inversion emitter on a strut tripod (~34 u tall)", tags = { "mine", "machine", "cipher" }, coll = { "box", w = 14, d = 14 } },
    { id = "heartstone", model = "plus:lib_i9_heartstone", title = "THE HEARTSTONE, two-thirds violet (~70 u tall)", tags = { "mine", "crystal", "landmark" }, coll = { "box", w = 40, d = 34 } },
    { id = "heartstone_gold", model = "plus:lib_i9_heartstone_gold", title = "THE HEARTSTONE relit gold (~70 u tall)", tags = { "mine", "crystal", "glow", "landmark" }, coll = { "box", w = 40, d = 34 } },
  },
}
