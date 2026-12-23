-- COLOSSEUM+ DAYNIGHT round 1: the AGATE MART (M3_shop_1F, disc room by reference) under a CIPHER RAID (daynight/CipherRaid,
-- COLOSSEUM_PLUS.md 44.5). Spots from DNGRID (kit daynight1).
local RAID = { raid = "agate_mart" }
return {
  kind = "overlay",
  room = "M3_shop_1F",
  npcs = {
    { id = "dnr_agate_mart_peon", char = 80, x = -8, y = 0, z = 34, f = 90, trainer = "dnraid.am_peon", sight = 50, name = "dnraid.peon_name", when = RAID },
    { id = "dnr_agate_mart_captain", char = 82, x = -24, y = 0, z = -22, f = 90, talk = "dnraid.captain_am", name = "dnraid.captain_am_name", when = RAID },
  },
}