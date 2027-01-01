-- COLOSSEUM+ asset library (CPLUS-MODELS-6, 2026-12-29, "-- cpmodel6"): the FAR versions ("<id>_lod", drawn by assets/PieceLod
-- instead of <id> at a distance; same pictures, fewer triangles) of the sixth batch's pieces. The pieces themselves stay listed
-- in their own libraries (files *_cpm6.glb). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpmodel6.py
-- (seeded; no disc data).
local list = {}
for _, n in ipairs({ "aerie2b_tank_cpa2b", "aerie2b_server_cpa2b", "aerie2b_board_cpa2b", "road_gate_pola", "or1_ruin_arch", "scaffold", "market_stall", "obs_dome", "telescope", "league_pylon_lg4", "sighting_stone" }) do
  local second = n == "obs_dome" or n == "telescope" or n == "market_stall" -- (their first try, *_cpm6.glb, is used nowhere)
  list[#list + 1] = { id = "lib_" .. n .. "_lod", file = "models/lib_" .. n .. (n == "scaffold" and "_lod_mv1.glb" --[[ mv1 ]] or second and "_lod_cpm6b.glb" or "_lod_cpm6.glb"), title = "LIB-M6: far version of lib_" .. n }
end
return { kind = "models", list = list }
