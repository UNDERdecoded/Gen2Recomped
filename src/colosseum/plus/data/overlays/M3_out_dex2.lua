-- COLOSSEUM+ DEX round 2: Agate Village (disc room M3_out, by reference) - the new path up to AGATE HILLSIDE, the
-- Day-Care meadow (rooms/agate_daycare.lua; COLOSSEUM_PLUS.md 6). One kit building only, nothing of the disc room is
-- changed: an Agate-style gate (polish6: a gatehouse on the lower lawn's north edge, below; was an ARCH) on the lower green south-west of the POKeMON Center (its back to the PC terrace's bank), its face (and the inscribed band)
-- turned to the default camera (no kit sign: bk_agate's sign surface is the village's P.C. board); the arch carries the game's own Agate door panel and leads to the
-- meadow's entry 1. The spot is the collision-fit pass's pick (dex2 kit, field_steps_dex2 PART FIT: clean disc floor,
-- no NPC / entry / exit trigger, the front reachable from the spawn; candidate 2 of 96 at 48, 102 (y 40), f 0 - candidate 1 stood
-- on the village's main path up from the bridge and would have caught everyone walking north).
return {
  kind = "overlay",
  room = "M3_out",
  buildings = {
    -- polish5 (user 2026-12-18: a + door standing alone without a building): the arch becomes an Agate GATEHOUSE (bk_agate
    -- plank walls, moss roof)
    -- polish6 (user bug 2026-12-18: "the DAY-CARE DOOR in AGATE is in the MIDDLE of a WALKABLE PATH"): the round-5 spot
    -- (48, 94) stood in the lane from the bridge up to the POKeMON CENTER - its walls cut the PC terrace and the cave's ravine
    -- off from the rest of the village (a top-down reach check: 1048 cells only reachable through it). Moved to the NORTH
    -- EDGE of the lower lawn west of the cave ravine (y 40, its back against the house terrace's bank, z 40): the lawn opens
    -- in front of it, the path from the south entrance meets the lawn west of it, nothing walks behind or past it; the door
    -- faces the default camera (south)
    { id = "dc_gate", style = "agate", kit = "shell_hut", x = -62, y = 40, z = 47, f = 0, w = 22, d = 14, windows = 1, -- townfit3: -66,52 (30 x 22) left 21 u of a 44 u path -> smaller, tight to the bank (-46,91 was tried: it covered the cave mouth)
      door = { stepIn = true, at = 0, to = { room = "plus:agate_daycare", entry = 1 } },
      parts = {
        -- townfit3: the stump beside the door is gone (it stood in the path)
      } },
  },
}
