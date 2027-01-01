-- COLOSSEUM+ asset library (ENEMY CAMP round 1, 2026-12-22): ORIGINAL models for the RUSTFANG RING's poacher camps on the open
-- roads (COLOSSEUM_PLUS.md 47) - tower, palisade, gate, banner, tent, cargo, gear rack and the four CAGES (each with its broken
-- state), made headless in Blender by tools/colosseum_plus/assets/make_library_models_camp1.py (seeded; no disc data).
-- assets/catalog/camp1.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_camp1_watchtower", file = "models/lib_camp1_watchtower_ms3.glb", title = "LIB-CAMP1: Timber lookout tower (ladder, railed platform, canvas roof, alarm bell, pennant)" },
    { id = "lib_camp1_palisade", file = "models/lib_camp1_palisade_ms4.glb", title = "LIB-CAMP1: Palisade run of sharpened lashed logs (48 u)" },
    { id = "lib_camp1_gate", file = "models/lib_camp1_gate_ms3.glb", title = "LIB-CAMP1: Camp gate (posts, lintel, the RING's fang plate, leaves open)" },
    { id = "lib_camp1_banner", file = "models/lib_camp1_banner_ms5.glb", title = "LIB-CAMP1: The RUSTFANG RING's banner on a pole" },
    { id = "lib_camp1_banner_cloth", file = "models/lib_camp1_banner_cloth_ms5.glb", title = "LIB-CAMP1: The RING's banner cloth alone (swayed in the wind at run time; camp2)" },
    { id = "lib_camp1_tent", file = "models/lib_camp1_tent_ms3.glb", title = "LIB-CAMP1: Poachers' ridge tent with an awning" },
    { id = "lib_camp1_cargo", file = "models/lib_camp1_cargo_ms3.glb", title = "LIB-CAMP1: Strapped transport crates with air holes, a net" },
    { id = "lib_camp1_rack", file = "models/lib_camp1_rack_ms3.glb", title = "LIB-CAMP1: Poachers' gear rack (capture poles, nets, ropes)" },
    { id = "lib_camp1_cage_wood", file = "models/lib_camp1_cage_wood_ms4.glb", title = "LIB-CAMP1: Lashed timber pen, roped shut" },
    { id = "lib_camp1_cage_wood_done", file = "models/lib_camp1_cage_wood_done_ms4.glb", title = "LIB-CAMP1: Timber pen broken open (snapped, charred poles)" },
    { id = "lib_camp1_cage_iron", file = "models/lib_camp1_cage_iron_ms3.glb", title = "LIB-CAMP1: Iron cage on a skid, padlocked" },
    { id = "lib_camp1_cage_iron_done", file = "models/lib_camp1_cage_iron_done_ms3.glb", title = "LIB-CAMP1: Iron cage burst open (bars bent, door torn off)" },
    { id = "lib_camp1_cage_energy", file = "models/lib_camp1_cage_energy_ms3.glb", title = "LIB-CAMP1: Energy lock (emitter posts, lit coils, field bars, panel)" },
    { id = "lib_camp1_cage_energy_done", file = "models/lib_camp1_cage_energy_done_ms3.glb", title = "LIB-CAMP1: Energy lock overloaded (coils burnt, a post down)" },
    { id = "lib_camp1_cage_ice", file = "models/lib_camp1_cage_ice_ms4.glb", title = "LIB-CAMP1: Ice seal (ice columns on a stone plinth, frozen chain)" },
    { id = "lib_camp1_cage_ice_done", file = "models/lib_camp1_cage_ice_done_ms4.glb", title = "LIB-CAMP1: Ice seal melted (meltwater, shards, slack chain)" }, -- cpmodel6
  },
}
