-- COLOSSEUM+ KYOGRE round 1: side quest SQ65 "Word to the Shrine" (DEL / NPC; chapter E5; COLOSSEUM_PLUS.md 4, LQ05 as
-- built). FERRYMAN TOLL rows the mere; his daughter MAREN went up to the TIDE SHRINE as an acolyte the spring the divers
-- came, and they have not spoken since - he blames the shrine for not stopping them, she blames him for selling them fish.
-- He asks Wes to take up his net-mender's whistle (her mother's) with no message; she sends down a line of the tide-song;
-- he hears it. TOLL -> MAREN -> TOLL. Reward: PP UP; afterwards the two stand together on the quay at the shrine's springs.
return {
  kind = "quest",
  id = "sq65",
  title = "Word to the Shrine",
  type = "side",
  chapter = "E5",
  offer = { flag = "lq05.mere" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:hollowmere", x = 70, z = 84, label = "sq65.where" },
  giver = "toll",
  flags = { "asked", "given", "done" },
  speakers = { toll = { name = "toll_name", npc = "sq65_toll" }, maren = { name = "maren_name", npc = "sq65_maren" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:hollowmere", x = 70, z = 84 } },
    { id = "maren", text = "step_maren", flag = "given", where = { room = "plus:hollowmere", x = 96, z = -260 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:hollowmere", x = 70, z = 84 } },
  },
  scripts = {
    talk_toll = function(p)
      p.speaker("toll")
      if p.flag("done") then p.say("toll_after"); return end
      if not p.flag("asked") then p.say("toll_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("given") then p.say("toll_wait"); return end
      p.say("toll_hears")
      p.giveItem(69, 1)
      p.setFlag("done")
      p.setQuest("done")
    end,
    talk_maren = function(p)
      p.speaker("maren")
      if p.flag("done") then p.say("maren_after"); return end
      if not p.flag("asked") then p.say("maren_idle"); return end
      if not p.flag("given") then p.say("maren_whistle"); p.setFlag("given"); return end
      p.say("maren_wait")
    end,
  },
}
