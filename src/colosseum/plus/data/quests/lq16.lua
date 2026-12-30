-- COLOSSEUM+ POSTGAME round 4: LQ16 "Ashes on the Summit" - SHADOW HO-OH (COLOSSEUM_PLUS.md 8 LQ16, 3.5 E12, 9 #23;
-- the user's D-DEX1, 2026-12-16). VANILLA saves keep the disc's Ho-Oh gift exactly as it is - nothing here runs there.
-- In a + save the gift's moment (every one of the disc's 48 Shadows purified: the disc script's gift of HO-OH, native 217
-- gift row = species 250) does NOT hand HO-OH over: umbral/E12Link answers it by setting `lq16.moment` - the summit's
-- rainbow has drawn the Collector's crew first. Gate: the credits + `lq16.moment`.
-- The summit (E12's three rooms): the crew's DIGGERS on the trail and the ridge (sight; plain teams), the tournament
-- masters holding the crown's stair behind Wes (the scene), CINDER on the crown with HO-OH under a brand of chains -
-- Shadow HO-OH Lv 72 (sh41) + HOUNDOOM / CAMERUPT / NINETALES / MAGMAR. Snagged: LQ16 DONE; knocked out: the 3.7 rule
-- re-clamps it - CINDER fields it again (a legend's row stays in its holder's team); snagged and then lost: `cinder2`, his team without it (as LQ04's kessit2). Purify: a normal heart, a very large
-- gauge (8).
local GATE = { all = { { credits = true }, { flag = "lq16.moment" } } }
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
local REVEAL = {
  -- cpcanim5: nothing in the room is called lq16_hooh, so "its wings pinned" was said over Wes: HO-OH's own place (e12_crown's legendShow)
  { on = { x = 0, y = 58, z = -220, r = 30, id = "lq16_hooh" }, frame = "medium", from = 0, hold = 0.6, say = "reveal_1" },
  { on = { "lq16_cinder", { x = 0, y = 70, z = -220, r = 44, id = "lq16_hooh" } }, frame = "two", from = 25, secs = 1.8, hold = 0.3, lines = { { "cinder", "cinder_1" } } },
  { on = { "e12_master_w", "e12_master_e" }, frame = "medium", from = 160, secs = 1.6, hold = 0.3, lines = { { "master", "masters_hold" } } },
}
return {
  kind = "quest",
  id = "lq16",
  title = "Ashes on the Summit",
  type = "main",
  chapter = "E12",
  legend = "LQ16",
  -- kyogre14: the KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the CROWN STAIR KEY from lq16k opens the crown stair
  -- while the crew holds the summit (e12_ridge's `to_crown` reads the same flags); a save already on the crown keeps access
  legendKey = { item = "crown_key", row = 0x7E40, quest = "lq16k", keep = { "lq16.seen", "lq16.beat_cinder", "lq16.done" }, locks = {} },
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e12_crown", x = 0, z = -150, label = "lq16.where" },
  giver = "rui",
  flags = { "moment", "asked", "seen", "beat_cinder", "snagged", "done", "retry" },
  speakers = {
    rui = { name = "rui_name" },
    cinder = { name = "cinder_name", npc = "lq16_cinder" },
    master = { name = "master_name", npc = "e12_master_w" },
  },
  mails = { { id = "rainbow", from = "rui_name", subject = "mail_subject", body = "mail_body", when = GATE } },
  steps = {
    { id = "climb", text = "step_climb", flag = "seen", where = { room = "plus:e12_crown", x = 0, z = -150 } },
    { id = "cinder", text = "step_cinder", flag = "done", where = { room = "plus:e12_crown", x = 0, z = -190 } },
  },
  scripts = {
    -- the crown, first sight while the crew holds HO-OH
    crown = function(p)
      if p.flag("seen") or p.flag("done") then return end
      p.setFlag("seen"); p.setFlag("asked"); p.setQuest("active")
      if not scene(p, REVEAL) then p.speaker(nil); p.say("reveal_1"); p.speaker("cinder"); p.say("cinder_1"); p.speaker("master"); p.say("masters_hold") end
    end,
    talk_cinder = function(p)
      p.speaker("cinder")
      if p.flag("done") then p.say("cinder_gone"); return end
      p.say(p.flag("retry") and "cinder_again" or "cinder_intro")
      if p.flag("shadow.snag_sh41") then p.setFlag("snagged") end
      local ref = p.flag("snagged") and "cinder2" or "cinder" -- (snagged, then a lost battle: his team without HO-OH, as LQ04's kessit2)
      local r = p.trainer(ref)
      if p.flag("shadow.snag_sh41") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_cinder")
      if not p.flag("snagged") then
        -- knocked out: the crew's brand re-clamps it (3.7) - once more
        p.setFlag("retry")
        p.speaker("cinder"); p.say("cinder_reclamp")
        return
      end
      p.speaker("cinder"); p.say("cinder_beaten")
      scene(p, { { on = "lq16_cinder", frame = "medium", from = 30, hold = 0.4, say = "cinder_flees", who = "cinder" },
        { eye = { 0, 220, 200 }, at = { 0, 90, -200 }, secs = 2.0, hold = 0.4, lines = { { nil, "rainbow_clears" }, { "rui", "rui_end" } } } })
      p.giveItem(19, 2) -- FULL RESTORE x2
      p.setFlag("done"); p.setQuest("done")
    end,
    look_reveal = function(p) scene(p, REVEAL) end,
  },
}
