-- COLOSSEUM+ DAYNIGHT round 1: PHENAC (M1_out, disc room by reference) - a CIPHER RAID on the PHENAC MART (daynight/CipherRaid,
-- COLOSSEUM_PLUS.md 44.5): two lookouts flank the mart's door while a raid holds it; a shaken shopper tells Wes. Spots from the
-- room's own collision (kit daynight1, DNGRID: free, clear of the door's warp and of the + people near it).
local RAID = { raid = "phenac_mart" }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "dnr_phenac_mart_g1", char = 80, x = -62, y = 0, z = 68, f = 90, trainer = "dnraid.pm_g1", sight = 60, name = "dnraid.lookout_name", when = RAID },
    { id = "dnr_phenac_mart_g2", char = 81, x = -62, y = 0, z = 116, f = 90, trainer = "dnraid.pm_g2", sight = 60, name = "dnraid.lookout_name", when = RAID },
    { id = "dnr_phenac_mart_witness", char = 13, x = -5, y = 0, z = 100, f = 270, -- phwall1: -14,100 -> -5,100 (1 u into a wall: the wallin audit)
 talk = "dnraid.witness_pm", name = "dnraid.witness_pm_name", when = RAID },
  },
}