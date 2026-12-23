-- COLOSSEUM+ SUMMON round 2 (2026-12-22): the ROADSIDE ALTARS' script (plus/summon, COLOSSEUM_PLUS.md 45.12). The altars and
-- their A-only triggers are added to R1-R3 at run time (SummonField.addAltars, from SummonData.ALTARS: no road file edited);
-- A at one runs this, which hands over to the summoning signal's own script (p.summonAltar).
return {
  kind = "quest",
  id = "summon",
  title = "The Summoning Signal",
  flags = { "altar_seen" },
  scripts = {
    altar = function(p, arg)
      if p.summonAltar then p.summonAltar(arg) end
    end,
  },
}
