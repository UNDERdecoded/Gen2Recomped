-- COLOSSEUM+ LIGHT round 2: the wild encounters of chapter I4 "The First Glow" (ns "i4"; COLOSSEUM_PLUS.md 7.4).
-- `natu`: the RELIC CIRCLE's naturally LIGHT NATU (the disc's species row 177), met only through the chapter's script
-- (quests/i4.lua `natu`): a BOND encounter (plus/light/LightBond) - the aim is not to knock it out. Its `bond` block: the
-- meter's rules (LightBond.DEFAULT if absent), the types it likes to be shown (PSYCHIC 14, FLYING 2), the + flag set when
-- it joins, the friendship it arrives with. Its moves at Lv 30: PECK, LEER, NIGHT SHADE, WISH (the disc's rows).
-- (The Relic Hollow's ordinary wild POKeMON are DEX's own table: dex_areas.relic_hollow_day, used by the rooms' zones.)
return {
  kind = "encounters",
  ns = "i4",
  tables = {
    { id = "natu", stage = "M3_out_bf", double = false, flee = true, catchable = true, lose = "continue",
      mons = { { species = 177, min = 30, max = 30, weight = 1, moves = { 64, 43, 101, 273 } } },
      bond = { liked = { 14, 2 }, flag = "i4.natu", friendship = 140, ball = 4 } },
  },
}
