-- COLOSSEUM+ DAYNIGHT round 1: AGATE (M3_out, disc room by reference) - a CIPHER RAID on the AGATE MART: two lookouts below the
-- mart's door, a villager who saw them go in (daynight/CipherRaid, COLOSSEUM_PLUS.md 44.5). Spots from DNGRID (kit daynight1).
-- daynight3: the lookouts moved in to flank the door path (r1's west spot stood behind the tree root: unseen in the takeover)
local RAID = { raid = "agate_mart" }
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "dnr_agate_mart_g1", char = 80, x = -163, y = 80, z = -58, f = 0, trainer = "dnraid.am_g1", sight = 60, name = "dnraid.lookout_name", when = RAID },
    -- town1: z -58 -> -54: on top of a disc person at the mart (spawn-guard scan, 2026-12-23)
    { id = "dnr_agate_mart_g2", char = 81, x = -131, y = 80, z = -54, f = 0, trainer = "dnraid.am_g2", sight = 60, name = "dnraid.lookout_name", when = RAID },
    { id = "dnr_agate_mart_witness", char = 53, x = -163, y = 80, z = -28, f = 180, talk = "dnraid.witness_am", name = "dnraid.witness_am_name", when = RAID },
  },
}