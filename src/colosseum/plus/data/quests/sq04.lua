-- COLOSSEUM+ round 17: side quest SQ04 "Relay Hut Fuel" (DEL, chapter P2; COLOSSEUM_PLUS.md 4). The SABLE FLATS RELAY HUT's
-- generator ran dry in the storm - the radio is dead. The keeper says the stranded convoy at the drift carries fuel; HALE
-- spares a can once his truck is out. Wes brings it back and fills the generator: the radio crackles on. Reward: a NUGGET
-- (the keeper's pay - "money" in 4; sold at any mart).
return {
  kind = "quest",
  id = "sq04",
  title = "Relay Hut Fuel",
  type = "side",
  chapter = "P2",
  offer = { discFlag = 986 },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 442, z = 9012, label = "sq04.where" },
  flags = { "asked", "can", "done" },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r1", x = 442, z = 9012 } },
    { id = "can", text = "step_can", flag = "can", where = { room = "plus:road_r1", x = 30, z = 2460 } },
    { id = "fill", text = "step_fill", flag = "done", where = { room = "plus:road_r1", x = 442, z = 9012 } },
  },
  scripts = {
    -- the generator by the hut
    generator = function(p)
      p.speaker(nil)
      if p.flag("done") then p.say("gen_running"); return end
      if p.flag("can") then
        p.say("gen_fill")
        p.giveItem(110, 1)
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then p.say("gen_dry"); p.setFlag("asked"); p.setQuest("active"); return end
      p.say("gen_wait")
    end,
    -- the convoy's fuel cans (HALE's truck: only once it is dug out)
    can = function(p)
      if p.flag("can") or not p.flag("asked") then return end
      p.speaker(nil)
      if not p.flag("p2.dug") then p.say("can_buried"); return end
      p.say("can_take"); p.setFlag("can")
    end,
  },
}
