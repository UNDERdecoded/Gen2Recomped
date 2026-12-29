-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): MAIN chapter I9 "THE BRIGHTVEIN" (docs/colosseum/COLOSSEUM_PLUS.md
-- "I9 The Brightvein"; plan scratch_claude/cplus/mine1/MINE_PLAN.md, approved). USER: "plan a main quest where you traverse
-- deep into the caves of Orre in a ore and crystal mine where the bad people are harvesting the light crystals and turning
-- them into shadow crystals which they're using to turn pokemon into shadow pokemon". USER CHOICES: after EIN's lab (offered at
-- disc flag 1117, READ ONLY), REQUIRED before Realgam's domes (the plaza turn-back - MINE-4), REFINER-ADMIN CAIRN arrested,
-- a short playable cart ride in the collapse (MINE-4), a MASTER BALL gift on completion (DELL, one time, bag-full safe).
-- Cipher, behind a fake ORRE MINERAL SURVEY CO., mines LIGHT CRYSTALS under the Mine Road, inverts them into SHADOW CRYSTALS
-- and grinds those into the darkness concentrate that shuts POKeMON hearts.
-- How the player hears (1117): DELL's letter by courier + RUI's aura beat the first time Wes stands in Pyrite / Phenac / Agate
-- after the lab (overlays/*_i9.lua -> told), the journal + the world-map marker on R4, R16's gate open.
-- The way (this round): R4's east canyon mouth -> R16 THE BRIGHTVEIN CUT (rooms/road_r16.lua, quests/r16.lua: the SURVEY
-- CHECKPOINT, the camp) -> THE CLAIM YARD (plus:i9_claim, C1 THE CLAIM) -> B1 THE OLD WORKINGS (plus:i9_drifts: THE RUNAWAY
-- CART + the WEIGHT PLATE) -> B1 THE HAULAGE DRIFT (plus:i9_haulage: dark - FLASH; the JUNCTION LAMPS; ROCK SMASH + STRENGTH
-- on the way to the incline) -> [MINE-3: B2 THE GLOWING GALLERIES, B3, the refinery; MINE-4: the Heartvein, CAIRN, the chase].
-- Puzzles never soft-lock: wrong cart routes winch back, lamps re-light, boulders reset with the room, HM gates name the move.
local OFFER = { discFlag = 1117 }
local OPEN = { any = { { discFlag = 1117 }, { flag = "i9.told" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end -- (data files run sandboxed: no require)
-- a SceneCam scene (plus/scene/SceneCam via the script api), or its lines alone where the api has no camera (as cpwreck)
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function beat(p, flag, ref)
  if p.flag(flag) then return true end
  local r = p.trainer(ref)
  if r ~= "won" then return false end
  p.setFlag(flag)
  return true
end
-- THE RUNAWAY CART: the route board's answer (1st SPLIT, 2nd STRAIGHT, 3rd SPLIT); the levers keep their state in + vars
local ROUTE = { pts_a = true, pts_b = false, pts_c = true }
local function points(p, id)
  p.speaker(nil)
  p.say("points_look")
  if not p.yesno("points_ask") then return end
  local v = not (p.var(id) == true)
  p.setVar(id, v)
  sound(p, 0x44)
  p.say(v and "points_split" or "points_straight")
end
local LAMPS = { "lamp_w", "lamp_m", "lamp_e" }
local function lamp(p, i)
  local id = LAMPS[i]
  p.speaker(nil)
  if p.flag(id) then p.say("lamp_lit"); return end
  p.say("lamp_look")
  if not p.yesno("lamp_ask") then return end
  for j = 1, i - 1 do -- (out of order: every lamp goes out again - the board's line; light them again, nothing is lost)
    if not p.flag(LAMPS[j]) then for _, k in ipairs(LAMPS) do p.setFlag(k, false) end; sound(p, 0x3E); p.say("lamp_order"); return end
  end
  p.setFlag(id); sound(p, 0x41); p.say("lamp_lit")
  if i == #LAMPS then p.setFlag("lamps"); if p.shot then p.shot({ on = "hl_lamp_e", frame = "wide", secs = 1.4 }) end; p.say("lamps_done") end
end
-- cpmine4: THE SHUTDOWN (B4): all three steps -> i9.shutdown (the press dies, the cradles open, the blast door unlocks)
local function check_shutdown(p)
  if p.flag("shutdown") or not (p.flag("conveyor") and p.flag("coolant") and p.flag("override")) then return end
  p.setFlag("shutdown"); sound(p, 0x44); p.speaker(nil); p.say("shutdown_done")
end
-- the COOLANT JUNCTIONS: each valve sends the flow to the PRESS or the VATS (+ vars; any order, thrown again freely); both to the
-- PRESS latches i9.coolant
local function valve(p, id)
  p.speaker(nil); p.say("valve_look")
  local v = p.var(id) == true
  p.say(v and "valve_now_press" or "valve_now_vats")
  if not p.yesno("valve_ask") then return end
  v = not v; p.setVar(id, v); sound(p, 0x44)
  p.say(v and "valve_to_press" or "valve_to_vats")
  if p.var("coolant_a") == true and p.var("coolant_b") == true and not p.flag("coolant") then p.setFlag("coolant"); p.say("coolant_done") end
  check_shutdown(p)
end
return {
  kind = "quest",
  id = "i9",
  title = "The Brightvein",
  type = "main",
  chapter = "I9",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r4", x = 850, z = 5600, label = "i9.where" }, -- cpmine2: the moved mouth
  giver = "dell",
  flags = { "told", "asked", "beat_holt", "beat_maren", "checkpoint", "beat_roan", "camp", "claim_scene", "beat_pik", "beat_gate_crew", "adit_open",
    "dispatch", "drifts_scene", "beat_brisco", "beat_lisk", "beat_graff", "barricade", "plate", "plate2", "haulage_scene", "told_scene", "adit_scene", "cart_scene", "beat_guards", "beat_corin",
    "lamp_w", "lamp_m", "lamp_e", "lamps", "olin", "first_aid", "b2_open", "galleries_scene", "done", "master_gift", "rewarded",
    "beat_voska", "beat_aurien", "beat_korvo", "beat_maeve", "beat_branko", "beat_nim",
    "seal", "chime", "rig", "bette", "tomas", "gallery2_scene", "galleries_rui", "beat_dunn", "beat_sable", "b3_open", "sluice", -- cpmine3: B2 (cpmine5: + sluice, the SLUICE GATE's first turn)
    "seam_scene", "b3_gen", "ren", "gus", "beat_fenn", "beat_oda", "beat_varga", "beat_sall", "beat_divers", "b4_open", -- cpmine4: B3
    "press_scene", "beat_vell", "beat_nax", "beat_gramm", "beat_press_crew", "beat_oriel", "conveyor", "coolant_a", "coolant_b", "override", "shutdown", "sunshard", "isolde", "chimecho", "ledger", "b5_open", -- cpmine4: B4
    "heart_scene", "beat_skarn", "beat_cairn", "relit", "arrested", "dawn_scene", "lumen" }, -- cpmine4: B5 + the escape + the dawn
  speakers = {
    dell = { name = "dell_name" }, rui = { name = "rui_name" },
    clerk = { name = "clerk_name", npc = "i9_clerk" }, olin = { name = "olin_name", npc = "i9_olin" },
    bette = { name = "bette_name", npc = "i9_bette" }, tomas = { name = "tomas_name", npc = "i9_tomas" }, -- cpmine3
    ren = { name = "ren_name", npc = "i9_ren" }, gus = { name = "gus_name", npc = "i9_gus" }, isolde = { name = "isolde_name", npc = "i9_isolde" }, -- cpmine4
    cairn = { name = "cairn_name", npc = "ht_cairn" }, rhea = { name = "rhea_name", npc = "i9_rhea" }, -- cpmine4
  },
  steps = {
    { id = "told", text = "step_told", flag = "told", where = { room = "plus:road_r4", x = 850, z = 5600 } },
    { id = "checkpoint", text = "step_checkpoint", flag = "beat_maren", where = { room = "plus:road_r16", x = 0, z = 2300 } },
    { id = "claim", text = "step_claim", flag = "adit_open", where = { room = "plus:i9_claim", x = 0, z = -250 } },
    { id = "cart", text = "step_cart", flag = "barricade", where = { room = "plus:i9_drifts", x = 0, z = -300 } },
    { id = "haulage", text = "step_haulage", flag = "b2_open", where = { room = "plus:i9_haulage", x = 0, z = -320 } },
    { id = "galleries", text = "step_galleries", flag = "seal", where = { room = "plus:i9_galleries", x = 20, z = -236 } },   -- cpmine3
    { id = "far", text = "step_far", flag = "b3_open", where = { room = "plus:i9_gallery2", x = 0, z = -280 } },             -- cpmine3
    { id = "seam", text = "step_seam", flag = "b4_open", where = { room = "plus:i9_seam", x = 0, z = -282 } },             -- cpmine4: B3
    { id = "press", text = "step_press", flag = "shutdown", where = { room = "plus:i9_press", x = 0, z = -200 } },         -- cpmine4: B4
    { id = "heart", text = "step_heart", flag = "beat_cairn", where = { room = "plus:i9_heart", x = 0, z = -150 } },       -- cpmine4: B5
    { id = "dawn", text = "step_dawn", flag = "done", where = { room = "plus:i9_heart", x = 0, z = 0 } },                  -- cpmine4: the relight -> the escape + the dawn epilogue (claim yard)
  },
  typePuzzles = {}, -- (none in the upper mine: HM gates and the route puzzles; MINE-3 may add the GHOST / STEEL loans of the plan)
  scripts = {
    -- 1117: DELL's letter + RUI's aura beat, once, the first time Wes stands in a town after the lab (overlays M1/M2/M3_out_i9)
    told = function(p)
      if p.flag("told") then return end
      p.setFlag("told"); p.setFlag("asked")
      if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
      p.lock()
      p.speaker(nil); p.say("letter_runner"); sound(p, 0x3CA)
      p.speaker("dell"); p.say("letter")
      scene(p, "told_scene", { { on = { "player", "rui" }, frame = "two", say = "rui_aura", who = "rui" },
        { on = { "player", "rui" }, frame = "two", say = "rui_go", who = "rui" } }, { skip = true })
      p.unlock()
    end,
    -- THE CLAIM YARD
    claim_in = function(p)
      scene(p, "claim_scene", {
        { on = { "cy_headframe", "cy_conveyor" }, frame = "wide", secs = 2.2 },
        { on = "cy_adit", frame = "medium", push = 0.5, secs = 1.6 },
        { on = "cy_crates", frame = "medium", from = 20, dist = 150, elev = 24, say = "claim_crates" }, -- cpmine8 (re-film m8c: the medium preset hugged the crate - one crate face filled the frame)
        { on = { "player", "rui" }, frame = "two", say = "claim_rui", who = "rui" },
      }, { skip = true })
    end,
    talk_clerk = function(p)
      p.speaker("clerk")
      if p.flag("beat_pik") then p.say("clerk_after") else p.say("clerk_hi") end
    end,
    dispatch = function(p)
      p.speaker(nil); p.say("dispatch")
      if not p.flag("dispatch") then p.setFlag("dispatch") end
    end,
    adit = function(p)
      if p.flag("adit_open") then return end
      p.speaker(nil)
      if not (p.flag("beat_pik") and p.flag("beat_gate_crew")) then p.say("adit_locked"); return end
      p.setFlag("adit_open"); sound(p, 0x44)
      scene(p, "adit_scene", { { on = "cy_adit", frame = "medium", shake = 0.4, say = "adit_open" } }, { skip = false })
    end,
    talk_pik = function(p) if beat(p, "beat_pik", "i9.pik") then p.speaker(nil) end end,
    -- B1 THE OLD WORKINGS
    drifts_in = function(p)
      scene(p, "drifts_scene", { { on = { "dr_dock", "dr_board" }, frame = "wide", secs = 1.8, say = "drifts_in" } }, { skip = true })
    end,
    board = function(p) p.speaker(nil); p.say("route_board") end,
    note_olin = function(p) p.speaker(nil); p.say("note_olin") end,
    pts_a = function(p) points(p, "pts_a") end,
    pts_b = function(p) points(p, "pts_b") end,
    pts_c = function(p) points(p, "pts_c") end,
    brake = function(p)
      if p.flag("barricade") then return end
      p.speaker(nil); p.say("brake_look")
      if not p.yesno("brake_ask") then return end
      local ok = true
      for k, want in pairs(ROUTE) do if (p.var(k) == true) ~= want then ok = false end end
      sound(p, 0x3F)
      if not ok then
        if p.shot then p.shot({ on = "dr_buffer", frame = "medium", secs = 1.2 }) end
        p.say("cart_wrong") -- (the winch brings the cart back: the levers stay as they are, try again)
        return
      end
      p.setFlag("barricade")
      scene(p, "cart_scene", {
        { on = "dr_cart", frame = "medium", secs = 1.0 },
        { on = "dr_barricade", frame = "medium", shake = 1.0, say = "cart_right" },
      }, { skip = false })
      sound(p, 0x44)
    end,
    -- B1 THE HAULAGE DRIFT (dark)
    haulage_in = function(p)
      scene(p, "haulage_scene", { { on = "player", frame = "medium", secs = 1.2, say = "haulage_in" } }, { skip = true })
    end,
    lamp_board = function(p) p.speaker(nil); p.say("lamp_board") end,
    lamp_w = function(p) lamp(p, 1) end,
    lamp_m = function(p) lamp(p, 2) end,
    lamp_e = function(p) lamp(p, 3) end,
    talk_olin = function(p)
      p.speaker("olin")
      if p.flag("olin") then p.say("olin_after"); return end
      p.say("olin_chained")
      p.setFlag("olin"); sound(p, 0x3CA)
      p.say("olin_free")
    end,
    first_aid = function(p)
      p.speaker(nil); p.say("first_aid_look")
      if not p.flag("olin") then return end
      if p.yesno("first_aid_ask") then p.heal(); p.setFlag("first_aid"); p.say("first_aid_done") end
    end,
    incline = function(p) -- cpmine3: the boulder on the plate (i9.plate2) opens the cage; A at the lift rides it down (b2_open)
      p.speaker(nil)
      if p.flag("b2_open") then return end
      if not p.flag("plate2") then p.say("incline_wait"); return end
      p.setFlag("b2_open"); sound(p, 0x44)
      p.say("incline_ride")
    end,
    -- cpmine3: B2 THE GLOWING GALLERIES - C2 THE LIGHT THAT WEEPS (field scene; the 3D pass is MINE-4's), the PRISM ROAD
    -- (HmObstacles beam / mirror / receiver: the receiver latches i9.seal, the SEAL gate opens), the SINGING GROTTO (statue
    -- trial: wrong order resets, never a soft-lock; latches i9.chime -> the crystal wall), BETTE.
    galleries_in = function(p)
      scene(p, "galleries_scene", {
        { on = "player", frame = "medium", secs = 1.0, say = "galleries_in" },
        { on = { "gl_spire", "gl_crys_l1" }, frame = "wide", push = 0.4, secs = 2.0 },
        { on = "gl_scar1", frame = "medium", say = "galleries_scar" },
        { on = { "player", "rui" }, frame = "two", say = "galleries_rui", who = "rui" },
      }, { skip = true })
    end,
    prism_note = function(p) p.speaker(nil); p.say("prism_note") end,
    chime_tablet = function(p) p.speaker(nil); p.say("chime_tablet") end,
    talk_bette = function(p)
      p.speaker("bette")
      if p.flag("bette") then p.say("bette_after"); return end
      p.say("bette_chained"); p.setFlag("bette"); sound(p, 0x3CA); p.say("bette_free")
    end,
    -- THE FAR GALLERY: THE RIG (the empty ore cart rolled by hand onto the counterweight plate -> i9.rig, the rig gate swings
    -- clear), THE SLUICE CROSSING (cpmine5: watergate + boulder causeway, no HM; was SURF), TOMAS DELL, the B3 lift
    gallery2_in = function(p)
      scene(p, "gallery2_scene", { { on = { "g2_lift", "g2_rig" }, frame = "wide", secs = 1.8, say = "gallery2_in" } }, { skip = true })
    end,
    talk_tomas = function(p)
      p.speaker("tomas")
      if p.flag("tomas") then p.say("tomas_after"); return end
      p.say("tomas_chained"); p.setFlag("tomas"); sound(p, 0x3CA); p.say("tomas_free")
    end,
    seam_lift = function(p) -- cpmine4: Tomas freed (or the far bank reached) -> the B3 lift runs (i9.b3_open; the door to_seam)
      p.speaker(nil)
      if p.flag("b3_open") then return end
      if not p.flag("tomas") then p.say("seam_lift"); return end
      p.setFlag("b3_open"); sound(p, 0x44); p.say("seam_lift_go")
    end,
    -- cpmine4: B3 THE DROWNED SEAM - the PUMPS (GymMech14 tides; the generator's flag powers the drift pumps), the ORE CRANE
    -- (GymMech14 crane + consoles), REN + GUS's camp (the guarded rest point), the DIVERS' key -> the works lift (i9.b4_open)
    seam_in = function(p)
      scene(p, "seam_scene", {
        { on = "player", frame = "medium", secs = 1.0, say = "seam_in" },
        { on = { "sm_shore3", "sm_pump_s" }, frame = "wide", push = 0.3, secs = 1.6 },
        { on = { "player", "rui" }, frame = "two", say = "seam_rui", who = "rui" },
      }, { skip = true })
    end,
    generator = function(p)
      p.speaker(nil)
      if p.flag("b3_gen") then p.say("generator_running"); return end
      p.say("generator_look")
      if not p.yesno("generator_ask") then return end
      p.setFlag("b3_gen"); sound(p, 0x44)
      if p.shot then p.shot({ on = "sm_gen", frame = "medium", shake = 0.5, secs = 1.2 }) end
      p.say("generator_on")
    end,
    talk_ren = function(p)
      p.speaker("ren")
      if p.flag("ren") then p.say("ren_after"); return end
      p.say("ren_chained"); p.setFlag("ren"); sound(p, 0x3CA); p.say("ren_free")
    end,
    talk_gus = function(p)
      p.speaker("gus")
      if p.flag("gus") then p.say("gus_after"); return end
      p.say("gus_chained")
      if p.flag("ren") then p.setFlag("gus"); sound(p, 0x3CA); p.say("gus_after") end
    end,
    cot = function(p)
      p.speaker(nil)
      if not p.flag("ren") then p.say("cot_wait"); return end
      p.say("cot_look")
      if p.yesno("cot_ask") then p.heal(); p.say("cot_done") end
    end,
    lift_b4 = function(p)
      p.speaker(nil)
      if p.flag("b4_open") then return end
      if not p.flag("beat_divers") then p.say("lift_b4_wait"); return end
      p.setFlag("b4_open"); sound(p, 0x44); p.say("lift_b4_ride")
    end,
    -- cpmine4: B4 THE WORKS - THE SHUTDOWN, three steps in any order (conveyor / coolant / override) -> i9.shutdown: the press
    -- dies, the cradles open (the CHIMECHO gift), the blast door to the Heartvein unlocks. Every step can be looked at again;
    -- the coolant valves can be thrown back and forth; the override takes a LIGHT / RADIANT lead or the SUNSHARD (B2's lens).
    press_in = function(p)
      -- cpmine8: C3 THE REFINERY as a fully animated 3D cinematic (plus/mine/MineCine8); the SceneCam scene is the fallback
      if not p.flag("press_scene") and p.mineCine and p.mineCine("c3") then p.setFlag("press_scene"); return end -- cpmine8
      scene(p, "press_scene", {
        { on = "player", frame = "medium", secs = 1.0, say = "press_in" },
        { on = { "pr_conv1", "pr_press" }, frame = "wide", push = 0.4, secs = 2.0 },
        { on = "pr_press", frame = "medium", shake = 0.5, say = "press_slam" },
        { on = { "player", "rui" }, frame = "two", say = "press_rui", who = "rui" },
      }, { skip = true })
    end,
    talk_isolde = function(p)
      p.speaker("isolde")
      if p.flag("isolde") then p.say(p.flag("shutdown") and "isolde_done" or "isolde_after"); return end
      p.say("isolde_hi"); p.setFlag("isolde"); sound(p, 0x3CA); p.say("isolde_how")
    end,
    conveyor = function(p)
      p.speaker(nil)
      if p.flag("conveyor") then p.say("conveyor_stopped"); return end
      p.say("conveyor_look")
      if not p.flag("beat_press_crew") then p.say("conveyor_guarded"); return end
      if not p.yesno("conveyor_ask") then return end
      p.setFlag("conveyor"); sound(p, 0x3F)
      if p.shot then p.shot({ on = "pr_conv2", frame = "medium", secs = 1.2 }) end
      p.say("conveyor_stop")
      check_shutdown(p)
    end,
    coolant_a = function(p) valve(p, "coolant_a") end,
    coolant_b = function(p) valve(p, "coolant_b") end,
    gauge = function(p)
      p.speaker(nil)
      p.say("gauge_look", { a = p.var("coolant_a") == true and "PRESS" or "VATS", b = p.var("coolant_b") == true and "PRESS" or "VATS",
        conv = p.flag("conveyor") and "STOPPED" or "RUNNING", ovr = p.flag("override") and "OFF" or "ON" })
    end,
    override = function(p)
      p.speaker(nil)
      if p.flag("override") then p.say("override_done"); return end
      p.say("override_look")
      local light = p.lightLead and (p.lightLead() or 0) >= 1
      if not (light or p.flag("sunshard")) then p.speaker("rui"); p.say("override_need"); p.speaker(nil); return end
      if not p.yesno("override_ask") then return end
      p.setFlag("override"); sound(p, 0x3CA)
      scene(p, nil, { { on = "pr_press", frame = "medium", shake = 0.8, say = light and "override_light" or "override_shard" } }, { skip = false })
      check_shutdown(p)
    end,
    sunshard = function(p) -- B2's sunshaft lens: Rui charges a shard of crystal in the beam (needs the SEAL open: the beam ran)
      p.speaker(nil)
      if p.flag("sunshard") then p.say("lens_look"); return end
      p.say("lens_look")
      if not p.flag("seal") then return end
      p.speaker("rui"); p.say("sunshard_take"); p.speaker(nil)
      p.setFlag("sunshard"); sound(p, 0x3CA); p.say("got_sunshard")
    end,
    -- THE CRADLE HALL
    cradles_in = function(p)
      scene(p, "cradles_scene", {
        { on = { "cr_cradle1", "cr_cradle6" }, frame = "wide", push = 0.3, secs = 1.8, say = "cradles_in" },
        { on = { "player", "rui" }, frame = "two", say = "cradles_rui", who = "rui" },
      }, { skip = true })
    end,
    cradle = function(p)
      p.speaker(nil)
      if not p.flag("shutdown") then p.say("cradle_locked"); return end
      if p.flag("chimecho") then p.say("cradle_empty"); return end
      p.say("cradle_open")
      local got = p.givePokemon and p.givePokemon(411, 45) -- CHIMECHO (the disc's species row; the PC when the party is full)
      if got ~= false then p.setFlag("chimecho"); sound(p, 0x3CA); p.say("got_chimecho") end
    end,
    dispatch_board = function(p) p.speaker(nil); p.say("dispatch_board") end,
    ledger = function(p)
      p.speaker(nil)
      if p.flag("ledger") then p.say("ledger_again"); return end
      p.setFlag("ledger"); sound(p, 0x3CA); p.say("ledger_read")
    end,
    descent = function(p)
      if p.flag("b5_open") or not p.flag("shutdown") then return end
      p.setFlag("b5_open"); p.speaker(nil); p.say("descent_open")
    end,
    -- cpmine4: B5 THE HEARTVEIN - C4 CAIRN, the boss double, THE RELIGHT -> the collapse -> (MINE-5: the short playable cart
    -- ride) -> the sunset arrest in the claim yard -> the dawn: the LUMEN HEART (i9.lumen = quests/i9k.lua's key) + the MASTER
    -- BALL from DELL (once: master_gift; the bag full -> DELL keeps it in the yard until Wes comes back) -> i9.done
    heart_in = function(p)
      scene(p, "heart_scene", {
        { on = "ht_stone", frame = "wide", push = 0.5, secs = 2.2, say = "heart_in" },
        { on = { "ht_emit2", "ht_emit3" }, frame = "medium", secs = 1.4, say = "heart_emitters" },
        { on = "ht_cairn", frame = "medium", say = "cairn_reveal", who = "cairn" },
        { on = { "player", "rui" }, frame = "two", say = "heart_rui", who = "rui" },
      }, { skip = true })
    end,
    talk_cairn = function(p) if beat(p, "beat_cairn", "i9.cairn") then p.speaker("cairn"); p.say("cairn_after"); p.speaker(nil) end end,
    relight = function(p)
      p.speaker(nil)
      if p.flag("relit") then p.say("relight_after"); return end
      if not p.flag("beat_cairn") then p.say("relight_wait"); return end
      p.say("relight_look")
      if not p.yesno("relight_ask") then return end
      p.lock()
      local light = p.lightLead and (p.lightLead() or 0) >= 1
      -- cpmine8: C5 COLLAPSE (the relight, the overload, the cave-in, CAIRN's cart) as a 3D cinematic (plus/mine/MineCine8);
      -- the two SceneCam scenes stay as the fallback
      local cine = p.mineCine and p.mineCine("c5", { light = light }) -- cpmine8
      if cine then if p.fade then p.fade("out", 0) end; p.setFlag("relit") -- cpmine8
      else -- cpmine8
      scene(p, nil, {
        { on = { "player", "rui" }, frame = "two", say = light and "relight_light" or "relight_rui", who = "rui" },
        { on = "ht_stone", frame = "wide", push = 0.5, secs = 1.8, say = "relight_wave" },
      }, { skip = false })
      p.setFlag("relit"); sound(p, 0x3CA)
      scene(p, nil, {
        { on = "ht_emit1", frame = "medium", shake = 1.0, say = "collapse_1" },
        { on = { "ht_cart", "player" }, frame = "wide", shake = 1.2, say = "collapse_cairn" },
        { on = { "player", "rui" }, frame = "two", shake = 0.8, say = "collapse_go", who = "rui" },
      }, { skip = false })
      end -- cpmine8
      if p.fade then p.fade("out", 0.6) end
      -- cpmine7: THE ESCAPE - the short playable cart ride (plus:i9_escape, mine/MineCart7: lean between the twin tracks, a
      -- falling rock only shakes the cart; it always reaches the portal). The text beat stays as the fallback.
      local rode, hits = false, nil
      if p.mineCart then rode, hits = p.mineCart() end
      if rode then p.speaker(nil); p.say(hits == 0 and "ride_clean" or "ride_out") else p.say("cart_ride") end
      if p.warp then p.warp("plus:i9_claim", 1) end
      if p.fade then p.fade("in", 0.8) end
      scene(p, nil, {
        { on = { "cy_cairn", "i9_rhea" }, frame = "two", say = "arrest_spill" },
        { on = "i9_rhea", frame = "medium", say = "arrest_rhea", who = "rhea" },
        { on = "cy_cairn", frame = "medium", say = "arrest_cairn", who = "cairn" },
      }, { skip = false })
      p.setFlag("arrested")
      if p.fade then p.fade("out", 0.8) end
      p.say("dawn_card")
      if p.fade then p.fade("in", 0.8) end
      scene(p, "dawn_scene", {
        { on = { "i9_dell", "i9_tomas_yard" }, frame = "two", say = "dawn_reunion", who = "dell" },
        { on = { "player", "rui" }, frame = "two", say = "dawn_heart", who = "rui" },
      }, { skip = false })
      p.setFlag("lumen"); sound(p, 0x3CA); p.speaker(nil); p.say("got_lumen")
      p.speaker("dell"); p.say("dell_thanks")
      if not p.flag("master_gift") then
        if p.giveItem(1, 1) then p.setFlag("master_gift"); sound(p, 0x3CA); p.speaker(nil); p.say("got_master")
        else p.say("bag_full") end
      end
      p.setFlag("rewarded"); p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker("rui"); p.say("dawn_realgam"); p.speaker(nil)
      p.unlock()
    end,
    talk_rhea = function(p) p.speaker("rhea"); p.say("rhea_after") end,
    talk_cairn_cuffed = function(p) p.speaker("cairn"); p.say("cairn_cuffed") end,
    -- trainers met by sight run their battle from the room's npc rows; these mark the quest flags by name
    talk_brisco = function(p) beat(p, "beat_brisco", "i9.brisco") end,
    -- THE REWARD (MINE-4 sets `done` at the dawn epilogue after CAIRN's arrest): DELL in Pyrite gives the LUMEN HEART (MINE-4) and
    -- a MASTER BALL (USER 2026-12-26: "Should also be a master ball gift after completing the quest") - one time (master_gift),
    -- the bag full -> he keeps it until Wes comes back (the jingle + the "obtained" line from giveItem / got_master)
    talk_dell = function(p)
      p.speaker("dell")
      if not p.flag("done") then p.say("offer_hint"); return end
      if not p.flag("master_gift") then
        if not p.flag("rewarded") then p.say("dell_thanks"); p.setFlag("rewarded") end
        if p.giveItem(1, 1) then p.setFlag("master_gift"); sound(p, 0x3CA); p.speaker(nil); p.say("got_master")
        else p.say("bag_full") end
        return
      end
      p.say("dell_after")
    end,
  },
}
