-- COLOSSEUM+ asset library (ROAD round 3): ORIGINAL models in Colosseum's style for the road BIOMES (forest, foothills,
-- volcanic ground), the DESERT's detail and the SEABED map, made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models3.py (seeded; no disc data). PlusModelImport converts each .glb (disc
-- guard) at run time; assets/catalog/original3.lua lists them as library pieces.
return {
  kind = "models",
  list = {
    { id = "lib_cactus_saguaro", file = "models/lib_cactus_saguaro.glb", title = "LIB3: Column cactus" },
    { id = "lib_cactus_barrel", file = "models/lib_cactus_barrel.glb", title = "LIB3: Barrel cactus cluster" },
    { id = "lib_prickly_pear", file = "models/lib_prickly_pear.glb", title = "LIB3: Paddle cactus" },
    { id = "lib_dry_grass", file = "models/lib_dry_grass.glb", title = "LIB3: Dry grass clump" },
    { id = "lib_bones", file = "models/lib_bones.glb", title = "LIB3: Bleached bones in the sand" },
    { id = "lib_ruin_column", file = "models/lib_ruin_column.glb", title = "LIB3: Broken sandstone column" },
    { id = "lib_signpost_old", file = "models/lib_signpost_old.glb", title = "LIB3: Weathered signpost (blank)" },
    { id = "lib_orre_pine", file = "models/lib_orre_pine.glb", title = "LIB3: Conifer" },
    { id = "lib_orre_oak", file = "models/lib_orre_oak.glb", title = "LIB3: Broadleaf tree" },
    { id = "lib_fallen_log", file = "models/lib_fallen_log.glb", title = "LIB3: Mossy fallen log" },
    { id = "lib_basalt_rock", file = "models/lib_basalt_rock.glb", title = "LIB3: Basalt rock" },
    { id = "lib_lava_vent", file = "models/lib_lava_vent.glb", title = "LIB3: Cinder vent" },
    { id = "lib_kelp_tall", file = "models/lib_kelp_tall.glb", title = "LIB3: Tall kelp stand" },
    { id = "lib_barnacle_rock", file = "models/lib_barnacle_rock.glb", title = "LIB3: Barnacle rock" },
    { id = "lib_ship_bow", file = "models/lib_ship_bow.glb", title = "LIB3: Sunken ship's bow" },
    { id = "lib_village_sign", file = "models/lib_village_sign.glb", title = "LIB5: Village signpost (board on posts)" }, -- polish2 (make_library_models5.py)
    { id = "lib_lantern_post", file = "models/lib_lantern_post.glb", title = "LIB5: Lantern post" }, -- polish2
    { id = "lib_laundry_line", file = "models/lib_laundry_line.glb", title = "LIB6: Laundry line" }, -- road6 (make_library_models6.py)
    { id = "lib_workbench", file = "models/lib_workbench.glb", title = "LIB6: Workbench on trestles" }, -- road6
    { id = "lib_harbour_lamp", file = "models/lib_harbour_lamp.glb", title = "LIB5: Harbour lamp" }, -- polish2
  },
}
