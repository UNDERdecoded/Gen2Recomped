-- COLOSSEUM+ LEGENDS round 11: chapter I7 "Freight Line" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I7, 4 SQ38-SQ41, 9 #10,
-- 10.6). Gate: the Under's lab chain (disc flag 1101, the subway ride down to the garage is part of it), READ ONLY. It belongs
-- before Realgam (1117) and, like I1-I6, stays open afterwards.
-- The story: a Cipher officer, VESK, has taken over the disused IRONHOLLOW FREIGHT LINE - the old ore line that ran from
-- Pyrite's mines under the hill to the Under's lowest level - and ships Shadow POKeMON out on it by night. OLD HENNICK, the
-- depot's caretaker, waits at the freight platform's turn-off on R4 (across the road from the depot spur). Wes and Rui:
--   the FREIGHT PLATFORM (plus:i7_platform: the loader DREW, Shadow SWALOT; VESK swings aboard and the train pulls out) ->
--   the SIGNAL BOX (plus:i7_box: a dead interlock - an ELECTRIC type powers the frame; the LEVER FRAME thrown in the route
--   board's order sets the points for the dead-end B4 SIDING; the signalwoman TESS, Shadow SABLEYE) -> the ENGINE SHED
--   (plus:i7_shed: Hennick's old HANDCAR behind a Snagem crate - a FIGHTING type shifts it; the yard hand COLT) -> the
--   handcar down the line into UNDER B4 (plus:i7_b4: the freight stands in the siding, buffers against the stop) -> the
--   FREIGHT CARS (plus:i7_cars: the guard PIKE; VESK at the engine end - Shadow MAWILE, a 3.7 re-issue holder) -> Wes
--   throws the engine's brake: the train is STOPPED; VESK slips off down the Under's old tunnel (he escapes, as the plan
--   says) -> back up to HENNICK.
-- Reward from HENNICK: TM46 THIEF and a MAX REVIVE; the journal marks the freight line.
-- Side quests: SQ38 Under Market Debts (MERRIT, a collector from the Under's market: FENN, a stowaway in the cars),
-- SQ39 Missing Manifest (three manifest pages -> where the rest of the shipment went), SQ40 Last Locomotive (three parts for
-- Hennick's old SHUNTER -> the FREIGHT LINE: fast travel from the platform), SQ41 B4 Lights (three dead siding lamps ->
-- a CHINCHOU).
local OFFER = { discFlag = 1101 }
local ASKED = { flag = "i7.asked" }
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
  id = "i7",
  title = "Freight Line",
  type = "main",
  chapter = "I7",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r4", x = -370, z = 1960, label = "i7.where" },
  giver = "hennick",
  flags = { "scene_depart", "asked", "seen_platform", "beat_drew", "departed", "interlock", "points", "beat_tess", "crate", "handcar", "seen_b4",
    "beat_pike", "beat_vesk", "stopped", "rewarded", "done" },
  speakers = {
    hennick = { name = "hennick_name", npc = "i7_hennick" },
    vesk = { name = "vesk_name", npc = "i7_vesk" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r4", x = -370, z = 1960 } },
    { id = "platform", text = "step_platform", flag = "departed", where = { room = "plus:i7_platform", x = 40, z = 0 } },
    { id = "points", text = "step_points", flag = "points", where = { room = "plus:i7_box", x = 0, z = -80 } },
    { id = "handcar", text = "step_handcar", flag = "handcar", where = { room = "plus:i7_shed", x = 0, z = -100 } },
    { id = "vesk", text = "step_vesk", flag = "beat_vesk", where = { room = "plus:i7_cars", x = 0, z = -300 } },
    { id = "brake", text = "step_brake", flag = "stopped", where = { room = "plus:i7_cars", x = 0, z = -340 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r4", x = -370, z = 1960 } },
  },
  typePuzzles = {
    { id = "interlock", wired = true, obstacle = "i7_interlock", type = "ELECTRIC", room = "plus:i7_box", at = "the signal box's dead interlock battery",
      what = "an ELECTRIC-type POKeMON charges the interlock: the lever frame's gate opens",
      alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "crate", wired = true, obstacle = "i7_crate", type = "FIGHTING", room = "plus:i7_shed", at = "the Snagem crate dumped on the handcar's rails",
      what = "a FIGHTING-type POKeMON shoves the crate off the rails: the handcar is free",
      alt = "no FIGHTING type: the loan POKeMON" },
  },
  -- THE TURN-OFF on R4: the freight platform's spur road, WEST of R4 across from the depot spur (legends/LegendRoad roadMark +
  -- newDoor: the road has no door here, the quest brings it and its appended way-back entry - LegendEntries reserves
  -- "i7:to_i7_platform" on R4). ROAD units: x across, z along R4 from Pyrite (the depot spur's gate is at x 404, z 1900).
  -- Disc pieces BY REFERENCE stood on the land: the Stand's fence run and crates, the Under's lamp platform, lamps, a sign.
  roadMark = {
    room = "plus:road_r4", door = "to_i7_platform", open = ASKED,
    newDoor = { x = -440, y = 0, z = 1900, r = 14, h = 4000, to = { room = "plus:i7_platform", entry = 1 } },
    newEntry = { at = { -360, 0, 1900, 90 }, backDoor = { room = "plus:i7_platform", door = "platform_out" } },
    decor = {
      { "original.road_gate_post", -404, 1864, 90, 1.0 }, { "original.road_gate_post", -404, 1936, 90, 1.0 },
      { "lights.street_lamp", -390, 1840, 90, 1.0 }, { "lights.street_lamp", -390, 1960, 90, 1.0 },
      { "outskirt.fence_run_b", -420, 1800, 90, 0.5 }, { "outskirt.fence_run_b", -420, 2000, 90, 0.5 },
      { "pyrite.crate_stack_a", -470, 1830, 20, 1.0 }, { "outskirt.drums_green_trio", -470, 1980, 0, 1.0 },
      { "legends.track_ties", -500, 1900, 0, 1.0 }, { "under.lamp_platform_small", -520, 1990, 90, 1.0 },
      { "original3.signpost_old", -380, 1830, 60, 1.2 },
    },
    sand = { { -420, 1900, 200 } },
    gate = { id = "i7_platform_gate", piece = "original.road_barrier", x = -404, y = 0, z = 1900, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = -404, z0 = 1840, z1 = 1960, depth = 40 } },
    trigger = { id = "i7_platform_line", x = -384, z = 1900, w = 14, d = 40, script = "i7.gate_closed" },
  },
  -- HENNICK by the turn-off (road units, joined to ROAD's room at load: legends/LegendKeys roadAdd)
  roadAdds = {
    room = "plus:road_r4",
    npcs = {
      { id = "i7_hennick", char = 14, x = -372, y = 18, z = 1960, f = 270, talk = "i7.talk_hennick", name = "i7.hennick_name", when = OFFER },
    },
  },
  scripts = {
    talk_hennick = function(p)
      p.speaker("hennick")
      if p.flag("done") then p.say("hennick_after"); return end
      if p.flag("stopped") then
        p.say("hennick_back")
        if not p.flag("rewarded") then
          p.giveItem(334, 1) -- TM46 THIEF (the disc's row: TM01 = 289)
          p.giveItem(25, 1)  -- MAX REVIVE (the disc's row)
          p.setFlag("rewarded")
        end
        p.say("hennick_line")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("hennick_ask")
        if not p.yesno("hennick_will") then p.say("hennick_later"); return end
        p.setFlag("asked"); p.setQuest("active")
        p.say("hennick_go")
        return
      end
      if p.flag("departed") then p.say("hennick_points"); return end
      p.say("hennick_wait")
    end,
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    platform = function(p) if p.flag("asked") and not p.flag("seen_platform") then p.setFlag("seen_platform"); p.speaker(nil); p.say("platform_first") end end,
    -- VESK boards and the freight pulls out (once DREW is beaten)
    depart = function(p)
      if p.flag("departed") or not p.flag("beat_drew") then return end
      -- legends12 SCENE: VESK's escape - the camera on the platform as he swings aboard, then along the train as it goes
      -- (the eye stays under the platform's awning roof, y 20: from above, the awning hides the train)
      local played = scene(p, "scene_depart", { { eye = { 10, 22, -48 }, at = { 50, 20, -115 }, hold = 0.4, alert = "i7_vesk_p" },
        { eye = { 20, 20, -60 }, at = { 44, 22, -118 }, secs = 1.6, say = "vesk_boards", who = "vesk" },
        { eye = { -10, 24, -54 }, at = { 190, 18, -130 }, secs = 3.0, say = "train_leaves" } })
      if not played then p.speaker("vesk"); p.say("vesk_boards"); p.speaker(nil); p.say("train_leaves") end
      p.setFlag("departed")
      p.speaker("hennick"); p.say("hennick_shout")
    end,
    -- the SIGNAL BOX
    box = function(p) if p.flag("asked") and not p.flag("points") then p.speaker(nil); p.say("box_first") end end,
    route = function(p) p.speaker(nil); if p.flag("points") then p.say("route_set") else p.say("route_board") end end,
    points_set = function(p) p.speaker(nil); p.say("points_done") end,
    -- the ENGINE SHED's handcar: down the line into B4 once the points are set and the crate is off its rails
    handcar = function(p)
      p.speaker(nil)
      if not p.flag("departed") then p.say("handcar_idle"); return end
      if not p.flag("points") then p.say("handcar_points"); return end
      if not p.flag("crate") then p.say("handcar_crate"); return end
      p.say("handcar_look")
      if not p.yesno("handcar_ask") then return end
      p.setFlag("handcar")
      p.say("handcar_ride")
      p.fade("out", 0.5)
      p.warp("plus:i7_b4", 1)
      p.fade("in", 0.5)
    end,
    -- B4: back up the line on the handcar
    handcar_back = function(p)
      p.speaker(nil)
      p.say("handcar_back_look")
      if not p.yesno("handcar_back_ask") then return end
      p.fade("out", 0.5)
      p.warp("plus:i7_platform", 4)
      p.fade("in", 0.5)
    end,
    b4 = function(p) if p.flag("handcar") and not p.flag("seen_b4") then p.setFlag("seen_b4"); p.speaker(nil); p.say("b4_first") end end,
    -- the FREIGHT CARS: VESK at the engine end
    talk_vesk = function(p)
      p.speaker("vesk")
      if p.flag("beat_vesk") then p.say("vesk_gone"); return end
      p.say("vesk_intro")
      local r = p.trainer("vesk")
      if r ~= "won" then return end
      p.speaker("vesk")
      p.say("vesk_after2")
      p.speaker(nil); p.say("vesk_escapes")
      p.setFlag("beat_vesk")
    end,
    -- the engine's BRAKE: the train is stopped for good
    brake = function(p)
      p.speaker(nil)
      if p.flag("stopped") then p.say("brake_done"); return end
      if not p.flag("beat_vesk") then p.say("brake_guarded"); return end
      p.say("brake_look")
      if not p.yesno("brake_ask") then return end
      p.setFlag("stopped")
      p.say("brake_pulled")
    end,
    -- the rangers' first-aid box on the platform (a rest before the cars, as I1 / I3 / I5 / I6's)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
