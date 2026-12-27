-- COLOSSEUM+ asset library (CPLUS-WORLD-4, 2026-12-26, "-- cpworld4"): THE MONTAGE SET-PIECE KIT, PART 2 - ORIGINAL detailed
-- props for the post-credits montage's places (drawn through intro/CpcWorld.lua's cpworld4 layer), in place of the last
-- code-built primitive props (one-prism posts with a ball lamp, prism tents, a cylinder buoy, single-prism masts). USER
-- 2026-12-26: "Check other models in the areas for being too primitive as well add detail and polish". Made headless in
-- Blender by tools/colosseum_plus/assets/make_library_models_cpworld4.py (seeded; no disc data). Over 60 KB -> parts (name,
-- name_b, name_c) at the same origin; "_glow" = the lit faces (baked emissive); "_lod" = the low-preset model.
local L = { kind = "models", list = {} }
local function add(id, title) L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPWORLD4: " .. title } end
local function parts(id, n, title)
  add(id, title .. (n > 1 and " - part 1" or ""))
  for i = 2, n do add((id:gsub("_cpw4$", "_" .. ("bcd"):sub(i - 1, i - 1) .. "_cpw4")), title .. " - part " .. i) end
end
add("lib_lamppost_cpw4", "cast-iron lamp post (plinth, fluted shaft, scrolls, four-pane lantern)")
add("lib_lamppost_glow_cpw4", "lamp post - lantern glass")
add("lib_fencepost_cpw4", "containment fence post (hazard bands, base plate, chain eyes)")
add("lib_fencelamp_cpw4", "containment fence post with a warning beacon")
add("lib_fencelamp_glow_cpw4", "containment fence post - amber beacon")
add("lib_buoy_a_cpw4", "tracking buoy, orange (float, fender, lattice tower, radar reflector, solar panel)")
add("lib_buoy_a_glow_cpw4", "tracking buoy, orange - lamp lens")
add("lib_buoy_b_cpw4", "tracking buoy, yellow")
add("lib_buoy_b_glow_cpw4", "tracking buoy, yellow - lamp lens")
add("lib_ridgetent_a_cpw4", "ridge tent, tan (sagging flysheet, poles, open flap, guys + pegs, a pack)")
add("lib_ridgetent_b_cpw4", "ridge tent, green")
add("lib_scope_cpw4", "survey tripod scope (legs + spreader, fork, tube, dew shield, finder, case)")
add("lib_telescope_cpw4", "pier telescope (pier, equatorial head, counterweights, banded tube)")
parts("lib_dish_cpw4", 2, "radio dish (pedestal, yoke, paneled paraboloid, back ribs, feed + receiver)")
add("lib_dish_glow_cpw4", "radio dish - receiver lamp")
add("lib_weathermast_cpw4", "weather mast (crossarm, anemometer, vane, instrument screen, solar panel)")
parts("lib_mast_cpw4", 3, "lightning mast (square lattice, platform + insulators, rod)")
add("lib_mast_glow_cpw4", "lightning mast - rod tip + red lamps")
add("lib_mast_lod_cpw4", "lightning mast, low preset")
add("lib_mast_lod_glow_cpw4", "lightning mast, low preset - lamps")
add("lib_maststub_cpw4", "the toppled mast's torn base section")
add("lib_maststub_glow_cpw4", "the toppled mast's stub - spark")
parts("lib_radiomast_cpw4", 3, "radio mast (triangular lattice bent near the top, antenna panels, small dish)")
add("lib_radiomast_glow_cpw4", "radio mast - red aviation lamps")
parts("lib_radiomast_lod_cpw4", 2, "radio mast, low preset")
add("lib_radiomast_lod_glow_cpw4", "radio mast, low preset - lamps")
return L
