-- COLOSSEUM+ CPLUS-LEAGUE-1: the trainers of VICTORY ROAD (COLOSSEUM_PLUS.md 50.4). Original names and lines; models /
-- species = the player's disc data by reference (Gen 1-2 species = national numbers). Level band after gym 8 (leader ace
-- 78): VR trainers Lv 75-79, three POKeMON each (the deeper rooms four). Battles on Mt. Battle's cave floor. Shadow-free.
local AI = 8
local ST = "M2_cave_3F_1_bf"
return {
  kind = "trainers",
  ns = "league",
  list = {
    -- VR 1 THE WARDEN'S HALL
    { id = "vr_ace_dorian", name = "vr_ace_dorian_name", model = "pkx_traner_m_a1", stage = ST, prize = 4560, lose = "whiteout", ai = AI,
      intro = "vr_ace_dorian_intro", after = "vr_ace_dorian_after", beaten = "vr_ace_dorian_beaten",
      mons = { { species = 59, level = 76 }, { species = 121, level = 75 }, { species = 214, level = 76 } } }, -- ARCANINE, STARMIE, HERACROSS
    { id = "vr_ace_imara", name = "vr_ace_imara_name", model = "pkx_traner_f_a1", stage = ST, prize = 4620, lose = "whiteout", ai = AI,
      intro = "vr_ace_imara_intro", after = "vr_ace_imara_after", beaten = "vr_ace_imara_beaten",
      mons = { { species = 134, level = 76 }, { species = 135, level = 75 }, { species = 196, level = 77 } } }, -- VAPOREON, JOLTEON, ESPEON
    { id = "vr_hiker_brann", name = "vr_hiker_brann_name", model = "pkx_battleyama_a1", stage = ST, prize = 4620, lose = "whiteout", ai = AI,
      intro = "vr_hiker_brann_intro", after = "vr_hiker_brann_after", beaten = "vr_hiker_brann_beaten",
      mons = { { species = 76, level = 76 }, { species = 208, level = 75 }, { species = 112, level = 77 } } }, -- GOLEM, STEELIX, RHYDON
    -- VR 2 THE BOULDER GALLERY
    { id = "vr_ace_teodor", name = "vr_ace_teodor_name", model = "pkx_traner_m_a1", stage = ST, prize = 4680, lose = "whiteout", ai = AI,
      intro = "vr_ace_teodor_intro", after = "vr_ace_teodor_after", beaten = "vr_ace_teodor_beaten",
      mons = { { species = 130, level = 77 }, { species = 212, level = 76 }, { species = 229, level = 76 } } }, -- GYARADOS, SCIZOR, HOUNDOOM
    { id = "vr_belt_kasimir", name = "vr_belt_kasimir_name", model = "pkx_sensei_a1", stage = ST, prize = 4680, lose = "whiteout", ai = AI,
      intro = "vr_belt_kasimir_intro", after = "vr_belt_kasimir_after", beaten = "vr_belt_kasimir_beaten",
      mons = { { species = 106, level = 76 }, { species = 237, level = 76 }, { species = 68, level = 77 } } }, -- HITMONLEE, HITMONTOP, MACHAMP
    { id = "vr_ace_lucienne", name = "vr_ace_lucienne_name", model = "pkx_traner_f_a1", stage = ST, prize = 4740, lose = "whiteout", ai = AI,
      intro = "vr_ace_lucienne_intro", after = "vr_ace_lucienne_after", beaten = "vr_ace_lucienne_beaten",
      mons = { { species = 181, level = 76 }, { species = 131, level = 77 }, { species = 230, level = 77 } } }, -- AMPHAROS, LAPRAS, KINGDRA
    -- VR 3 THE BLIND DEEP
    { id = "vr_psy_ilse", name = "vr_psy_ilse_name", model = "pkx_ojo_a1", stage = ST, prize = 4740, lose = "whiteout", ai = AI,
      intro = "vr_psy_ilse_intro", after = "vr_psy_ilse_after", beaten = "vr_psy_ilse_beaten",
      mons = { { species = 178, level = 76 }, { species = 199, level = 77 }, { species = 65, level = 77 } } }, -- XATU, SLOWKING, ALAKAZAM
    { id = "vr_ace_rowan", name = "vr_ace_rowan_name", model = "pkx_traner_m_a1", stage = ST, prize = 4800, lose = "whiteout", ai = AI,
      intro = "vr_ace_rowan_intro", after = "vr_ace_rowan_after", beaten = "vr_ace_rowan_beaten",
      mons = { { species = 103, level = 76 }, { species = 217, level = 77 }, { species = 248, level = 78 } } }, -- EXEGGUTOR, URSARING, TYRANITAR
  },
}
