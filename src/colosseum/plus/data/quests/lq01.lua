-- COLOSSEUM+ LEGENDS round 1: LEGENDARY MAIN QUEST LQ01 "Frostvein Hollow" (ARTICUNO; COLOSSEUM_PLUS.md 8 / 9 #8 + #25,
-- chapter I5 Valley Echoes). Gate: DAKIM beaten (disc flag 2678, read only) + two circuit badges (badge 2 = STRENGTH in
-- the field). Giver: OLD TOBIN, the hermit tracker (a disc character by reference, D-G7), at the old trail's mouth on
-- Mt. Battle's west lawn. The villain is a NEW character: ADMIN HALVARD of Cipher's WEATHER UNIT (3.2).
-- Steps: Tobin -> the FROSTLINE TRAIL (plus:lq01_trail): three signs of the cold -> the WEATHER UNIT scout (Shadow
-- SNORUNT) at the boulder -> STRENGTH -> FROSTVEIN HOLLOW: three ice-slide caverns (hm/HmGym11 `ice`), each with a
-- frozen cooling pipe to shut -> the COLD-PLANT: HALVARD's double battle (Shadow ARTICUNO Lv 44 + GLALIE / PILOSWINE /
-- DEWGONG; phase rule: at half HP he vents the plant = HAIL for 5 turns, plus/legends/LegendPhase) -> SNAG -> Tobin.
-- 3.7 (re-snag): a knocked-out ARTICUNO stays chained to the plant; after Wes has left the Hollow once, a plant technician
-- guards it (Shadow ARTICUNO about 5 levels higher, one battle); knocked out again, it flies off for good (journal note).
-- Purification: the disc's own systems (walking, the RELIC STONE) with the + Shadow row's large heart gauge (PlusShadow:
-- legendaries 80 = 8000 points).
local function pipesCount(p)
  local n = (p.flag("pipe1") and 1 or 0) + (p.flag("pipe2") and 1 or 0) + (p.flag("pipe3") and 1 or 0)
  if n >= 3 then p.setFlag("pipes"); p.say("pipes_all") else p.say("pipes_left", { n = tostring(n) }) end
