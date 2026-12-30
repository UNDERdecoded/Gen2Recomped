-- COLOSSEUM+ asset library (LEGENDS round 21): ORIGINAL models for THE BROOD WORKS (MQH: incubator racks, nursery cribs, the
-- SHADOW LAMP, the empty shells, the heat-vent valves), made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_l21.py (seeded; no disc data). assets/catalog/legends2.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_incubator_rack", file = "models/lib_incubator_rack_cpm2.glb", title = "LIB-L21: Incubator rack (glass cradles, heat coils)" }, -- cpmodel2
    { id = "lib_egg_crib", file = "models/lib_egg_crib_cpm2.glb", title = "LIB-L21: Nursery crib (an egg under a violet bulb)" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_shadow_lamp", file = "models/lib_shadow_lamp_cpm3.glb", title = "LIB-L21: THE SHADOW LAMP (gantry, violet glass cage)" }, -- cpmodel3
    { id = "lib_egg_shells", file = "models/lib_egg_shells_cpm3.glb", title = "LIB-L21: Empty eggshells in a tray" }, -- cpmodel3
    { id = "lib_vent_valve", file = "models/lib_vent_valve_cpm1.glb", title = "LIB-L21: Heat-vent valve (hand wheel, gauge, stack)" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
  },
}
