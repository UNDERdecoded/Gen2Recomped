-- COLOSSEUM+ LEGENDS round 19: side quest SQ70 "The Roost" (TRN, chapter E14; COLOSSEUM_PLUS.md 9 #32 DRAGONSPINE RIFT, 10.5
-- `dragonspine`). Offered after E14 (`e14.done`): the SCOURED FLATS' west wall shows a fault's mouth (legends/LegendKeys
-- roomAdds on plus:e13_flats: the door, a cairn, the way back - only once E14 is done).
-- RANGER SOLVEIG watches the rift's dragons from the terrace; a SALAMENCE has not come back to its roost for three days,
-- and a climber's rope hangs from the roost's stair.
--   the west neck: the FAULT CRACK (PSYCHIC float stone) -> the crystal grotto: SOLVEIG's lost TRACKER, smashed - the
--   evidence -> the ROOST's stair: the DRAGON SEAL (a DRAGON-type's cry) -> POACHER GRAFF (+ Shadow DRAGONITE sh151) ->
--   the SALAMENCE comes home to the roost (the scene) -> SOLVEIG: a DRAGON FANG.
-- Battles on the rift floor: ace trainers VARO and ILSE.
local OFFER = { all = { { flag = "e14.done" }, { credits = true } } } -- cpcred1: E14 moved before the credits; SQ70 (Lv 73) stays post-game
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
return {
  kind = "quest",
  id = "sq70",
  title = "The Roost",
  type = "side",
  chapter = "E14",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:ds_rift", x = 40, z = 220, label = "sq70.where" },
  giver = "solveig",
  flags = { "seen", "asked", "crack", "tracker", "seal", "beat_graff", "snagged", "home", "done", "spine" },
  speakers = {
    rui = { name = "rui_name" },
    solveig = { name = "solveig_name", npc = "sq70_solveig" },
    graff = { name = "graff_name", npc = "sq70_graff" },
  },
  steps = {
    { id = "go", text = "step_go", flag = "seen", where = { room = "plus:e13_flats", x = -480, z = -52 } },
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:ds_rift", x = 40, z = 220 }, npc = "sq70_solveig" },
    { id = "tracker", text = "step_tracker", flag = "tracker", where = { room = "plus:ds_rift", x = -236, z = -180 } },
    { id = "roost", text = "step_roost", flag = "beat_graff", where = { room = "plus:ds_rift", x = 200, z = -200 } },
    { id = "home", text = "step_home", flag = "home", where = { room = "plus:ds_rift", x = 210, z = -226 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:ds_rift", x = 40, z = 220 }, npc = "sq70_solveig" },
  },
  -- the fault's mouth in the SCOURED FLATS' west wall (RAYQUAZA's room: nothing in its file changes)
  roomAdds = {
    { room = "plus:e13_flats",
      doors = { { id = "to_dragonspine", x = -500, y = 0, z = -52, r = 14, to = { room = "plus:ds_rift", entry = 1 }, when = OFFER } },
      entries = { { key = "sq70_back", at = { -476, 0, -52, 90 }, backDoor = { room = "plus:ds_rift", door = "to_flats" } } },
      obstacles = { { id = "sq70_flats_sign", kind = "sign", x = -470, y = 0, z = -26, f = 90, look = "sq70.flats_sign", piece = "original3.signpost_old" } },
      props = { { id = "sq70_flats_cairn", piece = "desert.rock_stack", x = -480, y = 0, z = -84, f = 0, scale = 0.6 } },
    },
  },
  scripts = {
    arrive = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 280, say = "arrive_first" },
        { on = "ds_spine", frame = "wide", from = 20, elev = 30, secs = 2.4, say = "arrive_spine" },
        { on = { "ds_nest", "ds_cs5" }, frame = "wide", from = -20, elev = 34, secs = 2.0, say = "arrive_roost" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_arrive", who = "rui" },
      }, { title = "sq70.scene_title" })
    end,
    talk_solveig = function(p)
      p.speaker("solveig")
      if p.flag("done") then p.say("solveig_after"); return end
      if p.flag("home") then
        p.say("solveig_thanks")
        p.giveItem(219, 1) -- DRAGON FANG
        p.setFlag("done"); p.setQuest("done")
        p.say("solveig_keep")
        return
      end
      if not p.flag("asked") then
        p.say("solveig_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      if p.flag("tracker") and not p.flag("beat_graff") then p.say("solveig_tracker"); return end
      p.say("solveig_wait")
    end,
    spine = function(p)
      p.speaker(nil)
      p.say("spine_look")
      if not p.flag("spine") then p.setFlag("spine"); p.speaker("rui"); p.say("rui_spine") end
    end,
    tracker = function(p)
      p.speaker(nil)
      if p.flag("tracker") then p.say("tracker_gone"); return end
      p.setFlag("tracker")
      if p.scenePlay then
        p.scenePlay(nil, {
          { on = "ds_cc3", frame = "medium", from = 0, elev = 14, secs = 1.4, say = "tracker_found" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_tracker", who = "rui" },
        })
      else p.say("tracker_found") end
    end,
    graff = function(p)
      p.speaker("graff")
      if p.flag("beat_graff") then return end
      scene(p, nil, {
        { on = "sq70_graff", frame = "medium", from = 0, elev = 14, say = "graff_first", who = "graff" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_graff", who = "rui" },
      })
      p.speaker("graff")
      local r = p.trainer("graff")
      if p.flag("shadow.snag_sh151") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_graff")
      p.speaker("graff")
      p.say(p.flag("snagged") and "graff_snagged" or "graff_lost")
    end,
    roost = function(p)
      p.speaker(nil)
      if p.flag("home") then p.say("roost_home"); return end
      p.say("roost_look")
      if not p.yesno("roost_ask") then return end
      p.setFlag("home")
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "ds_nest", frame = "medium", from = 0, elev = 24, secs = 1.6, say = "roost_wait" },
        { on = { "ds_nest", "ds_spine" }, frame = "wide", from = 30, elev = 50, secs = 2.4, say = "roost_return", shake = 0.6 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_roost", who = "rui" },
      }, { title = "sq70.scene_roost" })
    end,
    aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
