-- COLOSSEUM+ asset library (ENEMY CAMP round 1, 2026-12-22): the RUSTFANG RING's poacher camps on the open roads
-- (data/models/library_camp1.lua, tools/colosseum_plus/assets/make_library_models_camp1.py). Front = the field camera (south) at f = 0.
return {
  kind = "pieces", theme = "camp1", title = "Original, enemy camps (the RUSTFANG RING's poacher camps)",
  list = {
    { id = "watchtower", model = "plus:lib_camp1_watchtower", title = "Timber lookout tower (ladder, platform, roof, bell)", tags = { "tower", "lookout", "camp", "timber", "enemy" }, coll = { "box", w = 22, d = 22 } },
    { id = "palisade", model = "plus:lib_camp1_palisade", title = "Palisade run, sharpened logs (48 u)", tags = { "fence", "wall", "palisade", "camp", "timber", "enemy" }, coll = { "box", w = 48, d = 6 } },
    { id = "gate", model = "plus:lib_camp1_gate", title = "Camp gate, leaves open (opening 34 u)", tags = { "gate", "camp", "timber", "enemy" }, coll = "none" },
    { id = "banner", model = "plus:lib_camp1_banner", title = "The RUSTFANG RING's banner", tags = { "banner", "flag", "camp", "enemy" }, coll = { "cyl", r = 3 } },
    { id = "banner_cloth", model = "plus:lib_camp1_banner_cloth", title = "The RING's banner cloth (hangs from the banner's crossbar)", tags = { "banner", "flag", "cloth", "camp", "enemy" }, coll = "none" },
    { id = "tent", model = "plus:lib_camp1_tent", title = "Poachers' ridge tent with an awning", tags = { "tent", "camp", "canvas", "enemy" }, coll = { "box", w = 24, d = 36 } },
    { id = "cargo", model = "plus:lib_camp1_cargo", title = "Transport crates with air holes, a net", tags = { "crate", "cargo", "camp", "enemy" }, coll = { "box", w = 26, d = 12 } },
    { id = "rack", model = "plus:lib_camp1_rack", title = "Gear rack (capture poles, nets, ropes)", tags = { "rack", "net", "camp", "enemy" }, coll = { "box", w = 26, d = 6 } },
    { id = "cage_wood", model = "plus:lib_camp1_cage_wood", title = "Timber pen, roped shut", tags = { "cage", "pen", "camp", "timber" }, coll = { "box", w = 32, d = 28 } },
    { id = "cage_wood_done", model = "plus:lib_camp1_cage_wood_done", title = "Timber pen broken open", tags = { "cage", "pen", "camp", "broken" }, coll = "none" },
    { id = "cage_iron", model = "plus:lib_camp1_cage_iron", title = "Iron cage on a skid, padlocked", tags = { "cage", "iron", "camp" }, coll = { "box", w = 36, d = 30 } },
    { id = "cage_iron_done", model = "plus:lib_camp1_cage_iron_done", title = "Iron cage burst open", tags = { "cage", "iron", "camp", "broken" }, coll = "none" },
    { id = "cage_energy", model = "plus:lib_camp1_cage_energy", title = "Energy lock (emitters, field bars, panel)", tags = { "cage", "energy", "machine", "camp" }, coll = { "box", w = 34, d = 30 } },
    { id = "cage_energy_done", model = "plus:lib_camp1_cage_energy_done", title = "Energy lock overloaded", tags = { "cage", "energy", "machine", "camp", "broken" }, coll = "none" },
    { id = "cage_ice", model = "plus:lib_camp1_cage_ice", title = "Ice seal on a stone plinth", tags = { "cage", "ice", "camp" }, coll = { "box", w = 32, d = 28 } },
    { id = "cage_ice_done", model = "plus:lib_camp1_cage_ice_done", title = "Ice seal melted", tags = { "cage", "ice", "camp", "broken" }, coll = "none" },
  },
}
