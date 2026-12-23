-- COLOSSEUM+ asset library (BUILD round 4, 2026-12-23): ORRE OUTPOSTS' animated door (data/models/library_ob4.lua,
-- tools/colosseum_plus/assets/make_library_models_ob4.py). The frame's origin = the footprint's middle at the bottom (FRONT = +Z);
-- the leaf's origin = its hinge edge at the bottom, the leaf running +X. light = none; collision = none (outpost/OutpostWalk).
return {
  kind = "pieces", theme = "outbuild4", title = "Original, build 4 (Orre Outposts animated door)",
  list = {
    { id = "door_frame", model = "plus:lib_door_frame_ob4", title = "Plank door frame", tags = { "outpost", "build", "editor" }, coll = "none", light = { none = true } },
    { id = "door_leaf", model = "plus:lib_door_leaf_ob4", title = "Plank door leaf (hinged)", tags = { "outpost", "build", "editor" }, coll = "none", light = { none = true } },
  },
}
