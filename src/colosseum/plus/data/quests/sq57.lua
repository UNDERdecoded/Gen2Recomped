-- COLOSSEUM+ LIGHT round 2: side quest SQ57 "First Light" (NPC, chapter I4 -> post-game; COLOSSEUM_PLUS.md 4 / 7). A long-
-- running quest that SEFA's lesson at the RELIC CIRCLE begins (it turns ACTIVE with i4.done: plus/light/LightField): guide
-- the first POKeMON toward the Light. A RIBBON (member.ribbons + 1, the Light record's `rib`) and Glow for the party when the
-- save's first POKeMON turns LIGHT, another at RADIANT, a third at IRIDESCENT (LIGHT r2, the user's 4th tier). The flags are
-- set by LightField.ribbon at each tier-up moment (no script needed; the journal lists the steps).
return {
  kind = "quest",
  id = "sq57",
  title = "First Light",
  type = "side",
  chapter = "I4",
  offer = { flag = "i4.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:relic_circle", x = 40, z = 40, label = "sq57.where" },
  flags = { "ribbon1", "ribbon2", "ribbon3" },
  steps = {
    { id = "light", text = "step_light", flag = "ribbon1" },
    { id = "radiant", text = "step_radiant", flag = "ribbon2" },
    { id = "iridescent", text = "step_iridescent", flag = "ribbon3" },
  },
  scripts = {},
}
