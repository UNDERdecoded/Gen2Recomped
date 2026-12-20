-- COLOSSEUM+ POSTGAME round 2: chapter E3 "Snagem Regroups" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E3, 9 #12).
-- Gate: E2 part 1 (cell 4's ledger: "the gang's hideout is lit again"); SABLE's mail adds that JORY (P1) wants out.
-- The story: while GONZAP is away buying Shadows from the RECOVERY SQUAD, his new FOREMAN DRAYCE rebuilds the blown-up
-- hideout on its wreck. JORY - who slipped Wes the charge on the night of the theft (P1) - was found out and is locked in
-- the old VAULT, now a holding pen. Wes goes in by the new gate, clears the halls, beats DRAYCE for the PEN KEY, frees
-- JORY and leaves by JORY's way: the gang's new DIG in the west wall and its spoil chute's HOIST up to the canyon ledge.
-- From the ledge they see GONZAP's truck come home: SNAGEM is pushed back, not finished (XD needs it alive).
-- Rooms (the disc hideout BY REFERENCE where it fits + new wings; COLOSSEUM_PLUS.md 9 #12):
--   the yard        S2_out_2 (the disc's wrecked yard, R9's end) + overlays/S2_out_2_e3 (scaffolding, the new gate)
--   plus:e3_hall    the HALLS, rebuilt (the opening's intact hallway S2_hallway_1 by reference: the gang put it back)
--   plus:e3_office  the LOUNGE, DRAYCE's now (the opening's S2_bossroom_1 by reference)
--   plus:e3_vault   the VAULT, a holding pen now (the opening's machine room S2_snatchroom_1 by reference): JORY's cage
--   plus:e3_dig     the NEW DIG (an organic cave wing cut into the canyon wall: postgame/E3Shape over polish/PolishShape)
--   plus:e3_chute   the SPOIL CHUTE and its HOIST (a winding dug passage) up to the ledge
-- Puzzles (pad / keyboard / touch = walking up + A / YES / NO; never a soft-lock): P1 the crates up the stair (FIGHTING,
-- TypePuzzle heavy_crate; the RANGERS' loan), P2 the PEN KEY (DRAYCE), P3 the spoil heap (GROUND, sand_mound; loan),
-- P4 the HOIST (two brakes, a counterweight, a lever; a reset wheel; JORY repeats the rule).
-- Side quests: SQ48 Jory's Way Out (his go-bag: the gang's LEDGER -> E7), SQ49 Scaffold Sabotage (RIGGER MOSS: Shadow LARVITAR).
local OFFER = { flag = "e2.part1" }
local function scene(p, flag, shots)
  if not (p.sceneCam and p.lock) then return false end -- (an api without the scene tools: the beat's lines only)
  if flag then
    if p.flag(flag) then return false end
    p.setFlag(flag)
  end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, on = s.on, frame = s.frame, from = s.from, elev = s.elev, dist = s.dist, fixed = s.fixed, secs = (i == 1) and 0 or (s.secs or 1.6) }) -- scenes2: a shot may name its subject (plus/scene/SceneCam)
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.alert then p.alert(s.alert); p.wait(0.7) end
    if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.6); p.wait(0.6) end
    if s.say then p.speaker(s.who); p.say(s.say) end
    for _, ln in ipairs(s.lines or {}) do p.speaker(ln[1]); p.say(ln[2]) end -- (more lines on the same subject)
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
-- the scenes' shots (eye + the subject the line is about; world units of the room)
local DRAYCE_SHOTS = { { eye = { -6, 30, 4 }, at = { 26, 12, 46 }, hold = 0.4, alert = "e3_drayce" } } -- DRAYCE at GONZAP's desk
local JORY_SHOTS = { { on = "e3_jory_vault", frame = "medium", from = 25, hold = 0.4, shake = 0.6 }, { on = "e3_jory_vault", frame = "close", from = 40, secs = 1.2, hold = 0.3 } } -- postgame3: by SUBJECT (SceneCam) - JORY at his cage door (the eye / at pair lost him behind the bars)
-- THE HOIST (P4): A / B = brakes (1 ON / 0 OFF), W = counterweight (1 UP / 0 DOWN); starts A ON, B ON, W UP
local function hv(p, k, d) local v = p.var(k); if v == nil then return d end; return v end

return {
  kind = "quest",
  id = "e3",
  title = "Snagem Regroups",
  type = "main",
  chapter = "E3",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "S2_out_2", x = 0, z = 120, label = "e3.where" },
  giver = "jory",
  flags = { "asked", "seen_hall", "seen_office", "seen_vault", "seen_dig", "seen_chute", "crates", "beat_drayce", "key",
    "vault_open", "jory_free", "pen_mon", "dig_open", "spoil", "hoist", "out", "done" },
  speakers = {
    rui = { name = "rui_name" },
    jory = { name = "jory_name", npc = "e3_jory_vault" },
    jory_dig = { name = "jory_name", npc = "e3_jory_dig" },
    jory_chute = { name = "jory_name", npc = "e3_jory_chute" },
    jory_end = { name = "jory_name", npc = "e3_jory_end" },
    drayce = { name = "drayce_name", npc = "e3_drayce" },
    gonzap = { name = "gonzap_name", npc = "e3_gonzap" },
  },
  mails = {
    { id = "hideout", from = "sable_name", subject = "mail_subject", body = "mail_body", when = { flag = "e2.part1" } },
  },
  steps = {
    { id = "arrive", text = "step_arrive", flag = "asked", where = { room = "S2_out_2", x = 0, z = 120 } },
    { id = "crates", text = "step_crates", flag = "crates", where = { room = "plus:e3_hall", x = -8, z = -104 } },
    { id = "drayce", text = "step_drayce", flag = "key", where = { room = "plus:e3_office", x = 26, z = 46 } },
    { id = "jory", text = "step_jory", flag = "jory_free", where = { room = "plus:e3_vault", x = -14, z = 16 } },
    { id = "dig", text = "step_dig", flag = "seen_dig", where = { room = "plus:e3_hall", x = -60, z = -56 } },
    { id = "spoil", text = "step_spoil", flag = "spoil", where = { room = "plus:e3_dig", x = 40, z = -120 } },
    { id = "hoist", text = "step_hoist", flag = "hoist", where = { room = "plus:e3_chute", x = 30, z = -150 } },
    { id = "out", text = "step_out", flag = "done", where = { room = "S2_out_2", x = -90, z = 220 } },
  },
  typePuzzles = {
    { id = "e3p1", wired = true, obstacle = "e3_crates", type = "FIGHTING", room = "plus:e3_hall", at = "crates of new plate up the north stair",
      what = "a FIGHTING-type POKeMON smashes them", alt = "no FIGHTING type: the ORRE RANGERS' loan POKeMON" },
    { id = "e3p3", wired = true, obstacle = "e3_spoil", type = "GROUND", room = "plus:e3_dig", at = "the dig's spoil heap across the way to the chute",
      what = "a GROUND-type POKeMON digs a trench through it", alt = "no GROUND type: the loan POKeMON" },
  },
  scripts = {
    -- the yard, first arrival: the camera shows the rebuilt front (a scene), RUI; the quest starts
    arrive = function(p)
      if p.flag("asked") then return end
      p.setFlag("asked"); p.setQuest("active")
      scene(p, nil, {
        { eye = { 0, 70, 260 }, at = { 0, 30, 90 }, hold = 0.6 },
        { on = { "e3_scaf_w", "e3_gate" }, frame = "wide", from = 10, elev = 24, secs = 2.0, hold = 0.3, say = "arrive_1" }, -- (the subject: the west front's scaffold stair; scenes2: by subject - the eye / at pair was crushed against the hideout wall)
        { eye = { 30, 40, 120 }, at = { 0, 20, 60 }, secs = 1.8, hold = 0.3, say = "arrive_2" },
        { eye = { 0, 50, 260 }, at = { 0, 10, 190 }, secs = 1.6, hold = 0.2, who = "rui", say = "rui_arrive" },
      })
      if not p.sceneCam then p.speaker(nil); p.say("arrive_1"); p.say("arrive_2"); p.speaker("rui"); p.say("rui_arrive") end
    end,
    -- the crew's own first-aid crate (the halls' south store; the dig's mouth): a rest, as E2's cells
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    gate = function(p) p.speaker(nil); p.say(p.flag("asked") and "gate_open" or "gate_locked") end,
    -- the halls
    hall_in = function(p)
      if p.flag("seen_hall") then return end
      p.setFlag("seen_hall"); p.speaker(nil); p.say("hall_in"); p.speaker("rui"); p.say("rui_hall")
    end,
    stair = function(p) if not p.flag("crates") then p.speaker(nil); p.say("stair_blocked") end end,
    vault_door = function(p)
      p.speaker(nil)
      if p.flag("vault_open") then return end
      if not p.flag("key") then p.say("vault_locked"); return end
      p.say("vault_open"); p.setFlag("vault_open")
    end,
    dig_door = function(p)
      p.speaker(nil)
      if p.flag("dig_open") then return end
      if not p.flag("jory_free") then p.say("dig_locked"); return end
      p.say("dig_open"); p.setFlag("dig_open")
    end,
    -- the lounge: the foreman
    office_in = function(p) if not p.flag("seen_office") then p.setFlag("seen_office"); p.speaker(nil); p.say("office_in") end end,
    talk_drayce = function(p)
      p.speaker("drayce")
      if p.flag("key") then p.say("drayce_wait"); return end
      if not p.flag("beat_drayce") then
        scene(p, "drayce_scene", DRAYCE_SHOTS)
        p.speaker("drayce"); p.say("drayce_intro")
        local r = p.trainer("drayce")
        if r ~= "won" then return end
        p.setFlag("beat_drayce")
        p.speaker("drayce"); p.say("drayce_beaten")
      end
      p.setFlag("key"); p.speaker(nil); p.say("key_got")
    end,
    -- the vault pens: JORY in the cage
    vault_in = function(p) if not p.flag("seen_vault") then p.setFlag("seen_vault"); p.speaker(nil); p.say("vault_in") end end,
    talk_jory = function(p)
      p.speaker("jory")
      if p.flag("jory_free") then p.say("jory_wait"); return end
      if not p.flag("key") then p.say("jory_caged"); return end
      p.say("jory_open")
      scene(p, "jory_scene", JORY_SHOTS)
      p.setFlag("jory_free")
      p.speaker("jory"); p.say("jory_freed")
      p.speaker("rui"); p.say("rui_jory")
    end,
    pen_mon = function(p)
      p.speaker(nil)
      if p.flag("pen_mon") then return end
      p.say("pen_mon")
      if not p.flag("key") then return end
      p.setFlag("pen_mon"); p.say("pen_freed")
      p.giveItem(25, 1) -- MAX REVIVE (what the pen's tag hid)
    end,
    -- the dig
    dig_in = function(p)
      if p.flag("seen_dig") then return end
      p.setFlag("seen_dig")
      scene(p, nil, {
        { eye = { 0, 90, 220 }, at = { -40, 10, 40 }, hold = 0.5 },
        { eye = { 40, 80, 60 }, at = { 30, 10, -120 }, secs = 2.2, hold = 0.3, say = "dig_in" },
      })
      if not p.sceneCam then p.speaker(nil); p.say("dig_in") end
      p.speaker("jory_dig"); p.say("jory_dig")
    end,
    talk_jory_dig = function(p) p.speaker("jory_dig"); p.say(p.flag("spoil") and "jory_hint" or "jory_dig") end,
    -- the chute and THE HOIST
    chute_in = function(p)
      if p.flag("seen_chute") then return end
      p.setFlag("seen_chute"); p.speaker(nil); p.say("chute_in"); p.speaker("jory_chute"); p.say("jory_hoist")
    end,
    talk_jory_chute = function(p) p.speaker("jory_chute"); p.say(p.flag("hoist") and "lever_done" or "jory_hint") end,
    brakeA = function(p)
      p.speaker(nil)
      if p.flag("hoist") then p.say("lever_done"); return end
      local a = hv(p, "bA", 1)
      p.say(a == 1 and "brakeA_on" or "brakeA_off")
      if not p.yesno("brake_ask") then return end
      p.setVar("bA", 1 - a); p.say(a == 1 and "brakeA_thrown_off" or "brakeA_thrown_on")
    end,
    brakeB = function(p)
      p.speaker(nil)
      if p.flag("hoist") then p.say("lever_done"); return end
      local b = hv(p, "bB", 1)
      p.say(b == 1 and "brakeB_on" or "brakeB_off")
      if not p.yesno("brake_ask") then return end
      p.setVar("bB", 1 - b); p.say(b == 1 and "brakeB_thrown_off" or "brakeB_thrown_on")
    end,
    weight = function(p)
      p.speaker(nil)
      if p.flag("hoist") then p.say("lever_done"); return end
      local w = hv(p, "wt", 1)
      p.say(w == 1 and "weight_up" or "weight_down")
      if not p.yesno("weight_ask") then return end
      p.setVar("wt", 1 - w); p.say(w == 1 and "weight_cranked_down" or "weight_cranked_up")
    end,
    reset = function(p)
      p.speaker(nil)
      if p.flag("hoist") then p.say("lever_done"); return end
      p.say("reset_look")
      if not p.yesno("reset_ask") then return end
      p.setVar("bA", 1); p.setVar("bB", 1); p.setVar("wt", 1); p.say("reset_done")
    end,
    lever = function(p)
      p.speaker(nil)
      if p.flag("hoist") then p.say("lever_done"); return end
      p.say("lever_look")
      if not p.yesno("lever_ask") then return end
      if hv(p, "bA", 1) == 1 or hv(p, "bB", 1) == 1 then p.say("lever_brake"); p.speaker("jory_chute"); p.say("jory_hint"); return end
      if hv(p, "wt", 1) == 1 then p.say("lever_weight"); p.speaker("jory_chute"); p.say("jory_hint"); return end
      p.say("lever_go")
      p.setFlag("hoist")
      if p.sceneShake then p.sceneShake(0.5, 1.0) end
      p.wait(1.0)
      p.say("lever_up") -- (the cage now waits at the foot of the chute's head: walking in rides it up to the ledge)
    end,
    -- THE END (the yard, below the ledge): GONZAP's truck comes home
    ending = function(p)
      if p.flag("done") or not p.flag("hoist") then return end
      p.setFlag("out")
      -- every shot looks at its subject: the truck coming up the canyon, GONZAP by it, JORY with Wes on the ledge path
      local shown = scene(p, nil, {
        { eye = { -70, 46, 330 }, at = { 70, 14, 250 }, hold = 0.8, say = "end_1" },
        { eye = { -10, 28, 262 }, at = { 40, 16, 210 }, secs = 1.8, hold = 0.3, alert = "e3_gonzap", lines = { { "gonzap", "gonzap_1" }, { "gonzap", "gonzap_2" } } },
        { eye = { -40, 30, 250 }, at = { -100, 14, 210 }, secs = 1.8, hold = 0.3,
          lines = { { "jory_end", "jory_end" }, { "rui", "rui_end" }, { "jory_end", "jory_end2" }, { nil, "end_note" } } },
      })
      if not shown then
        p.speaker(nil); p.say("end_1"); p.speaker("gonzap"); p.say("gonzap_1"); p.say("gonzap_2")
        p.speaker("jory_end"); p.say("jory_end"); p.speaker("rui"); p.say("rui_end"); p.speaker("jory_end"); p.say("jory_end2"); p.speaker(nil); p.say("end_note")
      end
      p.giveItem(71, 1) -- PP MAX
      p.giveItem(25, 1) -- MAX REVIVE
      p.setFlag("done"); p.setQuest("done")
    end,
    -- (look runs: the scenes alone, no flags - the kit's scene frames)
    look_drayce = function(p) scene(p, nil, DRAYCE_SHOTS) end,
    look_jory = function(p) scene(p, nil, JORY_SHOTS) end,
    talk_jory_stand = function(p) p.speaker("jory_end"); p.say("jory_stand") end,
    after = function(p) p.speaker(nil); p.say("hideout_after") end,
  },
}
