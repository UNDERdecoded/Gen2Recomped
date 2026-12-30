-- COLOSSEUM+ asset library (CPLUS-PLACES-2, 2026-12-27, "-- cpplaces2"): THE ROAMING LANDS' room sizes of the intro / montage's
-- OWN nature and set-piece models (USER 2026-12-26: "make sure the places in the cutscenes we made are accessible"). No new .glb:
-- each entry points at a montage model (library_cpworld2 nature kit / library_cpworld3 set pieces) with the per-model `scale`
-- (PlusModelImport) the room needs - a room prop cannot scale an original model (assets/Pieces.fieldModel draws it at its own
-- size; cpplaces1 found it), and the montage's rocks are unit-sized, its trees cutscene-sized. Pieces: assets/catalog/beastlands.lua;
-- rooms: data/rooms/rl_stormplain.lua, rl_ashen.lua, rl_mirrorlake.lua.
local L = { kind = "models", list = {} }
local function add(id, file, scale, title) L.list[#L.list + 1] = { id = id, file = "models/" .. file .. ".glb", scale = scale, title = "LIB-CPPLACES2: " .. title } end
-- THE STORMPLAIN: the wind-bent broadleaves (three parts at one origin), the standing stones, mossy boulders, bushes
add("lib_rl_oak_a_cpp2", "lib_tree_oak_a_cpw2", 0.5, "storm broadleaf A trunk + limbs at room size (x0.5, ~38 u)")
add("lib_rl_oak_a_b_cpp2", "lib_tree_oak_a_b_cpw2", 0.5, "storm broadleaf A leaf mass 2 (x0.5)")
add("lib_rl_oak_a_c_cpp2", "lib_tree_oak_a_c_cpw2", 0.5, "storm broadleaf A leaf mass 3 (x0.5)")
add("lib_rl_oak_b_cpp2", "lib_tree_oak_b_cpw2", 0.5, "storm broadleaf B trunk + limbs (x0.5, ~42 u)")
add("lib_rl_oak_b_b_cpp2", "lib_tree_oak_b_b_cpw2", 0.5, "storm broadleaf B leaf mass 2 (x0.5)")
add("lib_rl_oak_b_c_cpp2", "lib_tree_oak_b_c_cpw2", 0.5, "storm broadleaf B leaf mass 3 (x0.5)")
add("lib_rl_standing_a_cpp2", "lib_standing_a_cpw3", 2.0, "standing stone A (x2, ~40 u; run b: x1.3 read as posts)")
add("lib_rl_standing_b_cpp2", "lib_standing_b_cpw3", 2.0, "standing stone B (x2, ~40 u)")
add("lib_rl_rock_hero_cpp2", "lib_rock_hero_cpw2", 13, "boulder, fine (x13, ~25 u across)")
add("lib_rl_rock_moss_cpp2", "lib_rock_moss_cpw2", 11, "mossy boulder (x11, ~20 u across)")
add("lib_rl_rock_a_cpp2", "lib_rock_a_cpw2", 9, "boulder A (x9, ~17 u across)")
add("lib_rl_bush_cpp2", "lib_bush_cpw2", 0.9, "bush (x0.9, ~13 u)")
-- THE ASHEN STEPPE: the charred trees, the ruined wall line
add("lib_rl_dead_a_cpp2", "lib_tree_dead_a_cpw2", 0.7, "charred tree A (x0.7, ~45 u)")
add("lib_rl_dead_b_cpp2", "lib_tree_dead_b_cpw2", 0.7, "charred tree B (x0.7, ~46 u)")
add("lib_rl_ruinwall_a_cpp2", "lib_ruinwall_a_cpw3", 1.4, "ruined wall, low (x1.4, ~22 u long)")
add("lib_rl_ruinwall_b_cpp2", "lib_ruinwall_b_cpw3", 1.4, "ruined wall, arched window (x1.4, ~34 u tall)")
-- THE MIRRORLAKE: the far shore's pines, ferns, the stone in the spring
add("lib_rl_pine_a_cpp2", "lib_tree_pine_a_cpw2", 0.55, "conifer A (x0.55, ~57 u)")
add("lib_rl_pine_b_cpp2", "lib_tree_pine_b_cpw2", 0.55, "conifer B (x0.55, ~57 u)")
add("lib_rl_fern_cpp2", "lib_fern_cpw2", 1.0, "fern clump (x1, ~11 u)")
add("lib_rl_springstone_cpp2", "lib_rock_hero_cpw2", 30, "the stone in the spring (x30, ~58 u across)")
return L
