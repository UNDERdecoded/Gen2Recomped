-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2, user 2026-12-26): MAIN chapter SV "SKYFALL" (docs/colosseum/COLOSSEUM_PLUS.md "SV
-- Skyfall"; plan scratch_claude/cplus/salv1/SALVAGE_PLAN.md, approved). USER: "In the game at the wreck have a main mission mid
-- game where they're recovering parts to try and rebuild it". USER CHOICES: after THE AERIE WRECK (cpwreck.done = the PSI TRACE
-- taken) AND the Under reached (disc flag 1086, READ ONLY: FLASH is offered, so it can gate the Underhull); REQUIRED before
-- Realgam's domes (the D4 turn-back line lands in SALVAGE-4, after MINE-4); the camp KEEPS the ship (no hijack: at FIRST LIGHT
-- the board's RECLAMATION UNIT attacks the camp, Wes repels them - COMMANDER STRAKE + AGENT SORREL double - and the rebuilt ship
-- stays at SKYFALL CAMP as a boardable hub with a FLY service); DR. ISCA leads the camp (post-game she moves on to RIMEWATCH).
-- The story: the AERIE's flight core still lives under the sand and is heating the desert. ISCA's crew wants it back in a
-- frame and flying. Wes recovers six parts; each one fitted changes the ship in the DRY DOCK (rooms/salv_camp.lua: one model
-- group per part, shown by its own flag - any order looks right).
-- This round (SALVAGE-2): the call, the camp + K1 SKYFALL, the PARTS BOARD, the fitting vignettes, THE LONG FURROW: the TRENCH
-- (T1 THE WINCH: two STRENGTH counterweights; T2 THE SANDSTORM CHANNEL: timed gusts, hull-plate shelters; ROCK SMASH clinker),
-- the GLASS NARROWS (a ROCK SMASH glass plug, SCRAPKING JUDD) and the IRON ROOST (R1 THE THREE FINS + the flock leader).
-- SALVAGE-3: the HUMMING HOLLOW (cells), K2 NIGHT RAID, the RECLAMATION DEPOT (nav + capsule). SALVAGE-4: the UNDERHULL (core),
-- K3 FIRST LIGHT, K4 THE ATTACK + the double, K5, rewards (AERIE PASS as the camp / ship pass), the ship hub, Realgam's line.
-- Puzzles never soft-lock: the winch's reset lever reloads the bay (boulders home, plates kept), gusts only push back to the
-- channel's mouth, a fled flock battle leaves the fin to try again, HM gates name the move.
local OFFER = { all = { { flag = "cpwreck.done" }, { discFlag = 1086 } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end -- (data files run sandboxed: no require)
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
-- the six parts: carried flag (p_*) -> fitted at the dock by ANSO (fit_*) -> its model group shows (rooms/salv_camp.lua)
local PARTS = { "plating", "fins", "cells", "nav", "capsule", "core" }
local REWARD = { plating = { 25, 1 }, fins = { 69, 1 },   -- MAX REVIVE (ISCA), PP UP (LIRA's)
  cells = { 200, 1 }, nav = { 2, 5 }, capsule = { 68, 2 } }   -- cpsalv7 (plan 3.5's table): LEFTOVERS, ULTRA BALL x5, RARE CANDY x2
-- cpsalv7: the four parts past the Furrow (SALVAGE-7; quest delivery: ISCA gives the three leads at once when the plating and the
-- fins are on - each place is named on the PARTS BOARD - and the core's lead once the other five are fitted):
--   POWER CELLS  THE HUMMING HOLLOW (rooms/salv_hollow.lua, behind the Narrows' east side cave): THE THREE SPIRES (strike them low
--                to high: tall, middle, short) drop the CELL RACK's static field, then its guardian (a wild battle)
--   NAV ARRAY    THE SKYFALL CLIMB's summit lookout: the RECLAMATION UNIT's survey cache - SURVEY CHIEF MARLO (a trainer), the crate
--   CAPSULE UNIT JUDD's stall at the camp: P8,000, or win it off him in a rematch (no soft-lock: the battle is always there)
--   FLIGHT CORE  the camp's crater: the COOLANT MANIFOLD (vent the hottest line first - the gauge board reads 640 / 910 / 380,
--                so 2, 1, 3; a wrong valve only blows steam and closes the lines again), then the DIG SHAFT's winch lifts the core
-- All six fitted -> FIRST LIGHT (K3) -> the RECLAMATION UNIT's attack (K4: COMMANDER STRAKE + AGENT SORREL, a double) -> K5 (the ship
-- stays: the AERIE PASS, quests/salvk.lua) -> salv.done.
local SPIRE_ORDER = { 3, 1, 2 }   -- cpsalv7: tall (3), middle (1), short (2)
local VALVE_ORDER = { 2, 1, 3 }   -- cpsalv7: 910, 640, 380
local function fitted(p)
  local n = 0
  for _, k in ipairs(PARTS) do if p.flag("fit_" .. k) then n = n + 1 end end
  return n
end
-- cpsalv3b: the dock's ship is THE AERIE whole (the cutscenes' mesh, plus/salv/SalvAerie; lens centre 0, 70, -335 in
-- rooms/salv_camp.lua) - the shots aim at points on it (the SALVAGE-3 stage props sc_dock_* / sc_hull are no longer placed)
local SPOT = {
  -- cpsalv4: plating = the wider breach's centre (SalvAerie.BREACH a 104, r 0.7 R; was -53, 97, -203, r 60)
  hull = { x = 0, y = 92, z = -335, r = 200 }, plating = { x = -33, y = 100, z = -203, r = 70 }, fins = { x = 0, y = 28, z = -163, r = 50 },
  cells = { x = 0, y = 56, z = -142, r = 70 }, nav = { x = 0, y = 130, z = -335, r = 80 }, capsule = { x = 0, y = 54, z = -170, r = 60 },
  core = { x = 0, y = 70, z = -88, r = 90 }, mouth = { x = 0, y = 150, z = -200, r = 260 },
}
-- the vignette: the crane swings the part in, sparks, the board lamp goes green (one template for every part)
local function vignette(p, part)
  -- cpsalv4: every bearing moved to the camp side (SceneCam: from 180 = the eye NORTH of the subject = inside the cave rock behind
  -- the ship / the board's back; seen in the real app: crane legs filling the frame, the dome hiding the breach, the board's back)
  scene(p, nil, {
    { on = { x = 236, y = 42, z = -150, id = "sc_crane_mid" }, frame = "wide", from = 340, elev = 12, dist = 220, secs = 0, hold = 0.3 },   -- cpsalv4: was medium from 200 (legs filled the frame); cpsalv6: aimed at the 80 u crane's middle (sc_crane at DX + 236, DZ + 20), dist 220 / elev 12 (was on sc_crane's foot, dist 170 / elev 22: the girder, trolley and hook were above the frame - SALVAGE-6 r1 f6_fit_030)
    { on = SPOT[part] or SPOT.hull, frame = "medium", from = 20, elev = 28, push = 0.6, secs = 1.6, say = "anso_fit_" .. part, who = "anso" },   -- cpsalv3b: was the stage prop sc_dock_<part>; cpsalv4: was from 160, elev 18
    { on = "sc_board", frame = "close", from = 0, elev = 12, secs = 0.9, shake = 0.2, say = "vignette_cheer" },   -- cpsalv4: was from 180
  }, { skip = true })
end
-- T1 THE WINCH: both counterweight plates (+ switch flags cw_w / cw_e, written by the switches) before the crank
local function winch(p)
  p.speaker(nil)
  if p.flag("p_plating") or p.flag("fit_plating") then p.say("winch_after"); return end
  p.say("winch_look")
  if not p.yesno("winch_ask") then return end
  local w, e = p.flag("cw_w"), p.flag("cw_e")
  sound(p, 0x3F)
  if not (w or e) then p.say("winch_none"); return end
  if not (w and e) then
    if p.shot then p.shot({ on = "tr_rib", frame = "medium", secs = 1.0 }) end
    p.say("winch_one"); return
  end
  p.setFlag("p_plating")
  scene(p, "winch_scene", {
    { on = "tr_winch", frame = "medium", from = 200, elev = 20, secs = 0 },   -- cpsalv2 r2: the lifted rib (tr_rib_up) once p_plating is set
    { on = "tr_rib_up", frame = "wide", from = 150, elev = 30, shake = 0.5, say = "winch_done" },
    { on = "tr_rib_up", frame = "close", from = 180, elev = 8, push = 0.7, secs = 1.4, say = "plating_got" },
  }, { skip = false })
  sound(p, 0x3CA)
end
-- R1 THE THREE FINS: each fin loosened starts a wild flock battle (the last: the leader); fled / lost = the fin waits
local function fin(p, i)
  local id = "fin_" .. i
  p.speaker(nil)
  if p.flag(id) then p.say("fin_done"); return end
  p.say("fin_look")
  if not p.yesno("fin_ask") then return end
  local left = 0
  for k = 1, 3 do if k ~= i and not p.flag("fin_" .. k) then left = left + 1 end end
  local r
  if left == 0 then
    p.say("fin_last_guard"); sound(p, 0x3E)
    r = p.wild and p.wild("dex_salv.roost_leader") or "won"
  else
    p.say("fin_flock")
    r = p.wild and p.wild("dex_salv.roost_flock") or "won"
  end
  if r ~= "won" then p.speaker(nil); p.say("fin_wait"); return end
  p.setFlag(id); sound(p, 0x44)
  p.speaker(nil); p.say("fin_free")
  if p.flag("fin_1") and p.flag("fin_2") and p.flag("fin_3") and not p.flag("p_fins") then
    p.setFlag("p_fins")
    scene(p, nil, { { on = "ro_nest", frame = "wide", from = 180, elev = 34, secs = 1.4, say = "fins_got" } }, { skip = true })
  end
end
-- cpsalv7: THE THREE SPIRES (the HUMMING HOLLOW): struck in SPIRE_ORDER they ring together and the CELL RACK's field drops; a wrong
-- one discharges and the hall goes quiet (the count starts again). The count is a var (salv.spire_n), so a reload starts it over.
local function spire(p, i)
  p.speaker(nil)
  p.say("spire_look_" .. i)
  if p.flag("cells_tuned") then p.say("spire_quiet"); return end
  if not p.flag("lead_cells") then return end
  if not p.yesno("spire_ask") then return end
  local n = tonumber(p.var("spire_n")) or 0
  if SPIRE_ORDER[n + 1] == i then
    n = n + 1
    sound(p, 0x44)
    if n >= #SPIRE_ORDER then
      p.setVar("spire_n", 0); p.setFlag("cells_tuned")
      if p.shot then p.shot({ on = "ho_rack", frame = "medium", from = 180, elev = 24, secs = 1.2, shake = 0.3 }) end
      p.say("spire_all")
    else
      p.setVar("spire_n", n); p.say("spire_ok_" .. n)
    end
  else
    p.setVar("spire_n", 0); sound(p, 0x3E)
    p.say("spire_wrong")
  end
end
-- the COOLANT MANIFOLD (the camp's crater): vent the lines hottest first (VALVE_ORDER); a wrong valve blows steam and every line closes
local function valve(p, i)
  p.speaker(nil)
  p.say("valve_look_" .. i)
  if p.flag("core_vented") then p.say("valve_open"); return end
  if not p.flag("lead_core") then return end
  if not p.yesno("valve_ask") then return end
  local n = tonumber(p.var("valve_n")) or 0
  if VALVE_ORDER[n + 1] == i then
    n = n + 1
    sound(p, 0x3F)
    if n >= #VALVE_ORDER then
      p.setVar("valve_n", 0); p.setFlag("core_vented")
      if p.shot then p.shot({ on = "cv_winch", frame = "medium", from = 250, elev = 20, secs = 1.2 }) end
      p.say("valve_all")
    else
      p.setVar("valve_n", n); p.say("valve_ok")
    end
  else
    p.setVar("valve_n", 0); sound(p, 0x3E)
    p.say("valve_wrong")
  end
end
-- cpsalv7: FIRST LIGHT (K3) -> THE ATTACK (K4: STRAKE + SORREL, a double; a whiteout ends the thread - their NPCs stay on the yard
-- and talking to them, ISCA or ANSO plays it again) -> K5 (the ship stays at the camp; the AERIE PASS) -> salv.done
local function finale(p)
  if p.flag("done") or fitted(p) < #PARTS then return false end
  scene(p, "k3_scene", {
    { on = SPOT.hull, frame = "wide", from = 10, elev = 16, dist = 380, secs = 0, hold = 0.6, say = "k3_dawn" },
    { on = SPOT.core, frame = "medium", from = 340, elev = 20, push = 0.5, secs = 2.0, say = "k3_core", who = "anso" },
    { on = SPOT.mouth, frame = "wide", from = 20, elev = 30, dist = 460, secs = 2.2, shake = 0.3, say = "k3_lift" },
    { on = "sc_isca", with = "player", frame = "two", from = 20, elev = 12, secs = 1.2, say = "k3_isca", who = "isca" },
  }, { skip = true, title = "FIRST LIGHT" })
  sound(p, 0x3E)
  p.setFlag("k4_scene")
  p.speaker(nil); p.say("k4_alarm")
  p.speaker("strake"); p.say("k4_strake")
  p.speaker("sorrel"); p.say("k4_sorrel")
  p.speaker("rui"); p.say("k4_rui")
  local r = p.trainer("strake")
  if r ~= "won" then p.speaker(nil); p.say("k4_again"); return false end
  p.speaker("strake"); p.say("k4_strake_lost")
  p.speaker("sorrel"); p.say("k4_sorrel_lost")
  scene(p, "k5_scene", {
    { on = SPOT.hull, frame = "wide", from = 350, elev = 14, dist = 340, secs = 0, hold = 0.5, say = "k5_ship" },
    { on = "sc_anso", with = "player", frame = "two", from = 340, elev = 14, secs = 1.2, say = "k5_anso", who = "anso" },
    { on = "sc_isca", with = "player", frame = "two", from = 20, elev = 12, secs = 1.4, say = "k5_isca", who = "isca" },
    { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "k5_rui", who = "rui" },
  }, { skip = true })
  p.setFlag("done")
  if not p.flag("rewarded") then
    p.setFlag("rewarded")   -- (quests/salvk.lua: the AERIE PASS is owned from this flag on)
    p.speaker(nil); p.say("aerie_pass_got"); sound(p, 0x3CA)
    p.speaker("isca"); p.say("k5_pass")
    p.giveItem(19, 1)   -- FULL RESTORE ... (+ the PASS) - a bag that can't take it still keeps the pass and the chapter
  end
  p.speaker(nil)
  p.setQuest("done")
  return true
end
return {
  kind = "quest",
  id = "salv",
  title = "Skyfall",
  type = "main",
  chapter = "SV",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:salv_camp", x = 0, z = -60, label = "salv.where" },
  giver = "isca",
  martApi = true, -- p.mart for JUDD's stall (assets/Buildings wraps this quest's scripts)
  -- SKYFALL CAMP's MOUTH on R15 (legends/LegendRoad roadMark + newDoor; LegendEntries reserves "salv:to_salv_camp" on R15): on the
  -- rider's right near the road's far end (road z 6,450; R15's line stands at x ~-44 there), 300 u off the road toward the
  -- wreck's western dunes, clear of R15's stops, trainers and finds. Opens with the chapter's offer; before it a plating
  -- wind-fence holds and the closed line plays.
  roadMark = {
    room = "plus:road_r15", door = "to_salv_camp", open = { any = { OFFER, { flag = "salv.told" } } },
    -- cpsalv3c (USER 2026-12-27: "make it more like a mountain your climbing"): the mouth now leads to THE SKYFALL CLIMB
    -- (rooms/salv_climb.lua, the trailhead) - the camp is at its top; the door key "to_salv_camp" is kept (LegendEntries' reservation)
    newDoor = { x = -344, y = 0, z = 6450, r = 14, h = 4000, to = { room = "plus:salv_climb", entry = 1 } },
    newEntry = { at = { -284, 0, 6450, 90 }, backDoor = { room = "plus:salv_climb", door = "to_road_r15" } },
    decor = {
      { "original.road_gate_post", -304, 6414, 90, 1.0 }, { "original.road_gate_post", -304, 6486, 90, 1.0 },
      { "original3.lantern_post", -280, 6390, 90, 1.0 }, { "salvage.shelter", -380, 6360, 70, 0.8 }, { "salvage.tent", -400, 6560, 100, 0.8 },
      { "aerie.scatter", -350, 6330, 30, 0.8 }, { "glasslab.shards", -390, 6520, 60, 0.6 },
    },
    sand = { { -330, 6450, 200 } },
    gate = { id = "salv_mouth_gate", piece = "original.road_barrier", x = -304, y = 0, z = 6450, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -304, z0 = 6390, z1 = 6510, depth = 40 } },
    trigger = { id = "salv_mouth_closed", x = -288, z = 6450, w = 14, d = 40, script = "salv.mouth_closed" },
  },
  roadAdds = {
    room = "plus:road_r15",
    obstacles = { { id = "salv_sign_r15", kind = "sign", x = -250, y = 0, z = 6540, f = 90, look = "salv.sign_mouth", piece = "original3.signpost_old" } },
  },
  -- cpsalv2 (USER 2026-12-26 via the coordinator: "quests are given when the story calls for them by email ... or when a person talks
  -- to the npc"): DR. ISCA's MAIL is the chapter's call (PlusMail, the moment the offer holds); each part's LEAD comes from a crew
  -- member (ISCA in K1: the plating; ANSO / LIRA: the fins) - the PARTS BOARD shows a lead only once someone has given it.
  mails = {
    { id = "call", from = "isca_name", subject = "mail_subject", body = "mail_body", when = OFFER },
  },
  flags = { "told", "asked", "k1_scene", "camp_in", "met_lira", "met_tully", "lead_plating", "lead_fins",
    "p_plating", "p_fins", "p_cells", "p_nav", "p_capsule", "p_core",
    "fit_plating", "fit_fins", "fit_cells", "fit_nav", "fit_capsule", "fit_core",
    "rw_plating", "rw_fins",
    "cw_w", "cw_e", "winch_scene", "trench_scene", "gust_scene", "narrows_scene", "roost_scene", "fin_1", "fin_2", "fin_3",
    "beat_nib_moss", "beat_rane", "beat_skiv", "beat_tempe", "beat_doyle", "beat_judd",
    "done", "rewarded",
    "hoist_cw", "climb_scene", "met_desh",   -- cpsalv3c: THE SKYFALL CLIMB (the hoist's cage plate, the arrival, the rigger)
    -- cpsalv7: the four parts past the Furrow + the finale
    "lead_cells", "lead_nav", "lead_capsule", "lead_core", "rw_cells", "rw_nav", "rw_capsule",
    "hollow_scene", "cells_tuned", "beat_hollow", "beat_marlo", "beat_judd2", "capsule_bought", "core_vented", "core_scene",
    "beat_strake", "k3_scene", "k4_scene", "k5_scene" },
  speakers = {
    isca = { name = "isca_name", npc = "sc_isca" }, anso = { name = "anso_name", npc = "sc_anso" }, lira = { name = "lira_name", npc = "sc_lira" },
    tully = { name = "tully_name", npc = "sc_tully" }, kit = { name = "kit_name", npc = "sc_kit" }, judd = { name = "judd_stall_name", npc = "sc_judd" },
    rui = { name = "rui_name" }, radio = { name = "radio_name" },
    desh = { name = "desh_name", npc = "cl_desh" },   -- cpsalv3c: the rigger at THE SKYFALL CLIMB's hoist
    marlo = { name = "marlo_name", npc = "cl_marlo" },   -- cpsalv7: the survey cache's guard (the climb's summit lookout)
    strake = { name = "strake_name", npc = "sc_strake" }, sorrel = { name = "sorrel_name", npc = "sc_sorrel" },   -- cpsalv7: K4
  },
  steps = {
    { id = "told", text = "step_told", flag = "camp_in", where = { room = "plus:road_r15", x = -260, z = 6500 } },
    { id = "camp", text = "step_camp", flag = "k1_scene", where = { room = "plus:salv_camp", x = -60, z = -40 } },
    { id = "plating", text = "step_plating", flag = "fit_plating", where = { room = "plus:salv_trench", x = 210, z = -100 } },
    { id = "fins", text = "step_fins", flag = "fit_fins", where = { room = "plus:salv_roost", x = 0, z = -200 } },
    -- cpsalv7 (was one step "more" on flag done, which nothing set): ISCA's leads, the four parts, then FIRST LIGHT
    { id = "leads", text = "step_leads", flag = "lead_cells", where = { room = "plus:salv_camp", x = -80, z = -84 } },
    { id = "cells", text = "step_cells", flag = "fit_cells", where = { room = "plus:salv_hollow", x = 10, z = -130 } },
    { id = "nav", text = "step_nav", flag = "fit_nav", where = { room = "plus:salv_climb", x = -30, z = -334 } },
    { id = "capsule", text = "step_capsule", flag = "fit_capsule", where = { room = "plus:salv_camp", x = 232, z = -40 } },
    { id = "core", text = "step_core", flag = "fit_core", where = { room = "plus:salv_camp", x = -268, z = -335 } },
    { id = "light", text = "step_light", flag = "done", where = { room = "plus:salv_camp", x = -80, z = -84 } },
  },
  scripts = {
    -- the call: the first idle frame in Phenac / Pyrite / Agate once the wreck is done and the Under reached (overlays *_salv)
    told = function(p)
      if p.flag("told") then return end
      p.setFlag("told"); p.setFlag("asked")
      if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
      p.lock()
      p.speaker(nil); p.say("radio_crackle"); sound(p, 0x3CA)
      p.speaker("radio"); p.say("radio_call")
      p.speaker("rui"); p.say("rui_radio")
      p.speaker(nil)
      p.unlock()
    end,
    -- R15's mouth (the roadMark's closed line)
    mouth_closed = function(p)
      if not (p.flag("told") or (p.flag("cpwreck.done") and p.discFlag(1086))) then p.speaker(nil); p.say("mouth_closed") end
    end,
    -- cpsalv3c: THE SKYFALL CLIMB (rooms/salv_climb.lua) - the first step on the trail: look up the climb, RUI's line (once)
    climb_in = function(p)
      if p.flag("climb_scene") then return end
      scene(p, "climb_scene", {
        { on = { x = 150, y = 104, z = -330, r = 120 }, frame = "wide", from = 180, elev = 30, dist = 560, secs = 0, hold = 0.8, say = "climb_in" },
        { on = { x = -200, y = 64, z = -12, r = 60 }, frame = "medium", from = 160, elev = 20, secs = 1.6, hold = 0.3, say = "climb_hoist" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_climb", who = "rui" },
      }, { skip = true })
    end,
    -- DESH, the rigger at the hoist: what the hoist needs, then thanks
    talk_desh = function(p)
      p.speaker("desh")
      if not p.flag("met_desh") then p.setFlag("met_desh") end
      if p.flag("hoist_cw") or p.flag("camp_in") then p.say("desh_running"); return end
      p.say("desh_hello")
      p.say("desh_hint")
    end,
    -- K1 SKYFALL: over the dune rim -> the camp and the dry dock against the wreck's rotor ring -> push in on the hull ->
    -- ISCA turns from the parts board -> the six empty slots -> RUI -> ANSO
    camp_in = function(p)
      if not p.flag("told") then p.setFlag("told"); p.setFlag("asked"); if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end end
      p.setFlag("camp_in")
      scene(p, "k1_scene", {
        -- cpsalv4: bearings mirrored to the camp side (from 150-230 put the eye north = inside the cave rock behind the ship:
        -- brown walls / shell close-ups in the real app); the breach close-up looks down into it
        { on = SPOT.mouth, frame = "wide", from = 30, elev = 14, dist = 520, secs = 0, hold = 0.6, say = "k1_rim" },   -- cpsalv3b: the crater's mouth (was the wreck ring sc_ring); cpsalv4: was from 150, elev 8
        { on = SPOT.hull, pan = "sc_cradle", frame = "wide", from = 10, elev = 16, dist = 360, secs = 2.6, hold = 0.3, say = "k1_dock" },   -- cpsalv3b: SPOT.* (was sc_hull); cpsalv4: was from 170; cpsalv5: dist 360, elev 16 (was the wide frame's own distance at elev 26: the eye sat out in the crater's rock / under the hole - dark frames, SALVAGE-4 k1p2_03, SALVAGE-5 k1gc s4_k1_02-03)
        { on = SPOT.hull, frame = "medium", from = 340, elev = 14, push = 0.55, secs = 2.0 },   -- cpsalv4: was from 200
        { on = "sc_isca", with = "player", frame = "two", from = 20, elev = 12, secs = 1.4, say = "k1_isca", who = "isca" },   -- cpsalv4: was from 160
        { on = SPOT.plating, frame = "close", from = 330, elev = 26, secs = 1.2, say = "k1_core", who = "isca" },   -- cpsalv4: was from 230, elev 10
        { on = "sc_isca", frame = "close", from = 30, elev = 10, secs = 1.0, say = "k1_plan", who = "isca" },   -- cpsalv4: was from 150
        { on = "sc_board", frame = "close", from = 0, elev = 8, push = 0.7, secs = 1.4, say = "k1_board", who = "isca" },   -- cpsalv4: was from 180
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "k1_rui", who = "rui" },
        { on = "sc_anso", with = "player", frame = "two", from = 340, elev = 14, secs = 1.2, say = "k1_anso", who = "anso" },   -- cpsalv4: was from 200
      }, { skip = true, title = "SKYFALL" })
      p.setFlag("lead_plating") -- cpsalv2: ISCA's K1 lines name the plating's place (the Long Furrow's trench)
    end,
    talk_isca = function(p)
      p.speaker("isca")
      if not p.flag("k1_scene") then p.say("isca_hello"); return end
      for _, k in ipairs({ "plating", "fins", "cells", "nav", "capsule" }) do   -- cpsalv7: + cells / nav / capsule
        if p.flag("fit_" .. k) and not p.flag("rw_" .. k) then
          p.say("isca_" .. k)
          local r = REWARD[k]
          if p.giveItem(r[1], r[2]) then p.setFlag("rw_" .. k); sound(p, 0x3CA) else p.say("bag_full") end
          p.speaker("isca")
        end
      end
      local n = fitted(p)
      -- cpsalv7: the leads (the plating + the fins on -> the three far parts at once; the other five on -> the core), the finale
      if p.flag("fit_plating") and p.flag("fit_fins") and not p.flag("lead_cells") then
        p.setFlag("lead_cells"); p.setFlag("lead_nav"); p.setFlag("lead_capsule")
        p.say("isca_leads"); sound(p, 0x3CA); return
      end
      if n == #PARTS - 1 and not p.flag("fit_core") and not p.flag("lead_core") then
        p.setFlag("lead_core"); p.say("isca_lead_core"); sound(p, 0x3CA); return
      end
      if n >= #PARTS and not p.flag("done") then finale(p); return end
      if p.flag("done") then p.say("isca_after")
      elseif p.flag("lead_core") and not p.flag("p_core") and not p.flag("fit_core") then p.say("isca_core_hint")
      elseif n >= 2 and p.flag("lead_cells") then p.say("isca_progress", { n = n })
      elseif n >= 2 then p.say("isca_more") elseif n > 0 then p.say("isca_progress", { n = n }) else p.say("isca_hello") end
    end,
    talk_anso = function(p)
      p.speaker("anso")
      local any = false
      for _, k in ipairs(PARTS) do
        if p.flag("p_" .. k) and not p.flag("fit_" .. k) then
          any = true
          if p.yesno("anso_fit_ask") then
            p.setFlag("fit_" .. k); sound(p, 0x44)
            vignette(p, k)
            p.speaker("anso")
            if k == "plating" and not p.flag("lead_fins") then p.setFlag("lead_fins"); p.say("anso_lead_fins") end -- cpsalv2: the next lead
          end
        end
      end
      if fitted(p) >= #PARTS and not p.flag("done") then finale(p); return end   -- cpsalv7: the last part on -> FIRST LIGHT
      if not any then if p.flag("done") then p.say("anso_after") elseif fitted(p) == 0 and not (p.flag("p_plating") or p.flag("p_fins")) then p.say("anso_hello") else p.say("anso_nothing") end end
    end,
    finale = function(p) if not finale(p) and not p.flag("done") then p.speaker(nil); p.say("k4_wait") end end,   -- cpsalv7: STRAKE / SORREL on the yard
    talk_lira = function(p)
      p.speaker("lira")
      if not p.flag("met_lira") then p.setFlag("met_lira"); p.say("lira_hello") end
      if not p.flag("p_plating") and not p.flag("fit_plating") then p.say("lira_hint_winch"); p.say("lira_hint_gust")
      elseif not p.flag("p_fins") and not p.flag("fit_fins") then p.setFlag("lead_fins"); p.say("lira_hint_fins") -- cpsalv2: LIRA gives the fins' lead too
      elseif p.flag("lead_cells") and not p.flag("p_cells") and not p.flag("fit_cells") then p.say("lira_hint_spires")   -- cpsalv7
      elseif p.flag("lead_core") and not p.flag("p_core") and not p.flag("fit_core") then p.say("lira_hint_valves")      -- cpsalv7
      else p.say("lira_done") end
    end,
    talk_tully = function(p)
      p.speaker("tully")
      if not p.flag("met_tully") then p.setFlag("met_tully") end
      p.say("tully_hello")
      if p.yesno("rest") then p.heal(); p.say("rested") end
      if p.yesno("save") then if p.save() then p.say("saved") else p.say("not_saved") end end
      p.say("tully_bye")
    end,
    -- THE PARTS BOARD (KIT): each part's state - fitted / at camp / its lead / not found yet
    board = function(p)
      p.speaker(nil); p.say("kit_board")
      local lines = {}
      for _, k in ipairs(PARTS) do
        local st = p.flag("fit_" .. k) and "fitted" or (p.flag("p_" .. k) and "found") or (p.flag("lead_" .. k) and "lead") or "unknown" -- cpsalv2: leads come from the crew; cpsalv7: every part's lead (ISCA gives the far four)
        lines[#lines + 1] = "pb_" .. k .. "_" .. st
      end
      p.say(lines)
    end,
    talk_kit = function(p)
      p.speaker("kit")
      if p.flag("lead_nav") and not p.flag("p_nav") and not p.flag("fit_nav") then p.say("kit_nav_hint"); return end   -- cpsalv7
      p.say("kit_hello")
    end,
    talk_judd = function(p)
      p.speaker("judd")
      -- cpsalv7: THE CAPSULE UNIT - P8,000, or a rematch for it (the battle is always there: never a soft-lock)
      if p.flag("lead_capsule") and not p.flag("p_capsule") and not p.flag("fit_capsule") then
        p.say("judd_capsule")
        local c = p.ask and p.ask("judd_capsule_ask", { "judd_opt_pay", "judd_opt_fight", "judd_opt_no" }) or 3
        local got = false
        if c == 1 then
          if p.railPay and p.railPay(8000) then got = true; p.setFlag("capsule_bought") else p.speaker("judd"); p.say("judd_no_cash") end
        elseif c == 2 then
          p.say("judd_rematch")
          local r = p.trainer("judd2")
          p.speaker("judd")
          if r == "won" then got = true; p.say("judd_rematch_lost") else p.say("judd_rematch_won") end
        else p.say("judd_think") end
        if got then
          p.setFlag("p_capsule"); sound(p, 0x44)
          scene(p, nil, { { on = "sc_stall", frame = "medium", from = 300, elev = 20, secs = 1.2, say = "capsule_got" } }, { skip = true })
          p.speaker("judd"); p.say("judd_bye")
        end
        return
      end
      p.say("judd_hello")
      if p.mart then p.mart(7) end
      p.speaker("judd"); p.say("judd_bye")
    end,
    dock = function(p)
      p.speaker(nil); p.say("dock_look")
      if p.flag("fit_plating") then p.say("dock_plating") end
      if p.flag("fit_fins") then p.say("dock_fins") end
      for _, k in ipairs({ "cells", "nav", "capsule", "core" }) do if p.flag("fit_" .. k) then p.say("dock_" .. k) end end   -- cpsalv7
    end,
    -- cpsalv7: THE HUMMING HOLLOW (rooms/salv_hollow.lua) - THE THREE SPIRES, then the CELL RACK's guardian
    hollow_in = function(p)
      scene(p, "hollow_scene", {
        { on = { x = 10, y = 30, z = -40, r = 110 }, frame = "wide", from = 180, elev = 30, dist = 360, secs = 0, hold = 0.8, say = "hollow_in" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_hollow", who = "rui" },
      }, { skip = true })
    end,
    spire_1 = function(p) spire(p, 1) end,
    spire_2 = function(p) spire(p, 2) end,
    spire_3 = function(p) spire(p, 3) end,
    rack = function(p)
      p.speaker(nil)
      if p.flag("p_cells") or p.flag("fit_cells") then p.say("rack_empty"); return end
      if not p.flag("cells_tuned") then p.say("rack_field"); return end
      p.say("rack_look")
      if not p.yesno("rack_ask") then return end
      p.say("rack_guard"); sound(p, 0x3E)
      local r = p.wild and p.wild("dex_salv.hollow_guard") or "won"
      if r ~= "won" then p.speaker(nil); p.say("rack_wait"); return end
      p.setFlag("beat_hollow"); p.setFlag("p_cells"); sound(p, 0x44)
      scene(p, nil, { { on = "ho_rack", frame = "medium", from = 180, elev = 24, secs = 1.4, say = "cells_got" } }, { skip = true })
    end,
    -- cpsalv7: THE SKYFALL CLIMB's summit lookout - the NAV ARRAY's crate (SURVEY CHIEF MARLO first, if Wes slipped past him)
    nav_crate = function(p)
      p.speaker(nil)
      if p.flag("p_nav") or p.flag("fit_nav") then p.say("nav_crate_gone"); return end
      p.say("nav_crate_look")
      if not p.flag("lead_nav") then return end
      -- (s7a real app: a p.trainer here raced MARLO's own sight flow and left the runner stuck - his battle is the NPC's: sight / A)
      if not p.flag("beat_marlo") then p.speaker("marlo"); p.say("marlo_stop"); return end
      if not p.yesno("nav_crate_ask") then return end
      p.setFlag("p_nav"); sound(p, 0x44)
      scene(p, "nav_scene", { { on = { x = -38, y = 110, z = -352, r = 40 }, frame = "medium", from = 160, elev = 24, secs = 1.4, say = "nav_got" } }, { skip = true })
    end,
    -- cpsalv7: SKYFALL CAMP's crater - the COOLANT MANIFOLD, then the DIG SHAFT's winch brings up the FLIGHT CORE
    valve_1 = function(p) valve(p, 1) end,
    valve_2 = function(p) valve(p, 2) end,
    valve_3 = function(p) valve(p, 3) end,
    gauges = function(p) p.speaker(nil); p.say("gauges_look"); if p.flag("core_vented") then p.say("gauges_cold") end end,
    core_lift = function(p)
      p.speaker(nil)
      if p.flag("p_core") or p.flag("fit_core") then p.say("lift_after"); return end
      if not p.flag("lead_core") then p.say("lift_look"); return end
      if not p.flag("core_vented") then p.say("lift_hot"); return end
      if not p.yesno("lift_ask") then return end
      sound(p, 0x3F)
      p.setFlag("p_core")
      scene(p, "core_scene", {
        { on = "cv_winch", frame = "medium", from = 250, elev = 18, secs = 0, hold = 0.4, say = "lift_run" },
        -- cpsalv8: a CUT (secs 0 + hold), was a 1.6 s move from the winch's eye (159, 32, -365) to this one (148, 190, 169): the
        -- straight path ran through the crater wall and the AERIE's yellow rotor ring = the grey + full-screen yellow frames (s8a/s8b)
        -- aimed at the DIG SHAFT (where the core comes up; was SPOT.core on the ship's bow, so the shot never showed it), from due
        -- south: the line of sight stays at x 250 > the rotor ring's 247 (eye 250, 144, -86 inside the crater's 380)
        { on = { x = 250, y = 30, z = -320, id = "sc_core_shaft" }, frame = "wide", from = 0, elev = 26, dist = 260, shake = 0.4, secs = 0, hold = 0.6, say = "core_up" },
        -- cpsalv8: a cut from the east-south-east (was a 1.0 s move on yaw 0 that ran under the ring and ended at 218, 31, -266 -
        -- inside the ring's radius, the ring filling the frame)
        { on = { "player", "rui" }, frame = "two", from = 60, secs = 0, hold = 0.3, say = "rui_core", who = "rui" },
      }, { skip = true })
    end,
    mast = function(p) p.speaker(nil); p.say("mast_look") end,
    tractor = function(p) p.speaker(nil); p.say("tractor_look") end,
    -- THE TRENCH
    trench_in = function(p)
      scene(p, "trench_scene", { { on = "tr_rib", frame = "wide", from = 180, elev = 30, dist = 420, secs = 0, hold = 0.8, say = "trench_in" } }, { skip = true })
    end,
    winch = winch,
    winch_reset = function(p)
      p.speaker(nil); p.say("winch_reset_look")
      if p.flag("p_plating") or p.flag("fit_plating") then return end
      if p.yesno("winch_reset_ask") then
        p.say("winch_reset_done")
        if p.warp then p.warp("plus:salv_trench", 3) end -- (the bay reloads: the boulders home; a pressed plate stays pressed)
      end
    end,
    gust_in = function(p)
      scene(p, "gust_scene", { { on = "tr_gust_mouth", frame = "wide", from = 180, elev = 26, secs = 0, hold = 0.6 },
        { on = { "player", "rui" }, frame = "two", secs = 0.9, say = "gust_scene", who = "rui" } }, { skip = true })
    end,
    -- THE NARROWS / THE ROOST
    narrows_in = function(p)
      scene(p, "narrows_scene", { { on = "na_spire", frame = "wide", from = 190, elev = 30, dist = 380, secs = 0, hold = 0.8, say = "narrows_in" } }, { skip = true })
    end,
    roost_in = function(p)
      scene(p, "roost_scene", {
        { on = "ro_nest", frame = "wide", from = 180, elev = 36, dist = 420, secs = 0, hold = 0.6, say = "roost_in" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_roost", who = "rui" },
      }, { skip = true })
    end,
    fin_1 = function(p) fin(p, 1) end,
    fin_2 = function(p) fin(p, 2) end,
    fin_3 = function(p) fin(p, 3) end,
  },
}
