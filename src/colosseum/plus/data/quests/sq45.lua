-- COLOSSEUM+ POSTGAME round 2: SQ45 "Tournament Ladder" (side, E2 / E12; COLOSSEUM_PLUS.md 4). Realgam's LADDER CLERK runs a
-- three-rung ladder for trainers back from the cells: three battles in a row (a rest before each), a prize at the top.
-- A lost rung only sends Wes back to the bottom (never a soft-lock). (E12's Nine Tournament Masters build on it later.)
local RUNGS = { "rung1", "rung2", "rung3" }
return {
  kind = "quest",
  id = "sq45",
  title = "Tournament Ladder",
  type = "side",
  chapter = "E2",
  offer = { flag = "e2.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D4_out", x = -50, z = 140, label = "sq45.where" },
  giver = "clerk",
  flags = { "asked", "beat_rung1", "beat_rung2", "beat_rung3", "done" },
  speakers = { clerk = { name = "clerk_name", npc = "sq45_clerk" } },
  steps = {
    { id = "ladder", text = "step_ladder", flag = "done", where = { room = "D4_out", x = -50, z = 140 } },
  },
  scripts = {
    talk_clerk = function(p)
      p.speaker("clerk")
      if p.flag("done") then p.say("clerk_after"); return end
      if not p.flag("asked") then p.say("clerk_intro"); p.setFlag("asked"); p.setQuest("active") end
      if not p.yesno("clerk_yesno") then p.say("clerk_no"); return end
      for i, id in ipairs(RUNGS) do
        if not p.flag("beat_" .. id) then
          p.heal()
          p.say("rung_" .. i)
          local r = p.trainer(id)
          if r ~= "won" then
            for _, id2 in ipairs(RUNGS) do p.setFlag("beat_" .. id2, false) end
            p.speaker("clerk"); p.say("clerk_fell")
            return
          end
          p.setFlag("beat_" .. id)
          p.speaker("clerk")
        end
      end
      p.say("clerk_top")
      p.giveItem(68, 1) -- RARE CANDY
      p.giveItem(69, 1) -- PP UP
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
