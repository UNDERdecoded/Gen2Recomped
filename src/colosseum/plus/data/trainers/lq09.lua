-- COLOSSEUM+ RAYQUAZA round 1: the trainers of LQ09 "Tethered Sky" (COLOSSEUM_PLUS.md 8, 31) - SKELL's SKY CREW (the
-- Collector's people; new characters). Post-game E6 levels (10.4: E6-E9 wild 62-72, Shadows 62-72): FULL teams with held
-- items and hand-picked movesets, the disc's trainer AI by reference (ai = 8, as E9 / E17 / LQ04 / LQ12). The spire's
-- battles stand on the disc's cloud stage (D2_cloud_1_bf, by reference); HIGHMESA's on the valley's (D2_valley_1_bf).
-- + Shadows (10.6, appended): sh116 DODRIO (DASK), sh117 CROBAT (HESTA), sh118 MASQUERAIN (LIRA), sh119 DRAGONAIR (BRANDT);
-- SKELL's sh33 RAYQUAZA (the plan's row, sealed heart).
-- Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 183 QUICK CLAW, 186 CHOICE BAND, 198 SCOPE LENS, 200 LEFTOVERS,
-- 201 DRAGON SCALE, 210 SHARP BEAK, 216 DRAGON FANG.
local AI = 8
local SKY = "D2_cloud_1_bf"
return {
  kind = "trainers",
  ns = "lq09",
  list = {
    -- HIGHMESA: the crew's camp guard at the Spire's foot (sight): + Shadow DODRIO
    { id = "dask", name = "dask_name", model = "pkx_agent_m_a3", stage = "D2_valley_1_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "dask_intro", after = "dask_after", beaten = "dask_beaten",
      mons = {
        { species = 85, level = 63, shadow = "sh116" },
        { species = 369, level = 62, moves = { 75, 332, 241, 235 }, item = 142 },  -- Tropius (Razor Leaf, Aerial Ace, Sunny Day, Synthesis; Sitrus)
        { species = 178, level = 62, moves = { 94, 332, 109, 113 }, item = 179 },  -- Xatu (Psychic, Aerial Ace, Confuse Ray, Light Screen; BrightPowder)
      } },
    -- THE ROOT HALL: the relay's two guards (sight)
    { id = "brisa", name = "brisa_name", model = "pkx_agent_f_a1", stage = SKY, prize = 6200, lose = "whiteout", ai = AI,
      intro = "brisa_intro", after = "brisa_after", beaten = "brisa_beaten",
      mons = {
        { species = 22, level = 63, moves = { 65, 97, 161, 98 }, item = 210 },     -- Fearow (Drill Peck, Agility, Tri Attack, Quick Attack; Sharp Beak)
        { species = 164, level = 63, moves = { 94, 95, 138, 115 }, item = 141 },   -- Noctowl (Psychic, Hypnosis, Dream Eater, Reflect; Lum)
        { species = 305, level = 64, moves = { 332, 98, 163, 104 }, item = 183 },  -- Swellow (Aerial Ace, Quick Attack, Slash, Double Team; Quick Claw)
      } },
    { id = "osko", name = "osko_name", model = "pkx_agent_m_a1", stage = SKY, prize = 6300, lose = "whiteout", ai = AI,
      intro = "osko_intro", after = "osko_after", beaten = "osko_beaten",
      mons = {
        { species = 142, level = 64, moves = { 157, 242, 89, 97 }, item = 141 },   -- Aerodactyl (Rock Slide, Crunch, Earthquake, Agility; Lum)
        { species = 227, level = 63, moves = { 211, 332, 191, 92 }, item = 200 },  -- Skarmory (Steel Wing, Aerial Ace, Spikes, Toxic; Leftovers)
        { species = 178, level = 63, moves = { 94, 248, 109, 113 }, item = 142 },  -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Sitrus)
      } },
    -- THE GALE BRIDGES: the bridges' lieutenant on the middle pier (sight): + Shadow CROBAT
    { id = "hesta", name = "hesta_name", model = "pkx_hunter_f_a2", stage = SKY, prize = 8400, lose = "whiteout", ai = AI,
      intro = "hesta_intro", after = "hesta_after", beaten = "hesta_beaten",
      mons = {
        { species = 169, level = 65, shadow = "sh117" },
        { species = 305, level = 64, moves = { 332, 98, 163, 104 }, item = 183 },  -- Swellow
        { species = 22, level = 64, moves = { 65, 97, 161, 98 }, item = 210 },     -- Fearow
        { species = 227, level = 65, moves = { 211, 332, 191, 92 }, item = 200 },  -- Skarmory
      } },
    -- THE VEILED STAIR: the cloud floor's scout on the north landing (sight): + Shadow MASQUERAIN
    { id = "lira", name = "lira_name", model = "pkx_agent_f_a1", stage = SKY, prize = 8600, lose = "whiteout", ai = AI,
      intro = "lira_intro", after = "lira_after", beaten = "lira_beaten",
      mons = {
        { species = 312, level = 65, shadow = "sh118" },
        { species = 164, level = 64, moves = { 94, 95, 138, 115 }, item = 179 },   -- Noctowl
        { species = 178, level = 65, moves = { 94, 332, 109, 248 }, item = 142 },  -- Xatu
        { species = 369, level = 64, moves = { 75, 332, 241, 235 }, item = 141 },  -- Tropius
      } },
    -- THE SKY DOCK: the airship's FIRST MATE at the mooring (scripted): + Shadow DRAGONAIR
    { id = "brandt", name = "brandt_name", model = "pkx_agent_m_a3", stage = SKY, prize = 9200, lose = "whiteout", ai = AI,
      after = "brandt_trainer_after",
      mons = {
        { species = 148, level = 66, shadow = "sh119" },
        { species = 142, level = 65, moves = { 157, 242, 89, 97 }, item = 141 },   -- Aerodactyl
        { species = 130, level = 66, moves = { 127, 242, 89, 349 }, item = 200 },  -- Gyarados (Waterfall, Crunch, Earthquake, Dragon Dance; Leftovers)
        { species = 334, level = 65, moves = { 337, 89, 157, 97 }, item = 216 },   -- Flygon (Dragon Claw, Earthquake, Rock Slide, Agility; Dragon Fang)
      } },
    -- SKELL on the CROWN: Shadow RAYQUAZA Lv 72 + ALTARIA / SKARMORY / SALAMENCE / FLYGON (section 8).
    -- PHASES (plus/umbral/UmbralPhase): when RAYQUAZA falls to half the SKY RIG's GALE rises - his side +1 ATK / SPEED, and from
    -- then on the gale tears 8 % a turn from each of Wes's POKeMON without Light (a LIGHT / RADIANT one's glow holds it off);
    -- at a quarter the crew crank the tethers: +1 DEF / SP.DEF.
    { id = "skell", name = "skell_name", model = "pkx_hunter_m_a1", stage = SKY, prize = 14000, lose = "whiteout", ai = AI,
      after = "skell_after",
      umbralPhase = {
        { at = "hp", species = 406, below = 0.5, line = "skell_phase", boost = { atk = 1, spe = 1 },
          vents = { hurt = 0.08, line = "skell_gale", light = "skell_gale_light" } },
        { at = "hp", species = 406, below = 0.25, line = "skell_phase2", boost = { def = 1, spd = 1 } },
      },
      mons = {
        { species = 406, level = 72, shadow = "sh33" },
        { species = 359, level = 68, moves = { 225, 349, 89, 219 }, item = 142 },  -- Altaria (DragonBreath, Dragon Dance, Earthquake, Safeguard; Sitrus)
        { species = 227, level = 68, moves = { 211, 332, 191, 92 }, item = 200 },  -- Skarmory (Steel Wing, Aerial Ace, Spikes, Toxic; Leftovers)
        { species = 397, level = 70, moves = { 337, 53, 89, 349 }, item = 186 },   -- Salamence (Dragon Claw, Flamethrower, Earthquake, Dragon Dance; Choice Band)
        { species = 334, level = 69, moves = { 337, 89, 157, 97 }, item = 216 },   -- Flygon (Dragon Claw, Earthquake, Rock Slide, Agility; Dragon Fang)
      } },
    -- the rematch after a snag followed by a lost battle (RAYQUAZA kept, as LQ01-LQ12)
    { id = "skell2", name = "skell_name", model = "pkx_hunter_m_a1", stage = SKY, prize = 14000, lose = "whiteout", ai = AI,
      after = "skell_after",
      mons = {
        { species = 359, level = 68, moves = { 225, 349, 89, 219 }, item = 142 },
        { species = 227, level = 68, moves = { 211, 332, 191, 92 }, item = 200 },
        { species = 397, level = 70, moves = { 337, 53, 89, 349 }, item = 186 },
        { species = 334, level = 69, moves = { 337, 89, 157, 97 }, item = 216 },
      } },
    -- 3.7: a knocked-out RAYQUAZA is wound back into the chains - the rig's TETHER PROGRAM fields it ONCE more, a little higher
    { id = "rigguard", name = "rigguard_name", model = "pkx_agent_m_a1", stage = SKY, prize = 0, lose = "whiteout", ai = AI,
      intro = "rigguard_intro", after = "rigguard_after", beaten = "rigguard_beaten",
      mons = { { species = 406, level = 77, shadow = "sh33" } } },
  },
}
