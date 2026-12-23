-- COLOSSEUM+ asset library (POSTGAME round 7, 2026-12-22): original pieces for SQ56 HUNTER'S BOUNTY's SCORCH WASH (E14's
-- side quests; data/models/library_pg7.lua, tools/colosseum_plus/assets/make_library_models_pg7.py). Front = the field camera
-- (south) at f = 0; the half-track and the net run along X.
return {
  kind = "pieces", theme = "pg7", title = "Original, postgame 7 (the retrieval team's desert kit)",
  list = {
    { id = "halftrack", model = "plus:lib_halftrack_pg7", title = "Retrieval half-track (cab, rear tracks, capture crate)", tags = { "vehicle", "truck", "desert", "camp", "cipher" }, coll = { "box", w = 32, d = 12 } },
    { id = "snare_stake", model = "plus:lib_snare_stake_pg7", title = "Snare stake (wire noose, trip cord, bell)", tags = { "trap", "snare", "desert", "camp" }, coll = { "box", w = 3, d = 3 } },
    { id = "snare_net", model = "plus:lib_snare_net_pg7", title = "Snare net (posts, guy ropes, rope net, bell line)", tags = { "trap", "net", "desert", "barrier" }, coll = { "box", w = 30, d = 3 } },
  },
}
