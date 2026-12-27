-- COLOSSEUM+ asset library (CPLUS-INTRO-12, 2026-12-26, "-- cpintro12"): THE HUNTER CRAFT - ORIGINAL pursuit vehicles for
-- the opening cinematic's beast chases and the post-credits montage's chases (drawn through intro/CpiCraft.lua; not room
-- catalog pieces). Made headless in Blender by tools/colosseum_plus/assets/make_library_models_cpintro12.py (seeded; no disc
-- data). A model over 60 KB is written in parts (name, name_b, name_c) at the same origin; *_glow = its emissive parts.
local L = { kind = "models", list = {} }
local function add(id, title) L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPINTRO12: " .. title } end
add("lib_craft_bike_cpi12", "the hunters' HOVER-BIKE (hull, fairing, engine pods, dart guns, fins, skids, rider) - part 1")
add("lib_craft_bike_b_cpi12", "the hunters' HOVER-BIKE - part 2")
add("lib_craft_bike_c_cpi12", "the hunters' HOVER-BIKE - part 3") -- cpintro13 (detail pass 2: vents, stripes, rivets, rider kit)
add("lib_craft_gunship_d_cpi12", "the HARPOON GUNSHIP - part 4") -- cpintro13 (doors, grilles, glints, winch, dish)
add("lib_craft_gunship_e_cpi12", "the HARPOON GUNSHIP - part 5") -- cpintro13
add("lib_craft_gunship_f_cpi12", "the HARPOON GUNSHIP - part 6") -- cpintro13 (fin seams / plates, stabiliser stripes, boom rivets)
add("lib_craft_boat_c_cpi12", "the hunters' JET BOAT - part 3") -- cpintro13 (windows, life ring, crates, spray rails)
add("lib_craft_sub_b_cpi12", "the hunters' PURSUIT SUB - part 2") -- cpintro13 (vents, walkway, prop shroud)
add("lib_craft_sub_c_cpi12", "the hunters' PURSUIT SUB - part 3") -- cpintro13
add("lib_craft_drone_c_cpi12", "the HUNTER DRONE - part 3") -- cpintro13 (vents, striped arms, studs, cameras)
add("lib_craft_bike_glow_cpi12", "the HOVER-BIKE's lights (exhausts, headlamps, tail lights, hover strip, visor)")
add("lib_craft_gunship_cpi12", "the HARPOON GUNSHIP (fuselage, canopy, twin-fin boom, ducted lift fans, harpoon rails, missile pods, turret, skids) - part 1")
add("lib_craft_gunship_b_cpi12", "the HARPOON GUNSHIP - part 2")
add("lib_craft_gunship_c_cpi12", "the HARPOON GUNSHIP - part 3")
add("lib_craft_gunship_glow_cpi12", "the GUNSHIP's lights (exhausts, nav lights, beacons, searchlight, cockpit glow)")
add("lib_craft_rotor_cpi12", "a three-blade lift rotor (spun about +Y)")
add("lib_craft_boat_cpi12", "the hunters' JET BOAT (V hull, cabin, radar arch, bow net cannon, outboards, rails, crew) - part 1")
add("lib_craft_boat_b_cpi12", "the hunters' JET BOAT - part 2")
add("lib_craft_boat_glow_cpi12", "the JET BOAT's lights (searchlight, nav lights, jets, dash, visors)")
add("lib_craft_sub_cpi12", "the hunters' PURSUIT SUB (cigar hull, sail, dive planes, cross tail, harpoon tubes, sonar)")
add("lib_craft_sub_glow_cpi12", "the PURSUIT SUB's lights (viewports, searchlights, beacon)")
add("lib_craft_prop_cpi12", "a five-blade propeller (spun about +Z)")
add("lib_craft_drone_cpi12", "the HUNTER DRONE (armoured pod, ducted arms, sensor turret, net launcher, skids) - part 1")
add("lib_craft_drone_b_cpi12", "the HUNTER DRONE - part 2")
add("lib_craft_drone_glow_cpi12", "the HUNTER DRONE's lights (sensor eye, duct glow, nav lights)")
add("lib_craft_drone_lod_cpi12", "the HUNTER DRONE, swarm / far LOD (one file, lights baked in)")
-- cpintro15 (CPLUS-INTRO-15, USER 2026-12-26: "A close-up of each vehicle in its chase and an enemy driving it"): the crew
-- set - the bike / boat bodies lost their baked crew (the bike is 3 parts now: part 4 removed) and the gunship / boat their
-- opaque glass; posable crew parts + translucent glass by tools/colosseum_plus/assets/make_library_models_cpintro15.py
add("lib_crew_seat_cpi15", "a hunter's seated legs (pelvis, thighs, knee guards, shins, boots, holster) - posable crew part") -- cpintro15
add("lib_crew_torso_cpi15", "a hunter's torso (harness, chest plate with the red-eye mark, pack, shoulder pads, left arm on the controls)") -- cpintro15
add("lib_crew_head_cpi15", "a hunter's helmet (white shell, red crest, visor frame, chin guard, ear pods, red-eye marks)") -- cpintro15
add("lib_crew_head_glow_cpi15", "a hunter's red visor + the marks' red eyes (emissive)") -- cpintro15
add("lib_crew_arm_cpi15", "a hunter's right arm (elbow pad, forearm guard, glove with the finger out) - aimed by CpiCraft") -- cpintro15
add("lib_craft_gunship_glass_cpi15", "the HARPOON GUNSHIP's canopy glass (translucent, sky glints)") -- cpintro15
add("lib_craft_boat_glass_cpi15", "the JET BOAT's windscreen glass (translucent, sky glints)") -- cpintro15
return L
