-- COLOSSEUM+ assets round 2 (asset library): The Under (disc room M4_out, by reference) - GYM 3's EXTERIOR
-- (user feedback 2026-12-16): the UNDER LAMP HALL as the CLOSED SUBWAY TERMINUS - a two-storey block of the
-- Under building kit (bk_under: the town's riveted brown steel, by reference) on the subway platform beside
-- the west house (north, upper level y 25; round 2b: the round-2 spot overlapped that house and a spot by the pit sat
-- on the subway entrance's path - collision-fit pass; the front faces the platform and the camera), a gym sign, a neon arrow and lamps at a lit entrance, the game's own Under door panel
-- (M4_out prop set 2). The door leads to Plus r9's plus:gym3_hall (entry 1); the hall's exit should come back with
-- `to = { room = "M4_out", entry = 5, building = "gym3" }` (round 3: the street level, entry 5; at = { 12, -44, 0 }).
local GYM_OPEN = { any = { { all = { { badges = 2 }, { discFlag = 1086 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "M4_out",
  buildings = {
    -- round 3 (user 2026-12-16: the platform spot stood in front of the timber house and covered NPCs; fronts toward
    -- the fixed camera): no spot on the platform level (y 25) passes the placement fit's hard rules; on the street
    -- level (y 0) a 28 x 20 block passes them all at (12, -72) facing south, the open street in front of it
    { id = "gym3", style = "under", kit = "shell_hall", wing = false, x = 12, y = 0, z = -72, f = 0, w = 28, d = 20, floors = 3, windows = 1,
      sign = { w = 26, h = 8, y = 32 },
      door = { at = 0, to = { room = "plus:gym3_hall", entry = 1 }, when = GYM_OPEN },
      parts = {
        -- plus11 (Plus r10 found the street lane in front of the door nearly closed by these pieces): the sign and the two
        -- lamps pulled back against the facade (front wall at z 10), so the lane past the door stays open both ways
        { piece = "original.gym_sign", x = -19, z = 13, f = 0 }, -- plus11 (was x -14, z 20)
        { piece = "original2.gym_emblem", x = 0, y = 56, z = 10.6, f = 0 },
        { piece = "signage.neon_arrow", x = 16, y = 30, z = 14, f = 0 },
        { piece = "lights.lamp_stand", x = -10, z = 12.5, f = 0 }, -- plus11 (was z 18)
        { piece = "lights.lamp_stand", x = 10, z = 12.5, f = 0 }, -- plus11 (was z 18)
      } },
  },
}
