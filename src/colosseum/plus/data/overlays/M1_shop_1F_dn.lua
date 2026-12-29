-- COLOSSEUM+ DAYNIGHT round 1: the PHENAC MART (M1_shop_1F, disc room by reference) under a CIPHER RAID - a peon on the floor,
-- the RAID CAPTAIN by the till (daynight/CipherRaid; COLOSSEUM_PLUS.md 44.5). Spots from DNGRID (kit daynight1).
local RAID = { raid = "phenac_mart" }
return {
  kind = "overlay",
  room = "M1_shop_1F",
  npcs = {
    { id = "dnr_phenac_mart_peon", char = 80, x = -16, y = 0, z = 44, f = 0, trainer = "dnraid.pm_peon", sight = 50, name = "dnraid.peon_name", when = RAID },
    { id = "dnr_phenac_mart_captain", char = 82, x = 15, y = 0, z = 31, f = 0, -- phwall1: 24,32 -> 15,31 (1 u into the shelving wall: the wallin audit)
 talk = "dnraid.captain_pm", name = "dnraid.captain_pm_name", when = RAID },
  },
}