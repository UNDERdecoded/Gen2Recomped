-- COLOSSEUM+ LEGENDS round 13: Agate Village (disc room M3_out, by reference) - chapter I8's side quests (SQ42 / SQ43).
-- Opens once Realgam's doors stand open (disc flag 1117, READ ONLY).
--   * OLD TOBIN (I5's hermit, down from Mt. Battle) - SQ42's Agate farewell;
--   * PIP, the Agate Day-Care's runner - SQ43's parcel.
local OFFER = { discFlag = 1117 }
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    -- town1: -96,168 -> -89,164: no floor under the old spot (off the y 40 ledge; spawn-guard scan, 2026-12-23)
    { id = "sq42_tobin", char = 41, x = -89, y = 40, z = 164, f = 90, talk = "sq42.talk_tobin", name = "sq42.tobin_name", when = OFFER },
    { id = "sq43_pip", char = 49, x = -80, y = 40, z = 130, f = 90, talk = "sq43.talk_pip", name = "sq43.pip_name", when = OFFER },
  },
}
