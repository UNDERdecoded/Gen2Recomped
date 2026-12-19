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
  flags = { "asked", "seen_trail", "marks1", "marks2", "drift", "brambles", "seen_camp", "beat_dace", "crate", "egg", "done" },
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
      { "desert.rock_arch", 276, 18980, 270, 0.9 },
      { "desert.hoodoo_a", 280, 18930, 0, 1.2 }, { "desert.hoodoo_b", 284, 19034, 320, 1.1 },
      { "desert.rock_ledge", 330, 18910, 0, 1.0 }, { "desert.rock_ledge", 330, 19050, 180, 1.0 },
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
        p.say("corra_ask")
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
    camp = function(p) if not p.flag("seen_camp") then p.setFlag("seen_camp"); p.speaker(nil); p.say("camp_first") end end,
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
