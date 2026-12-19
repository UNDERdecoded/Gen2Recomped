-- COLOSSEUM+ LEGENDS round 9: the wild encounters of chapter I5 "Valley Echoes" (ns "i5"; COLOSSEUM_PLUS.md 7.4).
-- `phanpy`: the HIGHMESA OVERLOOK's naturally LIGHT PHANPY (the disc's species row 231), met only through the chapter's
-- script (quests/i5.lua `phanpy`): a BOND encounter (plus/light/LightBond, LIGHT r2's kit: the I4 NATU's twin) - the aim
-- is not to knock it out. Its `bond` block: the types it likes to be shown (GROUND 4, WATER 11: it drinks at the spring),
-- the + flag set when it joins, the friendship it arrives with. Its moves at Lv 34: DEFENSE CURL, FLAIL, TAKE DOWN,
-- ROLLOUT (the disc's rows). (The trail's ordinary wild POKeMON are DEX's own tables: dex_areas.mtb_trails_day / _night.)
return {
  kind = "encounters",
  ns = "i5",
  tables = {
    { id = "phanpy", stage = "D2_valley_1_bf", double = false, flee = true, catchable = true, lose = "continue",
      mons = { { species = 231, min = 34, max = 34, weight = 1, moves = { 111, 175, 36, 205 } } },
      bond = { liked = { 4, 11 }, flag = "i5.phanpy", friendship = 140, ball = 4 } },
  },
}
