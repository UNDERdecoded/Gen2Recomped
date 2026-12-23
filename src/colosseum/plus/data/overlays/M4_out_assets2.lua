-- COLOSSEUM+ assets round 2 (asset library): The Under (disc room M4_out, by reference) - GYM 3's EXTERIOR
-- (user feedback 2026-12-16): the UNDER LAMP HALL as the CLOSED SUBWAY TERMINUS - a two-storey block of the
-- Under building kit (bk_under: the town's riveted brown steel, by reference) on the subway platform beside
-- the west house (north, upper level y 25; round 2b: the round-2 spot overlapped that house and a spot by the pit sat
-- on the subway entrance's path - collision-fit pass; the front faces the platform and the camera), a gym sign, a neon arrow and lamps at a lit entrance, the game's own Under door panel
-- (M4_out prop set 2). The door leads to Plus r9's plus:gym3_hall (entry 1); the hall's exit should come back with
-- `to = { room = "M4_out", entry = 5, building = "gym3" }` (round 3: the street level, entry 5; polish6: at = { 22, -78, 0 }).
local GYM_OPEN = { any = { { all = { { badges = 2 }, { discFlag = 1086 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "M4_out",
  buildings = {
    -- round 3 (user 2026-12-16: the platform spot stood in front of the timber house and covered NPCs; fronts toward
    -- the fixed camera): no spot on the platform level (y 25) passes the placement fit's hard rules; on the street
    -- level (y 0) a 28 x 20 block passes them all at (12, -72) facing south, the open street in front of it
    -- polish6 (user 2026-12-18: "the + GYM 3 needs a better placement - its SIGN BLOCKS a WALKWAY"): the round-3 spot
    -- (12, -72) stood in the middle of the street plaza, between the plaza's south opening (x -20..20 at z -40) and the
    -- stair up to the walks (x -27..0, z -100), its sign (x -7) on that very line. A street-level top-down plan
    -- (polish6 TOPMAP, YTOP 10) shows a dead-end NICHE east of the stair's wall (x 5..38, z -120..-76; no walk overhead,
    -- no NPC row, no door, nothing behind it): the hall stands in it, its back to the niche's north wall, the plaza in
    -- front of the door; the sign and lamps sit against the facade beside the door (nothing out in the plaza)
    { id = "gym3", style = "under", kit = "shell_hall", wing = false, x = 22, y = 0, z = -106, f = 0, w = 28, d = 20, floors = 3, windows = 1,
      sign = { w = 26, h = 8, y = 32 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym3_hall", entry = 1 }, when = GYM_OPEN },
      parts = {
        -- polish6: the standing gym sign (was x -19, z 13, out in the plaza's walk) is gone - in the niche it could only stand in
        -- front of the doorway (the piece keeps its size); the facade's own sign band, the emblem and the neon arrow name the gym
        { piece = "original2.gym_emblem", x = 0, y = 56, z = 10.6, f = 0 },
        { piece = "signage.neon_arrow", x = 9, y = 30, z = 11, f = 0 },
        { piece = "lights.lamp_stand", x = 12.5, z = 11.5, f = 0 },
      } },
  },
}
