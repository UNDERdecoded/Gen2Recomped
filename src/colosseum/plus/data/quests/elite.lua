-- COLOSSEUM+ LEGENDS round 29: THE REALGAM ELITE (post-game; COLOSSEUM_PLUS.md 19.42k): ELITE HOST REGAN on Realgam's plaza (overlays/
-- D4_out_elite.lua) - four ELITES in a row (doubles, Lv 72-76, the party rested before each), their teams rotating by the day of the
-- week (trainers/elite.lua e<n>_<slot>; PlusBattle.daySlot), once a day. A loss sends Wes back to the host (never a whiteout).
-- The first clear: the CHOICE BAND and the quest done (elite.champion); every daily clear: two RARE CANDY.
local ELITES = { "e1", "e2", "e3", "e4" }
return {
  kind = "quest",
  id = "elite",
  title = "The Realgam Elite",
  type = "side",
  chapter = "E12",
  ELITES = ELITES,
  offer = { credits = true },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D4_out", x = -10, z = 152, label = "elite.where" },
  giver = "regan",
  flags = { "asked", "champion", "done" },
  speakers = { regan = { name = "regan_name", npc = "elite_regan" } },
  steps = { { id = "clear", text = "step_clear", flag = "champion", where = { room = "D4_out", x = -10, z = 152 } } },
  scripts = {
    talk_regan = function(p)
      p.speaker("regan")
      if not p.flag("asked") then p.say("regan_1"); p.say("regan_2"); p.setFlag("asked"); p.setQuest("active") end
      if p.var("day") == (p.today and p.today()) then p.say("regan_tomorrow"); return end
      local slot = p.btDaySlot and p.btDaySlot() or 1
      p.say("regan_today_" .. slot)
      if not p.yesno("regan_ask") then p.say("regan_later"); return end
      for i, e in ipairs(ELITES) do
        p.heal()
        p.speaker("regan"); p.say("regan_next", { n = i })
        local r = p.trainer(e .. "_" .. slot)
        if r ~= "won" then p.speaker("regan"); p.say("regan_fell", { n = i }); return end
      end
      p.setVar("day", p.today and p.today() or "")
      p.speaker("regan")
      if not p.flag("champion") then
        p.say("regan_first")
        p.giveItem(186, 1) -- CHOICE BAND (the disc's row)
        p.setFlag("champion"); p.setFlag("done"); p.setQuest("done")
      else
        p.say("regan_again")
      end
      p.giveItem(68, 2) -- RARE CANDY x2
      p.speaker(nil); p.say("got_candy")
    end,
  },
}