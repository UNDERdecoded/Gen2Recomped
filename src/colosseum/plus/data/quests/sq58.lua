-- COLOSSEUM+ LEGENDS round 17: side quest SQ58 "The Caretakers' Request" (PUR, chapter E10 - the GREEN AGE; COLOSSEUM_PLUS.md
-- 3.6 / 4). Once the stone stands on the north rise, KIO asks Wes to find the great VENUSAUR's one surviving little one: the
-- caretakers have seen a small green back in the river reeds, but it runs from everyone. In the reeds (plus:e10_valley) the
-- BULBASAUR lets Wes near - Wes's lead goes first, gently. It follows him to the stone, and at the FIRST PURIFICATION (e10's
-- ritual) it stands beside its parent while the light opens the great heart. Afterwards it chooses to come with Wes: the
-- era bond (3.6 "era POKeMON that chose to come"; CELEBI lets only willing POKeMON pass).
return {
  kind = "quest",
  id = "sq58",
  title = "The Caretakers' Request",
  type = "side",
  chapter = "E10",
  offer = { flag = "e10.stone" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e10_valley", x = 152, z = -26, label = "sq58.where" },
  giver = "kio",
  flags = { "asked", "found", "done" },
  speakers = { kio = { name = "kio_name", npc = "e10_kio" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e10_valley", x = 152, z = -26 }, npc = "e10_kio" },
    { id = "found", text = "step_found", flag = "found", where = { room = "plus:e10_valley", x = -146, z = -44 } },
    { id = "stone", text = "step_stone", flag = "done", where = { room = "plus:e10_valley", x = 40, z = -226 } },
  },
  scripts = {
    talk_kio = function(p)
      p.speaker("kio")
      if p.flag("done") then p.say("kio_done"); return end
      if p.flag("e10.purified") then
        p.say("kio_bond")
        p.speaker(nil)
        p.say("bond_choose")
        local got = p.givePokemon(1, 50) -- BULBASAUR (the disc's species row): the little one chooses to come
        if not got then p.say("bond_full"); return end
        if got == "pc" then p.say("bond_pc") end
        p.setFlag("done"); p.setQuest("done")
        p.say("bond_after")
        return
      end
      if not p.flag("asked") then
        if not p.flag("e10.stone") then p.speaker(nil); p.say("kio_early"); return end
        p.say("kio_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("found") then p.say("kio_found"); return end
      p.say("kio_wait")
    end,
    reeds = function(p)
      p.speaker(nil)
      if p.flag("found") then p.say("reeds_empty"); return end
      p.say("reeds_look")
      local name = p.lightLeadName and p.lightLeadName() or "Your POKeMON"
      if not p.yesno("reeds_ask", { mon = name }) then p.say("reeds_wait"); return end
      p.setFlag("found")
      if p.scenePlay then
        p.scenePlay(nil, {
          { on = "sq58_reed1", frame = "medium", from = 10, elev = 12, say = "reeds_found" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_little", who = "rui" },
        })
      else p.say("reeds_found") end
      p.say("reeds_follow")
    end,
  },
}
