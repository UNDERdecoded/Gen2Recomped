-- COLOSSEUM+ asset library (assets round 1): ORIGINAL models in Colosseum's style (COLOSSEUM_PLUS.md 17.5),
-- made headless in Blender by tools/colosseum_plus/assets/make_library_models.py (seeded; no disc data:
-- every shape and the few 64 x 64 painted textures are generated there; light and AO baked into vertex
-- colours like the disc's rooms). PlusModelImport converts each .glb (disc guard) at run time; the
-- asset catalog (assets/catalog/original.lua) lists them beside the disc pieces.
return {
  kind = "models",
  list = {
    { id = "lib_reeds", file = "models/lib_reeds_oc1.glb", title = "LIB: oasis reeds" }, -- ocean1
    { id = "lib_desert_shrub", file = "models/lib_desert_shrub.glb", title = "LIB: desert shrub" },
    { id = "lib_seaweed", file = "models/lib_seaweed_uw1.glb" --[[ under1 ]], title = "LIB: seaweed fronds" }, -- cpmodel4
    { id = "lib_coral_rock", file = "models/lib_coral_rock_uw1.glb" --[[ under1 ]], title = "LIB: coral-like rock" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_climb_face", file = "models/lib_climb_face.glb", title = "LIB: stepped climb face" },
    { id = "lib_cracked_rock", file = "models/lib_cracked_rock.glb", title = "LIB: cracked rock (ROCK SMASH)" },
    { id = "lib_boulder", file = "models/lib_boulder.glb", title = "LIB: boulder (STRENGTH)" },
    { id = "lib_fog_vent", file = "models/lib_fog_vent.glb", title = "LIB: fog vent" },
    { id = "lib_gym_sign", file = "models/lib_gym_sign_cpm1.glb", title = "LIB: gym sign" }, -- cpmodel1
    { id = "lib_badge_plinth", file = "models/lib_badge_plinth_cpm1.glb", title = "LIB: badge plinth" }, -- cpmodel1
    { id = "lib_road_gate_post", file = "models/lib_road_gate_post_cpm3.glb", title = "LIB: road gate post" }, -- cpmodel3: re-made (make_library_models_cpmodel3.py)
    { id = "lib_road_barrier", file = "models/lib_road_barrier_ms3.glb", title = "LIB: road barrier" },
    { id = "lib_camp_tent", file = "models/lib_camp_tent_cpm2.glb", title = "LIB: camp tent" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_campfire", file = "models/lib_campfire_cpm1.glb", title = "LIB: campfire" }, -- cpmodel1
    { id = "lib_lily_pads", file = "models/lib_lily_pads_ms9.glb", title = "LIB: lily pads" },
    { id = "lib_palm_short", file = "models/lib_palm_short_mp3.glb", title = "LIB: short palm" }, -- modelsplus3: the rebuilt palm (library_mp3.lua)
  },
}
