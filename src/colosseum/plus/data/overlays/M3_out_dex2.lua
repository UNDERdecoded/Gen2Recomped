-- COLOSSEUM+ DEX round 2: Agate Village (disc room M3_out, by reference) - the new path up to AGATE HILLSIDE, the
-- Day-Care meadow (rooms/agate_daycare.lua; COLOSSEUM_PLUS.md 6). One kit building only, nothing of the disc room is
-- changed: an Agate-style gate ARCH (bk_agate) on the lower green south-west of the POKeMON Center (its back to the PC terrace's bank), its face (and the inscribed band)
-- turned to the default camera (no kit sign: bk_agate's sign surface is the village's P.C. board); the arch carries the game's own Agate door panel and leads to the
-- meadow's entry 1. The spot is the collision-fit pass's pick (dex2 kit, field_steps_dex2 PART FIT: clean disc floor,
-- no NPC / entry / exit trigger, the front reachable from the spawn; candidate 2 of 96 at 48, 102 (y 40), f 0 - candidate 1 stood
-- on the village's main path up from the bridge and would have caught everyone walking north).
return {
  kind = "overlay",
  room = "M3_out",
  buildings = {
    { id = "dc_gate", style = "agate", kit = "arch", x = 48, y = 40, z = 102, f = 0, w = 30, d = 8,
      door = { at = 0, to = { room = "plus:agate_daycare", entry = 1 } },
      parts = {
        { piece = "agate.stump", x = 28, z = 6, f = 0, scale = 0.5 },
      } },
  },
}
