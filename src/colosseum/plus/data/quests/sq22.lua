-- COLOSSEUM+ LEGENDS round 26: side quest SQ22 "Alley Rumble" (TRN, chapter I3; COLOSSEUM_PLUS.md 4 - Pyrite alleys, reward
-- "money, Black Belt"). OLD MOLL keeps a stall in Pyrite's SCRAP MARKET (plus:pyrite_market); THE RUMBLE, a back-alley gang,
-- shakes the stallholders down from the alleys behind the market. Once I3 is under way (i3.asked) she asks Wes to go through
-- the rock passage in the market's north wall and settle it:
--   PYRITE'S BACK ALLEYS (plus:sq22_alleys): CRASH, VIX, BRICK and LUGG in the lanes (sight trainers), the RUMBLE's BARRICADE
--   (TYPE PUZZLE: FIGHTING - the loan MACHOP otherwise), KNUCKLES KADE in the RUMBLE COURT -> back to MOLL: the BLACK BELT KADE
--   took off her nephew and a NUGGET from the stallholders' tin (the "money"); the trainers' prize money on the way.
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
return {
  kind = "quest",
  id = "sq22",
  title = "Alley Rumble",
  type = "side",
  chapter = "I3",
  offer = { flag = "i3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:pyrite_market", x = 30, z = -72, label = "sq22.where" },
  giver = "moll",
  flags = { "asked", "seen", "court", "barricade", "done" },
  speakers = { moll = { name = "moll_name", npc = "sq22_moll" }, kade = { name = "kade_name", npc = "sq22_kade" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:pyrite_market", x = 30, z = -72 } },
    { id = "rumble", text = "step_rumble", flag = "beat_kade", where = { room = "plus:sq22_alleys", x = 90, z = -136 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:pyrite_market", x = 30, z = -72 } },
  },
  scripts = {
    talk_moll = function(p)
      p.speaker("moll")
      if p.flag("done") then p.say("moll_after"); return end
      if not p.flag("asked") then
        p.say("moll_1"); p.say("moll_2"); p.say("moll_3")
        p.setFlag("asked"); p.setQuest("active"); return
      end
      if not p.flag("beat_kade") then p.say("moll_wait"); return end
      p.say("moll_thanks_1"); p.say("moll_thanks_2")
      p.giveItem(207, 1) -- BLACK BELT (the disc's row)
      p.giveItem(110, 1) -- NUGGET (the disc's row): the stallholders' tin
      p.speaker(nil); p.say("got_rewards")
      p.speaker("moll"); p.say("moll_thanks_3")
      p.setFlag("done"); p.setQuest("done")
    end,
    door_closed = function(p, arg)
      p.speaker(nil)
      if p.flag("asked") then return end
      p.say("door_card")
    end,
    alleys_in = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = { "sq22_shanty_sw", "sq22_shanty_se" }, frame = "wide", from = 0, elev = 40, secs = 1.6, say = "alleys_1" },
        { on = "sq22_crash", frame = "medium", from = 0, elev = 18, secs = 1.4, say = "alleys_2" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_alleys", who = "rui" },
      }, { title = "sq22.scene_alleys" })
    end,
    court_in = function(p)
      if p.flag("court") then return end
      p.setFlag("court")
      scene(p, nil, {
        { on = { "sq22_fire", "sq22_throne" }, frame = "wide", from = 0, elev = 30, secs = 1.6, say = "court_1" },
        { on = "sq22_kade", frame = "medium", from = 0, elev = 16, secs = 1.6, say = "court_2", who = "kade" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_court", who = "rui" },
      }, { title = "sq22.scene_court" })
    end,
  },
}