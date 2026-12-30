-- COLOSSEUM+ LEGENDS round 21: main quest MQH "Shadow from the Shell" (chapter I5; COLOSSEUM_PLUS.md 10.6a, section 9 #28
-- THE BROOD WORKS). Gate: DAKIM beaten (disc flag 2678, read only) + the Agate Day-Care open (I4 done) + two badges (STRENGTH).
-- A Hoenn professor sent the Agate Day-Care three EGGS for Orre's young trainers; the courier van was run off R5 east of the
-- Tobin River and its tracks lead into a dry gully. Cipher's BROOD UNIT hatches stolen eggs under a SHADOW LAMP so the
-- POKeMON come out "born closed".
--   DELLA's mail -> R5's gully mouth: PIM the courier (roadAdds) -> THE DRY GULLY (`plus:bw_yard`; the van, peons, the
--   STRENGTH crate in the loading neck) -> THE INCUBATOR HALL (`plus:bw_hall`; the HEAT-VENT valves: the nursery shutter
--   opens only with the three banks vented in the maintenance order) <-> THE RECORDS OFFICE (`plus:bw_records`; the
--   ledger, the PC log - the order of the vents) -> THE NURSERY (`plus:bw_nursery`; keepers ISKA + Shadow TREECKO sh42,
--   DORNE + Shadow TORCHIC sh43) -> THE SHADOW LAMP (`plus:bw_lamp`; ADMIN THESSALY + Shadow MUDKIP sh44, the lamp flares
--   at half HP) -> the lamp switched off (the scene) -> the empty shells for DELLA (her mail; a LUCKY EGG).
local OFFER = { all = { { discFlag = 2678 }, { flag = "i4.done" }, { badges = 2 } } }
local ASKED = { flag = "mqh.asked" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- the HEAT-VENT valves: three banks (A west, B north, C east); the maintenance order from the records is B, A, C.
-- A valve out of order vents nothing and all three spring shut again (a hiss, never a lock).
local ORDER = { "b", "a", "c" }
local function valve(id)
  return function(p, arg)
    if not (arg and arg.byA) then return end -- an A-object (uxHint hand), never a walk-in
    p.speaker(nil)
    if p.flag("vented") then p.say("valve_done"); return end
    p.say("valve_look_" .. id)
    if not p.yesno("valve_ask") then return end
    local n = tonumber(p.var("vent_n")) or 0
    if ORDER[n + 1] == id then
      n = n + 1
      p.setVar("vent_n", n)
      p.setFlag("vent_" .. id)
      sound(p, 0x3CA)
      p.say("valve_ok", { n = n })
      if n == #ORDER then
        p.setFlag("vented")
        scene(p, nil, {
          { on = "bw_shutter", frame = "medium", from = 0, elev = 20, secs = 1.4, say = "shutter_open", shake = 0.4 },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_vented", who = "rui" },
        })
      end
    else
      p.setVar("vent_n", 0)
      for _, k in ipairs(ORDER) do p.setFlag("vent_" .. k, false) end
      sound(p, 0x3C5)
      p.say("valve_wrong")
      if not p.flag("records") then p.speaker("rui"); p.say("rui_valve_hint") end
    end
  end
end
return {
  kind = "quest",
  id = "mqh",
  title = "Shadow from the Shell",
  type = "main",
  chapter = "I5",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r5", x = 440, z = 13600, label = "mqh.where" },
  giver = "della",
  flags = { "seen", "asked", "yard", "crate", "hall", "records", "vent_a", "vent_b", "vent_c", "vented", "beat_rudd", "beat_skel",
    "beat_iska", "beat_dorne", "nursery", "lamp_seen", "beat_thessaly", "snagged", "lamp_off", "done" },
  speakers = {
    rui = { name = "rui_name" },
    della = { name = "della_name" },
    pim = { name = "pim_name", npc = "mqh_pim" },
    iska = { name = "iska_name", npc = "mqh_iska" },
    dorne = { name = "dorne_name", npc = "mqh_dorne" },
    thessaly = { name = "thessaly_name", npc = "mqh_thessaly" },
  },
  mails = {
    { id = "eggs", from = "della_name", subject = "mail_subject", body = "mail_body", when = OFFER },
    { id = "shells", from = "della_name", subject = "mail2_subject", body = "mail2_body", when = { flag = "mqh.done" } },
  },
  steps = {
    { id = "go", text = "step_go", flag = "asked", where = { room = "plus:road_r5", x = 440, z = 13600 }, npc = "mqh_pim" },
    { id = "yard", text = "step_yard", flag = "crate", where = { room = "plus:bw_yard", x = 0, z = -150 } },
    { id = "hall", text = "step_hall", flag = "vented", where = { room = "plus:bw_hall", x = 0, z = -110 } },
    { id = "nursery", text = "step_nursery", flag = "nursery", where = { room = "plus:bw_nursery", x = 0, z = 96 } }, -- cpmap5: where the step happens (was in the middle of the pods)
    { id = "lamp", text = "step_lamp", flag = "lamp_off", where = { room = "plus:bw_lamp", x = 0, z = -100 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:bw_lamp", x = 0, z = -60 } },
  },
  -- THE GULLY MOUTH on R5 (rider's left, east of the Tobin River's calm reach): the van's tracks off the road, a rockfall
  -- half cleared, the courier PIM; the road door + its way-back entry (LegendEntries reserves "mqh:to_bw_yard" on R5)
  roadMark = {
    room = "plus:road_r5", door = "to_bw_yard", open = ASKED,
    newDoor = { x = 520, y = 0, z = 13600, r = 14, h = 4000, to = { room = "plus:bw_yard", entry = 1 } },
    newEntry = { at = { 440, 0, 13600, 270 }, backDoor = { room = "plus:bw_yard", door = "yard_out" } },
    decor = {
      { "desert.rock_ledge", 580, 13480, 80, 0.5 }, { "desert.rock_ledge", 580, 13720, 260, 0.5 },
      { "desert.boulder_b", 520, 13530, 30, 0.8 }, { "desert.boulder_d", 524, 13672, 200, 0.7 },
      { "outskirt.crate_weathered_b", 400, 13700, 30, 1.0 }, { "original3.signpost_old", 410, 13530, 60, 1.2 },
      { "outskirt.wagon_wheel", 392, 13662, 80, 0.5 },
    },
    sand = { { 480, 13600, 160 } },
    gate = { id = "mqh_rockfall", piece = "desert.rock_blocks", x = 486, y = 0, z = 13600, f = 0, w = 60, d = 30, scale = 1.6,
      block = { x = 486, z0 = 13560, z1 = 13640, depth = 30 } },
    trigger = { id = "mqh_mouth_line", x = 470, z = 13600, w = 14, d = 40, script = "mqh.mouth_closed" },
  },
  roadAdds = {
    room = "plus:road_r5",
    npcs = {
      { id = "mqh_pim", char = 27, x = 430, y = 0, z = 13640, f = 90, talk = "mqh.talk_pim", name = "mqh.pim_name", when = { all = { OFFER, { flag = "mqh.done", is = false } } } },
    },
  },
  scripts = {
    mouth_closed = function(p)
      p.speaker(nil)
      p.say("mouth_closed")
    end,
    talk_pim = function(p)
      p.speaker("pim")
      if p.flag("asked") then p.say(p.flag("lamp_off") and "pim_after" or "pim_wait"); return end
      p.say("pim_1"); p.say("pim_2")
      p.speaker("rui"); p.say("rui_pim")
      p.speaker("pim"); p.say("pim_3")
      p.setFlag("asked"); p.setQuest("active")
    end,
    arrive = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 240, say = "arrive_gully" },
        { on = { "bw_van", "bw_van_crates" }, frame = "wide", from = 20, elev = 26, secs = 1.8, say = "arrive_van" },
        { on = { "bw_blast_door", "bw_dock" }, frame = "wide", from = -10, elev = 30, secs = 2.0, say = "arrive_door" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_arrive", who = "rui" },
      }, { title = "mqh.scene_title" })
    end,
    van = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      p.say("van_look")
      if not p.flag("yard") then p.setFlag("yard"); p.speaker("rui"); p.say("rui_van") end
    end,
    crate_clear = function(p)
      if p.flag("crate") then return end
      p.setFlag("crate")
      p.speaker("rui"); p.say("rui_crate")
    end,
    hall = function(p)
      if p.flag("hall") then return end
      p.setFlag("hall")
      scene(p, nil, {
        { on = { "bw_rack_w1", "bw_rack_e1" }, frame = "wide", from = 0, elev = 30, secs = 1.6, say = "hall_racks" },
        { on = "bw_shutter", frame = "medium", from = 0, elev = 18, secs = 1.4, say = "hall_shutter" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_hall", who = "rui" },
      })
    end,
    valve_a = valve("a"), valve_b = valve("b"), valve_c = valve("c"),
    shutter = function(p)
      p.speaker(nil)
      p.say(p.flag("vented") and "shutter_up" or "shutter_shut")
    end,
    ledger = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      p.say("ledger_1"); p.say("ledger_2")
    end,
    pclog = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      p.say("pc_1"); p.say("pc_2")
      if not p.flag("records") then p.setFlag("records"); p.speaker("rui"); p.say("rui_pc") end
    end,
    nursery = function(p)
      if p.flag("nursery") then return end
      scene(p, nil, {
        { on = { "bw_crib_1", "bw_crib_4" }, frame = "wide", from = 0, elev = 28, secs = 1.6, say = "nursery_cribs" },
        { on = { "mqh_iska", "mqh_dorne" }, frame = "medium", from = 0, elev = 14, secs = 1.4, say = "nursery_keepers" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_nursery", who = "rui" },
      })
      p.setFlag("nursery")
    end,
    lamp = function(p)
      if p.flag("lamp_seen") then return end
      p.setFlag("lamp_seen")
      sound(p, 0x3C5)
      scene(p, nil, {
        { on = "bw_lamp_rig", frame = "wide", from = 0, elev = 40, secs = 1.8, say = "lamp_reveal", shake = 0.5 },
        { on = "mqh_thessaly", frame = "medium", from = 0, elev = 14, secs = 1.4, say = "thessaly_reveal", who = "thessaly" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_lamp", who = "rui" },
      }, { title = "mqh.scene_lamp" })
    end,
    thessaly = function(p)
      p.speaker("thessaly")
      if p.flag("beat_thessaly") then p.say("thessaly_beaten"); return end
      p.say("thessaly_first")
      local r = p.trainer("thessaly")
      if p.flag("shadow.snag_sh44") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_thessaly")
      p.speaker("thessaly")
      p.say(p.flag("snagged") and "thessaly_snagged" or "thessaly_lost")
    end,
    lamp_switch = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      if p.flag("lamp_off") then p.say("switch_off_done"); return end
      if not p.flag("beat_thessaly") then p.say("switch_guarded"); return end
      p.say("switch_look")
      if not p.yesno("switch_ask") then return end
      p.setFlag("lamp_off")
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "bw_lamp_switch", frame = "medium", from = 0, elev = 16, secs = 1.2, say = "switch_pull" },
        { on = "bw_lamp_rig", frame = "wide", from = 10, elev = 44, secs = 2.2, say = "lamp_dies", shake = 0.9 },
        { on = { "bw_shells", "bw_lamp_rig" }, frame = "wide", from = -20, elev = 30, secs = 1.8, say = "lamp_after" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_lamp_off", who = "rui" },
      }, { title = "mqh.scene_off" })
    end,
    shells = function(p, arg)
      if not (arg and arg.byA) then return end -- an A-object, never a walk-in
      p.speaker(nil)
      if p.flag("done") then p.say("shells_done"); return end
      if not p.flag("lamp_off") then p.say("shells_look"); return end
      p.say("shells_take")
      p.giveItem(197, 1) -- LUCKY EGG (the courier's spare, DELLA's thanks in advance)
      p.speaker("rui"); p.say("rui_shells")
      p.setFlag("done"); p.setQuest("done")
    end,
    aid = function(p) -- (a walk-up rest in the bunk's corner: played, an A on the bunk's trigger never took)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
