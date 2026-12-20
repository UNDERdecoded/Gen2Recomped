-- COLOSSEUM+ MODELS+ round 4: the WHITE-TOWN kit for HOLLOWMERE, part 2 (KYOGRE r5's round-4 town), ORIGINAL models
-- (data/models/library_mp4.lua, made by tools/colosseum_plus/assets/make_library_models_mp4.py; vertex-coloured whitewash, no
-- disc data, no reference image an input). Front = the field camera (south) at f = 0. Origins: stairs = the foot of the
-- bottom step, centre (it rises toward -z / north to a landing 16 up, 26 deep; give the room a walkable ramp over it - the
-- piece has no collision); railing / stall / planters / lamp post = base centre; awning = its back top edge on the wall
-- (hang it over a door: y = the door top + 6); wall lamp = its wall plate (y = about 22, the lantern hangs 5 below).
-- Sizes: stairs 16 (+3 wall) x 26 x 16 (wall 21), railing 24 x 4 x 11, awning 20 x 9 (drops 7), stall 22 x 12 x 21,
-- urn + olive r 4.6 x 19, planter bed 16 x 6 x 6, wall lamp 2.4 x 5.5 x 6, twin lamp post 12.4 x 4.8 x 27.4.
return {
  kind = "pieces", theme = "mp_town2", title = "White town kit 2 (MODELS+ 4, Hollowmere)",
  list = {
    { id = "stairs", model = "plus:lib_wt_stairs_mp4", title = "White stair flight (to a landing 16 up)", tags = { "stairs", "steps", "white", "town", "hollowmere" }, coll = "none" },
    { id = "railing", model = "plus:lib_wt_railing_mp4", title = "Terrace railing (24 long)", tags = { "railing", "terrace", "balustrade", "white", "blue", "hollowmere" }, coll = { "box", w = 12, d = 2 } },
    { id = "awning", model = "plus:lib_wt_awning_mp4", title = "Striped wall awning", tags = { "awning", "canvas", "shop", "white", "blue", "hollowmere" }, coll = "none" },
    { id = "stall", model = "plus:lib_wt_stall_mp4", title = "Market stall (fish + fruit)", tags = { "stall", "market", "shop", "fish", "fruit", "hollowmere" }, coll = { "box", w = 11, d = 6 } },
    { id = "planter", model = "plus:lib_wt_planter_mp4", title = "Terracotta urn with an olive tree", tags = { "planter", "pot", "tree", "olive", "plant", "hollowmere" }, coll = { "cyl", r = 4.5 } },
    { id = "planter_bed", model = "plus:lib_wt_planterbed_mp4", title = "Whitewashed planter bed", tags = { "planter", "flower", "bed", "white", "hollowmere" }, coll = { "box", w = 8, d = 3 } },
    { id = "wall_lamp", model = "plus:lib_wt_walllamp_mp4", title = "Wall lantern", tags = { "lamp", "lantern", "wall", "light", "hollowmere" }, coll = "none" },
    { id = "lamp_twin", model = "plus:lib_wt_lamp2_mp4", title = "Twin harbour lamp post (white)", tags = { "lamp", "post", "lantern", "light", "white", "hollowmere" }, coll = { "cyl", r = 2.4 } },
  },
}
