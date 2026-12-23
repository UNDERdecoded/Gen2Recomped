-- COLOSSEUM+ RAILBIKE round 1: R2's DIRT TRACK yard (BikeTune.GAPS r2_track) - a second road's additions need their own quest
-- file (legends/LegendKeys roadAdds: one road room each). Not a tracked quest (no offer): the crate's A trigger and the sign
-- by the gate; the KICKER SPRINGS (JUMP LV 2) are quest bike's (its step counts them). Lines: text/en/bike.lua (ns bike).
return {
  kind = "quest",
  id = "bike2",
  title = "R2 Dirt Track",
  placeholder = true,
  flags = { "yard2" },
  roadAdds = {
    room = "plus:road_r2",
    triggers = {
      { id = "bike_yard2_crate", x = -1077, y = -1000, z = 3500, w = 12, d = 12, h = 3000, script = "bike2.yard2_crate", uxHint = "item", when = { flag = "bike2.yard2", is = false } },
    },
    obstacles = {
      { id = "bike_yard2_sign", kind = "sign", x = -660, y = 0, z = 3450, f = 270, look = "bike.yard_sign", piece = "original3.signpost_old", _legendSign = "bike2" },
    },
  },
  scripts = {
    yard2_crate = function(p)
      if p.flag("yard2") then p.say("bike.yard_empty"); return end
      p.speaker(nil)
      p.say("bike.yard_crate")
      p.setFlag("yard2")
      p.bikeGive("kicker_springs")
    end,
  },
}
