-- COLOSSEUM+ GROUDON round 2: side quest SQ51 "Heat Shimmer" (INV; chapter E4; COLOSSEUM_PLUS.md 4, 26.5). In three places
-- the cavern's air ripples where it should be still: GROUDON's own heat leaking up old fissures - the creature's PATH, the
-- veins it once warmed the land through. Look into all three (the CINDER RIFT's far bank, the SLUICE GALLERY's west nook,
-- the OBSIDIAN HALL's dead-end nook): the third shows where the veins meet - a CHARCOAL and a MAX POTION left in the
-- old surveyors' cache. Any order; open once LQ04 has started.
local function spot(n)
  return function(p)
    p.speaker(nil)
    if p.flag("s" .. n) then p.say("seen_again"); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active"); p.say("first") end
    p.setFlag("s" .. n)
    p.say("spot" .. n)
    local c = 0
    for i = 1, 3 do if p.flag("s" .. i) then c = c + 1 end end
    if c < 3 then p.say("count", { n = c }); return end
    p.say("path")
    p.giveItem(215, 1)
    p.giveItem(20, 1)
    p.setFlag("done")
    p.setQuest("done")
  end
end
return {
  kind = "quest",
  id = "sq51",
  title = "Heat Shimmer",
  type = "side",
  chapter = "E4",
  offer = { flag = "lq04.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq04_rift", x = 60, z = 214, label = "sq51.where" },
  flags = { "asked", "s1", "s2", "s3", "done" },
  steps = {
    { id = "s1", text = "step_s1", flag = "s1", where = { room = "plus:lq04_rift", x = 60, z = 214 } },
    { id = "s2", text = "step_s2", flag = "s2", where = { room = "plus:lq04_sluices", x = -120, z = 164 } },
    { id = "s3", text = "step_s3", flag = "s3", where = { room = "plus:lq04_glass", x = -152, z = -56 } },
  },
  scripts = { spot1 = spot(1), spot2 = spot(2), spot3 = spot(3) },
}
