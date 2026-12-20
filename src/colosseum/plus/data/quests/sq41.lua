-- COLOSSEUM+ LEGENDS round 11: side quest SQ41 "B4 Lights" (RES, chapter I7; COLOSSEUM_PLUS.md 4). OSSIE, a digger from the
-- Under who followed the old siding down looking for scrap, is lost in B4's dark end: three of the siding's lamps are dead
-- (their breakers tripped). Wes resets the three (triggers by the lamps; each one lights its glow and pool); OSSIE, who had
-- a CHINCHOU keeping him company down there with its lights, gives it to Wes in thanks (a gift: party or PC). The plan's
-- "Light CHINCHOU (wild, bonded)" is LIGHT's system (section 7). legends12: the gift IS a Light POKeMON - once the Glow has
-- started (light.unlocked) and it is in the party, legends/LegendField turns it LIGHT (tier 1) through LIGHT's public calls
-- (flag sq41.lit).
local function lamp(n)
  return function(p)
    if p.flag("l" .. n) then p.speaker(nil); p.say("lamp_on"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.setFlag("l" .. n); p.speaker(nil); p.say("lit_l" .. n)
  end
end
return {
  kind = "quest",
  id = "sq41",
  title = "B4 Lights",
  type = "side",
  chapter = "I7",
  offer = { flag = "i7.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i7_b4", x = 90, z = 90, label = "sq41.where" },
  giver = "ossie",
  flags = { "asked", "l1", "l2", "l3", "done", "lit" }, -- (lit: legends12, the CHINCHOU turned LIGHT)
  speakers = { ossie = { name = "ossie_name", npc = "sq41_ossie" } },
  steps = {
    { id = "l1", text = "step_l1", flag = "l1", where = { room = "plus:i7_b4", x = -120, z = 128 } },
    { id = "l2", text = "step_l2", flag = "l2", where = { room = "plus:i7_b4", x = 40, z = 136 } },
    { id = "l3", text = "step_l3", flag = "l3", where = { room = "plus:i7_b4", x = 150, z = 118 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i7_b4", x = 90, z = 90 } },
  },
  scripts = {
    l1 = lamp(1), l2 = lamp(2), l3 = lamp(3),
    talk_ossie = function(p)
      p.speaker("ossie")
      if p.flag("done") then p.say("ossie_after"); return end
      if not (p.flag("l1") and p.flag("l2") and p.flag("l3")) then
        if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
        p.say("ossie_ask"); return
      end
      p.say("ossie_thanks")
      local ok = p.givePokemon(170, 30) -- CHINCHOU (the disc's species row; to the PC when the party is full)
      p.speaker(nil)
      p.say(ok == false and "got_chinchou_pc" or "got_chinchou")
      p.setFlag("done"); p.setQuest("done")
      p.speaker("ossie"); p.say("ossie_bye")
    end,
  },
}
