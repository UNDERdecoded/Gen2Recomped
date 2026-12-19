-- COLOSSEUM+ LEGENDS round 6: side quest SQ16 "Pipe Dreams" (RES, chapter I2; COLOSSEUM_PLUS.md 4). Found, not given:
-- in the Waterworks tunnels' west bore a LOTAD (its disc model by reference, legends/LegendField legendShow) is stuck in a
-- drain mouth, a fallen crate pinning the drain's cover. A FIGHTING-type POKeMON shifts the crate (the TYPE PUZZLE kit's
-- `heavy_crate`; the ORRE RANGERS' loan POKeMON otherwise); the LOTAD hops out and joins Wes.
return {
  kind = "quest",
  id = "sq16",
  title = "Pipe Dreams",
  type = "side",
  chapter = "I2",
  offer = { flag = "i2.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i2_tunnels", x = -140, z = 50, label = "sq16.where" },
  flags = { "found", "crate", "freed" },
  steps = {
    { id = "found", text = "step_found", flag = "found", where = { room = "plus:i2_tunnels", x = -140, z = 50 } },
    { id = "crate", text = "step_crate", flag = "crate", where = { room = "plus:i2_tunnels", x = -148, z = 40 } },
    { id = "freed", text = "step_freed", flag = "freed", where = { room = "plus:i2_tunnels", x = -150, z = 60 } },
  },
  typePuzzles = {
    { id = "drain_crate", wired = true, obstacle = "sq16_crate", type = "FIGHTING", room = "plus:i2_tunnels", at = "the crate on the drain",
      what = "a FIGHTING-type POKeMON shifts the fallen crate off the drain's cover", alt = "the loan POKeMON" },
  },
  scripts = {
    find = function(p)
      if p.flag("found") then return end
      p.setFlag("found"); p.setQuest("active")
      p.speaker(nil); p.say("found")
    end,
    free = function(p)
      if p.flag("freed") then return end
      p.speaker(nil)
      p.say("free")
      local got = p.givePokemon(295, 22) -- LOTAD (the disc's species row); six along: the PC
      if got then
        p.setFlag("freed"); p.setQuest("done")
        p.say(got == "pc" and "joined_pc" or "joined")
      else
        p.say("full")
      end
    end,
  },
}
