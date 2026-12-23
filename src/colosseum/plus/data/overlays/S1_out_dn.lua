-- COLOSSEUM+ DAYNIGHT round 1: OUTSKIRT STAND (S1_out, disc room by reference) - a CIPHER RAID on the STAND's DINER: two lookouts
-- at the foot of its steps, a trucker who got thrown out (daynight/CipherRaid, COLOSSEUM_PLUS.md 44.5). Spots from DNGRID.
local RAID = { raid = "stand_diner" }
return {
  kind = "overlay",
  room = "S1_out",
  npcs = {
    { id = "dnr_stand_diner_g1", char = 80, x = -30, y = 0, z = -2, f = 0, trainer = "dnraid.sd_g1", sight = 60, name = "dnraid.lookout_name", when = RAID },
    { id = "dnr_stand_diner_g2", char = 81, x = 2, y = 0, z = -2, f = 0, trainer = "dnraid.sd_g2", sight = 60, name = "dnraid.lookout_name", when = RAID },
    { id = "dnr_stand_diner_witness", char = 28, x = -6, y = 0, z = 20, f = 180, talk = "dnraid.witness_sd", name = "dnraid.witness_sd_name", when = RAID },
  },
}