-- COLOSSEUM+ DEOXYS round 1: the trainers of LQ14's key quest "Retake the Range" (MARRICK's crew at the STARFALL RANGE -
-- the Cipher remnant's signals men, the Collector's people; new characters). Post-game levels (10.4: LQ14 sits with E8,
-- after the Umbral Works' band): FULL teams with held items and hand-picked movesets, the disc's trainer AI by reference
-- (`ai` = a disc trainer row whose AI profile switches and uses items, as E17). Species by the disc's index (Hoenn = GBA
-- internal order: 411 Chimecho, 321 Torkoal, 348 Lunatone, 352 Grumpig, 319 Claydol). Shadows = roster sh81-sh86 (SHADOW
-- RUSH + the level-up moves, hidden until purified). The yard fights on the desert stage, the buildings on the Cipher
-- lab's interior floor (D1_labo_B1_bf, by reference). Item rows: 142 SITRUS, 141 LUM, 183 QUICK CLAW, 200 LEFTOVERS,
-- 208 MAGNET, 198 SCOPE LENS, 215 CHARCOAL.
local AI = 8
return {
  kind = "trainers",
  ns = "lq14k",
  list = {
    -- the RANGE YARD: the fence guard (sight)
    { id = "tallis", name = "tallis_name", model = "pkx_agent_m_a1", stage = "S1_out_bf", prize = 4800, lose = "whiteout", ai = AI,
      intro = "tallis_intro", after = "tallis_after", beaten = "tallis_beaten",
      mons = {
        { species = 36, level = 62, shadow = "sh81" },
        { species = 82, level = 62, moves = { 85, 86, 129, 103 }, item = 208 },      -- Magneton (Thunderbolt, Thunder Wave, Swift, Screech; Magnet)
        { species = 178, level = 62, moves = { 94, 248, 109, 113 }, item = 141 },    -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Lum)
      } },
    -- the SECURITY LOBBY: two crew at the sealed corridor (sight)
    { id = "brisa", name = "brisa_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 5000, lose = "whiteout", ai = AI,
      intro = "brisa_intro", after = "brisa_after", beaten = "brisa_beaten",
      mons = {
        { species = 101, level = 63, shadow = "sh82" },
        { species = 121, level = 63, moves = { 57, 85, 58, 105 }, item = 200 },     -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 125, level = 63, moves = { 9, 7, 8, 129 }, item = 183 },         -- Electabuzz (ThunderPunch, Fire Punch, Ice Punch, Swift; Quick Claw)
      } },
    { id = "otto", name = "otto_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 5000, lose = "whiteout", ai = AI,
      intro = "otto_intro", after = "otto_after", beaten = "otto_beaten",
      mons = {
        { species = 411, level = 63, shadow = "sh83" },
        { species = 202, level = 63 },                                                -- Wobbuffet (its own level-up set)
        { species = 97, level = 64, moves = { 94, 95, 138, 113 }, item = 142 },      -- Hypno (Psychic, Hypnosis, Dream Eater, Light Screen; Sitrus)
      } },
    -- the PROPELLANT HALL: the crew's fuel tech by his tank (sight)
    { id = "rask", name = "rask_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "rask_intro", after = "rask_after", beaten = "rask_beaten",
      mons = {
        { species = 340, level = 64, shadow = "sh84" },
        { species = 126, level = 64, moves = { 53, 9, 7, 129 }, item = 215 },        -- Magmar (Flamethrower, ThunderPunch, Fire Punch, Swift; Charcoal)
        { species = 110, level = 64, moves = { 188, 261, 114, 85 }, item = 200 },    -- Weezing (Sludge Bomb, Will-O-Wisp, Haze, Thunderbolt; Leftovers)
      } },
    -- MISSION CONTROL: LIEUTENANT ODILE HARKE at the flight director's desk - a double, two Shadows in front
    { id = "harke", name = "harke_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 10400, lose = "whiteout", ai = AI, double = true,
      after = "harke_beaten",
      mons = {
        { species = 348, level = 65, shadow = "sh85" },
        { species = 352, level = 65, shadow = "sh86" },
        { species = 121, level = 66, moves = { 57, 85, 58, 105 }, item = 200 },      -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 319, level = 66, moves = { 89, 94, 247, 115 }, item = 142 },     -- Claydol (Earthquake, Psychic, Shadow Ball, Reflect; Sitrus)
      } },
  },
}
