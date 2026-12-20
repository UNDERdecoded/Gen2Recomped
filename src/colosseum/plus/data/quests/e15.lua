-- COLOSSEUM+ POSTGAME round 5: chapter E15 "Foreshadow" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E15).
-- Gate: E13 done (the Collector's crawler fallen). A short epilogue at the SALTWIND ISLES lighthouse: KEEPER BRAM writes
-- that a storm far out at sea will not move; his guest NESSA (Gateon Port's radio keeper) has heard the ships that pass
-- it. Wes looks through the LAMP ROOM's telescope (a scene: the storm, a still ship at its foot), and NESSA's radio log
-- speaks of a Shadow "that cannot be opened". Nothing to fight or catch, and no XD event is shown - a hint only.
-- The lighthouse room is KYOGRE's (rooms/saltwind_light.lua, not edited): NESSA, the radio, the telescope, the trigger
-- and the storm's flicker in the seaward window are joined to it at content load (umbral/E15Link).
local GATE = { all = { { credits = true }, { flag = "e13.done" } } }
local function scene(p, shots)
  if not (p.sceneCam and p.lock) then return false end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, on = s.on, frame = s.frame, from = s.from, elev = s.elev, dist = s.dist, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.6); p.wait(0.6) end
    if s.say then p.speaker(s.who); p.say(s.say) end
    for _, ln in ipairs(s.lines or {}) do p.speaker(ln[1]); p.say(ln[2]) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
local STORM = {
  { on = "e15_scope", frame = "medium", from = 200, hold = 0.4, say = "scope_1" },
  { on = "light_window", frame = "close", from = 270, secs = 1.6, hold = 0.2, shake = 0.3, say = "scope_2" },
  { on = "e15_scope", frame = "wide", from = 220, secs = 1.4, hold = 0.2, say = "scope_3" },
}
return {
  kind = "quest",
  id = "e15",
  title = "Foreshadow",
  type = "main",
  chapter = "E15",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_light", x = 36, z = 0, label = "e15.where" },
  giver = "nessa",
  flags = { "asked", "looked", "done" },
  speakers = {
    bram = { name = "bram_name" },
    nessa = { name = "nessa_name", npc = "e15_nessa" },
  },
  mails = { { id = "storm", from = "bram_name", subject = "mail_subject", body = "mail_body", when = GATE } },
  steps = {
    { id = "nessa", text = "step_nessa", flag = "asked", where = { room = "plus:saltwind_light", x = 36, z = 0 } },
    { id = "scope", text = "step_scope", flag = "looked", where = { room = "plus:saltwind_light", x = 36, z = -146 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:saltwind_light", x = 36, z = 0 } },
  },
  scripts = {
    talk_nessa = function(p)
      p.speaker("nessa")
      if p.flag("done") then p.say("nessa_after"); return end
      if not p.flag("asked") then
        p.setFlag("asked"); p.setQuest("active")
        for _, l in ipairs({ "nessa_1", "nessa_2", "nessa_3", "nessa_4" }) do p.say(l) end
        return
      end
      if not p.flag("looked") then p.say("nessa_wait"); return end
      p.say("nessa_back_1")
      p.speaker(nil); p.say("nessa_radio")
      p.speaker("nessa"); p.say("nessa_back_2"); p.say("nessa_back_3"); p.say("nessa_gift")
      p.giveItem(109, 1) -- STAR PIECE (washed up the morning the storm came)
      p.setFlag("done"); p.setQuest("done")
    end,
    scope = function(p)
      p.speaker(nil)
      if not p.flag("asked") or p.flag("done") then p.say(p.flag("done") and "scope_after" or "scope_look"); return end
      if p.flag("looked") then p.say("scope_after"); return end
      if not scene(p, STORM) then p.say("scope_1"); p.say("scope_2"); p.say("scope_3") end
      p.setFlag("looked")
    end,
    radio = function(p) p.speaker(nil); p.say("radio_look") end,
    look_storm = function(p) scene(p, STORM) end,
  },
}
