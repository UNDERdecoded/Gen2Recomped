-- COLOSSEUM+ RAYQUAZA round 7: chapter E14 "The Glass Labyrinth" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E14, 8 LQ18, 9 #24,
-- 10.5 r14 / glasslab, 31.18). Gate: E13 done - SUBJECT 150 broke out of the Collector's prototype tank and fled west,
-- "into the glass storms". MEWTWO (bought overseas, made a Shadow by the Collector's process - LQ18: it held) has raised a
-- GLASS LABYRINTH in a stretch of desert lightning fused to glass; the Collector's RETRIEVAL TEAM is hunting it.
--   R14 THE GLASS FLATS (plus:e14_flats): off R1's long road west of the relay hut (legends/LegendKeys roomAdds); the storm
--     strikes; the team's camp (hands DOREN, IVO; a rest); the labyrinth's gate in the north.
--   THE GATE: the first mirror; TRACKER RHET (Shadow NIDOKING) gives up the PSI COMPASS - LQ18's key (the north door).
--   THE HALL OF MIRRORS: wake the STORM LENS with the compass; steer its light with three mirrors to two crystal nodes.
--   THE FOLDING ROOM: three doors that lead back into the room - walk them as the compass points (EAST, NORTH, WEST);
--     PSYCHIC CELA (Shadow ESPEON) waits once it unfolds.
--   THE PRISM COURT: touch four glass statues in the order their REFLECTIONS light; hand PELL; a rest.
--   THE HEART: CAPTAIN VANE and SHADOW MEWTWO in the PSI CAGE (LQ18's scripts); after: the empty cage - E14 done.
-- Cutscenes: SceneCam (shots on subjects). Never a soft-lock: mirrors turn both ways, a wrong fold only starts the room over,
-- a wrong statue only puts them out, every door back stays open.
-- cpcred1 (user 2026-12-26): before the credits E14 also needs THE AERIE WRECK's PSI TRACE (`cpwreck2.key`, from the wreck's core
-- once LQ17 is done - quests/cpwreck.lua); after the credits the old gate stands; a started chapter keeps its way in
local OFFER = { any = { { all = { { flag = "e13.done" }, { any = { { credits = true }, { flag = "cpwreck2.key" } } } } }, { flag = "e14.asked" } } }
local FOLD = { "e", "n", "w" } -- the folding room's order (the compass / the psi trail show it)
local DIRS = { e = "EAST", n = "NORTH", w = "WEST" }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
local function start(p) if not p.flag("asked") then p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end end end
local function stage(p) return p.flag("echo_s2") and 2 or (p.flag("echo_s1") and 1 or 0) end
-- a door of the folding room (the threshold trigger): right -> the next stage (the room repeats, changed); wrong -> back to
-- the start; the third right door unfolds it
local function fold(p, dir)
  if p.flag("echo_done") then return end -- (spent: plus/ux/ObjectHints reads this guard)
  local s = stage(p)
  p.speaker(nil)
  if dir == FOLD[s + 1] then
    if s + 1 >= #FOLD then
      p.setFlag("echo_done")
      sound(p, 0x3CA)
      play(p, nil, {
        -- (e14fin: all three doors in frame as they stop shimmering - "medium" on the north arch showed bare wall; then the
        -- line about someone in the room frames CELA, who has just stepped out)
        { on = { "e14_e_arch_w", "e14_e_arch_e" }, frame = "wide", from = 0, elev = 24, shake = 0.4, say = "fold_done" },
        { on = { "e14_cela", "player" }, frame = "wide", from = 20, elev = 22, secs = 1.2, who = "rui", say = "rui_fold" },
      })
      return
    end
    p.setFlag(s == 0 and "echo_s1" or "echo_s2")
    sound(p, 0x47)
    p.say("fold_right")
  else
    p.setFlag("echo_s1", false); p.setFlag("echo_s2", false)
    sound(p, 0x44)
    p.say("fold_wrong")
  end
  p.warp("plus:e14_echo", 1)
end
return {
  kind = "quest",
  id = "e14",
  title = "The Glass Labyrinth",
  type = "main",
  chapter = "E14",
  legendKeyOf = "lq18",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = -900, z = 11800, label = "e14.where" },
  -- the way in: a track west off R1's long road, past the E13 turn-off (legends/LegendKeys roomAdds - no edit to the road)
  roomAdds = {
    { room = "plus:road_r1",
      doors = { { id = "to_e14_flats", x = -900, y = 0, z = 11800, r = 16, h = 4000, to = { room = "plus:e14_flats", entry = 1 }, when = OFFER } },
      entries = { { key = "e14_flats", at = { -860, 0, 11800, 90 }, backDoor = { room = "plus:e14_flats", door = "to_road" } } },
      obstacles = { { id = "e14_r1_sign", kind = "sign", x = -872, y = 0, z = 11770, f = 270, look = "e14.road_sign", piece = "original3.signpost_old", when = OFFER } },
      props = {
        { id = "e14_r1_glass", piece = "glasslab.shards", x = -930, y = 0, z = 11830, f = 40, scale = 1.2, solid = false, when = OFFER },
        { id = "e14_r1_fulg", piece = "glasslab.fulgurite", x = -940, y = 0, z = 11760, f = 0, scale = 0.9, when = OFFER },
      } },
  },
  flags = { "asked", "flats_scene", "gate_scene", "beat_rhet", "key", "mirrors_scene", "lens", "nodeA", "nodeB", "echo_scene",
    "echo_s1", "echo_s2", "echo_done", "beat_cela", "cela_gone", "prism_scene", "trial", "heart_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    rhet = { name = "rhet_name", npc = "e14_rhet" },
    cela = { name = "cela_name", npc = "e14_cela" },
    vane = { name = "vane_name", npc = "e14_vane" },
  },
  steps = {
    { id = "flats", text = "step_flats", flag = "asked", where = { room = "plus:road_r1", x = -900, z = 11800 } },
    { id = "gate", text = "step_gate", flag = "gate_scene", where = { room = "plus:e14_flats", x = 0, z = -392 } },
    { id = "rhet", text = "step_rhet", flag = "key", where = { room = "plus:e14_gate", x = 40, z = -200 } },
    { id = "mirrors", text = "step_mirrors", flag = "nodeB", where = { room = "plus:e14_mirrors", x = -140, z = 160 } },
    { id = "echo", text = "step_echo", flag = "echo_done", where = { room = "plus:e14_echo", x = 0, z = 120 } },
    { id = "cela", text = "step_cela", flag = "beat_cela", where = { room = "plus:e14_echo", x = 0, z = -214 } },
    { id = "prism", text = "step_prism", flag = "trial", where = { room = "plus:e14_prism", x = -120, z = -40 } },
    { id = "vane", text = "step_vane", flag = "done", where = { room = "plus:e14_heart", x = 0, z = -92 } },
  },
  scripts = {
    -- R14 THE GLASS FLATS (SCENE 1: the storm, the labyrinth, the camp)
    flats_in = function(p)
      start(p)
      play(p, "flats_scene", {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 300, secs = 2.2, say = "flats_arrive" },
        { on = { "e14_spire_w", "e14_spire_e" }, frame = "wide", from = 0, elev = 26, secs = 2.4, say = "flats_spires" },
        { on = "e14_tent1", frame = "medium", from = 300, elev = 18, secs = 1.6, say = "flats_camp" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_flats" },
      }, { title = "e14.title_flats" })
    end,
    first_aid = function(p) p.speaker(nil); if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end end,
    door_shut = function(p) p.speaker(nil); p.say("door_shut") end,
    -- THE GATE (SCENE 2: the first mirror)
    gate_in = function(p)
      start(p)
      play(p, "gate_scene", {
        { on = "e14_g_arch", frame = "wide", from = 0, elev = 24, secs = 1.8, say = "gate_arrive" },
        { on = "e14_g_mirror6", frame = "medium", from = 70, elev = 18, secs = 1.8, say = "gate_mirror" },
        { on = "e14_rhet", frame = "medium", from = 20, elev = 16, secs = 1.4, alert = "e14_rhet", say = "gate_rhet" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_gate" },
      }, { title = "e14.title_gate" })
    end,
    talk_rhet = function(p)
      p.speaker("rhet")
      if p.flag("beat_rhet") then p.say("rhet_after"); return end
      local r = p.trainer(p.flag("shadow.snag_sh152") and "e14.rhet2" or "e14.rhet")
      if r ~= "won" then return end
      p.setFlag("beat_rhet")
      -- THE PSI COMPASS (LQ18's key: plus/legends/LegendKeys) - the north door opens for its holder
      p.setFlag("key")
      sound(p, 0x3CA)
      p.speaker(nil); p.say("got_compass")
      p.speaker("rui"); p.say("rui_compass"); p.speaker(nil)
    end,
    -- THE HALL OF MIRRORS (SCENE 3)
    mirrors_in = function(p)
      play(p, "mirrors_scene", {
        { on = "e14_nodeB", frame = "wide", from = 20, elev = 30, secs = 1.8, say = "mirrors_arrive" },
        { on = "e14_lens", frame = "medium", from = 330, elev = 18, secs = 1.6, say = "mirrors_lens" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_mirrors" },
      }, { title = "e14.title_mirrors" })
    end,
    lens = function(p)
      if p.flag("lens") then return end -- (spent)
      p.speaker(nil); p.say("lens_look")
      if not p.flag("key") then return end
      if not p.yesno("lens_ask") then return end
      p.setFlag("lens")
      sound(p, 0x3CA)
      play(p, nil, { { on = "e14_lens", frame = "medium", from = 330, elev = 22, secs = 1.4, shake = 0.4, say = "lens_woke" } })
    end,
    -- THE FOLDING ROOM (SCENE 4)
    echo_in = function(p)
      play(p, "echo_scene", {
        { on = "e14_e_arch_n", frame = "wide", from = 0, elev = 26, secs = 1.8, say = "echo_arrive" },
        { on = "e14_e_mirror6", frame = "medium", from = 290, elev = 18, secs = 1.6, say = "echo_mirror" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_echo" },
      }, { title = "e14.title_echo" })
    end,
    echo_read = function(p)
      p.speaker(nil)
      if p.flag("echo_done") then p.say("compass_done"); return end
      if not p.flag("key") then p.say("compass_none"); return end
      p.say("compass_look", { dir = DIRS[FOLD[stage(p) + 1]] })
    end,
    fold_w = function(p) return fold(p, "w") end,
    fold_n = function(p) return fold(p, "n") end,
    fold_e = function(p) return fold(p, "e") end,
    talk_cela = function(p)
      p.speaker("cela")
      if p.flag("beat_cela") then p.say("cela_after"); return end
      local r = p.trainer(p.flag("shadow.snag_sh153") and "e14.cela2" or "e14.cela")
      if r ~= "won" then return end
      p.setFlag("beat_cela")
      p.lock()
      if p.walk then pcall(p.walk, "e14_cela", 150, -200) end
      p.setFlag("cela_gone")
      p.unlock()
    end,
    -- THE PRISM COURT (SCENE 5: the mirror's order)
    prism_in = function(p)
      play(p, "prism_scene", {
        { on = { "e14_statue1", "e14_statue4" }, frame = "wide", from = 60, elev = 24, secs = 2.0, say = "prism_arrive" },
        { on = "e14_p_mirror7", frame = "medium", from = 80, elev = 16, secs = 2.6, say = "prism_clue" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_prism" },
      }, { title = "e14.title_prism" })
    end,
    -- THE HEART (SCENE 6: the cage, MEWTWO, VANE)
    heart_in = function(p)
      play(p, "heart_scene", {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 280, secs = 2.0, say = "heart_arrive" },
        { on = { "mewtwo", "e14_h_cage" }, frame = "wide", from = 340, elev = 16, secs = 2.2, say = "heart_cage" }, -- (e14fin: the whole MEWTWO in its cage - "medium" on the cage cut its head off)
        { on = "e14_vane", frame = "medium", from = 20, elev = 14, secs = 1.4, alert = "e14_vane", say = "heart_vane" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_heart" },
      }, { title = "e14.title_heart" })
    end,
    -- THE EMPTY CAGE (after VANE has gone): the rewards; E14 done
    cage = function(p)
      if p.flag("done") then p.speaker(nil); p.say("e14_done"); return end
      p.lock()
      p.speaker("rui"); p.say("rui_after")
      p.speaker(nil); p.say("reward")
      p.giveItem(19, 2)  -- FULL RESTORE x2 (the disc's row)
      p.giveItem(2, 5)   -- ULTRA BALL x5
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      sound(p, 0x3CA)
      p.say("e14_done")
      p.speaker("rui"); p.say("rui_done"); p.speaker(nil)
      p.unlock()
    end,
  },
}
