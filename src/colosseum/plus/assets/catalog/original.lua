-- COLOSSEUM+ asset library (assets round 1): ORIGINAL models (COLOSSEUM_PLUS.md 17.5) - what the disc lacks,
-- made in Colosseum's style by tools/colosseum_plus/assets/make_library_models.py (data/models/library.lua).
-- Drawn unlit like the disc pieces (their light is baked into vertex colours); `lit = true` would light one.
return {
  kind = "pieces", theme = "original", title = "Original (Colosseum style)",
  list = {
    { id = "reeds", model = "plus:lib_reeds", title = "Oasis reeds", tags = { "reeds", "plant", "grass", "oasis", "water" }, coll = "none" },
    { id = "desert_shrub", model = "plus:lib_desert_shrub", title = "Desert shrub", tags = { "shrub", "bush", "plant", "desert", "scrub" }, coll = { "cyl", r = 4 } },
    { id = "seaweed", model = "plus:lib_seaweed", title = "Seaweed fronds", tags = { "seaweed", "plant", "underwater", "water" }, coll = "none" },
    { id = "coral_rock", model = "plus:lib_coral_rock", title = "Coral-like rock", tags = { "coral", "rock", "underwater", "water" }, coll = { "cyl", r = 6 } },
    { id = "climb_face", model = "plus:lib_climb_face", title = "Stepped climb face (ROCK CLIMB)", tags = { "climb", "rock", "cliff", "wall", "hm" }, coll = { "box" } },
    { id = "cracked_rock", model = "plus:lib_cracked_rock", title = "Cracked rock (ROCK SMASH)", tags = { "rock", "crack", "smash", "hm" }, coll = { "cyl", r = 9 } },
    { id = "boulder", model = "plus:lib_boulder", title = "Boulder (STRENGTH)", tags = { "boulder", "rock", "strength", "hm" }, coll = { "cyl", r = 10 }, disc = { ref = "desert.boulder_c", scale = 1.75 } },
    { id = "fog_vent", model = "plus:lib_fog_vent", title = "Fog vent", tags = { "vent", "fog", "rock", "defog", "hm" }, coll = { "cyl", r = 9 } },
    { id = "gym_sign", model = "plus:lib_gym_sign", title = "Gym sign", tags = { "sign", "gym", "board" }, coll = { "box" } },
    { id = "badge_plinth", model = "plus:lib_badge_plinth", title = "Badge plinth", tags = { "plinth", "badge", "gym", "stone" }, coll = { "box" } },
    { id = "road_gate_post", model = "plus:lib_road_gate_post", title = "Road gate post with boom", tags = { "gate", "road", "barrier", "post" }, coll = { "cyl", r = 3 } },
    { id = "road_barrier", model = "plus:lib_road_barrier", title = "Road barrier", tags = { "barrier", "road", "gate", "fence" }, coll = { "box" } },
    { id = "camp_tent", model = "plus:lib_camp_tent", title = "Camp tent", tags = { "tent", "camp", "canvas" }, coll = { "box" } },
    { id = "campfire", model = "plus:lib_campfire", title = "Campfire", tags = { "fire", "camp", "campfire" }, coll = { "cyl", r = 5 } },
    { id = "lily_pads", model = "plus:lib_lily_pads", title = "Lily pads", tags = { "lily", "plant", "water", "oasis" }, coll = "none" },
    { id = "palm_short", model = "plus:lib_palm_short", title = "Short palm", tags = { "palm", "tree", "plant", "oasis", "desert" }, coll = { "cyl", r = 2.5 }, disc = { ref = "phenac.palm", scale = 0.55 } },
  },
}
