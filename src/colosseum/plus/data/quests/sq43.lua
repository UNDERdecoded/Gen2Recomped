-- COLOSSEUM+ LEGENDS round 13: side quest SQ43 "Corra's Last Run" (DEL, chapter I8; COLOSSEUM_PLUS.md 4). CORRA (I1's
-- courier) has one last parcel before she hangs up her satchel: the Agate Day-Care's order. Wes takes it from her parcel
-- crate in Phenac to PIP, the Day-Care's runner, in Agate, and back. Reward: an EVERSTONE and the DAY-CARE COURIER LINK
-- (CORRA carries the Day-Care's news to Wes from now on - the flag sq43.link, for the Day-Care's owner to read).
-- (CORRA is I1's NPC; this quest speaks through her parcel crate's trigger and names her as its speaker.)
local OFFER = { discFlag = 1117 }
return {
  kind = "quest",
  id = "sq43",
  title = "Corra's Last Run",
  type = "side",
  chapter = "I8",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = 130, z = 280, label = "sq43.where" },
  giver = "corra",
  flags = { "asked", "delivered", "link", "done" },
  speakers = { corra = { name = "corra_name", npc = "i1_corra" }, pip = { name = "pip_name", npc = "sq43_pip" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = 130, z = 280 } },
    { id = "deliver", text = "step_deliver", flag = "delivered", npc = "sq43_pip", where = { room = "M3_out", x = -80, z = 130 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = 130, z = 280 } },
  },
  scripts = {
    crate = function(p)
      p.speaker("corra")
      if p.flag("done") then p.say("corra_after"); return end
      if p.flag("delivered") then
        p.say("corra_thanks")
        p.giveItem(195, 1) -- EVERSTONE (the disc's row)
        p.setFlag("link"); p.setFlag("done"); p.setQuest("done")
        p.speaker(nil); p.say("link_line")
        return
      end
      if p.flag("asked") then p.say("corra_wait"); return end
      p.say("corra_ask")
      if not p.yesno("corra_will") then p.say("corra_later"); return end
      p.setFlag("asked"); p.setQuest("active")
      p.say("corra_go")
    end,
    talk_pip = function(p)
      p.speaker("pip")
      if p.flag("delivered") then p.say("pip_after"); return end
      if not p.flag("asked") then p.say("pip_idle"); return end
      p.say("pip_take")
      p.setFlag("delivered")
    end,
  },
}
