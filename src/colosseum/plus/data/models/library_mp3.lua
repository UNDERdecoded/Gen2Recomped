-- COLOSSEUM+ asset library (MODELS+ round 3): the library's last untextured, low-detail pieces (COLOSSEUM_PLUS.md 30.2's
-- NEXT row) REBUILT as ORIGINAL models (bark / needle / painted-steel / rust textures painted procedurally, sub-parts),
-- made headless in Blender by tools/colosseum_plus/assets/make_library_models_mp3.py (seeded; no disc data, no game art).
-- Same footprint, origin and front as the originals; library.lua / library2.lua / library3.lua point their ids at these
-- files ("-- modelsplus3" lines). PlusModelImport converts each .glb (disc guard) at run time.
return {
  kind = "models",
  list = {
    { id = "lib_lamp_post_mp3", file = "models/lib_lamp_post_mp3.glb", title = "LIB-MP3: Lamp post (cast plinth, fluted post, four-pane lantern)" },
    { id = "lib_orre_pine_mp3", file = "models/lib_orre_pine_mp3.glb", title = "LIB-MP3: Conifer (bark trunk, root flares, seven notched tiers)" },
    { id = "lib_palm_short_mp3", file = "models/lib_palm_short_mp3.glb", title = "LIB-MP3: Short palm (ringed trunk, ribbed fronds, dates)" },
    { id = "lib_palm_short_v2_mp3", file = "models/lib_palm_short_v2_mp3.glb", title = "LIB-MP3: Short palm, lighter (v2 colours)" },
    { id = "lib_scrap_pile_mp3", file = "models/lib_scrap_pile_mp3.glb", title = "LIB-MP3: Scrap heap (sheets, flanged pipe, gear, tyre, drum, girder)" },
    -- KYOGRE r4's WHITE-TOWN kit for Hollowmere (catalog theme mp_town; KYOGRE places them)
    { id = "lib_wt_house_mp3", file = "models/lib_wt_house_mb1.glb", title = "LIB-MP3: White house (two storeys, parapet roof, blue shutters)" },
    { id = "lib_wt_tower_mp3", file = "models/lib_wt_tower_mo1.glb", title = "LIB-MP3: White round tower (blue dome, lantern finial)" },
    { id = "lib_wt_tower_mp3_lod", file = "models/lib_wt_tower_lod_mo1.glb", title = "lib_wt_tower_mp3, far version" },
    { id = "lib_wt_dome_mp3", file = "models/lib_wt_dome_mo1.glb", title = "LIB-MP3: Domed roof cap (drum, blue dome)" },
    { id = "lib_wt_balcony_mp3", file = "models/lib_wt_balcony_ms4.glb", title = "LIB-MP3: Balcony (corbels, blue balusters, a pot)" },
    { id = "lib_wt_chimney_mp3", file = "models/lib_wt_chimney_ms4.glb", title = "LIB-MP3: Roof chimney (stuccoed stack, cap on piers)" },
    { id = "lib_wt_flowerbox_mp3", file = "models/lib_wt_flowerbox_ms4.glb", title = "LIB-MP3: Window flower box (terracotta, flowers)" },
  },
}
