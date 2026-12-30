-- COLOSSEUM+ asset library (CPLUS-AERIE2-1, 2026-12-26, "-- cpaerie2"): ORIGINAL models for THE AERIE II as a place - the
-- backers' hunter carrier from the post-credits montage, moored over the NORTHREACH's great glacier. Made headless in Blender
-- by tools/colosseum_plus/assets/make_library_models_cpaerie2.py (seeded; no disc data). Used by the rooms
-- plus:aerie2_tether / plus:aerie2_hold / plus:aerie2_deck through assets/catalog/aerie2.lua.
return {
  kind = "models",
  list = {
    { id = "lib_aerie2_ship_cpa2", file = "models/lib_aerie2_ship_cpa2.glb", title = "LIB-CPAERIE2: the AERIE II's lens hull (gunmetal-violet, pearl panels, gold rim band, bridge dome, engine pods, belly hatch)" },
    { id = "lib_aerie2_shipdet_cpa2", file = "models/lib_aerie2_shipdet_cpa2.glb", title = "LIB-CPAERIE2: the AERIE II's detail (rotor rings, running lights, boarding cable, mooring lines and ice bollards, masts)" },
    { id = "lib_aerie2_lift_cpa2", file = "models/lib_aerie2_lift_cpa2.glb", title = "LIB-CPAERIE2: THE BOARDING TETHER's lift (octagonal deck, cage frame, winch drum, control post)" },
    { id = "lib_aerie2_cradle_cpa2", file = "models/lib_aerie2_cradle_cpa2_cpm4.glb", title = "LIB-CPAERIE2: an empty stasis-pod cradle (clamps sprung, the pod's shell halves open)" }, -- cpmodel4
    { id = "lib_aerie2_holo_cpa2", file = "models/lib_aerie2_holo_cpa2.glb", title = "LIB-CPAERIE2: THE MANIFEST holo table (sixteen pod marks, light rings, globe)" },
    { id = "lib_aerie2_terminal_cpa2", file = "models/lib_aerie2_terminal_cpa2_cpm6.glb", title = "LIB-CPAERIE2: a research-deck record terminal (tilted lit screen, key shelf, species plate)" }, -- cpmodel6
  },
}
