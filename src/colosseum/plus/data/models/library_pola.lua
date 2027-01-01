-- COLOSSEUM+ asset library (POLISH A, 2026-12-21): ORIGINAL models made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_pola.py (seeded; no disc data, no game art). The open road's roadside
-- CAVE MOUTHS (road/RoadEntrances: were flat-coloured boxes): a rock outcrop with an arched opening, a timber frame and a
-- tunnel receding into the dark. Origin = the opening's middle on the ground at its front; the opening faces the camera at f 0.
return {
  kind = "models",
  list = {
    { id = "lib_cave_mouth_pola", file = "models/lib_cave_mouth_red_rt1.glb", title = "LIB-PA: Cave mouth (red rock, timber frame, dark tunnel)" },
    { id = "lib_cave_mouth_pola_sand", file = "models/lib_cave_mouth_sand_rt1.glb", title = "LIB-PA: Cave mouth (sand rock, timber frame, dark tunnel)" },
    { id = "lib_road_gate_pola", file = "models/lib_road_gate_pola_cpm6.glb", title = "LIB-PA: Road town gate (sandstone pillars, timber beam, sign board, pennants)" }, -- polishA round 2; cpmodel6
  },
}
