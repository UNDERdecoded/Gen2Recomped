-- COLOSSEUM+ MODELS+ round 3: the WHITE-TOWN kit for HOLLOWMERE (KYOGRE r4: "many white-stone houses, towers, domed
-- roofs, balconies, chimneys, flower boxes"), ORIGINAL models (data/models/library_mp3.lua, made by
-- tools/colosseum_plus/assets/make_library_models_mp3.py; vertex-coloured whitewash, no disc data, the user's
-- reference picture never an input). Front = the field camera (south) at f = 0. Origins: house / tower / dome / chimney =
-- base centre; balcony = the wall foot of its slab (hang it on a wall: y = the floor it serves, its back on the wall);
-- flower box = its back top edge (set it under a window sill). Sizes: house 48 x 36 x 53 (two storeys), tower r 12 x 60,
-- dome 20 x 20 x 21, balcony 24 x 7, chimney 7 x 7 x 14, flower box 14 x 3.
return {
  kind = "pieces", theme = "mp_town", title = "White town kit (MODELS+ 3, Hollowmere)",
  list = {
    { id = "white_house", model = "plus:lib_wt_house_mp3", title = "White house (two storeys, flat roof)", tags = { "house", "building", "white", "town", "hollowmere", "coast" }, coll = { "box", w = 24, d = 18 } },
    { id = "white_tower", model = "plus:lib_wt_tower_mp3", title = "White round tower (blue dome)", tags = { "tower", "building", "white", "dome", "hollowmere" }, coll = { "cyl", r = 12 } },
    { id = "dome_roof", model = "plus:lib_wt_dome_mp3", title = "Domed roof cap", tags = { "dome", "roof", "white", "blue", "hollowmere" }, coll = "none" },
    { id = "balcony", model = "plus:lib_wt_balcony_mp3", title = "Balcony (blue railing)", tags = { "balcony", "railing", "white", "hollowmere" }, coll = "none" },
    { id = "chimney", model = "plus:lib_wt_chimney_mp3", title = "Roof chimney (white)", tags = { "chimney", "roof", "white", "hollowmere" }, coll = "none" },
    { id = "flower_box", model = "plus:lib_wt_flowerbox_mp3", title = "Window flower box", tags = { "flower", "box", "window", "plant", "hollowmere" }, coll = "none" },
  },
}
