-- COLOSSEUM+ LEGENDS round 6: chapter I2 "The Old Waterworks" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I2, 9 #4).
-- Gate: Phenac's stadium won (disc flag 1015) and the mayor's scene played (2468), both READ ONLY. The chapter is
-- optional and self-contained: it never touches the mayor's story (his reveal stays in the main line) and runs on after
-- Realgam too if it was never started (nothing in it names the tower).
-- Giver: ILKA, the Waterworks engineer (new character; the gym-4 leader of the ORRE GYM CIRCUIT later, the same disc
-- character row by reference). Villain: PEON SLUICE, the Cipher cell's foreman (new), who escapes.
-- The story: Phenac's fountains are running low - the pumps under the city are losing their power. Wes and ILKA go down
-- the WATERWORKS (5 rooms: plus:i2_intake, i2_tunnels, i2_cistern, i2_oldpump, i2_transfer) and restart THREE PUMPS,
-- each by a TYPE PUZZLE (ELECTRIC jolts pump one's motor, WATER primes pump two, FIRE lights pump three's firebox; the
-- ORRE RANGERS' loan POKeMON when the party has none), with the cistern's WATER-LEVEL puzzle between them; SLUICE twice
-- (a Shadow GRIMER in the tunnels; a Shadow KOFFING + Shadow MAGNEMITE double at the transfer machine Cipher bolted onto
-- the mains). A stranded PSYDUCK is rescued in the drained cistern; on the oldest pump ILKA shows Wes a MAKER'S MARK
-- nobody can explain (E10 closes the loop). Reward: a WATER STONE.
-- Side quests of the chapter (section 4): SQ12 Pump Codes (quests/sq12.lua), SQ14 Fountain Coins (sq14), SQ16 Pipe
-- Dreams (sq16). SQ13 (a trade) and SQ15 (the stadium wing) wait for the in-field trade system and the wing.
local OFFER = { all = { { discFlag = 1015 }, { discFlag = 2468 } } }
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

-- sewer1: the dry / refill scene on Phenac's south fountain (the water itself: plus/sewer/PhenacDry, which starts the
-- change 0.5 s after the flag so the first shot is in place): the bowl close, closer, then the plaza from high with the
-- line. Subject shots (plus/scene/SceneCam: guarded against the town's own triangles); without the scene tools: false.
-- (the subjects stand in the open air over the bowl: the scene guard marches from the subject to the eye, and the bowl's
-- own pedestal / jet would pull an eye set on its centre at the floor into the stone)
local FOUNTAIN = { x = 0, y = 30, z = 196, id = "south_fountain" }
local PLAZA = { x = 0, y = 30, z = 200, id = "south_plaza" }
local function sewerScene(p, flag, line)
  if not (p.scenePlay and p.lock) then return false end
  return p.scenePlay(flag, {
    { on = FOUNTAIN, from = 0, elev = 38, dist = 150, hold = 1.7 },
    { on = FOUNTAIN, from = 38, elev = 32, dist = 110, secs = 1.8, hold = 0.9 },
    { on = PLAZA, from = 0, elev = 52, dist = 300, secs = 1.8, hold = 0.5, say = line, who = "ilka" },
  })
end

return {
  kind = "quest",
  id = "i2",
  title = "The Old Waterworks",
  type = "main",
  chapter = "I2",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -28, z = 290, label = "i2.where" },
  giver = "ilka",
  flags = { "scene_cistern", "scene_drain", "scene_refill", "restored", "asked", "pump1", "pump2", "pump3", "psyduck", "mark", "beat_sluice", "done", "seen_tunnels", "seen_cistern", "seen_oldpump", "seen_transfer" },
  speakers = {
    ilka = { name = "ilka_name", npc = "i2_ilka_town" },
    ilka_desk = { name = "ilka_name", npc = "i2_ilka_desk" },
    ilka_old = { name = "ilka_name", npc = "i2_ilka_old" },
    ilka_end = { name = "ilka_name", npc = "i2_ilka_end" },
    sluice = { name = "sluice_name", npc = "i2_sluice" },
    dry_a = { name = "dry_a_name", npc = "i2_dry_carrier" }, -- sewer1
    dry_b = { name = "dry_b_name", npc = "i2_dry_kid" }, -- sewer1
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = -28, z = 290 } },
    { id = "pump1", text = "step_pump1", flag = "pump1", where = { room = "plus:i2_intake", x = 112, z = 70 } },
    { id = "sluice1", text = "step_sluice1", flag = "beat_sluice1", where = { room = "plus:i2_tunnels", x = 130, z = -50 } },
    { id = "pump2", text = "step_pump2", flag = "pump2", where = { room = "plus:i2_cistern", x = 0, z = -30 } },
    { id = "psyduck", text = "step_psyduck", flag = "psyduck", where = { room = "plus:i2_cistern", x = 42, z = 80 } },
    { id = "pump3", text = "step_pump3", flag = "pump3", where = { room = "plus:i2_oldpump", x = 0, z = -48 } },
    { id = "sluice", text = "step_sluice", flag = "beat_sluice", where = { room = "plus:i2_transfer", x = 0, z = -78 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = -28, z = 290 } },
  },
  typePuzzles = {
    { id = "pump1", wired = true, obstacle = "pump1", type = "ELECTRIC", room = "plus:i2_intake", at = "pump one's stalled motor",
      what = "an ELECTRIC-type POKeMON jolts the motor: pump one runs and the gallery's sluice gate lifts",
      alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "pump2", wired = true, obstacle = "pump2", type = "WATER", room = "plus:i2_cistern", at = "pump two on the cistern's island",
      what = "a WATER-type POKeMON primes the dry pump: it runs, the island stair's grille and the north gate lift",
      alt = "no WATER type: the loan POKeMON" },
    { id = "pump3", wired = true, obstacle = "pump3", type = "FIRE", room = "plus:i2_oldpump", at = "the steam pump's firebox",
      what = "a FIRE-type POKeMON lights the cold firebox: the old engine wakes and the transfer room's gate lifts",
      alt = "no FIRE type: the loan POKeMON" },
  },
  scripts = {
    -- ILKA at Phenac's south fountain: the ask, and the thanks at the end
    talk_ilka_town = function(p)
      p.speaker("ilka")
      if p.flag("done") then p.say("ilka_after"); return end
      if p.flag("beat_sluice") then
        -- sewer1 SCENE (user 2026-12-22): the pressure comes back - the mains fill, the south fountain and the canals refill
        -- before Wes's eyes (plus/sewer/PhenacDry animates the water on the `restored` flag; the camera holds on the fountain)
        if not p.flag("restored") then
          p.say("ilka_back")
          p.setFlag("restored")
          if not sewerScene(p, "scene_refill", "ilka_refilled") then p.say("ilka_refilled") end
          p.speaker("ilka")
        end
        p.say("ilka_thanks")
        p.giveItem(97, 1) -- WATER STONE (the disc's row)
        if p.flag("mark") then p.say("ilka_mark_after") end
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("ilka_ask")
        -- sewer1 SCENE (user 2026-12-22: Phenac dry while the Waterworks are broken): the last pressure goes - the south
        -- fountain's jet dies and the bowl and the canals drain on screen (plus/sewer/PhenacDry on `asked`)
        p.say("ilka_drain_a")
        p.setFlag("asked"); p.setQuest("active")
        if not sewerScene(p, "scene_drain", "ilka_drain_b") then p.say("ilka_drain_b") end
        p.speaker("ilka")
        p.say("ilka_gatehouse")
        return
      end
      p.say("ilka_town_wait")
    end,
    -- ILKA at her desk in the intake (until pump two runs)
    talk_ilka = function(p)
      p.speaker("ilka_desk")
      if not p.flag("pump1") then p.say("ilka_pump1"); return end
      if not p.flag("beat_sluice1") then p.say("ilka_tunnels"); return end
      p.say("ilka_cistern")
    end,
    -- ILKA by the old engine (pump two runs): the maker's mark
    talk_ilka_old = function(p)
      p.speaker("ilka_old")
      if not p.flag("mark") then p.say("ilka_mark"); p.setFlag("mark"); return end
      if not p.flag("pump3") then p.say("ilka_firebox"); return end
      p.say("ilka_transfer")
    end,
    -- sewer1: the locals at the dry south fountain
    talk_dry_a = function(p) p.speaker("dry_a"); p.say(p.flag("pump2") and "dry_a_2" or "dry_a_1") end,
    talk_dry_b = function(p) p.speaker("dry_b"); p.say(p.flag("pump1") and "dry_b_2" or "dry_b_1") end,
    talk_ilka_end = function(p)
      p.speaker("ilka_end")
      p.say("ilka_end")
    end,
    -- the gatehouse door before ILKA has asked: locked, and why
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    -- first steps into the lower rooms
    tunnels = function(p) if not p.flag("seen_tunnels") then p.setFlag("seen_tunnels"); p.speaker(nil); p.say("tunnels_first") end end,
    cistern = function(p)
      if p.flag("seen_cistern") then return end
      p.setFlag("seen_cistern")
      -- legends12 SCENE: the OLD WATERWORKS' cistern - the camera rises over the basin, the skids and the north gate
      if not scene(p, "scene_cistern", { { eye = { 0, 60, 214 }, at = { 0, 20, 100 }, hold = 0.6 },
          { eye = { -80, 100, 90 }, at = { 0, 10, -40 }, secs = 2.8, hold = 0.4 },
          { eye = { 80, 90, 30 }, at = { 0, 24, -190 }, secs = 2.4, say = "cistern_first" } }) then p.speaker(nil); p.say("cistern_first") end
    end,
    oldpump = function(p) if not p.flag("seen_oldpump") then p.setFlag("seen_oldpump"); p.speaker(nil); p.say("oldpump_first") end end,
    transfer = function(p)
      if p.flag("seen_transfer") or p.flag("beat_sluice") then return end
      p.setFlag("seen_transfer")
      p.speaker("sluice"); p.say("sluice_sees")
    end,
    -- the stranded PSYDUCK in the drained cistern's sump
    psyduck = function(p)
      if p.flag("psyduck") then return end
      p.speaker(nil)
      p.say("psyduck_found")
      local got = p.givePokemon(54, 24) -- (six along: it goes to the PC - PlusField, legends r6)
      if got then
        p.setFlag("psyduck")
        p.say(got == "pc" and "psyduck_pc" or "psyduck_joined")
      else
        p.say("psyduck_full")
      end
    end,
    -- PEON SLUICE at the transfer machine: the double battle, then he runs
    talk_sluice = function(p)
      p.speaker("sluice")
      if p.flag("beat_sluice") then return end
      p.say("sluice_intro")
      local r = p.trainer("sluice2")
      if r ~= "won" then return end
      p.setFlag("beat_sluice")
      p.speaker("sluice")
      p.say("sluice_escape")
      p.speaker(nil)
      p.say("sluice_gone")
    end,
  },
}
