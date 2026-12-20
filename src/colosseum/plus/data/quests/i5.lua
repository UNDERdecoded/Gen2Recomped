-- COLOSSEUM+ LEGENDS round 9: chapter I5 "Valley Echoes" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I5, 4 SQ30-SQ33, 9 #8).
-- Gate: DAKIM beaten on Mt. Battle (disc flag 2678), READ ONLY. The chapter belongs before the Under's lab chain (1086)
-- and, like I1-I3, stays open afterwards if it was never started (nothing in it names a later story place); after the
-- credits it is offered only while it is under way (Mt. Battle's post-credits TOBIN is the HM06 one).
-- Giver: OLD TOBIN, the hermit tracker (a disc character row by reference, D-G7), in the plaza's north-east corner beside
-- the OLD VALLEY TRAIL's mouth (overlays/D2_out_i5.lua). Tobin is ONE man: he stands at this mouth until the chapter is
-- done, and only then at the west lawn's lookout for LQ01 (overlays/D2_out_lq01.lua; a save that already asked LQ01 keeps
-- him there while LQ01 runs).
-- The story: before the zone stadium was built, Mt. Battle's people walked the OLD VALLEY TRAIL over ECHO RIDGE to the
-- HIGHMESA OVERLOOK. Tobin blazed it with stone CAIRNS and lost it to rockfalls and years. He asks Wes and Rui to walk it
-- again and set his three cairns (each one "answers" - the valley's echo, the trail's old name). The trail has its
-- regulars (a hiker, a climber - two trail battles) and, at the overlook, a CIPHER SURVEYOR mapping the mountain for a
-- route of his own (the third battle; a 3.7 RE-ISSUE holder: the + Shadows Wes knocked out in earlier chapters come back
-- with him once, 5 levels up). At the overlook's spring a shining PHANPY drinks - a naturally LIGHT POKeMON (7.4): not
-- caught but BONDED (plus/light/LightBond: CALL to it, show it Wes's POKeMON, hold back). Tobin's reward: PROTEIN x2 and
-- the trail's own wild POKeMON (DEX's mtb_trails tables) marked on his map.
-- Side quests (section 4): SQ30 Tobin's Trails (his three logbook pages), SQ31 Zone Breaker (CASS), SQ32 Lost Climber (a
-- rope flown across the gully: TYPE PUZZLE FLYING), SQ33 Valley Mail (Tobin's letter to Agate).
local OFFER = { discFlag = 2678 }
-- legends12 (user 2026-12-18: cutscenes at the beats that deserve them): a short field scene in the game's style - the
-- scene lock, letterbox bars, the scene camera (plus/space/SpaceScene: p.sceneCam / p.sceneEnd) along `shots`, the "!"
-- over a person, lines; once per `flag` (none can be replayed, so no skip; SpaceScene lets the camera go by itself if
-- the script ends early). shots = { { eye = {x,y,z}, at = {x,y,z}, secs = glide, hold = seconds, alert = id, say = key, who = speaker } }
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if p.flag(flag) then return false end
  p.setFlag(flag)
  p.lock(); p.wait(0.2); p.sceneBars(true) -- (a beat fired on arrival: let the new room's first frames run, the scene camera binds to that room)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.say then p.speaker(s.who); p.say(s.say) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end

return {
  kind = "quest",
  id = "i5",
  title = "Valley Echoes",
  type = "main",
  chapter = "I5",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D2_out", x = 66, z = -116, label = "i5.where" },
  giver = "tobin",
  flags = { "scene_vista", "asked", "seen_trail", "cairn1", "cairn2", "cairn3", "rubble", "seen_vista", "beat_kett", "phanpy_seen", "phanpy", "phanpy_rest", "rewarded", "done" },
  speakers = {
    tobin = { name = "tobin_name", npc = "i5_tobin" },
    kett = { name = "kett_name", npc = "i5_kett" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D2_out", x = 66, z = -116 } },
    { id = "trail", text = "step_trail", flag = "seen_trail", where = { room = "D2_out", x = 96, z = -97 } },
    { id = "cairn1", text = "step_cairn1", flag = "cairn1", where = { room = "plus:i5_ridge", x = -70, z = 120 } },
    { id = "rubble", text = "step_rubble", flag = "rubble", where = { room = "plus:i5_ridge", x = 0, z = -40 } },
    { id = "cairn2", text = "step_cairn2", flag = "cairn2", where = { room = "plus:i5_ridge", x = 70, z = -170 } },
    { id = "vista", text = "step_vista", flag = "beat_kett", where = { room = "plus:i5_vista", x = -40, z = -60 } },
    { id = "cairn3", text = "step_cairn3", flag = "cairn3", where = { room = "plus:i5_vista", x = 0, z = -214 } },
    { id = "phanpy", text = "step_phanpy", flag = "phanpy", where = { room = "plus:i5_vista", x = 130, z = -130 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "D2_out", x = 66, z = -116 } },
  },
  typePuzzles = {
    { id = "rubble", wired = true, obstacle = "i5_rubble", type = "ROCK", room = "plus:i5_ridge", at = "the rockfall in Echo Ridge's cleft",
      what = "a ROCK-type POKeMON props the fallen slab on a stone pillar: the cleft is open",
      alt = "no ROCK type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "rope", wired = true, obstacle = "sq32_rope", type = "FLYING", room = "plus:i5_ridge", at = "the gully between the trail and the climber's shelf (SQ32)",
      what = "a FLYING-type POKeMON carries a rope across: a rope bridge to the stranded climber", alt = "no FLYING type: the loan POKeMON" },
  },
  scripts = {
    -- OLD TOBIN at the old trail's mouth: the ask, the wait, the reward
    talk_tobin = function(p)
      p.speaker("tobin")
      if p.flag("done") then p.say("tobin_after"); return end
      if p.flag("phanpy") and p.flag("cairn3") and p.flag("beat_kett") then
        p.say("tobin_back")
        if not p.flag("rewarded") then
          p.giveItem(64, 2) -- PROTEIN x2 (the disc's row)
          p.setFlag("rewarded")
        end
        p.say("tobin_map")
        p.setFlag("done"); p.setQuest("done")
        p.say("tobin_frost")
        return
      end
      if not p.flag("asked") then
        p.say("tobin_ask")
        if not p.yesno("tobin_will") then p.say("tobin_later"); return end
        p.setFlag("asked"); p.setQuest("active")
        p.say("tobin_go")
        return
      end
      if p.flag("cairn3") and p.flag("beat_kett") and not p.flag("phanpy") then p.say("tobin_phanpy"); return end
      p.say("tobin_wait")
    end,
    -- the trail mouth's signboard
    trail_sign = function(p) p.speaker(nil); p.say("trail_sign") end,
    -- first steps onto the trail
    trail = function(p) if p.flag("asked") and not p.flag("seen_trail") then p.setFlag("seen_trail"); p.speaker(nil); p.say("trail_first") end end,
    -- the three CAIRNS: a stone on each, the valley answers
    cairn1 = function(p)
      p.speaker(nil)
      if p.flag("cairn1") then p.say("cairn_done"); return end
      if not p.flag("asked") then p.say("cairn_old"); return end
      p.say("cairn1"); p.setFlag("cairn1"); p.say("echo1")
    end,
    cairn2 = function(p)
      p.speaker(nil)
      if p.flag("cairn2") then p.say("cairn_done"); return end
      if not p.flag("asked") then p.say("cairn_old"); return end
      p.say("cairn2"); p.setFlag("cairn2"); p.say("echo2")
    end,
    cairn3 = function(p)
      p.speaker(nil)
      if p.flag("cairn3") then p.say("cairn_done"); return end
      if not p.flag("asked") then p.say("cairn_old"); return end
      if not p.flag("beat_kett") then p.say("cairn3_kett"); return end
      p.say("cairn3"); p.setFlag("cairn3"); p.say("echo3")
      p.say("vista_view")
    end,
    -- the overlook (first look)
    vista = function(p)
      if p.flag("seen_vista") then return end
      p.setFlag("seen_vista")
      -- legends12 SCENE: THE OVERLOOK - up the saddle, over the shelf and out past the lip to the far country below
      if not scene(p, "scene_vista", { { eye = { 0, 40, 220 }, at = { 0, 30, 80 }, hold = 0.5 },
          { eye = { 0, 80, 20 }, at = { 0, 20, -200 }, secs = 2.6, hold = 0.3 },
          { eye = { 20, 60, -150 }, at = { -10, 30, -246 }, secs = 3.0, hold = 0.6, say = "vista_first" }, -- scenes1: the lip and its cairn (the old target, 350 u past the room, framed nothing)
          { eye = { -60, 50, -80 }, at = { -40, 14, -60 }, secs = 1.8, alert = "i5_kett" } }) then p.speaker(nil); p.say("vista_first") end
    end,
    -- the CIPHER SURVEYOR at the overlook (a talk, or his line across the path)
    talk_kett = function(p)
      if p.flag("beat_kett") then return end
      p.speaker("kett")
      p.say("kett_intro")
      local r = p.trainer("kett")
      if r ~= "won" then return end
      p.setFlag("beat_kett")
      p.speaker("kett")
      p.say("kett_after")
      p.speaker(nil)
      p.say("kett_gone")
    end,
    -- the shining PHANPY at the overlook's spring: a BOND encounter (encounters/i5.lua `phanpy`, plus/light/LightBond)
    phanpy = function(p)
      if p.flag("phanpy") then return end
      p.speaker(nil)
      if not p.flag("cairn3") then p.say("phanpy_shy"); return end
      if p.flag("phanpy_rest") then p.say("phanpy_gone"); return end
      if not p.flag("phanpy_seen") then p.setFlag("phanpy_seen"); p.say("phanpy_see") end
      p.say("phanpy_tip")
      if not p.yesno("phanpy_ready") then return end
      local r = p.wild("phanpy")
      -- joined: LightBond put it in the party / PC as a LIGHT POKeMON and set i5.phanpy (the table's bond.flag); a run
      -- without the bond layer (a ball thrown and it was caught the ordinary way) counts too
      if not p.flag("phanpy") and r == "caught" then p.setFlag("phanpy") end
      p.speaker(nil)
      if p.flag("phanpy") then p.say("phanpy_joined"); return end
      -- knocked out or left behind: it trots off and comes back after a rest (leaving the overlook and coming back)
      p.setFlag("phanpy_rest")
      p.say("phanpy_left")
    end,
    -- leaving the overlook clears the PHANPY's rest (it is back at the spring next time)
    vista_leave = function(p) if p.flag("phanpy_rest") then p.setFlag("phanpy_rest", false) end end,
    -- the trail's supply cache (the rangers' first-aid box: a rest before the next stretch, as I1 / I3's)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
