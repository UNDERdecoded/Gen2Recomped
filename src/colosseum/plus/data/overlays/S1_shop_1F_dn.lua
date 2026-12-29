-- COLOSSEUM+ DAYNIGHT round 1: the STAND's DINER (S1_shop_1F, disc room by reference) under a CIPHER RAID (daynight/CipherRaid,
-- COLOSSEUM_PLUS.md 44.5). Spots from DNGRID (kit daynight1).
-- daynight4: moved onto the diner's lit floor by the booths (r1's east spots stood where the disc draws no floor: black frames)
local RAID = { raid = "stand_diner" }
return {
  kind = "overlay",
  room = "S1_shop_1F",
  npcs = {
    { id = "dnr_stand_diner_peon", char = 80, x = -28, y = 0, z = 14, f = 270, trainer = "dnraid.sd_peon", sight = 50, name = "dnraid.peon_name", when = RAID },
    { id = "dnr_stand_diner_captain", char = 82, x = -33, y = 0, z = 22, f = 270, -- phwall1: -12,22 -> -33,22 (7 u inside the diner counter block: the wallin audit's clear spot; 9 u off the raid peon)
 talk = "dnraid.captain_sd", name = "dnraid.captain_sd_name", when = RAID },
  },
}