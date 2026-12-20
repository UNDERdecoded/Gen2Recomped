-- COLOSSEUM+ KYOGRE round 3: the MAIN quest "The Drowned Choir" (ns "choir"; user 2026-12-19: "a hidden cave behind the
-- waterfall to the north with a main quest in there"). Opens with LQ05 done (KEEPER ODALIA's hint at the TIDE SHRINE - the
-- singing behind the north fall - or found by walking in behind the water: the ARCHIVE TERRACE's slot behind HOLLOWMERE's
-- great fall). The founders of HOLLOWMERE came up the tunnel with a pact older than the city: the sea's sleeper below, the
-- land's under the desert, the sky's above HIGHMESA - and they hid the SKY CHART (where the sky's sleeper roosts) in a
-- cave that sings, behind the fall. The Collector's sky crew (LQ09's villains: Skell's people) found the cave first.
-- PUZZLES (each its own kind, all water):
--   1. THE SLUICES (choir_cave): two wheels turn two falls - the falls you redirect (vars w1 / w2; OceanField locks, the
--      falls' `when`): the arch first (its wheel on the gallery), then the stair (its wheel in the grotto) - never a
--      way shut behind Wes;
--   2. THE DROWNED CAUSEWAY (choir_cave): the pool breathes with the mere's tide - the causeway walks only at low water
--      (OceanField `tideBelow`; the TIDE MARK reads the water now);
--   3. THE ECHO BASINS (choir_heart): four basins answer with 2 / 4 / 1 / 3 echoes; the CHOIR STONE: sing as the water
--      falls, the most echoes first - B, D, A, C (a wrong basin lets the song die away: start again, never a lock).
-- Trainers: SKY SCOUT HARL (+ Shadow CORSOLA), SKY SCOUT MIRREN (+ Shadow WHISCASH), SKY CREWMAN TOLLY, PILOT QUILLON
-- (+ Shadow PELIPPER). Scenes on SUBJECTS (plus/scene/SceneCam: p.scenePlay / p.shot). The SKY CHART = the lead to LQ09
-- (flag choir.lead_lq09: HIGHMESA's spire, the crew's anchor).
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
-- the echo basins: how many echoes each answers with, and the song (as the water falls: the most first)
local ECHO = { a = 2, b = 4, c = 1, d = 3 }
local SONG = { "b", "d", "a", "c" }
-- a basin touched: its echoes (sounds + the line), then the song's next note or the song dying away
local function basin(p, which)
  p.speaker(nil)
  local n = ECHO[which]
  if not p.yesno(p.flag("song") and "basin_ask_sung" or "basin_ask") then return end
  p.lock()
  for i = 1, n do sound(p, 0x47); p.wait(0.45) end
  p.unlock()
  p.say("echo_" .. n)
  if p.flag("song") then p.say("basin_still"); return end
  local at = (p.var("sung") or 0) + 1
  if SONG[at] == which then
    p.setVar("sung", at)
    if at < #SONG then p.say("sung_" .. at); return end
    sound(p, 0x3CA)
    p.setFlag("song")
    play(p, "song_scene", {
      { on = { x = 0, y = 30, z = 150 }, frame = "wide", from = 0, shake = 0.6, say = "song_pool" },
      { on = { "e_col1", "e_col2" }, frame = "medium", from = 10, secs = 1.6, say = "song_door" },
      { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_song" },
    })
  else
    p.setVar("sung", 0)
    p.say(at == 1 and "basin_first" or "basin_wrong")
  end
end
-- the founders' chamber: QUILLON at the altar (the scene, the battle, the flight)
local function chamber(p)
  if p.flag("beat_quillon") then return end
  play(p, "seen_quillon", {
    { on = "choir_altar", frame = "medium", from = 0, say = "chamber_altar" },
    { on = "choir_quillon", frame = "close", from = 20, secs = 1.4, who = "quillon", say = "quillon_intro" },
    { on = { "choir_quillon", "player" }, frame = "two", from = 340, secs = 1.4, who = "quillon", say = "quillon_dare" },
  })
  if p.flag("seen_quillon") and p.flag("lost_quillon") then p.speaker("quillon"); p.say("quillon_again") end
  local r = p.trainer("quillon")
  if r ~= "won" then p.setFlag("lost_quillon"); return end
  p.setFlag("beat_quillon")
  -- SCENE: the pilot runs for the crew's line up the chamber's chimney - the chart left behind
  play(p, nil, {
    { on = "choir_quillon", frame = "medium", from = 10, who = "quillon", say = "quillon_beaten" },
    { on = { "choir_quillon", "choir_altar" }, frame = "wide", from = 330, secs = 1.4, who = "quillon", say = "quillon_flee" },
  })
  p.lock()
  if p.walk then pcall(p.walk, "choir_quillon", 160, -300) end
  p.wait(0.8); sound(p, 0x47)
  p.setFlag("quillon_gone")
  p.unlock()
  p.speaker(nil); p.say("quillon_gone_line")
end
return {
  kind = "quest",
  id = "choir",
  title = "The Drowned Choir",
  type = "main",
  chapter = "E5",
  offer = { flag = "lq05.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:hollowmere", x = 0, z = -446, label = "choir.where" },
  giver = "odalia",
  flags = { "arrived", "seen_cave", "floor", "crossed", "seen_heart", "song", "song_scene", "beat_quillon", "quillon_gone", "odalia_came", "chart", "lead_lq09", "done", "seen_w1", "seen_w2", "seen_quillon", "lost_quillon" },
  speakers = { quillon = { name = "quillon_name", npc = "choir_quillon" }, odalia = { name = "odalia_name", npc = "choir_odalia" } },
  steps = {
    { id = "find", text = "step_find", flag = "arrived", where = { room = "plus:hollowmere", x = 0, z = -446 } },
    { id = "falls", text = "step_falls", flag = "floor", where = { room = "plus:choir_cave", x = -180, z = 200 } },
    { id = "tide", text = "step_tide", flag = "crossed", where = { room = "plus:choir_cave", x = 40, z = -190 } },
    { id = "song", text = "step_song", flag = "song", where = { room = "plus:choir_heart", x = -40, z = 232 } },
    { id = "quillon", text = "step_quillon", flag = "beat_quillon", where = { room = "plus:choir_heart", x = 90, z = -260 } },
    { id = "chart", text = "step_chart", flag = "chart", where = { room = "plus:choir_heart", x = 90, z = -296 } },
  },
  scripts = {
    -- in from behind the fall: the roar, the crew's rope, the song under it
    arrive = function(p)
      if not p.flag("arrived") then
        p.setFlag("arrived")
        if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
      end
      play(p, "seen_cave", {
        { on = { "l_rope", "player" }, frame = "high", from = 0, say = "arrive_rope" },
        { on = { x = -100, y = 32, z = 150 }, frame = "high", from = 0, secs = 2.0, say = "arrive_song" },
        { on = "g_wheel2", frame = "high", from = 0, secs = 1.6, say = "arrive_weir" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_arrive" },
      }, { title = "choir.title_cave" })
    end,
    -- PUZZLE 1: the sluice wheels (each toggles; the falls follow)
    wheel2 = function(p)
      p.speaker(nil)
      local v = p.var("w2") or 0
      if not p.yesno(v == 0 and "wheel2_ask" or "wheel2_back_ask") then return end
      p.lock(); sound(p, 0x47)
      p.setVar("w2", v == 0 and 1 or 0)
      if p.sceneShake then p.sceneShake(0.5, 0.5) end
      p.wait(0.5); p.unlock()
      if v == 0 then
        play(p, "seen_w2", { { on = { x = -150, y = 50, z = 96 }, frame = "high", from = 0, say = "wheel2_done" },
          { on = { x = -236, y = 40, z = 80 }, frame = "high", from = 20, secs = 1.4, say = "wheel2_where" } })
        if p.flag("seen_w2") then p.say("wheel2_turned") end
      else p.say("wheel2_backed") end
    end,
    wheel1 = function(p)
      p.speaker(nil)
      local v = p.var("w1") or 0
      if not p.yesno(v == 0 and "wheel1_ask" or "wheel1_back_ask") then return end
      p.lock(); sound(p, 0x47)
      p.setVar("w1", v == 0 and 1 or 0)
      if p.sceneShake then p.sceneShake(0.5, 0.5) end
      p.wait(0.5); p.unlock()
      if v == 0 then
        play(p, "seen_w1", { { on = { x = -212, y = 40, z = -60 }, frame = "high", from = 0, say = "wheel1_done" },
          { on = { x = -120, y = 10, z = -180 }, frame = "high", from = 20, secs = 1.6, say = "wheel1_where" } })
        if p.flag("seen_w1") then p.say("wheel1_turned") end
      else p.say("wheel1_backed") end
    end,
    -- down on the drowned floor (either way)
    floor = function(p)
      if p.flag("floor") then return end
      p.setFlag("floor")
      play(p, nil, { { on = { x = 40, y = 12, z = -190 }, frame = "wide", from = 0, say = "floor_pool" },
        { on = "choir_tidemark", frame = "medium", from = 330, secs = 1.4, say = "floor_mark" } })
    end,
    -- PUZZLE 2: the tide mark reads the pool now (the mere's clock)
    tide_mark = function(p)
      p.speaker(nil)
      local ph = p.oceanTide and p.oceanTide() or "low"
      p.say("mark_" .. tostring(ph))
    end,
    crossed = function(p)
      if p.flag("crossed") then return end
      p.setFlag("crossed")
      p.speaker(nil); p.say("crossed")
    end,
    rest = function(p)
      p.speaker(nil)
      if p.yesno("rest_ask") then p.heal(); p.say("rest_done") end
    end,
    -- THE CHOIR: in
    arrive_heart = function(p)
      play(p, "seen_heart", {
        { on = { x = 0, y = 12, z = 130 }, frame = "wide", from = 0, say = "heart_pool" },
        { on = "b_b", frame = "medium", from = 20, secs = 1.6, say = "heart_basins" },
        { on = "choir_altar", frame = "wide", from = 350, secs = 1.8, say = "heart_chamber" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_heart" },
      }, { title = "choir.title_heart" })
    end,
    -- PUZZLE 3: the echo basins
    basin_a = function(p) return basin(p, "a") end,
    basin_b = function(p) return basin(p, "b") end,
    basin_c = function(p) return basin(p, "c") end,
    basin_d = function(p) return basin(p, "d") end,
    chamber = function(p) return chamber(p) end,
    talk_quillon = function(p) return chamber(p) end,
    -- THE SKY CHART: the founders' pact, the lead to LQ09, the rewards
    chart = function(p)
      p.speaker(nil)
      if not p.flag("beat_quillon") then p.say("chart_guarded"); return end
      if p.flag("chart") then p.say("chart_again"); return end
      p.setFlag("odalia_came")
      play(p, nil, {
        { on = "choir_altar", frame = "close", from = 0, say = "chart_read" },
        { on = { "choir_altar", "player" }, frame = "wide", from = 330, secs = 2.0, say = "chart_pact" },
        { on = "choir_odalia", frame = "medium", from = 20, secs = 1.4, who = "odalia", say = "odalia_came" },
        { on = { "choir_odalia", "player" }, frame = "two", from = 340, secs = 1.2, who = "odalia", say = "odalia_highmesa" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_chart" },
      }, { title = "choir.title_chart" })
      p.setFlag("chart"); p.setFlag("lead_lq09")
      p.speaker(nil); p.say("reward")
      p.giveItem(209, 1)  -- MYSTIC WATER
      p.giveItem(68, 2)   -- RARE CANDY x2
      p.giveItem(25, 1)   -- MAX REVIVE
      p.giveItem(107, 2)  -- BIG PEARL x2
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("choir_done")
    end,
    talk_odalia = function(p)
      p.speaker("odalia")
      p.say(p.flag("chart") and "odalia_after" or "odalia_came")
    end,
  },
}
