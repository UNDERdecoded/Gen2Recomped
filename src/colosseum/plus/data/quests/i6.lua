-- COLOSSEUM+ LEGENDS round 10: chapter I6 "Signal at the Mesa" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I6, 4 SQ34-SQ37,
-- 9 #9, 10.6). Gate: the Under's lab chain (disc flag 1101), READ ONLY. It belongs before Realgam (1117) and, like I1-I5,
-- stays open afterwards (LQ02 Zapdos depends on it: the lineworkers' key quest lq02k is offered once I6 is done - saves
-- that already asked lq02k / hold the MAST KEY / are on the mesa keep it).
-- The story: Cipher's coded traffic in Orre runs through a desert RELAY STATION at the foot of WATCHTOWER MESA - the
-- schedules of the Shadow supply line (which crate goes to which hideout, when). JUNO, a ham-radio surveyor who has been
-- listening to the "static" for weeks, waits at the station's service road off R3 The Dust Road. Wes and Rui go in:
--   the YARD (plus:i6_yard: the signals tech HOLT, Shadow MAREEP) -> the SIGNALS HALL (plus:i6_hall: the night operator
--   ROWE; the mast LIFT is dead) -> the CABLE VAULT below (plus:i6_vault: the POWER-JUNCTION TRIAL - the four junction
--   boxes thrown in the order the wiring board shows; a POISON type eats the rusted lock off the fuse cage) -> the lift up
--   the MAST TOWER (plus:i6_tower: a broken catwalk a STEEL type bridges; the lineman VANCE) -> the ROOF (plus:i6_roof:
--   the signals officer SABLE - Shadow ELEKID, a 3.7 re-issue holder) -> Wes pulls the coded TRANSMITTER's crystal: the
--   supply line's schedule goes dark. SABLE, beaten and left behind by Cipher, turns INFORMANT (SQ36).
-- Reward from JUNO: an UP-GRADE (the plan's I6 row, 18.3; the MAGNET stays LQ02's)
-- and two PP UP; the journal marks the mesa.
-- Side quests: SQ34 Static on the Line (three code racks), SQ35 Lost Hiker (the yard's ledge: a STEEL plate; SWABLU),
-- SQ36 Sable's Bargain (his signal log from the vault -> intel), SQ37 Signal Boost (three relay fuses -> the OBSERVATORY
-- KEY, + key item 0x7E68, used in E8).
local OFFER = { discFlag = 1101 }
local ASKED = { flag = "i6.asked" }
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
  id = "i6",
  title = "Signal at the Mesa",
  type = "main",
  chapter = "I6",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r3", x = 260, z = 11150, label = "i6.where" },
  giver = "juno",
  flags = { "scene_sable", "asked", "seen_yard", "seen_hall", "lift_dead", "cage", "power", "plate", "beat_holt", "beat_rowe", "beat_vance", "beat_sable", "cut", "rewarded", "done" },
  speakers = {
    juno = { name = "juno_name", npc = "i6_juno" },
    sable = { name = "sable_name", npc = "i6_sable" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r3", x = 260, z = 11150 } },
    { id = "yard", text = "step_yard", flag = "beat_holt", where = { room = "plus:i6_yard", x = 0, z = 40 } },
    { id = "hall", text = "step_hall", flag = "lift_dead", where = { room = "plus:i6_hall", x = 0, z = -80 } },
    { id = "power", text = "step_power", flag = "power", where = { room = "plus:i6_vault", x = 0, z = -60 } },
    { id = "tower", text = "step_tower", flag = "plate", where = { room = "plus:i6_tower", x = 0, z = -20 } },
    { id = "sable", text = "step_sable", flag = "beat_sable", where = { room = "plus:i6_roof", x = 0, z = -60 } },
    { id = "cut", text = "step_cut", flag = "cut", where = { room = "plus:i6_roof", x = 60, z = -110 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r3", x = 260, z = 11150 } },
  },
  typePuzzles = {
    { id = "cage", wired = true, obstacle = "i6_cage", type = "POISON", room = "plus:i6_vault", at = "the rusted padlock on the fuse cage",
      what = "a POISON-type POKeMON eats the rusted lock through: the fourth junction box is in reach",
      alt = "no POISON type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "plate", wired = true, obstacle = "i6_plate", type = "STEEL", room = "plus:i6_tower", at = "the broken catwalk in the mast tower",
      what = "a STEEL-type POKeMON braces a steel plate across the gap: the stair to the roof is open",
      alt = "no STEEL type: the loan POKeMON" },
  },
  -- THE TRAIL MOUTH on R3: the station's SERVICE ROAD (legends/LegendRoad roadMark + newDoor: the road has no door here, the
  -- quest brings it and its appended way-back entry - LegendEntries reserves "i6:to_i6_yard" on R3). ROAD units: x across,
  -- z along R3 from the Stand; the mesa trail (LQ02) leaves 320 u further on at z 11440. Disc pieces BY REFERENCE stood on
  -- the land: the Cipher lab's truck and pipe posts, a road gate post and barrier (originals), lamps, a neon arrow.
  roadMark = {
    room = "plus:road_r3", door = "to_i6_yard", open = { any = { ASKED, { flag = "e8.asked" } } }, -- legends14: E8 STAR WATCH opens it too (the observatory's switchback starts in the yard)
    newDoor = { x = 340, y = 0, z = 11120, r = 14, h = 4000, to = { room = "plus:i6_yard", entry = 1 } },
    newEntry = { at = { 250, 0, 11120, 270 }, backDoor = { room = "plus:i6_yard", door = "yard_out" } },
    decor = {
      { "original.road_gate_post", 300, 11084, 270, 1.0 }, { "original.road_gate_post", 300, 11156, 270, 1.0 },
      { "cipher_lab.pipe_post_a", 330, 11060, 0, 1.0 }, { "cipher_lab.pipe_post_b", 330, 11180, 0, 1.0 },
      { "lights.street_lamp", 286, 11060, 270, 1.0 }, { "lights.street_lamp", 286, 11180, 270, 1.0 },
      { "signage.neon_arrow", 296, 11200, 270, 0.8 }, { "cipher_lab.cipher_truck", 380, 11240, 200, 0.7 },
      { "desert.rock_ledge", 360, 11010, 0, 1.2 }, { "desert.rock_ledge", 360, 11250, 180, 1.2 },
      { "desert.hoodoo_a", 420, 11040, 0, 1.3 }, { "legends.relay_dish", 430, 11160, 300, 1.4 },
      { "original3.signpost_old", 240, 11064, 300, 1.2 },
      { "legends.relay_rack", 248, 11170, 90, 0.7 }, -- JUNO's listening kit
    },
    sand = { { 300, 11120, 300 } },
    gate = { id = "i6_service_gate", piece = "original.road_barrier", x = 300, y = 0, z = 11120, f = 90, w = 48, d = 8, scale = 1.0,
      block = { x = 300, z0 = 11060, z1 = 11180, depth = 40 } },
    trigger = { id = "i6_service_line", x = 282, z = 11120, w = 14, d = 40, script = "i6.gate_closed" },
  },
  -- JUNO by the service road (road units, joined to ROAD's room at load: legends/LegendKeys roadAdd)
  roadAdds = {
    room = "plus:road_r3",
    npcs = {
      { id = "i6_juno", char = 16, x = 262, y = 18, z = 11150, f = 90, talk = "i6.talk_juno", name = "i6.juno_name", when = OFFER },
      -- SQ36: SABLE waits by the road once he turned informant (and until his bargain is settled)
      { id = "i6_sable_road", char = 113, x = 262, y = 18, z = 11090, f = 90, talk = "sq36.talk_sable", name = "i6.sable_name",
        when = { all = { { flag = "i6.cut" }, { flag = "sq36.done", is = false } } } },
    },
  },
  scripts = {
    talk_juno = function(p)
      p.speaker("juno")
      if p.flag("done") then p.say("juno_after"); return end
      if p.flag("cut") then
        p.say("juno_back")
        if not p.flag("rewarded") then
          p.giveItem(218, 1) -- UP-GRADE (the disc's row)
          p.giveItem(69, 2)  -- PP UP x2
          p.setFlag("rewarded")
        end
        p.say("juno_mesa")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("juno_ask")
        if not p.yesno("juno_will") then p.say("juno_later"); return end
        p.setFlag("asked"); p.setQuest("active")
        p.say("juno_go")
        return
      end
      if p.flag("beat_sable") then p.say("juno_cut"); return end
      p.say("juno_wait")
    end,
    gate_closed = function(p) if not (p.flag("asked") or p.flag("e8.asked")) then p.speaker(nil); p.say("gate_locked") end end, -- legends14: E8 opens it too
    yard = function(p) if p.flag("asked") and not p.flag("seen_yard") then p.setFlag("seen_yard"); p.speaker(nil); p.say("yard_first") end end,
    hall = function(p) if p.flag("asked") and not p.flag("seen_hall") then p.setFlag("seen_hall"); p.speaker(nil); p.say("hall_first") end end,
    -- the mast lift's door in the hall: dead until the junctions are thrown
    lift_door = function(p)
      p.speaker(nil)
      if p.flag("power") then return end
      p.say("lift_dead")
      if not p.flag("lift_dead") then p.setFlag("lift_dead") end
    end,
    -- the vault's wiring board (the trial's order)
    board = function(p) p.speaker(nil); p.say("board_look") end,
    -- the trial is thrown: power to the lift
    power_on = function(p) p.speaker(nil); p.say("power_on") end,
    -- the roof: SABLE
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("beat_sable") then
        if p.flag("cut") then p.say("sable_left"); return end
        p.say("sable_beaten"); return
      end
      -- legends12 SCENE: the relay ROOF - SABLE at the coded transmitter under the mast, the signal crackling
      scene(p, "scene_sable", { { eye = { 0, 40, 60 }, at = { 30, 20, -80 }, hold = 0.5 },
        { eye = { -70, 70, -40 }, at = { 60, 50, -150 }, secs = 2.6, hold = 0.4 },
        { eye = { -20, 30, -30 }, at = { 30, 20, -80 }, secs = 1.8, alert = "i6_sable" } })
      p.speaker("sable")
      p.say("sable_intro")
      local r = p.trainer("sable")
      if r ~= "won" then return end
      p.speaker("sable")
      p.say("sable_after2")
    end,
    -- the coded TRANSMITTER: pull its crystal
    transmitter = function(p)
      p.speaker(nil)
      if p.flag("cut") then p.say("tx_dead"); return end
      if not p.flag("beat_sable") then p.say("tx_guarded"); return end
      p.say("tx_look")
      if not p.yesno("tx_ask") then return end
      p.setFlag("cut")
      p.say("tx_cut")
      p.speaker("sable")
      p.say("sable_turns")
    end,
    -- the rangers' first-aid box (a rest before the roof, as I1 / I3 / I5's)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
