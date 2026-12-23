-- COLOSSEUM+ asset library (POLISH A, 2026-12-21): ORIGINAL models (data/models/library_pola.lua, made by
-- tools/colosseum_plus/assets/make_library_models_pola.py). Every model's front faces the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "road_pola", title = "Road cave mouths (POLISH A originals)",
  list = {
    { id = "cave_mouth", model = "plus:lib_cave_mouth_pola", title = "Cave mouth in red rock (timber frame, dark tunnel)", tags = { "cave", "mouth", "tunnel", "entrance", "rock", "mine" }, coll = "none" },
    { id = "cave_mouth_sand", model = "plus:lib_cave_mouth_pola_sand", title = "Cave mouth in sand rock (timber frame, dark tunnel)", tags = { "cave", "mouth", "tunnel", "entrance", "rock", "sand" }, coll = "none" },
    { id = "road_gate", model = "plus:lib_road_gate_pola", title = "Road town gate (sandstone pillars, beam, sign)", tags = { "gate", "road", "pillar", "town", "sign" }, coll = "none" }, -- polishA round 2 (the pillars' colliders are road/RoadGate.colliders)
  },
}
