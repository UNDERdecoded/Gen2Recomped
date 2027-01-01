-- COLOSSEUM+ asset library (CPLUS-SALVAGE-2, 2026-12-26, "-- cpsalv2"): original pieces for chapter SV "SKYFALL" (data/models/
-- library_salv.lua, tools/colosseum_plus/assets/make_library_models_salv.py). Front = the field camera (south) at f = 0; origins on
-- the ground. THE DRY DOCK's pieces (hull, hull_det, cradle, scaffold / scaffold_b, st_plating, st_fins) all share ONE origin -
-- place them at the SAME x / z / f / scale (the hull lies along x, nose west, ~180 x 70 u, 60 u tall on its cradle).
return {
  kind = "pieces", theme = "salvage", title = "Original, SKYFALL CAMP (the AERIE rebuild: dry dock, camp kit, furrow puzzle pieces)",
  list = {
    -- cpsalv3 (USER: "no low poly models" + "It should look like our crashed ship from the cutscene"): the dock pieces now show a RIM
    -- SECTOR of THE AERIE exactly as the cutscenes draw it (intro/CpiSet M.aerie: white lens shell, gunmetal belly, pearl band, gold
    -- rings, red / cyan running lights; ~196 u chord, ~105 u tall on its cradle; dock origin). Every dock piece shares that origin;
    -- the *_b companions are the east halves (place them at the SAME x / z / f / scale). Was: the cps2 elongated hull.
    { id = "hull", model = "plus:lib_salv_dockhull_cps3", title = "THE AERIE's rim sector on its cradle (cutscene ship; ~196 x 90 u, ~105 u tall; dock origin)", tags = { "salvage", "ship", "landmark", "metal" }, coll = { "box", w = 196, d = 84 } },
    { id = "hull_det", model = "plus:lib_salv_docktrima_cps3", title = "Trim for salvage.hull, west half (same spot): gold rings, seams, rivets", tags = { "salvage", "ship", "detail" } },
    { id = "hull_det_b", model = "plus:lib_salv_docktrimb_cps3", title = "Trim for salvage.hull, east half (same spot)", tags = { "salvage", "ship", "detail" } },
    { id = "hull_lite", model = "plus:lib_salv_docklitea_cps3", title = "Lights for salvage.hull, west (window slots, running lights, vents, hatches)", tags = { "salvage", "ship", "detail" } },
    { id = "hull_lite_b", model = "plus:lib_salv_dockliteb_cps3", title = "Lights for salvage.hull, east", tags = { "salvage", "ship", "detail" } },
    { id = "hull_dmg", model = "plus:lib_salv_dockdmg_cps3", title = "The crash damage on salvage.hull (until the plating is fitted)", tags = { "salvage", "ship", "detail" } },
    { id = "hull_ribs", model = "plus:lib_salv_dockribsa_cps3", title = "A piece of the rim torn off, half sunk in red sand (road R8)", tags = { "salvage", "ship", "detail" } },
    { id = "hull_ribs_b", model = "plus:lib_salv_dockribsb_cps3", title = "The break's insides, east", tags = { "salvage", "ship", "detail" } },
    { id = "cradle", model = "plus:lib_salv_dockcradlea_cps3", title = "The dock cradle under the ship: oak cribs, mats and bolsters (the whole width)", tags = { "salvage", "timber", "metal" } },
    { id = "cradle_b", model = "plus:lib_salv_dockcradleb_cps3", title = "The dock cradle: steel girders, screw jacks, tie rods, pump (the whole width)", tags = { "salvage", "timber", "metal" } },
    { id = "scaffold", model = "plus:lib_salv_dockscaf_cps3", title = "The bare start scaffold round the rim", tags = { "salvage", "scaffold" } },
    { id = "scaffold_b", model = "plus:lib_salv_dockscafba_cps3", title = "The full scaffold: decks, toe boards, ladders (the whole width); goes up with the plating", tags = { "salvage", "scaffold" } },
    { id = "scaffold_bb", model = "plus:lib_salv_dockscafbb_cps3", title = "The full scaffold: tubes, guard rails, work lights, the davit with a hull plate (the whole width)", tags = { "salvage", "scaffold" } },
    { id = "st_plating", model = "plus:lib_salv_dockplate_cps3", title = "Rebuild stage HULL PLATING (same spot as the hull)", tags = { "salvage", "ship", "stage" } },
    { id = "st_fins", model = "plus:lib_salv_dockfins_cps3", title = "Rebuild stage STABILIZER FINS: the rim pylon + belly fins (same spot)", tags = { "salvage", "ship", "stage" } },
    { id = "st_cells", model = "plus:lib_salv_dockcellsa_cps3", title = "Rebuild stage POWER CELLS, west (cell bay, lit lights, cables, generator)", tags = { "salvage", "ship", "stage" } },
    { id = "st_cells_b", model = "plus:lib_salv_dockcellsb_cps3", title = "Rebuild stage POWER CELLS, east", tags = { "salvage", "ship", "stage" } },
    { id = "st_nav", model = "plus:lib_salv_docknav_cps3", title = "Rebuild stage NAV ARRAY (sensor mast, dish)", tags = { "salvage", "ship", "stage" } },
    { id = "st_capsule", model = "plus:lib_salv_dockcaps_cps3", title = "Rebuild stage CAPSULE UNIT (stasis bay ring)", tags = { "salvage", "ship", "stage" } },
    { id = "st_core", model = "plus:lib_salv_dockcore_cps3", title = "Rebuild stage FLIGHT CORE (rotor ring segment, core glow)", tags = { "salvage", "ship", "stage" } },
    { id = "crates", model = "plus:lib_salv_crates_cps3", title = "Strapped crates + a steel case (~30 x 20 u)", tags = { "salvage", "camp", "crate" }, coll = { "box", w = 30, d = 16 } },
    { id = "worklight", model = "plus:lib_salv_worklight_cps3", title = "Tripod twin work light (36 u tall)", tags = { "salvage", "light", "camp" }, coll = { "box", w = 10, d = 10 } },
    { id = "bench", model = "plus:lib_salv_bench_cps3", title = "Workbench + welder cart (50 x 14 u)", tags = { "salvage", "camp", "machine" }, coll = { "box", w = 50, d = 14 } },
    { id = "barrels", model = "plus:lib_salv_barrels_cps3", title = "Fuel drums, one tipped (~20 x 16 u)", tags = { "salvage", "camp" }, coll = { "box", w = 20, d = 14 } },
    { id = "lanterns", model = "plus:lib_salv_lanterns_cps3", title = "String of camp lanterns on three poles (60 u long, 26 u tall)", tags = { "salvage", "light", "camp" } },
    { id = "tarp", model = "plus:lib_salv_tarp_cps3", title = "Tarp over stacked gear (~30 x 24 u)", tags = { "salvage", "camp" }, coll = { "box", w = 26, d = 20 } },
    { id = "strata", model = "plus:lib_salv_strata_cps3", title = "Overhanging strata ledge with rubble (~60 x 30 u, ~40 u tall)", tags = { "salvage", "rock", "cave" }, coll = { "box", w = 56, d = 22 } },
    { id = "crystal", model = "plus:lib_salv_crystal_cps3", title = "Fulgurite glass crystal cluster (~24 u across, ~26 u tall)", tags = { "salvage", "glass", "cave" }, coll = { "box", w = 20, d = 18 } },
    { id = "drift", model = "plus:lib_salv_drift_cps3", title = "Wind-sculpted sand drift (80 x 36 u, low; walkable)", tags = { "salvage", "sand", "ground" } },
    { id = "nest_b", model = "plus:lib_salv_nestb_cps3", title = "SKARMORY nest of torn Aerie plates (~50 u across)", tags = { "salvage", "landmark" } },
    { id = "scrap", model = "plus:lib_salv_scrap_cps3", title = "Aerie scrap pile (~30 x 20 u, low)", tags = { "salvage", "debris", "metal" } },
    -- cpsalv4 (USER: "no low poly models"): these 14 now use the high-detail cps4 rebuilds (same footprint / origin / facing; was
    -- the cps2 files). crane_b / tractor_b are the top / body halves (64 KB cap): place them at the SAME x / z / f / scale.
    { id = "crane", model = "plus:lib_salv_crane_cps4", title = "Rail gantry crane, legs + rails (64 x 34 u, 80 u tall; + crane_b)", tags = { "salvage", "machine", "landmark" }, coll = { "box", w = 70, d = 8 } },
    { id = "crane_b", model = "plus:lib_salv_craneb_cps4", title = "Rail gantry crane, girder + trolley + hook + cab (same origin as crane)", tags = { "salvage", "machine" } },
    { id = "board", model = "plus:lib_salv_board_cps4", title = "THE PARTS BOARD (32 u wide easel, six slots)", tags = { "salvage", "sign" }, coll = { "box", w = 32, d = 8 } },
    { id = "lamp", model = "plus:lib_salv_lamp_cps4", title = "A green parts-board lamp (2.5 u; set on the board's slot)", tags = { "salvage", "light" } },
    { id = "mast", model = "plus:lib_salv_mast_cps4", title = "Camp radio mast + generator (100 u tall)", tags = { "salvage", "machine", "landmark" }, coll = { "box", w = 14, d = 14 } },
    { id = "tent", model = "plus:lib_salv_tent_cps4", title = "Patched wall tent (34 x 26 u)", tags = { "salvage", "camp" }, coll = { "box", w = 34, d = 26 } },
    { id = "tent_b", model = "plus:lib_salv_tentb_cps4", title = "Mess tent with awning + table (48 x 46 u)", tags = { "salvage", "camp" }, coll = { "box", w = 48, d = 32 } },
    { id = "tractor", model = "plus:lib_salv_tractor_cps4", title = "Tracked desert tractor, running gear (52 x 30 u; + tractor_b)", tags = { "salvage", "vehicle", "machine" }, coll = { "box", w = 50, d = 28 } },
    { id = "tractor_b", model = "plus:lib_salv_tractorb_cps4", title = "Tracked desert tractor, body + cab + winch (same origin as tractor)", tags = { "salvage", "vehicle" } },
    { id = "winch", model = "plus:lib_salv_winch_cps4", title = "Portable winch on a skid (24 x 14 u)", tags = { "salvage", "machine", "puzzle" }, coll = { "box", w = 24, d = 14 } },
    { id = "rib", model = "plus:lib_salv_rib_cps4", title = "Fallen curved hull rib (92 u long, 28 u high)", tags = { "salvage", "debris", "metal" } },
    { id = "cage", model = "plus:lib_salv_cage_cps4", title = "Counterweight cage (26 u square; a STRENGTH plate sits inside)", tags = { "salvage", "puzzle" } },
    { id = "stack", model = "plus:lib_salv_stack_cps4", title = "The HULL PLATING stack (30 x 18 u)", tags = { "salvage", "part" }, coll = { "box", w = 30, d = 18 } },
    { id = "shelter", model = "plus:lib_salv_shelter_cps4", title = "Half-buried curved hull plate, a gust shelter (36 u wide, 26 u tall)", tags = { "salvage", "debris", "metal" }, coll = { "box", w = 34, d = 8 } },
    { id = "fin", model = "plus:lib_salv_fin_cps4", title = "A loose STABILIZER FIN (32 u long)", tags = { "salvage", "part" }, coll = { "box", w = 30, d = 8 } },
    { id = "nest", model = "plus:lib_salv_nest_cps4", title = "The SKARMORY nest of torn plates (64 u across)", tags = { "salvage", "landmark" } },
    -- cpsalv3c: THE SKYFALL CLIMB's pieces (the walk is the room's own tiers / ramps: coll "none")
    { id = "ropebridge", model = "plus:lib_salv_ropebridge_cps3c", title = "Rope-and-plank bridge deck (150 u span along X, deck at the origin)", tags = { "salvage", "bridge", "rope", "climb" }, coll = "none" },
    { id = "ropebridge_b", model = "plus:lib_salv_ropebridgeb_cps3c", title = "Rope bridge rigging (same origin as the deck)", tags = { "salvage", "bridge", "rope", "climb" }, coll = "none" },
    { id = "hoist", model = "plus:lib_salv_hoist_cps3c", title = "Timber rope hoist over a 36 u well (56 u tall, origin = the well's foot)", tags = { "salvage", "hoist", "climb", "timber" }, coll = "none" },
    { id = "anchor", model = "plus:lib_salv_anchor_cps3c", title = "Climbing anchor: eye-bolt, coiled rope, pennant (~20 u)", tags = { "salvage", "rope", "climb" }, coll = "none" },
  },
}
