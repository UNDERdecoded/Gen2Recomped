-- COLOSSEUM+ RAYQUAZA round 1: the trainer of LQ09's key quest "The Sky Chart" (new character: the Collector's sky crew's
-- trail watcher at the HIGHMESA TRAIL's mouth). Post-game E6 levels (10.4: E6-E9 Shadows 62-72). The Cipher Lab mesa's own
-- battle floor is the desert's (D2_out_bf, by reference). The + Shadow: sh115 PIDGEOT (10.6, appended).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 210 SHARP BEAK.
return {
  kind = "trainers",
  ns = "lq09k",
  list = {
    { id = "vey", name = "vey_name", model = "pkx_agent_m_a2", stage = "D2_out_bf", prize = 6000, lose = "whiteout", ai = 8,
      intro = "vey_intro", after = "vey_after", beaten = "vey_beaten",
      mons = {
        { species = 18, level = 62, shadow = "sh115" },
        { species = 305, level = 61, moves = { 332, 98, 163, 104 }, item = 210 },  -- Swellow (Aerial Ace, Quick Attack, Slash, Double Team; Sharp Beak)
        { species = 22, level = 61, moves = { 65, 97, 161, 98 }, item = 183 },     -- Fearow (Drill Peck, Agility, Tri Attack, Quick Attack; Quick Claw)
      } },
  },
}
