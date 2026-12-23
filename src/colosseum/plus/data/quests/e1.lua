-- COLOSSEUM+ POSTGAME round 1: chapter E1 "After the Tower" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E1). Short: it wakes
-- the post-game up and hands Wes to E2.
-- Gate: the credits have rolled (the disc's post-game flag, READ ONLY - PlusCond { credits = true }).
-- The beats: (1) SABLE's MAIL arrives (the signals officer who turned informant, I6; a stranger's voice if I6 was never
-- played - his lines never assume it); (2) at the OUTSKIRT STAND, where it all started, the diner's RADIO tells Orre
-- that Cipher has fallen, and RUI hears the part the radio leaves out; (3) SABLE himself, by the Stand's old fuel tanks:
-- the survivors call themselves the RECOVERY SQUAD, BRASK (I3) leads them, and they are collecting every Shadow POKeMON
-- Wes missed. His count is the real one (plus/postgame/Recovery through p.pgMissing). Five ULTRA BALLS "for the ones
-- you will have to snag twice". E1 DONE -> E2 RECOVERY SQUAD opens with the same man (quests/e2.lua).
-- Side: SQ44 (not built this round).
local OFFER = { credits = true }
-- postgame2 (the user's cutscene rule, 2026-12-18): a short field scene in the game's style - the scene lock, letterbox
-- bars, the scene camera (plus/space/SpaceScene: p.sceneCam / p.sceneEnd) along `shots`, the "!" over a person, lines;
-- once per `flag` (none can be replayed, so no skip; SpaceScene lets the camera go by itself if the script ends early).
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if flag then
    if p.flag(flag) then return false end
    p.setFlag(flag)
  end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.8); p.wait(0.8) end
    if s.walk then p.walk(s.walk[1], s.walk[2], s.walk[3]) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
return {
  kind = "quest",
  id = "e1",
  title = "After the Tower",
  type = "main",
  chapter = "E1",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S1_out", x = 150, z = 44, label = "e1.where" },
  giver = "sable",
  flags = { "radio", "met", "done", "scene_radio", "scene_sable" },
  speakers = {
    sable = { name = "sable_name", npc = "e1_sable" },
    rui = { name = "rui_name" },
  },
  mails = {
    { id = "tower", from = "sable_name", subject = "mail_tower_subject", body = "mail_tower_body", when = OFFER },
    -- postgame8: E1's reward line "the Day-Care's second pen" (3.5): DELLA writes once E1 is done - the pen itself opens by
    -- light/LightQuests.secondPen (SQ25 early, I5, or the post-game); a save that fenced it through SQ25 reads her thanks
    { id = "pen", from = "della_name", subject = "mail_pen_subject", body = "mail_pen_body", when = { flag = "e1.done" } },
  },
  steps = {
    { id = "radio", text = "step_radio", flag = "radio", where = { room = "S1_out", x = 150, z = 44 } },
    { id = "meet", text = "step_meet", flag = "done", where = { room = "S1_out", x = 150, z = 44 } },
  },
  scripts = {
    -- walking up to the Stand's diner: the radio (once)
    radio = function(p)
      if p.flag("radio") then return end
      p.setQuest("active")
      p.setFlag("radio")
      scene(p, "scene_radio", { { eye = { 20, 46, 120 }, at = { 50, 14, 30 }, hold = 0.6 } }) -- postgame2: the diner on the radio's first words
      p.speaker(nil); p.say("radio_news")
      p.speaker("rui"); p.say("rui_radio")
    end,
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("done") then p.say("sable_after"); return end
      if not p.flag("radio") then p.setFlag("radio"); p.setQuest("active") end
      -- postgame2: SABLE by the old fuel tanks, first sight (the "!" over him, the tanks behind)
      scene(p, "scene_sable", { { eye = { 100, 40, 110 }, at = { 150, 14, 44 }, hold = 0.4 }, { eye = { 120, 30, 80 }, at = { 152, 16, 44 }, secs = 1.4, hold = 0.2, alert = "e1_sable" } })
      p.speaker("sable"); p.say("sable_intro")
      local n, names = p.pgMissing()
      if n > 0 then p.say("sable_count", { n = n, names = names }) else p.say("sable_count_none") end
      p.say("sable_brask")
      p.speaker("rui"); p.say("rui_sable")
      p.speaker("sable"); p.say("sable_gift")
      p.giveItem(2, 5) -- ULTRA BALL x5 (the disc's row)
      p.setFlag("met")
      p.setFlag("done"); p.setQuest("done")
      p.say("sable_next")
    end,
  },
}
