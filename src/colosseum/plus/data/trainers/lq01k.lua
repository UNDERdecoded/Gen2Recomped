-- COLOSSEUM+ LEGENDS round 5: the trainer of the KEY QUEST "A Pass in the Ice" (LQ01's area key; a WEATHER UNIT courier,
-- new character). Species by the disc's index (220 Swinub, 215 Sneasel); battle model / stage by reference. Levels: the
-- Dakim point (the real party at STORY d29j is Lv 15-45, two strong members) - a little under the Hollow's scout.
return {
  kind = "trainers",
  ns = "lq01k",
  list = {
    { id = "courier", name = "courier_name", model = "pkx_agent_m_a2", stage = "D2_valley_1_bf", prize = 1400, lose = "whiteout",
      intro = "courier_intro", after = "courier_after", beaten = "courier_beaten",
      mons = { { species = 220, level = 33, moves = { 181, 54, 36, 31 } }, { species = 215, level = 34, moves = { 8, 98, 185, 43 } } } },
  },
}
