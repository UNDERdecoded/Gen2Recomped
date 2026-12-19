-- COLOSSEUM+ DEOXYS round 1: the trainers of LQ14 "The Fallen Star" on the HALO PLATFORM (MARRICK's void hands, new
-- characters; COLOSSEUM_PLUS.md 8 / 22). Post-game levels; full teams, held items, hand-picked movesets, the disc's
-- trainer AI by reference (as lq14k). Shadows = roster sh87 / sh88. Both on the Cipher lab's interior floor
-- (D1_labo_B1_bf, by reference) - the platform's own battle floor is a round-2 item. (MARRICK and SHADOW DEOXYS, sh39,
-- come with the moon lab in round 2.)
local AI = 8
return {
  kind = "trainers",
  ns = "lq14",
  list = {
    -- the DOCKING RING, past the breach (sight)
    { id = "pike", name = "pike_name", model = "pkx_worker_m_a1", stage = "D1_labo_B1_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "pike_intro", after = "pike_after", beaten = "pike_beaten",
      mons = {
        { species = 227, level = 65, shadow = "sh87" },
        { species = 82, level = 65, moves = { 85, 86, 129, 103 }, item = 208 },      -- Magneton (Thunderbolt, Thunder Wave, Swift, Screech; Magnet)
        { species = 208, level = 65, moves = { 89, 231, 157, 103 }, item = 142 },    -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Sitrus)
      } },
    -- the DRIFT BAY's far mag-deck, by the spine hatch (sight)
    { id = "isolde", name = "isolde_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 5600, lose = "whiteout", ai = AI,
      intro = "isolde_intro", after = "isolde_after", beaten = "isolde_beaten",
      mons = {
        { species = 359, level = 66, shadow = "sh88" },
        { species = 121, level = 66, moves = { 57, 85, 58, 105 }, item = 200 },      -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 178, level = 66, moves = { 94, 248, 109, 113 }, item = 141 },    -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Lum)
        { species = 229, level = 66, moves = { 53, 242, 261, 46 }, item = 215 },     -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Roar; Charcoal)
      } },
  },
}
