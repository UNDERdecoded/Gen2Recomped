-- COLOSSEUM+ KYOGRE round 3: "The Drowned Choir"'s trainers (ns "choir"): the Collector's sky crew in the cave behind
-- HOLLOWMERE's north fall, after the founders' SKY CHART (the lead to LQ09). + Shadows CORSOLA (sh112), WHISCASH (sh113),
-- PELIPPER (sh114) - appended to the roster this round, not a Shadow anywhere else. Post-game E5 levels, the disc's
-- trainer AI by reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 183 QUICK CLAW, 198 SCOPE LENS,
-- 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "choir",
  list = {
    -- SKY SCOUT HARL in the spring grotto (sight): + Shadow CORSOLA
    { id = "harl", name = "harl_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "harl_intro", after = "harl_after", beaten = "harl_beaten",
      mons = {
        { species = 222, level = 60, shadow = "sh112" },
        { species = 305, level = 60, moves = { 332, 98, 104, 163 }, item = 183 },  -- Swellow (Aerial Ace, Quick Attack, Double Team, Slash; Quick Claw)
        { species = 178, level = 59, moves = { 94, 248, 109, 113 }, item = 142 },  -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Sitrus)
      } },
    -- SKY SCOUT MIRREN on the north shelf past the drowned causeway (sight): + Shadow WHISCASH
    { id = "mirren", name = "mirren_name", model = "pkx_agent_f_a1", stage = "M1_out_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "mirren_intro", after = "mirren_after", beaten = "mirren_beaten",
      mons = {
        { species = 324, level = 61, shadow = "sh113" },
        { species = 85, level = 60, moves = { 65, 161, 97, 98 }, item = 198 },     -- Dodrio (Drill Peck, Tri Attack, Agility, Quick Attack; Scope Lens)
        { species = 55, level = 60, moves = { 57, 58, 94, 50 }, item = 200 },      -- Golduck (Surf, Ice Beam, Psychic, Disable; Leftovers)
      } },
    -- SKY CREWMAN TOLLY on the choir's west terrace (sight; no Shadow - the crew's lookout)
    { id = "tolly", name = "tolly_name", model = "pkx_agent_m_a3", stage = "M1_out_bf", prize = 5800, lose = "whiteout", ai = AI,
      intro = "tolly_intro", after = "tolly_after", beaten = "tolly_beaten",
      mons = {
        { species = 22, level = 60, moves = { 65, 97, 161, 98 }, item = 141 },     -- Fearow (Drill Peck, Agility, Tri Attack, Quick Attack; Lum)
        { species = 164, level = 60, moves = { 94, 95, 138, 115 }, item = 179 },   -- Noctowl (Psychic, Hypnosis, Dream Eater, Reflect; BrightPowder)
        { species = 169, level = 61, moves = { 332, 242, 109, 92 }, item = 142 },  -- Crobat (Aerial Ace, Crunch, Confuse Ray, Toxic; Sitrus)
      } },
    -- PILOT QUILLON in the founders' chamber (the quest's boss, scripted): + Shadow PELIPPER
    { id = "quillon", double = false, name = "quillon_name", model = "pkx_hunter_f_a2", stage = "D1_labo_B1_bf", prize = 9800, lose = "whiteout", ai = AI,
      after = "quillon_after",
      mons = {
        { species = 310, level = 63, shadow = "sh114" },
        { species = 142, level = 63, moves = { 157, 242, 89, 97 }, item = 141 },   -- Aerodactyl (Rock Slide, Crunch, Earthquake, Agility; Lum)
        { species = 130, level = 63, moves = { 127, 242, 89, 349 }, item = 200 },  -- Gyarados (Waterfall, Crunch, Earthquake, Dragon Dance; Leftovers)
        { species = 178, level = 62, moves = { 94, 332, 109, 248 }, item = 142 },  -- Xatu (Psychic, Aerial Ace, Confuse Ray, Future Sight; Sitrus)
      } },
  },
}
