-- COLOSSEUM+ asset library (CPLUS-WORLD-2, 2026-12-26, "-- cpworld2"): THE MONTAGE NATURE KIT - ORIGINAL trees, undergrowth
-- and boulders for the post-credits montage's places (drawn through intro/CpcWorld.lua W.lib*; not room catalog pieces), in
-- place of the code-built ball-on-a-stick trees, stacked-cone pines and noisy-ball rocks. Made headless in Blender by
-- tools/colosseum_plus/assets/make_library_models_cpworld2.py (seeded; no disc data). A model over 60 KB is written in parts
-- (name, name_b, name_c) at the same origin.
local L = { kind = "models", list = {} }
local function add(id, title) L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPWORLD2: " .. title } end
add("lib_tree_oak_a_cpw2", "old forest tree A (gnarled trunk, flared roots, limbs, mossy bark, vines, lobed leaf clusters) - part 1")
add("lib_tree_oak_a_b_cpw2", "old forest tree A - part 2")
add("lib_tree_oak_a_c_cpw2", "old forest tree A - part 3")
add("lib_tree_oak_b_cpw2", "old forest tree B - part 1")
add("lib_tree_oak_b_b_cpw2", "old forest tree B - part 2")
add("lib_tree_oak_b_c_cpw2", "old forest tree B - part 3")
add("lib_tree_oak_lod_cpw2", "old forest tree, far LOD")
add("lib_tree_pine_a_cpw2", "conifer A (tiers of drooping needle fans)")
add("lib_tree_pine_b_cpw2", "conifer B")
add("lib_tree_pine_lod_cpw2", "conifer, far LOD")
add("lib_tree_snowpine_a_cpw2", "snow-loaded conifer A (needle mass, fans, snow drifts on every tier, snow foot)")
add("lib_tree_snowpine_b_cpw2", "snow-loaded conifer B")
add("lib_tree_snowpine_lod_cpw2", "snow-loaded conifer, far LOD")
add("lib_tree_dead_a_cpw2", "dead charred tree A (split top, snapped limbs, ash)")
add("lib_tree_dead_b_cpw2", "dead charred tree B")
add("lib_fern_cpw2", "fern crown")
add("lib_bush_cpw2", "leafy shrub")
add("lib_moss_cpw2", "moss mound")
add("lib_rock_a_cpw2", "boulder A (cleaved facets, strata, light cap; neutral grey, tinted in code)")
add("lib_rock_b_cpw2", "boulder B (flat)")
add("lib_rock_c_cpw2", "boulder C (tall)")
add("lib_rock_moss_cpw2", "boulder with a moss cap")
add("lib_rock_hero_cpw2", "boulder, fine (near the camera)")
return L
