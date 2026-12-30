-- COLOSSEUM+ RAYQUAZA round 5: chapter E13 "The Collector" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E13, 8 LQ17, 9 #23,
-- 31.14). Gate: the E2-E8 major beats (e2..e8.done) + E17 done - DIRECTOR THANE escaped the Umbral Works with the SHIPPING
-- LEDGER, and the ledger names the crawler's loop. THE COLLECTOR - the Cipher remnant's leader (original, admin rank) - runs
-- the remnant from a SAND-CRAWLER, a moving fortress that crosses the desert west of R1 (plus/spire/CrawlerField).
--   THE SCOURED FLATS (plus:e13_flats): the crawler drives its loop. Its scout NIX bolts (THE CHASE: from the camp to the
--     west dunes into the south-west pocket - cornered, a battle) and drops the SIGNAL LAMP (LQ17's key) + his note.
--     THE SIGNAL POSTS: the driver stops only for a beam that meets him head-on - turn a post's lens to face the oncoming
--     crawler, light it; parked, the stern ramp comes down (the boarding door).
--   THE CARGO HOLD: the FREIGHT LIFT (a STRENGTH crate on its plate raises the forward hatch), DECKHAND ROOK, the caged cargo.
--   THE ENGINE DECK: THE STEAM BANKS (jets on a beat; a valve wheel before each bank shuts it), BRASK one last time.
--   THE TOP DECK: the desert going by; THE CARGO WELL's catwalk in the crawler's gusts (cargo nets' lee); VESK one last time.
--   THE VAULT ANTECHAMBER: THE VAULT CODE - three plates in darkness only the UMBRAL LENS reads (`e17.key`), the door's
--     three dials; the VAULT KEEPERS ODILE and MARSH.
--   THE VAULT: the COLLECTOR with SHADOW MEW (LQ17 - its scripts), DIRECTOR THANE; the Collector escapes out of the bow; the
--     prototype master tank, EMPTY AND SHATTERED - SUBJECT 150 broke out (E14's lead). Rewards: MASTER BALL, the COLLECTOR's
--     COAT (the outfit - a key item, + row 0x7E6A), the cargo freed.
-- Cutscenes: SceneCam (shots on subjects). Never a soft-lock: every crate, lens, dial and wheel turns back; the crawler stays
-- parked once stopped; every door back stays open.
-- cpcred1 (user 2026-12-26: "make it so mew and mewtwo are the first ones you rescue pre credits"): E13 moved into the main
-- story's window - Mt. Battle's chapter under way (disc flag 1071, READ ONLY) + HM02 STRENGTH (`hm_strength.done`) + the RIVET
-- BADGE (2: the field use the hold's crates need), while the credits have NOT rolled (levels 34-41, trainers/e13 + lq17).
-- A save already past the credits keeps the old post-game gate (OFFER_LATE). `e13.asked` keeps a started chapter open.
local OFFER_EARLY = { all = { { credits = false }, { discFlag = 1071 }, { flag = "hm_strength.done" }, { badges = 2 }, { flag = "cpwreck.key" } } } -- cpcred1 (+ THE AERIE WRECK's TRACKING LOG: the wreck's records lead to the crawler, quests/cpwreck.lua)
local OFFER_LATE = { all = { { credits = true }, { flag = "e2.done" }, { flag = "e3.done" }, { flag = "e4.done" }, { flag = "e5.done" }, { flag = "e6.done" },
  { flag = "e7.done" }, { flag = "e8.done" }, { flag = "e17.done" } } } -- cpcred1 (was OFFER)
local OFFER = { any = { OFFER_EARLY, OFFER_LATE, { flag = "e13.asked" } } } -- cpcred1
local DIALS = { "CROWN", "SCALE", "KEY", "EYE" }
local CODE = { 3, 1, 4 } -- KEY, CROWN, EYE (the plates: 1 = the first dial's, ...)
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
local function start(p)
  if not p.flag("asked") then
    p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end
    -- cpcred1: begun before the credits = the new story's lines (plus/intro/CpcLore reads `e13.early`)
    local rolled = false
    if p.discFlag then local okD, v = pcall(p.discFlag, 1144); rolled = okD and v == true end
    if not rolled then p.setFlag("early") end
  end
end
-- a SIGNAL POST: its lens (turn it a quarter), then light it with the SIGNAL LAMP
local function post(p, id)
  if p.flag("boarded") then return end -- (spent: plus/ux/ObjectHints reads this guard)
  p.speaker(nil)
  local lens, face = 0, "north"
  if p.crawlerLens then lens, face = p.crawlerLens(id) end
  p.say("post_look", { face = face and face:upper() or "?" })
  if not p.flag("key") then p.say("post_nolamp"); return end
  if p.crawlerParked and p.crawlerParked() then p.say("post_parked"); return end
  if p.yesno("post_turn_ask") then
    if p.crawlerLens then lens, face = p.crawlerLens(id, true) end
    sound(p, 0x47)
    p.say("post_turned", { face = face and face:upper() or "?" })
  end
  if not p.yesno("post_light_ask") then return end
  local headOn = p.crawlerLight and p.crawlerLight(id)
  sound(p, 0x3CA)
  p.say("post_lit")
  if not headOn then p.say("post_wrong_way") else p.say("post_head_on") end
end
local function dial(p, i, arg)
  if p.flag("code_open") then return end -- (spent)
  if arg and not arg.byA then return end -- (A only: walking along the door must not turn a dial - plus/ux ObjectPrompts' A hook)
  p.speaker(nil)
  local v = p.var("dial" .. i) or 1
  p.say("dial_look", { n = i, sym = DIALS[v] })
  if not p.yesno("dial_ask") then return end
  v = v % 4 + 1
  p.setVar("dial" .. i, v)
  sound(p, 0x47)
  p.say("dial_turned", { n = i, sym = DIALS[v] })
  for k = 1, 3 do if (p.var("dial" .. k) or 1) ~= CODE[k] then p.say("dial_not_yet"); return end end
  p.setFlag("code_open")
  sound(p, 0x3CA)
  play(p, nil, {
    { on = "e13_dials", frame = "medium", from = 0, elev = 20, shake = 0.5, say = "code_open" },
    { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_code" },
  })
end
local function plate(p, i)
  p.speaker(nil)
  -- cpcred1: before the credits the UMBRAL LENS (E17, post-game) does not exist yet - the scout's SIGNAL LAMP (`e13.key`)
  -- reads the plates in that story (CpcLore swaps the lines)
  if not (p.flag("e17.key") or (p.flag("early") and p.flag("key"))) then p.say("plate_dark"); return end
  p.setFlag("plate" .. i)
  p.say("plate_lens")
  p.say("plate" .. i)
end
return {
  kind = "quest",
  id = "e13",
  title = "The Collector",
  type = "main",
  chapter = "E13",
  legendKeyOf = "lq17",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = -640, z = 10520, label = "e13.where" },
  -- the outfit (doc: E13's rewards "a Master Ball; an outfit"): THE COLLECTOR's COAT, a key item (plus/legends/LegendKeys'
  -- item pattern, + row 0x7E6A), owned once LQ17 is through (lq17.key - set when the coat is taken in the vault)
  legendKey = { item = "collector_coat", row = 0x7E6A, quest = "lq17", keep = {} },
  -- the way in: the flats' track off R1's long road, west of the SABLE FLATS relay hut (legends/LegendKeys roomAdds)
  roomAdds = {
    { room = "plus:road_r1",
      doors = { { id = "to_e13_flats", x = -640, y = 0, z = 10520, r = 16, h = 4000, to = { room = "plus:e13_flats", entry = 1 }, when = OFFER } },
      entries = { { key = "e13_flats", at = { -600, 0, 10520, 90 }, backDoor = { room = "plus:e13_flats", door = "to_road" } } },
      props = {
        { id = "e13_r1_sign", piece = "original3.signpost_old", x = -612, y = 0, z = 10490, f = 270, scale = 1.2 },
        { id = "e13_r1_ruts", piece = "desert.rock_flat_a", x = -680, y = 0, z = 10560, f = 0, scale = 1.4, solid = false },
      } },
  },
  flags = { "asked", "flats_scene", "chase1", "chase2", "beat_nix", "nix_gone", "key", "note", "park_w", "park_n", "park_e", "boarded", "hold_scene",
    "hatch", "beat_rook", "engine_scene", "valve_a", "valve_b", "beat_brask", "brask_gone", "deck_scene", "beat_vesk", "vesk_gone", "keepers_scene",
    "plate1", "plate2", "plate3", "code_open", "vault_scene", "tank", "done", "early" }, -- cpcred1: + early
  speakers = {
    rui = { name = "rui_name" },
    nix = { name = "nix_name", npc = "e13_nix3" },
    brask = { name = "brask_name", npc = "e13_brask" },
    vesk = { name = "vesk_name", npc = "e13_vesk" },
    thane = { name = "thane_name", npc = "e13_thane" },
    collector = { name = "collector_name", npc = "e13_collector" },
  },
  steps = {
    { id = "flats", text = "step_flats", flag = "asked", where = { room = "plus:road_r1", x = -640, z = 10520 } },
    { id = "nix", text = "step_nix", flag = "beat_nix", where = { room = "plus:e13_flats", x = 170, z = 372 } },
    { id = "board", text = "step_board", flag = "boarded", where = { room = "plus:e13_flats", x = -392, z = -40 } },
    { id = "hatch", text = "step_hatch", flag = "hatch", where = { room = "plus:e13_hold", x = -120, z = -120 } },
    { id = "brask", text = "step_brask", flag = "beat_brask", where = { room = "plus:e13_engine", x = 0, z = -196 } },
    { id = "vesk", text = "step_vesk", flag = "beat_vesk", where = { room = "plus:e13_deck", x = 0, z = -200 } },
    { id = "code", text = "step_code", flag = "code_open", where = { room = "plus:e13_keepers", x = 0, z = -206 } },
    { id = "collector", text = "step_collector", flag = "done", where = { room = "plus:e13_vault", x = 0, z = -170 } },
  },
  scripts = {
    -- THE SCOURED FLATS: the crawler on its loop (SCENE 1)
    flats_in = function(p)
      start(p)
      local at = p.crawlerAt and p.crawlerAt() or nil
      play(p, "flats_scene", {
        { on = at or "e13_skiff", frame = "wide", from = 20, elev = 18, dist = 420, fixed = true, secs = 2.6, say = "flats_arrive" },
        { on = "e13_nix1", frame = "medium", from = 100, elev = 16, secs = 1.4, say = "flats_scout" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_flats" },
      }, { title = "e13.title_flats" })
    end,
    -- THE CHASE: NIX bolts twice, then is cornered in the pocket
    chase1 = function(p)
      if p.flag("chase1") then return end
      p.lock()
      p.speaker("nix"); p.say("nix_bolt1")
      if p.walk then pcall(p.walk, "e13_nix1", -180, 404) end
      p.setFlag("chase1")
      p.speaker("rui"); p.say("rui_chase1"); p.speaker(nil)
      p.unlock()
    end,
    chase2 = function(p)
      if p.flag("chase2") then return end
      p.lock()
      p.speaker("nix"); p.say("nix_bolt2")
      if p.walk then pcall(p.walk, "e13_nix2", -336, 356) end
      p.setFlag("chase2")
      p.speaker(nil); p.say("nix_cornered")
      p.unlock()
    end,
    talk_nix = function(p)
      p.speaker("nix")
      if p.flag("beat_nix") then p.say("nix_after"); return end
      if not p.flag("chase2") then p.say("nix_run"); return end
      local r = p.trainer("e13.nix")
      if r ~= "won" then return end
      p.setFlag("beat_nix")
      p.speaker("nix"); p.say("nix_drops")
      p.setFlag("key")   -- THE SIGNAL LAMP (LQ17's key: plus/legends/LegendKeys)
      p.setFlag("note")
      sound(p, 0x3CA)
      p.speaker(nil); p.say("got_lamp"); p.say("nix_note")
      p.setFlag("nix_gone")
      p.speaker("rui"); p.say("rui_lamp"); p.speaker(nil)
    end,
    post_w = function(p) return post(p, "w") end,
    post_n = function(p) return post(p, "n") end,
    post_e = function(p) return post(p, "e") end,
    -- THE CARGO HOLD (SCENE 2: aboard)
    hold_in = function(p)
      if not p.flag("boarded") then p.setFlag("boarded") end
      play(p, "hold_scene", {
        { on = "e13_pod2", frame = "medium", from = 300, elev = 18, secs = 1.6, say = "hold_arrive" },
        { on = "e13_lift_cage", frame = "medium", from = 20, elev = 24, secs = 1.4, say = "hold_lift" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_hold" },
      }, { title = "e13.title_hold" })
    end,
    hatch_shut = function(p) p.speaker(nil); if not p.flag("hatch") then p.say("hatch_shut") end end,
    first_aid = function(p) p.speaker(nil); if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end end,
    -- THE ENGINE DECK
    engine_in = function(p)
      play(p, "engine_scene", {
        { on = "e13_engine_block", frame = "medium", from = 20, elev = 22, secs = 1.4, say = "engine_arrive" },
        { on = "e13_vent_a2", frame = "medium", from = 0, elev = 30, secs = 1.6, say = "engine_steam" },
        { on = "e13_brask", frame = "medium", from = 340, elev = 16, secs = 1.4, alert = "e13_brask", say = "engine_brask" },
      }, { title = "e13.title_engine" })
    end,
    wheel1 = function(p)
      if p.flag("valve_a") then return end -- (spent)
      p.speaker(nil); p.say("wheel_look_a")
      if not p.yesno("wheel_ask") then return end
      p.setVar("wa", 1); p.setFlag("valve_a"); sound(p, 0x47)
      p.say("wheel_turned_a")
    end,
    wheel2 = function(p)
      if p.flag("valve_b") then return end -- (spent)
      p.speaker(nil); p.say("wheel_look_b")
      if not p.yesno("wheel_ask") then return end
      p.setVar("wb", 1); p.setFlag("valve_b"); sound(p, 0x47)
      p.say("wheel_turned_b")
    end,
    talk_brask = function(p)
      p.speaker("brask")
      if p.flag("beat_brask") then p.say("brask_after"); return end
      play(p, nil, { { on = { "player", "e13_brask" }, frame = "two", from = 80, elev = 14, say = "brask_intro", who = "brask" } })
      local r = p.trainer(p.flag("shadow.snag_sh143") and "e13.brask2" or "e13.brask")
      if r ~= "won" then return end
      p.setFlag("beat_brask")
      p.speaker("brask"); p.say("brask_beaten")
      p.lock()
      if p.walk then pcall(p.walk, "e13_brask", 150, -200) end
      p.setFlag("brask_gone")
      p.speaker(nil); p.say("brask_gone")
      p.unlock()
    end,
    -- THE TOP DECK (SCENE 3: the desert going by)
    deck_in = function(p)
      play(p, "deck_scene", {
        { on = "player", frame = "high", from = 30, elev = 40, dist = 260, secs = 2.2, say = "deck_arrive" },
        { on = "e13_net1", frame = "medium", from = 300, elev = 24, secs = 1.4, say = "deck_well" },
        { on = "e13_vesk", frame = "medium", from = 20, elev = 16, secs = 1.2, alert = "e13_vesk", say = "deck_vesk" },
      }, { title = "e13.title_deck" })
    end,
    talk_vesk = function(p)
      p.speaker("vesk")
      if p.flag("beat_vesk") then p.say("vesk_after"); return end
      play(p, nil, { { on = { "player", "e13_vesk" }, frame = "two", from = 80, elev = 14, say = "vesk_intro", who = "vesk" } })
      local r = p.trainer(p.flag("shadow.snag_sh144") and "e13.vesk2" or "e13.vesk")
      if r ~= "won" then return end
      p.setFlag("beat_vesk")
      p.speaker("vesk"); p.say("vesk_beaten")
      p.lock()
      if p.walk then pcall(p.walk, "e13_vesk", 90, -120) end
      p.setFlag("vesk_gone")
      p.speaker(nil); p.say("vesk_gone")
      p.unlock()
    end,
    -- THE VAULT ANTECHAMBER
    keepers_in = function(p)
      play(p, "keepers_scene", {
        { on = "e13_dials", frame = "medium", from = 0, elev = 22, secs = 1.6, say = "keepers_arrive" },
        { on = "e13_plate2", frame = "medium", from = 70, elev = 18, secs = 1.4, say = "keepers_plates" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_keepers" },
      }, { title = "e13.title_keepers" })
    end,
    plate1 = function(p) return plate(p, 1) end,
    plate2 = function(p) return plate(p, 2) end,
    plate3 = function(p) return plate(p, 3) end,
    dial1 = function(p, arg) return dial(p, 1, arg) end,
    dial2 = function(p, arg) return dial(p, 2, arg) end,
    dial3 = function(p, arg) return dial(p, 3, arg) end,
    -- THE VAULT (SCENE 4: MEW in its case, the broken tank, the Collector)
    vault_in = function(p)
      play(p, "vault_scene", {
        { on = "e13_proto", frame = "medium", from = 330, elev = 20, secs = 2.0, say = "vault_arrive" },
        { on = "e13_mew_pod", frame = "medium", from = 300, elev = 14, secs = 1.6, say = "vault_mew" },
        { on = "e13_collector", frame = "medium", from = 20, elev = 14, secs = 1.4, alert = "e13_collector", say = "vault_collector" },
      }, { title = "e13.title_vault" })
    end,
    talk_thane = function(p)
      p.speaker("thane")
      p.say(p.flag("lq17.beat_collector") and "thane_after" or "thane_vault")
    end,
    -- THE TANK (after the Collector has gone): SUBJECT 150 - E14's lead; the rewards; E13 done
    tank = function(p)
      if p.flag("done") then p.speaker(nil); p.say("tank_after"); return end
      p.lock()
      p.speaker(nil)
      play(p, "tank", {
        { on = "e13_proto", frame = "close", from = 300, elev = 24, secs = 1.6, say = "tank_look" },
        { on = "e13_proto", frame = "medium", from = 30, elev = 30, secs = 1.6, say = "tank_label" },
      })
      p.speaker("rui"); p.say("rui_tank")
      p.speaker(nil); p.say("reward")
      p.giveItem(1, 1)   -- MASTER BALL (the disc's row)
      p.giveItem(19, 2)  -- FULL RESTORE x2
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("cargo_free")
      p.say("e13_done")
      p.speaker("rui"); p.say("rui_done"); p.speaker(nil)
      p.unlock()
    end,
  },
}
