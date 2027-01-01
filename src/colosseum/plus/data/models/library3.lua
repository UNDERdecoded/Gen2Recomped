-- COLOSSEUM+ asset library (ROAD round 3): ORIGINAL models in Colosseum's style for the road BIOMES (forest, foothills,
-- volcanic ground), the DESERT's detail and the SEABED map, made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models3.py (seeded; no disc data). PlusModelImport converts each .glb (disc
-- guard) at run time; assets/catalog/original3.lua lists them as library pieces.
return {
  kind = "models",
  list = {
    { id = "lib_cactus_saguaro", file = "models/lib_cactus_saguaro_ms5.glb", title = "LIB3: Column cactus" },
    { id = "lib_cactus_barrel", file = "models/lib_cactus_barrel_cpm1.glb", title = "LIB3: Barrel cactus cluster" }, -- cpmodel1: re-made (make_library_models_cpmodel1.py)
    { id = "lib_prickly_pear", file = "models/lib_prickly_pear.glb", title = "LIB3: Paddle cactus" },
    { id = "lib_dry_grass", file = "models/lib_dry_grass_oc1.glb", title = "LIB3: Dry grass clump" }, -- ocean1
    { id = "lib_bones", file = "models/lib_bones_cpm1.glb", title = "LIB3: Bleached bones in the sand" }, -- cpmodel1
    { id = "lib_ruin_column", file = "models/lib_ruin_column_cpm1.glb", title = "LIB3: Broken sandstone column" }, -- cpmodel1
    { id = "lib_signpost_old", file = "models/lib_signpost_old_mp2.glb", title = "LIB3: Weathered signpost (blank)" }, -- modelsplus2: the rebuilt signpost (library_mp2.lua)
    { id = "lib_orre_pine", file = "models/lib_orre_pine_mp3.glb", title = "LIB3: Conifer" }, -- modelsplus3: the rebuilt conifer (library_mp3.lua)
    { id = "lib_orre_oak", file = "models/lib_orre_oak_cpm7.glb", title = "LIB3: Broadleaf tree" }, -- cpmodel7
    { id = "lib_fallen_log", file = "models/lib_fallen_log_cpm1.glb", title = "LIB3: Mossy fallen log" }, -- cpmodel1
    { id = "lib_basalt_rock", file = "models/lib_basalt_rock_mp2.glb", title = "LIB3: Basalt rock" }, -- modelsplus2: the rebuilt basalt columns
    { id = "lib_lava_vent", file = "models/lib_lava_vent_mp2.glb", title = "LIB3: Cinder vent" }, -- modelsplus2: the rebuilt cinder vent
    { id = "lib_kelp_tall", file = "models/lib_kelp_tall_uw1.glb" --[[ under1 ]], title = "LIB3: Tall kelp stand" }, -- cpmodel4
    { id = "lib_barnacle_rock", file = "models/lib_barnacle_rock_uw1.glb" --[[ under1 ]], title = "LIB3: Barnacle rock" }, -- cpmodel1
    { id = "lib_ship_bow", file = "models/lib_ship_bow_uw1.glb" --[[ under1 ]], title = "LIB3: Sunken ship's bow" },
    { id = "lib_village_sign", file = "models/lib_village_sign_cpm3.glb", title = "LIB5: Village signpost (board on posts)" }, -- cpmodel3: re-made (make_library_models_cpmodel3.py) -- polish2 (make_library_models5.py)
    { id = "lib_lantern_post", file = "models/lib_lantern_post_mi1.glb", title = "LIB5: Lantern post" }, -- polish2
    { id = "lib_laundry_line", file = "models/lib_laundry_line_ms5.glb", title = "LIB6: Laundry line" }, -- road6 (make_library_models6.py)
    { id = "lib_workbench", file = "models/lib_workbench_mi1.glb", title = "LIB6: Workbench on trestles" }, -- road6
    { id = "lib_harbour_lamp", file = "models/lib_harbour_lamp_oc1.glb", title = "LIB5: Harbour lamp" }, -- polish2 -- ocean1
  },
}
