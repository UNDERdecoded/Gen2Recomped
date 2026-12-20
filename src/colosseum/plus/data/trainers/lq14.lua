-- COLOSSEUM+ DEOXYS round 1: the trainers of LQ14 "The Fallen Star" on the HALO PLATFORM (MARRICK's void hands, new
-- characters; COLOSSEUM_PLUS.md 8 / 22). Post-game levels; full teams, held items, hand-picked movesets, the disc's
-- trainer AI by reference (as lq14k). Shadows = roster sh87 / sh88. Both on the Cipher lab's interior floor
-- (D1_labo_B1_bf, by reference) - the platform's own battle floor is a round-2 item. (MARRICK and SHADOW DEOXYS, sh39,
-- come with the moon lab in round 2.) DEOXYS round 2: VALE (the spine), ADJUTANT CORVEN (the lander bay, a double), ROSK
-- (the moon), TOVE (the dome), NELL (B1), BRANN (B2) - Shadows sh92-sh98 - and MARRICK (B3): his team, then SHADOW
-- DEOXYS (sh39) with its FORM PHASES.
local AI = 8
return {
  kind = "trainers",
  ns = "lq14",
  list = {
    -- the DOCKING RING, past the breach (sight)
    { id = "pike", name = "pike_name", model = "pkx_worker_m_a1", stage = "D1_labo_B1_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "pike_intro", after = "pike_after", beaten = "pike_beaten",
      mons = {
        { species = 208, level = 65, shadow = "sh87" },
        { species = 82, level = 65, moves = { 85, 86, 129, 103 }, item = 208 },      -- Magneton (Thunderbolt, Thunder Wave, Swift, Screech; Magnet)
        { species = 227, level = 65, moves = { 332, 91, 28, 191 }, item = 142 },    -- Skarmory (Aerial Ace, Dig, Sand-Attack, Spikes; Sitrus) (deoxys2: the Shadow is STEELIX now)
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
    -- deoxys2: THE SPINE's reactor gallery (sight)
    { id = "vale", name = "vale_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5800, lose = "whiteout", ai = AI,
      intro = "vale_intro", after = "vale_after", beaten = "vale_beaten",
      mons = {
        { species = 347, level = 66, shadow = "sh92" },
        { species = 82, level = 66, moves = { 85, 86, 129, 103 }, item = 208 },     -- Magneton (Thunderbolt, Thunder Wave, Swift, Screech; Magnet)
        { species = 87, level = 66, moves = { 57, 58, 156, 32 }, item = 200 },      -- Dewgong (Surf, Ice Beam, Rest, Horn Drill; Leftovers)
        { species = 202, level = 66, moves = { 243, 68, 194, 219 }, item = 141 },   -- Wobbuffet (Mirror Coat, Counter, Destiny Bond, Safeguard; Lum)
      } },
    -- deoxys2: THE LANDER BAY - ADJUTANT CORVEN, MARRICK's second in command (a double; talk)
    { id = "corven", name = "corven_name", model = "pkx_agent_m_a3", stage = "D1_labo_B1_bf", prize = 9600, lose = "whiteout", ai = AI, double = true, boss = true,
      intro = "corven_intro", after = "corven_after", beaten = "corven_beaten",
      mons = {
        { species = 319, level = 67, shadow = "sh93" },
        { species = 343, level = 67, shadow = "sh94" },
        { species = 376, level = 68, moves = { 163, 14, 247, 98 }, item = 198 },    -- Absol (Slash, Swords Dance, Shadow Ball, Quick Attack; Scope Lens)
        { species = 121, level = 68, moves = { 57, 85, 58, 105 }, item = 200 },     -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
      } },
    -- deoxys2: MARE ORRIS - the crew's surface sentry by the buggy's tracks (sight)
    { id = "rosk", name = "rosk_name", model = "pkx_worker_m_a1", stage = "D1_labo_B1_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "rosk_intro", after = "rosk_after", beaten = "rosk_beaten",
      mons = {
        { species = 334, level = 67, shadow = "sh95" },
        { species = 76, level = 67, moves = { 89, 157, 153, 205 }, item = 183 },    -- Golem (Earthquake, Rock Slide, Explosion, Rollout; Quick Claw)
        { species = 36, level = 67, moves = { 94, 85, 47, 118 }, item = 142 },      -- Clefable (Psychic, Thunderbolt, Sing, Metronome; Sitrus)
      } },
    -- deoxys2: THE SELENE DEEP LAB - the dome's sentry (sight)
    { id = "tove", name = "tove_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "tove_intro", after = "tove_after", beaten = "tove_beaten",
      mons = {
        { species = 389, level = 67, shadow = "sh96" },
        { species = 178, level = 67, moves = { 94, 248, 109, 113 }, item = 141 },   -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Lum)
        { species = 82, level = 67, moves = { 85, 86, 199, 129 }, item = 200 },     -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Swift; Leftovers)
      } },
    -- deoxys2: B1 SURVEY LABS - the east wing (sight)
    { id = "nell", name = "nell_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "nell_intro", after = "nell_after", beaten = "nell_beaten",
      mons = {
        { species = 391, level = 68, shadow = "sh97" },
        { species = 348, level = 68, moves = { 94, 58, 113, 95 }, item = 200 },     -- Lunatone (Psychic, Ice Beam, Light Screen, Hypnosis; Leftovers)
        { species = 103, level = 68, moves = { 94, 202, 79, 153 }, item = 142 },    -- Exeggutor (Psychic, Giga Drain, Sleep Powder, Explosion; Sitrus)
      } },
    -- deoxys2: B2 THE CORE SHAFT - the catwalk's middle (sight)
    { id = "brann", name = "brann_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "brann_intro", after = "brann_after", beaten = "brann_beaten",
      mons = {
        { species = 171, level = 67, shadow = "sh98" },
        { species = 229, level = 67, moves = { 53, 242, 261, 46 }, item = 215 },    -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Roar; Charcoal)
        { species = 227, level = 67, moves = { 332, 91, 28, 191 }, item = 142 },    -- Skarmory (Aerial Ace, Dig, Sand-Attack, Spikes; Sitrus)
      } },
    -- deoxys2: MARRICK (SABLE's former commander) - phase 1, his team (a single battle; talk)
    { id = "marrick", name = "marrick_name", model = "pkx_agent_m_a6", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI, boss = true, double = true,
      after = "marrick_after",
      mons = {
        { species = 349, level = 68, moves = { 157, 89, 76, 241 }, item = 141 },    -- Solrock (Rock Slide, Earthquake, SolarBeam, Sunny Day; Lum)
        { species = 399, level = 69, moves = { 309, 94, 89, 334 }, item = 142 },    -- Metang (Meteor Mash, Psychic, Earthquake, Iron Defense; Sitrus)
        { species = 376, level = 69, moves = { 163, 14, 247, 98 }, item = 198 },    -- Absol (Slash, Swords Dance, Shadow Ball, Quick Attack; Scope Lens)
        { species = 248, level = 70, moves = { 242, 157, 89, 349 }, item = 200 },   -- Tyranitar (Crunch, Rock Slide, Earthquake, Dragon Dance; Leftovers)
      } },
    -- deoxys2: MARRICK - phase 2, SHADOW DEOXYS (sh39, SEALED heart) out of its cradle, straight after (no heal between):
    -- its FORM PHASES (plus/space/DeoxysPhase): at 75 / 50 / 25 % it shifts NORMAL -> ATTACK -> DEFENSE -> SPEED
    { id = "marrick2", name = "marrick_name", model = "pkx_agent_m_a6", stage = "D1_labo_B1_bf", prize = 18000, lose = "whiteout", ai = AI, boss = true, double = false,
      after = "marrick2_after",
      deoxysForms = { species = 410, line = "form_%s", hpScale = 3,
        steps = { { below = 0.75, form = "attack" }, { below = 0.5, form = "defense" }, { below = 0.25, form = "speed" } } },
      mons = {
        { species = 410, level = 70, shadow = "sh39" },
      } },
  },
}
