-- COLOSSEUM+ RAYQUAZA round 2: the trainers of chapter E6 HIGHMESA "The Elders' Trials" (COLOSSEUM_PLUS.md 3.5 E6, 31.6) -
-- new characters: ELDER HALDIS (the TRIAL OF THE GALE, a double battle; lose = continue - the trial is retried), the
-- windrider SOLA (optional), and three of SKELL's SKY CREW on the plateau. Post-game E6 levels (10.4: E6-E9 62-72), the
-- disc's trainer AI by reference (ai = 8, as LQ09). Battle floors by reference: the valley's (D2_valley_1_bf) on the
-- plateau, the cave's in the SINGING CAVE (D2_cloud_1_bf is the Spire's; the cave uses the valley floor too).
-- + Shadows (10.6, appended after the last row): sh127 FARFETCH'D (PIP), sh128 JUMPLUFF (RENK), sh129 NINJASK (NELL) - none a
-- Shadow anywhere else (roster / legendaries / starters / the disc's 48 checked: kit rayquaza2 lua2/cand.lua).
-- Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 183 QUICK CLAW, 200 LEFTOVERS, 201 DRAGON SCALE, 210 SHARP BEAK.
local AI = 8
local VALLEY = "D2_valley_1_bf"
return {
  kind = "trainers",
  ns = "e6",
  list = {
    -- the crew's spotter on the way to the GALE RING (sight): + Shadow FARFETCH'D (the camp lookout's, taken DARK)
    { id = "pip", name = "pip_name", model = "pkx_agent_m_a2", stage = VALLEY, prize = 6000, lose = "whiteout", ai = AI,
      intro = "pip_intro", after = "pip_after", beaten = "pip_beaten",
      mons = {
        { species = 83, level = 62, shadow = "sh127" },
        { species = 22, level = 61, moves = { 65, 97, 161, 98 }, item = 210 },     -- Fearow (Drill Peck, Agility, Tri Attack, Quick Attack; Sharp Beak)
        { species = 164, level = 61, moves = { 94, 95, 138, 115 }, item = 141 },   -- Noctowl (Psychic, Hypnosis, Dream Eater, Reflect; Lum)
      } },
    -- the crew's raider at the herd's grove (sight): + Shadow JUMPLUFF (HERDER CORRA's, taken DARK)
    { id = "renk", name = "renk_name", model = "pkx_agent_m_a3", stage = VALLEY, prize = 6400, lose = "whiteout", ai = AI,
      intro = "renk_intro", after = "renk_after", beaten = "renk_beaten",
      mons = {
        { species = 189, level = 63, shadow = "sh128" },
        { species = 142, level = 62, moves = { 157, 242, 89, 97 }, item = 141 },   -- Aerodactyl (Rock Slide, Crunch, Earthquake, Agility; Lum)
        { species = 178, level = 62, moves = { 94, 332, 109, 113 }, item = 179 },  -- Xatu (Psychic, Aerial Ace, Confuse Ray, Light Screen; BrightPowder)
      } },
    -- the windrider (talk; optional)
    { id = "sola", name = "sola_name", model = "pkx_hunter_f_a2", stage = VALLEY, prize = 5600, lose = "continue", ai = AI,
      mons = {
        { species = 359, level = 62, moves = { 225, 349, 89, 219 }, item = 142 },  -- Altaria (DragonBreath, Dragon Dance, Earthquake, Safeguard; Sitrus)
        { species = 305, level = 62, moves = { 332, 98, 163, 104 }, item = 183 },  -- Swellow (Aerial Ace, Quick Attack, Slash, Double Team; Quick Claw)
      } },
    -- THE TRIAL OF THE GALE: ELDER HALDIS, two at once (the storm)
    { id = "haldis", name = "haldis_name", model = "pkx_jiji_a_a1", stage = VALLEY, prize = 9800, lose = "continue", double = true, ai = AI,
      mons = {
        { species = 359, level = 67, moves = { 225, 349, 89, 219 }, item = 142 },  -- Altaria (DragonBreath, Dragon Dance, Earthquake, Safeguard; Sitrus)
        { species = 227, level = 67, moves = { 211, 332, 191, 92 }, item = 200 },  -- Skarmory (Steel Wing, Aerial Ace, Spikes, Toxic; Leftovers)
        { species = 369, level = 66, moves = { 75, 332, 241, 235 }, item = 142 },  -- Tropius (Razor Leaf, Aerial Ace, Sunny Day, Synthesis; Sitrus)
        { species = 310, level = 66, moves = { 57, 58, 17, 182 }, item = 200 },    -- Pelipper (Surf, Ice Beam, Wing Attack, Protect; Leftovers)
        { species = 178, level = 67, moves = { 94, 332, 109, 113 }, item = 179 },  -- Xatu (Psychic, Aerial Ace, Confuse Ray, Light Screen; BrightPowder)
        { species = 305, level = 68, moves = { 332, 98, 163, 104 }, item = 210 },  -- Swellow (Aerial Ace, Quick Attack, Slash, Double Team; Sharp Beak)
      } },
    -- the crew's digger surveying the SINGING CAVE (sight): + Shadow NINJASK
    { id = "nell", name = "nell_name", model = "pkx_agent_f_a1", stage = VALLEY, prize = 6600, lose = "whiteout", ai = AI,
      intro = "nell_intro", after = "nell_after", beaten = "nell_beaten",
      mons = {
        { species = 302, level = 64, shadow = "sh129" },
        { species = 28, level = 63, moves = { 89, 163, 157, 14 }, item = 183 },    -- Sandslash (Earthquake, Slash, Rock Slide, Swords Dance; Quick Claw)
        { species = 319, level = 63, moves = { 94, 89, 157, 113 }, item = 142 },   -- Claydol (Psychic, Earthquake, Rock Slide, Light Screen; Sitrus)
      } },
  },
}
