-- COLOSSEUM+ GROUDON round 1: the trainer of LQ04's key quest "The Furnace Key" (new character of Dr. KESSIT's crew - the
-- Cipher remnant, the Collector's people). Post-game E4 levels (10.4: E4 Shadows 56-65). The INNER VOLCANO's battles stand
-- on Mt. Battle's own magma-cavern battle floor (D2_magma_1_bf, by reference). Species by the disc's index (Gen 1-2 = their
-- dex numbers). The + Shadow: sh89 MAGMAR (10.6, appended). Item rows: 142 SITRUS, 200 LEFTOVERS, 215 CHARCOAL.
return {
  kind = "trainers",
  ns = "lq04k",
  list = {
    { id = "cindra", name = "cindra_name", model = "pkx_agent_f_a1", stage = "D2_magma_1_bf", prize = 4800, lose = "whiteout", ai = 8,
      intro = "cindra_intro", after = "cindra_after", beaten = "cindra_beaten",
      mons = {
        { species = 126, level = 58, shadow = "sh89" },
        { species = 229, level = 59, moves = { 53, 242, 261, 46 }, item = 215 },   -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Roar; Charcoal)
        { species = 76, level = 58, moves = { 89, 157, 153, 334 }, item = 142 },   -- Golem (Earthquake, Rock Slide, Explosion, Iron Defense; Sitrus)
      } },
  },
}
