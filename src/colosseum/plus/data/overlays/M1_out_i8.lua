-- COLOSSEUM+ LEGENDS round 13: Phenac City (disc room M1_out, by reference) - chapter I8's side quests (COLOSSEUM_PLUS.md
-- 4 SQ42 / SQ43). Opens once Realgam's doors stand open (disc flag 1117, READ ONLY).
--   * OSSIE (I7's lamp man, retired to watch the fountains) - SQ42's Phenac farewell;
--   * CORRA's parcel crate (I1's prop): SQ43 "Corra's Last Run" speaks through it, in front of CORRA.
local OFFER = { discFlag = 1117 }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    -- town1: z 250 -> 254: the spot was 2 u inside the plaza kiosk's wall (spawn-guard scan, 2026-12-23)
    { id = "sq42_ossie", char = 30, x = 50, y = 0, z = 247, f = 180, -- phwall1: 60,254 -> 50,247 (still 2.8 u inside the plaza kiosk's wall: the wallin audit)
 talk = "sq42.talk_ossie", name = "sq42.ossie_name", when = OFFER },
  },
  triggers = {
    { id = "sq43_crate", x = 108, y = 0, z = 262, w = 14, d = 10, script = "sq43.crate", when = OFFER }, -- phwall1: 126,280 -> 108,262 (with the parcels crate, out of the east ring wall: on the crate's walk side)
  },
}
