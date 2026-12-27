-- COLOSSEUM+ CPLUS-LEAGUE-1: the trainers of VICTORY ROAD (COLOSSEUM_PLUS.md 50.4). Original names and lines; models /
-- species = the player's disc data by reference (Gen 1-2 species = national numbers). Level band after gym 8 (leader ace
-- 78): VR trainers Lv 75-79, three POKeMON each (the deeper rooms four). Battles on Mt. Battle's cave floor. Shadow-free.
-- league4 (user: "fit the level the person would be at"): gym 8's leader as built tops at Lv 65 and the E4 open at 80, so
-- the road RAMPS: VR1 68-70, VR2 70-72, VR3 72-74, VR4 74-76, VR6 76-78, the EXIT's ace 78-79 (each a little over the
-- room's wild band, encounters/league.lua)
local AI = 8
local ST = "M2_cave_3F_1_bf"
return {
  kind = "trainers",
  ns = "league",
  list = {
    -- VR 1 THE WARDEN'S HALL
    { id = "vr_ace_dorian", name = "vr_ace_dorian_name", model = "pkx_traner_m_a1", stage = ST, prize = 4560, lose = "whiteout", ai = AI,
      intro = "vr_ace_dorian_intro", after = "vr_ace_dorian_after", beaten = "vr_ace_dorian_beaten",
      mons = { { species = 59, level = 69 }, { species = 121, level = 68 }, { species = 214, level = 69 } } }, -- ARCANINE, STARMIE, HERACROSS (league4 curve: VR 1 trainers 68-70)
    { id = "vr_ace_imara", name = "vr_ace_imara_name", model = "pkx_traner_f_a1", stage = ST, prize = 4620, lose = "whiteout", ai = AI,
      intro = "vr_ace_imara_intro", after = "vr_ace_imara_after", beaten = "vr_ace_imara_beaten",
      mons = { { species = 134, level = 69 }, { species = 135, level = 68 }, { species = 196, level = 70 } } }, -- VAPOREON, JOLTEON, ESPEON (league4 curve)
    { id = "vr_hiker_brann", name = "vr_hiker_brann_name", model = "pkx_battleyama_a1", stage = ST, prize = 4620, lose = "whiteout", ai = AI,
      intro = "vr_hiker_brann_intro", after = "vr_hiker_brann_after", beaten = "vr_hiker_brann_beaten",
      mons = { { species = 76, level = 69 }, { species = 208, level = 69 }, { species = 112, level = 70 } } }, -- GOLEM, STEELIX, RHYDON (league4 curve)
    -- VR 2 THE BOULDER GALLERY
    { id = "vr_ace_teodor", name = "vr_ace_teodor_name", model = "pkx_traner_m_a1", stage = ST, prize = 4680, lose = "whiteout", ai = AI,
      intro = "vr_ace_teodor_intro", after = "vr_ace_teodor_after", beaten = "vr_ace_teodor_beaten",
      mons = { { species = 130, level = 71 }, { species = 212, level = 70 }, { species = 229, level = 71 } } }, -- GYARADOS, SCIZOR, HOUNDOOM (league4 curve: VR 2 trainers 70-72)
    { id = "vr_belt_kasimir", name = "vr_belt_kasimir_name", model = "pkx_sensei_a1", stage = ST, prize = 4680, lose = "whiteout", ai = AI,
      intro = "vr_belt_kasimir_intro", after = "vr_belt_kasimir_after", beaten = "vr_belt_kasimir_beaten",
      mons = { { species = 106, level = 70 }, { species = 237, level = 71 }, { species = 68, level = 72 } } }, -- HITMONLEE, HITMONTOP, MACHAMP (league4 curve)
    { id = "vr_ace_lucienne", name = "vr_ace_lucienne_name", model = "pkx_traner_f_a1", stage = ST, prize = 4740, lose = "whiteout", ai = AI,
      intro = "vr_ace_lucienne_intro", after = "vr_ace_lucienne_after", beaten = "vr_ace_lucienne_beaten",
      mons = { { species = 181, level = 71 }, { species = 131, level = 71 }, { species = 230, level = 72 } } }, -- AMPHAROS, LAPRAS, KINGDRA (league4 curve)
    -- VR 3 THE BLIND DEEP
    { id = "vr_psy_ilse", name = "vr_psy_ilse_name", model = "pkx_ojo_a1", stage = ST, prize = 4740, lose = "whiteout", ai = AI,
      intro = "vr_psy_ilse_intro", after = "vr_psy_ilse_after", beaten = "vr_psy_ilse_beaten",
      mons = { { species = 178, level = 72 }, { species = 199, level = 73 }, { species = 65, level = 73 } } }, -- XATU, SLOWKING, ALAKAZAM (league4 curve: VR 3 trainers 72-74)
    { id = "vr_ace_rowan", name = "vr_ace_rowan_name", model = "pkx_traner_m_a1", stage = ST, prize = 4800, lose = "whiteout", ai = AI,
      intro = "vr_ace_rowan_intro", after = "vr_ace_rowan_after", beaten = "vr_ace_rowan_beaten",
      mons = { { species = 103, level = 72 }, { species = 217, level = 73 }, { species = 248, level = 74 } } }, -- EXEGGUTOR, URSARING, TYRANITAR (league4 curve)
    -- league3: VR 4 THE UNDERLAKE (two swimmers on the islets, an ace on the far landing)
    { id = "vr_swim_cora", name = "vr_swim_cora_name", model = "pkx_traner_f_a1", stage = ST, prize = 4800, lose = "whiteout", ai = AI,
      intro = "vr_swim_cora_intro", after = "vr_swim_cora_after", beaten = "vr_swim_cora_beaten",
      mons = { { species = 121, level = 74 }, { species = 226, level = 74 }, { species = 171, level = 75 } } }, -- STARMIE, MANTINE, LANTURN (league4 curve: VR 4 trainers 74-76)
    { id = "vr_swim_maddox", name = "vr_swim_maddox_name", model = "pkx_sport_m_a1", stage = ST, prize = 4800, lose = "whiteout", ai = AI,
      intro = "vr_swim_maddox_intro", after = "vr_swim_maddox_after", beaten = "vr_swim_maddox_beaten",
      mons = { { species = 73, level = 74 }, { species = 195, level = 75 }, { species = 62, level = 75 } } }, -- TENTACRUEL, QUAGSIRE, POLIWRATH (league4 curve)
    { id = "vr_ace_sabine", name = "vr_ace_sabine_name", model = "pkx_traner_f_a1", stage = ST, prize = 4860, lose = "whiteout", ai = AI,
      intro = "vr_ace_sabine_intro", after = "vr_ace_sabine_after", beaten = "vr_ace_sabine_beaten",
      mons = { { species = 91, level = 75 }, { species = 186, level = 75 }, { species = 130, level = 76 } } }, -- CLOYSTER, POLITOED, GYARADOS (league4 curve)
    -- league3: VR 6 THE WELLSPRING (one veteran by the climb)
    { id = "vr_vet_hollis", name = "vr_vet_hollis_name", model = "pkx_battleyama_a1", stage = ST, prize = 4920, lose = "whiteout", ai = AI,
      intro = "vr_vet_hollis_intro", after = "vr_vet_hollis_after", beaten = "vr_vet_hollis_beaten",
      mons = { { species = 205, level = 76 }, { species = 232, level = 77 }, { species = 227, level = 77 }, { species = 142, level = 78 } } }, -- FORRETRESS, DONPHAN,SKARMORY, AERODACTYL (league4 curve: VR 6 76-78)
    -- league4: VR's EXIT - the last ace before the plateau (the strongest on the road: Lv 79)
    { id = "vr_ace_corwin", name = "vr_ace_corwin_name", model = "pkx_traner_m_a1", stage = ST, prize = 5060, lose = "whiteout", ai = AI,
      intro = "vr_ace_corwin_intro", after = "vr_ace_corwin_after", beaten = "vr_ace_corwin_beaten",
      mons = { { species = 248, level = 78 }, { species = 157, level = 79 }, { species = 181, level = 78 }, { species = 149, level = 79 } } }, -- league4: TYRANITAR, TYPHLOSION, AMPHAROS, DRAGONITE
    -- league5: THE ELITE FOUR + THE CHAMPION (COLOSSEUM_PLUS.md 50.5). Fought in a row behind the great door, no healing
    -- between them; a loss is NOT a whiteout here: lose = "continue" and the run's script (quests/league.lua member())
    -- sends the challenger back to the LOBBY with the run reset. Lv 80-86 rising, the CHAMPION 86-90; aces hold items
    -- (the disc's item rows by number: 200 LEFTOVERS, 209 MYSTIC WATER, 203 SOFT SAND, 214 TWISTEDSPOON, 207 BLACK BELT, 142 SITRUS BERRY).
    { id = "e1_marisol", name = "e1_marisol_name", model = "pkx_akami_f_a1", stage = "D4_dome_2_bf", prize = 8000, lose = "continue", ai = AI,
      intro = "e1_marisol_intro", after = "e1_marisol_after", beaten = "e1_marisol_beaten",
      mons = { { species = 171, level = 80 }, { species = 121, level = 80 }, { species = 195, level = 81 }, { species = 131, level = 81 },
        { species = 230, level = 82, item = 209 }, { species = 130, level = 82, item = 200 } }, -- league5: LANTURN, STARMIE, QUAGSIRE, LAPRAS, KINGDRA, GYARADOS
      -- league6: the REMATCH team after the first title (quests/league.lua member(): p.trainer(id, { rematch = true })), Lv 88-90
      rematch = { prize = 9600, mons = { { species = 171, level = 88, item = 142 }, { species = 121, level = 88 }, { species = 195, level = 89 }, { species = 131, level = 89, item = 200 },
        { species = 230, level = 90, item = 209 }, { species = 130, level = 90, item = 200 } } } },
    { id = "e2_grier", name = "e2_grier_name", model = "pkx_battleyama_a1", stage = "D4_dome_2_bf", prize = 8200, lose = "continue", ai = AI,
      intro = "e2_grier_intro", after = "e2_grier_after", beaten = "e2_grier_beaten",
      mons = { { species = 28, level = 81 }, { species = 105, level = 81 }, { species = 221, level = 82 }, { species = 232, level = 82 },
        { species = 112, level = 83, item = 142 }, { species = 34, level = 83, item = 203 } }, -- league5: SANDSLASH, MAROWAK, PILOSWINE, DONPHAN, RHYDON, NIDOKING
      rematch = { prize = 9800, mons = { { species = 28, level = 89 }, { species = 105, level = 89, item = 203 }, { species = 221, level = 90 }, { species = 232, level = 90, item = 142 }, -- league6: Lv 89-91
        { species = 112, level = 91, item = 142 }, { species = 34, level = 91, item = 203 } } } },
    { id = "e3_soren", name = "e3_soren_name", model = "pkx_kenkyuin_a1", stage = "D4_dome_2_bf", prize = 8400, lose = "continue", ai = AI,
      intro = "e3_soren_intro", after = "e3_soren_after", beaten = "e3_soren_beaten",
      mons = { { species = 178, level = 82 }, { species = 203, level = 82 }, { species = 97, level = 83 }, { species = 199, level = 83, item = 200 },
        { species = 196, level = 84 }, { species = 65, level = 84, item = 214 } }, -- league5: XATU, GIRAFARIG, HYPNO, SLOWKING, ESPEON, ALAKAZAM
      rematch = { prize = 10000, mons = { { species = 178, level = 90 }, { species = 203, level = 90 }, { species = 97, level = 91, item = 142 }, { species = 199, level = 91, item = 200 }, -- league6: Lv 90-92
        { species = 196, level = 92, item = 214 }, { species = 65, level = 92, item = 214 } } } },
    { id = "e4_kaela", name = "e4_kaela_name", model = "pkx_hunter_f_a1", stage = "D4_dome_2_bf", prize = 8600, lose = "continue", ai = AI,
      intro = "e4_kaela_intro", after = "e4_kaela_after", beaten = "e4_kaela_beaten",
      mons = { { species = 237, level = 84 }, { species = 62, level = 84 }, { species = 214, level = 85, item = 142 }, { species = 107, level = 85 },
        { species = 106, level = 85 }, { species = 68, level = 86, item = 207 } }, -- league5: HITMONTOP, POLIWRATH, HERACROSS, HITMONCHAN, HITMONLEE, MACHAMP
      rematch = { prize = 10200, mons = { { species = 237, level = 91 }, { species = 62, level = 91, item = 200 }, { species = 214, level = 92, item = 142 }, { species = 107, level = 92 }, -- league6: Lv 91-93
        { species = 106, level = 92, item = 207 }, { species = 68, level = 93, item = 207 } } } },
    { id = "champ_seraphine", name = "champ_seraphine_name", model = "pkx_ojo_a1", stage = "D4_dome_2_bf", prize = 18000, lose = "continue", ai = AI,
      intro = "champ_seraphine_intro", after = "champ_seraphine_after", beaten = "champ_seraphine_beaten",
      mons = { { species = 142, level = 86 }, { species = 212, level = 87 }, { species = 134, level = 87, item = 200 }, { species = 59, level = 88 },
        { species = 149, level = 89, item = 142 }, { species = 248, level = 90, item = 200 } }, -- league5: AERODACTYL, SCIZOR, VAPOREON, ARCANINE, DRAGONITE, TYRANITAR
      rematch = { prize = 22000, mons = { { species = 142, level = 92, item = 142 }, { species = 212, level = 93 }, { species = 134, level = 93, item = 200 }, { species = 59, level = 94, item = 142 }, -- league6: Lv 92-95
        { species = 149, level = 94, item = 142 }, { species = 248, level = 95, item = 200 } } } },
  },
}