end
-- cpcred1 (user 2026-12-26: Mew and Mewtwo are the FIRST legendaries rescued): + MEWTWO's LQ18 done first (E13 -> E14 open in
-- Mt. Battle's window); a save that already began LQ01 / its key quest, or is past the credits, keeps its old gate
local FIRST = { any = { { flag = "lq18.done" }, { flag = "lq01.asked" }, { flag = "lq01k.asked" }, { credits = true } } } -- cpcred1
local GATE = { all = { { discFlag = 2678 }, { badges = 2 }, FIRST } } -- cpcred1: + FIRST
-- legends r9: TOBIN asks for LQ01 once his valley trail (chapter I5, quests/i5.lua) is walked - one Tobin, one ask at a time;
-- a save that already asked LQ01 keeps it (the any's second half)
local OFFER_L = { all = { GATE, { any = { { flag = "i5.done" }, { flag = "lq01.asked" } } } } }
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
  id = "lq01",
  title = "Frostvein Hollow",
  type = "main",
  legend = "LQ01",
  offer = OFFER_L, -- legends r9 (was GATE)
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D2_out", label = "lq01.where" },
  giver = "tobin",
  -- legends r5 (user 2026-12-17: "The LEGENDARY AREAS should be LOCKED behind KEYS received via NEW MAIN QUESTS"): the
  -- old trail's chain opens only with the WEATHER PASS from the key quest lq01k (plus/legends/LegendKeys). `keep` = the
  -- migration rule: a save already up the trail (or done) keeps access; `locks` = the area's entrances on Mt. Battle
  legendKey = {
    item = "weather_pass", row = 0x7E31, quest = "lq01k",
    keep = { "lq01.clue1", "lq01.clue2", "lq01.clue3", "lq01.beat_scout", "lq01.hollow", "lq01.done" },
    locks = { { room = "D2_out", door = "lq01_trailhead" }, { room = "D2_out", obstacle = "lq01_trail_gate" } },
  },
  flags = { "scene_reveal", "asked", "clue1", "clue2", "clue3", "clues", "hollow", "pipe1", "pipe2", "pipe3", "pipes", "articuno_ko", "revisit", "resnag_done", "gone", "snagged", "done" },
  speakers = { tobin = { name = "tobin_name", npc = "lq01_tobin" }, halvard = { name = "halvard_name", npc = "lq01_halvard" },
    tech = { name = "tech_name", npc = "lq01_tech" } },
  mails = {
    { id = "springs", from = "tobin_name", subject = "mail_springs_subject", body = "mail_springs_body", when = OFFER_L }, -- legends r9 (was GATE)
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "D2_out" } },
    { id = "clues", text = "step_clues", flag = "clues", where = { room = "plus:lq01_trail" } },
    { id = "scout", text = "step_scout", flag = "beat_scout", where = { room = "plus:lq01_trail" } },
    { id = "boulder", text = "step_boulder", flag = "hollow", where = { room = "plus:lq01_trail" } },
    { id = "pipes", text = "step_pipes", flag = "pipes", where = { room = "plus:lq01_ice1" } },
    { id = "halvard", text = "step_halvard", flag = "beat_halvard", where = { room = "plus:lq01_chamber" } },
    { id = "snag", text = "step_snag", flag = "snagged", where = { room = "plus:lq01_chamber" } },
    { id = "back", text = "step_back", flag = "done", where = { room = "D2_out" } },
  },
  -- user request 2026-12-16 (coordinator): TYPE PUZZLES - wired to COLOSSEUM+ r14's shared kit (plus/puzzle/TypePuzzle.lua)
  -- next round. TODO markers only; nothing here may soft-lock (each has an alternative).
  -- legends r2: WIRED to COLOSSEUM+ r14's TYPE PUZZLE kit (puzzle/TypePuzzle, kind "type" obstacles in the rooms)
  typePuzzles = {
    { id = "pipe_seal", wired = true, obstacle = "seal2", type = "FIRE", room = "plus:lq01_ice2", at = "pipe2",
      what = "a FIRE-type POKeMON melts the block of ice the second cooling pipe's valve is frozen into",
      alt = "no FIRE type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule); the quest never needs this pipe" },
    { id = "spring_bridge", wired = true, obstacle = "spring_walk", type = "ICE", room = "plus:lq01_trail", at = "the spring's run-off",
      what = "an ICE-type POKeMON freezes the spring's run-off into a walkway; a find waits on it (optional)",
      alt = "optional content (lend = false): the quest never needs it" },
  },
  scripts = {
    talk_tobin = function(p)
      p.speaker("tobin")
      if p.flag("done") then p.say("tobin_after"); return end
      if not p.flag("asked") then
        p.say("tobin_ask")
        p.setFlag("asked")
        p.setQuest("active")
        if not (p.flag("lq01k.key") or p.flag("lq01.clue1") or p.flag("lq01.hollow")) then p.say("tobin_chain") end -- legends r5: the chained gate
        return
      end
      local resolved = p.flag("shadow.snag_sh12") or p.flag("gone")
      if p.flag("beat_halvard") and resolved then
        p.say("tobin_after_halvard")
        p.say("tobin_thanks")
        p.giveItem(212, 1)          -- NEVERMELTICE (the disc's item row, by reference)
        if p.flag("shadow.snag_sh12") then p.say("tobin_relic") end
        p.setFlag("done")
        p.setQuest("done")
        return
      end
      if p.flag("beat_halvard") then p.say("tobin_lost"); return end
      if p.flag("clues") then p.say("tobin_clues"); return end
      if not (p.flag("lq01k.key") or p.flag("lq01.clue1") or p.flag("lq01.hollow")) then p.say("tobin_chain"); return end -- legends r5
      p.say("tobin_waiting")
    end,
    -- the three signs of the cold on the trail (any order)
    clue1 = function(p) if p.flag("clue1") then return end; p.say("clue1"); p.setFlag("clue1"); if p.flag("clue2") and p.flag("clue3") then p.setFlag("clues"); p.say("clues_all") end end,
    clue2 = function(p) if p.flag("clue2") then return end; p.say("clue2"); p.setFlag("clue2"); if p.flag("clue1") and p.flag("clue3") then p.setFlag("clues"); p.say("clues_all") end end,
    clue3 = function(p) if p.flag("clue3") then return end; p.say("clue3"); p.setFlag("clue3"); if p.flag("clue1") and p.flag("clue2") then p.setFlag("clues"); p.say("clues_all") end end,
    -- inside the Hollow (the first cavern's porch)
    hollow = function(p)
      if not p.flag("hollow") then p.setFlag("hollow") end
      -- 3.7: once ARTICUNO was knocked out, coming back into the Hollow is the "revisit"
      if p.flag("articuno_ko") and not p.flag("revisit") and p.var("left_after_ko") then p.setFlag("revisit") end
    end,
    -- the trail's mouth on the way out: marks "left the Hollow" after a knock-out
    leave = function(p) if p.flag("articuno_ko") and not p.var("left_after_ko") then p.setVar("left_after_ko", true) end end,
    -- one frozen cooling pipe per cavern (on the landing: Wes passes it on his way on)
    pipe1 = function(p) if p.flag("pipe1") then return end; p.say("pipe_found"); p.say("pipe_seal"); p.setFlag("pipe1"); pipesCount(p) end,
    pipe2 = function(p) if p.flag("pipe2") then return end; p.say("pipe_found"); if not p.flag("seal2") then p.say("pipe_frozen"); return end; p.say("pipe_seal2"); p.setFlag("pipe2"); pipesCount(p) end, -- legends r2: the FIRE seal first
    pipe3 = function(p) if p.flag("pipe3") then return end; p.say("pipe_found"); p.say("pipe_seal"); p.setFlag("pipe3"); pipesCount(p) end,
    plant = function(p)
      if p.flag("shadow.snag_sh12") or p.flag("gone") then p.say("articuno_freed") else p.say("plant_look") end
    end,
    -- ADMIN HALVARD at the cold-plant: the double battle, then the snag outcome
    talk_halvard = function(p)
      p.speaker("halvard")
      if p.flag("beat_halvard") then return end
      -- legends12 SCENE: the HOLLOW's cradle - ARTICUNO held in the plant's frost rig, HALVARD turning from it
      -- cpcanim5: the first two shots aim at ARTICUNO's body (34 .. 67 u up): only its tail hung into the picture
      scene(p, "scene_reveal", { { eye = { 0, 40, 20 }, at = { 0, 40, -160 }, hold = 0.6 },
        { eye = { 74, 58, -40 }, at = { 0, 52, -160 }, secs = 2.6, hold = 0.6 },
        { eye = { -30, 30, -70 }, at = { 0, 18, -130 }, secs = 1.8, alert = "lq01_halvard" } })
      p.speaker("halvard")
      p.say("halvard_intro")
      -- played 2026-12-16: a snag followed by a lost battle (whiteout) keeps ARTICUNO; HALVARD then fights without it
      local r = p.trainer(p.flag("shadow.snag_sh12") and "halvard2" or "halvard")
      if p.flag("shadow.snag_sh12") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      if not p.flag("beat_halvard") then p.setFlag("beat_halvard") end -- (the rematch team's own flag is beat_halvard2)
      p.speaker("halvard")
      if p.flag("shadow.snag_sh12") then
        p.setFlag("snagged")
        p.say("halvard_snagged")
      else
        p.setFlag("articuno_ko")
        p.say("halvard_ko")
      end
      p.speaker(nil)
      p.say("halvard_gone")
    end,
    -- 3.7: the plant technician holds the knocked-out ARTICUNO (once)
    talk_tech = function(p)
      p.speaker("tech")
      if p.flag("resnag_done") then return end
      p.say("tech_intro")
      local r = p.trainer("tech")
      if r ~= "won" then return end
      p.setFlag("resnag_done")
      p.speaker(nil)
      if p.flag("shadow.snag_sh12") then p.setFlag("snagged")
      else p.setFlag("gone"); p.say("resnag_lost"); p.say("gone_note") end
    end,
  },
}
