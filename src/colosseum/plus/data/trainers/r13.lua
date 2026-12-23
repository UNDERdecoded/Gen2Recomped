-- COLOSSEUM+ POSTGAME round 10: the trainers of R13 THE STAR TRAIL (E8's road segment; COLOSSEUM_PLUS.md 10.4: R13 58-63).
-- Three roadside trainers who spot Wes on foot (new characters). Species by the disc's index (Gen 1-2 = their dex
-- numbers; Hoenn = the GBA internal order: LUNATONE 348, SOLROCK 349, CACTURNE 345). Item rows: 141 LUM, 142 SITRUS.
-- No Shadows (the trail is a road, E8's Shadows stand in its rooms).
local DESERT = "S1_out_bf"
return {
  kind = "trainers",
  ns = "r13",
  list = {
    { id = "nell", name = "r13.nell_name", model = "pkx_kenkyuin_a1", stage = DESERT, prize = 5800,
      intro = "nell_intro", after = "nell_after", beaten = "nell_beaten",
      mons = { { species = 178, level = 59 }, { species = 36, level = 60, item = 142 }, { species = 348, level = 61 } } }, -- Xatu, Clefable, Lunatone
    { id = "brice", name = "r13.brice_name", model = "pkx_hunter_m_a1", stage = DESERT, prize = 6000,
      intro = "brice_intro", after = "brice_after", beaten = "brice_beaten",
      mons = { { species = 28, level = 60 }, { species = 76, level = 61, item = 141 }, { species = 349, level = 61 } } }, -- Sandslash, Golem, Solrock
    { id = "tess", name = "r13.tess_name", model = "pkx_traner_f_a1", stage = DESERT, prize = 6200,
      intro = "tess_intro", after = "tess_after", beaten = "tess_beaten",
      mons = { { species = 59, level = 61 }, { species = 164, level = 62 }, { species = 345, level = 63, item = 142 } } }, -- Arcanine, Noctowl, Cacturne
  },
}
