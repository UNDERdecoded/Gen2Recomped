-- COLOSSEUM+ round 17: the trainers of the PROLOGUE P1 "Last Job" (new characters; COLOSSEUM_PLUS.md 3.4 P1).
-- Species by the disc's index (Gen 1-2 = their dex numbers). The party is the new game's own (ESPEON 25 / UMBREON 26):
-- the gang's hands are a little below it (18-22), BRISK at its edge (22-23). The hideout's battles stand on the disc's
-- hideout battle field (S2_building_1F_2_bf, by reference); the canyon's on the Outskirt Stand's (S1_out_bf).
-- lose = "continue": nothing in the prologue is kept, so a lost battle only goes on with the story (no whiteout trip).
return {
  kind = "trainers",
  ns = "p1",
  list = {
    { id = "hand1", name = "hand_name", model = "pkx_snach_zako_a1", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "hand1_intro", after = "hand1_lose",
      mons = { { species = 19, level = 18 }, { species = 41, level = 19 } } },
    { id = "hand2", name = "hand_name", model = "pkx_snach_zako_a2", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "hand2_intro", after = "hand2_lose",
      mons = { { species = 109, level = 20 }, { species = 23, level = 20 } } },
    { id = "hand3", name = "hand_name", model = "pkx_snach_zako_a3", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "hand3_intro", after = "hand3_lose",
      mons = { { species = 198, level = 21 }, { species = 88, level = 21 } } },
    -- round 18: the night shift in the halls (sight trainers: walk behind them, or fight them); the hideout's own field
    { id = "guard_w", name = "guard_name", model = "pkx_snach_zako_a2", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "guard_w_intro", after = "guard_lose", mons = { { species = 41, level = 18 }, { species = 88, level = 19 } } },
    { id = "guard_n", name = "guard_name", model = "pkx_snach_zako_a3", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "guard_n_intro", after = "guard_lose", mons = { { species = 109, level = 19 } } },
    { id = "guard_v", name = "guard_name", model = "pkx_snach_zako_a1", stage = "S2_building_1F_2_bf", prize = 0, lose = "continue",
      intro = "guard_v_intro", after = "guard_v_lose", mons = { { species = 228, level = 20 }, { species = 24, level = 20 } } },
    -- BRISK at the homestead: HOUNDOUR + MURKROW + SNEASEL
    { id = "brisk", name = "brisk_name", model = "pkx_snach_zako_a1", stage = "S1_out_bf", prize = 0, lose = "continue",
      intro = "brisk_intro", after = "brisk_lose",
      mons = { { species = 228, level = 22 }, { species = 198, level = 22 }, { species = 215, level = 23 } } },
  },
}
