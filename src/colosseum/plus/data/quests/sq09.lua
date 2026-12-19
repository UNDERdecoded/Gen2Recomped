-- COLOSSEUM+ LEGENDS round 8: side quest SQ09 "Lost Purse" (INV, chapter I1; COLOSSEUM_PLUS.md 4). NELL (new character; a
-- disc character row by reference) by the south plaza's west walk lost her purse - a man in a Cipher suit "bumped into"
-- her and was gone out of the gate. It is in DACE's loot sack at his camp (plus:i1_camp). Back to NELL -> POKe COUPONS
-- (plus/legends/LegendEgg's p.giveCoupons: the field state's coupon count, as the disc's own native adds them).
return {
  kind = "quest",
  id = "sq09",
  title = "Lost Purse",
  type = "side",
  chapter = "I1",
  offer = { discFlag = 992 },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -128, z = 254, label = "sq09.where" },
  giver = "nell",
  flags = { "asked", "purse", "done" },
  speakers = { nell = { name = "nell_name", npc = "sq09_nell" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = -128, z = 254 } },
    { id = "purse", text = "step_purse", flag = "purse", where = { room = "plus:i1_camp", x = 60, z = -96 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = -128, z = 254 } },
  },
  scripts = {
    talk_nell = function(p)
      p.speaker("nell")
      if p.flag("done") then p.say("nell_after"); return end
      if not p.flag("asked") then p.say("nell_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("purse") then p.say("nell_wait"); return end
      p.say("nell_thanks")
      if p.giveCoupons(300) then p.speaker(nil); p.say("got_coupons") end
      p.setFlag("done"); p.setQuest("done")
    end,
    -- DACE's loot sack at the camp
    sack = function(p)
      if p.flag("purse") or not p.flag("asked") then return end
      p.speaker(nil)
      if not p.flag("i1.beat_dace") then p.say("sack_guarded"); return end
      p.setFlag("purse")
      p.say("sack_found")
    end,
  },
}
