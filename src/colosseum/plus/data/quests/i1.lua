-- COLOSSEUM+ LEGENDS round 8: chapter I1 "Dust Trail" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I1, 4, 9 #3).
-- Gate: Wes and Rui have reached Phenac (disc flag 992 - Rui travels with Wes from here on), READ ONLY. The chapter belongs
-- before Pyrite's police (1020) and, like I2 / I3, stays open afterwards if it was never started (nothing in it names a
-- later story place).
-- Giver: CORRA VELL, the courier (new character; a disc character row by reference) just inside Phenac's south gate
-- (overlays/M1_out_i1.lua). Villain: DACE, a comic Cipher peon (recurring: ROAD's Wash Depot gate on R2, SQ10, E2), holder
-- of the roster's I1 Shadows (HOUNDOUR sh01, TRAPINCH sh02).
-- The story: CORRA's crate of three POKeMON EGGS - bound for a breeder - was lifted off her cart at the gate. Its drag marks
-- run out onto the PHENAC OUTSKIRTS TRAIL (plus:i1_trail): Wes and Rui follow them past a SAND DRIFT in the ridge's cleft
-- (TYPE PUZZLE: FLYING) to DACE's camp in the dunes (plus:i1_camp). DACE (Shadow HOUNDOUR + Shadow TRAPINCH) is beaten
-- and runs; the crate holds ONE egg - the second rolled into an antlion pit (SQ11), the third DACE already sold on (it
-- returns in E2). CORRA gives Wes the egg (AZURILL): the breeder wanted them raised by a good trainer.
-- Side quests (section 4): SQ07 Courier's Errand, SQ08 The Busker's Tune, SQ09 Lost Purse, SQ10 Dace Again, SQ11 Second Egg.
local OFFER = { discFlag = 992 }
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
  id = "i1",
  title = "Dust Trail",
  type = "main",
  chapter = "I1",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = 116, z = 296, label = "i1.where" },
  giver = "corra",
  flags = { "scene_camp", "asked", "seen_trail", "marks1", "marks2", "drift", "brambles", "seen_camp", "beat_dace", "crate", "egg", "done" },
  speakers = {
    corra = { name = "corra_name", npc = "i1_corra" },
    dace = { name = "dace_name", npc = "i1_dace" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = 116, z = 296 } },
    { id = "trail", text = "step_trail", flag = "seen_trail", where = { room = "plus:road_r1", x = 300, z = 18980 } },
    { id = "drift", text = "step_drift", flag = "drift", where = { room = "plus:i1_trail", x = 0, z = -40 } },
    { id = "camp", text = "step_camp", flag = "seen_camp", where = { room = "plus:i1_trail", x = 0, z = -300 } },
    { id = "dace", text = "step_dace", flag = "beat_dace", where = { room = "plus:i1_camp", x = 0, z = -96 } },
    { id = "crate", text = "step_crate", flag = "crate", where = { room = "plus:i1_camp", x = 50, z = -150 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = 116, z = 296 } },
  },
  -- THE TRAIL MOUTH on R1 THE LONG ROAD just outside Phenac (legends/LegendRoad roadMark + its round-8 newDoor: the road has
  -- no door here, the quest brings it and its way back, an appended entry). Round 8 play: inside Phenac every pocket by the south
  -- gate already holds a + door (gym 4 west, the I2 gatehouse east) and the gate path itself is the map link, so the trail
  -- leaves from the road - in view as Wes rides out of the city. ROAD units: x across, z along R1 from the Stand (Phenac's
  -- end is z 19330..20480). Disc pieces BY REFERENCE stood on the land: a rock arch between two hoodoos, ledges, boulders,
  -- flat desert stones from the road edge, two lanterns; the courier's fence across the mouth until CORRA asks.
  roadMark = {
    room = "plus:road_r1", door = "to_i1_trail", open = { flag = "i1.asked" },
    -- (on the road's +x side, as ROAD's own trail mouths on R3 / R4: LegendField's shut-gate block runs outward from it)
    newDoor = { x = 300, y = 0, z = 18980, r = 14, h = 4000, to = { room = "plus:i1_trail", entry = 1 } },
    newEntry = { at = { 196, 0, 18980, 270 }, backDoor = { room = "plus:i1_trail", door = "trail_out" } },
    decor = {
      -- trailmouth1 (user 2026-12-30: "there's just a few rock arches and it doesn't make sense ... more of an enclosed structure or
      -- cave look so it's not just a random arch that teleports you"): a timbered mouth in a sandstone outcrop that closes behind and
      -- beside it - cliff walls, spurs and boulders in one mass, the tunnel's dark behind the door
      { "road_pola.cave_mouth_sand", 322, 18980, 270, 1.35 },
      { "legends.mesa_wall", 372, 18925, 272, 0.95 }, { "legends.mesa_wall", 372, 19035, 268, 0.95 },
      { "legends.mesa_wall", 420, 18872, 200, 0.8 }, { "legends.mesa_wall", 420, 19088, 340, 0.8 },
      { "legends.mesa_spur", 340, 18896, 262, 0.95 }, { "legends.mesa_spur", 340, 19064, 278, 0.95 },
      { "desert.rock_blocks", 318, 18930, 20, 1.3 }, { "desert.rock_blocks", 318, 19032, 200, 1.3 },
      { "desert.boulder_a", 350, 18860, 40, 1.4 }, { "desert.boulder_a", 350, 19102, 220, 1.4 },
      { "desert.rock_cluster", 300, 18908, 10, 1.1 }, { "desert.rock_cluster", 300, 19054, 170, 1.1 },
      { "desert.rock_cluster", 250, 18916, 340, 0.8 }, { "desert.boulder_j", 252, 19044, 300, 0.9 },
      { "lights.barrel_lantern", 238, 18956, 0, 1.0 }, { "lights.barrel_lantern", 238, 19004, 0, 1.0 },
      { "outskirt.fence_run_b", 232, 18930, 90, 0.5 }, { "outskirt.fence_run_b", 232, 19030, 90, 0.5 },
      { "original3.signpost_old", 200, 19020, 300, 1.2 },
      { "desert.stone_a", 186, 18956, 0, 1.0, solid = false }, { "desert.stone_b", 150, 19008, 60, 1.0, solid = false },
      { "desert.stone_c", 120, 18966, 120, 1.0, solid = false }, { "desert.stone_a", 214, 18996, 30, 0.9, solid = false },
      { "original3.bones", 170, 18920, 40, 0.8, solid = false }, { "original3.cactus_barrel", 160, 19060, 0, 1.0 },
    },
    -- legends r9 (coordinator, l8_a01b: "the road / sand ground colour meets in a hard band"): a crust (hardpan) patch of the
    -- road's noise ran through the mouth's view - its detail map meets the sand's in a hard line. Around the mouth the ground
    -- is the dunes' sand only (road/Terrain kindL `legendSands`), and the road's own edge fades out (RoadRibbon's verge).
    sand = { { 170, 18980, 420 } },
    gate = { id = "i1_trail_gate", piece = "outskirt.fence_run_b", x = 232, y = 0, z = 18980, f = 90, w = 48, d = 8, scale = 0.5,
      block = { x = 232, z0 = 18900, z1 = 19060, depth = 40 } },
    trigger = { id = "i1_trail_line", x = 212, z = 18980, w = 14, d = 40, script = "i1.gate_closed" },
  },
  typePuzzles = {
    { id = "drift", wired = true, obstacle = "drift", type = "FLYING", room = "plus:i1_trail", at = "the sand drift in the ridge's cleft",
      what = "a FLYING-type POKeMON beats its wings and blows the drift out of the cleft: the trail north is open",
      alt = "no FLYING type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "brambles", wired = true, obstacle = "brambles", type = "FIRE", room = "plus:i1_trail", at = "the dry brambles across the east pocket",
      what = "a FIRE-type POKeMON burns the brambles to ash: the pocket (the busker's third page, a find) is open",
      alt = "no FIRE type: the loan POKeMON" },
    { id = "pit", wired = true, obstacle = "pit", type = "GROUND", room = "plus:i1_camp", at = "the antlion pit west of the camp (SQ11)",
      what = "a GROUND-type POKeMON digs the second egg out of the pit", alt = "no GROUND type: the loan POKeMON" },
  },
  scripts = {
    -- CORRA inside the south gate: the ask, the wait, the egg
    talk_corra = function(p)
      p.speaker("corra")
      if p.flag("done") then p.say("corra_after"); return end
      if p.flag("crate") then
        p.say("corra_thanks")
        local got = p.giveEgg(350) -- AZURILL (the disc's species row)
        if got == "full" then p.say("corra_egg_full"); return end
        if not got then p.say("corra_egg_full"); return end
        p.setFlag("egg")
        p.speaker(nil); p.say("got_egg")
        p.speaker("corra"); p.say("corra_third")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        -- legends12: met on R1 in the prologue (P2, PLUS r17)? Then she knows Wes already - no second introduction
        if p.flag("p2.met_corra") or p.flag("p2.done") then p.say("corra_ask_met") else p.say("corra_ask") end
        p.setFlag("asked"); p.setQuest("active")
        p.say("corra_where")
        return
      end
      if p.flag("beat_dace") then p.say("corra_crate"); return end
      p.say("corra_wait")
    end,
    -- the fence across the trail's mouth before CORRA asks
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    -- the courier's SUPPLY CRATES (the trail's foot, the camp's edge): a rest before the next stretch (round 8 play: a
    -- whiteout at DACE's fire after the wash and the north flats, with no PC out on the sand - as I3's first-aid boxes)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- first steps / clues
    trail = function(p) if not p.flag("seen_trail") then p.setFlag("seen_trail"); p.speaker(nil); p.say("trail_first") end end,
    marks1 = function(p) if not p.flag("marks1") then p.setFlag("marks1"); p.speaker(nil); p.say("marks1") end end,
    marks2 = function(p) if not p.flag("marks2") then p.setFlag("marks2"); p.speaker(nil); p.say("marks2") end end,
    camp = function(p)
      if p.flag("seen_camp") then return end
      p.setFlag("seen_camp")
      -- legends12 SCENE: DACE's camp revealed - the hollow from above the way in, then down over the tents to the fire
      if not scene(p, "scene_camp", { { eye = { 0, 130, 150 }, at = { 0, 6, -90 }, hold = 0.8 },
          { eye = { -70, 70, 10 }, at = { 0, 14, -100 }, secs = 2.6, hold = 0.3, alert = "i1_dace" },
          { eye = { 60, 46, -30 }, at = { 0, 16, -100 }, secs = 1.8, say = "camp_first" } }) then p.speaker(nil); p.say("camp_first") end
    end,
    -- DACE at the fire (a talk, or the line before the fire)
    talk_dace = function(p)
      if p.flag("beat_dace") then return end
      p.speaker("dace")
      if p.flag("roads2.wash_depot_cleared") then p.say("dace_depot") else p.say("dace_intro") end
      local r = p.trainer("dace")
      if r ~= "won" then return end
      p.setFlag("beat_dace")
      p.speaker("dace")
      p.say("dace_runs")
      p.speaker(nil)
      p.say("dace_gone")
    end,
    -- CORRA's egg crate by the east tent
    crate = function(p)
      if p.flag("crate") then return end
      p.speaker(nil)
      if not p.flag("beat_dace") then p.say("crate_guarded"); return end
      p.setFlag("crate")
      p.say("crate_found")
    end,
  },
}
